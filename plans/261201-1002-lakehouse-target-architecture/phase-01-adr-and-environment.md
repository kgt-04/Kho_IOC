# Phase 01 — Chốt quyết định & chuẩn bị môi trường

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) · [plan.md](plan.md) · `docs/architecture/system-architecture.md` · `docker-compose.yml`

## Overview
- **Ưu tiên:** Cao · **Trạng thái:** Xong (01/12) — giữ WSL 10 GB theo ghi chú · **Ước lượng:** 0,5 ngày
- Chốt D1–D9, nâng RAM WSL, thống nhất quy ước đặt tên và ghim phiên bản trước khi dựng.

## Key Insights
- WSL đang `memory=10GB` trên máy 16 GB; ngân sách pha 01–09 ~9,7 GB → cần nâng lên 12 GB.
- Đổi `.wslconfig` là thao tác **trên Windows** (người dùng làm), cần `wsl --shutdown` → mọi container dừng.
--> scale thấp ở dev tý để chạy được với 10 ram, phần còn lại để còn cho các phần khác
## Requirements
- Chức năng: tài liệu quy ước namespace/bucket/tên bảng; danh sách phiên bản image ghim.
- Phi chức năng: không làm mất dữ liệu hiện có (volume giữ nguyên qua restart WSL).

## Architecture
- Bucket MinIO: `landing` (file gốc), `lakehouse` (dữ liệu Iceberg), `backup`.
- Namespace Iceberg: `raw`, `silver`, `dwh`, `mart_<lĩnh_vực>`, `dq`, `gov`.
- Catalog Trino: `iceberg` (lakehouse), `src_ioc` (Postgres nguồn, chỉ đọc), `clickhouse` (pha 10).
- Đường dẫn landing: `landing/<nguồn>/<thực_thể>/ingest_date=YYYY-MM-DD/<sha256>_<tên file>`.

## Related Code Files
- Sửa: `.env.example` (biến MinIO/Trino), `docker-compose.yml` (chưa thêm service ở pha này)
- Tạo: `docs/guides/naming-conventions-lakehouse.md`
- Chuyển: `adr-001` → `docs/adr/` sau khi duyệt

## Implementation Steps
1. Người dùng sửa `C:\Users\<user>\.wslconfig`: `memory=12GB`, chạy `wsl --shutdown`, mở lại; tôi kiểm tra `free -g` và container tự khởi động.
2. Viết quy ước đặt tên (bucket, namespace, bảng, cột kỹ thuật `_loaded_at`, `_op`, `_source_file`, `_run_id`).
3. Chọn & ghim phiên bản: MinIO, Trino, dbt-trino, Redpanda, Debezium, Dagster (≥ 2 tuần tuổi, ghi lý do).
4. Chuyển ADR vào `docs/adr/` với trạng thái "Đã duyệt".

## Todo List
- [x] ~~Nâng WSL 12 GB~~ → giữ 10 GB, hạ quy mô dev (ADR A4)
- [x] Viết quy ước đặt tên (docs/guides/naming-conventions-lakehouse.md)
- [x] Bảng phiên bản ghim
- [x] ADR "Đã duyệt" (docs/adr/)

## Success Criteria
- `free -g` ≥ 11 GB tổng; 3 container hiện tại chạy lại bình thường, dữ liệu còn nguyên (`gold.fct_trang_thai_bieu` = 2.107 dòng).

## Risk Assessment
- Restart WSL dừng mọi container → chọn thời điểm không có ai dùng Metabase.

## Security Considerations
- Thêm biến mật khẩu MinIO/Trino vào `.env` (gitignore), sinh bằng `openssl rand -hex 16`.

## Next Steps
- Phase 02 (spike).





=> dùng 10gb ram thôi, không scale lên 12 đâu
