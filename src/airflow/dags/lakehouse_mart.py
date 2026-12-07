"""Airflow DAG mart_<lĩnh vực>: tự chạy khi core_silver_dwh phát Asset. Công bố mart theo Write-Audit-Publish.

1. ghi_va_kiem_tra : dbt build --vars '{wap: true}' -> ghi vào audit_<schema> và chạy test
2. cong_bo_mart    : dbt run-operation publish_marts (chỉ chạy khi bước 1 đạt)
Test lỗi thì bảng mart_* đang phục vụ BI giữ nguyên bản cũ.
Riêng mart_chat_luong_du_lieu dựng thêm tầng dq (Cosmos, mỗi model 1 task) trước bước 1; dq ghi thẳng, không qua WAP.
"""
from airflow.sdk import DAG, get_parsing_context
from cosmos import DbtTaskGroup, RenderConfig
from cosmos.constants import LoadMode, TestBehavior
from cosmos.operators.local import DbtBuildLocalOperator, DbtRunOperationLocalOperator

import lakehouse_dag_groups as groups
from ioc_lakehouse_common import (DEFAULT_ARGS, EXECUTION_CONFIG, OPERATOR_ARGS, PROFILE_CONFIG, PROJECT_CONFIG,
                                  START, dbt_operator_args)
from lakehouse_assets import CORE_ASSET


def build(dag_id: str, members: list) -> DAG:
    marts = [n["name"] for n in members if n["original_file_path"].startswith("models/mart/")]
    dq = [n for n in members if n["original_file_path"].startswith("models/dq/")]
    domain = dag_id.removeprefix(groups.MART_PREFIX)
    with DAG(dag_id=dag_id, schedule=[CORE_ASSET], start_date=START, catchup=False, max_active_runs=1,
             default_args=DEFAULT_ARGS, doc_md=__doc__, tags=["lakehouse", "mart", domain]) as dag:
        write_audit = DbtBuildLocalOperator(task_id="ghi_va_kiem_tra", select=" ".join(marts), vars={"wap": True},
                                            **dbt_operator_args())
        publish = DbtRunOperationLocalOperator(task_id="cong_bo_mart", macro_name="publish_marts",
                                               args={"models": marts}, **dbt_operator_args())
        write_audit >> publish
        if dq:
            DbtTaskGroup(group_id="dq", project_config=PROJECT_CONFIG, profile_config=PROFILE_CONFIG,
                         execution_config=EXECUTION_CONFIG, operator_args=OPERATOR_ARGS,
                         render_config=RenderConfig(load_method=LoadMode.DBT_MANIFEST,
                                                    test_behavior=TestBehavior.AFTER_EACH,
                                                    select=groups.select_paths(dq),
                                                    exclude=groups.mart_tests())) >> write_audit
    return dag


_wanted = get_parsing_context().dag_id
for _dag_id, _members in groups.grouped().items():
    if _dag_id.startswith(groups.MART_PREFIX) and _wanted in (None, _dag_id):
        globals()[_dag_id] = build(_dag_id, _members)
