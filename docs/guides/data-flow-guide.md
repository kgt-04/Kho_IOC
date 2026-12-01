# Luồng dữ liệu v1 — dữ liệu đi đâu và được xử lý thế nào

> Đọc cùng sơ đồ: [`../architecture/diagrams/luong-du-lieu-v1.png`](../architecture/diagrams/luong-du-lieu-v1.png).
> Kiến trúc và quyết định: [system-architecture](../architecture/system-architecture.md), [ADR-001](../adr/adr-001-lakehouse-target-architecture.md).
> Tên bảng/bucket/cột: [naming-conventions-lakehouse.md](naming-conventions-lakehouse.md).

## 1. Một đoạn tóm tắt

Dữ liệu có **4 cửa vào** (DB nghiệp vụ IOC, file CSV/XLSX, API trạm quan trắc, CDC). **Cả 4 đều đi qua gateway** rồi vào
**một kho duy nhất**: SeaweedFS (S3) + Iceberg. Trong kho, dữ liệu đi qua **5 tầng** theo một chiều:
`landing → raw → silver → dwh → mart`. Công cụ biến đổi là **dbt**, chạy SQL trên **Trino**. Mỗi chặng đều có bước
**đối chiếu** (số dòng, chữ ký toàn bảng, so mẫu) ghi vào bảng `gov`. Người dùng cuối chỉ thấy tầng **mart** qua Apache Superset (BI) và trang HTML IoT.

```
Nguồn → Gateway → [Trino đọc | loader | poller | Debezium] → landing/raw → silver → dwh → mart → Superset
                                                                  └──── mọi chặng ghi đối chiếu vào gov.* ────┘
```

## 2. Từ điển nhanh

| Từ | Nghĩa trong dự án |
|---|---|
| **Kho (`kho`)** | Một đơn vị có biểu riêng: `stc` (Sở Tài chính), `phuonglaocai`, `xatranyen`, `khcnbc`, `snnmt`, `syt` (+ `ttcntt` chỉ có biểu phẳng) |
| **Biểu / tờ khai** | Biểu = mẫu báo cáo (vd `NS-01-2`). Tờ khai (`sheet`) = một biểu × một kỳ (vd `D2026-11-26`) do một đơn vị nhập |
| **Ô (`cell`)** | Một giá trị tại (dòng, cột) của tờ khai. Bảng `report_cell` lưu từng ô một dòng (≈1,44 triệu dòng) |
| **Biểu phẳng** | Bản **đã duyệt** của biểu, mỗi biểu một bảng rộng (schema `ioc_<kho>_bieu`, ~600 bảng) |
| **Gateway** | nginx giả lập WSO2; **mọi** truy cập nguồn đi qua, có nhật ký. Prod thay bằng WSO2 thật |
| **Trino** | Engine SQL: đọc nguồn, đọc/ghi Iceberg, phục vụ BI. Không lưu dữ liệu, chỉ tính toán |
| **Iceberg** | Định dạng bảng trên S3: có lịch sử (time travel), đổi cột không vỡ |
| **dbt** | Công cụ viết biến đổi dưới dạng SQL, có test và hợp đồng cột |
| **Canonical** | 4 model silver là "hợp đồng chuẩn" chung: nguồn nào cũng phải ánh xạ về đây |
| **Mart** | Bảng phục vụ riêng cho dashboard/GIS, ít cột, đã tổng hợp |

## 3. Bốn cửa vào

### 3A. DB nghiệp vụ IOC (batch) — luồng chính

Nguồn: Postgres `ioc_laocai` (người dùng nhập biểu trên web, ghi vào `report_*`, sau khi duyệt thì hệ thống tạo biểu phẳng).

