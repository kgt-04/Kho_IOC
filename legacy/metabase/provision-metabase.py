#!/usr/bin/env python3
"""Dựng Metabase tự động: tài khoản admin, kết nối lakehouse qua Trino (user bi, chỉ mart_*), collection,
câu hỏi (cards) và dashboard. Idempotent: chạy lại sẽ làm mới nội dung collection do script quản lý.

  set -a; . ./.env; set +a
  python3 scripts/bi/provision-metabase.py          # METABASE_URL mặc định http://localhost:3000

Biến môi trường: MB_ADMIN_PASSWORD, TRINO_BI_PASSWORD (bắt buộc); MB_ADMIN_EMAIL (tuỳ chọn).
"""
import json
import os
import sys
import time
import uuid
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(__file__))
from metabase_dashboards import DASHBOARDS, LOOKUP_CARDS  # noqa: E402

URL = os.environ.get("METABASE_URL", "http://localhost:3000").rstrip("/")
EMAIL = os.environ.get("MB_ADMIN_EMAIL", "admin@ioc-dwh.example.com")
ADMIN_PW = os.environ["MB_ADMIN_PASSWORD"]
BI_PW = os.environ["TRINO_BI_PASSWORD"]
DB_NAME = "IOC Lakehouse (Trino)"
COLLECTION = "IOC Lào Cai – UAT"
session = {"id": None}


def api(method, path, body=None, ok_404=False):
    req = urllib.request.Request(URL + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None)
    req.add_header("Content-Type", "application/json")
    if session["id"]:
        req.add_header("X-Metabase-Session", session["id"])
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        if ok_404 and e.code == 404:
            return None
        sys.exit(f"HTTP {e.code} {method} {path}: {e.read().decode()[:400]}")


def wait_ready():
    """Chờ Metabase khởi tạo xong (health trả 503 'initializing' trong lúc chạy migration)."""
    for _ in range(90):
        try:
            with urllib.request.urlopen(URL + "/api/health", timeout=10) as r:
                if json.loads(r.read()).get("status") == "ok":
                    return
        except (urllib.error.URLError, OSError, ValueError):
            pass
        time.sleep(4)
    sys.exit("Metabase chưa sẵn sàng sau 6 phút")


def login():
    props = api("GET", "/api/session/properties")
    token = props.get("setup-token")
    # Metabase vẫn trả setup-token sau khi đã có admin -> dựa vào has-user-setup
    if token and not props.get("has-user-setup"):
        print("Chưa setup -> tạo admin")
        res = api("POST", "/api/setup", {
            "token": token,
            "user": {"first_name": "IOC", "last_name": "Admin", "email": EMAIL, "password": ADMIN_PW,
                     "site_name": "IOC Lào Cai – UAT"},
            "prefs": {"site_name": "IOC Lào Cai – UAT", "site_locale": "en", "allow_tracking": False}})
        session["id"] = res["id"]
    else:
        session["id"] = api("POST", "/api/session", {"username": EMAIL, "password": ADMIN_PW})["id"]


def ensure_database():
    for d in api("GET", "/api/database")["data"]:
        if d["name"] == "Sample Database":
            api("DELETE", f"/api/database/{d['id']}")
    dbs = {d["name"]: d for d in api("GET", "/api/database")["data"]}
    if DB_NAME in dbs:
        db_id = dbs[DB_NAME]["id"]
    else:
        db_id = api("POST", "/api/database", {
            "engine": "starburst", "name": DB_NAME, "is_full_sync": True, "auto_run_queries": True,
            # Trino (lakehouse) bằng user `bi` (chỉ đọc mart_*). Chứng chỉ tự ký ở dev -> SSLVerification=NONE.
            "details": {"host": "trino", "port": 8443, "catalog": "iceberg", "user": "bi", "password": BI_PW,
                        "ssl": True, "additional-options": "SSLVerification=NONE"}})["id"]
    api("POST", f"/api/database/{db_id}/sync_schema")
    for _ in range(60):
        tables = api("GET", f"/api/database/{db_id}/metadata")["tables"]
        if len(tables) >= 10:
            print(f"DB id={db_id}: {len(tables)} bảng mart")
            return db_id
        time.sleep(3)
    sys.exit("Metabase chưa đồng bộ được schema gold")


def ensure_collection():
    cols = [c for c in api("GET", "/api/collection") if c.get("name") == COLLECTION and not c.get("archived")]
    cid = cols[0]["id"] if cols else api("POST", "/api/collection", {"name": COLLECTION})["id"]
    # làm mới: lưu trữ/xóa nội dung cũ
    for it in api("GET", f"/api/collection/{cid}/items")["data"]:
        if it["model"] == "dashboard":
            api("DELETE", f"/api/dashboard/{it['id']}")
        elif it["model"] == "card":
            api("PUT", f"/api/card/{it['id']}", {"archived": True})
    return cid


def make_card(db_id, cid, c, tags=None):
    native = {"query": c["sql"]}
    if tags:
        native["template-tags"] = {k: {"id": str(uuid.uuid4()), "name": k, "display-name": v[0],
                                       "type": "text", "default": v[1]} for k, v in tags.items()}
    card = api("POST", "/api/card", {
        "name": c["name"], "collection_id": cid, "display": c["display"],
        "visualization_settings": c.get("settings", {}),
        "dataset_query": {"database": db_id, "type": "native", "native": native}})
    res = api("POST", f"/api/card/{card['id']}/query")
    err = res.get("error") or res.get("data", {}).get("error")
    rows = len(res.get("data", {}).get("rows", []))
    print(f"  {'LỖI ' + str(err)[:150] if err else 'ok'}  [{rows:>4} dòng] {c['name']}")
    return card["id"], bool(err)


def layout(cards):
    """Xếp card trái->phải trên lưới 24 cột, xuống hàng khi hết chỗ."""
    out, x, y, row_h = [], 0, 0, 0
    for cid, c in cards:
        if x + c["w"] > 24:
            x, y, row_h = 0, y + row_h, 0
        out.append({"id": -(len(out) + 1), "card_id": cid, "row": y, "col": x, "size_x": c["w"],
                    "size_y": c["h"], "series": [], "visualization_settings": {}, "parameter_mappings": []})
        x += c["w"]
        row_h = max(row_h, c["h"])
    return out


def main():
    wait_ready()
    login()
    db_id = ensure_database()
    cid = ensure_collection()
    errors = 0
    for d in DASHBOARDS:
        print(f"Dashboard: {d['name']}")
        made = []
        for c in d["cards"]:
            card_id, bad = make_card(db_id, cid, c)
            errors += bad
            made.append((card_id, c))
        dash = api("POST", "/api/dashboard", {"name": d["name"], "collection_id": cid})
        api("PUT", f"/api/dashboard/{dash['id']}", {"dashcards": layout(made)})
        print(f"  -> {URL}/dashboard/{dash['id']}")
    print("Câu hỏi tra cứu:")
    for c in LOOKUP_CARDS:
        errors += make_card(db_id, cid, c, c["tags"])[1]
    print(f"\nXong. Collection: {URL}/collection/{cid}  | lỗi truy vấn: {errors}")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
