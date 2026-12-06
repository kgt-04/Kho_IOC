"""Logic máy trạng thái connect_watchdog (tách khỏi Airflow để kiểm thử): phát hiện task/connector Kafka Connect FAILED,
restart tối đa N lần liên tiếp, phát sự kiện FIRING/RESOLVED (mã luật connect-task-failed, mức critical).

Trạng thái (Airflow Variable connect_watchdog_state): {"restarts": {khóa: số lần đã restart liên tiếp},
"firing": {khóa: {"since": iso, "value": số lần restart}}}. Khóa = "<connector>/task-<id>" hoặc "<connector>/connector".
Chỉ đụng tới thứ đang FAILED: connector RUNNING/PAUSED/STOPPED không bị restart.
"""
import json
import os
import urllib.parse
import urllib.request

RULE_KEY = "connect-task-failed"
TITLE = "Task/connector Kafka Connect bị FAILED"
SEVERITY = "critical"
MAX_RESTARTS = int(os.environ.get("CONNECT_WATCHDOG_MAX_RESTARTS", "3"))
TRACE_MAX = 300


def _req(base, path, method="GET"):
    r = urllib.request.Request(base.rstrip("/") + path, method=method)
    with urllib.request.urlopen(r, timeout=15) as resp:
        body = resp.read()
    return json.loads(body) if body else None


def fetch_statuses(base):
    """{connector: {"connector": {state, trace?}, "tasks": [{id, state, trace?}]}} từ GET /connectors?expand=status."""
    return {n: v["status"] for n, v in _req(base, "/connectors?expand=status").items()}


def restart_task(base, name, task_id):
    _req(base, f"/connectors/{urllib.parse.quote(name)}/tasks/{task_id}/restart", "POST")


def restart_connector_failed(base, name):
    _req(base, f"/connectors/{urllib.parse.quote(name)}/restart?includeTasks=true&onlyFailed=true", "POST")


def failed_items(statuses):
    """{khóa: (connector, task_id|None, trace)} cho mọi connector/task đang FAILED."""
    out = {}
    for name, st in statuses.items():
        c = st.get("connector", {})
        if c.get("state") == "FAILED":
            out[f"{name}/connector"] = (name, None, c.get("trace", ""))
        for t in st.get("tasks", []):
            if t.get("state") == "FAILED":
                out[f"{name}/task-{t['id']}"] = (name, t["id"], t.get("trace", ""))
    return out


def _event(status, key, value, desc, now):
    return {"status": status, "rule": RULE_KEY, "title": TITLE, "severity": SEVERITY, "station": key, "value": value,
            "threshold": MAX_RESTARTS, "description": desc, "at": now.isoformat()}


def step(statuses, state, restart, now, max_restarts=None):
    """restart(name, task_id|None) gọi REST. Trả (state mới, sự kiện). Lỗi gọi restart chỉ tính là 1 lần thử."""
    mx = MAX_RESTARTS if max_restarts is None else max_restarts
    restarts, firing, events = dict(state.get("restarts", {})), dict(state.get("firing", {})), []
    failed = failed_items(statuses)
    for key, (name, tid, trace) in failed.items():
        n = restarts.get(key, 0)
        first_line = (trace or "").strip().splitlines()[0] if trace else ""
        err = (first_line or "không có trace")[:TRACE_MAX]
        if n < mx:
            try:
                restart(name, tid)
            except Exception as e:  # noqa: BLE001 - REST restart lỗi: vẫn tính lần thử, lần sau thử tiếp
                err += f" | restart lỗi: {str(e)[:100]}"
            n += 1
            restarts[key] = n
            note = f"đã restart {n}/{mx} lần"
        else:
            note = f"đã restart {mx}/{mx} lần, DỪNG tự restart - cần xử lý tay"
        desc = f"{name} {'connector' if tid is None else f'task {tid}'} FAILED ({note}): {err}"
        if key not in firing:
            firing[key] = {"since": now.isoformat(), "value": n, "desc": desc}
            events.append(_event("FIRING", key, n, desc, now))
        else:
            firing[key].update(value=n, desc=desc)  # chỉ cập nhật alert_state, không phát lại sự kiện (chống lặp)
    for key in [k for k in firing if k not in failed]:
        events.append(_event("RESOLVED", key, restarts.get(key, 0), f"{key} đã chạy lại bình thường", now))
        del firing[key]
        restarts.pop(key, None)
    for key in [k for k in restarts if k not in failed]:
        restarts.pop(key)
    return {"restarts": restarts, "firing": firing}, events


def persist(events, firing, now):
    """Ghi alert_events + đồng bộ alert_state (chỉ dòng rule connect-task-failed) trong 1 giao dịch, bằng role alert_writer."""
    import psycopg2
    with psycopg2.connect(os.environ["IOT_ALERTS_WRITE_URL"], connect_timeout=10) as c, c.cursor() as cur:
        for e in events:
            cur.execute("""INSERT INTO alert_events (event_at, status, rule_key, title, severity, station_code, value, threshold, description)
                VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)""", (e["at"], e["status"], e["rule"], e["title"], e["severity"],
                                                          e["station"], e["value"], e["threshold"], e["description"]))
        cur.execute("DELETE FROM alert_state WHERE rule_key = %s AND station_code <> ALL(%s)", (RULE_KEY, list(firing)))
        for k, v in firing.items():
            cur.execute("""INSERT INTO alert_state (rule_key, station_code, title, severity, value, threshold, description, firing_since, updated_at)
                VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
                ON CONFLICT (rule_key, station_code) DO UPDATE SET value = EXCLUDED.value, description = EXCLUDED.description,
                updated_at = EXCLUDED.updated_at""",
                        (RULE_KEY, k, TITLE, SEVERITY, v["value"], MAX_RESTARTS, v["desc"], v["since"], now))