| Bước | Ai làm | Chuyện gì xảy ra | Kết quả |
|---|---|---|---|
| 1 | Trino | Kết nối `gateway:5432` bằng role **`dwh_reader`** (chỉ đọc). Role này **không có quyền** với cột nhạy cảm (mật khẩu băm, CCCD, token…) và bảng cá nhân công dân | Cột nhạy cảm không thể đọc dù có lỗi mã |
| 2 | dbt (`select_except`) | Mỗi model `raw_<schema>__<bảng>` sao chép bảng nguồn, **loại thêm** cột trong danh sách PII, thêm 3 cột kỹ thuật `_loaded_at`, `_run_id`, `_op='snapshot'`. Cột JSON được lưu thành chuỗi | Bảng Iceberg trong `raw` |
| 3 | dbt (`reconcile`, post_hook) | Ngay sau khi tạo, so **nguồn ↔ raw**: đếm dòng, chữ ký toàn bảng, 50 khóa mẫu ngẫu nhiên so cả dòng | 1 dòng trong `gov.recon_result` (OK/FAIL) |
| 4 | dbt (`bieu_passthrough_from`) | Với ~600 biểu phẳng: chạy **SQL Postgres ngay tại nguồn** (qua pass-through của Trino) để "mở" mỗi dòng thành các ô `(biểu, kỳ, dòng, cột, giá trị)`, gắn `ma_dong` = hash cả dòng | `raw.bieu_so_lieu__<kho>` (≈1,27 triệu ô) |

Đã đo: 102/102 bảng raw khớp nguồn (≈3,92 triệu dòng); ô biểu phẳng = 1.267.282, khớp tuyệt đối với DWH cũ.

### 3B. File CSV / XLSX

Thả file vào `data/inbox/<nguồn>/`. **DAG Airflow `ingest_files_<nguồn>`** (sensor poke mỗi 60 giây) phát hiện file mới/đổi thì chạy loader rồi dbt các model phía sau.

| Bước | Chuyện gì xảy ra |
|---|---|
| 1 | Loader đọc file, chuẩn hóa tên cột (chữ thường, không dấu), mọi giá trị về chuỗi |
| 2 | **Kiểm tra hợp đồng** `data/contracts/<nguồn>.yml`: thiếu cột bắt buộc, ô bắt buộc rỗng, sai kiểu → **từ chối cả file**, ghi `rejected` vào `gov.ingest_log`, file lưu ở `landing/_rejected/` để truy vết. Cột thừa **được phép** |
| 3 | Lưu **file gốc bất biến** lên S3: `landing/<nguồn>/<thực thể>/ingest_date=…/<sha256>_<tên>`. Cùng sha256 thì không ghi lại |
| 4 | Nếu raw đã chứa đúng file này (sha256 trùng) → bỏ qua, ghi `duplicate`. Nếu chưa → ghi `raw.ext_<nguồn>__<thực thể>` (mọi cột `varchar`) |
| 5 | Đối chiếu số dòng file ↔ bảng raw → `gov.recon_result` (layer `landing->raw`) |
| 6 | Sensor kích hoạt tiếp dbt: adapter `ext_<nguồn>__*` ánh xạ về **4 model canonical** trong silver, rồi đi tiếp như luồng chính |

Ví dụ bộ `demo`: 6 tờ khai, chỉ 3 tờ `approved` được đưa vào bảng số liệu đã duyệt (36/42 ô).

### 3C. API trạm quan trắc IoT (hai đường song song)

```
API đối tác ──gateway──► poller ──┬─► TimescaleDB  (NÓNG: giữ 10 ngày, trang HTML trực tiếp :8800, cảnh báo bằng DAG Airflow iot_alerts)
                                  └─► Kafka topic iot.stations.raw ─► Iceberg sink ─► raw.iot__stations_raw (LẠNH)
                                                                          └─► dbt: stg_iot_measurements → fct_iot_measurements → mart_moi_truong
```

- **Nóng** để xem tức thời và cảnh báo; tự xóa sau `IOT_HOT_RETENTION_DAYS` (mặc định 10 ngày); giữ tổng hợp theo giờ.
- **Lạnh** để lưu lâu dài và phân tích chung với dữ liệu khác. Poller đẩy Kafka ở mọi lần gọi API; lỗi Kafka **không** làm dừng ghi DB.
- Đối chiếu: số bản ghi Kafka ↔ Iceberg và TimescaleDB ↔ `fct_iot_measurements` → `gov.recon_result` (layer `iot`).

### 3D. CDC (đã chứng minh trên DB sandbox, chưa nối DB sống)

```
Postgres sandbox (WAL) ─gateway :5442─► Debezium ─► Kafka raw.cdc_public__* ─► Iceberg sink (commit ~10 s)
   ─► raw.cdc_public__report_*  (CHANGELOG: mọi sự kiện c/u/d kèm _op, _lsn, _ts_ms)
   ─► dbt merge (tag cdc) ─► raw.cdc_state_public__report_*  (TRẠNG THÁI HIỆN TẠI, đã xử lý xóa)
```

