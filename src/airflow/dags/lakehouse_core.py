"""Airflow DAG core_silver_dwh: seed + silver + dim/fact dùng chung.

Không có lịch: tự chạy khi MỌI nhóm ingest_raw_* đã phát Asset kể từ lần chạy trước.
kiem_tra_doi_chieu (mọi đối chiếu raw đạt) -> core (Cosmos) -> kiem_tra_pii -> cong_bo_core (phát Asset cho mart_*).
"""
from airflow.providers.standard.operators.empty import EmptyOperator
from airflow.sdk import DAG
from cosmos import DbtTaskGroup, RenderConfig
from cosmos.constants import LoadMode, TestBehavior
from cosmos.operators.local import DbtTestLocalOperator

import lakehouse_dag_groups as groups
from ioc_lakehouse_common import (DEFAULT_ARGS, EXECUTION_CONFIG, OPERATOR_ARGS, PROFILE_CONFIG, PROJECT_CONFIG,
                                  START, dbt_operator_args)
from lakehouse_assets import CORE_ASSET, raw_asset

_grouped = groups.grouped()

with DAG(
    dag_id=groups.CORE_DAG,
    schedule=[raw_asset(d) for d in _grouped if d.startswith(groups.RAW_PREFIX)],
    start_date=START, catchup=False, max_active_runs=1, default_args=DEFAULT_ARGS,
    doc_md=__doc__, tags=["lakehouse", "core"],
) as core_silver_dwh:
    recon = DbtTestLocalOperator(task_id="kiem_tra_doi_chieu", select=groups.RECON_TEST, **dbt_operator_args())
    core = DbtTaskGroup(
        group_id="core", project_config=PROJECT_CONFIG, profile_config=PROFILE_CONFIG,
        execution_config=EXECUTION_CONFIG, operator_args=OPERATOR_ARGS,
        render_config=RenderConfig(load_method=LoadMode.DBT_MANIFEST, test_behavior=TestBehavior.AFTER_EACH,
                                   select=groups.select_paths(_grouped[groups.CORE_DAG]),
                                   # test nhiều model (relationships) chạy sau khi MỌI model cha đã dựng xong, tránh so với bảng cũ
                                   should_detach_multiple_parents_tests=True,
                                   exclude=groups.foreign_tests(groups.CORE_DAG)))  # test mart-vs-dwh chạy ở DAG mart
    pii = DbtTestLocalOperator(task_id="kiem_tra_pii", select=groups.PII_TEST, **dbt_operator_args())
    done = EmptyOperator(task_id="cong_bo_core", outlets=[CORE_ASSET])
    recon >> core >> pii >> done
