"""Phần dùng chung cho các DAG demo 4 luồng (chạy và xem hoàn toàn trên Airflow UI).

Form Trigger có ô `chi_buoc`: `tat_ca` = chạy cả luồng; `3` = chỉ chạy bước 3 (các bước khác hiện Skipped).
Bằng chứng của mỗi bước nằm trong tab Logs; lời thoại nằm ở tab Docs của task.
"""
import inspect
import json
import os
import subprocess
import time

from airflow.exceptions import AirflowSkipException
from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG, Param

from ioc_lakehouse_common import DBT_BIN, DBT_POOL, DBT_PROJECT_DIR, LOADER_DIR, PY_BIN, START

TRINO_SNIPPET = """
import json, os, sys, trino
c = trino.dbapi.connect(host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")),
    user="dbt", http_scheme="https", auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
    verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))
cur = c.cursor(); cur.execute(sys.argv[1]); rows = cur.fetchall()
print(json.dumps({"cols": [d[0] for d in cur.description], "rows": rows}, default=str))
"""


def query(sql: str) -> dict:
    r = subprocess.run([PY_BIN, "-c", TRINO_SNIPPET, sql], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"Trino lỗi: {r.stderr.strip()[-800:]}")
    return json.loads(r.stdout.strip().splitlines()[-1])


def one(sql: str):
    rows = query(sql)["rows"]
    return rows[0][0] if rows else None


def show(title: str, sql: str) -> None:
    """In bảng kết quả ra log của task (để chiếu cho người xem)."""
    d = query(sql)
    print(f"\n== {title}")
    print(" | ".join(d["cols"]))
    for row in d["rows"]:
        print(" | ".join(str(v) for v in row))


def expect(cond: bool, message: str) -> None:
    if not cond:
        raise AssertionError(f"KHÔNG ĐẠT: {message}")
    print(f"ĐẠT: {message}")


def run(cmd: list, cwd: str, ok_codes=(0,), env: dict | None = None) -> str:
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, env={**os.environ, **(env or {})})
    out = r.stdout + r.stderr
    print(out[-6000:])
    if r.returncode not in ok_codes:
        raise RuntimeError(f"lệnh trả mã {r.returncode}")
    return out


def dbt(*args: str) -> str:
    # target/log riêng ở /tmp để không đè artifact của pipeline đêm
    return run([DBT_BIN, *args, "--target-path", "/tmp/dbt-demo/target", "--log-path", "/tmp/dbt-demo/logs"],
               str(DBT_PROJECT_DIR))


def loader(*args: str, ok_codes=(0,)) -> str:
    return run([PY_BIN, "load_files.py", *args], LOADER_DIR, ok_codes, {"OPENLINEAGE_URL": "disabled"})


def wait_until(check, timeout: int, what: str):
    end = time.time() + timeout
    while True:
        value = check()
        if value:
            return value
        if time.time() > end:
            raise AssertionError(f"KHÔNG ĐẠT: quá {timeout}s chưa thấy {what}")
        time.sleep(5)


def _guarded(number: int, fn):
    def call(**context):
        chosen = str(context["params"]["chi_buoc"])
        if chosen not in ("tat_ca", str(number)):
            raise AirflowSkipException(f"Chỉ chạy bước {chosen}")
        fn()
    return call


def demo_dag(dag_id: str, doc: str, steps: list) -> DAG:
    """steps: danh sách (task_id, lời thoại, hàm). Mỗi bước 1 task, nối tuần tự."""
    choices = ["tat_ca"] + [str(i) for i in range(1, len(steps) + 1)]
    with DAG(dag_id=dag_id, schedule=None, start_date=START, catchup=False, max_active_runs=1,
             is_paused_upon_creation=False, tags=["demo"], doc_md=doc,
             params={"chi_buoc": Param("tat_ca", type="string", enum=choices,
                                       description="tat_ca = cả luồng; số = chỉ bước đó")}) as dag:
        previous = None
        for number, (task_id, talk, fn) in enumerate(steps, 1):
            # Chỉ bước chạy dbt mới chiếm pool dbt_heavy (ưu tiên cao để demo không phải xếp sau pipeline đêm)
            heavy = "dbt(" in inspect.getsource(fn)
            task = PythonOperator(task_id=f"b{number}_{task_id}", python_callable=_guarded(number, fn), doc_md=talk,
                                  pool=DBT_POOL if heavy else "default_pool", priority_weight=100,
                                  retries=0, trigger_rule="none_failed")
            if previous:
                previous >> task
            previous = task
    return dag
