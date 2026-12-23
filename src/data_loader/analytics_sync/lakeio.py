"""Ghi tăng dần vào Iceberg (qua Trino) cho đồng bộ analytics: bảng raw.ext_sync__<csdl>__<bảng>, mọi cột varchar + cột kỹ thuật
_row_hash, _first_seen_at, _deleted_at. Chỉ CHÈN dòng mới và ĐÁNH DẤU dòng đã mất (không ghi đè bảng), nên chạy lại an toàn:
trước khi chèn luôn loại các hash đã có trong bảng.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import lakehouse_writer as lake  # noqa: E402
from crawl_names import slug  # noqa: E402

MAX_CHARS, MAX_ROWS = 600_000, 500
TECH = ("_row_hash", "_first_seen_at", "_deleted_at")


def table_name(alias: str, table: str) -> str:
    return f'iceberg.raw."ext_sync__{alias}__{slug(table, 60)}"'


def columns(rows) -> dict:
    """{tên gốc: tên cột an toàn} theo thứ tự xuất hiện; trùng tên thì thêm _2, _3."""
    out, seen = {}, set()
    for k in dict.fromkeys(k for r in rows for k in r):
        name = base = slug(k)[:100]
        n = 1
        while name in seen or name in TECH:
            n += 1
            name = f"{base}_{n}"
        seen.add(name)
        out[k] = name
    return out


def exists(cur, name: str) -> bool:
    schema, tbl = name.replace('"', "").split(".")[1:]
    return bool(lake.q(cur, f"select 1 from iceberg.information_schema.tables where table_schema='{schema}' and table_name='{tbl}'"))


def ensure(cur, name: str, cols: dict):
    if not exists(cur, name):
        defs = ", ".join(f'"{c}" varchar' for c in cols.values())
        lake.q(cur, f'create table {name} ({defs}, _row_hash varchar, _first_seen_at timestamp(6) with time zone, _deleted_at timestamp(6) with time zone)')
        return
    have = {r[0] for r in lake.q(cur, f"describe {name}")}
    for c in cols.values():
        if c not in have:
            lake.q(cur, f'alter table {name} add column "{c}" varchar')


def _in(hashes):
    return ", ".join("'" + h + "'" for h in hashes)


def existing(cur, name: str, hashes: list) -> set:
    found = set()
    for i in range(0, len(hashes), 500):
        found |= {r[0] for r in lake.q(cur, f"select _row_hash from {name} where _row_hash in ({_in(hashes[i:i + 500])})")}
    return found


def insert(cur, name: str, cols: dict, rows: list, hashes: list):
    """rows: dict theo tên gốc; hashes cùng thứ tự."""
    names = "(" + ", ".join(f'"{c}"' for c in cols.values()) + ', _row_hash, _first_seen_at, _deleted_at)'
    batch, size = [], 0
    flush = lambda: batch and lake.q(cur, f"insert into {name} {names} values " + ", ".join(batch))
    for r, h in zip(rows, hashes):
        v = lambda x: None if x is None else json.dumps(x, ensure_ascii=False) if isinstance(x, (dict, list, bool)) else str(x)
        item = "(" + ", ".join(lake.lit(v(r.get(k))) for k in cols) + f", '{h}', current_timestamp, null)"
        if batch and (size + len(item) > MAX_CHARS or len(batch) >= MAX_ROWS):
            flush()
            batch, size = [], 0
        batch.append(item)
        size += len(item)
    flush()


def mark_deleted(cur, name: str, hashes: list):
    for i in range(0, len(hashes), 500):
        lake.q(cur, f"update {name} set _deleted_at = current_timestamp where _deleted_at is null and _row_hash in ({_in(hashes[i:i + 500])})")


def purge(cur, name: str, hashes: list):
    """Chế độ "chỉ giữ bản mới nhất": XÓA HẲN dòng đã mất/bị sửa ở nguồn thay vì chỉ đánh dấu _deleted_at."""
    for i in range(0, len(hashes), 500):
        lake.q(cur, f"delete from {name} where _row_hash in ({_in(hashes[i:i + 500])})")


def live_hashes(cur, name: str, nguon: str | None = None) -> set:
    """Hash các dòng còn sống. Bảng gộp nhiều xã (cột nguon_xa) phải lọc theo xã, nếu không dòng của xã khác bị coi là "đã bỏ" và bị xóa."""
    if not exists(cur, name):
        return set()
    where = " and nguon_xa = " + lake.lit(nguon) if nguon is not None else ""
    return {r[0] for r in lake.q(cur, f"select _row_hash from {name} where _deleted_at is null{where}")}


def log_events(cur, events: list):
    """Ghi sự kiện của một lần chạy vào gov.analytics_sync_log (1 lệnh INSERT = 1 snapshot)."""
    lake.q(cur, "create schema if not exists iceberg.gov")
    lake.q(cur, "create table if not exists iceberg.gov.analytics_sync_log (ts timestamp(6) with time zone, run_id varchar, db_key varchar, "
                "tbl varchar, kind varchar, msg varchar, detail varchar)")
    if events:
        rows = ", ".join(f"(from_unixtime({e['ts']}), {lake.lit(e['run_id'])}, {lake.lit(e['db_key'])}, {lake.lit(e['tbl'])}, {lake.lit(e['kind'])}, "
                         f"{lake.lit(e['msg'])}, {lake.lit(e['detail'])})" for e in events)
        lake.q(cur, f"insert into iceberg.gov.analytics_sync_log values {rows}")
