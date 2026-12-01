# ADR-001: Kiến trúc đích lakehouse cho IOC Lào Cai

- **Trạng thái:** ĐÃ DUYỆT (01/12/2026) kèm điều chỉnh ở mục 0
- **Ngày:** 01/12/2026
- **Bối cảnh:** bản vẽ kiến trúc của chủ dự án (nguồn API/Batch/Streaming/DB → WSO2 → Storage → staging → DWH → mart → BI;
  nhánh Kafka cho camera; bọc data governance; không dùng Spark; nhiều file cần lưu phân tán).
  Hiện trạng: Postgres DWH + dbt-postgres + Metabase đang chạy (xem `docs/architecture/system-architecture.md`).
- **Phần cứng:** máy 16 GB (WSL đang 10 GB) → sau lên 32 GB.
- Sơ đồ đích: `plans/261201-1002-lakehouse-target-architecture/visuals/target-architecture.png`

## 0. Điều chỉnh khi duyệt (01/12/2026) — có hiệu lực, ghi đè mục 1–3 nếu mâu thuẫn

| # | Điều chỉnh | Nguồn |
|---|---|---|
| A1 | **D1 đổi MinIO → SeaweedFS** (S3 API, Apache-2.0). Lý do: kho `minio/minio` trên GitHub đã **archive (04/2026)**, bản phát hành cuối 10/2025, **không còn image** trên Docker Hub/Quay (đã kiểm tra 01/12/2026). SeaweedFS thiết kế cho **lưu phân tán rất nhiều file nhỏ** — khớp lưu ý "nhiều file" của bản vẽ. Vẫn là S3 API nên đổi kho khác sau này không ảnh hưởng Trino/Iceberg | Kiểm chứng kỹ thuật |
| A2 | **D9 đổi: MỌI nguồn đi qua gateway** (không đi thẳng). Tổ chức đã có WSO2; ở máy dev dựng **gateway giả lập đơn giản (nginx)**: proxy TCP cho DB, reverse proxy HTTP cho API/file, ghi nhật ký truy cập | Ghi chú chủ dự án |
| A3 | **Nguồn giả lập = chính DB IOC Lào Cai** (`ioc_laocai`, restore từ các file SQL/dump) | Ghi chú chủ dự án |
| A4 | **Giữ WSL 10 GB**, hạ quy mô dev; mục tiêu chạy được ở máy local, scale khi có tài nguyên (ngân sách mới ở mục 3b) | Ghi chú chủ dự án |

## 1. Quyết định

| # | Quyết định | Lý do ngắn |
|---|---|---|
| D1 | **Storage = MinIO (S3) + Iceberg**, catalog JDBC đặt trong Postgres metadata sẵn có | Không AWS; mở, lịch sử/time travel, schema evolution; catalog JDBC không thêm service |
| D2 | **Engine = Trino**; **dbt giữ nguyên, đổi adapter sang dbt-trino** | dbt chạy SQL trên Trino; Trino cũng đọc thẳng Postgres nguồn và phục vụ BI |
| D3 | **Không Spark** | Dữ liệu nhỏ (~1,5 GB); dbt + Trino đủ |
| D4 | **Một bus sự kiện: Redpanda (Kafka API) + Schema Registry**, dùng chung cho CDC và camera | Nhẹ hơn Kafka+ZooKeeper/KRaft+Connect riêng ở máy dev; prod đổi sang Kafka được vì cùng API |
| D5 | **CDC = Debezium qua Kafka Connect → Iceberg sink**; trước khi có DB sống: kéo theo lô qua Trino | Nguồn hiện là bản restore (không có thay đổi); CDC cần `wal_level=logical` |
| D6 | **Hot path camera = ClickHouse** (TTL N ngày, bảng trạng thái mới nhất); kho lạnh Iceberg tùy chọn | Bản vẽ yêu cầu "lưu N ngày rồi xóa": TTL là tính năng gốc của ClickHouse; Iceberg xóa theo hàng sinh delete file, không hợp |
| D7 | ~~Điều phối = Dagster~~ → **ĐÃ ĐỔI sang Airflow + OpenLineage ngày 01/12/2026, xem [ADR-002](adr-002-orchestration-airflow-openlineage.md)** (Dagster cũ: dagster-dbt, sensor, asset checks) | Asset checks khớp yêu cầu governance từng bước; nhẹ hơn Airflow. Đổi sang Airflow nếu tổ chức đã chuẩn hóa Airflow |
| D8 | **Governance**: hợp đồng ở mọi biên + đối chiếu từng chặng + DQ + catalog/lineage (dbt docs → OpenMetadata ở 32 GB) | Bản vẽ yêu cầu "từng bước đều phải kiểm soát, checking, đối chiếu mẫu" |
| D9 | **WSO2 chỉ đứng ở biên API** (vào: API camera/hệ thống khác; ra: API dữ liệu cho GIS/app). Ưu tiên WSO2 sẵn có của tổ chức | WSO2 là API gateway, không phải công cụ vận chuyển DB/file/stream |




--->> hiện tại wso2 đã có rồi, nhưng mình dev ở máy thì cứ giả lập 1 cái gateway bình thường (không quá quan trọng cái gateway này)


--> db nguồn có giả lập thì lấy chính db có các file sql đó (db của IOC lào cai để giả lập nguồn luôn)





