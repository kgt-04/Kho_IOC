"""Ghi DB. Mỗi trạm một transaction: station + parameters + measurements (+ raw, status)."""
import json
from typing import Any

import psycopg

import normalize

UPSERT_STATION = """
INSERT INTO stations (code, name, station_type, status, environment_type, province_key, admin_unit_key,
  address, location_name, lat, lng, geom, location_status, connection_status, last_received_at,
  latest_measured_at, managing_unit, operating_unit, updated_at)
VALUES (%(code)s, %(name)s, %(station_type)s, %(status)s, %(environment_type)s, %(province_key)s,
  %(admin_unit_key)s, %(address)s, %(location_name)s, %(lat)s, %(lng)s,
  CASE WHEN %(lat)s IS NULL OR %(lng)s IS NULL THEN NULL
       ELSE ST_SetSRID(ST_MakePoint(%(lng)s, %(lat)s), 4326) END,
  %(location_status)s, %(connection_status)s, %(last_received_at)s, %(latest_measured_at)s,
  %(managing_unit)s, %(operating_unit)s, now())
ON CONFLICT (code) DO UPDATE SET
  name=EXCLUDED.name, station_type=EXCLUDED.station_type, status=EXCLUDED.status,
  environment_type=EXCLUDED.environment_type, province_key=EXCLUDED.province_key,
  admin_unit_key=EXCLUDED.admin_unit_key, address=EXCLUDED.address, location_name=EXCLUDED.location_name,
  lat=EXCLUDED.lat, lng=EXCLUDED.lng, geom=EXCLUDED.geom, location_status=EXCLUDED.location_status,
  connection_status=EXCLUDED.connection_status, last_received_at=EXCLUDED.last_received_at,
  latest_measured_at=EXCLUDED.latest_measured_at, managing_unit=EXCLUDED.managing_unit,
  operating_unit=EXCLUDED.operating_unit, updated_at=now()
"""

INSERT_MEASUREMENTS = """
INSERT INTO measurements (station_code, param_code, measured_at, value)
SELECT * FROM unnest(%s::text[], %s::text[], %s::timestamptz[], %s::float8[])
ON CONFLICT DO NOTHING
"""


UPSERT_LATEST = """
INSERT INTO latest_measurements (station_code, param_code, measured_at, value)
SELECT * FROM unnest(%s::text[], %s::text[], %s::timestamptz[], %s::float8[])
ON CONFLICT (station_code, param_code) DO UPDATE
  SET measured_at = EXCLUDED.measured_at, value = EXCLUDED.value
  WHERE EXCLUDED.measured_at > latest_measurements.measured_at
"""


def connect(url: str) -> psycopg.Connection:
    # connect_timeout + statement_timeout: DB treo không làm vòng lặp treo mãi
    return psycopg.connect(url, autocommit=True, connect_timeout=10,
                           options="-c statement_timeout=30000 -c idle_in_transaction_session_timeout=60000")


def save_station_detail(conn: psycopg.Connection, detail: dict[str, Any]) -> int:
    """Lưu 1 trạm. Trả số dòng đo MỚI (0 nếu dữ liệu không đổi)."""
    st = normalize.station_row(detail)
    meas = normalize.measurement_rows(detail)
    with conn.transaction(), conn.cursor() as cur:
        cur.execute("SELECT connection_status, last_received_at FROM stations WHERE code=%s", (st["code"],))
        prev = cur.fetchone()
        cur.execute(UPSERT_STATION, st)
        if prev != (st["connection_status"], st["last_received_at"]):  # chỉ ghi khi đổi
            cur.execute("INSERT INTO station_status (station_code, connection_status, last_received_at)"
                        " VALUES (%s,%s,%s)", (st["code"], st["connection_status"], st["last_received_at"]))
        params = normalize.parameter_rows(detail)
        if params:
            cur.executemany(
                'INSERT INTO parameters (code, name, "group", unit) VALUES (%s,%s,%s,%s) '
                'ON CONFLICT (code) DO UPDATE SET name=EXCLUDED.name, "group"=EXCLUDED."group", unit=EXCLUDED.unit',
                params)
        inserted = 0
        if meas:
            cols = list(zip(*meas))
            cur.execute(INSERT_MEASUREMENTS, [list(c) for c in cols])
            inserted = cur.rowcount
            cur.execute(UPSERT_LATEST, [list(c) for c in cols])
        if inserted:  # bản gốc chỉ khi có dữ liệu mới, tránh phình dung lượng
            cur.execute("INSERT INTO raw_responses (station_code, body) VALUES (%s, %s)",
                        (st["code"], json.dumps(detail, ensure_ascii=False)))
    return inserted


def write_heartbeat(conn: psycopg.Connection, ok: bool, error: str | None,
                    stations: int, cycle_ms: int) -> None:
    with conn.transaction(), conn.cursor() as cur:
        cur.execute("""
          UPDATE poller_heartbeat SET last_attempt_at=now(),
            last_success_at = CASE WHEN %(ok)s THEN now() ELSE last_success_at END,
            last_error = %(err)s,
            cycles_ok = cycles_ok + CASE WHEN %(ok)s THEN 1 ELSE 0 END,
            cycles_failed = cycles_failed + CASE WHEN %(ok)s THEN 0 ELSE 1 END,
            stations_seen = %(n)s, last_cycle_ms = %(ms)s WHERE id = 1""",
                    {"ok": ok, "err": error, "n": stations, "ms": cycle_ms})
