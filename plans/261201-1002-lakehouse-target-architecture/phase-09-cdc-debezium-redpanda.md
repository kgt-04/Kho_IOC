# Phase 09 — CDC: Redpanda + Debezium + Iceberg sink (trên DB sandbox)

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D4, D5 · phase 04 (khung raw có `_op`)

## Overview
- **Ưu tiên:** Trung bình · **Trạng thái:** Chờ duyệt **D-CDC** · **Ước lượng:** 3–5 ngày
- Chứng minh CDC end-to-end để khi nối DB sống chỉ cần đổi cấu hình nguồn. Thử trên **Postgres sandbox riêng**, không đụng container nguồn.

## Key Insights
- Nguồn hiện là bản restore, không có ai ghi → không có thay đổi thật để bắt; sandbox + bộ sinh thay đổi có kịch bản giải quyết việc này.
- CDC thật cần ở nguồn: `wal_level=logical`, role replication, publication → cần DBA/chủ hệ thống duyệt.
- Redpanda dùng chung cho camera (pha 10) → không dựng 2 bus.

## Requirements
- Container `ioc-cdc-sandbox` (Postgres 18, `wal_level=logical`) chứa bản sao vài bảng: `report_form`, `report_sheet`, `report_row`, `report_cell`.
- Redpanda 1 node + Schema Registry (tích hợp sẵn) + Kafka Connect (Debezium Postgres source + Iceberg sink).
- Raw CDC: bảng changelog (`_op` c/u/d, `_lsn`, `_ts_ms`) → dbt incremental `merge` ra trạng thái hiện tại.
- Đối chiếu sandbox ↔ trạng thái hiện tại trong raw sau mỗi kịch bản.

## Architecture
`sandbox PG (WAL)` → Debezium → Redpanda (topic/bảng, schema registry) → Iceberg sink → `raw.cdc_*` (changelog) → dbt merge → `raw.*` (hiện tại) → silver…

## Related Code Files
- Tạo: `infra/cdc/` (connector JSON), `scripts/dwh/cdc-change-generator.py`, `scripts/dwh/test-cdc.sh`; service `redpanda`, `kafka-connect`, `cdc-sandbox` trong compose (profile `cdc`)

## Implementation Steps
1. Dựng sandbox, sao chép bảng thử từ nguồn (chỉ đọc nguồn).
2. Dựng Redpanda + Kafka Connect; cài Debezium Postgres + Iceberg sink; đăng ký schema.
3. Snapshot ban đầu → đối chiếu.
4. Bộ sinh thay đổi: insert/update/delete, đổi schema (thêm cột), giao dịch lớn.
5. dbt incremental merge; đối chiếu sau từng kịch bản; đo độ trễ đầu-cuối.
6. Kịch bản lỗi: dừng connector rồi bật lại (không mất/không trùng), Redpanda khởi động lại.
7. Tài liệu chuyển sang DB sống (yêu cầu với DBA).

## Todo List
- [ ] Sandbox · [ ] Redpanda + Connect · [ ] snapshot + recon · [ ] bộ sinh thay đổi · [ ] merge + recon · [ ] kịch bản lỗi · [ ] runbook DB sống

## Success Criteria
- Sau mọi kịch bản: raw khớp sandbox 100% (số dòng, checksum, mẫu); xóa được phản ánh; thêm cột không làm gãy pipeline; độ trễ đo được và ghi lại.

## Risk Assessment
- RAM +2 GB → tắt Metabase khi thử nếu cần.
- Iceberg sink sinh nhiều file nhỏ → `optimize` theo lịch (pha 07).

## Security Considerations
- Sandbox chỉ chứa bảng không nhạy cảm; Connect không lưu mật khẩu dạng rõ trong JSON commit (dùng biến môi trường/secret provider).

## Next Steps
- Nối DB sống khi có quyền; phase 10 tái dùng Redpanda.
