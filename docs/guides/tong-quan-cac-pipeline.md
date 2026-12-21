# Tổng quan các pipeline của nền tảng IOC Lào Cai

> Cập nhật **21/12/2026**, dựa trên mã trong repo và hệ thống đang chạy. Đây là **bản đồ tổng** để hiểu từng pipeline: làm gì, chạy khi nào,
> dữ liệu đi qua đâu, kiểm tra bằng cách nào, hỏng thì xử lý ra sao. Chi tiết từng phần xem tài liệu liên quan ở cuối mỗi mục.
> Kiến trúc và hạ tầng: [system-architecture](../architecture/system-architecture.md) · [hạ tầng hiện tại](../architecture/ha-tang-hien-tai.md).

> **Đi sâu từng pipeline** (từng task, SQL, tham số, lỗi, runbook): thư mục [pipeline-chi-tiet](pipeline-chi-tiet/README.md).

## 0. Bức tranh chung

Có **9 pipeline** chia theo loại nguồn và mục đích. Tất cả cùng một nền: dữ liệu vào **lakehouse** (Iceberg trên SeaweedFS, truy vấn bằng Trino),
biến đổi bằng **dbt**, điều phối bằng **Airflow**, quản trị bằng **OpenMetadata**, khai thác bằng **Superset** và các trang HTML.

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  DB["DB nghiệp vụ IOC<br/>(Postgres, chỉ đọc)"]
  FILE["File CSV/XLSX<br/>của các sở"]
  API["API trạm quan trắc<br/>(đối tác)"]
  CAM["9 camera RTSP"]
  WEB["analytics.laocai.gov.vn<br/>(3.992 CSDL có dữ liệu)"]

  DB -->|"① Batch 02:00<br/>(Trino đọc thẳng)"| RAW[("raw<br/>Iceberg")]
  DB -->|"② CDC liên tục<br/>Debezium→Redpanda"| RAW
  FILE -->|"③ Nạp file<br/>(inbox + hợp đồng cột)"| RAW
  API -->|"④ Poller 30 giây"| RAW
  API -->|"④ ghi nóng"| TS[("TimescaleDB<br/>giữ 10 ngày")]
  CAM -->|"⑤ MediaMTX RTSP→HLS"| HTML["Trang HTML IoT :8800"]
  TS --> HTML
  WEB -->|"⑥ Crawl (chạy tay, cần token)"| RAW

  RAW --> SILVER["silver"] --> DWH["dwh<br/>dim · fact"] --> MART["mart_* (18 bảng)<br/>+ dq"]
  MART --> SUP["Superset<br/>8 dashboard"]
  RAW -.->|"⑦ Giám sát, ⑧ Bảo trì,<br/>⑨ Quản trị (OpenMetadata)"| OPS["Airflow · OM · trang tình trạng"]
```

| # | Pipeline | Kích hoạt | Đích | DAG / thành phần chính |
|---|---|---|---|---|
| ① | Batch đêm DB nghiệp vụ | 02:00 hằng ngày (giờ VN) | raw → silver → dwh → mart | 13 `ingest_raw_*` → `core_silver_dwh` → 7 `mart_*` |
| ② | CDC bốn bảng báo cáo | liên tục + làm mới 15 phút | cdc_state → silver → dwh → mart | Debezium, `cdc_lam_moi` |
| ③ | Nạp file sở ngành | khi thư mục inbox đổi | raw `ext_*` → silver | `ingest_files_<nguồn>` (hiện chỉ `demo`) |
| ④ | IoT trạm quan trắc | poller 30 giây | TimescaleDB + raw → `mart_moi_truong` | poller, Redpanda, Kafka Connect, `iot_alerts` |
| ⑤ | Camera | liên tục | trình duyệt (không lưu kho) | MediaMTX |
| ⑥b | Đồng bộ định kỳ analytics + API dữ liệu | mỗi 2 giờ | raw `ext_sync__*` + API `/data/v1/` | DAG `dong_bo_analytics` ([chi tiết](dong-bo-analytics-va-api-du-lieu.md)) |
| ⑥ | Crawl analytics | chạy tay | raw → silver (xóa sau mỗi lô) | `run_crawl_flow.py`, `nap_crawl_analytics` |
| ⑦ | Giám sát và cảnh báo | mỗi 5 phút | trang tình trạng, trang IoT, webhook | 4 DAG watchdog/trạng thái |
| ⑧ | Bảo trì Iceberg | 03:30 hằng ngày | dọn file, snapshot | `iceberg_maintenance` |
| ⑨ | Quản trị dữ liệu và BI | chạy tay / script | OpenMetadata, Superset | `om-sync-all.sh`, `provision-superset.py` |

## 1. Pipeline batch đêm: DB nghiệp vụ → mart (chính)

**Mục đích:** mỗi đêm sao chép bảng của DB nghiệp vụ vào lakehouse, làm sạch và gom thành bảng phục vụ dashboard.
**Nguồn:** DB `ioc_laocai`, Trino đọc qua catalog `src_ioc` (qua gateway, `gateway:5432`); chỉ đọc.

### 1.1 Ba chặng nối bằng Airflow Asset

```
13 DAG ingest_raw_*  ──(đủ cả 13 phát Asset)──▶  core_silver_dwh  ──(phát Asset)──▶  7 DAG mart_*
   02:00 hằng ngày                                  tự chạy, không lịch                    tự chạy, không lịch
