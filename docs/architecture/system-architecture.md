# Kiến trúc hệ thống — IOC Lào Cai Data Platform (kiến trúc mới)

> Trạng thái: **kiến trúc mục tiêu theo [ADR-004](../adr/adr-004-openmetadata-bo-landing-hop-sftp-tam.md)** (03/12/2026). Nền lakehouse đã chạy (ADR-001/002/003); phần đánh dấu 🔄 đang thử nghiệm hoặc chờ làm.
> Hạ tầng chi tiết (máy, dịch vụ, RAM, cổng, sao lưu): [ha-tang-hien-tai.md](ha-tang-hien-tai.md).
> Sơ đồ ảnh: [`kien-truc-tong-quat.png`](diagrams/kien-truc-tong-quat.png) · [`.svg`](diagrams/kien-truc-tong-quat.svg) (nguồn `.dot`). Luồng chi tiết: [luồng lakehouse_daily](../guides/luong-lakehouse-daily.md).

## 1. Nguyên tắc

1. **5 khối dữ liệu** đi một chiều: Nguồn → Gateway → Lakehouse → Warehouse → Khai thác.
2. **2 dải xuyên suốt** chạm mọi khối: **ETL/điều phối (Airflow)** và **Quản trị dữ liệu (OpenMetadata)**. Mỗi chức năng chỉ có **một** công cụ.
3. **Không lưu trùng dữ liệu:** không còn tầng landing; raw là bản gốc duy nhất (trừ PII). File gốc chỉ nằm ở bucket `inbox` tạm, tự xóa sau N ngày.
4. **DQ ở mọi khối**, kết quả về một nơi (OpenMetadata).
5. **Nguồn ngoài** (API đối tác, file sở, camera) đi qua gateway, có nhật ký. **Nguồn nội bộ** (DB ứng dụng do mình nắm) đọc thẳng cho batch (Trino) và CDC (Debezium), không qua gateway (ADR-004 mục A+).

## 2. Sơ đồ

```mermaid
flowchart LR
  subgraph B1["① NGUỒN"]
    S1["DB nghiệp vụ IOC"]
    S2["File sở ngành (máy trạm, thư mục theo ngày)<br/>+ tool thu thập ioc-collector 🔄 (chỉ đi ra)"]
    S3["API trạm quan trắc"]
    S4["Camera RTSP x9"]
  end
  subgraph B2["② GATEWAY"]
    G1["Nginx: DB, API"]
    G2["Cổng S3 (HTTPS): hộp inbox TẠM 🔄<br/>khóa riêng từng sở"]
    G3["MediaMTX: RTSP→HLS"]
  end
  subgraph B3["③ LAKEHOUSE"]
    L1["raw: Iceberg trên SeaweedFS<br/>+ _source_file, _sha256"]
    L2["Redpanda: CDC + IoT"]
  end
  subgraph B4["④ WAREHOUSE"]
    W1["silver"] --> W2["dwh: dim · fact"] --> W3["mart theo lĩnh vực"]
  end
  subgraph B5["⑤ KHAI THÁC"]
    U1["Superset: 7 dashboard"]
    U2["Trang HTML IoT: bản đồ · cảnh báo · camera"]
  end
  S1 --> G1 --> L1
  S2 --> G2 --> L1
  S3 --> G1
  G1 --> L2 --> L1
  S4 --> G3 --> U2
  L1 --> W1
  W3 --> U1
  W3 --> U2
  ETL["ETL / ĐIỀU PHỐI — Airflow: nạp file · poller · Debezium · dbt"]
  GOV["QUẢN TRỊ — OpenMetadata 🔄: danh mục · lineage · DQ theo khối"]
  B2 ~~~ ETL
  ETL ~~~ GOV
```

Luồng IoT nóng (không qua warehouse): poller → TimescaleDB+PostGIS (giữ 10 ngày) → trang HTML; đồng thời ghi Redpanda `iot.stations.raw` → Iceberg → `mart_moi_truong`. Video không đi qua Kafka hay lakehouse, chỉ MediaMTX → HLS → trình duyệt.

## 3. Năm khối

