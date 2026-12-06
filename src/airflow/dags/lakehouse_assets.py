"""Airflow Asset nối các DAG lakehouse: ingest_raw_* -> core_silver_dwh -> mart_*."""
from airflow.sdk import Asset

import lakehouse_dag_groups as groups


def raw_asset(dag_id: str) -> Asset:
    return Asset(f"lakehouse/raw/{dag_id.removeprefix(groups.RAW_PREFIX)}")


CORE_ASSET = Asset("lakehouse/core_silver_dwh")
