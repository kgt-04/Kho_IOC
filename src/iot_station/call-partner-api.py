#!/usr/bin/env python3
"""Gọi API đối tác camera IoT, bắt lỗi theo loại, lưu response và phân tích schema.

Dùng:  python3 call-partner-api.py <base_url> [path ...]
       (hoặc đặt API_BASE_URL trong .env / biến môi trường)
Không truyền path => dò các đường dẫn spec/tài liệu và endpoint phổ biến (chỉ GET).
"""
import json
import os
import socket
import ssl
import sys
import time
import urllib.error
import urllib.request
from collections import Counter
from pathlib import Path

HERE = Path(__file__).parent
OUT_DIR = HERE / "api-output"
TIMEOUT = 20
DELAY = 0.5  # giây giữa các request, tránh vượt rate limit

PROBE_PATHS = [
    "/openapi.json", "/swagger.json", "/v1/openapi.json", "/docs", "/api-docs",
    "/cameras", "/v1/cameras", "/api/cameras", "/events", "/v1/events",
    "/sensors", "/v1/sensors", "/status", "/health",
]


def load_env(path: Path) -> dict:
    """Đọc .env, chịu được khoảng trắng quanh dấu '=' (vd 'X-Partner-Key =  pk_...')."""
    env = {}
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip().strip('"').strip("'")
    return env


def call(url: str, key: str) -> dict:
    """GET một URL; luôn trả dict mô tả kết quả, không ném exception."""
    req = urllib.request.Request(url, headers={"X-Partner-Key": key, "Accept": "application/json"})
    res = {"url": url, "ok": False}
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
            res.update(ok=True, status=r.status, headers=dict(r.headers), body=r.read())
    except urllib.error.HTTPError as e:  # 4xx/5xx vẫn có body + header hữu ích
        res.update(status=e.code, error=f"HTTP {e.code} {e.reason}",
                   headers=dict(e.headers or {}), body=e.read() or b"")
        hint = {401: "key sai/thiếu", 403: "key không đủ quyền hoặc IP chưa whitelist",
                404: "endpoint không tồn tại", 429: "vượt rate limit (xem Retry-After)"}.get(e.code)
        if hint:
            res["hint"] = hint
    except urllib.error.URLError as e:
        reason = e.reason
        if isinstance(reason, socket.gaierror):
            res["error"] = f"Không phân giải được DNS: {reason}"
        elif isinstance(reason, ssl.SSLError):
            res["error"] = f"Lỗi SSL/TLS: {reason}"
        elif isinstance(reason, (socket.timeout, TimeoutError)):
            res["error"] = "Timeout khi kết nối"
        else:
            res["error"] = f"Lỗi kết nối: {reason}"
    except (socket.timeout, TimeoutError):
        res["error"] = "Timeout khi đọc response"
    except ValueError as e:  # URL sai định dạng
        res["error"] = f"URL không hợp lệ: {e}"
    except Exception as e:  # bắt nốt lỗi lạ, không làm chết cả lượt dò
        res["error"] = f"{type(e).__name__}: {e}"
    return res


def describe(v, depth=0):
    """Mô tả cấu trúc JSON: kiểu + khóa, giới hạn độ sâu."""
    if isinstance(v, dict):
        if depth >= 3:
            return "object{...}"
        return {k: describe(x, depth + 1) for k, x in v.items()}
    if isinstance(v, list):
        if not v:
            return "list[]"
        kinds = Counter(type(x).__name__ for x in v)
        return {f"list[{len(v)}] {dict(kinds)}": describe(v[0], depth + 1)}
    return type(v).__name__


def analyze(res: dict) -> None:
    """In và lưu kết quả một lần gọi."""
    body = res.get("body", b"")
    ctype = res.get("headers", {}).get("Content-Type", "")
    print(f"\n=== {res['url']}")
    if res.get("error"):
        print(f"  LỖI: {res['error']}" + (f" -> {res['hint']}" if res.get("hint") else ""))
    if "status" in res:
        print(f"  status={res['status']} content-type={ctype} size={len(body)}B")
    rl = {k: v for k, v in res.get("headers", {}).items()
          if k.lower().startswith(("x-ratelimit", "retry-after", "x-rate"))}
    if rl:
        print(f"  rate-limit: {rl}")
    if not body:
        return
    OUT_DIR.mkdir(exist_ok=True)
    name = res["url"].split("://", 1)[-1].replace("/", "_").replace("?", "_")[:120]
    (OUT_DIR / f"{res.get('status', 'err')}-{name}.raw").write_bytes(body)
    try:
        data = json.loads(body)
    except ValueError:
        print(f"  (không phải JSON) đầu: {body[:200]!r}")
        return
    print("  schema:", json.dumps(describe(data), ensure_ascii=False, indent=2)[:2500])
    keys = {k.lower() for k in json.dumps(data).replace('"', ' ').split()}
    geo = [k for k in ("lat", "lng", "lon", "latitude", "longitude", "coordinates", "location") if k in keys]
    print(f"  trường tọa độ: {geo or 'không thấy'}")


def main() -> int:
    env = {**load_env(HERE / ".env"), **os.environ}
    key = env.get("X-Partner-Key") or env.get("X_PARTNER_KEY")
    base = (sys.argv[1] if len(sys.argv) > 1 else env.get("API_BASE_URL", "")).rstrip("/")
    paths = sys.argv[2:] or PROBE_PATHS
    if not key:
        print("LỖI: không có X-Partner-Key trong .env/môi trường"); return 2
    if not base.startswith(("http://", "https://")):
        print("LỖI: thiếu base URL hợp lệ. Truyền tham số 1 hoặc đặt API_BASE_URL."); return 2
    results = []
    for p in paths:
        results.append(call(base + (p if p.startswith("/") else "/" + p), key))
        analyze(results[-1])
        time.sleep(DELAY)
        if results[-1].get("status") == 429:
            wait = int(results[-1]["headers"].get("Retry-After", "5") or 5)
            print(f"  429: chờ {wait}s"); time.sleep(min(wait, 60))
    print(f"\nXong: {sum(r['ok'] for r in results)}/{len(results)} request thành công. Raw lưu ở {OUT_DIR}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
