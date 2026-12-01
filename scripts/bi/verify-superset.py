#!/usr/bin/env python3
"""Kiểm chứng Superset: (1) mọi chart trả dữ liệu, (2) số liệu scalar/số dòng khớp ảnh chụp Metabase (JSON, tuỳ chọn),
(3) user viewer chỉ xem được, không sửa được.

  set -a; . ./.env; set +a
  python3 scripts/bi/verify-superset.py [metabase_snapshot.json]
"""
import http.cookiejar
import json
import os
import sys
import urllib.error
import urllib.request

URL = os.environ.get("SUPERSET_URL", "http://127.0.0.1:8088").rstrip("/")
snap = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else {}


def session(user, pw):
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
    h = {"Referer": URL}

    def call(method, path, body=None):
        hh = dict(h, **({"Content-Type": "application/json"} if body is not None else {}))
        r = urllib.request.Request(URL + path, method=method, headers=hh, data=json.dumps(body).encode() if body is not None else None)
        try:
            with op.open(r, timeout=120) as resp:
                return resp.status, json.loads(resp.read() or b"{}")
        except urllib.error.HTTPError as e:
            return e.code, {}
    s, t = call("POST", "/api/v1/security/login", {"username": user, "password": pw, "provider": "db"})
    h["Authorization"] = "Bearer " + t["access_token"]
    h["X-CSRFToken"] = call("GET", "/api/v1/security/csrf_token/")[1]["result"]
    return call


def num(v):
    try:
        return round(float(v), 2)
    except (TypeError, ValueError):
        return v


admin = session("admin", os.environ["SUPERSET_ADMIN_PASSWORD"])
charts = admin("GET", "/api/v1/chart/?q=(page_size:500)")[1]["result"]
bad = match = mism = 0
print(f"{len(charts)} chart")
for c in charts:
    st, d = admin("GET", f"/api/v1/chart/{c['id']}/data/")
    res = (d.get("result") or [{}])[0]
    ok = st == 200 and res.get("status") == "success" and res.get("rowcount", 0) > 0
    bad += not ok
    name = c["slice_name"]
    if not ok:
        print(f"  KHÔNG CÓ DỮ LIỆU: {name} (HTTP {st}, rows={res.get('rowcount')})")
    ref = snap.get(name)
    if ref and ok:
        rows = res["data"]
        if len(ref["cols"]) == 1 and len(ref["rows"]) == 1 and c["viz_type"] == "big_number_total":
            a, b = num(list(rows[0].values())[0]), num(ref["rows"][0][0])
            tag = "KHỚP" if a == b else "LỆCH"
            match += a == b
            mism += a != b
            print(f"  [{tag}] {name}: Superset={a} Metabase={b}")
        elif c["viz_type"] == "table":
            tag = "KHỚP" if len(rows) == len(ref["rows"]) else "LỆCH"
            match += tag == "KHỚP"
            mism += tag == "LỆCH"
            print(f"  [{tag}] {name}: dòng Superset={len(rows)} Metabase={len(ref['rows'])}")
print(f"Chart rỗng/lỗi: {bad}; khớp Metabase: {match}; lệch: {mism}")

v = session(os.environ.get("SUPERSET_VIEWER_USER", "viewer"), os.environ["SUPERSET_VIEWER_PASSWORD"])
cid = charts[0]["id"]
checks = [
    ("viewer đọc danh sách dashboard", v("GET", "/api/v1/dashboard/")[0], 200),
    ("viewer xem dữ liệu chart", v("GET", f"/api/v1/chart/{cid}/data/")[0], 200),
    ("viewer SỬA chart (PUT)", v("PUT", f"/api/v1/chart/{cid}", {"slice_name": "x"})[0], 403),
    ("viewer XÓA chart", v("DELETE", f"/api/v1/chart/{cid}")[0], 403),
    ("viewer TẠO dataset", v("POST", "/api/v1/dataset/", {"database": 1, "table_name": "x", "sql": "select 1"})[0], 403),
    ("viewer SỬA dashboard", v("PUT", "/api/v1/dashboard/1", {"dashboard_title": "x"})[0], 403),
    ("viewer chạy SQL Lab", v("POST", "/api/v1/sqllab/execute/", {"database_id": 1, "sql": "select 1"})[0], 403),
    ("viewer SỬA kết nối database", v("PUT", "/api/v1/database/1", {"database_name": "x"})[0], 403),
    ("viewer đọc danh sách user", v("GET", "/api/v1/security/users/")[0], 403),
]
fails = 0
for label, got, want in checks:
    fails += got != want
    print(f"  [{'ĐẠT' if got == want else 'SAI'}] {label}: HTTP {got} (mong đợi {want})")
dash = v("GET", "/api/v1/dashboard/")[1]
print("viewer thấy dashboard:", sorted(d["dashboard_title"] for d in dash.get("result", [])))
sys.exit(1 if (bad or mism or fails) else 0)