```

| Chặng | DAG | Số model | Việc | Điều kiện chạy |
|---|---|---|---|---|
| Raw | `ingest_raw_<nhóm nguồn>` | 104 model raw (26 `public`, 13 `tinh_uy`, 9 `bieu_phang`, 7 `ioc_dean_xhcn`, 7 `ioc_stc_bieu`, 6 mỗi nhóm `khcnbc`, `phuonglaocai`, `snnmt`, `syt`, `xatranyen`, 5 `skhcn`, 3 `ioc_dieu_hanh`, 4 `cdc_ioc`) | Chép bảng nguồn 1:1 vào `iceberg.raw`, bỏ cột nhạy cảm | Lịch `0 2 * * *` |
| Lõi | `core_silver_dwh` | 36 (21 silver, 14 dwh, 1 gov) + seed | Làm sạch, hợp nhất (silver), dựng `dim_*` và `fct_*` (dwh) | Khi **mọi** nhóm raw đã phát Asset |
| Mart | `mart_<lĩnh vực>` | 18 mart + 6 dq | Bảng cuối cho dashboard | Khi `core_silver_dwh` phát Asset |

Bảy DAG mart: `mart_chat_luong_du_lieu` (5 mart + 6 dq), `mart_tien_do_bieu` (3), `mart_dieu_hanh` (3), `mart_chi_tieu` (2), `mart_hoat_dong` (2),
`mart_moi_truong` (2), `mart_tai_san_cong` (1).

### 1.2 Trong từng DAG

**`ingest_raw_*`:** `kiem_tra_nguon` → các model raw (Cosmos: mỗi model một task; **DAG raw không có task test**) → `cong_bo_raw` (phát Asset). Cổng chặn duy nhất của chặng raw là `assert_recon_latest_ok` ở đầu `core_silver_dwh`.
- `kiem_tra_nguon` chặn nạp nếu nguồn bất thường (ví dụ số dòng nguồn giảm). Tham số chạy tay `cho_phep_tut_so_dong` bỏ chặn khi giảm là có chủ đích.
- Một nhóm nguồn hỏng **không chặn** nhóm khác, nhưng `core_silver_dwh` phải chờ đủ mọi nhóm.
- Nhóm `cdc_ioc` đọc changelog Iceberg chứ không đọc DB nguồn nên không có bước `kiem_tra_nguon`.

**Ba cách nạp một bảng raw** (cấu hình `scripts/tools/lakehouse-raw-load-modes.json`, kèm lý do từng bảng):

| Loại | Bảng | Mỗi lần chạy |
|---|---|---|
| `full` (mặc định) | phần lớn bảng | `CREATE OR REPLACE` cả bảng |
| `incremental_watermark` | `public.report_version` (`public.report_sheet` vẫn cấu hình watermark nhưng model bị tắt vì đã chuyển sang CDC) | gộp các khóa có mốc thời gian khác đích; xóa khóa không còn ở nguồn |
| `append` | `audit_record`, `report_cell_change` (2 schema) | thêm dòng có mốc mới (lùi 3 ngày) |

Sau mỗi bảng raw có **đối chiếu** ghi vào `gov.recon_result` (bảng `full`: số dòng, chữ ký, 50 dòng mẫu; bảng tăng dần hằng ngày chỉ số dòng và max mốc; model CDC và `raw_bieu_cot`/`raw_bieu_danh_muc` không có hook đối chiếu). Kết quả `FAIL` **chỉ ghi vào bảng đó, không làm đỏ DAG raw**; chỉ `core_silver_dwh` chặn. Giới hạn: bảng watermark sửa dòng mà không đổi mốc thì không được nạp,
chỉ checksum toàn bảng hằng tuần (`recon_mode: full`) mới phát hiện.

**`core_silver_dwh`:** `kiem_tra_doi_chieu` (mọi đối chiếu raw mới nhất phải đạt, nếu không **chặn**) → silver + dwh → `kiem_tra_pii`
(không cột cá nhân lọt vào silver/dwh) → `cong_bo_core`.

**`mart_*`:** theo **Write–Audit–Publish**:
1. `ghi_va_kiem_tra`: dbt ghi vào `audit_<schema>` và chạy test;
2. `cong_bo_mart`: chỉ khi test đạt mới `publish_marts` đưa vào bảng `mart_*` mà Superset đọc.
Test lỗi thì dashboard **giữ nguyên bản cũ**. Riêng `mart_chat_luong_du_lieu` dựng thêm tầng `dq` (ghi thẳng, không qua WAP) trước bước 1.

### 1.3 Tham số vận hành

| Mục | Giá trị |
|---|---|
| Đồng thời | pool `dbt_heavy` **2 slot** (gồm cả `kiem_tra_nguon`); mỗi DAG tối đa 1 run |
| Thử lại | 2 lần, cách 30 giây; hết lượt ghi log `PIPELINE LỖI` và POST `ALERT_WEBHOOK_URL` (nếu đặt) |
| Máy tắt đúng 02:00 | pipeline chạy bù khi máy bật lại (Airflow bù lần chạy bị lỡ gần nhất) |
| Lịch | biến `LAKEHOUSE_CRON` (mặc định `0 2 * * *`) |
| Kiểm phủ | `scripts/tools/check-dag-coverage.py`: mọi model/seed thuộc đúng một DAG |

Chi tiết: [luong-lakehouse-daily](luong-lakehouse-daily.md) · [co-che-nap-va-cong-bo-du-lieu](co-che-nap-va-cong-bo-du-lieu.md) ·
[raw đến mart](data-flow/05-xu-ly-du-lieu-raw-den-mart.md) · [dwh, dq, mart](data-flow/05b-xu-ly-du-lieu-dwh-dq-mart.md).

## 2. Pipeline CDC: bốn bảng báo cáo đi liên tục

**Mục đích:** 4 bảng `report_form`, `report_sheet`, `report_row`, `report_cell` của kho `stc` đổi liên tục, nên **không còn nạp batch** (từ 07/12/2026,
`cdc_enabled: true`); đọc thay đổi từng dòng để dashboard cập nhật trong khoảng 15 phút.

```
Postgres nguồn ──Debezium──▶ Redpanda (topic raw.cdc_ioc_public__report_*) ──Kafka Connect (Iceberg sink)──▶ changelog Iceberg
   slot dbz_ioc_cdc                                                                                              │
                                                                          dbt: cdc_state (trạng thái mới nhất mỗi dòng)
                                                                                      ▼
                                                                    silver ▶ dwh ▶ dq ▶ mart (chỉ phần phía sau 4 bảng này)
