"""DAG demo_e2e: bấm Trigger một lần, chạy tuần tự 4 DAG demo A → B → C → D trên Airflow UI."""
from airflow.providers.standard.operators.trigger_dagrun import TriggerDagRunOperator
from airflow.sdk import DAG

from ioc_lakehouse_common import START

with DAG(dag_id="demo_e2e", schedule=None, start_date=START, catchup=False, max_active_runs=1,
         is_paused_upon_creation=False, tags=["demo"],
         doc_md="**Chạy cả 4 luồng.** Bấm vào task → *Triggered DAG* để xem chi tiết từng luồng. Một luồng lỗi vẫn chạy tiếp luồng sau, "
                "task cuối vẫn đỏ để thấy kết quả chung.") as demo_e2e:
    previous = None
    runs = []
    for dag_id in ("demo_a_db_batch", "demo_b_file", "demo_c_cdc", "demo_d_iot"):
        task = TriggerDagRunOperator(task_id=dag_id, trigger_dag_id=dag_id, conf={"chi_buoc": "tat_ca"},
                                     wait_for_completion=True, poke_interval=10, retries=0, trigger_rule="all_done")
        if previous:
            previous >> task
        previous = task
        runs.append(task)

    from airflow.providers.standard.operators.empty import EmptyOperator
    ket_qua = EmptyOperator(task_id="ket_qua_chung", trigger_rule="all_success")
    runs >> ket_qua
