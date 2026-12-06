"""Viewer: API JSON + trang web (bản đồ, bảng, biểu đồ) đọc từ Postgres."""
import os
from contextlib import contextmanager

import psycopg
from fastapi import FastAPI, HTTPException, Query
from psycopg import errors as pg_errors
from fastapi.staticfiles import StaticFiles
from psycopg.rows import dict_row

from cameras_api import router as cameras_router

DATABASE_URL = os.environ["DATABASE_URL"]
STALE_SEC = int(os.environ.get("STALE_SEC", 900))  # quá ngưỡng này không có số đo mới = "cũ"

app = FastAPI(title="Trạm quan trắc - viewer")
app.include_router(cameras_router)


@contextmanager
def db():
    with psycopg.connect(DATABASE_URL, row_factory=dict_row) as conn:
        yield conn


@app.get("/api/health")
def health():
    """Sức khỏe poller: tuổi lần poll thành công gần nhất."""
    with db() as c:
        row = c.execute("""SELECT last_attempt_at, last_success_at, last_error, cycles_ok, cycles_failed,
              stations_seen, last_cycle_ms,
              EXTRACT(EPOCH FROM now() - last_success_at)::int AS success_age_sec FROM poller_heartbeat""").fetchone()
    row["stale_sec"] = STALE_SEC
    return row


@app.get("/api/stations")
def stations():
    """Trạm + giá trị mới nhất + cờ dữ liệu cũ."""
    with db() as c:
        sts = c.execute("""SELECT code, name, address, province_key, lat, lng, connection_status, status,
              last_received_at, latest_measured_at,
              EXTRACT(EPOCH FROM now() - latest_measured_at)::int AS data_age_sec
              FROM stations ORDER BY code""").fetchall()
        vals = c.execute("SELECT station_code, param_code, param_name, unit, value, measured_at"
                         " FROM v_latest_measurements").fetchall()
    by = {}
    for v in vals:
        by.setdefault(v["station_code"], []).append(v)
    for s in sts:
        s["params"] = by.get(s["code"], [])
        age = s["data_age_sec"]
        s["stale"] = age is None or age > STALE_SEC
    return sts


@app.get("/api/series")
def series(station: str, param: str, hours: int = Query(24, ge=1, le=24 * 90)):
    """Chuỗi thời gian. > 72 giờ dùng bảng tổng hợp theo giờ cho nhẹ."""
    with db() as c:
        if hours > 72:
            rows = c.execute("""SELECT bucket AS t, avg_value AS v FROM measurements_hourly
              WHERE station_code=%s AND param_code=%s AND bucket > now() - make_interval(hours => %s)
              ORDER BY bucket""", (station, param, hours)).fetchall()
        else:
            rows = c.execute("""SELECT measured_at AS t, value AS v FROM measurements
              WHERE station_code=%s AND param_code=%s AND measured_at > now() - make_interval(hours => %s)
              ORDER BY measured_at""", (station, param, hours)).fetchall()
    return rows


@app.get("/api/stations/{code}")
def station(code: str):
    for s in stations():
        if s["code"] == code:
            return s
    raise HTTPException(404, "Không có trạm này")


@app.get("/api/alerts")
def alerts(hours: int = Query(24, ge=1, le=24 * 90), severity: str | None = Query(None, pattern="^(critical|warning)$"),
           limit: int = Query(200, ge=1, le=1000)):
    """Cảnh báo: `firing` = đang bật (alert_state), `history` = sự kiện FIRING/RESOLVED trong `hours` giờ gần nhất
    (mới trước), lọc `severity` nếu có. Thời điểm là UTC (ISO-8601); trình duyệt đổi sang giờ Việt Nam."""
    sev = severity
    try:
        with db() as c:
            firing = c.execute("""SELECT a.rule_key, a.title, a.severity, a.station_code, s.name AS station_name, a.value,
                  a.threshold, a.description, a.firing_since, a.updated_at
                  FROM alert_state a LEFT JOIN stations s ON s.code = a.station_code
                  WHERE (%(sev)s::text IS NULL OR a.severity = %(sev)s)
                  ORDER BY (a.severity = 'critical') DESC, a.firing_since DESC""", {"sev": sev}).fetchall()
            history = c.execute("""SELECT e.id, e.event_at, e.status, e.rule_key, e.title, e.severity, e.station_code,
                  s.name AS station_name, e.value, e.threshold
                  FROM alert_events e LEFT JOIN stations s ON s.code = e.station_code
                  WHERE e.event_at > now() - make_interval(hours => %(h)s) AND (%(sev)s::text IS NULL OR e.severity = %(sev)s)
                  ORDER BY e.event_at DESC, e.id DESC LIMIT %(lim)s""", {"h": hours, "sev": sev, "lim": limit}).fetchall()
    except pg_errors.UndefinedTable:
        return {"available": False, "firing": [], "history": [], "counts": {"firing": 0, "critical": 0, "warning": 0}}
    counts = {"firing": len(firing), "critical": sum(a["severity"] == "critical" for a in firing),
              "warning": sum(a["severity"] == "warning" for a in firing)}
    return {"available": True, "counts": counts, "firing": firing, "history": history}


app.mount("/", StaticFiles(directory="static", html=True), name="static")
