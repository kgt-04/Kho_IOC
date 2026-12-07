"""DAG cdc_slot_watchdog (5 phút): cảnh báo khi slot CDC `dbz_ioc_cdc` của DB nguồn ioc_laocai giữ quá nhiều WAL hoặc không còn active.

Vì sao: nếu Kafka Connect dừng, Postgres nguồn vẫn giữ WAL cho slot và có thể làm đầy đĩa DB NGHIỆP VỤ. Trần cứng là
max_slot_wal_keep_size = 2 GB (vượt thì slot bị huỷ, CDC phải snapshot lại); DAG này báo SỚM, trước khi chạm trần.
Cách đọc: Trino catalog src_ioc (truy vấn truyền thẳng) -> pg_replication_slots. Vượt ngưỡng -> task lỗi -> on_failure_callback
(cùng đường cảnh báo với các DAG khác). Connector FAILED do connect_watchdog lo; DAG này lo phần dung lượng WAL.
Ngưỡng: CDC_SLOT_WARN_MB (mặc định 500).
"""
import logging
import os
from datetime import datetime

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG

from ioc_lakehouse_common import DEFAULT_ARGS

log = logging.getLogger(__name__)
SLOT = "dbz_ioc_cdc"
SLOT_SQL = (f"select active, coalesce(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn), 0)::bigint as lag_bytes "
            f"from pg_replication_slots where slot_name = '{SLOT}'")


def slot_status() -> tuple[bool, int] | None:
    import trino  # có sẵn ở venv công cụ; import trong hàm để DAG parse nhanh
    conn = trino.dbapi.connect(
        host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")), user="dbt",
        http_scheme="https", auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
        verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))
    cur = conn.cursor()
    cur.execute("select * from table(src_ioc.system.query(query => '" + SLOT_SQL.replace("'", "''") + "'))")
    row = cur.fetchone()
    return (bool(row[0]), int(row[1])) if row else None


def check():
    status = slot_status()
    if status is None:
        raise RuntimeError(f"Không thấy slot {SLOT} trên DB nguồn: CDC đã mất slot, cần dựng lại bằng setup-cdc-ioc-laocai.sh")
    active, lag = status
    warn_mb = int(os.getenv("CDC_SLOT_WARN_MB", "500"))
    log.info("slot %s: active=%s, WAL chưa xác nhận %.1f MB (ngưỡng %d MB)", SLOT, active, lag / 1048576, warn_mb)
    problems = []
    if not active:
        problems.append("slot KHÔNG active (Debezium không đọc)")
    if lag > warn_mb * 1048576:
        problems.append(f"WAL giữ {lag / 1048576:.0f} MB, vượt ngưỡng {warn_mb} MB (trần cứng 2048 MB)")
    if problems:
        raise RuntimeError(f"CDC slot {SLOT}: " + "; ".join(problems))


with DAG(dag_id="cdc_slot_watchdog", schedule="*/5 * * * *", start_date=datetime(2026, 12, 1), catchup=False, max_active_runs=1,
         default_args={**DEFAULT_ARGS, "retries": 1}, doc_md=__doc__, tags=["cdc", "alert"]):
    PythonOperator(task_id="kiem_tra_slot", python_callable=check)
