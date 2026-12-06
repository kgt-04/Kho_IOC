# Plan: Chuyển sang kiến trúc lakehouse (SeaweedFS S3 + Iceberg + Trino + dbt) bọc data governance

- **Trạng thái:** ĐANG THỰC HIỆN (duyệt 01/12/2026, điều chỉnh A1–A4 trong ADR) · **Tạo:** 01/12/2026 · **Work context:** `/home/thanh/UAT_cmc`
- **Quyết định & nhận xét bản vẽ:** [docs/adr/adr-001-lakehouse-target-architecture.md](../../docs/adr/adr-001-lakehouse-target-architecture.md)
- **Sơ đồ đích:** [visuals/target-architecture.png](visuals/target-architecture.png)
- **Hiện trạng:** [docs/architecture/system-architecture.md](../../docs/architecture/system-architecture.md)

## Luồng đích
`Nguồn (DB · file · API · stream)` → `ingest (batch Trino / CDC Debezium / loader / WSO2 cho API)` →
`MinIO + Iceberg: landing → raw → silver → dwh → mart_*` (dbt-trino chạy trên Trino) → `Metabase · GIS/App` ;
nhánh camera: `Redpanda → ClickHouse (TTL N ngày) → dashboard thời gian thực`. Governance bọc mọi chặng.

## Các pha

| Pha | Nội dung | Máy | Ước lượng | Trạng thái |
|---|---|---|---|---|
| [01](phase-01-adr-and-environment.md) | Chốt quyết định, quy ước đặt tên, ghim phiên bản (giữ WSL 10 GB) | 16 GB | 0,5 ngày | **Xong** |
| [02](phase-02-lakehouse-core-spike.md) | **Spike + cổng go/no-go**: gateway, SeaweedFS, Trino, Iceberg, dbt-trino, Metabase→Trino | 16 GB | 1 ngày | **Xong — GO** ([báo cáo](reports/spike-phase-02-results.md)) |
| [03](phase-03-governance-foundation.md) | Khung governance: nhật ký chạy, đối chiếu từng chặng, so mẫu, retention | 16 GB | 1,5–2 ngày | **Xong** (retention: chuyển sang pha 07) |
| [04](phase-04-batch-ingest-ioc-db.md) | DB IOC → raw Iceberg (batch qua Trino), có đối chiếu | 16 GB | 1,5–2 ngày | **Xong** — 102/102 bảng đối chiếu OK |
| [05](phase-05-port-dbt-silver-dwh-mart.md) | Chuyển silver/dwh/mart sang dbt-trino, chạy song song đối chiếu | 16 GB | 2,5–3,5 ngày | **Xong** — 21/21 bảng khớp DWH cũ, 39/39 test ([báo cáo](reports/phase-05-port-results.md)) |
| [06](phase-06-file-ingest-landing-zone.md) | File → landing bất biến → raw; 17 kịch bản + mới | 16 GB | 1–1,5 ngày | **Xong** — 20 kiểm tra (S6a xác nhận tay sau khi sửa script) |
| [07](phase-07-orchestration-dagster.md) | Điều phối: lịch, sensor, test, cảnh báo, bảo trì Iceberg — **chuyển Dagster → Airflow + OpenLineage 01/12/2026** ([ADR-002](../../docs/adr/adr-002-orchestration-airflow-openlineage.md)) | 16 GB | 1,5–2 ngày | **Xong** (Dagster) → **chuyển Airflow 01/12/2026: xong** — `lakehouse_daily` 182 task/22 phút, ingest tự chạy ~3 phút, bảo trì 1,5 phút, lineage Marquez ([báo cáo 07b](reports/phase-07b-airflow-openlineage-results.md)) |
| [08](phase-08-bi-cutover-and-decommission.md) | Metabase sang Trino, dọn DWH Postgres cũ | 16 GB | 1–1,5 ngày | **Đang làm** — 54/54 card chạy trên Trino; chờ duyệt xóa DWH cũ |
| [09](phase-09-cdc-debezium-redpanda.md) | CDC: Redpanda + Debezium + Iceberg sink trên DB sandbox | 16 GB | 3–5 ngày | **Đang làm** (MVP chạy 01/12, còn test hoãn) |
| [10](phase-10-camera-streaming-hot-path.md) | 10a: ghép stack trạm IoT (gateway, Redpanda, TimescaleDB, Iceberg, mart); 10b: camera RTSP (MediaMTX + GIS) | 16 GB (10a) | 3–5 ngày | 10a chờ sau pha 09 |
| [11](phase-11-catalog-lineage-openmetadata.md) | Catalog, lineage, glossary, PII tag (OpenMetadata) | 32 GB | 2–3 ngày | Chờ 32 GB |
| [12](phase-12-serving-gis-api-wso2.md) | Serving GIS/Map/App (PostGIS) + API qua WSO2 | 32 GB | 3–5 ngày | Chờ yêu cầu GIS |
| [13](reports/phase-13-superset-html-viewer-results.md) | **Thay công cụ xem dữ liệu 01/12/2026** ([ADR-003](../../docs/adr/adr-003-superset-html-iot-no-grafana.md)): Superset thay Metabase, bỏ Grafana, trang HTML IoT, cảnh báo IoT = DAG Airflow `iot_alerts` | 10 GB | 1 ngày | **Xong** (báo cáo pha 13) |
| [14](reports/phase-14-alerts-ui-lineage-results.md) | **Cảnh báo IoT hiện trên trang HTML :8800** (`alert_events`/`alert_state`, `/api/alerts`) + **lineage đầy đủ** (loader file, poller IoT, Kafka Connect, CDC → Marquez) | 10 GB | 1 ngày | **Xong** (báo cáo pha 14) |
| [16](reports/phase-16-airflow-pool-connect-watchdog-results.md) | **Độ tin cậy điều phối**: pool `dbt_heavy` + `parallelism=6` (hết bỏ đói `iot_alerts`), DAG `connect_watchdog` tự restart task Kafka Connect FAILED + cảnh báo `connect-task-failed` | 10 GB | 0,5 ngày | **Xong** (báo cáo pha 16) |

