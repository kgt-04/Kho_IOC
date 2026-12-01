#!/usr/bin/env python3
"""Đối chiếu luồng IoT trạm quan trắc (pha 10a) và ghi kết quả vào iceberg.gov.recon_result (layer 'iot').

Hai phép đối chiếu:
  1. Bus -> Iceberg raw: số bản tin Kafka trong vùng đã commit (tổng max(_kafka_offset)+1 mỗi partition)
     == count(*) iceberg.raw.iot__stations_raw  -> không mất/không trùng. Ghi kèm độ trễ (high-watermark - đã commit).
  2. TimescaleDB -> Iceberg dwh: số đo theo GIỜ (UTC) trong cửa sổ [giờ bắt đầu ghi kép, giờ đã đóng gần nhất
     mà Iceberg đã có dữ liệu lấy về) — measurements (DB nóng) vs iceberg.dwh.fct_iot_measurements.

Chạy (cần đã `dbt run -s +fct_iot_measurements` sau khi sink commit):
  cd /home/thanh/UAT_cmc && set -a && . ./.env && set +a && python3 scripts/tests/iot-recon-timescale-kafka-iceberg.py
Thoát 1 nếu có phép đối chiếu không đạt.
"""
import os
import subprocess
import sys
import uuid

TOPIC = "iot.stations.raw"
RAW = "iceberg.raw.iot__stations_raw"
FCT = "iceberg.dwh.fct_iot_measurements"


def sh(cmd: list[str], env: dict | None = None) -> str:
    r = subprocess.run(cmd, capture_output=True, text=True, env={**os.environ, **(env or {})})
    if r.returncode != 0:
        sys.exit(f"Lỗi lệnh {cmd[:3]}...: {r.stderr.strip()[:400]}")
    return r.stdout.strip()


def trino(sql: str) -> list[list[str]]:
    out = sh(["docker", "exec", "-e", "TRINO_PASSWORD", "ioc-trino", "trino", "--server", "https://localhost:8443",
              "--insecure", "--user", "admin", "--password", "--output-format", "TSV", "--execute", sql],
             {"TRINO_PASSWORD": os.environ["TRINO_ADMIN_PASSWORD"]})
    return [ln.split("\t") for ln in out.splitlines() if ln]


def timescale(sql: str) -> list[list[str]]:
    out = sh(["docker", "exec", "ioc-iot-db", "sh", "-c",
              f'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tA -F "\t" -c "{sql}"'])
    return [ln.split("\t") for ln in out.splitlines() if ln]


def kafka_high_watermarks() -> dict[int, int]:
    out = sh(["docker", "exec", "ioc-redpanda", "rpk", "topic", "describe", TOPIC, "-p"])
    hw = {}
    for ln in out.splitlines()[1:]:
        cols = ln.split()
        hw[int(cols[0])] = int(cols[-1])  # cột cuối = HIGH-WATERMARK
    return hw


def q(v) -> str:
    return "null" if v is None else "'" + str(v).replace("'", "''") + "'"


def recon_bus_to_raw() -> tuple:
    hw = kafka_high_watermarks()
    rows = trino(f"select _kafka_partition, max(_kafka_offset) + 1, count(*), count(distinct _kafka_offset) "
                 f"from {RAW} group by 1")
    committed = sum(int(r[1]) for r in rows)
    tgt = sum(int(r[2]) for r in rows)
    distinct = sum(int(r[3]) for r in rows)
    lag = sum(hw.values()) - committed
    ok = committed == tgt == distinct
    note = f"high_watermark={sum(hw.values())} (theo partition {hw}); trễ chưa commit={lag}; offset khác nhau={distinct}"
    return ("iot", RAW, f"kafka:{TOPIC}", committed, tgt, "OK" if ok else "LECH", note, None, None)


def recon_timescale_to_iceberg() -> tuple:
    # giờ đầu = giờ SAU lần lấy đầu tiên (số đo trước lúc bật ghi kép trong cùng giờ đó không có trên bus)
    fmt = "'yyyy-MM-dd HH:mm:ss'"
    start, end = trino(f"select format_datetime(date_add('hour', 1, date_trunc('hour', min(from_iso8601_timestamp(fetched_at)) "
                       f"at time zone 'UTC')), {fmt}), "
                       f"format_datetime(date_trunc('hour', max(from_iso8601_timestamp(fetched_at)) at time zone 'UTC'), {fmt}) "
                       f"from {RAW}")[0]
    # cửa sổ: các giờ ĐÃ ĐÓNG kể từ giờ bắt đầu ghi kép (giờ hiện tại còn đang nhận số đo -> bỏ)
    # Lấy mọi giờ (đã đóng) của cả hai phía; giờ < start (trước ghi kép) chỉ yêu cầu iceberg <= db
    # (Iceberg chỉ có giá trị "mới nhất" tại lúc bật ghi kép); giờ trong cửa sổ phải bằng nhau.
    ts = dict(timescale(
        f"select to_char(time_bucket('1 hour', measured_at) at time zone 'UTC', 'YYYY-MM-DD HH24'), count(*) "
        f"from measurements where measured_at < '{end}+00' group by 1"))
    ib = dict(trino(
        f"select format_datetime(gio, 'yyyy-MM-dd HH'), cast(count(*) as varchar) from {FCT} "
        f"where gio < timestamp '{end} UTC' group by 1"))
    hours = sorted(set(ts) | set(ib))
    start_h = start[:13]

    def bad(h: str) -> bool:
        d, i = int(ts.get(h, 0)), int(ib.get(h, 0))
        return d != i if h >= start_h else i > d

    lech = [f"{h}: db={ts.get(h, 0)} iceberg={ib.get(h, 0)}" for h in hours if bad(h)]
    src, tgt = sum(int(v) for v in ts.values()), sum(int(v) for v in ib.values())
    note = f"cửa sổ giờ UTC [{start}, {end}); số giờ có dữ liệu={len(hours)}" + (f"; lệch: {'; '.join(lech[:10])}" if lech else "")
    # ghi kèm tổng thể (không tính vào trạng thái): toàn bộ DB nóng vs toàn bộ Iceberg
    all_db = timescale("select count(*) from measurements")[0][0]
    all_ib = trino(f"select count(*) from {FCT}")[0][0]
    note += f"; toàn bộ: db_nóng={all_db} iceberg={all_ib}"
    return ("iot", FCT, "timescaledb:stations.measurements", src, tgt, "OK" if not lech else "LECH", note,
            len(hours), len(hours) - len(lech))


def main() -> None:
    run_id = "iot-recon-" + uuid.uuid4().hex[:12]
    results = [recon_bus_to_raw(), recon_timescale_to_iceberg()]
    values = ", ".join(
        f"({q(run_id)}, current_timestamp, {q(layer)}, {q(tbl)}, {q(src_ref)}, {src}, {tgt}, null, null, "
        f"{'null' if k is None else k}, {'null' if m is None else m}, {q(status)}, {q(note[:1000])})"
        for layer, tbl, src_ref, src, tgt, status, note, k, m in results)
    trino(f"insert into iceberg.gov.recon_result values {values}")
    bad = 0
    for layer, tbl, src_ref, src, tgt, status, note, k, m in results:
        print(f"[{status}] {src_ref} -> {tbl}: nguồn={src} đích={tgt} | {note}")
        bad += status != "OK"
    print(f"run_id={run_id} | không đạt: {bad}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
