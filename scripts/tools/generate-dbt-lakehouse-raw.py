#!/usr/bin/env python3
"""Sinh tầng raw cho dbt-trino (lakehouse): src/dbt_lakehouse/models/raw/generated/

- Danh sách bảng + cột loại trừ: DÙNG LẠI từ scripts/tools/generate-dbt-raw-layer.py (một nguồn sự thật).
- Khóa chính: đọc từ Postgres nguồn (docker exec) để đối chiếu mẫu (reconcile) theo khóa.
- Mỗi model: select_except(nguồn qua catalog src_ioc) + post_hook reconcile -> gov.recon_result.
- Biểu phẳng: raw_bieu_so_lieu__<kho> unpivot bằng pass-through Postgres.
Chạy lại khi thêm bảng: python3 scripts/tools/generate-dbt-lakehouse-raw.py
"""
import importlib.util
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src" / "dbt_lakehouse" / "models" / "raw" / "generated"

spec = importlib.util.spec_from_file_location("legacy", ROOT / "scripts" / "tools" / "generate-dbt-raw-layer.py")
legacy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(legacy)
RAW_TABLES, EXCLUDE, BIEU_KHO = legacy.RAW_TABLES, legacy.EXCLUDE, legacy.BIEU_KHO

PK_SQL = """select n.nspname || '.' || c.relname || '|' ||
  string_agg(lower(a.attname), ',' order by array_position(i.indkey::int[], a.attnum::int))
from pg_index i join pg_class c on c.oid = i.indrelid join pg_namespace n on n.oid = c.relnamespace
join pg_attribute a on a.attrelid = c.oid and a.attnum = any(i.indkey)
where i.indisprimary group by n.nspname, c.relname"""


def primary_keys() -> dict:
    out = subprocess.run(["docker", "exec", "ioc-laocai-pg18", "psql", "-U", "postgres", "-d", "ioc_laocai",
                          "-At", "-c", PK_SQL], check=True, capture_output=True, text=True).stdout
    return {line.split("|")[0]: line.split("|")[1].split(",") for line in out.splitlines() if "|" in line}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.sql"):
        old.unlink()
    pks = primary_keys()
    src = ["version: 2", "", "# SINH TỰ ĐỘNG bởi scripts/tools/generate-dbt-lakehouse-raw.py — đừng sửa tay.",
           "# Nguồn IOC qua catalog Trino src_ioc (đi qua gateway, role dwh_reader chỉ đọc).", "", "sources:"]
    n = 0
    for schema, tables in RAW_TABLES.items():
        src += [f"  - name: src_ioc__{schema}", "    database: src_ioc", f"    schema: {schema}", "    tables:"]
        for t in tables:
            tl = t.lower()
            src.append(f"      - name: {tl}")
            excl = [c.lower() for c in EXCLUDE.get((schema, t), [])]
            key = pks.get(f"{schema}.{t}", [])
            ref = f"source('src_ioc__{schema}', '{tl}')"
            body = (f"{{{{ config(alias='{schema}__{tl}', "
                    f"post_hook=\"{{{{ reconcile({ref}, {key!r}) }}}}\") }}}}\n"
                    f"{{{{ select_except({ref}, {excl!r}) }}}}\n")
            (OUT / f"raw_{schema}__{tl}.sql").write_text(body, encoding="utf-8")
            n += 1
    for kho in BIEU_KHO:
        lbl = f"pg passthrough ioc_{kho}_bieu"
        body = (f"{{{{ config(alias='bieu_so_lieu__{kho}', "
                f"post_hook=\"{{{{ reconcile(bieu_passthrough_from('{kho}'), [], src_label='{lbl}') }}}}\") }}}}\n"
                "-- Unpivot toàn bộ biểu phẳng của kho, chạy trên Postgres nguồn (pass-through)\n"
                "select *, current_timestamp as _loaded_at, '{{ invocation_id }}' as _run_id, 'snapshot' as _op\n"
                f"from {{{{ bieu_passthrough_from('{kho}') }}}}\n")
        (OUT / f"raw_bieu_so_lieu__{kho}.sql").write_text(body, encoding="utf-8")
        n += 1
    (OUT / "_sources.yml").write_text("\n".join(src) + "\n", encoding="utf-8")
    print(f"Đã sinh {n} model raw (+ _sources.yml); bảng có khóa chính để so mẫu: "
          f"{sum(1 for s, ts in RAW_TABLES.items() for t in ts if f'{s}.{t}' in pks)}")


if __name__ == "__main__":
    main()
