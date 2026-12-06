# Hạ tầng hiện tại — IOC Lào Cai Data Platform (UAT)

> Trạng thái đo ngày **03/12/2026** trên máy phát triển (WSL2). Số liệu RAM/dung lượng là đo thực tế; giới hạn lấy từ `docker-compose.yml`.
> Kiến trúc dữ liệu (5 khối, ETL, DQ): [system-architecture.md](system-architecture.md). Quyết định: [ADR-004](../adr/adr-004-openmetadata-bo-landing-hop-sftp-tam.md).

## 1. Máy chủ

| Hạng mục | Giá trị |
|---|---|
| Nền | WSL2 (Linux 6.6) trên Windows, một máy duy nhất, Docker Compose, một môi trường UAT |
| CPU / RAM / swap | 4 nhân / **9,9 GB** (không nâng được) / 24 GB swap |
| Đĩa | 1 TB, đã dùng 100 GB (Docker: image 52 GB, volume 12 GB, build cache 12 GB) |
| Máy đích dự kiến | 32 GB RAM — **chưa xác định máy và ngày** |
| Mạng Docker | `uat_cmc_default` (bridge duy nhất); dịch vụ gọi nhau theo tên container |
| Thư mục dự án | `/home/thanh/UAT_cmc` |

## 2. Danh mục dịch vụ

Profile compose: bật theo nhu cầu bằng `docker compose --profile <tên> up -d`. Dịch vụ không có profile luôn bật.

| Dịch vụ (container) | Image | Profile | Cổng host | RAM giới hạn | RAM thực dùng | Vai trò |
|---|---|---|---|---|---|---|
| postgres (`ioc-laocai-pg18`) | postgres:18 | – | **5433 (mọi giao diện)** | không đặt | 60–260 MB | Nguồn UAT `ioc_laocai`, chỉ đọc |
| dwh-postgres (`ioc-dwh-pg`) | postgres:18 | – | 127.0.0.1:5434 | 1 GB | ~180 MB | Catalog Iceberg (JDBC), metadata Airflow/Superset/OpenMetadata |
| gateway (`ioc-gateway`) | nginx 1.30.6 | lakehouse | không mở | 64 MB | – | Cổng nguồn **ngoài**: HTTP 8080 (API đối tác), nhật ký. Hiện còn proxy TCP 5432/5442 tới DB nguồn/sandbox — sẽ bỏ khi chuyển đọc thẳng (ADR-004 N1, N5) |
| seaweedfs (`ioc-seaweedfs`) | seaweedfs 4.53 | lakehouse | 127.0.0.1:8333 | 512 MB | ~180 MB | Lưu trữ S3 (bucket `lakehouse`, `landing` cũ, `backup`) |
| seaweedfs-admin | seaweedfs 4.53 | lakehouse | 127.0.0.1:12535 | 128 MB | ~50 MB | UI quản lý storage |
| trino (`ioc-trino`) | trino 483 | lakehouse | 127.0.0.1:8443 (HTTPS) | 1,5 GB | **~1,44 GB** | Engine SQL duy nhất: Iceberg + đọc DB nguồn qua gateway |
| airflow (`ioc-airflow`) | ioc-airflow (build) | orchestration | 127.0.0.1:8085 | 1,5 GB | ~0,92 GB | Điều phối + chạy dbt (Cosmos) + module nạp file |
| superset (`ioc-superset`) | ioc-superset 6.1.0 | bi | 127.0.0.1:8088 | 1,5 GB | 50–160 MB | BI, 7 dashboard |
| redpanda | redpanda v26.2.7 | cdc | không mở | 768 MB | ~95 MB | Kafka: CDC + IoT |
| kafka-connect | ioc-kafka-connect (build) | cdc | 127.0.0.1:8083 | 1,25 GB | ~410 MB | Debezium + Iceberg sink |
| cdc-sandbox | postgres:18 | cdc | không mở | 256 MB | ~20–30 MB | Bản sao 4 bảng làm nguồn CDC |
| iot-db | timescaledb-ha pg16 | iot | 127.0.0.1:5440 | 512 MB | ~110 MB | Hot path IoT (TimescaleDB + PostGIS) |
| iot-poller | ioc-iot-poller (build) | iot | không mở | 128 MB | ~27 MB | Kéo API trạm quan trắc 30 giây/lần |
| iot-viewer | ioc-iot-viewer (build) | iot | 127.0.0.1:8800 | 128 MB | ~31 MB | Trang HTML: bản đồ, cảnh báo, camera |
| iot-db-policy | timescaledb-ha pg16 | iot | – | 128 MB | – | Chạy một lần: retention 10 ngày + schema cảnh báo |
| mediamtx (`ioc-mediamtx`) | mediamtx 1.21.4 | iot | 127.0.0.1:8888 (HLS), 8889 (WebRTC), 9997 (API), 8189 | 256 MB | ~15 MB | Video RTSP → HLS, kéo khi có người xem |
| openmetadata | server 2.1.1 | governance | 127.0.0.1:8585 | 1,25 GB | ~0,91 GB | Danh mục, lineage, DQ |
| openmetadata-search | elasticsearch 9.3.0 | governance | không mở | 1,1 GB | ~0,9 GB | Chỉ mục tìm kiếm cho OpenMetadata |