**Tổng ước lượng** (thô, chưa kiểm chứng): pha 01–09 ≈ 14–20 ngày công; pha 10–12 ≈ 9–14 ngày công.

## Phụ thuộc
01 → 02 (cổng) → 03 → 04 → 05 → {06, 07} → 08. 09 sau 04 (dùng chung khung raw). 10–12 cần 32 GB và đầu vào riêng.
DWH Postgres hiện tại **chạy song song** làm mốc đối chiếu tới hết pha 08.

## Nguyên tắc xuyên suốt
- Mỗi pha phải có **đối chiếu số liệu với mốc** + test tự động trước khi đánh dấu xong.
- Không đụng dữ liệu nguồn; mọi thay đổi cấu hình container nguồn phải được duyệt riêng.
- Bí mật chỉ ở `.env`; ghim phiên bản image ≥ 2 tuần tuổi.

## Cần duyệt
1. ADR D1–D9 (đặc biệt D6 ClickHouse, D7 Dagster, D9 phạm vi WSO2).
2. Bắt đầu pha 01–08 trên máy 16 GB, dừng ở cổng pha 02 để báo kết quả đo.
3. **D-CDC** (pha 09): dựng **container Postgres sandbox riêng** bật `wal_level=logical` để thử CDC, không đụng container nguồn.

## Câu hỏi còn mở
- Camera: dữ liệu gì (trạng thái, sự kiện AI…), tần suất, API đẩy hay kéo, N ngày lưu nóng bao nhiêu, có cần lưu lạnh dài hạn?
- Tổ chức đã có WSO2 (vd LGSP) và chuẩn điều phối (Airflow?) chưa?
- Khi nào nối được DB sống? Ai cấp quyền `wal_level=logical`/replication?
- Kênh cảnh báo (email, Telegram, Zalo, webhook)? Lịch chạy mong muốn (giờ/ngày)?
- Yêu cầu tuân thủ dữ liệu cá nhân (Nghị định 13/2023/NĐ-CP, luật BVDLCN) — ai là đầu mối xác nhận?
- GIS: đội nào dùng, cần WMS/WFS (GeoServer) hay API vector tiles?
