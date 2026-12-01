# Nền tảng dữ liệu Lakehouse IOC Lào Cai — v1

Nền tảng tích hợp, chuẩn hóa và phục vụ dữ liệu cho Hệ thống IOC Lào Cai (môi trường UAT/dev).
Mọi nguồn đi qua gateway (giả lập WSO2), dữ liệu lưu dạng Iceberg trên S3 (SeaweedFS), biến đổi bằng
dbt chạy trên Trino, điều phối bằng Apache Airflow (Cosmos) + lineage OpenLineage/Marquez, phục vụ BI bằng Apache Superset (IoT xem bằng trang HTML trực tiếp). Có thêm luồng CDC (Debezium →
Redpanda → Iceberg) và luồng IoT trạm quan trắc gần thời gian thực.

Quyết định kiến trúc: [ADR-001](docs/adr/adr-001-lakehouse-target-architecture.md) ·
Kiến trúc chi tiết: [system-architecture.md](docs/architecture/system-architecture.md) ·
Kế hoạch các pha: [plans/261201-1002-lakehouse-target-architecture](plans/261201-1002-lakehouse-target-architecture/plan.md)

## 1. Kiến trúc tóm tắt

```
Nguồn ──► gateway nginx (giả lập WSO2, có nhật ký; TCP cho DB, HTTP cho API)
  ├─ DB IOC ioc_laocai (Postgres 18) ── Trino catalog src_ioc (role dwh_reader, chỉ đọc theo cột) ──┐
  ├─ File CSV/XLSX ── loader (hợp đồng cột) ── landing S3 bất biến (sha256) ────────────────────────┤
  ├─ CDC: cdc-sandbox ── Debezium (Kafka Connect) ── Redpanda ── Iceberg sink ─────────────────────┤
  └─ API trạm IoT ── iot-poller ── TimescaleDB (lưu nóng) + Redpanda ── Iceberg (lưu lạnh) ───────┤
                                                                                                    ▼
 SeaweedFS (S3) + Iceberg (catalog JDBC trong dwh-postgres) ── dbt-trino:
   raw → silver (canonical) → dwh (dim/fct) → dq → mart_*      + governance (gov.*: đối chiếu, run log)
                                                                                                    ▼
 Trino (HTTPS, phân quyền file) ──► Superset · trang HTML IoT   Airflow: lịch, sensor, test dbt, bảo trì
```

## 2. Cấu trúc thư mục

```
.
├── docker-compose.yml        # toàn bộ dịch vụ, chia theo profile
├── .env.example              # mẫu biến môi trường (bản thật: .env, không commit)
├── infra/                    # cấu hình hạ tầng theo dịch vụ
│   ├── gateway/              # nginx.conf (mount CẢ THƯ MỤC vào /etc/nginx -> chỉ cần reload)
│   ├── trino/                # etc/ (catalog, phân quyền), secrets/ (sinh tự động, không commit)
│   ├── seaweedfs/            # entrypoint S3
│   ├── postgres/             # init-dwh.sh, create-source-reader.sql, iceberg-jdbc-catalog-schema.sql
│   ├── cdc/                  # kafka-connect/ (image Debezium + Iceberg sink), connectors/*.json
│   └── iot/                  # chính sách lưu nóng TimescaleDB
├── src/
│   ├── dbt_lakehouse/        # dự án dbt-trino: models/{raw,silver,dwh,dq,mart}, macros, tests, seeds
│   ├── data_loader/          # loader file CSV/XLSX -> landing S3 + iceberg.raw.ext_*
│   ├── airflow/              # Airflow + Cosmos: dags/ (lakehouse_daily, ingest_files_*, iceberg_maintenance), OpenLineage
│   └── iot_station/          # pipeline IoT trạm quan trắc (poller, viewer = trang HTML trực tiếp, db) — trước là src/cam_306
├── scripts/
│   ├── setup/                # generate-trino-secrets.py
│   ├── bi/                   # provision-superset.py, verify-superset.py (+ superset_charts/roles); đặc tả SQL ở legacy/metabase/
│   ├── tests/                # test-external-source.sh, test-cdc.sh, iot-recon-timescale-kafka-iceberg.py
│   ├── tools/                # generate-dbt-*.py, generate-sample-files.py, dump_explorer.py, check_checksums.sh, cdc-*
│   └── ops/                  # restore_uat_db.sh, restore_docker_db.sh, post_restore_sanitize.sql, decommission-legacy-dwh.sh
├── docs/
│   ├── architecture/         # system-architecture.md, diagrams/
│   ├── adr/                  # quyết định kiến trúc
│   ├── guides/               # data-flow-guide (LUỒNG DỮ LIỆU), naming-conventions-lakehouse, external-sources-guide, runbook_uat_restore
│   ├── reference/            # schema nguồn, database_architecture, ref_*.sql
│   └── archive/              # tài liệu thời DWH Postgres cũ, ghi chú yêu cầu gốc
├── legacy/dbt_postgres/      # dự án dbt-postgres cũ (đã gỡ khỏi vận hành, chỉ để tham chiếu)
├── data/                     # contracts/, samples/, inbox/ (nguồn ngoài thật, không commit)
├── backups/                  # gói dump UAT + sao lưu DWH cũ
└── plans/                    # kế hoạch & báo cáo từng pha
```