Dịch vụ chạy theo lệnh, không có container thường trực: dbt và nạp file chạy **trong `ioc-airflow`** (`docker exec`); ingestion OpenMetadata chạy bằng container tạm (`scripts/tools/om-ingest.sh`).

## 3. Ngân sách RAM (điểm nghẽn chính)

| Chỉ số | Giá trị |
|---|---|
| Tổng giới hạn các dịch vụ đang bật | **~12 GB** (vượt RAM máy 9,9 GB) |
| Đang dùng thực tế | ~8,0 GB, khả dụng ~1,5 GB, **swap ~5,7 GB** |
| Lớn nhất | Trino 1,44 GB (sát giới hạn 1,5 GB), Airflow 0,92 GB, OpenMetadata 0,91 GB, Elasticsearch 0,9 GB |

Hệ quả: chạy được nhưng chậm khi swap; lúc pipeline đêm (02:00) chạy dbt song song có nguy cơ OOM kill. OpenMetadata + Elasticsearch (~1,8 GB) là phần thêm gần nhất gây quá tải; nên chạy đầy đủ trên máy 32 GB.

Bộ profile theo mục đích:

| Mục đích | Profile | Ghi chú RAM |
|---|---|---|
| Lakehouse tối thiểu | lakehouse | ~2,5 GB |
| + Điều phối + BI | lakehouse orchestration bi | ~5 GB |
| + CDC + IoT | cdc iot | ~6,5 GB |
| + Quản trị (OpenMetadata) | governance | ~8,5 GB, cần 32 GB để thoải mái |

## 4. Lưu trữ và dữ liệu

| Volume | Chứa | Dung lượng |
|---|---|---|
| `ioc_seaweedfs_data` | S3: file Parquet Iceberg, bucket cũ | ~1,8 GB |
| `ioc_dwh_pg_data` | Catalog Iceberg + metadata các ứng dụng | nhỏ (DB lớn nhất ~50 MB) |
| `ioc_laocai_pg18_data` | Nguồn UAT restore (908 bảng, 18 schema) | – |
| `ioc_redpanda_data`, `ioc_cdc_sandbox_data` | Kafka, sandbox CDC | – |
| `station-pipeline_pgdata` (external) | Dữ liệu IoT của stack cũ, **dùng lại, không tạo mới** | – |
| `ioc_openmetadata_search_data`, `ioc_om_ingest_venv` | Chỉ mục OpenMetadata, venv ingestion | – |
| `trino_data`, `airflow_logs`, `seaweedfs_admin_data` | Làm việc/log | – |

Cơ sở dữ liệu trong `ioc-dwh-pg`: `iceberg_catalog` (**quan trọng nhất**), `airflow`, `superset`, `openmetadata`; còn **tàn dư** `ioc_dwh` (DWH Postgres cũ), `dagster`, `metabase`, `postgres` — chờ dọn (script `scripts/ops/decommission-legacy-dwh.sh`).

## 5. Mạng và bảo mật

