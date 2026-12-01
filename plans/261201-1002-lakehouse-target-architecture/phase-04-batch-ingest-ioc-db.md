# Phase 04 — DB IOC → raw Iceberg (batch qua Trino)

## Context Links
- Phase 02, 03 · `scripts/tools/generate-dbt-raw-layer.py` · `infra/postgres/create-source-reader.sql` · `docs/reference/schema-*.md`

## Overview
- **Ưu tiên:** Cao · **Trạng thái:** Chờ duyệt · **Ước lượng:** 1,5–2 ngày
- Thay `postgres_fdw` + Postgres raw bằng Trino đọc nguồn → ghi Iceberg `raw`. Giữ nguyên nguyên tắc chặn cột nhạy cảm.

## Key Insights
- `report_cell` (1,4 triệu dòng) **không có cột thời gian thay đổi** → v1 kéo toàn bộ mỗi lần (≈3 phút ở hiện tại), lịch sử giữ bằng snapshot Iceberg; v2 (nếu cần) kéo lại dòng/ô của tờ khai có `updated_at_utc` mới.
- ~600 bảng biểu phẳng: tái dùng SQL unpivot Postgres qua pass-through (nếu spike đạt) thay vì viết lại.

## Requirements
- Raw có cột kỹ thuật `_loaded_at`, `_run_id`, `_op` (`snapshot` ở batch; CDC sau này dùng `c/u/d`).
- Phân vùng Iceberg hợp lý cho bảng lớn (vd `report_cell` theo bucket `row_id`; `audit_record` theo ngày).
- Đối chiếu từng bảng nguồn→raw qua `reconcile` (pha 03).

## Architecture
`src_ioc.<schema>.<bảng>` —(dbt-trino, select_except)→ `iceberg.raw.<schema>__<bảng>` —reconcile→ `gov.recon_result`

## Related Code Files
- Sửa: `scripts/tools/generate-dbt-raw-layer.py` (sinh model cho dbt-trino), macro `select_except`, `bieu_so_lieu_long`
- Tạo: dự án dbt-trino `src/dbt_lakehouse/` (giữ `legacy/dbt_postgres/` chạy song song tới pha 08)

## Implementation Steps
1. Sinh lại 104 model raw cho dbt-trino (cùng danh sách bảng/cột loại trừ).
2. Unpivot biểu phẳng: pass-through hoặc `UNNEST` sinh từ `_cot` (theo kết quả spike); giữ `ma_dong`.
3. Cấu hình phân vùng + chiến lược giữ snapshot.
4. Chạy, đối chiếu toàn bộ bảng với nguồn; so khớp với Postgres raw hiện tại (mốc).
5. Đo thời gian/RAM; chọn v1 hay cần v2 tăng dần.

## Todo List
- [ ] Sinh model raw · [ ] unpivot · [ ] phân vùng · [ ] chạy + reconcile 100% bảng · [ ] đo hiệu năng

## Success Criteria
- 100% bảng raw: số dòng & checksum khớp nguồn; mẫu ngẫu nhiên khớp 100%.
- Số liệu biểu phẳng khớp mốc Postgres: 1.267.282 ô nội bộ.
- Không có cột nhạy cảm (test PII đạt).

## Risk Assessment
- Pass-through không đạt → viết unpivot bằng `UNNEST`, tăng ~1 ngày.
- Kéo toàn bộ chậm hơn hiện tại → bật v2 tăng dần.

## Security Considerations
- Trino dùng `dwh_reader` (chỉ đọc, quyền theo cột); không cấp quyền mới ở nguồn.

## Next Steps
- Phase 05 (silver/dwh/mart); phase 09 dùng cùng khung raw.
