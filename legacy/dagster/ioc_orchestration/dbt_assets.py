"""Mỗi model/seed dbt = 1 asset Dagster (lineage từ manifest); test dbt = asset check (governance từng bước)."""
import os
from pathlib import Path

from dagster import AssetExecutionContext, RetryPolicy
from dagster_dbt import DbtCliResource, dbt_assets

DBT_PROJECT_DIR = Path(os.getenv("DBT_PROJECT_DIR", "/opt/dbt"))
MANIFEST = DBT_PROJECT_DIR / "target" / "manifest.json"  # sinh bởi `dbt parse` lúc container khởi động


# Thử lại 2 lần: phòng lỗi catalog Iceberg thoáng qua đã gặp 1 lần ở spike pha 02
@dbt_assets(manifest=MANIFEST, retry_policy=RetryPolicy(max_retries=2, delay=30))
def ioc_dbt_assets(context: AssetExecutionContext, dbt: DbtCliResource):
    # `build` = run + test theo thứ tự phụ thuộc: test fail sẽ chặn model phía sau
    yield from dbt.cli(["build"], context=context).stream()