## 2. Nhận xét bản vẽ của bạn (đồng ý / điều chỉnh)

1. **Đồng ý** khung tổng: nguồn → storage → staging → DWH → mart → khai thác, bọc governance, không Spark, Kafka cho camera.
2. **WSO2:** không nên cho mọi nguồn đi qua gateway. DB (CDC/batch), file, stream đi thẳng vào ingest; WSO2 chỉ cho API (xác thực, rate-limit, nhật ký truy cập) và để xuất API dữ liệu ra ngoài.
3. **Storage/staging/DWH là MỘT kho** trên MinIO+Iceberg, chia namespace: `landing` (file gốc) → `raw` → `silver` (staging) → `dwh` (dim/fct) → `mart_*`. Không copy sang DB DWH riêng → ít bản sao, một nơi governance.
4. **"ETL hoặc cách nào đó"** → ELT bằng dbt trên Trino. **NiFi**: chưa cần (nặng, ~2–4 GB); cân nhắc khi số nguồn file/API dị thể nhiều và cần người vận hành cấu hình bằng giao diện.
5. **Kafka cho camera: đồng ý**, kèm điều kiện: chỉ **sự kiện/trạng thái/metadata** đi qua Kafka, **không truyền video** (video thuộc hệ thống VMS). 10k camera × 1 sự kiện/10 giây ≈ 1.000 msg/s — 1 broker xử lý được; prod nên 3 broker để HA.
6. **"Staging lưu 5–10 ngày rồi xóa" cho camera** → ClickHouse với TTL; dashboard 10k camera đọc bảng trạng thái mới nhất. Lịch sử dài hạn (nếu governance yêu cầu) ghi thêm vào Iceberg.
7. **"Nhiều file, lưu phân tán"** → MinIO phân tán (erasure coding, ≥4 ổ/nút khi lên prod); bố cục `landing/<nguồn>/<thực thể>/ingest_date=YYYY-MM-DD/`; Iceberg compaction (`optimize`) gom file nhỏ; vòng đời (lifecycle) cho landing.
8. **Governance cụ thể hóa** (bản vẽ mới nêu nguyên tắc): xem phase 03 và 11.



 ---> không thể đi thẳng được, vẫn phải qua cái hệ thoogns ws02 đó (của hệ thống nó là bảo mật rồi các thứ, nhưng hiện giờ cứ dựng tạm gateway đơn giản để dev)
## 3. Ngân sách RAM (ước lượng, đo thật ở phase 02)

| Thành phần | 16 GB (WSL nâng lên 12 GB) | 32 GB (WSL ~26 GB) |
|---|---|---|
| Postgres nguồn | 0,3 | 0,3 |
| Postgres metadata (Iceberg catalog, Metabase, Dagster) | 0,5 | 0,5 |
| MinIO | 0,3 | 0,5 |
| Trino | 2,5 | 4 |
| Metabase | 1,5 | 1,5 |
| Dagster | 0,8 | 0,8 |
| dbt / loader (khi chạy) | 0,8 | 0,8 |
| Postgres DWH cũ (chỉ khi chạy song song đối chiếu) | 1,0 | – |
| Redpanda + Kafka Connect (CDC) | 2,0 | 2,5 |
| ClickHouse (camera) | – | 3 |
| OpenMetadata + OpenSearch | – | 4 |
| PostGIS + feature service | – | 1 |
| **Tổng** | **~9,7** | **~19** |

16 GB chạy được phase 01–09 nhưng sát (có thể tạm tắt Metabase khi chạy nặng). Phase 10–12 cần 32 GB.

### 3b. Ngân sách dev thực tế (thay bảng trên, theo A4 — WSL giữ 10 GB)
Đo 01/12/2026: WSL 10 GB, đã dùng ~5,5 GB (gồm cả dự án khác `station-pipeline` ~0,35 GB), còn ~4 GB.
Phần **thêm mới** được giới hạn bằng `mem_limit`, mục tiêu **≤ 2,5 GB** để chừa chỗ cho việc khác:

| Thành phần mới | `mem_limit` | Ghi chú |
|---|---|---|
| Trino | 1,5 GB (heap 1 GB, query ≤ 512 MB) | scale: tăng heap + thêm worker |
| SeaweedFS (master + volume + filer + S3, 1 container) | 512 MB | scale: tách node, nhiều volume server |
| Gateway nginx | 64 MB | prod: WSO2 của tổ chức |
| dbt-trino (chỉ khi chạy) | 768 MB | – |
| Dagster (pha 07), Redpanda + Connect (pha 09) | đo lại khi tới pha | có thể tắt Metabase khi thử CDC |



--> hiện tại tôi đang mục tiêu chạy được ở local này và scale lên nếu sau này có tài nguyên 
## 4. Hệ quả
- (+) Kiến trúc thống nhất cho mọi loại nguồn; lịch sử dữ liệu (time travel); định dạng mở; mở rộng camera/GIS không phá cấu trúc.
- (−) Nhiều thành phần vận hành hơn hiện tại; Trino cần HTTPS khi dùng mật khẩu; Iceberg cần bảo trì định kỳ; phải viết lại phần SQL đặc thù Postgres.
- Giữ nguyên: kiến trúc logic, 4 model canonical + hợp đồng, logic mart, DQ, nội dung dashboard, loader + kiểm tra hợp đồng file.
