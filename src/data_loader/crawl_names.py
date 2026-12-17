"""Quy ước tên cho dữ liệu crawl, dùng chung loader (container) và bộ sinh model (máy chủ). Chỉ stdlib.

Bảng raw : iceberg.raw.ext_analytics__<csdl>_<id8>__<bảng>     (id8 = 8 ký tự đầu id CSDL, chống trùng tên)
Model    : iceberg.crawl_silver.an_<bảng>                      (gom mọi CSDL có bảng cùng tên)
"""
import hashlib
import re
import unicodedata


def slug(text: str, limit: int = 0) -> str:
    plain = unicodedata.normalize("NFKD", (text or "").replace("đ", "d").replace("Đ", "D")).encode("ascii", "ignore").decode()
    s = re.sub(r"[^a-z0-9]+", "_", plain.lower()).strip("_") or "khong_ten"
    if limit and len(s) > limit:  # cắt ngắn nhưng vẫn duy nhất
        s = s[:limit - 7].rstrip("_") + "_" + hashlib.md5(s.encode()).hexdigest()[:6]   # không tạo "__": đó là dấu tách các phần tên
    return s


def table_slug(table: str) -> str:
    return slug(table, 60)


def raw_table(db_name: str, db_id: str, table: str) -> str:
    return f"ext_analytics__{slug(db_name, 40)}_{db_id[:8]}__{table_slug(table)}"


def model_name(table: str) -> str:
    return "an_" + table_slug(table)
