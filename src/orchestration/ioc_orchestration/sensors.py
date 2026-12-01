"""Sensor thư mục inbox (file mới/đổi -> nạp + biến đổi) và cảnh báo khi run lỗi."""
import hashlib
import json
import os
import urllib.request

from dagster import DefaultSensorStatus, RunFailureSensorContext, RunRequest, SensorEvaluationContext, run_failure_sensor, sensor

from .ingest_assets import inbox_dir


def fingerprint(source: str) -> str:
    """Dấu vân tay thư mục inbox: tên + kích thước + mtime mọi file."""
    d = inbox_dir(source)
    if not d.is_dir():
        return ""
    items = sorted(f"{p.name}:{p.stat().st_size}:{int(p.stat().st_mtime)}" for p in d.iterdir() if p.is_file())
    return hashlib.sha256("|".join(items).encode()).hexdigest() if items else ""


def build_inbox_sensor(source: str, job):
    @sensor(name=f"inbox_{source}_sensor", job=job, minimum_interval_seconds=60,
            default_status=DefaultSensorStatus.RUNNING)
    def _sensor(context: SensorEvaluationContext):
        fp = fingerprint(source)
        if fp and fp != context.cursor:
            context.update_cursor(fp)
            yield RunRequest(run_key=f"{source}-{fp[:16]}")
    return _sensor


@run_failure_sensor(default_status=DefaultSensorStatus.RUNNING)
def failure_alert_sensor(context: RunFailureSensorContext):
    """Cảnh báo run lỗi: POST JSON tới ALERT_WEBHOOK_URL nếu cấu hình (kênh chưa chốt), luôn ghi log."""
    msg = {"job": context.dagster_run.job_name, "run_id": context.dagster_run.run_id,
           "error": (context.failure_event.message or "")[:1000]}
    context.log.error(f"PIPELINE LỖI: {msg}")
    url = os.getenv("ALERT_WEBHOOK_URL")
    if url:
        req = urllib.request.Request(url, data=json.dumps(msg).encode(), headers={"Content-Type": "application/json"})
        urllib.request.urlopen(req, timeout=10)
