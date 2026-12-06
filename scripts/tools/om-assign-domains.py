#!/usr/bin/env python3
"""Gán Domain theo lĩnh vực mart và nhãn "chưa dùng ở tầng sau" cho bảng raw trong OpenMetadata. Idempotent.

  python3 scripts/tools/om-assign-domains.py          (chạy sau om-ingest.sh trino)

Biến môi trường tùy chọn: OM_URL, OM_ADMIN_PASSWORD (mặc định mật khẩu admin cài đặt sẵn). Không in token.
Phân nhóm lấy từ src/airflow/dags/lakehouse_dag_groups.py (manifest dbt) nên khớp với các DAG mart_*.
"""
import base64
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
os.environ.setdefault("DBT_PROJECT_DIR", str(ROOT / "src" / "dbt_lakehouse"))
sys.path.insert(0, str(ROOT / "src" / "airflow" / "dags"))

import lakehouse_dag_groups as groups  # noqa: E402

OM = os.getenv("OM_URL", "http://127.0.0.1:8585") + "/api/v1"
SERVICE_DB = "ioc-trino.iceberg"
CLASSIFICATION, TAG = "SuDungDuLieu", "ChuaDungOTangSau"
DOMAINS = {
    "chat_luong_du_lieu": "Chất lượng dữ liệu",
    "chi_tieu": "Chỉ tiêu",
    "dieu_hanh": "Điều hành",
    "hoat_dong": "Hoạt động người dùng",
    "moi_truong": "Môi trường",
    "tai_san_cong": "Tài sản công",
    "tien_do_bieu": "Tiến độ biểu",
}
token = ""


def call(method: str, path: str, body=None, content_type="application/json"):
    headers = {"Content-Type": content_type}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(OM + path, method=method, headers=headers,
                                 data=None if body is None else json.dumps(body).encode())
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        raise SystemExit(f"{method} {path}: HTTP {e.code} {e.read().decode()[:400]}")


def tables_of(schema: str) -> list[dict]:
    return call("GET", f"/tables?databaseSchema={SERVICE_DB}.{schema}&limit=1000&fields=tags,domains")["data"]


def main() -> None:
    global token
    password = base64.b64encode(os.getenv("OM_ADMIN_PASSWORD", "admin").encode()).decode()
    token = call("POST", "/users/login", {"email": "admin@open-metadata.org", "password": password})["accessToken"]

    grouped = groups.grouped()
    missing = {d.removeprefix(groups.MART_PREFIX) for d in grouped if d.startswith(groups.MART_PREFIX)} - set(DOMAINS)
    if missing:
        raise SystemExit(f"Thiếu tên Domain cho lĩnh vực mart: {sorted(missing)}")

    for key, label in DOMAINS.items():
        dag_id = groups.MART_PREFIX + key
        if dag_id not in grouped:
            continue
        call("PUT", "/domains", {"name": key, "displayName": label, "domainType": "Consumer-aligned",
                                 "description": f"Lĩnh vực mart `{key}`: dữ liệu do DAG `{dag_id}` dựng và công bố."})
        schemas = [dag_id] + (["dq"] if dag_id == groups.DQ_MART_DAG else [])
        tables = [t for s in schemas for t in tables_of(s)]
        if tables:
            result = call("PUT", f"/domains/{key}/assets/add",
                          {"assets": [{"id": t["id"], "type": "table"} for t in tables]})
            if result.get("numberOfRowsFailed"):
                raise SystemExit(f"Gán domain {key} lỗi: {json.dumps(result)[:400]}")
        assigned = sum(any(d["name"] == key for d in t.get("domains") or []) for s in schemas for t in tables_of(s))
        print(f"Domain {key:22} bảng={len(tables):2} đã gán={assigned}")
        if assigned != len(tables):
            raise SystemExit(f"Domain {key}: gán thiếu")

    call("PUT", "/classifications", {"name": CLASSIFICATION, "description": "Mức độ được sử dụng của bảng"})
    call("PUT", "/tags", {"classification": CLASSIFICATION, "name": TAG,
                          "description": "Bảng raw chưa model dbt nào phía sau dùng tới (vẫn nạp hằng đêm)."})
    fqn = f"{CLASSIFICATION}.{TAG}"
    unused = {groups.nodes()[k]["alias"] for k in groups.nodes()
              if groups.nodes()[k]["name"] in groups.unused_raw_models() and k.startswith("model.")}
    raw = {t["name"]: t for t in tables_of("raw")}
    added = removed = 0
    for name, table in raw.items():
        tags = table.get("tags") or []
        has = [i for i, t in enumerate(tags) if t["tagFQN"] == fqn]
        if name in unused and not has:
            patch = [{"op": "add", "path": "/tags/-" if tags else "/tags", "value": None}]
            value = {"tagFQN": fqn, "source": "Classification", "labelType": "Manual", "state": "Confirmed"}
            patch[0]["value"] = value if tags else [value]
            added += 1
        elif name not in unused and has:
            patch = [{"op": "remove", "path": f"/tags/{has[0]}"}]
            removed += 1
        else:
            continue
        call("PATCH", f"/tables/{table['id']}", patch, "application/json-patch+json")
    tagged = sum(any(t["tagFQN"] == fqn for t in x.get("tags") or []) for x in tables_of("raw"))
    print(f"Nhãn {fqn}: model chưa dùng={len(unused)}, bảng có trong OM={len(unused & set(raw))}, "
          f"đang gắn={tagged} (thêm {added}, gỡ {removed})")
    not_in_om = sorted(unused - set(raw))
    if not_in_om:
        print("Chưa có trong OpenMetadata (chạy om-ingest.sh trino):", ", ".join(not_in_om))


if __name__ == "__main__":
    main()
