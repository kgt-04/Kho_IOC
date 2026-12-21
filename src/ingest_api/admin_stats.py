"""Thống kê cho cổng quản trị gateway: đọc nhật ký của ingest-api và nhật ký JSON của Nginx, đọc cấu hình hạn mức.

Chỉ stdlib và hàm thuần (nhận dữ liệu, trả kết quả) để kiểm thử được mà không cần chạy dịch vụ.
Nhật ký Nginx KHÔNG chứa header Authorization/X-Partner-Key và đã cắt query string (xem infra/gateway/nginx.conf).
"""
import json
import os
import re
from collections import Counter, defaultdict
from datetime import datetime

ROUTES = (("/ingest/", "ingest"), ("/video/", "video"), ("/trang-thai", "trang-thai"),
          ("/quan-tri", "quan-tri"), ("/iot-partner/", "iot-partner"), ("/health", "health"))
LOG_DAY = re.compile(r"^access-(\d{4}-\d{2}-\d{2})\.jsonl$")


def parse_time(text):
    try:
        return datetime.fromisoformat(text)
    except (TypeError, ValueError):
        return None


def tail_jsonl(path, max_bytes=8 << 20):
    """Các dòng JSON cuối file (đọc tối đa max_bytes; bỏ dòng đầu bị cắt dở)."""
    try:
        size = os.path.getsize(path)
        with open(path, "rb") as f:
            if size > max_bytes:
                f.seek(size - max_bytes)
                f.readline()
            data = f.read().decode("utf-8", "replace")
    except OSError:
        return []
    rows = []
    for line in data.splitlines():
        try:
            rows.append(json.loads(line))
        except ValueError:
            pass
    return rows


def unit_stats(rows, since):
    """Theo từng mã (token_id): số lần theo trạng thái, lần cuối, file cuối. Bỏ qua sự kiện cấp/thu hồi mã."""
    out = defaultdict(lambda: {"tong": 0, "trang_thai": Counter(), "cuoi": None, "file_cuoi": None})
    for r in rows:
        tid, t = r.get("token_id"), parse_time(r.get("time"))
        if not tid or not t or t < since or str(r.get("status", "")).startswith("token_"):
            continue
        s = out[tid]
        s["tong"] += 1
        s["trang_thai"][r.get("status", "?")] += 1
        if not s["cuoi"] or r["time"] > s["cuoi"]:
            s["cuoi"], s["file_cuoi"] = r["time"], r.get("file")
    return {k: {**v, "trang_thai": dict(v["trang_thai"])} for k, v in out.items()}


def route_group(path: str) -> str:
    for prefix, name in ROUTES:
        if path.startswith(prefix):
            return name
    return "khac"


def percentile(values, p):
    if not values:
        return None
    values = sorted(values)   # nearest-rank: phần tử thứ ceil(p% * n)
    return values[min(len(values), max(1, -(-p * len(values) // 100))) - 1]


def gateway_stats(rows, since):
    """Tổng hợp nhật ký HTTP của Nginx từ mốc `since`: theo nhóm route, mã trạng thái, độ trễ, IP, theo giờ."""
    by_route, codes, clients, hourly, durations = Counter(), Counter(), Counter(), Counter(), []
    total = 0
    for r in rows:
        t = parse_time(r.get("time"))
        if r.get("type") != "http" or not t or t < since or r.get("path") == "/health":
            continue
        total += 1
        by_route[route_group(r.get("path", ""))] += 1
        codes[r.get("status")] += 1
        clients[r.get("client", "?")] += 1
        hourly[t.astimezone().strftime("%Y-%m-%dT%H")] += 1   # giờ địa phương (Nginx ghi giờ UTC)
        durations.append(float(r.get("duration") or 0))
    return {"tong": total, "theo_route": dict(by_route), "ma_trang_thai": {str(k): v for k, v in sorted(codes.items(), key=lambda kv: str(kv[0]))},
            "bi_han_muc_429": codes.get(429, 0), "bi_tu_choi_401_403": codes.get(401, 0) + codes.get(403, 0),
            "loi_5xx": sum(v for k, v in codes.items() if isinstance(k, int) and k >= 500),
            "do_tre_p50_ms": round(1000 * (percentile(durations, 50) or 0)), "do_tre_p95_ms": round(1000 * (percentile(durations, 95) or 0)),
            "ip_nhieu_nhat": clients.most_common(8), "theo_gio": sorted(hourly.items())}


def gateway_rows(log_dir, days=2):
    """Các dòng nhật ký Nginx của `days` ngày gần nhất (file access-YYYY-MM-DD.jsonl)."""
    try:
        names = sorted(n for n in os.listdir(log_dir) if LOG_DAY.match(n))[-days:]
    except OSError:
        return []
    return [r for n in names for r in tail_jsonl(os.path.join(log_dir, n), 24 << 20)]


def prune_logs(log_dir, keep_days, today):
    """Xóa file nhật ký Nginx cũ hơn keep_days ngày. Trả số file đã xóa."""
    removed = 0
    try:
        names = os.listdir(log_dir)
    except OSError:
        return 0
    for n in names:
        m = LOG_DAY.match(n)
        if m and (today - datetime.fromisoformat(m[1]).date()).days > keep_days:
            try:
                os.remove(os.path.join(log_dir, n))
                removed += 1
            except OSError:
                pass
    return removed


def _blocks(text):
    """[(đường dẫn location, nội dung khối)] bằng cách đếm ngoặc nhọn (đủ cho cấu hình của gateway)."""
    out = []
    for m in re.finditer(r"location\s+(?:=\s+)?(/\S*)\s*\{", text):
        depth, i = 1, m.end()
        while depth and i < len(text):
            depth += (text[i] == "{") - (text[i] == "}")
            i += 1
        out.append((m[1], text[m.end():i - 1]))
    return out


def parse_limits(nginx_conf: str, routes_conf: str, server_common: str = "") -> dict:
    """Vùng hạn mức (từ nginx.conf) và hạn mức/xác thực từng route (từ public-routes.conf)."""
    zones = {m[2]: {"khoa": m[1], "toc_do": m[4]} for m in
             re.finditer(r"limit_req_zone\s+(\S+)\s+zone=(\w+):(\w+)\s+rate=(\S+);", nginx_conf)}
    routes = []
    for path, body in _blocks(routes_conf):
        if path.startswith("@") or "return 301" in body and "limit_req" not in body:
            continue
        upstream = re.search(r"set\s+\$\w+\s+([\w.-]+:\d+);", body)
        methods = re.search(r"request_method\s+!~\s+\^\(([^)]*)\)\$", body)
        size = re.search(r"client_max_body_size\s+(\S+);", body)
        routes.append({"duong_dan": path, "phuong_thuc": methods[1] if methods else "tat ca",
                       "han_muc": [{"vung": z[0], "burst": int(z[1]), **zones.get(z[0], {})} for z in
                                   re.findall(r"limit_req\s+zone=(\w+)\s+burst=(\d+)", body)],
                       "mat_khau": "auth_basic" in body and "auth_basic off" not in body,
                       "dich": upstream[1] if upstream else None, "body_toi_da": size[1] if size else None})
    conn = re.search(r"limit_conn\s+(\w+)\s+(\d+);", server_common)
    return {"vung": zones, "route": routes, "ket_noi_toi_da_moi_ip": int(conn[2]) if conn else None}