```

| Thành phần | Vai trò |
|---|---|
| Connector `cdc-ioc-source` | Debezium đọc WAL của Postgres (`wal_level=logical`), nối **thẳng** `postgres:5432` (không qua gateway) |
| Connector `iceberg-sink-raw-cdc-ioc` | ghi từng thay đổi vào changelog Iceberg |
| DAG `cdc_lam_moi` | `*/15 5-23 * * *` (05:00–23:45 giờ VN; ban đêm nhường pipeline đêm): `cdc_state_va_dwh` → `dq` → `ghi_va_kiem_tra` → `cong_bo_mart`, và `doi_chieu_cdc` so số dòng nguồn với `cdc_state` (lệch quá 50 dòng thì lỗi) |
| Slot `dbz_ioc_cdc` | giữ WAL cho Debezium; trần `max_slot_wal_keep_size = 2 GB` (vượt thì slot bị hủy, CDC phải snapshot lại) |

Lưu ý: `report_row`/`report_cell` được làm mới để đối chiếu khớp nguồn nhưng chưa có model phía sau dùng. Nếu CDC dừng, dashboard **đứng ở số liệu cũ**
(không sai, chỉ cũ). Công cụ thử: `scripts/tools/gia-lap-cdc.sh` (giả lập DB sống), `scripts/tools/xem-cdc.sh` (xem trạng thái).
Chi tiết: [cdc-lien-tuc-den-dashboard](cdc-lien-tuc-den-dashboard.md).

## 3. Pipeline nạp file của sở ngành

**Mục đích:** sở ngành gửi CSV/XLSX, nạp vào raw `ext_<nguồn>` với **hợp đồng cột** (từ chối file sai cột/kiểu, chống trùng bằng sha256).

```
máy trạm sở ──tool thu thập (chỉ đi ra)──▶ gateway ──▶ thư mục/bucket inbox/<nguồn> (tạm)
      DAG ingest_files_<nguồn> (@continuous): sensor chờ dấu vân tay (tên+kích thước+mtime) đổi
      ──▶ loader src/data_loader/load_files.py (kiểm hợp đồng) ──▶ raw.ext_<nguồn>__* ──▶ dbt build ext_<nguồn>__*+
