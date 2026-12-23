"""Airflow DAG ingest_raw_<schema nguồn>: nạp raw theo nhóm nguồn, lịch 02:00 giờ VN (LAKEHOUSE_CRON).

kiem_tra_nguon -> raw (Cosmos, mỗi model 1 task, reconcile ở post-hook) -> cong_bo_raw (phát Asset cho core_silver_dwh).
Một nguồn hỏng không chặn việc nạp nguồn khác; core_silver_dwh chờ đủ mọi nhóm.
"""
import json
import os
import subprocess

from airflow.providers.standard.operators.empty import EmptyOperator
from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG, Param, get_parsing_context
from cosmos import DbtTaskGroup, RenderConfig
from cosmos.constants import LoadMode, TestBehavior

import lakehouse_dag_groups as groups
import lakehouse_source_check
from ioc_lakehouse_common import (DBT_POOL, DEFAULT_ARGS, EXECUTION_CONFIG, OPERATOR_ARGS, PROFILE_CONFIG,
                                  PROJECT_CONFIG, PY_BIN, START)
from lakehouse_assets import raw_asset


def check_source(spec: dict, **context) -> None:
    spec = {**spec, "allow_drop": bool(context["params"]["cho_phep_tut_so_dong"])}
    r = subprocess.run([PY_BIN, lakehouse_source_check.__file__, json.dumps(spec)], capture_output=True, text=True)
    print(r.stdout + r.stderr[-2000:])
    if r.returncode != 0:
        raise RuntimeError("Kiểm tra nguồn không đạt, chặn nạp raw (xem log phía trên)")


def source_spec(dag_id: str, members: list) -> dict:
    ids = {dep for n in members for dep in n["depends_on"]["nodes"] if dep.startswith("source.") and ".src_ioc__" in dep}
    # source id: source.<project>.src_ioc__<schema>.<bảng>; tên schema THẬT lấy từ manifest (schema 'kho-ioc' có id 'src_ioc__kho_ioc')
    real = {k: v["schema"] for k, v in json.loads(groups.MANIFEST.read_text())["sources"].items()}
    sources = sorted([real.get(i, i.split(".")[2].removeprefix("src_ioc__")), i.split(".")[3]] for i in ids)
    flat = [n["name"].split("__", 1)[1] for n in members if n["name"].startswith("raw_bieu_so_lieu__")]
    return {"sources": sources, "flat_kho": sorted(flat)}


def build(dag_id: str, members: list) -> DAG:
    group = dag_id.removeprefix(groups.RAW_PREFIX)
    unused = sorted({n["name"] for n in members} & groups.unused_raw_models())
    doc = f"Nạp raw nhóm nguồn `{group}`: {len(members)} model.\n\n"
    doc += f"**Nhãn `chua_dung_o_tang_sau`** ({len(unused)} model, vẫn nạp): " + (", ".join(f"`{u}`" for u in unused) or "không có")
    with DAG(dag_id=dag_id, schedule=os.getenv("LAKEHOUSE_CRON", "0 2 * * *"), start_date=START, catchup=False,
             max_active_runs=1, default_args=DEFAULT_ARGS, doc_md=doc,
             params={"cho_phep_tut_so_dong": Param(False, type="boolean",
                                                   description="Bỏ chặn khi số dòng nguồn giảm có chủ đích")},
             tags=["lakehouse", "raw"] + (["co_model_chua_dung"] if unused else [])) as dag:
        spec = source_spec(dag_id, members)
        raw = DbtTaskGroup(
            group_id="raw", project_config=PROJECT_CONFIG, profile_config=PROFILE_CONFIG,
            execution_config=EXECUTION_CONFIG, operator_args=OPERATOR_ARGS,
            render_config=RenderConfig(load_method=LoadMode.DBT_MANIFEST, test_behavior=TestBehavior.AFTER_EACH,
                                       select=groups.select_paths(members)))
        done = EmptyOperator(task_id="cong_bo_raw", outlets=[raw_asset(dag_id)])
        raw >> done
        if spec["sources"] or spec["flat_kho"]:  # nhóm CDC đọc changelog Iceberg, không đọc DB nguồn nên không có bước kiểm nguồn
            PythonOperator(task_id="kiem_tra_nguon", python_callable=check_source, pool=DBT_POOL,
                           op_kwargs={"spec": spec}) >> raw
    return dag


_wanted = get_parsing_context().dag_id  # khi chạy task chỉ dựng đúng DAG cần (đỡ tốn CPU/RAM)
for _dag_id, _members in groups.grouped().items():
    if _dag_id.startswith(groups.RAW_PREFIX) and _wanted in (None, _dag_id):
        globals()[_dag_id] = build(_dag_id, _members)
