#!/usr/bin/env python3
"""Dựng Apache Superset bằng REST API (idempotent): kết nối Trino (user bi, chỉ đọc mart_*), dataset ảo theo SQL,
chart cho từng card, 7 dashboard, vai trò chỉ-xem + user viewer. Chạy lại = làm mới nội dung do script quản lý
(dataset `ioc_d*`, dashboard slug `ioc-d*`). In số lỗi; thoát mã 1 nếu có lỗi.

  cd /home/thanh/UAT_cmc && set -a && . ./.env && set +a
  python3 scripts/bi/provision-superset.py            # SUPERSET_URL mặc định http://127.0.0.1:8088

Biến môi trường: SUPERSET_ADMIN_PASSWORD, TRINO_BI_PASSWORD, SUPERSET_VIEWER_PASSWORD (bắt buộc);
SUPERSET_ADMIN_USER (mặc định admin), SUPERSET_VIEWER_USER (mặc định viewer).
"""
import http.cookiejar
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from superset_charts import build_chart, layout, query_context, specs  # noqa: E402
from superset_roles import ensure_viewer  # noqa: E402

URL = os.environ.get("SUPERSET_URL", "http://127.0.0.1:8088").rstrip("/")
ADMIN = os.environ.get("SUPERSET_ADMIN_USER", "admin")
ADMIN_PW = os.environ["SUPERSET_ADMIN_PASSWORD"]
BI_PW = os.environ["TRINO_BI_PASSWORD"]
DB_NAME = "IOC Lakehouse (Trino)"
# Trino HTTPS: kiểm chứng chứng chỉ (CN/SAN = trino) bằng file mount trong container Superset
TRINO_URI = f"trino://bi:{urllib.parse.quote(BI_PW, safe='')}@trino:8443/iceberg"
TRINO_EXTRA = {"engine_params": {"connect_args": {"http_scheme": "https", "verify": "/etc/trino-ca/trino-cert.pem"}}}

jar = http.cookiejar.CookieJar()
opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
hdr = {"Content-Type": "application/json", "Referer": URL}
errors = 0


def api(method, path, body=None, query=None, allow=()):
    u = URL + path + (("?q=" + urllib.parse.quote(query, safe="(),:!'_")) if query else "")
    h = dict(hdr)
    if body is None:  # GET/DELETE không có thân: không gửi Content-Type JSON (Superset trả 400)
        h.pop("Content-Type")
    req = urllib.request.Request(u, method=method, headers=h,
                                 data=json.dumps(body).encode() if body is not None else None)
    try:
        with opener.open(req, timeout=180) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        if e.code in allow:
            return None
        sys.exit(f"HTTP {e.code} {method} {path}: {e.read().decode()[:500]}")


def login():
    for _ in range(90):  # chờ Superset sẵn sàng (init DB lần đầu ~1-3 phút)
        try:
            with opener.open(URL + "/health", timeout=10):
                break
        except (urllib.error.URLError, OSError):
            time.sleep(4)
    else:
        sys.exit("Superset chưa sẵn sàng")
    tok = api("POST", "/api/v1/security/login",
              {"username": ADMIN, "password": ADMIN_PW, "provider": "db", "refresh": True})["access_token"]
    hdr["Authorization"] = "Bearer " + tok
    hdr["X-CSRFToken"] = api("GET", "/api/v1/security/csrf_token/")["result"]


def find(kind, col, val, opr="eq"):
    return api("GET", f"/api/v1/{kind}/", query=f"(filters:!((col:{col},opr:{opr},value:'{val}')),page_size:500)")["result"]


def ensure_database():
    body = {"database_name": DB_NAME, "sqlalchemy_uri": TRINO_URI, "expose_in_sqllab": True,
            "allow_dml": False, "extra": json.dumps(TRINO_EXTRA)}
    cur = find("database", "database_name", DB_NAME)
    if cur:
        api("PUT", f"/api/v1/database/{cur[0]['id']}", body)
        return cur[0]["id"]
    return api("POST", "/api/v1/database/", body)["id"]