- Gần như mọi cổng chỉ bind `127.0.0.1`. **Ngoại lệ: DB nguồn `5433` mở mọi giao diện** — nên đổi sang `127.0.0.1` hoặc đóng ngoài LAN.
- Nguồn **ngoài** đi qua gateway (nhật ký ở `ioc-gateway`). Nguồn **nội bộ** đọc thẳng (quyết định 03/12/2026); hiện Trino và Debezium sandbox vẫn trỏ qua gateway, đổi ở lần khởi động lại kế tiếp.
- Trino: HTTPS 8443, xác thực mật khẩu, phân quyền file `infra/trino/etc/rules.json` (user `admin`, `dbt`, `bi`; `bi` chỉ đọc `mart_*`). Chứng chỉ và khóa ở `infra/trino/secrets/` (gitignore, sinh bằng `scripts/setup/generate-trino-secrets.py`).
- Mật khẩu/khóa chỉ ở `.env` (gitignore, 66 dòng, nhóm biến: DB, Trino, Airflow, Superset, camera `CAM_*`, OpenMetadata `OM_PG_PASSWORD`). `.env.example` là mẫu không có giá trị thật.
- Việc cần làm: đổi mật khẩu admin mặc định của OpenMetadata (đang là mặc định của bản cài); đổi mật khẩu camera đã lộ; camera mạng CMC cần mở cổng/allowlist (xem [camera-connection-troubleshooting](../guides/camera-connection-troubleshooting.md)).

## 6. Cấu hình then chốt

| Thành phần | Cấu hình |
|---|---|
| Trino | 1 node (coordinator kiêm worker), heap 1 GB, `query.max-memory` 512 MB; catalog `iceberg` (JDBC catalog, warehouse `s3://lakehouse/warehouse`), `src_ioc` (nguồn), `src_cdc_sandbox` |
| Airflow | 3.4 LocalExecutor, gộp scheduler + dag-processor + api-server trong 1 container; pool `dbt_heavy` 2 slot; `PARALLELISM` 6; Cosmos chạy mỗi model dbt = 1 task |
| dbt | dbt-core 1.12.7 + dbt-trino 1.12.0, chạy trong `ioc-airflow` tại `/opt/dbt` |
| Lịch | `ingest_raw_*` 02:00, rồi `core_silver_dwh` và `mart_*` chạy theo Asset; `iceberg_maintenance` 03:30; `iot_alerts` mỗi 5 phút; `connect_watchdog` |
| Elasticsearch | heap 512 MB, single-node, tắt bảo mật (chỉ trong mạng Docker) |
| OpenMetadata | DB `openmetadata` ở `ioc-dwh-pg`; xác thực `basic`; không chạy container ingestion kèm sẵn |
| MediaMTX | RTSP qua TCP, `sourceOnDemand` (đóng sau 20 giây không người xem); video không đi qua Kafka |
| Poller IoT | 30 giây/lần, tối đa 10 request/giây, giữ nóng 10 ngày ở TimescaleDB |

## 7. Vận hành

Bật đầy đủ (cần RAM lớn):
`set -a; . ./.env; set +a; docker compose --profile lakehouse --profile orchestration --profile bi --profile cdc --profile iot --profile governance up -d`

| Việc | Lệnh |
|---|---|
| Kiểm tra sức khỏe | `docker ps` (cột Status), `docker stats --no-stream` |
| dbt chạy tay | `docker exec -w /opt/dbt -e DBT_PROFILES_DIR=/opt/dbt ioc-airflow /opt/venv/bin/dbt <lệnh>` |
| Nạp file chạy tay | `docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py --source <tên> --dir /data/...` |
| Ingest OpenMetadata | `bash scripts/tools/om-ingest.sh trino` rồi `bash scripts/tools/om-ingest.sh dbt` |
| Camera Trấn Yên (IP động) | `python3 scripts/tools/refresh-tranyen-camera-ips.py` |
| Test | `scripts/tests/{test-cdc.sh,test-external-source.sh,iot-recon-timescale-kafka-iceberg.py}`, `scripts/tools/test-camera-rtsp.py` |

Giao diện: Airflow :8085 · Superset :8088 · Trang IoT :8800 · OpenMetadata :8585 · Storage S3 :12535 · Trino :8443. Khôi phục nguồn UAT: [runbook_uat_restore.md](../guides/runbook_uat_restore.md).