Độ trễ đo được: ~9 giây (2–21) từ lúc ghi ở nguồn đến changelog, cộng 20–30 giây merge. Dùng cho 4 bảng thử nghiệm; muốn
dùng thật cần DBA bật `wal_level=logical` ở DB sống (xem runbook trong báo cáo pha 09).

## 4. Năm tầng trong kho

| Tầng (schema) | Cái gì | Biến đổi | Ví dụ |
|---|---|---|---|
| **landing** (bucket `landing`) | File gốc | Không | `landing/demo/forms/ingest_date=2026-12-01/…_forms.csv` |
| **raw** | Bản sao nguyên dạng | Chỉ **bỏ** cột nhạy cảm, **thêm** cột kỹ thuật | `raw.public__report_sheet` |
| **silver** | Làm sạch, **hợp nhất** | Đổi tên sang tiếng Việt không dấu, ép kiểu, gộp 6 kho thành 1 bảng có cột `kho`, khóa `<kho>:<uuid>`, tính `ngay_ky` từ `D2026-11-26`, trạng thái rỗng → `chua_phat_sinh` | `silver.stg_report_sheet` |
| **dwh** | Mô hình dùng chung | Nối các bảng silver thành dim/fct | `dwh.dim_bieu`, `dwh.fct_trang_thai_bieu` |
| **dq** | Chất lượng | Phát hiện lỗi dữ liệu | `dq.acl_mo_coi` |
| **mart_\<lĩnh vực\>** | Phục vụ BI | Chọn cột, tổng hợp theo câu hỏi nghiệp vụ | `mart_tien_do_bieu.trang_thai_bieu` |
| **gov** | Kiểm soát | Nhật ký và kết quả đối chiếu | `gov.recon_result` |

**Số lượng:** raw ≈ 102 bảng DB nguồn + 7 bảng biểu phẳng dài + danh mục + bảng ngoài/CDC/IoT; silver 21 model; dwh 14
(dim: `bieu`, `don_vi`, `nguoi_dung`, `ky`; fct: `trang_thai_bieu`, `so_lieu_da_duyet`, `chi_tieu_tinh_uy`, `chi_tieu_skhcn`,
`nhiem_vu`, `phan_anh`, `tien_do_de_an_xhcn`, `tai_san_cong`, `hoat_dong_nguoi_dung`, `iot_measurements`); dq 6; mart 18.

### 4.1 Vì sao silver có "4 model canonical"
`stg_report_form`, `stg_report_sheet`, `stg_bieu_danh_muc`, `stg_bieu_so_lieu` là **cổng chung**. Nguồn nội bộ và mọi nguồn ngoài
phải ánh xạ về đúng tên cột và kiểu của 4 model này (dbt `contract: enforced`). Sai tên cột hoặc kiểu → **dbt từ chối build**,
dữ liệu lệch không lọt xuống dwh/mart. Union các nguồn **ghép theo tên cột**, không theo vị trí.

### 4.2 Mart → dashboard

