"""Viewer: API JSON + trang web (bản đồ, bảng, biểu đồ) đọc từ Postgres."""
import os
from contextlib import contextmanager

import psycopg
from fastapi import FastAPI, HTTPException, Query
from fastapi.staticfiles import StaticFiles
from psycopg.rows import dict_row

DATABASE_URL = os.environ["DATABASE_URL"]
STALE_SEC = int(os.environ.get("STALE_SEC", 900))  # quá ngưỡng này không có số đo mới = "cũ"

app = FastAPI(title="Trạm quan trắc - viewer")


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


app.mount("/", StaticFiles(directory="static", html=True), name="static")
