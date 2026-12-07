"""Airflow DAG trang_thai_he_thong (5 phút): gom tình trạng hệ thống ra 1 file JSON cho trang http://127.0.0.1:8090/trang-thai/.

Nhẹ: vài câu SELECT + 1 truy vấn Trino nhỏ, KHÔNG dùng pool dbt_heavy, không ghi vào nguồn. Ghi nguyên tử
/data/status/trang_thai.json (DATA_DIR). Khối nào lỗi thì ghi lý do vào `loi`, các khối còn lại vẫn có.
Phần máy chủ (container, RAM, OpenMetadata) do scripts/tools/om-export-host-status.py ghi file riêng.
"""
import json
import logging
import os
from datetime import datetime, timedelta, timezone

from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG

import trang_thai_he_thong_collect as c

log = logging.getLogger(__name__)
OUT = os.path.join(os.environ.get("DATA_DIR", "/data"), "status", "trang_thai.json")


def collect():
    doc = {"tao_luc": datetime.now(timezone.utc).isoformat(), "loi": {}}
    for key, fn in (("dags", c.airflow_dbs), ("kiem_tra", c.tests), ("connect", c.connect)):
        try:
            doc[key] = fn()
        except Exception as e:  # noqa: BLE001 - khối lỗi không chặn khối khác; thông báo ngắn, không lộ chuỗi kết nối
            doc["loi"][key] = f"{type(e).__name__}: {str(e)[:120]}"
            log.error("Khối %s lỗi: %s", key, type(e).__name__)
    doc["do_tuoi"] = c.freshness(doc["dags"]) if "dags" in doc else []
    try:
        doc["iot"], doc["canh_bao"] = c.iot()
    except Exception as e:  # noqa: BLE001
        doc["loi"]["iot"] = f"{type(e).__name__}: {str(e)[:120]}"
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    tmp = OUT + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, default=str)
    os.replace(tmp, OUT)
    log.info("trang_thai_he_thong: %d DAG, %d khối lỗi", len(doc.get("dags", [])), len(doc["loi"]))
    if "dags" not in doc:
        raise RuntimeError("Không đọc được DB Airflow")


with DAG(dag_id="trang_thai_he_thong", schedule="*/5 * * * *", start_date=datetime(2026, 12, 1), catchup=False,
         max_active_runs=1, default_args={"retries": 0, "execution_timeout": timedelta(minutes=3)},
         tags=["giam-sat"], doc_md=__doc__):
    PythonOperator(task_id="thu_thap", python_callable=collect)
