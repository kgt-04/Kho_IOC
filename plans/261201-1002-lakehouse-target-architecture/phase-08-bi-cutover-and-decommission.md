# Phase 08 — Chuyển Metabase sang Trino & dọn DWH Postgres cũ

## Context Links
- `scripts/bi/provision-metabase.py` · `scripts/bi/metabase_dashboards.py` · phase 05

## Overview
- **Ưu tiên:** Trung bình · **Trạng thái:** Chờ duyệt · **Ước lượng:** 1–1,5 ngày
- Khi đối chiếu song song đạt, chuyển 6 dashboard / 54 card sang đọc `mart_*` qua Trino, rồi dọn schema raw/silver/gold Postgres.

## Key Insights
- SQL trong card dùng cú pháp Postgres (`::date`, `::numeric`) → sửa sang Trino; script dựng dashboard có sẵn nên chỉ cần sửa định nghĩa và chạy lại.
- `dwh-postgres` **vẫn giữ**: chứa catalog Iceberg, metadata Metabase, Dagster.

## Requirements
- Mọi card chạy không lỗi qua Trino; số liệu trùng với bản Postgres tại cùng thời điểm.
- Sao lưu (dump) DWH Postgres cũ trước khi xóa.

## Architecture
`Metabase → Trino (user bi, HTTPS) → iceberg.mart_*`

## Related Code Files
- Sửa: `scripts/bi/metabase_dashboards.py`, `provision-metabase.py` (kết nối Trino), `docs/*` (kiến trúc, vận hành)
- Xóa (sau khi duyệt): `legacy/dbt_postgres/` bản Postgres, service `dbt` cũ, schema `raw/silver/gold/src_*` trong `ioc_dwh`

## Implementation Steps
1. Thêm kết nối Trino trong Metabase; chuyển SQL card; chạy lại script dựng dashboard.
2. So số từng card giữa 2 kết nối; chụp màn hình dashboard để người dùng nghiệm thu.
3. Dump DWH Postgres cũ vào `backups/`; xin duyệt xóa; xóa.
4. Cập nhật tài liệu kiến trúc, vận hành, sơ đồ.

## Todo List
- [ ] Kết nối Trino · [ ] chuyển 54 card · [ ] so số + nghiệm thu · [ ] backup · [ ] dọn · [ ] cập nhật docs

## Success Criteria
- 54/54 card chạy, số khớp; người dùng nghiệm thu dashboard; tài liệu phản ánh kiến trúc mới.

## Risk Assessment
- Hiệu năng card trên Trino chậm hơn Postgres → tạo mart tổng hợp sẵn, bật cache Metabase.

## Security Considerations
- Metabase dùng user `bi` (chỉ đọc mart); không còn kết nối trực tiếp tới raw/silver.

## Next Steps
- Phase 09 (CDC) khi có duyệt D-CDC.
