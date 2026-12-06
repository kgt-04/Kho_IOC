"""Luật cảnh báo IoT trạm quan trắc: chuyển nguyên văn 8 alert Grafana (alert-rules.yml) sang SQL + ngưỡng + 'for'.

Mỗi luật: key, title, severity, for_sec (phải vi phạm liên tục ít nhất ngần này giây), sql trả về (station, value),
threshold (vi phạm khi value > threshold). Giữ NGUYÊN SQL/ngưỡng của Grafana để hành vi không đổi.
Logic trạng thái (chống lặp, khôi phục) nằm ở hàm evaluate(), tách khỏi Airflow để dễ kiểm thử.
"""
import json
import logging
import os
import urllib.request
from datetime import datetime, timezone

log = logging.getLogger(__name__)
TOLERANCE_SEC = 60  # chu kỳ DAG 5 phút lệch vài giây: 'for' tính dư một khoảng


def _swing(param, label, unit, threshold, kind):
    """kind='spike': tăng >= 1,5 lần và mức tăng tuyệt đối > ngưỡng (PM); kind='abs': |hiện tại - trước| > ngưỡng."""
    expr = ("CASE WHEN c.value >= 1.5*pv.value THEN c.value - pv.value ELSE 0 END" if kind == "spike"
            else "abs(c.value - pv.value)")
    sql = f"""WITH cur AS (SELECT station_code, value, measured_at FROM latest_measurements
  WHERE param_code='{param}' AND value IS NOT NULL AND measured_at > now() - interval '30 minutes')
SELECT c.station_code AS station, {expr} AS value
FROM cur c JOIN LATERAL (SELECT m.value FROM measurements m
  WHERE m.station_code=c.station_code AND m.param_code='{param}' AND m.value IS NOT NULL
    AND m.measured_at <= c.measured_at - interval '10 minutes' AND m.measured_at > c.measured_at - interval '60 minutes'
  ORDER BY m.measured_at DESC LIMIT 1) pv ON true"""
    return sql, threshold


RULES = []


def _add(key, title, severity, for_sec, sql, threshold, desc):
    RULES.append({"key": key, "title": title, "severity": severity, "for_sec": for_sec, "sql": sql,
                  "threshold": threshold, "desc": desc})


_add("station-lost", "Trạm OFFLINE hoặc không có số đo mới quá 15 phút", "critical", 300,
     """SELECT code AS station, CASE WHEN connection_status<>'ONLINE' THEN 2
  WHEN latest_measured_at IS NULL OR now()-latest_measured_at>interval '15 minutes' THEN 1 ELSE 0 END AS value FROM stations""",
     0, "Trạm OFFLINE (2) hoặc ONLINE nhưng quá 15 phút không có số đo mới (1)")
_add("poller-down", "Hệ thống ngừng lấy dữ liệu từ API quá 5 phút", "critical", 0,  # Grafana for=2m < chu kỳ 5 phút -> báo ngay
     """SELECT 'poller' AS station, COALESCE(EXTRACT(EPOCH FROM now()-last_success_at),999999) AS value FROM poller_heartbeat""",
     300, "Lần lấy thành công cuối cách đây quá 300 giây")
for _k, _p, _n, _u, _t, _kind in [("pm25-spike", "PM2.5", "PM2.5 tăng đột biến", "µg/m³", 30, "spike"),
                                  ("pm10-spike", "PM10", "PM10 tăng đột biến", "µg/m³", 50, "spike"),
                                  ("temperature-swing", "TEMPERATURE", "Nhiệt độ biến động mạnh", "°C", 5, "abs"),
                                  ("humidity-swing", "HUMIDITY", "Độ ẩm biến động mạnh", "%RH", 25, "abs"),
                                  ("pressure-swing", "PRESSURE", "Áp suất biến động mạnh", "hPa", 3, "abs")]:
    _sql, _thr = _swing(_p, _n, _u, _t, _kind)
    _add(_k, _n, "warning", 0, _sql, _thr, f"{_p} đổi vượt {_thr} {_u} so với 10-60 phút trước")
_add("pm25-high", "PM2.5 ở mức cao (ngưỡng tạm 100)", "warning", 300,
     """SELECT station_code AS station, value FROM latest_measurements
WHERE param_code='PM2.5' AND value IS NOT NULL AND measured_at > now() - interval '30 minutes'""",
     100, "PM2.5 > 100 µg/m³ liên tục 5 phút (ngưỡng tạm, chờ chốt tiêu chuẩn)")


def evaluate(rules, run_sql, state, now=None):
    """run_sql(sql)->[(station,value)]. Trả (state mới, danh sách sự kiện [{status,rule,station,...}], lỗi).

    - Vi phạm lần đầu: ghi first_seen; chỉ báo FIRING khi đã kéo dài >= for_sec - TOLERANCE.
    - Đang FIRING mà vẫn vi phạm: im lặng (chống lặp).
    - Hết vi phạm: nếu đã FIRING -> báo RESOLVED; luôn xóa trạng thái.
    - Truy vấn lỗi: giữ nguyên trạng thái của luật đó, ghi vào danh sách lỗi (không báo RESOLVED giả).
    """
    now = now or datetime.now(timezone.utc)
    new, events, errors = dict(state), [], []
    for r in rules:
        try:
            rows = run_sql(r["sql"])
        except Exception as e:  # noqa: BLE001 - lỗi 1 luật không chặn các luật khác
            errors.append({"rule": r["key"], "error": str(e)[:300]})
            continue
        bad = {str(s): float(v) for s, v in rows if v is not None and float(v) > r["threshold"]}
        for st, v in bad.items():
            k = f"{r['key']}|{st}"
            cur = new.get(k) or {"first_seen": now.isoformat(), "firing": False}
            held = (now - datetime.fromisoformat(cur["first_seen"])).total_seconds()
            if not cur["firing"] and held >= r["for_sec"] - TOLERANCE_SEC:
                cur["firing"] = True
                events.append(_event("FIRING", r, st, v, now))
            new[k] = {**cur, "value": v}
        for k in [k for k in new if k.startswith(r["key"] + "|") and k.split("|", 1)[1] not in bad]:
            if new[k]["firing"]:
                events.append(_event("RESOLVED", r, k.split("|", 1)[1], new[k].get("value"), now))
            del new[k]
    return new, events, errors


def _event(status, r, station, value, now):
    return {"status": status, "rule": r["key"], "title": r["title"], "severity": r["severity"], "station": station,
            "value": value, "threshold": r["threshold"], "description": r["desc"], "at": now.isoformat()}


def notify(events):
    """Ghi log mọi sự kiện; POST JSON tới ALERT_WEBHOOK_URL nếu có (lỗi webhook chỉ ghi log, không làm hỏng DAG)."""
    url = os.environ.get("ALERT_WEBHOOK_URL")
    for e in events:
        log.warning("IOT_ALERT %s", json.dumps(e, ensure_ascii=False))
        if url:
            try:
                req = urllib.request.Request(url, data=json.dumps(e, ensure_ascii=False).encode(),
                                             headers={"Content-Type": "application/json"}, method="POST")
                urllib.request.urlopen(req, timeout=10).read()
            except Exception as ex:  # noqa: BLE001
                log.error("Webhook lỗi: %s", ex)
