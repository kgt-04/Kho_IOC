#!/usr/bin/env python3
"""Đẩy dữ liệu mẫu (tối đa OM_SAMPLE_ROWS dòng) của mart_* và dwh vào OpenMetadata, LOẠI cột nhạy cảm.

  set -a; . ./.env; set +a; python3 scripts/tools/om-push-sample-data.py      (chỉ SELECT trên Trino)

Cột bị loại không được SELECT nên giá trị không rời Trino. Biến: TRINO_ADMIN_PASSWORD (bắt buộc).
"""
import base64
import importlib
import json
import os
import re
import ssl
import sys
import urllib.request
from pathlib import Path

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

ROOT = Path(__file__).resolve().parents[2]
LIMIT = int(os.getenv("OM_SAMPLE_ROWS", "20"))
# Tên người, tài khoản, người duyệt/gửi, liên hệ, và cột văn bản tự do có thể chứa tên người.
SENSITIVE = re.compile(r"display_?name|user_?name|user_id|ho_ten|(?<!so_)nguoi|duyet_boi|chu_duyet|_by$|ma_can_bo|"
                       r"email|phone|dien_thoai|dia_chi|cccd|trich_yeu|nguyen_nhan|gia_tri_chu", re.I)
TLS = ssl.create_default_context(cafile=str(ROOT / "infra/trino/secrets/trino-cert.pem"))


def trino(sql):
    auth = base64.b64encode(f"admin:{os.environ['TRINO_ADMIN_PASSWORD']}".encode()).decode()
    headers = {"Authorization": f"Basic {auth}", "X-Trino-User": "admin"}
    req = urllib.request.Request("https://localhost:8443/v1/statement", data=sql.encode(), headers=headers)
    rows = []
    while req:
        with urllib.request.urlopen(req, timeout=120, context=TLS) as r:
            page = json.loads(r.read())
        if "error" in page:
            raise RuntimeError(page["error"]["message"])
        rows += page.get("data", [])
        req = urllib.request.Request(page["nextUri"], headers=headers) if "nextUri" in page else None
    return rows


def main():
    done = empty = 0
    excluded, failed = {}, []
    tables = om.listing("/tables?database=ioc-trino.iceberg&fields=columns")
    for t in tables:
        schema, name = t["fullyQualifiedName"].split(".")[-2:]
        if not (schema.startswith("mart_") or schema == "dwh"):
            continue
        cols = [c["name"] for c in t["columns"] if not SENSITIVE.search(c["name"])]
        skipped = [c["name"] for c in t["columns"] if SENSITIVE.search(c["name"])]
        if skipped:
            excluded[f"{schema}.{name}"] = skipped
        if not cols:
            continue
        try:
            rows = trino(f'SELECT {", ".join(chr(34) + c + chr(34) for c in cols)} '
                         f'FROM iceberg."{schema}"."{name}" LIMIT {LIMIT}')
        except Exception as e:  # một bảng lỗi không chặn các bảng còn lại
            failed.append(f"{schema}.{name}: {str(e)[:150]}")
            continue
        if not rows:
            empty += 1
            continue
        om.call("PUT", f"/tables/{t['id']}/sampleData", {"columns": cols, "rows": rows})
        done += 1
    for key, value in sorted(excluded.items()):
        print(f"loại cột {key}: {', '.join(value)}")
    print(f"Sample data: đã đẩy={done} bảng, bảng rỗng={empty}, lỗi={len(failed)}, bảng có cột bị loại={len(excluded)}")
    if failed:
        raise SystemExit("\n".join(failed))


if __name__ == "__main__":
    main()
