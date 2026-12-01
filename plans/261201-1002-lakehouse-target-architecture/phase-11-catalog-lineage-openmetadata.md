# Phase 11 — Catalog, lineage, glossary (OpenMetadata) — máy 32 GB

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D8 · phase 03 (khung governance)

## Overview
- **Ưu tiên:** Trung bình · **Trạng thái:** Chờ 32 GB · **Ước lượng:** 2–3 ngày
- Một nơi tra cứu: bảng nào, từ đâu, ai sở hữu, cột nào nhạy cảm, chất lượng ra sao. Trước pha này dùng **dbt docs** (tĩnh) làm catalog tạm.

## Key Insights
- OpenMetadata cần server + OpenSearch + DB (~4 GB) → không vừa máy 16 GB.
- Có connector cho Trino/Iceberg, dbt (manifest/run_results), Kafka/Redpanda, Metabase, Dagster → lineage đầu-cuối.

## Requirements
- Nạp metadata + lineage từ mọi thành phần; glossary nghiệp vụ (tờ khai, kho, kỳ…); chủ sở hữu theo lĩnh vực; thẻ PII đồng bộ với `gov.pii_register`; hiển thị kết quả DQ.

## Architecture
`OpenMetadata ← ingestion: Trino, dbt artifacts, Redpanda, Metabase, Dagster`

## Related Code Files
- Tạo: `infra/openmetadata/`, cấu hình ingestion; service (profile `governance`)

## Implementation Steps
1. Dựng OpenMetadata (DB dùng `dwh-postgres`).
2. Cấu hình ingestion từng nguồn; lịch nạp.
3. Glossary + owner + thẻ PII; liên kết kết quả DQ.
4. Hướng dẫn sử dụng cho người dùng nghiệp vụ.

## Todo List
- [ ] Dựng · [ ] ingestion 5 nguồn · [ ] glossary/owner/PII · [ ] hướng dẫn

## Success Criteria
- Xem được lineage từ bảng nguồn tới card Metabase; mọi cột trong PII register có thẻ; DQ hiển thị theo bảng.

## Risk Assessment
- Nặng tài nguyên; phiên bản connector phải khớp phiên bản Trino/dbt.

## Security Considerations
- Đăng nhập OpenMetadata theo vai trò; không hiển thị dữ liệu mẫu của cột nhạy cảm (tắt profiler cho cột PII).

## Next Steps
- Vận hành governance định kỳ (rà soát hằng tháng).
