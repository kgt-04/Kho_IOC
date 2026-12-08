"""Ghi dữ liệu file vào Iceberg qua Trino + ghi nhật ký governance (gov.ingest_log, gov.recon_result).

Bảng đích: iceberg.raw.ext_<nguồn>__<thực_thể> — schema-on-read (mọi cột varchar) + cột kỹ thuật (_source_file, _sha256 = nguồn gốc dòng; ADR-004).
"""
import hashlib
import os
import uuid

import trino

CATALOG = "iceberg"
BATCH = int(os.environ.get("LOADER_BATCH", "500"))  # số dòng mỗi lệnh INSERT (mỗi lệnh = 1 file dữ liệu Iceberg)


def sha256_of(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def connect():
    return trino.dbapi.connect(
        host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")),
        user="dbt", http_scheme="https", catalog=CATALOG,
        auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
        verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))


def q(cur, sql, params=None):
    cur.execute(sql, params) if params is not None else cur.execute(sql)
    return cur.fetchall()


def ensure_gov(cur):
    q(cur, "create schema if not exists iceberg.gov")
    q(cur, "create schema if not exists iceberg.raw")
    q(cur, """create table if not exists iceberg.gov.ingest_log (
        run_id varchar, logged_at timestamp(6) with time zone, source varchar, entity varchar, file varchar,
        sha256 varchar, landing_key varchar, row_count bigint, status varchar, message varchar)""")
    # cùng định nghĩa với macro dbt gov_setup (src/dbt_lakehouse/macros/governance/gov-setup.sql)
    q(cur, """create table if not exists iceberg.gov.recon_result (
        run_id varchar, checked_at timestamp(6) with time zone, layer varchar, target_table varchar,
        source_ref varchar, src_rows bigint, tgt_rows bigint, src_sig varchar, tgt_sig varchar,
        sample_k bigint, sample_match bigint, status varchar, note varchar)""")


def write_table(cur, source, entity, columns, rows, file_name, run_id, digest) -> str:
    table = f'iceberg.raw."ext_{source}__{entity}"'
    defs = ", ".join(f'"{c}" varchar' for c in columns)
    q(cur, f"create or replace table {table} ({defs}, _source_file varchar, _sha256 varchar, _row_number integer, "
           f"_loaded_at timestamp(6) with time zone, _run_id varchar, _op varchar)")
    # Literal có escape (không dùng prepared statement: Trino gửi câu lệnh đã chuẩn bị trong HTTP header,
    # lô lớn sẽ vượt giới hạn header). Giá trị đều là chuỗi nên chỉ cần nhân đôi dấu nháy.
    for i in range(0, len(rows), BATCH):
        values = ", ".join(
            "(" + ", ".join(lit(v) for v in r) + f", {lit(file_name)}, {lit(digest)}, {n}, current_timestamp, {lit(run_id)}, 'snapshot')"
            for n, r in enumerate(rows[i:i + BATCH], start=i + 2))
        q(cur, f"insert into {table} values {values}")
    return table


def lit(v) -> str:
    return "null" if v is None else "'" + str(v).replace("'", "''") + "'"


def loaded_sha(cur, source, entity):
    """sha256 của file đang nằm trong bảng raw (None nếu chưa có bảng)."""
    try:
        r = q(cur, f'select max(_sha256) from iceberg.raw."ext_{source}__{entity}"')
        return r[0][0] if r else None
    except trino.exceptions.TrinoUserError:
        return None


def log_ingest(cur, run_id, source, entity, file, digest, key, n, status, message=None):
    q(cur, "insert into iceberg.gov.ingest_log values (?, current_timestamp, ?, ?, ?, ?, ?, ?, ?, ?)",
      [run_id, source, entity, file, digest, key, n, status, (message or "")[:2000]])


def reconcile_rows(cur, run_id, table, file_label, n_file) -> bool:
    n_tbl = q(cur, f"select count(*) from {table}")[0][0]
    status = "OK" if n_tbl == n_file else "FAIL"
    q(cur, "insert into iceberg.gov.recon_result values (?, current_timestamp, 'file->raw', ?, ?, ?, ?, "
           "null, null, null, null, ?, null)", [run_id, table, file_label, n_file, n_tbl, status])
    return status == "OK"


def new_run_id() -> str:
    return "loader-" + uuid.uuid4().hex[:12]
