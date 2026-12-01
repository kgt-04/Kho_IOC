# Phase 09 — CDC: Redpanda + Debezium + Iceberg sink (trên DB sandbox)

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D4, D5 · phase 04 (khung raw có `_op`)

## Overview
- **Ưu tiên:** Trung bình · **Trạng thái:** Đang làm — MVP chạy được 01/12/2026 (8/9 kịch bản ĐẠT; recon sau restart Redpanda hoãn) · [kết quả](reports/phase-09-cdc-results.md) · **Ước lượng:** 3–5 ngày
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
- Đã tạo: `infra/cdc/kafka-connect/{Dockerfile,iceberg-sink-plugin-pom.xml}`, `infra/cdc/connectors/{debezium-source-cdc-sandbox,iceberg-sink-raw-cdc}.json`,
  `infra/trino/etc/catalog/src_cdc_sandbox.properties`, `scripts/tools/{cdc-sandbox-seed-from-source.sh,cdc-change-generator.py}`, `scripts/tests/test-cdc.sh`,
  `src/dbt_lakehouse/macros/cdc-current-state-from-changelog.sql`, `src/dbt_lakehouse/models/raw/cdc/*` (tắt mặc định, `--vars '{cdc_enabled: true}'`)
- Đã sửa: `docker-compose.yml` (service `cdc-sandbox`, `redpanda`, `kafka-connect` profile `cdc`; env Trino), `infra/gateway/nginx.conf` (stream :5442),
  `infra/trino/etc/rules.json` (src_cdc_sandbox chỉ đọc cho admin/dbt), `.env.example`

## Implementation Steps
1. Dựng sandbox, sao chép bảng thử từ nguồn (chỉ đọc nguồn).
2. Dựng Redpanda + Kafka Connect; cài Debezium Postgres + Iceberg sink; đăng ký schema.
3. Snapshot ban đầu → đối chiếu.
4. Bộ sinh thay đổi: insert/update/delete, đổi schema (thêm cột), giao dịch lớn.
5. dbt incremental merge; đối chiếu sau từng kịch bản; đo độ trễ đầu-cuối.
6. Kịch bản lỗi: dừng connector rồi bật lại (không mất/không trùng), Redpanda khởi động lại.
7. Tài liệu chuyển sang DB sống (yêu cầu với DBA).

## Todo List
- [x] Sandbox (4 bảng đầy đủ, qua gateway :5442) · [x] Redpanda + Connect (Debezium 3.7.1 + Iceberg sink 1.12.0) · [x] snapshot + recon
- [x] bộ sinh thay đổi · [x] merge + recon (insert/update/delete/add-column/big-txn ĐẠT) · [x] đo độ trễ (2–21 s, trung vị ~9 s)
- [x] restart/kill -9 Kafka Connect (ĐẠT) · [~] restart Redpanda (count khớp; recon checksum **hoãn**: `scripts/tests/test-cdc.sh recon`)
- [x] runbook DB sống (báo cáo §8) · [ ] chạy lại trọn bộ `scripts/tests/test-cdc.sh all` · [ ] optimize/expire `raw.cdc_*` trong lịch pha 07
- [ ] thêm cột có DEFAULT (cần incremental snapshot Debezium)

## Success Criteria
- Sau mọi kịch bản: raw khớp sandbox 100% (số dòng, checksum, mẫu); xóa được phản ánh; thêm cột không làm gãy pipeline; độ trễ đo được và ghi lại.

## Risk Assessment
- RAM +2 GB → tắt Metabase khi thử nếu cần.
- Iceberg sink sinh nhiều file nhỏ → `optimize` theo lịch (pha 07).

## Security Considerations
- Sandbox chỉ chứa bảng không nhạy cảm; Connect không lưu mật khẩu dạng rõ trong JSON commit (dùng biến môi trường/secret provider).

## Next Steps
- Nối DB sống khi có quyền; phase 10 tái dùng Redpanda.
