"""Cấu hình dùng chung cho các DAG lakehouse IOC Lào Cai: dbt (Cosmos), cảnh báo lỗi, đường dẫn.

Dùng cùng dbt project/profiles.yml với chạy tay trong container airflow (DBT_PROJECT_DIR), cùng loader src/data_loader.
"""
import json
import logging
import os
import urllib.request
from datetime import timedelta
from pathlib import Path

import pendulum
from cosmos import ExecutionConfig, ProfileConfig, ProjectConfig

log = logging.getLogger(__name__)

TZ = pendulum.timezone("Asia/Ho_Chi_Minh")
START = pendulum.datetime(2026, 12, 1, tz=TZ)
DBT_PROJECT_DIR = Path(os.getenv("DBT_PROJECT_DIR", "/opt/dbt"))
DBT_BIN = os.getenv("DBT_BIN", "/opt/venv/bin/dbt")        # dbt nằm trong venv riêng (tách khỏi constraints Airflow)
PY_BIN = os.getenv("TOOLS_PYTHON", "/opt/venv/bin/python")  # chạy loader
LOADER_DIR = os.getenv("LOADER_DIR", "/opt/loader")
DATA_DIR = Path(os.getenv("DATA_DIR", "/data"))

PROJECT_CONFIG = ProjectConfig(
    dbt_project_path=DBT_PROJECT_DIR,
    manifest_path=DBT_PROJECT_DIR / "target" / "manifest.json",  # sinh bởi `dbt parse` lúc khởi động container
    project_name="ioc_lakehouse",
)
PROFILE_CONFIG = ProfileConfig(
    profile_name="ioc_lakehouse", target_name="dev",
    profiles_yml_filepath=DBT_PROJECT_DIR / "profiles.yml",  # cert Trino qua /certs/trino-cert.pem (TRINO_CERT)
)
EXECUTION_CONFIG = ExecutionConfig(dbt_executable_path=DBT_BIN)


def alert_on_failure(context):
    """Cảnh báo task lỗi (sau khi hết lần thử lại): ghi log + POST webhook nếu có ALERT_WEBHOOK_URL."""
    ti = context["task_instance"]
    msg = {"dag": ti.dag_id, "task": ti.task_id, "run_id": context.get("run_id"),
           "try_number": ti.try_number, "error": str(context.get("exception"))[:1000]}
    log.error("PIPELINE LỖI: %s", msg)
    url = os.getenv("ALERT_WEBHOOK_URL")
    if url:
        try:
            req = urllib.request.Request(url, data=json.dumps(msg).encode(), headers={"Content-Type": "application/json"})
            urllib.request.urlopen(req, timeout=10)
        except Exception as e:  # cảnh báo hỏng không được làm hỏng callback
            log.error("Gửi webhook cảnh báo thất bại: %s", e)


# Thử lại 2 lần (delay 30s): phòng lỗi catalog Iceberg thoáng qua đã gặp ở spike pha 02
# execution_timeout 2 giờ: task treo không được giữ slot pool dbt_heavy (chỉ 2 slot) mãi. Đo 23/12: task raw dài nhất 364 giây,
# bảo trì Iceberg ~150 giây, nên 2 giờ rất rộng nhưng vẫn chặn được treo thật.
DEFAULT_ARGS = {"retries": 2, "retry_delay": timedelta(seconds=30), "on_failure_callback": alert_on_failure,
                "execution_timeout": timedelta(hours=2)}
# Pool giới hạn số task dbt chạy cùng lúc (RAM ~200 MB/task) NHƯNG không chặn task nhẹ (iot_alerts, connect_watchdog...) vốn dùng default_pool.
# Pool tạo idempotent trong entrypoint.sh (`airflow pools set dbt_heavy 2`).
DBT_POOL = "dbt_heavy"
DBT_POOL_SLOTS = int(os.getenv("DBT_POOL_SLOTS", "2"))   # = số slot của pool dbt_heavy; task cần chạy một mình xin đủ chừng này slot
# Cosmos: kế thừa env container (mật khẩu Trino...), không chạy `dbt deps`; mọi task dbt/Cosmos vào pool dbt_heavy
OPERATOR_ARGS = {"append_env": True, "install_deps": False, "pool": DBT_POOL}


def dbt_operator_args() -> dict:
    """Tham số cho operator Cosmos viết tay (ngoài DbtDag/DbtTaskGroup)."""
    return {"project_dir": str(PROJECT_CONFIG.dbt_project_path), "profile_config": PROFILE_CONFIG,
            "dbt_executable_path": str(EXECUTION_CONFIG.dbt_executable_path), **OPERATOR_ARGS}
