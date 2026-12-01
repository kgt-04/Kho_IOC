# Phase 07 — Điều phối (Dagster → **chuyển sang Airflow + OpenLineage ngày 01/12/2026**)

> **Cập nhật 01/12/2026:** chủ dự án duyệt đổi sang Apache Airflow 3.4 + Cosmos + OpenLineage/Marquez ([ADR-002](../../docs/adr/adr-002-orchestration-airflow-openlineage.md), [kết quả 07b](reports/phase-07b-airflow-openlineage-results.md)).
> Mã DAG: `src/airflow/dags/`; mã Dagster cũ: `legacy/dagster/`. Nội dung bên dưới là thiết kế gốc theo Dagster, giữ để tham chiếu; các yêu cầu hành vi vẫn áp dụng cho Airflow.

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D7 · phase 03 (governance), 04–06

## Overview
- **Ưu tiên:** Trung bình · **Trạng thái:** Xong (Dagster) → chuyển Airflow xong 01/12/2026 · **Ước lượng:** 1,5–2 ngày
- Hiện mọi thứ chạy tay. Dagster biến pipeline thành **asset có lineage**, chạy theo lịch/sự kiện, gắn kiểm tra governance vào từng asset.

## Key Insights
- `dagster-dbt` đọc `manifest.json` → mỗi model là 1 asset; test dbt thành asset check → khớp yêu cầu "kiểm soát từng bước".
- Nếu tổ chức đã chuẩn hóa Airflow → đổi sang Airflow + Cosmos (cùng cấu trúc), báo lại ước lượng.

## Requirements
- Job: `ingest_ioc_db` (lịch), `ingest_files` (sensor thư mục `inbox`), `dbt_build` (sau ingest), `iceberg_maintenance` (đêm), `governance_report`.
- Asset checks: `reconcile`, freshness, DQ; fail → dừng nhánh phụ thuộc + cảnh báo.
- Cảnh báo qua kênh người dùng chọn (email/webhook…).

## Architecture
`Dagster (webserver + daemon)` — metadata trong DB `dagster` của `dwh-postgres` — gọi loader, dbt-trino, SQL bảo trì Iceberg.

## Related Code Files
- Tạo: `src/orchestration/` (definitions, assets, sensors, schedules), Dockerfile; service `dagster` trong `docker-compose.yml`

## Implementation Steps
1. Dựng Dagster (2 process trong 1 container cho dev), metadata Postgres.
2. Asset từ dbt manifest; asset ingest DB; sensor file.
3. Asset checks từ `gov.recon_result`/freshness; chính sách thử lại.
4. Lịch: ingest + dbt (tần suất cần người dùng chốt), bảo trì Iceberg hằng đêm.
5. Cảnh báo; thử mô phỏng lỗi (mất kết nối nguồn, file hỏng) → nhận cảnh báo.

## Todo List
- [ ] Dựng Dagster · [ ] asset dbt + ingest · [ ] sensor file · [ ] asset checks · [ ] lịch · [ ] cảnh báo + thử lỗi

## Success Criteria
- Thả file vào `inbox` → tự chạy tới mart không cần thao tác; lỗi đối chiếu → nhánh sau dừng và có cảnh báo; lineage hiển thị đủ từ nguồn tới mart.

## Risk Assessment
- RAM ~0,8 GB thêm → theo dõi ngân sách; có thể gộp webserver/daemon.

## Security Considerations
- Giao diện Dagster chỉ bind `127.0.0.1`; không ghi bí mật vào log; secrets đọc từ biến môi trường.

## Next Steps
- Phase 08.
