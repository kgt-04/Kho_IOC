#!/usr/bin/env python3
"""Sinh tầng raw cho dbt-trino (lakehouse): src/dbt_lakehouse/models/raw/generated/

- Danh sách bảng + cột loại trừ: DÙNG LẠI từ scripts/tools/generate-dbt-raw-layer.py (một nguồn sự thật).
- Khóa chính: đọc từ Postgres nguồn (docker exec) để đối chiếu mẫu (reconcile) theo khóa.
- Mỗi model: select_except(nguồn qua catalog src_ioc) + post_hook reconcile -> gov.recon_result.
- Cách nạp (full / incremental_watermark / append): scripts/tools/lakehouse-raw-load-modes.json.
- Biểu phẳng: raw_bieu_so_lieu__<kho> unpivot bằng pass-through Postgres.
Chạy lại khi thêm bảng: python3 scripts/tools/generate-dbt-lakehouse-raw.py
"""
import importlib.util
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src" / "dbt_lakehouse" / "models" / "raw" / "generated"
MODES_FILE = ROOT / "scripts" / "tools" / "lakehouse-raw-load-modes.json"
sys.dont_write_bytecode = True

spec = importlib.util.spec_from_file_location("legacy", ROOT / "scripts" / "tools" / "generate-dbt-raw-layer.py")
legacy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(legacy)
RAW_TABLES, EXCLUDE, BIEU_KHO = legacy.RAW_TABLES, legacy.EXCLUDE, legacy.BIEU_KHO

# Phần nguồn mở rộng (schema/bảng/kho biểu mới + cột cá nhân bị loại) do scripts/tools/discover-extra-raw.py sinh sau mỗi lần nạp dump mới
EXTRA_FILE = ROOT / "scripts" / "tools" / "lakehouse-extra-raw.json"
if EXTRA_FILE.exists():
    _extra = json.loads(EXTRA_FILE.read_text(encoding="utf-8"))
    RAW_TABLES = {**RAW_TABLES}
    for _s, _ts in _extra["schemas"].items():
        RAW_TABLES[_s] = list(RAW_TABLES.get(_s, [])) + [t for t in _ts if t not in RAW_TABLES.get(_s, [])]
    BIEU_KHO = list(BIEU_KHO) + [k for k in _extra["bieu_kho_moi"] if k not in BIEU_KHO]
    EXCLUDE = {**EXCLUDE, **{tuple(k.split(".", 1)): v for k, v in _extra["exclude"].items()}}


def sname(schema: str) -> str:
    """Tên an toàn cho model/alias/DAG (schema 'kho-ioc' -> 'kho_ioc'); tên schema thật vẫn dùng cho nguồn."""
    return schema.replace("-", "_")

PK_SQL = """select n.nspname || '.' || c.relname || '|' ||
  string_agg(lower(a.attname), ',' order by array_position(i.indkey::int[], a.attnum::int))
from pg_index i join pg_class c on c.oid = i.indrelid join pg_namespace n on n.oid = c.relnamespace
join pg_attribute a on a.attrelid = c.oid and a.attnum = any(i.indkey)
where i.indisprimary group by n.nspname, c.relname"""


NOT_NULL_SQL = """select table_schema || '.' || table_name || '.' || column_name
from information_schema.columns where is_nullable = 'NO' and data_type like 'timestamp%'"""


def source_query(sql: str) -> str:
    """Truy vấn CHỈ ĐỌC trên Postgres nguồn."""
    return subprocess.run(["docker", "exec", "-e", "PGOPTIONS=-c default_transaction_read_only=on", "ioc-laocai-pg18",
                           "psql", "-U", "postgres", "-d", "ioc_laocai", "-At", "-c", sql],
                          check=True, capture_output=True, text=True).stdout


