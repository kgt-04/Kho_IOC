# Plan: Chuyển sang kiến trúc lakehouse (SeaweedFS S3 + Iceberg + Trino + dbt) bọc data governance

- **Trạng thái:** ĐANG THỰC HIỆN (duyệt 01/12/2026, điều chỉnh A1–A4 trong ADR) · **Tạo:** 01/12/2026 · **Work context:** `/home/thanh/UAT_cmc`
- **Quyết định & nhận xét bản vẽ:** [docs/adr/adr-001-lakehouse-target-architecture.md](../../docs/adr/adr-001-lakehouse-target-architecture.md)
- **Sơ đồ đích:** [visuals/target-architecture.png](visuals/target-architecture.png)
- **Hiện trạng:** [docs/system-architecture.md](../../docs/system-architecture.md)

## Luồng đích
`Nguồn (DB · file · API · stream)` → `ingest (batch Trino / CDC Debezium / loader / WSO2 cho API)` →
`MinIO + Iceberg: landing → raw → silver → dwh → mart_*` (dbt-trino chạy trên Trino) → `Metabase · GIS/App` ;
nhánh camera: `Redpanda → ClickHouse (TTL N ngày) → dashboard thời gian thực`. Governance bọc mọi chặng.

## Các pha

| Pha | Nội dung | Máy | Ước lượng | Trạng thái |
|---|---|---|---|---|
| [01](phase-01-adr-and-environment.md) | Chốt quyết định, quy ước đặt tên, ghim phiên bản (giữ WSL 10 GB) | 16 GB | 0,5 ngày | **Xong** |
| [02](phase-02-lakehouse-core-spike.md) | **Spike + cổng go/no-go**: gateway, SeaweedFS, Trino, Iceberg, dbt-trino, Metabase→Trino | 16 GB | 1 ngày | **Đang làm** |
| [03](phase-03-governance-foundation.md) | Khung governance: nhật ký chạy, đối chiếu từng chặng, so mẫu, retention | 16 GB | 1,5–2 ngày | Chờ duyệt |
| [04](phase-04-batch-ingest-ioc-db.md) | DB IOC → raw Iceberg (batch qua Trino), có đối chiếu | 16 GB | 1,5–2 ngày | Chờ duyệt |
| [05](phase-05-port-dbt-silver-dwh-mart.md) | Chuyển silver/dwh/mart sang dbt-trino, chạy song song đối chiếu | 16 GB | 2,5–3,5 ngày | Chờ duyệt |
| [06](phase-06-file-ingest-landing-zone.md) | File → landing bất biến → raw; 17 kịch bản + mới | 16 GB | 1–1,5 ngày | Chờ duyệt |
| [07](phase-07-orchestration-dagster.md) | Dagster: lịch, sensor, asset checks, cảnh báo, bảo trì Iceberg | 16 GB | 1,5–2 ngày | Chờ duyệt |
| [08](phase-08-bi-cutover-and-decommission.md) | Metabase sang Trino, dọn DWH Postgres cũ | 16 GB | 1–1,5 ngày | Chờ duyệt |
| [09](phase-09-cdc-debezium-redpanda.md) | CDC: Redpanda + Debezium + Iceberg sink trên DB sandbox | 16 GB | 3–5 ngày | Chờ duyệt (cần D-CDC) |
| [10](phase-10-camera-streaming-hot-path.md) | Camera: topic + ClickHouse TTL + giả lập 10k camera | 32 GB | 4–6 ngày | Chờ đặc tả camera |
| [11](phase-11-catalog-lineage-openmetadata.md) | Catalog, lineage, glossary, PII tag (OpenMetadata) | 32 GB | 2–3 ngày | Chờ 32 GB |
| [12](phase-12-serving-gis-api-wso2.md) | Serving GIS/Map/App (PostGIS) + API qua WSO2 | 32 GB | 3–5 ngày | Chờ yêu cầu GIS |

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