| Dashboard Superset (http://127.0.0.1:8088) | Đọc từ mart |
|---|---|
| 1. Tiến độ nhập – duyệt biểu | `mart_tien_do_bieu.trang_thai_bieu` |
| 2. Chất lượng dữ liệu | `mart_chat_luong_du_lieu.*` |
| 3. Chỉ tiêu Tỉnh ủy | `mart_chi_tieu.tinh_uy` |
| 4. Hoạt động hệ thống | `mart_hoat_dong.*` |
| 5. Điều hành & Đề án XHCN | `mart_dieu_hanh.*` |
| 6. Tài sản công | `mart_tai_san_cong.tai_san` |
| 7. Môi trường – trạm quan trắc | `mart_moi_truong.*` |

### 4.3 Khai thác dữ liệu (giao diện)

| Giao diện | Địa chỉ | Dùng để | Tài khoản (biến trong `.env`) |
|---|---|---|---|
| Apache Superset | http://127.0.0.1:8088 | 7 dashboard nghiệp vụ trên mart (qua Trino, user `bi` chỉ đọc); SQL Lab cho admin | `admin` / `SUPERSET_ADMIN_PASSWORD`; `viewer` (chỉ xem) / `SUPERSET_VIEWER_PASSWORD` |
| Trang HTML IoT | http://127.0.0.1:8800 | Bản đồ trạm, trạng thái kết nối, giá trị mới nhất, biểu đồ 1h/24h/7d, heartbeat poller, khung camera (chờ MediaMTX) | không cần đăng nhập (chỉ localhost) |
| Storage S3 (SeaweedFS admin) | http://127.0.0.1:12535 | Duyệt bucket landing/lakehouse/backup, file Parquet Iceberg, dung lượng | `admin` / `S3_UI_ADMIN_PASSWORD`; `viewer` / `S3_UI_VIEWER_PASSWORD` |
| Airflow / Marquez | :8085 / :3010 | Lịch chạy, task, lineage | xem mục 5 |

Dựng/cập nhật dashboard Superset: `python3 scripts/bi/provision-superset.py`; kiểm chứng số liệu và quyền: `python3 scripts/bi/verify-superset.py`.
Truy vấn ad-hoc: SQL Lab (Superset, admin) hoặc `docker exec -it ioc-trino trino` (Trino CLI). Không dùng công cụ client ngoài.

**Cảnh báo IoT** (thay Grafana): DAG Airflow `iot_alerts` chạy 5 phút/lần, 8 luật (trạm mất kết nối/không có số đo mới, poller ngừng, PM2.5/PM10 tăng đột biến,
nhiệt độ/độ ẩm/áp suất biến động mạnh, PM2.5 cao). Ghi log (`IOT_ALERT`), POST `ALERT_WEBHOOK_URL` nếu có; chỉ báo khi trạng thái đổi và báo khôi phục.
Luật nằm ở `src/airflow/dags/iot_alert_rules.py`.

## 5. Ví dụ: đi theo một con số

**"Biểu NS-01-2, kỳ D2026-11-26, dự toán TW giao = 9.316"** (số thật trong dữ liệu).

1. Cán bộ Sở Tài chính nhập trên web → app ghi vào `public.report_cell` (nguồn). Khi được duyệt, hệ thống tạo dòng ở biểu phẳng `ioc_stc_bieu.ns_01_2`.
2. **Đêm 02:00**, Airflow (DAG `lakehouse_daily`) chạy dbt. Trino đọc `ioc_stc_bieu.ns_01_2` **qua gateway**, mở mỗi dòng thành các ô và ghi vào `raw.bieu_so_lieu__stc`: `(bang=ns_01_2, ky=D2026-11-26, ma_dong=<hash>, cot=du_toan_tw_giao, gia_tri_so=9316)`.
3. Đối chiếu nguồn ↔ raw ghi OK vào `gov.recon_result`.
4. **silver:** `stg_bieu_so_lieu` gộp 7 kho vào một bảng; số thành `decimal`.
5. **dwh:** `fct_so_lieu_da_duyet` gắn thêm tên biểu (`NS-01-2`) và nhãn cột đọc được ("Dự toán năm 2026 / TW giao") lấy từ `raw.bieu__cot`.
6. **mart:** `mart_tien_do_bieu.so_lieu_da_duyet` là bản người dùng `bi` được đọc.
7. Tra cứu số liệu biểu đã duyệt (mã biểu + kỳ): dùng SQL Lab của Superset (tài khoản admin) trên `iceberg.mart_tien_do_bieu.so_lieu_da_duyet` (lọc `ma_bieu`, `ky`); kết quả khớp giá trị 9.316.

Truy vết ngược khi con số sai: xem `gov.run_log` (lần chạy nào, node nào), `gov.recon_result` (chặng nào lệch), rồi lineage OpenLineage trên Marquez (http://127.0.0.1:3010, namespace `ioc-lakehouse`; từ nguồn `src_ioc` → raw → silver → dwh → mart) và lịch sử chạy từng task trên Airflow (http://127.0.0.1:8085).

## 6. Kiểm soát ở từng chặng (data governance)

| Chặng | Cơ chế | Nếu sai |
|---|---|---|
| Đọc nguồn | Role `dwh_reader`: chỉ SELECT, cấp theo bảng/cột | Cột/bảng nhạy cảm không đọc được |
| Nguồn → raw | `select_except` loại cột nhạy cảm; `reconcile`: dòng + chữ ký + 50 mẫu | `gov.recon_result = FAIL`, test `assert_recon_latest_ok` fail |
| PII | Sổ `seeds/gov/pii_register.csv` + test `assert_no_pii_columns` | Test fail nếu cột trong sổ xuất hiện ở raw/silver/dwh/mart |
| Nguồn file | Hợp đồng cột → từ chối cả file; file gốc bất biến; khử trùng sha256 | `gov.ingest_log = rejected`; raw cũ giữ nguyên |
| silver | `contract: enforced`, `unique/not_null/relationships/accepted_values` | Build dừng; model phía sau bị bỏ qua |
| dwh/mart | Test dbt; mart `dq_*` đo lỗi dữ liệu thật (ACL mồ côi, hạn nộp mồ côi…) | Số lỗi hiện trên dashboard 2 |
| Mọi lần chạy | `on-run-end` ghi từng node vào `gov.run_log` | Truy vết được ai/lúc nào/kết quả |
| Phân quyền đọc | Trino file rules: `bi` chỉ đọc `mart_*`; `dbt` ghi `iceberg.*`; `admin` toàn quyền | `bi` đọc raw/silver bị Access Denied |
| Lưu giữ | `iceberg_maintenance` (03:30): gom file nhỏ, xóa snapshot > 7 ngày | – |

## 7. Điều phối: khi nào chạy gì

| Việc | Khi nào | Cách |
|---|---|---|
| Toàn pipeline (raw → mart + test) | **02:00 mỗi ngày** | DAG Airflow `lakehouse_daily` (Cosmos: mỗi model dbt = 1 task, test dbt chạy ngay sau model) |
| Bảo trì Iceberg | **03:30 mỗi ngày** | DAG Airflow `iceberg_maintenance` |
| Nạp file mới + biến đổi | **Khi có file mới** trong `data/inbox/<nguồn>/` (kiểm tra mỗi 60 giây) | DAG `ingest_files_<nguồn>` (sinh tự động từ `data/contracts/*.yml`): sensor → loader → dbt `ext_<nguồn>__*+` |
| Cảnh báo run lỗi | Khi run thất bại | `on_failure_callback` sau 2 lần thử lại cách 30 giây (log; webhook nếu đặt `ALERT_WEBHOOK_URL`) |
| IoT: lấy API và đẩy Kafka | Liên tục theo chu kỳ của poller | Container `ioc-iot-poller` |
| CDC: Debezium → Iceberg | Liên tục (độ trễ ~9 giây) | Kafka Connect; merge trạng thái chạy bằng dbt khi cần |

## 8. Độ tươi dữ liệu (dữ liệu "cũ" bao lâu)

| Dữ liệu | Độ trễ điển hình |
|---|---|
| Biểu từ DB IOC (batch) | Tối đa ~1 ngày (lịch 02:00); chạy tay được bất cứ lúc nào |
| File CSV/XLSX | ≈1–3 phút sau khi thả vào inbox |
| IoT — nóng (TimescaleDB, trang HTML :8800) | Theo chu kỳ poller (trang tự làm mới 15 giây) |
| IoT — lạnh (Iceberg/mart) | Vài chục giây sau khi poller đẩy Kafka, rồi theo lần chạy dbt |
| CDC | ~9 giây đến changelog + 20–30 giây merge |

## 9. Giới hạn hiện tại (cần biết)

- **Raw của DB IOC làm mới toàn bộ** mỗi lần (≈3–7 phút), chưa tăng dần. Lịch sử giữ bằng snapshot Iceberg.
- **Biểu phẳng phụ thuộc quy trình của ứng dụng.** Chưa rõ nó cập nhật khi nào, nên số liệu mart có thể trễ so với thực tế nhập. Có kiểm tra `sheet_da_duyet_thieu_so_lieu` (hiện 4 tờ `THQH-04-*` thiếu).
- **CDC mới chạy trên sandbox 4 bảng**, chưa nối DB sống.
- **IoT hiện có 1 trạm** và số đo đứng yên từ 30/11, nên đối chiếu mới phủ ~1 giờ dữ liệu.
- **Chỉ số theo ngày chạy** (vd "nhiệm vụ quá hạn") thay đổi theo ngày build, không phải lỗi pipeline.
- **Chưa có camera RTSP**: video không đi qua Kafka, sẽ dùng media server (pha 10b).
- Test đã hoãn: CDC sau khi khởi động lại Redpanda; một số test IoT (chi tiết trong báo cáo pha 09 và 10a).

## 10. Câu hỏi còn mở
- Quy trình làm phẳng biểu của ứng dụng chạy khi nào? (quyết định độ tươi của số liệu mart)
- Kênh cảnh báo cần dùng (email, Telegram, Zalo, webhook)? Hiện mới có log và webhook tùy chọn.
- Chuẩn múi giờ hiển thị: đang lưu UTC, hiển thị giờ Việt Nam.