def load_modes(pks: dict) -> dict:
    """{schema.bảng: (kiểu, khóa, cột mốc)}; dừng nếu nguồn không còn thỏa khóa chính + mốc NOT NULL."""
    cfg = json.loads(MODES_FILE.read_text(encoding="utf-8"))
    not_null = set(source_query(NOT_NULL_SQL).split())
    known = {f"{s}.{t}" for s, ts in RAW_TABLES.items() for t in ts}
    modes = {}
    for mode in ("incremental_watermark", "append"):
        for name, c in cfg[mode].items():
            if name not in known or pks.get(name) != [c["key"]] or f"{name}.{c['column']}" not in not_null:
                sys.exit(f"{MODES_FILE.name}: {name} không thỏa (có trong RAW_TABLES, khóa chính = {c['key']}, "
                         f"{c['column']} NOT NULL)")
            modes[name] = (mode, c["key"], c["column"])
    return modes


def cdc_switch(alias: str) -> str:
    """4 bảng báo cáo của kho stc đã có CDC liên tục (dbt var cdc_enabled) thì không nạp batch."""
    table = alias.removeprefix("public__")
    return f"enabled=not (var('cdc_enabled', false) and '{table}' in var('cdc_tables', [])), " if alias.startswith("public__report_") else ""


def table_model(alias: str, ref: str, excl: list, key: list, mode: tuple | None) -> str:
    sw = cdc_switch(alias)
    if mode is None:
        return (f"{{{{ config(alias='{alias}', {sw}post_hook=\"{{{{ reconcile({ref}, {key!r}) }}}}\") }}}}\n"
                f"{{{{ select_except({ref}, {excl!r}) }}}}\n")
    kind, k, wm = mode
    watermark = kind == "incremental_watermark"
    hooks = [f"{{{{ raw_delete_missing_keys({ref}, '{k}') }}}}"] if watermark else []
    hooks.append(f"{{{{ reconcile_incremental({ref}, '{k}', '{wm}') }}}}")
    strategy = "merge" if watermark else "append"
    return (f"-- Cách nạp: {kind} (khóa {k}, mốc {wm})\n"
            f"{{{{ config(alias='{alias}', {sw}materialized='incremental', incremental_strategy='{strategy}', unique_key='{k}',\n"
            "    on_schema_change='append_new_columns', views_enabled=false,\n"
            "    full_refresh=(true if var('full_refresh', false) else none),\n"
            f"    post_hook=[{', '.join(chr(34) + h + chr(34) for h in hooks)}]) }}}}\n"
            f"{{{{ select_except({ref}, {excl!r}) }}}}\n"
            f"{{{{ raw_delta_filter({ref}, '{k}', '{wm}', '{'watermark' if watermark else 'append'}') }}}}\n")


def primary_keys() -> dict:
    out = source_query(PK_SQL)
    return {line.split("|")[0]: line.split("|")[1].split(",") for line in out.splitlines() if "|" in line}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pks = primary_keys()
    modes = load_modes(pks)
    for old in OUT.glob("*.sql"):
        old.unlink()
    src = ["version: 2", "", "# SINH TỰ ĐỘNG bởi scripts/tools/generate-dbt-lakehouse-raw.py — đừng sửa tay.",
           "# Nguồn IOC qua catalog Trino src_ioc (đi qua gateway, role dwh_reader chỉ đọc).", "", "sources:"]
    n = 0
    for schema, tables in RAW_TABLES.items():
        sn = sname(schema)
        src += [f"  - name: src_ioc__{sn}", "    database: src_ioc", f"    schema: {schema}", "    tables:"]
        for t in tables:
            tl = t.lower()
            src.append(f"      - name: {tl}")
            excl = [c.lower() for c in EXCLUDE.get((schema, t), [])]
            key = pks.get(f"{schema}.{t}", [])
            if any(k.lower() in excl for k in key):     # khóa chứa cột bị loại (vd. cap_tren.nguoi_duyet.user_name): đích không có cột này -> bỏ so mẫu theo khóa, chỉ đối chiếu số dòng và checksum
                key = []
            ref = f"source('src_ioc__{sn}', '{tl}')"
            body = table_model(f"{sn}__{tl}", ref, excl, key, modes.get(f"{schema}.{t}"))
            (OUT / f"raw_{sn}__{tl}.sql").write_text(body, encoding="utf-8")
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
          f"{sum(1 for s, ts in RAW_TABLES.items() for t in ts if f'{s}.{t}' in pks)}; nạp tăng dần: {len(modes)}")


if __name__ == "__main__":
    main()