## 8. Sao lưu và khôi phục

Script: `bash scripts/ops/backup-lakehouse.sh [số-bản-giữ=7]` (chạy tay hoặc cron; **không chạy trùng 03:30**, giờ bảo trì Iceberg). Đích: `backups/lakehouse/` trên đĩa host (ngoài volume Docker, đã gitignore).

| Hạng mục | Cách sao lưu | Giữ |
|---|---|---|
| `iceberg_catalog` (mất là mất mọi bảng Iceberg), `airflow`, `superset`, `openmetadata` | `pg_dump -Fc` từng DB → `backups/lakehouse/<ngày-giờ>/*.dump` | 7 bản gần nhất |
| Dữ liệu S3 (bucket `lakehouse`, `backup`) | Chép tăng dần qua S3 API → `backups/lakehouse/s3/` (file Iceberg bất biến nên chỉ chép file mới, không xóa bản cũ) | Tích lũy |
| Nguồn UAT | Gói dump `backups/ioc-uat-20261126/` + [runbook](../guides/runbook_uat_restore.md) | – |
| DWH cũ | `backups/dwh-legacy-20261201` | – |

Thứ tự trong script là bắt buộc: dump catalog **trước**, chép S3 **sau**, để mọi file mà catalog nhắc tới đều có trong bản S3.

Khôi phục (tóm tắt): dựng `ioc-dwh-pg` và SeaweedFS trống → `pg_restore -d <db> <db>.dump` → đưa `backups/lakehouse/s3/<bucket>/` về bucket cùng tên bằng S3 API. **Chưa diễn tập khôi phục đầy đủ** (xem mục 9, việc 2).

Còn thiếu: lịch tự chạy (cron/Airflow), sao lưu ra máy/đĩa khác (hiện cùng một máy), diễn tập khôi phục.

## 9. Khoảng trống và việc để hạ tầng "chuẩn"

| # | Việc | Mức |
|---|---|---|
| 1 | Chốt máy đích 32 GB; đặt lại `mem_limit` cho cả stack theo máy đó | Cao |
| 2 | Đặt lịch chạy `backup-lakehouse.sh`, chép bản sao sang đĩa/máy khác, **diễn tập khôi phục** (script đã có, chưa có lịch) | Cao |
| 3 | Đóng cổng 5433 ra ngoài | Cao |
| 4 | Endpoint công khai có TLS cho cổng nhận file (ADR-004) | Trung bình, trước khi triển khai tool ở sở |
| 5 | Dọn: container `station-pipeline-*` cũ, DB `ioc_dwh/dagster/metabase`, bucket `lock-test`/`landing`, volume cũ | Trung bình |
| 6 | Đổi mật khẩu admin OpenMetadata và mật khẩu camera | Trung bình |
| 7 | Giám sát hạ tầng (RAM, đĩa, container chết) và cảnh báo thật `ALERT_WEBHOOK_URL` | Trung bình |
| 8 | Tile bản đồ offline thay OSM công cộng | Thấp |

## 10. Cấu trúc thư mục hạ tầng

| Đường dẫn | Nội dung |
|---|---|
| `docker-compose.yml`, `.env`, `.env.example` | Định nghĩa stack và biến |
| `infra/gateway/` | `nginx.conf` |
| `infra/trino/` | `etc/` (config, catalog, `rules.json`), `secrets/` (gitignore) |
| `infra/seaweedfs/` | `entrypoint.sh` |
| `infra/postgres/` | `init-dwh.sh`, schema catalog Iceberg, role đọc nguồn |
| `infra/cdc/` | Kafka Connect + connector Debezium/Iceberg |
| `infra/superset/` | Dockerfile, `superset_config.py`, `start-superset.sh` |
| `infra/iot/`, `infra/mediamtx/` | Retention/alerts SQL, cấu hình MediaMTX |
| `infra/openmetadata/` | Cấu hình ingestion Trino và dbt |
| `scripts/{setup,ops,tools,tests,bi}/` | Sinh secret, vận hành/khôi phục, công cụ, kiểm thử, dựng dashboard |
