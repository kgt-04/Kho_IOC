"""Bố cục S3 của lakehouse: s3://lakehouse/warehouse/<tầng>/<schema>/ cho các nhóm nhiều schema; raw, silver, crawl_silver, dwh
là thư mục riêng warehouse/<schema>/ (mỗi cái đã là một tầng một schema, bọc thêm tầng chỉ làm tên bị lặp).

  mart/     mart_*                                  quality/  dq, gov
  tmp/      audit_mart_*, dbt_test__audit, dryrun_* raw/ silver/ crawl_silver/ dwh/   (giữ nguyên)

Trino không đổi được vị trí schema/bảng đã có, nên vị trí phải đặt LÚC TẠO schema: mọi chỗ tạo schema trong Python dùng
create_schema_sql() ở đây; phía dbt có macro cùng quy tắc (src/dbt_lakehouse/macros/schema-location.sql), hai nơi phải khớp nhau.
Chuyển schema đã có: di_chuyen_schema.py.
"""
ROOT = "s3://lakehouse/warehouse"


def tang(schema: str):
    """Tên thư mục tầng, hoặc None nếu schema nằm ở warehouse/<schema>/ (hoặc chưa được khai báo)."""
    s = schema.lower()
    if s.startswith(("audit_", "dryrun_")) or s == "dbt_test__audit":
        return "tmp"
    if s.startswith("mart_"):
        return "mart"
    if s in ("dq", "gov"):
        return "quality"
    return None


def vi_tri(schema: str) -> str:
    t = tang(schema)
    return f"{ROOT}/{t}/{schema}/" if t else f"{ROOT}/{schema}/"


def create_schema_sql(schema: str, catalog: str = "iceberg") -> str:
    """create schema if not exists, kèm location khi schema thuộc một tầng gom nhiều schema."""
    t = tang(schema)
    loc = f" with (location = '{vi_tri(schema)}')" if t else ""
    return f'create schema if not exists {catalog}."{schema}"{loc}'