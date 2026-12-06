#!/usr/bin/env python3
"""Cập nhật IP hiện tại của 3 camera Trấn Yên (IP động qua Uniview EZCloud) vào MediaMTX.

Cách lấy IP: link web view http://en.ezcloud.uniview.com/cmctranyen<N> trả 302 -> http://<IP>:88 (IP công cộng hiện tại).
Sau đó tạo/cập nhật path ty<N> trong MediaMTX qua API (mặc định http://127.0.0.1:9997):
  source = rtsp://<user>:<mật khẩu>@<IP>:1558/media/video1
Chỉ ghi khi IP đổi. Mật khẩu lấy từ .env (CAM_TRANYEN_*), không in ra. Path API không bền qua restart MediaMTX -> chạy lại script (hoặc lịch định kỳ).

Chạy:  python3 scripts/tools/refresh-tranyen-camera-ips.py [--api http://127.0.0.1:9997] [--port 1558] [--dry-run]
"""
import argparse, json, os, re, sys, urllib.error, urllib.request

CAMS = {"ty1": "cmctranyen1", "ty2": "cmctranyen2", "ty3": "cmctranyen3"}
STREAM_PATH = "/media/video1"


def load_env(path=".env"):
    env = {}
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip().strip('"').strip("'")
    return {**env, **{k: v for k, v in os.environ.items() if k.startswith("CAM_")}}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def resolve_ip(slug):
    """Đọc header Location của EZCloud -> IP hiện tại, hoặc None."""
    op = urllib.request.build_opener(NoRedirect)
    try:
        op.open(f"http://en.ezcloud.uniview.com/{slug}", timeout=15)
    except urllib.error.HTTPError as e:
        m = re.match(r"https?://(\d{1,3}(?:\.\d{1,3}){3})", e.headers.get("Location", ""))
        return m.group(1) if m else None
    except OSError:
        return None
    return None


def api(base, method, path, body=None):
    req = urllib.request.Request(base + path, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as r:
        raw = r.read()
        return json.loads(raw) if raw else {}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--api", default="http://127.0.0.1:9997")
    ap.add_argument("--port", default="1558")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    env = load_env()
    user, pw = env.get("CAM_TRANYEN_USER", ""), env.get("CAM_TRANYEN_PASS_URLENC", "")
    if not user or not pw:
        sys.exit("Thiếu CAM_TRANYEN_USER / CAM_TRANYEN_PASS_URLENC trong .env")
    rc = 0
    for name, slug in CAMS.items():
        ip = resolve_ip(slug)
        if not ip:
            print(f"{name}: KHÔNG lấy được IP từ EZCloud ({slug})"); rc = 1; continue
        src = f"rtsp://{user}:{pw}@{ip}:{a.port}{STREAM_PATH}"
        try:
            cur = api(a.api, "GET", f"/v3/config/paths/get/{name}").get("source", "")
            exists = True
        except urllib.error.HTTPError:
            cur, exists = "", False
        if f"@{ip}:{a.port}" in cur:
            print(f"{name}: IP {ip} không đổi"); continue
        if a.dry_run:
            print(f"{name}: [dry-run] sẽ {'cập nhật' if exists else 'tạo'} -> IP {ip}"); continue
        try:
            api(a.api, "PATCH" if exists else "POST", f"/v3/config/paths/{'patch' if exists else 'add'}/{name}", {"source": src})
            print(f"{name}: {'cập nhật' if exists else 'tạo'} path -> IP {ip}")
        except (urllib.error.URLError, OSError) as e:
            print(f"{name}: LỖI gọi API MediaMTX: {e}"); rc = 1
    return rc


if __name__ == "__main__":
    sys.exit(main())
