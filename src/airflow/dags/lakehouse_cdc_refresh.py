"""DAG cdc_lam_moi: làm mới dashboard theo CDC mỗi 15 phút (05:00-23:45 giờ VN; ban đêm nhường cho pipeline đêm 02:00).

Dựng cdc_state của 4 bảng và phần ĐI SAU của report_form/report_sheet (silver -> dwh -> dq -> mart), không đụng phần còn lại:
  1. cdc_state_va_dwh : dbt build cdc_state + silver + dwh phía sau
  2. dq               : dbt build các bảng dq phía sau
  3. ghi_va_kiem_tra -> cong_bo_mart : Write-Audit-Publish cho các mart phía sau (cùng cách với DAG mart_*)
Không trùng lịch với pipeline đêm (max_active_runs=1; ban đêm DAG này không chạy) nên không ghi chồng lên cùng bảng.
"""
import json
import os
import subprocess
from collections import deque
from pathlib import Path

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG
from cosmos.operators.local import DbtBuildLocalOperator, DbtRunOperationLocalOperator

import lakehouse_dag_groups as groups
from ioc_lakehouse_common import DEFAULT_ARGS, PY_BIN, START, dbt_operator_args

ROOTS = tuple(f"raw_cdc_state_ioc_public__report_{t}" for t in ("form", "sheet", "row", "cell"))  # row/cell chưa có model phía sau, vẫn làm mới để đối chiếu khớp nguồn


def downstream() -> dict[str, list[str]]:
    """Model phía sau ROOTS (theo manifest), chia theo tầng: lõi (cdc/silver/dwh), dq, mart."""
    nodes = groups.nodes()
    by_id = {k: n for k, n in nodes.items() if n["resource_type"] == "model"}
    children: dict[str, list[str]] = {}
    for k, n in by_id.items():
        for p in n["depends_on"]["nodes"]:
            children.setdefault(p, []).append(k)
    start = [k for k, n in by_id.items() if n["name"] in ROOTS]
    seen, queue = set(start), deque(start)
    while queue:
        for c in children.get(queue.popleft(), []):
            if c not in seen:
                seen.add(c)
                queue.append(c)
    out: dict[str, list[str]] = {"core": [], "dq": [], "mart": []}
    for k in sorted(seen):
        path = by_id[k]["original_file_path"]
        tier = "mart" if path.startswith("models/mart/") else "dq" if path.startswith("models/dq/") else "core"
        out[tier].append(by_id[k]["name"])
    return out


def doi_chieu_cdc():
    """So số dòng nguồn với cdc_state; lệch quá CDC_RECON_TOLERANCE (mặc định 50, nguồn vẫn đổi trong lúc so) thì lỗi để báo."""
    r = subprocess.run([PY_BIN, str(Path(__file__).with_name("cdc_recon_counts.py"))], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError("Không đối chiếu được CDC: " + r.stderr[-500:])
    result = json.loads(r.stdout.strip().splitlines()[-1])
    tol = int(os.getenv("CDC_RECON_TOLERANCE", "50"))
    print(result)
    bad = {t: v for t, v in result.items() if abs(v["lech"]) > tol}
    if bad:
        raise RuntimeError(f"CDC lệch nguồn quá {tol} dòng: {bad}")


_tiers = downstream() if groups.MANIFEST.exists() else {"core": [], "dq": [], "mart": []}

with DAG(dag_id="cdc_lam_moi", schedule=os.getenv("CDC_REFRESH_CRON", "*/15 5-23 * * *"), start_date=START, catchup=False,
         max_active_runs=1, default_args=DEFAULT_ARGS, doc_md=__doc__, tags=["lakehouse", "cdc"]) as cdc_lam_moi:
    # Test có model mart làm cha (so mart với dwh/dq) chỉ chạy ở bước ghi-và-kiểm của mart, không chạy khi mart còn bản cũ
    skip_mart_tests = " ".join(groups.mart_tests())
    core = DbtBuildLocalOperator(task_id="cdc_state_va_dwh", select=" ".join(_tiers["core"]), exclude=skip_mart_tests,
                                 **dbt_operator_args())
    dq = DbtBuildLocalOperator(task_id="dq", select=" ".join(_tiers["dq"]), exclude=skip_mart_tests, **dbt_operator_args())
    write_audit = DbtBuildLocalOperator(task_id="ghi_va_kiem_tra", select=" ".join(_tiers["mart"]), vars={"wap": True},
                                        **dbt_operator_args())
    publish = DbtRunOperationLocalOperator(task_id="cong_bo_mart", macro_name="publish_marts",
                                           args={"models": _tiers["mart"]}, **dbt_operator_args())
    reconcile = PythonOperator(task_id="doi_chieu_cdc", python_callable=doi_chieu_cdc)  # không chặn công bố mart, chỉ báo lệch
    core >> dq >> write_audit >> publish
    core >> reconcile
