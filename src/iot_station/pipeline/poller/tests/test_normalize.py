"""Test chuẩn hóa bằng response thật của API (tests/sample-station-detail.json)."""
import json
import pathlib
import sys
from datetime import datetime, timezone

sys.path.insert(0, str(pathlib.Path(__file__).parent.parent))
import normalize  # noqa: E402

DETAIL = json.loads((pathlib.Path(__file__).parent / "sample-station-detail.json").read_text())


def test_parse_ts_z_va_none():
    assert normalize.parse_ts("2026-11-30T07:48:26Z") == datetime(2026, 11, 30, 7, 48, 26, tzinfo=timezone.utc)
    assert normalize.parse_ts("2026-11-30T07:48:32.121009Z").microsecond == 121009
    assert normalize.parse_ts(None) is None and normalize.parse_ts("") is None


def test_station_row():
    r = normalize.station_row(DETAIL)
    assert r["code"] == "CENVI-LC-DUSTROID-01"
    assert (r["lat"], r["lng"]) == (21.7600323, 104.8183461)
    assert r["latest_measured_at"].tzinfo is not None
    assert r["managing_unit"].startswith("Sở")


def test_measurement_rows_7_chi_so():
    rows = normalize.measurement_rows(DETAIL)
    assert len(rows) == 7
    assert {r[1] for r in rows} == {"PM1", "PM10", "PM100", "PM2.5", "HUMIDITY", "PRESSURE", "TEMPERATURE"}
    assert all(r[0] == "CENVI-LC-DUSTROID-01" and r[2].tzinfo for r in rows)


def test_bo_qua_chi_so_thieu_thoi_diem_do():
    d = json.loads(json.dumps(DETAIL))
    d["parameters"][0]["measured_at"] = None
    d["parameters"].append({"code": "", "value": 1, "measured_at": "2026-11-30T07:48:26Z"})
    assert len(normalize.measurement_rows(d)) == 6


def test_toa_do_null():
    d = json.loads(json.dumps(DETAIL))
    d["station"]["lat"] = d["station"]["lng"] = None
    r = normalize.station_row(d)
    assert r["lat"] is None and r["lng"] is None


def test_parameter_rows():
    p = {x[0]: x for x in normalize.parameter_rows(DETAIL)}
    assert p["PM2.5"][3] == "µg/m³" and p["TEMPERATURE"][2] == "ENVIRONMENT"


def test_gia_tri_rac_nan_inf_khong_lam_hong_tram():
    d = json.loads(json.dumps(DETAIL))
    d["parameters"][0]["value"] = "N/A"
    d["parameters"][1]["value"] = float("nan")
    d["parameters"][2]["value"] = float("inf")
    d["parameters"][3]["measured_at"] = "khong-phai-ngay"
    rows = normalize.measurement_rows(d)
    assert len(rows) == 6                       # chỉ bỏ chỉ số có thời điểm đo rác
    assert [r[3] for r in rows[:3]] == [None, None, None]
    assert normalize.to_float("12.5") == 12.5 and normalize.to_float(None) is None