## 3. Khởi động

Chuẩn bị (một lần):

```bash
cp .env.example .env                          # điền mật khẩu thật
set -a; . ./.env; set +a
python3 scripts/setup/generate-trino-secrets.py   # cert + password.db cho Trino
```

Luôn nạp `.env` trước khi gọi `docker compose` (`set -a; . ./.env; set +a`). Các profile:

| Profile | Dịch vụ | Lệnh bật |
|---|---|---|
| (mặc định) | `postgres` (nguồn ioc_laocai), `dwh-postgres` (catalog Iceberg, metadata Superset/Airflow/Marquez) | `docker compose up -d postgres dwh-postgres` |
| `lakehouse` | `gateway`, `seaweedfs`, `trino` | `docker compose --profile lakehouse up -d` |
| `orchestration` | `airflow` | `docker compose --profile lakehouse --profile orchestration up -d --no-deps airflow` |
| `lineage` | `marquez`, `marquez-web` | `docker compose --profile lineage up -d --no-deps marquez marquez-web` |
| `bi` | `superset` | `docker compose --profile bi up -d --no-deps superset` |
| `cdc` | `cdc-sandbox`, `redpanda`, `kafka-connect` | `docker compose --profile lakehouse --profile cdc up -d` rồi `scripts/tests/test-cdc.sh setup` |
| `iot` | `iot-db`, `iot-db-policy`, `iot-poller`, `iot-viewer` | `docker compose --profile iot up -d` (cần gateway + redpanda) |
| `tools` | `dbt-trino`, `loader` (chạy theo lệnh) | xem mục 4 |

Cổng (chỉ 127.0.0.1, trừ nguồn):

| Dịch vụ | Container | Cổng |
|---|---|---|
| Postgres nguồn | ioc-laocai-pg18 | 5433 |
| dwh-postgres | ioc-dwh-pg | 5434 |
| SeaweedFS S3 | ioc-seaweedfs | 8333 |
| Trino (HTTPS) | ioc-trino | 8443 |
| Superset (BI) | ioc-superset | 8088 |
| Airflow UI | ioc-airflow | 8085 |
| Marquez API / UI (lineage) | ioc-marquez / ioc-marquez-web | 5000 / 3010 |
| Kafka Connect REST | ioc-kafka-connect | 8083 |
| TimescaleDB IoT | ioc-iot-db | 5440 |
| Trang HTML IoT (bản đồ, trạng thái, biểu đồ, heartbeat, khung camera) | ioc-iot-viewer | 8800 |
| Storage S3 (SeaweedFS admin) — duyệt bucket landing/lakehouse/backup, file Parquet Iceberg, dung lượng | ioc-seaweedfs-admin | 12535 |