def cleanup(only=None):
    """only = số dashboard: chỉ xóa/dựng lại đúng dashboard đó (giữ nguyên id các dashboard khác)."""
    for d in [x for x in find("dashboard", "slug", f"ioc-d{only or ''}", "sw")]:
        api("DELETE", f"/api/v1/dashboard/{d['id']}")
    datasets = find("dataset", "table_name", f"ioc_d{only}_" if only else "ioc_d", "sw")
    ids = {d["id"] for d in datasets}
    for c in api("GET", "/api/v1/chart/", query="(page_size:500)")["result"]:
        if (c.get("datasource_id") in ids) and c.get("datasource_type") == "table":
            api("DELETE", f"/api/v1/chart/{c['id']}", allow=(404,))
    for d in datasets:
        api("DELETE", f"/api/v1/dataset/{d['id']}", allow=(404,))


def make_dataset(db_id, name, sql, desc):
    ds = api("POST", "/api/v1/dataset/", {"database": db_id, "table_name": name, "sql": sql, "owners": []})
    api("PUT", f"/api/v1/dataset/{ds['id']}", {"description": desc})
    info = api("GET", f"/api/v1/dataset/{ds['id']}")["result"]
    cols = [(c["column_name"], c.get("type") or "") for c in info["columns"]]
    for c in info["columns"]:  # cột ngày/giờ để Superset dựng trục thời gian
        if c.get("type", "").lower().startswith(("date", "timestamp")) and not c.get("is_dttm"):
            c["is_dttm"] = True
    api("PUT", f"/api/v1/dataset/{ds['id']}?override_columns=false", {"columns": [
        {"id": c["id"], "column_name": c["column_name"], "type": c.get("type"), "is_dttm": c.get("is_dttm", False)}
        for c in info["columns"]]})
    return ds["id"], cols, f"[{DB_NAME}].[{name}](id:{ds['id']})"


def main():
    global errors
    login()
    db_id = ensure_database()
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    cleanup(only)
    all_ds = []
    for di, dname, cards in specs():
        if only and di != only:
            continue
        print(f"Dashboard {dname}")
        dash = api("POST", "/api/v1/dashboard/", {"dashboard_title": dname, "slug": f"ioc-d{di}", "published": True})
        items = []
        for ci, card in cards:
            try:
                ds_id, cols, perm = make_dataset(db_id, f"ioc_d{di}_c{ci:02d}", card["sql"], card["name"])
                all_ds.append(perm)
                viz, params, q = build_chart(card, cols)
                qc = query_context(ds_id, params, q)
                ch = api("POST", "/api/v1/chart/", {
                    "slice_name": card["name"], "viz_type": viz, "datasource_id": ds_id, "datasource_type": "table",
                    "params": json.dumps({**params, "datasource": f"{ds_id}__table"}),
                    "query_context": json.dumps(qc), "dashboards": [dash["id"]]})
                res = api("GET", f"/api/v1/chart/{ch['id']}/data/")["result"][0]
                bad = res.get("status") != "success" or res.get("error")
                errors += bool(bad)
                print(f"  {'LỖI ' + str(res.get('error'))[:150] if bad else 'ok'}  [{res.get('rowcount', 0):>4} dòng] {card['name']}")
                items.append((ch["id"], card["name"], card))
            except SystemExit as e:  # lỗi API 1 card không làm hỏng cả lô
                errors += 1
                print(f"  LỖI {card['name']}: {e}")
        api("PUT", f"/api/v1/dashboard/{dash['id']}", {"position_json": layout(dname, items)})
        print(f"  -> {URL}/superset/dashboard/ioc-d{di}/")
    if only:  # quyền xem của viewer tính trên MỌI dataset ioc_d*, không chỉ dashboard vừa dựng
        rows = api("GET", "/api/v1/dataset/", query="(page_size:500)")["result"]
        all_ds = [f"[{DB_NAME}].[{d['table_name']}](id:{d['id']})" for d in rows if d["table_name"].startswith("ioc_d")]
    ensure_viewer(api, find, all_ds)
    print(f"\nXong. Lỗi: {errors}")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
