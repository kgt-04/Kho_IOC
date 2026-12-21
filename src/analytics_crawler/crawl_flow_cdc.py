"""Luồng crawl và DAG cdc_lam_moi cùng dồn vào Trino 1,5 GB làm nó hết bộ nhớ: tạm dừng DAG khi luồng chạy, bật lại khi kết thúc
(kể cả khi lỗi hay bị dừng). Không đụng tới DAG mà người dùng đã tự tạm dừng từ trước."""
import atexit
import signal
import subprocess
import sys

DAG = "cdc_lam_moi"


def _airflow(*args):
    return subprocess.run(["docker", "exec", "ioc-airflow", "airflow", *args], capture_output=True, text=True).stdout


def is_paused() -> bool:
    return any(ln.startswith("is_paused") and ln.split()[-1] == "True" for ln in _airflow("dags", "details", DAG, "-o", "plain").splitlines())


def pause_while_running() -> bool:
    if is_paused():
        return False
    _airflow("dags", "pause", DAG)
    atexit.register(lambda: _airflow("dags", "unpause", DAG))
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))   # để atexit chạy khi bị kill
    print(f"đã tạm dừng DAG {DAG} trong lúc chạy (tự bật lại khi xong)", flush=True)
    return True
