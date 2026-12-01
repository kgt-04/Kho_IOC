"""Định nghĩa Dagster: asset (file + dbt), job, lịch, sensor, bảo trì Iceberg."""
import os

from dagster import AssetSelection, Definitions, OpExecutionContext, ScheduleDefinition, define_asset_job, job, op
from dagster_dbt import DbtCliResource

from .dbt_assets import DBT_PROJECT_DIR, ioc_dbt_assets
from .ingest_assets import INGEST_ASSETS
from .sensors import build_inbox_sensor, failure_alert_sensor

TZ = "Asia/Ho_Chi_Minh"

# Toàn bộ pipeline: kéo DB nguồn (raw) -> silver -> dwh -> dq -> mart, kèm test (asset check)
full_refresh = define_asset_job("lakehouse_full_refresh", selection=AssetSelection.assets(ioc_dbt_assets))

# Mỗi nguồn file: nạp file rồi chạy mọi asset phía sau
file_jobs = {src: define_asset_job(f"ingest_{src}_then_transform", selection=AssetSelection.assets(a).downstream())
             for src, a in INGEST_ASSETS.items()}


@op
def run_iceberg_maintenance(context: OpExecutionContext, dbt: DbtCliResource):
    """Retention: optimize + expire_snapshots + remove_orphan_files (macro iceberg_maintenance)."""
    retention = os.getenv("ICEBERG_RETENTION", "7d")
    dbt.cli(["run-operation", "iceberg_maintenance", "--args", f"{{retention: {retention}}}"],
            manifest=DBT_PROJECT_DIR / "target" / "manifest.json").wait()


@job
def iceberg_maintenance():
    run_iceberg_maintenance()


defs = Definitions(
    assets=[ioc_dbt_assets, *INGEST_ASSETS.values()],
    jobs=[full_refresh, iceberg_maintenance, *file_jobs.values()],
    schedules=[
        ScheduleDefinition(job=full_refresh, cron_schedule=os.getenv("LAKEHOUSE_CRON", "0 2 * * *"), execution_timezone=TZ),
        ScheduleDefinition(job=iceberg_maintenance, cron_schedule=os.getenv("MAINTENANCE_CRON", "30 3 * * *"), execution_timezone=TZ),
    ],
    sensors=[failure_alert_sensor, *(build_inbox_sensor(s, j) for s, j in file_jobs.items())],
    resources={"dbt": DbtCliResource(project_dir=str(DBT_PROJECT_DIR), profiles_dir=str(DBT_PROJECT_DIR))},
)
