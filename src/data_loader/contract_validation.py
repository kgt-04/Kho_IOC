"""Kiểm tra hợp đồng cột (data contract) của file nguồn ngoài, TRƯỚC khi ghi vào raw.

Quy tắc (nghiêm ngặt ở biên, linh hoạt bên trong):
  - Thiếu cột bắt buộc            -> TỪ CHỐI file.
  - Ô bắt buộc rỗng / sai kiểu    -> TỪ CHỐI file (báo tối đa 20 lỗi đầu tiên).
  - Cột thừa (không có trong hợp đồng) -> CHO PHÉP, vẫn nạp vào raw nhưng bị bỏ qua ở silver.
"""
import re
from datetime import date, datetime

TYPE_CHECKS = {
    "text": lambda v: True,
    "int": lambda v: re.fullmatch(r"[-+]?\d+", v) is not None,
    "numeric": lambda v: re.fullmatch(r"[-+]?\d+([.,]\d+)?", v) is not None,
    "date": lambda v: re.fullmatch(r"\d{4}-\d{2}-\d{2}", v) is not None,
    "timestamp": lambda v: re.fullmatch(r"\d{4}-\d{2}-\d{2}([ T]\d{2}:\d{2}(:\d{2})?)?", v) is not None,
}


def normalize_name(name: str) -> str:
    """'Form Code ' -> 'form_code' (chữ thường, không dấu cách/ký tự lạ)."""
    return re.sub(r"[^a-z0-9]+", "_", str(name).strip().lower()).strip("_")


def normalize_value(v) -> str:
    """Mọi ô về chuỗi; ngày/giờ về ISO; rỗng -> ''."""
    if v is None:
        return ""
    if isinstance(v, datetime):
        return v.strftime("%Y-%m-%d %H:%M:%S") if (v.hour or v.minute or v.second) else v.strftime("%Y-%m-%d")
    if isinstance(v, date):
        return v.isoformat()
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v).strip()


def validate(entity: str, columns: list, rows: list, required: dict, optional: dict):
    """Trả về danh sách lỗi (rỗng = hợp lệ)."""
    errors = []
    missing = [c for c in required if c not in columns]
    if missing:
        return [f"[{entity}] thiếu cột bắt buộc: {', '.join(missing)} (có: {', '.join(columns)})"]
    idx = {c: columns.index(c) for c in columns}
    specs = {**{c: (t, True) for c, t in required.items()},
             **{c: (t, False) for c, t in optional.items() if c in idx}}
    for n, row in enumerate(rows, start=2):  # dòng 1 là header
        for col, (typ, is_required) in specs.items():
            v = row[idx[col]]
            if v == "":
                if is_required:
                    errors.append(f"[{entity}] dòng {n}: '{col}' bắt buộc nhưng rỗng")
            elif not TYPE_CHECKS[typ](v):
                errors.append(f"[{entity}] dòng {n}: '{col}'='{v}' không phải {typ}")
            if len(errors) >= 20:
                errors.append("... (còn lỗi khác, đã dừng ở 20)")
                return errors
    return errors
