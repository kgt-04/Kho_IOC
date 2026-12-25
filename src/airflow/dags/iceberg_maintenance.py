"""DAG iceberg_maintenance: 03:30 giờ VN, `dbt run-operation iceberg_maintenance` (optimize + expire_snapshots + remove_orphan_files),
rồi gov_compact: dựng lại bảng nhật ký gov khi quá 300 snapshot (xem macros/governance/gov-compact.sql)."""
import os

from airflow.sdk import DAG
from cosmos.operators.local import DbtRunOperationLocalOperator

from ioc_lakehouse_common import DBT_POOL_SLOTS, DEFAULT_ARGS, EXECUTION_CONFIG, OPERATOR_ARGS, PROFILE_CONFIG, PROJECT_CONFIG, START

with DAG(
    dag_id="iceberg_maintenance",
    schedule=os.getenv("MAINTENANCE_CRON", "30 3 * * *"),
    start_date=START,
    catchup=False,
    max_active_runs=1,
    default_args=DEFAULT_ARGS,
    tags=["lakehouse", "maintenance"],
):
    maintenance = DbtRunOperationLocalOperator(
        task_id="iceberg_maintenance",
        macro_name="iceberg_maintenance",
        args={"retention": os.getenv("ICEBERG_RETENTION", "3d")},
        project_dir=str(PROJECT_CONFIG.dbt_project_path),
        profile_config=PROFILE_CONFIG,
        dbt_executable_path=str(EXECUTION_CONFIG.dbt_executable_path),
        **OPERATOR_ARGS,
        pool_slots=DBT_POOL_SLOTS,   # giữ TOÀN BỘ slot pool dbt_heavy: không chạy chồng task dbt nào (xem gov-compact.sql)
    )
    compact = DbtRunOperationLocalOperator(
        task_id="gov_compact",
        macro_name="gov_compact",
        args={"snapshots_over": int(os.getenv("GOV_COMPACT_SNAPSHOTS", "300"))},
        project_dir=str(PROJECT_CONFIG.dbt_project_path),
        profile_config=PROFILE_CONFIG,
        dbt_executable_path=str(EXECUTION_CONFIG.dbt_executable_path),
        **OPERATOR_ARGS,
        pool_slots=DBT_POOL_SLOTS,   # giữ TOÀN BỘ slot pool dbt_heavy: không chạy chồng task dbt nào (xem gov-compact.sql)
    )
    maintenance >> compact
