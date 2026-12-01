# ADR-002: Điều phối bằng Apache Airflow + OpenLineage (thay Dagster ở D7)

- **Trạng thái:** ĐÃ DUYỆT (chủ dự án, 01/12/2026) — đã triển khai và kiểm chứng cùng ngày
- **Thay thế:** D7 của [ADR-001](adr-001-lakehouse-target-architecture.md) ("Điều phối = Dagster")
- **Báo cáo kiểm chứng:** `plans/261201-1002-lakehouse-target-architecture/reports/phase-07b-airflow-openlineage-results.md`

## Bối cảnh
Pha 07 đã chạy Dagster đạt yêu cầu (lịch 02:00, sensor inbox, asset check, bảo trì Iceberg 03:30, cảnh báo).
Leader yêu cầu dùng **Apache Airflow** vì cộng đồng lớn hơn và là chuẩn phổ biến ở tổ chức. ADR-001 đã dự phòng sẵn:
"đổi sang Airflow nếu tổ chức đã chuẩn hóa Airflow". Đồng thời cần lineage chuẩn mở để sau này nối OpenMetadata (pha 11).

## Quyết định
| # | Quyết định |
|---|---|
| D7' | **Điều phối = Apache Airflow 3.4.0** (LocalExecutor) + **astronomer-cosmos 1.16.0** (mỗi model dbt = 1 task, test dbt chạy ngay sau model) |
| D10 | **Lineage = OpenLineage** (provider `apache-airflow-providers-openlineage` 2.21.0, Cosmos phát sự kiện dbt) gửi tới **Marquez 0.51.1**, namespace `ioc-lakehouse`. OpenMetadata (pha 11) nhận cùng chuẩn OpenLineage khi có máy 32 GB |
| D11 | dbt/loader chạy trong **venv riêng** của image Airflow để tách khỏi constraints của Airflow (vd boto3 1.44.5 > 1.43.117 của constraints) |

Hành vi giữ nguyên so với Dagster: lịch 02:00 và 03:30 (Asia/Ho_Chi_Minh), inbox 60 giây, thử lại 2 lần cách 30 giây,
cảnh báo log + webhook, tối đa 1 run mỗi DAG. Governance (`gov.*`, reconcile, PII, hợp đồng cột) nằm trong dbt/loader nên **không đổi**.

## Lý do
- Cộng đồng, tài liệu, nhân lực biết Airflow nhiều hơn; dễ bàn giao cho đơn vị vận hành.
- Cosmos giữ được cấu trúc "dbt từng model là một bước, test chặn nhánh sau" như `dagster-dbt`.
- OpenLineage là chuẩn mở: không khóa vào Airflow; Marquez nhẹ, đủ để xem lineage; đường lên OpenMetadata có sẵn.

## Đánh đổi
| Mất / tăng | Bù bằng |
|---|---|
| Mất asset graph, asset check, "materialize" sẵn của Dagster | `gov.recon_result`, `gov.run_log`, test dbt (task `*.test`), lineage OpenLineage trong Marquez |
| RAM: Airflow ~1,0–1,2 GB (đỉnh 1,22 GB) + Marquez ~0,26 GB, so với Dagster 0,5–0,74 GB | Gộp scheduler + dag-processor + api-server 1 container, `parallelism=2`, bỏ triggerer; Marquez tắt OpenSearch/GraphQL; profile `lineage` bật/tắt riêng |
| Chạy chậm hơn: `lakehouse_daily` ~22 phút (182 task) so với `dbt build` một tiến trình ~3–7 phút, do mỗi task khởi động dbt riêng | Chấp nhận ở dev (chạy đêm). Tăng `AIRFLOW__CORE__PARALLELISM` khi có RAM (máy 32 GB) hoặc chuyển Cosmos sang chế độ WATCHER |
| Sensor/continuous phức tạp hơn Dagster sensor | DAG `ingest_files_<nguồn>` dùng `@continuous` + sensor reschedule 60 giây |
| SimpleAuthManager lưu mật khẩu dạng thô (chỉ dùng dev) | UI chỉ bind 127.0.0.1; prod chuyển FAB/OIDC của tổ chức |

## Hệ quả / rủi ro đã gặp khi triển khai
- Hai DAG ghi cùng bảng Iceberg cùng lúc → `ICEBERG_COMMIT_ERROR` thoáng qua; thử lại 30 giây đã đủ (đã thấy ở thực tế).
- Tạo lại `dwh-postgres` làm scheduler/dag-processor chết → entrypoint có vòng tự khởi động lại.
- Loader chưa phát sự kiện OpenLineage nên lineage "file → raw" chưa có (hoãn).
- Mã Dagster cũ giữ ở `legacy/dagster/`; DB `dagster` trong `dwh-postgres` giữ nguyên, không xóa.
