"""Cổng quản trị gateway tại /quan-tri/ (chỉ stdlib): quản lý đơn vị và mã kích hoạt, lưu lượng, hạn mức, tình trạng.

Bảo vệ hai lớp:
  1. Nginx luôn hỏi mật khẩu cho /quan-tri/ (kể cả HTTP 127.0.0.1) và gắn header X-Remote-User + X-Admin-Key;
  2. ingest-api chỉ nhận khi X-Admin-Key khớp ADMIN_PROXY_KEY (so sánh hằng thời gian). Chưa đặt khóa thì quản trị TẮT.
Thao tác ghi (POST) còn đòi X-Quan-Tri: 1 và Content-Type JSON (trình duyệt không gửi chéo trang được nếu không qua preflight).
Mọi thao tác cấp/thu hồi mã ghi vào access.log.jsonl cùng tên người thao tác.
"""
import hmac
import json
import os
import re
import shutil
import socket
import time
from datetime import date, datetime, timedelta

import admin_stats as stats
import admin_sync
import data_api
import file_store as store
import token_store

HERE = os.path.dirname(os.path.abspath(__file__))
STATIC = {"": ("index.html", "text/html"), "index.html": ("index.html", "text/html"),
          "style.css": ("style.css", "text/css"), "app.js": ("app.js", "application/javascript")}
GATEWAY_LOG = os.environ.get("GATEWAY_LOG_DIR", "/gateway-log")
CONF = os.environ.get("GATEWAY_CONF_DIR", "/gateway-conf")
KEEP_LOG_DAYS = int(os.environ.get("GATEWAY_LOG_KEEP_DAYS", "14"))
SOURCE_RE = re.compile(r"^(api:)?[a-z0-9_]{1,40}$")
CHECKS = (("ingest-api (chính nó)", "127.0.0.1", 8000), ("gateway HTTP nội bộ", "gateway", 8080),
          ("gateway → DB nguồn (TCP 5432)", "gateway", 5432), ("MediaMTX (video)", "mediamtx", 8888))
_last_prune = 0.0


def _since(**delta):
    return datetime.now().astimezone() - timedelta(**delta)


def sources() -> list:
    """Nguồn tải file (có hợp đồng) và nguồn API dữ liệu (`api:<bộ dữ liệu>`, có bản xuất)."""
    d = os.path.join(token_store.DATA, "contracts")
    try:
        files = [f[:-4] for f in os.listdir(d) if f.endswith(".yml") and store.contract_files(f[:-4])]
    except OSError:
        files = []
    return sorted(files) + [f"api:{x}" for x in data_api.datasets()]


def overview() -> dict:
    rows = stats.tail_jsonl(store.LOG)
    s7, s24 = stats.unit_stats(rows, _since(days=7)), stats.unit_stats(rows, _since(hours=24))
    units = [{"id": i, "nguon": r["source"], "don_vi": r["unit"], "tao": r["created"], "thu_hoi": r["revoked"],
              "7_ngay": s7.get(i, {"tong": 0, "trang_thai": {}, "cuoi": None, "file_cuoi": None}),
              "24_gio": s24.get(i, {"tong": 0})["tong"]} for i, r in token_store.load().items()]
    since = _since(hours=24)
    denied = sum(1 for r in rows if r.get("status") == "denied" and (t := stats.parse_time(r.get("time"))) and t >= since)
    return {"don_vi": sorted(units, key=lambda u: u["tao"], reverse=True), "nguon": sources(), "bi_tu_choi_24h": denied}


def create(source: str, unit: str, actor: str):
    unit = (unit or "").strip()
    ok = SOURCE_RE.match(source or "") and (source[4:] in data_api.datasets() if source.startswith("api:") else bool(store.contract_files(source)))
    if not ok:
        return 400, {"status": "rejected", "reason": "nguồn không có hợp đồng data/contracts/<nguồn>.yml, hoặc bộ dữ liệu api:<tên> chưa có bản xuất"}
    if not 1 <= len(unit) <= 60 or re.search(r"[\x00-\x1f]", unit):
        return 400, {"status": "rejected", "reason": "tên đơn vị phải từ 1 đến 60 ký tự"}
    token_id, token = token_store.create(source, unit)
    store.log(source=source, token_id=token_id, status="token_created", reason=unit, actor=actor)
    return 201, {"status": "created", "id": token_id, "ma_kich_hoat": token, "luu_y": "mã chỉ hiện MỘT LẦN, hãy lưu ngay"}


def revoke(token_id: str, actor: str):
    rec = token_store.load().get(token_id or "")
    if not rec:
        return 404, {"status": "rejected", "reason": "không có mã này"}
    token_store.revoke(token_id)
    store.log(source=rec["source"], token_id=token_id, status="token_revoked", reason=rec["unit"], actor=actor)
    return 200, {"status": "revoked", "id": token_id}


