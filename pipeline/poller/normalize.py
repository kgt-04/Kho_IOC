"""Chuẩn hóa JSON API thành dòng DB. Hàm thuần, không I/O, dễ test."""
import math
from datetime import datetime
from typing import Any, Optional


def parse_ts(value: Optional[str]) -> Optional[datetime]:
    """ISO 8601 (có 'Z') -> datetime có timezone; None/rỗng -> None."""
    if not value:
        return None
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def to_float(value: Any) -> Optional[float]:
    """Ép về float hữu hạn; NaN/Infinity/chuỗi rác -> None (tránh làm hỏng JSON trả về và DB)."""
    try:
        f = float(value)
    except (TypeError, ValueError):
        return None
    return f if math.isfinite(f) else None


def station_row(detail: dict[str, Any]) -> dict[str, Any]:
    """Gộp station{} và các trường cấp ngoài của /stations/{code}."""
    s = detail["station"]
    lat, lng = s.get("lat"), s.get("lng")
    return {
        "code": s["code"], "name": s.get("name"), "station_type": s.get("station_type"),
        "status": s.get("status"), "environment_type": s.get("environment_type"),
        "province_key": s.get("province_key"), "admin_unit_key": s.get("admin_unit_key"),
        "address": s.get("address"), "location_name": s.get("location_name"),
        "lat": lat, "lng": lng, "location_status": s.get("location_status"),
        "connection_status": s.get("connection_status"),
        "last_received_at": parse_ts(s.get("last_received_at")),
        "latest_measured_at": parse_ts(detail.get("latest_measured_at")),
        "managing_unit": detail.get("managing_unit"), "operating_unit": detail.get("operating_unit"),
    }


def measurement_rows(detail: dict[str, Any]) -> list[tuple]:
    """(station_code, param_code, measured_at, value) cho mỗi chỉ số có thời điểm đo hợp lệ."""
    code = detail["station"]["code"]
    rows = []
    for p in detail.get("parameters") or []:
        try:
            ts = parse_ts(p.get("measured_at"))
        except ValueError:  # thời điểm rác: bỏ riêng chỉ số này, không bỏ cả trạm
            continue
        if ts is None or not p.get("code"):
            continue
        rows.append((code, p["code"], ts, to_float(p.get("value"))))
    return rows


def parameter_rows(detail: dict[str, Any]) -> list[tuple]:
    """(code, name, group, unit) cho danh mục chỉ số."""
    return [(p["code"], p.get("name"), p.get("group"), p.get("unit"))
            for p in detail.get("parameters") or [] if p.get("code")]