| Khối         | Thành phần                                                                                                                                                                                                                                                                                                   | Trạng thái                                        |
| ------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| ① Nguồn     | DB `ioc_laocai` (Postgres, chỉ đọc); file CSV/XLSX sở ngành; API đối tác `iot.ccam.io.vn`; 9 camera (6 Lào Cai, 3 Trấn Yên)                                                                                                                                                                     | ✅                                                  |
| ② Gateway    | Nginx giả lập WSO2 (DB, API, nhật ký); **cổng S3 HTTPS + bucket `inbox` tạm** (khóa riêng từng sở, chỉ ghi `inbox/<sở>/`, tự xóa sau N ngày); tool thu thập `ioc-collector` cài ở máy trạm sở, chỉ kết nối đi ra; MediaMTX 1.21 (RTSP qua TCP → HLS, `sourceOnDemand`) | Nginx ✅ · MediaMTX ✅ · cổng S3 + tool 🔄       |
| ③ Lakehouse  | SeaweedFS 4.53 (S3, UI :12535); Iceberg (catalog JDBC, warehouse `s3://lakehouse/warehouse`); Redpanda + Kafka Connect (Debezium, Iceberg sink); raw giữ 1:1 trừ PII, cột `_loaded_at, _run_id, _op`                                                                                                    | ✅ (bỏ landing, thêm `_source_file/_sha256` 🔄) |
| ④ Warehouse  | Trino 483 (HTTPS, phân quyền file); dbt-trino: silver (4 model canonical `contract: enforced`) → dwh (`dim_*`, `fct_*`) → mart_* (16 bảng)                                                                                                                                                          | ✅                                                  |
| ⑤ Khai thác | Superset 6.1 (7 dashboard, user `bi` chỉ đọc `mart_*`); trang HTML IoT :8800 (bản đồ Leaflet, biểu đồ, cảnh báo, camera HLS)                                                                                                                                                                    | ✅                                                  |

## 4. Dải ETL / điều phối: Airflow 3.4 (+ Cosmos)

Một nơi để xem và chạy mọi bước. Pool `dbt_heavy` (2 slot).

| Bước ETL               | Công cụ thực thi                                                                                                                                                          | Khối  | DAG / lịch                           |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ------------------------------------- |
| Nạp file → raw         | task Airflow chạy module `src/data_loader` (hợp đồng cột; không có container riêng; `S3KeySensor` phát hiện file mới ở `inbox/`)                           | ②→③ | `ingest_files_demo` (theo inbox)    |
| Nạp API trạm           | poller (retry, rate limit)                                                                                                                                                   | ①→③ | chạy liên tục 30 giây/lần        |
| CDC DB nghiệp vụ       | Debezium + Kafka Connect → Iceberg changelog → `cdc_state` (dbt) → silver. 4 bảng `report_form/sheet/row/cell` của kho stc **không còn nạp batch** | ①→④ | liên tục; `cdc_lam_moi` làm mới dashboard 15 phút; `connect_watchdog` + `cdc_slot_watchdog` canh |
| raw→silver→dwh→mart   | dbt-core + dbt-trino chạy trong Airflow qua Cosmos (mỗi model = 1 task, test sau từng model); dbt chỉ sinh và điều khiển SQL, **Trino là engine tính toán** | ③→④ | `ingest_raw_*` 02:00 → `core_silver_dwh` → `mart_*`             |
| Bảo trì Iceberg        | compaction, expire snapshot                                                                                                                                                  | ③     | `iceberg_maintenance` 03:30         |
| Cảnh báo IoT (8 luật) | SQL trên TimescaleDB                                                                                                                                                        | ⑤     | `iot_alerts` 5 phút                |

## 5. Dải quản trị dữ liệu: OpenMetadata 🔄

OpenMetadata 2.1.1 (UI :8585) dùng DB `openmetadata` trong `ioc-dwh-pg`, Elasticsearch heap 512 MB; ingestion bằng CLI từ Airflow, không chạy container ingestion kèm sẵn.
Vai trò: **danh mục** (mọi bảng/topic/dashboard), **lineage** (nhận OpenLineage từ Airflow/dbt), **DQ theo khối**, **nhãn PII**, **thông báo**.
OpenMetadata **đọc và hiển thị**; nơi *sinh* kết quả DQ vẫn là dbt test và model `dq_*`.

### Bản đồ DQ theo khối

| Khối         | Kiểm tra                                                                                                                                          | Nơi sinh kết quả   | Khi lỗi                               |
| ------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------- | -------------------------------------- |
| ① Nguồn     | Profiler số dòng, null, trùng khóa trên DB gốc 🔄                                                                                            | OpenMetadata          | Cảnh báo, không chặn               |
| ② Gateway    | Xác thực khóa từng sở, hợp đồng cột (`data/contracts/*.yml`), sha256, **sở không gửi file đúng ngày**, chuẩn hóa JSON API | loader / poller       | Từ chối file, ghi `gov.ingest_log` |
| ③ Lakehouse  | Đối chiếu số dòng + chữ ký + 50 mẫu/bảng                                                                                                  | `gov.recon_result`  | Đánh dấu run lỗi                   |
| ④ Warehouse  | `unique`, `not_null`, `relationships`, `accepted_values`; model `dq_*`                                                                   | dbt test              | Model phụ thuộc bị bỏ qua          |
| ⑤ Khai thác | Độ tươi dữ liệu mart, heartbeat poller 🔄                                                                                                    | OpenMetadata / viewer | Cảnh báo webhook                     |

