"""In trạng thái slot CDC `dbz_ioc_cdc` (JSON: {"active": bool, "lag_bytes": int} hoặc {} nếu không có slot).

Chạy bằng python công cụ (/opt/venv, có thư viện trino; python của Airflow không có), qua truy vấn truyền thẳng Trino src_ioc.
Do cdc_slot_watchdog.py gọi; không import Airflow.
"""
import json
import os

import trino

SLOT = "dbz_ioc_cdc"
SLOT_SQL = (f"select active, coalesce(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn), 0)::bigint as lag_bytes "
            f"from pg_replication_slots where slot_name = '{SLOT}'")


def main() -> None:
    conn = trino.dbapi.connect(
        host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")), user="dbt",
        http_scheme="https", auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
        verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))
    cur = conn.cursor()
    cur.execute("select * from table(src_ioc.system.query(query => '" + SLOT_SQL.replace("'", "''") + "'))")
    row = cur.fetchone()
    print(json.dumps({"active": bool(row[0]), "lag_bytes": int(row[1])} if row else {}))


if __name__ == "__main__":
    main()
