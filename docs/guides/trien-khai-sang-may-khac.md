# Triển khai sang máy khác

> Lập 03/12/2026 từ kiểm tra container đang chạy. **Chưa lần nào triển khai thử trên máy sạch**: các bước dưới là kế hoạch, chưa phải quy trình đã kiểm chứng.

## 1. Dữ liệu đang nằm ở đâu

| Nơi | Chứa | Mang đi thế nào |
|---|---|---|
| Volume `ioc_seaweedfs_data` (~2,7 GB) | Toàn bộ bảng lakehouse (Parquet, metadata Iceberg) | Backup S3 hoặc chép volume |
| Volume `ioc_dwh_pg_data` | Catalog Iceberg; metadata Airflow, Superset, OpenMetadata | `pg_dump` |
| Volume `ioc_laocai_pg18_data` (~2 GB) | DB nguồn | Production dùng DB thật; UAT khôi phục từ dump |
| Volume `ioc_redpanda_data` (~4,8 GB) | Kafka: sự kiện CDC, IoT, offset connector | Thường **không mang**: đăng ký lại connector, snapshot lại |
| Volume `station-pipeline_pgdata` | TimescaleDB IoT | `pg_dump`. Volume này **external**, xem mục 2 |
| 3 volume **tên ngẫu nhiên** của `ioc-kafka-connect` | Config, data, log mặc định của image | Không cần mang |
| Volume khác (`airflow_logs`, `trino_data`, `openmetadata_search_data`, `seaweedfs_admin_data`, `backup_db_data`, `cdc_sandbox_data`) | Log, tạm, chỉ mục, bản sao, sandbox | Bỏ qua (chỉ mục OM dựng lại được) |
| **Ngoài volume**, trong thư mục dự án | `.env`, `infra/trino/secrets/`, `data/` (inbox, mã tool), `backups/` | **Không nằm trong git** (trừ vài file mô tả trong `backups/`): chép riêng, qua kênh an toàn |
| Ngoài dự án | `crontab` (đồng bộ OpenMetadata) | Đặt lại tay |

## 2. Thứ sẽ làm máy mới không chạy được

| # | Vấn đề | Cách xử lý |
|---|---|---|
| 1 | `docker-compose.yml` khai volume `station-pipeline_pgdata` là `external` | `docker volume create station-pipeline_pgdata` trước, hoặc sửa compose thành volume thường (**nên sửa**) |
| 2 | Image tự dựng (`airflow`, `superset`, `kafka-connect`, `iot-poller`, `iot-viewer`) chỉ có trên máy này | Dựng lại từ Dockerfile (cần internet) hoặc `docker save` / `docker load` |
| 3 | Script khởi tạo Postgres chỉ chạy khi volume **trống** | Tạo role/DB thêm sau (vd `openmetadata`) phải làm tay |
| 4 | Connector sink IoT (`iceberg-sink-iot-stations-raw.json`) chưa thấy script đăng ký | Đăng ký qua REST Kafka Connect, nên viết script |
| 5 | Cổng chỉ bind `127.0.0.1`, riêng DB nguồn mở mọi giao diện với mật khẩu mặc định | Đặt mật khẩu mới, đóng cổng, thêm TLS trước khi cho máy khác gọi |

## 3. Chọn cách

| Cách | Làm gì | Dùng khi |
|---|---|---|
| **A. Dựng mới từ code, nạp lại từ nguồn** (khuyên) | Máy sạch, secret mới, chạy pipeline để sinh lại dữ liệu | Production, UAT mới |
| **B. Chuyển nguyên trạng** | A cộng khôi phục `pg_dump` và dữ liệu S3 từ backup | Cần giữ lịch sử: CDC, IoT quá 10 ngày, file của sở, nhật ký |

## 4. Cách A: thứ tự

1. Máy: Linux, Docker + Compose, RAM ≥ 32 GB, đĩa ≥ 200 GB.
2. `git clone` (cần commit và có remote: **hiện nhiều thay đổi chưa commit**).
3. Tạo `.env` từ `.env.example`, sinh mật khẩu mới; `python3 scripts/setup/generate-trino-secrets.py`.
4. Xử lý volume external (mục 2.1). Dựng image.
5. Bật nguồn và `dwh-postgres`; UAT: `bash scripts/ops/restore_docker_db.sh` và tạo role đọc `dwh_reader` (`infra/postgres/create-source-reader.sql`).
6. Bật lần lượt profile: `lakehouse` → `orchestration` → `bi` → `cdc` → `iot` → `governance`.
7. CDC: `bash scripts/tools/setup-cdc-ioc-laocai.sh`; đăng ký sink IoT.
8. Airflow: `bash scripts/demo/setup-airflow-connections.sh`; trigger 12 DAG `ingest_raw_*`.
9. Superset: `python3 scripts/bi/provision-superset.py`.
10. OpenMetadata: `bash scripts/tools/om-sync-all.sh`; đặt cron.
11. Cổng file: cấp mã mới bằng `scripts/tools/ingest-token.py`.
12. Kiểm: `bash scripts/demo/demo.sh check`, rồi DAG `demo_e2e`; so số dòng chính với máy cũ.

## 5. Cách B: thêm vào cách A

1. Máy cũ: dừng ghi (tạm dừng DAG, CDC), chạy `bash scripts/ops/backup-lakehouse.sh`, thêm `pg_dump` TimescaleDB, chép `data/`.
2. Máy mới, **trước** khi chạy pipeline: `pg_restore` `iceberg_catalog` (và metadata nếu cần), đưa `backups/lakehouse/s3/` vào bucket cùng tên.
3. Giữ nguyên tên bucket `lakehouse` vì catalog lưu đường dẫn `s3://lakehouse/...`.
4. Giữ `AIRFLOW_FERNET_KEY` nếu khôi phục DB `airflow` (đổi là hỏng connection đã mã hóa).

## 6. Việc nên làm để deploy thành một lệnh

- Bỏ khai báo volume external; gỡ `cdc-sandbox` và volume của nó.
- Script `bootstrap` gộp bước 3–11, chạy lại được nhiều lần.
- Đẩy image lên registry nội bộ, ghim phiên bản.
- Tách file compose cho production (cổng, TLS, `mem_limit`).
- **Diễn tập trên một máy sạch** và sửa tài liệu theo lỗi gặp.