## 6. Bỏ gì, giữ gì

| Quyết định                        | Hạng mục                                                                                                                                                                | Điều kiện                              |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------- |
| **Bỏ ngay**                   | Tầng landing S3; NiFi (chưa từng dùng); Marquez, `lineage_registry`, `emit-static-lineage.py`, `lineage_events.py` (đã gỡ 03/12) | —                                        |
| **Bỏ khi thử nghiệm đạt** | phần xem DQ tự viết (`gov.*` hiển thị, dashboard D2); `pii_register` làm nguồn chính | Mục C ADR-004                            |
| **Giữ**                       | dbt + test + `dq_*`; Trino `rules.json`; 8 luật cảnh báo IoT; `connect_watchdog`; reconcile                                                                      | Không có công cụ nào khác làm thay |

## 7. Triển khai và tài nguyên

Docker Compose trên một máy WSL2 (10 GB RAM; có thể 32 GB sau này). Mọi dịch vụ đặt `mem_limit`, chỉ bind `127.0.0.1`.

| Thành phần                              | Container                                 | Cổng            | Profile       | RAM giới hạn |
| ----------------------------------------- | ----------------------------------------- | ---------------- | ------------- | -------------- |
| Gateway Nginx                             | ioc-gateway                               | –               | lakehouse     | –             |
| SeaweedFS S3 + admin UI                   | ioc-seaweedfs, -admin                     | 8333, 12535      | lakehouse     | 512 MB         |
| Trino                                     | ioc-trino                                 | 8443             | lakehouse     | 1,5 GB         |
| Airflow                                   | ioc-airflow                               | 8085             | orchestration | 1,5 GB         |
| Superset                                  | ioc-superset                              | 8088             | bi            | 1,5 GB         |
| Redpanda, Kafka Connect                   | ioc-redpanda, ioc-kafka-connect           | –               | cdc           | 0,75 / 1,25 GB |
| DB IoT, poller, viewer                    | ioc-iot-*                                 | 8800             | iot           | ~0,8 GB        |
| MediaMTX                                  | ioc-mediamtx                              | 8888, 8889, 9997 | iot           | –             |
| **OpenMetadata + Elasticsearch** 🔄 | ioc-openmetadata, ioc-openmetadata-search | 8585             | governance    | 1,3 + 1,1 GB   |

Bật: `docker compose --profile lakehouse --profile orchestration --profile bi --profile iot --profile cdc --profile governance up -d`.
Trên máy 10 GB, OpenMetadata chạy chật; chạy đầy đủ nên dùng máy 32 GB.

## 8. Bảo mật

- Nguồn: chỉ đọc (`dwh_reader`, quyền theo cột); PII bị loại ở raw; bucket `inbox` có PII nhưng tự xóa sau N ngày; khóa theo từng sở, thu hồi được.
- Trino: HTTPS, mật khẩu, phân quyền file (`bi` chỉ đọc `mart_*`, `dbt` ghi theo tầng).
- Mật khẩu/khóa chỉ ở `.env` (gitignore). Camera: mật khẩu chỉ ở `.env`, cần đổi mật khẩu và đóng cổng RTSP công khai khi bên camera xử lý xong.
- Camera chỉ lên được từ mạng đã được cho phép; từ mạng CMC cần mở cổng hoặc allowlist (xem [camera-connection-troubleshooting](../guides/camera-connection-troubleshooting.md)).

## 9. Việc còn mở

1. Chốt N ngày cho bucket `inbox`; viết tool `ioc-collector` (Windows? cách cài/cập nhật/cấp-thu hồi khóa).
2. Kết quả thử nghiệm OpenMetadata (checklist ADR-004 mục 3) → quyết định gỡ phần ở mục 6.
3. Loader: bỏ nhánh landing, thêm `_source_file`, `_sha256`; sửa doc nhắc landing.
4. Tự động hóa làm mới IP camera Trấn Yên (DAG hoặc cron) và tính bền path sau restart MediaMTX.
5. Kênh cảnh báo thật (`ALERT_WEBHOOK_URL`).