```

- DAG **sinh động từ `data/contracts/*.yml`**: thêm file hợp đồng mới là có DAG mới (hiện chỉ có nguồn `demo`).
- Lịch `@continuous`, mỗi sensor hết hạn sau 1 giờ nên khoảng 24 run/ngày/nguồn; run hết hạn bị bỏ qua (skipped), không phải lỗi.
- Kết quả mỗi lần nhận file ghi vào `gov.ingest_log`. Tool thu thập `ioc-collector` còn ở dạng đề xuất. Chi tiết: [tool-thu-thap-va-cong-nhan-file](tool-thu-thap-va-cong-nhan-file.md).

## 4. Pipeline IoT trạm quan trắc

**Mục đích:** số liệu trạm quan trắc từ API đối tác `iot.ccam.io.vn` hiển thị gần thời gian thực, đồng thời lưu lâu dài.

```
API đối tác ──(qua Nginx gateway, có nhật ký)──▶ poller (30 giây/lần, retry, rate limit)
   ├── đường NÓNG: TimescaleDB + PostGIS (giữ 10 ngày) ──▶ trang HTML :8800 (bản đồ, biểu đồ, cảnh báo)
   └── đường LẠNH: Redpanda topic iot.stations.raw ──Kafka Connect (iceberg-sink-iot-stations-raw)──▶ raw ──▶ mart_moi_truong ──▶ Superset
```

- **`iot_alerts`** (5 phút): 8 luật cảnh báo (chuyển từ Grafana) chạy SQL trên TimescaleDB; trạng thái giữ ở Airflow Variable `iot_alerts_state` để
  **không báo lại** khi không đổi và **báo khôi phục** khi hết vi phạm. Sự kiện lưu vào `alert_events`/`alert_state` (hiện trên trang :8800), log
  `IOT_ALERT`, và POST webhook nếu có.
- **`connect_watchdog`** (5 phút): task Kafka Connect FAILED thì tự restart (tối đa 3 lần liên tiếp), vẫn giữ cảnh báo `connect-task-failed` đến khi hết lỗi.

## 5. Pipeline camera

9 camera RTSP (6 Lào Cai, 3 Trấn Yên) → **MediaMTX** (RTSP → HLS) → trình duyệt trên trang IoT. Video **không** đi qua Kafka hay lakehouse và không được lưu.
Camera Trấn Yên đổi IP nên cần làm mới (việc còn mở). Xem [camera-connection-troubleshooting](camera-connection-troubleshooting.md).

## 6. Pipeline crawl analytics.laocai.gov.vn

**Mục đích:** đưa dữ liệu của hàng nghìn CSDL trên trang `analytics.laocai.gov.vn` (đọc qua API, **chỉ đọc**, cần token web sống khoảng 24 giờ) vào luồng.
Có **hai chế độ**:

| Chế độ | Lệnh | Việc | Dữ liệu |
|---|---|---|---|
| 3 CSDL đã làm mart | DAG `nap_crawl_analytics` (bấm tay) | `load_crawl.py` rồi `dbt build tag:crawl`: chợ, cầu, an toàn thực phẩm → mart `mart_dia_ban__*` → dashboard “8. Địa bàn” | **giữ** |
| Toàn bộ CSDL (kiểm thử) | `python3 src/analytics_crawler/run_crawl_flow.py` | theo lô 100 CSDL cùng họ: tải → raw → dbt `crawl_project` → đối chiếu → **xóa** | **không giữ** |

Luồng đủ (chế độ 2) chi tiết ở [crawl-analytics-luong-day-du](crawl-analytics-luong-day-du.md): một CSDL chỉ “đạt” khi nạp được, mọi model chạy xong và số dòng
raw = silver; cột cá nhân bị bỏ theo tên và bị quét theo nội dung; retention xóa sạch (kể cả file S3 mồ côi). Báo cáo phân tích:
[bao-cao-crawl-analytics-laocai](bao-cao-crawl-analytics-laocai.md), [doi-chieu-3992-csdl-voi-db-dump](doi-chieu-3992-csdl-voi-db-dump.md).

## 7. Giám sát và cảnh báo (chạy 5 phút/lần)

| DAG | Làm gì |
|---|---|
| `trang_thai_he_thong` | gom tình trạng ra `/data/status/trang_thai.json` cho trang http://127.0.0.1:8090/trang-thai/ (nhẹ, không dùng pool dbt) |
| `cdc_slot_watchdog` | cảnh báo khi slot CDC giữ quá `CDC_SLOT_WARN_MB` (500 MB) WAL hoặc không còn active, **trước** khi chạm trần 2 GB |
| `connect_watchdog` | tự phục hồi task Kafka Connect lỗi (mục 4) |
| `iot_alerts` | 8 luật cảnh báo trạm quan trắc (mục 4) |
| `alert_drill` | diễn tập cảnh báo (chạy tay): cố ý sai mật khẩu để thử đường báo lỗi |

Mọi DAG lỗi đều đi cùng đường: `on_failure_callback` → log + `ALERT_WEBHOOK_URL`. Kênh thật (email/Telegram) **chưa cấu hình**.

## 8. Bảo trì: `iceberg_maintenance`

03:30 hằng ngày, sau pipeline đêm: `optimize` + `expire_snapshots` (giữ `ICEBERG_RETENTION` = 7 ngày) + `remove_orphan_files`, rồi `gov_compact` dựng lại bảng
nhật ký `gov` khi quá 300 snapshot. Nếu bỏ qua, số file nhỏ và snapshot tăng làm truy vấn chậm dần.

## 9. Quản trị dữ liệu và BI (chạy tay hoặc theo script)

- **OpenMetadata** (:8585): danh mục bảng/topic/dashboard, lineage, DQ, mô tả và nhãn. Đồng bộ bằng `scripts/tools/om-sync-all.sh` (gồm ingestion, lineage, điền
  description, gán domain, chứng nhận bảng, CDC `om-sync-cdc.py`, gateway `om-sync-gateway.py`). Xem [dung-openmetadata-de-theo-doi](dung-openmetadata-de-theo-doi.md).
- **Superset** (:8088): `scripts/bi/provision-superset.py` dựng dashboard/chart từ mart; kiểm tra bằng `verify-superset.py`. User `bi` chỉ đọc `mart_*`.
- **Sao lưu:** `scripts/ops/backup-lakehouse.sh` sang `BACKUP_ROOT`: dump 4 DB (`iceberg_catalog`, `airflow`, `superset`, `openmetadata`) và bản sao S3; khôi phục thử vào `ioc-backup-db` và đối chiếu số dòng. **Không** gồm DB nguồn `ioc_laocai`, TimescaleDB IoT, `.env`, secrets, `data/`. **Chưa có lịch tự động** (bản mới nhất 03/12).

## 10. Một ngày của hệ thống (giờ VN)

| Giờ | Việc |
|---|---|
| 00:00–05:00 | `cdc_lam_moi` **không chạy** (nhường pipeline đêm) |
| **02:00** | 13 `ingest_raw_*` bắt đầu (2 slot dbt, lần lượt) |
| sau khi đủ raw | `core_silver_dwh` → 7 `mart_*` tự chạy nối tiếp |
| **03:30** | `iceberg_maintenance` |
| 05:00–23:45 | `cdc_lam_moi` mỗi 15 phút |
| mỗi 5 phút | `trang_thai_he_thong`, `cdc_slot_watchdog`, `connect_watchdog`, `iot_alerts` |
| mỗi 30 giây | poller IoT |
| liên tục | Debezium CDC, MediaMTX, `ingest_files_*` (sensor) |

## 11. Kiểm tra từng pipeline

| Câu hỏi | Cách xem |
|---|---|
| Hệ thống đang ổn không? | trang http://127.0.0.1:8090/trang-thai/ |
| Pipeline đêm chạy được không? | Airflow :8085 (lưới DAG); `docker exec ioc-airflow airflow dags list-runs <dag>` |
| Đối chiếu raw đạt không? | bảng `gov.recon_result` (Trino) |
| CDC còn chạy, lệch nguồn không? | `scripts/tools/xem-cdc.sh`; task `doi_chieu_cdc` trong `cdc_lam_moi` |
| Slot CDC giữ bao nhiêu WAL? | DAG `cdc_slot_watchdog`; `pg_replication_slots` trên DB nguồn |
| Connector còn sống? | `curl kafka-connect:8083/connectors?expand=status` |
| Dashboard mới đến đâu? | độ tươi của bảng `mart_*` trong Superset/OpenMetadata |
| Crawl còn sót dữ liệu không? | `python3 src/analytics_crawler/run_crawl_flow.py --verify` |

## 12. Sự cố thường gặp (đã gặp thật)

| Hiện tượng | Nguyên nhân | Cách xử lý |
|---|---|---|
| Trino tự khởi động lại, task dbt lỗi `TOO_MANY_REQUESTS`/`OutOfMemoryError` | Trino 1,5 GB, nhiều luồng cùng chạy (ví dụ crawl + `cdc_lam_moi`) | không chạy hai luồng nặng cùng lúc; thử lại; máy mới tăng RAM. `run_crawl_flow.py` tự pause `cdc_lam_moi` |
| Container `ioc-airflow`, `ioc-openmetadata`, Elasticsearch thoát mã 137 | hết RAM hoặc ổ C đầy (swap WSL phình) | giải phóng ổ C (xóa swap cũ), bật lại container; không dựng stack đầy trên máy 10 GB |
| `core_silver_dwh` không chạy | một nhóm `ingest_raw_*` chưa xong hoặc lỗi | xem nhóm lỗi trên Airflow, chạy lại nhóm đó |
| Mart không đổi dù pipeline xong | test mart lỗi, WAP giữ bản cũ | xem task `ghi_va_kiem_tra` của DAG mart tương ứng |
| Dashboard đứng yên ban ngày | `cdc_lam_moi` lỗi/tạm dừng, hoặc connector CDC FAILED | `connect_watchdog` thường tự phục hồi; kiểm tra DAG có bị pause không |
| Cảnh báo slot WAL | Kafka Connect dừng, Postgres giữ WAL | khởi động lại connector; nếu slot bị hủy phải snapshot lại |
| Số dòng nguồn giảm làm `kiem_tra_nguon` chặn | xóa dữ liệu có chủ đích hoặc nguồn lỗi | xác minh nguồn; nếu cố ý, chạy với `cho_phep_tut_so_dong = true` |

## 13. Ghi chú và việc dọn dẹp

- Airflow còn liệt kê `lakehouse_daily` và `lineage_registry` dù file đã bỏ (đánh dấu stale). Dọn bằng `airflow dags delete <dag_id>`.
- Có các DAG demo (`demo_a_db_batch`, `demo_b_file`, `demo_c_cdc`, `demo_d_iot`, `demo_e2e`, `ingest_files_demo`) để trình bày luồng; xem
  [demo-4-luong-kich-ban](demo-4-luong-kich-ban.md), [demo-tren-airflow-ui](demo-tren-airflow-ui.md).
- Dữ liệu và RAM: máy hiện tại chỉ để build thử; chạy thật cần máy nhiều RAM hơn ([trien-khai-sang-may-khac](trien-khai-sang-may-khac.md)).
- OpenMetadata, Elasticsearch và `backup-db` đã được khai báo lại trong `docker-compose.yml` (profile `governance`, `backup`).
