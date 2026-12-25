"""DAG ingest_files_<nguồn> (sinh động từ data/contracts/*.yml): inbox đổi -> loader (kiểm hợp đồng + chất lượng) -> dbt các model phụ thuộc;\nsong song: bao_loi_don_vi (báo cáo lỗi theo đơn vị cung cấp, data/outbox/bao-loi); sau dbt: doi_chieu_hien_thi (số hiển thị khớp file nguồn).

Mỗi lần chạy = 1 vòng: sensor (reschedule, poke 60s) chờ dấu vân tay data/inbox/<nguồn> đổi (tên+kích thước+mtime,
như sensor Dagster cũ) -> task loader (src/data_loader/load_files.py, KHÔNG nhân bản mã) -> `dbt build ext_<nguồn>__*+`.
Lịch @continuous + max_active_runs=1: xong vòng này thì tự bắt đầu vòng kế tiếp; sensor hết hạn sau 1 giờ thì
vòng đó bị bỏ qua (skipped) và vòng mới bắt đầu, nên chỉ ~24 run/ngày/nguồn.
Thêm nguồn mới: chỉ cần thêm data/contracts/<nguồn>.yml (+ adapter dbt ext_<nguồn>__*), DAG tự xuất hiện.
"""
import hashlib

import yaml
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG, Variable
from airflow.providers.standard.sensors.python import PythonSensor
from cosmos.operators.local import DbtBuildLocalOperator

from ioc_lakehouse_common import (DATA_DIR, DEFAULT_ARGS, EXECUTION_CONFIG, LOADER_DIR, OPERATOR_ARGS, PROFILE_CONFIG,
                                  PROJECT_CONFIG, PY_BIN, START)


def fingerprint(source: str) -> str:
    """Dấu vân tay thư mục inbox: tên + kích thước + mtime mọi file ('' nếu rỗng/không có)."""
    d = DATA_DIR / "inbox" / source
    if not d.is_dir():
        return ""
    items = sorted(f"{p.name}:{p.stat().st_size}:{int(p.stat().st_mtime)}" for p in d.iterdir() if p.is_file())
    return hashlib.sha256("|".join(items).encode()).hexdigest() if items else ""


def inbox_changed(source: str) -> bool:
    fp = fingerprint(source)
    key = f"inbox_fp_{source}"
    if fp and fp != Variable.get(key, default=""):
        Variable.set(key, fp)  # ghi ngay khi phát hiện (giống cursor sensor Dagster): file lỗi không bị nạp lặp vô hạn
        return True
    return False


def build_dag(source: str) -> DAG:
    with DAG(
        dag_id=f"ingest_files_{source}",
        schedule="@continuous",
        start_date=START,
        catchup=False,
        max_active_runs=1,
        default_args=DEFAULT_ARGS,
        tags=["lakehouse", "ingest", source],
    ) as dag:
        wait = PythonSensor(task_id="wait_inbox_change", python_callable=inbox_changed, op_args=[source],
                            mode="reschedule", poke_interval=60, timeout=3600, soft_fail=True, retries=0)
        load = BashOperator(
            task_id="load_files",
            bash_command=f"cd {LOADER_DIR} && {PY_BIN} load_files.py --source {source} --dir {DATA_DIR}/inbox/{source}",
        )
        transform = DbtBuildLocalOperator(
            task_id="dbt_build_downstream",
            select=f"ext_{source}__*+",   # adapter ext_<nguồn>__* và mọi model phía sau
            project_dir=str(PROJECT_CONFIG.dbt_project_path), profile_config=PROFILE_CONFIG,
            dbt_executable_path=str(EXECUTION_CONFIG.dbt_executable_path),
            **OPERATOR_ARGS,
        )
        # Báo lại đơn vị cung cấp: chạy cả khi file bị từ chối (load lỗi), bỏ qua khi sensor hết hạn không có file mới
        report = BashOperator(
            task_id="bao_loi_don_vi", trigger_rule="none_skipped",
            bash_command=f"cd {LOADER_DIR} && {PY_BIN} bao_loi_don_vi.py --source {source}",
        )
        # Số hiển thị (silver) phải khớp file nguồn: các cặp `reconcile` trong hợp đồng; lệch thì DAG đỏ
        show = BashOperator(
            task_id="doi_chieu_hien_thi",
            bash_command=f"cd {LOADER_DIR} && {PY_BIN} doi_chieu_hien_thi.py --source {source}",
        )
        wait >> load >> transform >> show
        load >> report
    return dag


for _src in sorted(p.stem for p in (DATA_DIR / "contracts").glob("*.yml")):
    globals()[f"ingest_files_{_src}"] = build_dag(_src)
