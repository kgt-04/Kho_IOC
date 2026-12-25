#!/usr/bin/env python3
"""Sinh bộ lọc nạp Postgres NGUỒN cho OpenMetadata từ danh sách raw thật của repo (chạy TRƯỚC `om-ingest.sh postgres`).

Vì sao: om-trim-catalog.py chỉ giữ bảng nguồn ĐÃ có cạnh lineage tới raw, nên bảng mới (dump mới, nguồn mới) không bao giờ
vào được OM và không có lineage nguồn -> raw. Script này đảm bảo MỌI bảng nguồn có model raw đều được nạp.

  python3 scripts/tools/om-gen-postgres-filter.py [--apply]     (mặc định chạy thử, in số bảng sẽ thêm)

Nguồn sự thật: alias trong src/dbt_lakehouse/models/raw/**/*.sql (alias = <schema đổi '-' thành '_'>__<bảng viết thường>) đối chiếu
với information_schema của DB nguồn (docker exec, chỉ ĐỌC). Giữ nguyên mọi bảng đang có trên OM (hợp nhất, không bỏ bảng nào).
Ghi vào infra/openmetadata/ingest-postgres.yaml bằng chính hàm của om-trim-catalog.py. Không đụng dữ liệu.
"""
import importlib
import os
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
trim = importlib.import_module("om-trim-catalog")
om = trim.om
ROOT = Path(__file__).resolve().parents[2]
CONTAINER = os.getenv("SRC_PG_CONTAINER", "ioc-laocai-pg18")
REP_LIMIT = 8   # giữ trùng REP_LIMIT của om-add-lineage.py


def repo_aliases() -> set:
    out = set()
    for f in (ROOT / "src/dbt_lakehouse/models/raw").rglob("*.sql"):
        out |= set(re.findall(r"alias='([^']+)'", f.read_text(encoding="utf-8")))
    return out


def source_tables() -> list:
    sql = ("select table_schema || '|' || table_name from information_schema.tables where table_type='BASE TABLE' "
           "and table_schema not in ('pg_catalog','information_schema') and table_schema not like 'pg\\_%'")
    r = subprocess.run(["docker", "exec", CONTAINER, "psql", "-U", "postgres", "-d", "ioc_laocai", "-At", "-c", sql],
                       capture_output=True, text=True, timeout=120)
    if r.returncode:
        sys.exit("Không đọc được DB nguồn: " + r.stderr[:200])
    return [tuple(x.split("|", 1)) for x in r.stdout.split("\n") if "|" in x]


def main():
    aliases = repo_aliases()
    src = source_tables()
    new = {(s, t) for s, t in src if f"{s.replace('-', '_')}__{t.lower()}" in aliases}
    # Biểu phẳng: mỗi kho có raw bieu_so_lieu__<kho>; nối lineage cần _bieu, _cot và REP_LIMIT bảng đại diện của schema ioc_<kho>_bieu
    # (cùng quy tắc bieu_lineage trong om-add-lineage.py; các bảng biểu còn lại cố ý không nạp vào catalog)
    for a in aliases:
        if a.startswith("bieu_so_lieu__"):
            schema = f"ioc_{a.split('__')[1]}_bieu"
            tabs = sorted(t for s, t in src if s == schema)
            new |= {(schema, t) for t in tabs if t in ("_bieu", "_cot")}
            new |= {(schema, t) for t in [t for t in tabs if not t.startswith("_")][:REP_LIMIT]}
    have = set()
    for t in om.listing(f"/tables?database={trim.DB}"):
        s, n = (p.strip('"') for p in t["fullyQualifiedName"].split(".")[-2:])
        have.add((s, n))
    allt = sorted(new | have)
    print(f"model raw trong repo: {len(aliases)}; bảng nguồn khớp raw: {len(new)}; đang có trên OM: {len(have)}; "
          f"sau hợp nhất: {len(allt)} (thêm {len(set(allt) - have)})")
    if "--apply" not in sys.argv:
        print("Chạy thử: thêm --apply để ghi infra/openmetadata/ingest-postgres.yaml")
        return
    keep = [{"fullyQualifiedName": f"{trim.DB}.{s}.{n}"} for s, n in allt]
    trim.write_yaml(keep)
    print("Đã ghi", trim.YAML.relative_to(ROOT))


if __name__ == "__main__":
    main()