def traffic(hours: int) -> dict:
    global _last_prune
    if time.time() - _last_prune > 3600:   # giữ KEEP_LOG_DAYS ngày nhật ký Nginx
        _last_prune = time.time()
        stats.prune_logs(GATEWAY_LOG, KEEP_LOG_DAYS, date.today())
    rows = stats.gateway_rows(GATEWAY_LOG, days=max(2, hours // 24 + 1))
    out = stats.gateway_stats(rows, _since(hours=hours))
    out["gio"], out["co_nhat_ky"] = hours, bool(rows)
    return out


def limits() -> dict:
    def read(name):
        try:
            with open(os.path.join(CONF, name), encoding="utf-8") as f:
                return f.read()
        except OSError:
            return ""
    return stats.parse_limits(read("nginx.conf"), read("public-routes.conf"), read("server-common.conf"))


def health() -> dict:
    checks = []
    for name, host, port in CHECKS:
        t0 = time.monotonic()
        try:
            socket.create_connection((host, port), timeout=2).close()
            checks.append({"ten": name, "ok": True, "ms": round(1000 * (time.monotonic() - t0))})
        except OSError as e:
            checks.append({"ten": name, "ok": False, "loi": type(e).__name__})
    usage = shutil.disk_usage(token_store.DATA)
    count = lambda sub: sum(len(fs) for _, _, fs in os.walk(os.path.join(store.ROOT, sub)))
    return {"thanh_phan": checks, "o_dia_trong_gb": round(usage.free / 1e9, 1), "o_dia_dung_pct": round(100 * usage.used / usage.total),
            "file_cach_ly": count("quarantine"), "file_cho_du_bo": count("staging"), "ghi_chu": "chỉ kiểm kết nối TCP, không gọi API đối tác"}


def _send(h, code, body, ctype="application/json"):
    data = body if isinstance(body, bytes) else json.dumps(body, ensure_ascii=False).encode()
    h.send_response(code)
    h.send_header("Content-Type", f"{ctype}; charset=utf-8")
    h.send_header("Content-Length", str(len(data)))
    h.send_header("Cache-Control", "no-store")
    h.end_headers()
    h.wfile.write(data)


def handle(h, method: str) -> None:
    """h = BaseHTTPRequestHandler đang xử lý yêu cầu có đường dẫn /quan-tri..."""
    key = os.environ.get("ADMIN_PROXY_KEY", "")
    if not key:
        return _send(h, 503, {"status": "error", "reason": "quản trị chưa bật: đặt ADMIN_PROXY_KEY (chạy scripts/setup/generate-gateway-certs.sh)"})
    if not hmac.compare_digest(h.headers.get("X-Admin-Key", ""), key):
        return _send(h, 403, {"status": "denied", "reason": "chỉ truy cập qua gateway"})
    actor = (h.headers.get("X-Remote-User") or "?")[:40]
    name = h.path.split("?", 1)[0].removeprefix("/quan-tri").lstrip("/")
    query = dict(p.split("=", 1) for p in h.path.partition("?")[2].split("&") if "=" in p)
    if method == "GET":
        if name in STATIC:
            fname, ctype = STATIC[name]
            with open(os.path.join(HERE, "admin_page", fname), "rb") as f:
                return _send(h, 200, f.read(), ctype)
        routes = {"api/tong-quan": overview, "api/han-muc": limits, "api/tinh-trang": health,
                  "api/dong-bo": admin_sync.overview, "api/luu-luong": lambda: traffic(min(max(int(query.get("gio", "24") or 24), 1), 168))}
        return _send(h, 200, routes[name]()) if name in routes else _send(h, 404, {"status": "rejected", "reason": "không có trang này"})
    if h.headers.get("X-Quan-Tri") != "1" or "application/json" not in h.headers.get("Content-Type", ""):
        return _send(h, 403, {"status": "denied", "reason": "thiếu X-Quan-Tri: 1 hoặc Content-Type JSON"})
    try:
        length = int(h.headers.get("Content-Length", "0"))
        body = json.loads(h.rfile.read(min(length, 4096)) or b"{}")
    except (ValueError, UnicodeDecodeError):
        return _send(h, 400, {"status": "rejected", "reason": "nội dung không phải JSON"})
    if name == "api/ma/tao":
        return _send(h, *create(str(body.get("nguon", "")), str(body.get("don_vi", "")), actor))
    if name == "api/dong-bo/token":
        return _send(h, *admin_sync.save_token(str(body.get("token", "")), str(body.get("refresh_token", "")), str(body.get("username", "")), actor))
    if name == "api/ma/thu-hoi":
        return _send(h, *revoke(str(body.get("id", "")), actor))
    _send(h, 404, {"status": "rejected", "reason": "không có thao tác này"})