Truy cập giao diện (chỉ máy chủ, 127.0.0.1):
- **Superset** http://127.0.0.1:8088: `admin` (mật khẩu `SUPERSET_ADMIN_PASSWORD`) — 7 dashboard + SQL Lab; `viewer` (mật khẩu `SUPERSET_VIEWER_PASSWORD`) — chỉ xem 7 dashboard.
- **Trang HTML IoT** http://127.0.0.1:8800 — không đăng nhập; giờ hiển thị Việt Nam. Cảnh báo IoT do DAG Airflow `iot_alerts` (5 phút/lần, `ALERT_WEBHOOK_URL`).
- Quyết định: [ADR-003](docs/adr/adr-003-superset-html-iot-no-grafana.md).

## 4. Lệnh vận hành chính

```bash
set -a; . ./.env; set +a
dbt() { docker compose --profile tools --profile lakehouse run --rm -T dbt-trino "$@"; }
dbt run --select path:models/mart          # dựng lại mart
dbt test                                    # kiểm thử dữ liệu + governance
dbt build                                   # toàn pipeline (Airflow chạy lịch 02:00)

# Nạp file nguồn ngoài
docker compose --profile tools --profile lakehouse run --rm loader --source demo --dir /data/samples/demo

# BI: dựng/cập nhật 7 dashboard Superset (cần profile bi đang chạy) và kiểm chứng
python3 scripts/bi/provision-superset.py
python3 scripts/bi/verify-superset.py

# Kiểm thử
bash scripts/tests/test-external-source.sh --no-dbt
bash scripts/tests/test-cdc.sh recon
python3 scripts/tests/iot-recon-timescale-kafka-iceberg.py

# Gateway: sửa infra/gateway/nginx.conf rồi nạp lại (không cần tạo lại container)
docker exec ioc-gateway sh -c 'nginx -t && nginx -s reload'

# Sinh lại tầng raw dbt khi nguồn thêm bảng
python3 scripts/tools/generate-dbt-lakehouse-raw.py
```

Khôi phục dump UAT: `./scripts/tools/check_checksums.sh` rồi `./scripts/ops/restore_uat_db.sh`
(chi tiết: [runbook_uat_restore.md](docs/guides/runbook_uat_restore.md)).

## 5. Quy tắc an toàn

- UAT tuyệt đối không ghi/đồng bộ sang Production; luôn chạy `scripts/ops/post_restore_sanitize.sql` sau khi nạp dump.
- Nguồn chỉ đọc qua gateway với role tối thiểu (`infra/postgres/create-source-reader.sql`).
- Không commit `.env`, `infra/trino/secrets/`, `*.dump`, `*.tgz`, dữ liệu `data/inbox/`.

## 6. Tài liệu

- Kiến trúc: [docs/architecture/system-architecture.md](docs/architecture/system-architecture.md)
- **Luồng dữ liệu chi tiết (đọc đầu tiên): [docs/guides/data-flow-guide.md](docs/guides/data-flow-guide.md)** · sơ đồ [luong-du-lieu-v1.png](docs/architecture/diagrams/luong-du-lieu-v1.png)
- Quy ước đặt tên lakehouse: [docs/guides/naming-conventions-lakehouse.md](docs/guides/naming-conventions-lakehouse.md)
- Thêm nguồn ngoài: [docs/guides/external-sources-guide.md](docs/guides/external-sources-guide.md)
- Schema nguồn: [docs/reference/](docs/reference/)
- Pipeline IoT: [src/iot_station/docs/](src/iot_station/docs/)
- Tài liệu cũ (DWH Postgres): [docs/archive/](docs/archive/)
