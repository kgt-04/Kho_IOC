# 06a. Giám sát và OpenMetadata: chi tiết từng thành phần

> Phạm vi: (A) giám sát (trang tình trạng, cảnh báo lỗi), (B) OpenMetadata (từng script `om-*`, thứ tự đồng bộ, lineage, DQ, domain/data product).
> Phần BI, sao lưu, triển khai, `docker-compose.yml` ở [06b](06b-bi-sao-luu-trien-khai-chi-tiet.md). Tổng quan đã có ở [tong-quan-cac-pipeline.md](../tong-quan-cac-pipeline.md), không lặp lại.
> Nguồn: đọc mã ngày 21/12/2026; kiểm chứng bằng lệnh chỉ đọc trên hệ thống đang chạy. Không có mật khẩu/token trong tài liệu này (chỉ tên biến).
> Quy ước nguồn: `đường/dẫn:dòng`. Tên file Python/`.sh` của `scripts/tools` viết tắt là `T/` (= `scripts/tools/`), DAG viết tắt `D/` (= `src/airflow/dags/`).

---

# PHẦN A. GIÁM SÁT

## A0. Hai nguồn dữ liệu, một trang

```mermaid
flowchart LR
  subgraph AF["Container ioc-airflow (mỗi 5 phút)"]
    D["DAG trang_thai_he_thong\n(1 task thu_thap)"] --> C["trang_thai_he_thong_collect.py"]
  end
  C -->|REST /api/v2| API["Airflow API server :8085"]
  C -->|psycopg2 SELECT| IOT[("TimescaleDB IoT\nrole reader")]
  C -->|HTTP GET /connectors| KC["Kafka Connect :8083"]
  C -->|subprocess venv + trino| TR[("Trino iceberg.gov.run_log")]
  D -->|os.replace| F1["data/status/trang_thai.json"]
  H["Host: om-export-host-status.py\n(cron/om-sync-all)"] -->|docker ps/stats, /proc/meminfo, REST OM| F2["data/status/may-chu.json"]
  F1 --> IA["ioc-ingest-api\nstatus_page.py"]
  F2 --> IA
  IA --> GW["Gateway :8090 /trang-thai/"]
  GW --> B["Trình duyệt: app.js tính màu mỗi 30 giây"]
```

Lý do tách đôi: Airflow trong container không thấy Docker và không với tới REST OpenMetadata của host nên phần "máy chủ" phải do script chạy trên host (`D/trang_thai_he_thong.py:5`).

---

## A1. DAG `trang_thai_he_thong`

| Mục | Giá trị | Nguồn |
|---|---|---|
| Mục đích | Gom tình trạng hệ thống thành 1 file JSON cho trang `/trang-thai/` | `D/trang_thai_he_thong.py:1` |
| Kích hoạt | `*/5 * * * *`, `start_date=2026-12-01`, `catchup=False`, `max_active_runs=1`, tag `giam-sat` | `trang_thai_he_thong.py:44-46` |
| Tham số lỗi | `retries=0`, `execution_timeout=3 phút`. **Không** có `on_failure_callback` (không dùng `DEFAULT_ARGS` của `ioc_lakehouse_common`) | `:45` |
| Task | 1 task `thu_thap` (PythonOperator, hàm `collect`) | `:47` |
| Pool | Không đặt pool nên dùng `default_pool`, không tranh `dbt_heavy` | `:3` |
| Đầu ra | `${DATA_DIR:-/data}/status/trang_thai.json` (host: `data/status/trang_thai.json`) | `:18` |
| Thời lượng thực | 4 đến 14 giây/lần (đo 5 lần gần nhất bằng `airflow dags list-runs`, 21/12) | đo |

Biến môi trường dùng (đặt trong `docker-compose.yml` mục `airflow`, dòng 252-326):

| Biến | Dùng ở | Mặc định/ghi chú |
|---|---|---|
| `DATA_DIR` | thư mục ghi file | `/data` |
| `AIRFLOW__CORE__EXECUTION_API_SERVER_URL` | suy ra URL API Airflow (`base = chuỗi trước "/execution"`) | `http://localhost:8085/execution/` |
| `AIRFLOW_ADMIN_USER`, `AIRFLOW_ADMIN_PASSWORD` | đăng nhập lấy JWT | bắt buộc (không có mặc định) |
| `CONNECT_URL` | Kafka Connect | `http://kafka-connect:8083` (`collect.py:16`) |
| `IOT_DATABASE_URL` | DB IoT, role `reader` chỉ đọc | rỗng nếu thiếu profile `iot` |
| `TRINO_HOST/PORT/TRINO_DBT_PASSWORD/TRINO_CERT` | truy vấn `gov.run_log` bằng user `dbt` | `trino`, `8443`, bắt buộc, `/certs/trino-cert.pem` |
| `TOOLS_PYTHON` (`PY_BIN`) | python của venv có thư viện `trino` | `/opt/venv/bin/python` (`ioc_lakehouse_common.py:22`) |

### A1.1 Hàm `collect()` (`trang_thai_he_thong.py:21-41`)

1. Tạo `doc = {"tao_luc": <UTC ISO>, "loi": {}}` (dòng 22).
2. Lần lượt gọi 3 khối `dags` (`airflow_dbs`), `kiem_tra` (`tests`), `connect` (`connect`). Mỗi khối bọc `try`: lỗi thì ghi `doc["loi"][khối] = "Loại lỗi: 120 ký tự đầu"`, khối khác vẫn chạy (dòng 23-28). Cố ý chỉ ghi 120 ký tự để không lộ chuỗi kết nối.
3. `do_tuoi = freshness(dags)` nếu có khối `dags`, ngược lại `[]` (dòng 29).
4. Khối `iot` + `canh_bao` (dòng 30-33).
5. Ghi nguyên tử: ghi `trang_thai.json.tmp` rồi `os.replace` (dòng 34-38). Trình duyệt không bao giờ đọc file ghi dở.
6. Nếu thiếu khối `dags` (không đọc được API Airflow) thì `raise RuntimeError` làm task đỏ (dòng 40-41). Các khối khác lỗi chỉ để lại dấu vết trong `loi`, task vẫn xanh.

Hệ quả cần biết: task xanh không có nghĩa mọi khối tốt; muốn biết phải xem `loi` trong JSON hoặc trang web.

### A1.2 Khối `dags` (`collect.py:51-67`, hàm `airflow_dbs`)

Không đọc DB metadata Airflow (Airflow 3 cấm task đọc DB trực tiếp) mà gọi REST (`_api`, `collect.py:38-48`):

1. `POST {base}/auth/token` với `{username,password}` lấy `access_token`, timeout 10 s.
2. `GET /api/v2/dags/~/dagRuns?state=running&limit=200` đếm run đang chạy theo DAG.
3. `GET /api/v2/dags?limit=200`, bỏ DAG `is_stale`.
4. Với mỗi DAG (khoảng 35 DAG, tức khoảng 72 lời gọi REST mỗi lượt):
   - `.../dagRuns?limit=1&order_by=-start_date&state=success&state=failed` -> lần chạy **kết thúc** gần nhất (`lan_cuoi`, `bat_dau`, `ket_thuc`). Run đang chạy/xếp hàng không được tính.
   - `...&state=success` -> `thanh_cong_cuoi` (lấy `end_date`).
5. `lich = timetable_summary` (ví dụ `*/5 * * * *`, `Asset`, `@continuous`, rỗng nếu không lịch). `qua_han_gio = STALE_HOURS.get(lich)`; `STALE_HOURS` chỉ có 3 khóa: `*/5 * * * *` -> 0,25; `0 2 * * *` -> 26; `30 3 * * *` -> 26 (`collect.py:18`). Lịch khác (`Asset`, `@continuous`, `*/15 5-23 * * *`...) -> `None` (không kiểm "quá hạn").

Schema một phần tử (kiểm trên file thật 21/12):

```json
{"dag":"alert_drill","tam_dung":false,"lich":"","lan_cuoi":"failed","bat_dau":"...Z","ket_thuc":"...Z",
 "thanh_cong_cuoi":null,"dang_chay":0,"qua_han_gio":null}
```

### A1.3 Khối `do_tuoi` (`collect.py:70-77`, hàm `freshness`)

Tính từ khối `dags`, không gọi thêm API: mỗi DAG `ingest_raw_*` -> nhóm "Nạp raw theo nguồn" (ngưỡng 26 giờ); `core_silver_dwh` -> "Kho chuẩn hóa (silver/dwh)" (30 giờ); `mart_*` -> "Mart (số liệu dashboard)" (26 giờ). Phần tử: `{nhom, ten, luc=thanh_cong_cuoi, nguong_gio}`. Hiện có 21 phần tử (13 raw + 1 core + 7 mart).

### A1.4 Khối `kiem_tra` (`collect.py:105-118`, hàm `tests`)

Chạy một tiến trình con bằng `PY_BIN -c TRINO_SNIPPET <SQL>` (timeout 90 s) vì thư viện `trino` nằm trong venv dbt, không nằm trong Python của Airflow (`collect.py:25-31`). Kết nối `https`, user `dbt`, xác thực Basic, kiểm chứng chứng chỉ `TRINO_CERT`.

SQL thật (`collect.py:20-23`):

```sql
select node_id, status, logged_at from (
  select node_id, status, logged_at,
         row_number() over (partition by node_id order by logged_at desc) rn
  from iceberg.gov.run_log
  where resource_type = 'test' and logged_at > current_timestamp - interval '14' day) where rn = 1
```

Xử lý: `pass`/`success` -> `pass`; `warn`/`fail`/`error` giữ nguyên; trạng thái lạ -> `error`. Test không `pass` vào danh sách `loi` (tên rút gọn: bỏ tiền tố `test.ioc_lakehouse.` và hậu tố hash 10 ký tự). Đầu ra: `{tong, pass, warn, fail, error, loi:[{test,ket_qua}], ghi_luc}`.

Giá trị thật 21/12: `tong=146, pass=145, warn=1` (test `not_null_mart_tai_san_cong__tai_san_ten_tai_san`).
Lưu ý: cửa sổ 14 ngày nên test đã xóa khỏi dbt vẫn hiện tối đa 14 ngày; nếu một test không chạy trong 14 ngày nó biến mất khỏi thống kê chứ không báo "thiếu".

### A1.5 Khối `connect` (`collect.py:93-102`)

`GET {CONNECT_URL}/connectors?expand=status`, timeout 10 s. Mỗi connector -> `{ten, trang_thai (connector.state), tac_vu:[state từng task]}`. Hiện có 3 connector (kiểm bằng GET từ container Airflow): `cdc-ioc-source`, `iceberg-sink-raw-cdc-ioc`, `iceberg-sink-iot-stations-raw`.

### A1.6 Khối `iot` và `canh_bao` (`collect.py:80-90`)

Kết nối `IOT_DATABASE_URL` (`connect_timeout=10`, `statement_timeout=15000`). 3 câu SELECT:

```sql
select last_success_at, last_error, cycles_failed from poller_heartbeat order by id limit 1
select max(measured_at) from latest_measurements
select rule_key, station_code, title, severity, value, firing_since from alert_state order by firing_since
```

Đầu ra: `iot = {poller_thanh_cong_cuoi, poller_loi (cắt 120 ký tự), ban_tin_moi_nhat}`; `canh_bao = [{nguon, luat, tram, tieu_de, muc, gia_tri, tu_luc}]` với `nguon="Connect"` nếu `rule_key` bắt đầu `connect` (do DAG `connect_watchdog` ghi cùng bảng `alert_state`), còn lại là `IoT` (8 luật của `iot_alerts`). Hiện `canh_bao=[]`.

### A1.7 Hệ quả "một DAG lỗi có kêu không"

`trang_thai_he_thong` không có callback cảnh báo. Nếu chính nó hỏng, chỉ thấy: (a) task đỏ trong Airflow, (b) trang web báo "số liệu cũ" khi `tao_luc` quá 15 phút (`app.js:74`).

### A1.8 Chạy tay và kiểm tra

```bash
docker exec ioc-airflow airflow dags trigger trang_thai_he_thong
docker exec ioc-airflow airflow dags list-runs trang_thai_he_thong | head
python3 -c "import json;d=json.load(open('data/status/trang_thai.json'));print(d['tao_luc'],d['loi'])"
curl -s http://127.0.0.1:8090/trang-thai/trang-thai.json | head -c 300
```

Lỗi thường gặp:

| Dấu hiệu | Nguyên nhân | Cách xử lý |
|---|---|---|
| `loi.kiem_tra = "Trino lỗi: ..."` | Trino tắt, hoặc sai `TRINO_DBT_PASSWORD`, hoặc `gov.run_log` chưa có | xem `docker logs ioc-trino`; chạy một lần pipeline có test |
| `loi.iot` | profile `iot` tắt hoặc `IOT_READER_PASSWORD` rỗng (URL ghép từ biến rỗng) | bật `iot-db`; kiểm `.env` |
| `loi.connect` | Kafka Connect tắt (profile `cdc`) | `docker compose --profile cdc up -d kafka-connect` |
| Task đỏ "Không đọc được DB Airflow" | API Airflow không trả token (đăng nhập sai/đang khởi động) | thử lại; xem log api-server |

---

## A2. Trang web: `status_page.py` và `app.js`

- `ioc-ingest-api` phục vụ HTML tĩnh theo danh sách trắng (`src/ingest_api/status_page.py:11-14`): `index.html, style.css, app.js, render.js` và hai JSON: URL `trang-thai.json` -> file `trang_thai.json`, URL `may-chu.json` -> file `may-chu.json`. Đường dẫn khác trả 404 (không đọc file tùy ý). File chưa có -> trả `{}` để trang tự báo "chưa có số liệu". Header `Cache-Control: no-store`.
- Trình duyệt tải hai JSON song song mỗi 30 giây (`app.js:81-85`).
- Gateway: HTTP `127.0.0.1:8090/trang-thai/` **không hỏi mật khẩu** (`$gw_realm = off`, `infra/gateway/nginx.conf:68,77` (server 8081 và 8080)); HTTPS `:8490` hỏi Basic Auth user `ioc` (`https-server.conf:12`, mật khẩu `GATEWAY_UI_PASSWORD`). Đã kiểm: HTTP trả 200 không cần đăng nhập. Chỉ cho `GET/HEAD`, giới hạn `ip_page` burst 30 (`public-routes.conf:38-52`).
- **Khác doc cũ:** `trang-tinh-trang-he-thong.md` nói "không cần đăng nhập" (đúng với HTTP, sai với HTTPS) và nói `data/status/` chưa nằm trong `.gitignore`; thực tế đã có (`.gitignore:76`).

### A2.1 Quy tắc màu (`app.js`)

| Khối | Quy tắc thật | Dòng |
|---|---|---|
| Một DAG | tạm dừng -> xám; chưa chạy -> xám; `failed` + `@continuous` + đang chạy -> vàng; `failed` DAG demo (`demo_*`, `alert_drill`) -> vàng; `failed` DAG khác -> **đỏ**; `qua_han_gio` và `now - ket_thuc` vượt -> vàng; còn lại xanh | 24-32 |
| Nhóm DAG | `ingest_raw_`, `core_`, `mart_`, `iceberg_` = "Pipeline dữ liệu"; `demo_`, `alert_drill` = "Demo và thử nghiệm"; còn lại "Giám sát và nạp liên tục". Màu tổng chỉ tính DAG không phải demo | 21-22, 38-39 |
| Kiểm tra | `fail+error>0` đỏ; `warn>0` vàng; `ghi_luc` cũ hơn 36 giờ vàng | 43-47 |
| Cảnh báo | có cảnh báo mức `critical` hoặc connector/tác vụ không `RUNNING` -> đỏ; có cảnh báo hoặc sự cố OM chưa đóng -> vàng | 49-53 |
| Độ tươi | `age > ngưỡng` vàng; `age > 2 x ngưỡng` đỏ (raw/mart 52 giờ, core 60 giờ mới đỏ) | 55-58 |
| IoT | poller thành công cũ >1 giờ vàng, >3 giờ đỏ; bản tin mới nhất >30 phút vàng, >2 giờ đỏ | 59-60 |
| Container | `mot_lan` (restart=no): chạy/exit 0 -> xám, khác -> vàng; còn lại chạy và không `unhealthy` xanh, khác đỏ | 65 |
| Hạ tầng | có container đỏ -> đỏ; RAM trống <500 MB hoặc có container dùng >90% giới hạn -> vàng; `may-chu.json` cũ >30 phút vàng, >6 giờ đỏ | 67-71 |
| Thanh trên cùng | đỏ nếu `trang_thai.json` cũ hơn 15 phút | 74 |

Chênh lệch nhỏ so với doc cũ: doc cũ nói "IoT bản tin 2 giờ" cho đỏ "quá 2 lần ngưỡng"; mã chia ngưỡng riêng (vàng 30 phút, đỏ 2 giờ).

---

## A3. `scripts/tools/om-export-host-status.py` (phần máy chủ)

| Mục | Chi tiết |
|---|---|
| Làm gì | Ghi `data/status/may-chu.json` (`T/om-export-host-status.py:19`) gồm container + RAM + tóm tắt OpenMetadata. Chỉ đọc |
| Chạy ở đâu | Trên **host** (cần `docker` CLI và `/proc/meminfo`). Nạp `.env` trước: `set -a; . ./.env; set +a; python3 scripts/tools/om-export-host-status.py` |
| Kích hoạt | (1) bước cuối của `om-sync-all.sh` (`om-sync-all.sh:17`), cron 06:00; (2) cron riêng mỗi 5 phút **được khuyên trong doc nhưng chưa có**: `crontab -l` chỉ có 2 dòng `om-sync-all` |
| Idempotent | Có (ghi đè nguyên tử qua `.tmp` + `os.replace`, dòng 78-80) |

Ba khối, mỗi khối `try` riêng (lỗi ghi vào `loi`, bắt cả `SystemExit` vì `om.call` gọi `SystemExit` khi HTTP lỗi; dòng 72-77):

1. `container` (`docker_part`, dòng 28-46): `docker ps -a --format {{.Names}}|{{.State}}|{{.Status}}`, `docker stats --no-stream` (RAM dùng/giới hạn, đổi sang MB), `docker inspect` lấy `RestartPolicy`. Chỉ lấy tên bắt đầu `ioc-`. `mot_lan = true` nếu restart policy `no` (container khởi tạo một lần như `ioc-iot-db-policy`). Phần tử: `{ten, trang_thai, chi_tiet, mot_lan, ram_mb, gioi_han_mb}`.
2. `ram` (dòng 49-51): `MemTotal`, `MemAvailable` đổi sang MB -> `{tong_mb, con_lai_mb}`.
3. `om` (dòng 54-67) qua `om-api-client`: `GET /dataQuality/testCases?fields=testCaseResult,testDefinition` (đếm theo `testCaseStatus`, test chưa chạy = "Chưa chạy"), `GET /dataQuality/testDefinitions` (chiều chất lượng), `GET /dataQuality/testCases/testCaseIncidentStatus?limit=100&latest=true` (sự cố chưa `Resolved`), `GET /tables?fields=certification&database=ioc-trino.iceberg` (đếm chứng nhận). Đầu ra `{test, bang_loi, su_co_mo, so_test, chieu, chung_nhan}`.

**Tình trạng thực tế 21/12:** `may-chu.json` có `tao_luc = 2026-12-16T23:00Z` (06:00 ngày 17/12, tức cũ 4 ngày) và `loi.om = "URLError: ... Connection refused"` (OpenMetadata không phản hồi lúc đó), nên khối `om` trống. Trang web sẽ báo đỏ "số liệu máy chủ cũ" (quá 6 giờ). Nguyên nhân cron không chạy 18-21/12 chưa xác minh (WSL khởi động lại lúc 08:46 hôm nay, `/tmp` đã sạch nên không còn log `/tmp/om-sync-all.log`).

Lỗi thường gặp: `docker stats` mất vài chục giây khi nhiều container; `om-export` không chạy được nếu `OM_ADMIN_PASSWORD` sai (khối `om` lỗi nhưng `container`/`ram` vẫn có).

---

## A4. Cảnh báo lỗi: `on_failure_callback`, webhook, `alert_drill`

### A4.1 `ioc_lakehouse_common.py` (cấu hình dùng chung)

| Thành phần | Chi tiết | Dòng |
|---|---|---|
| `alert_on_failure(context)` | Gọi khi task **hết lần thử lại** mà vẫn lỗi. Dựng `msg = {dag, task, run_id, try_number, error[:1000]}`; `log.error("PIPELINE LỖI: ...")`; nếu env `ALERT_WEBHOOK_URL` khác rỗng thì POST JSON (timeout 10 s). Lỗi gửi webhook chỉ ghi log, không làm hỏng callback | `ioc_lakehouse_common.py:37-49` |
| `DEFAULT_ARGS` | `retries=2`, `retry_delay=30 s`, `on_failure_callback=alert_on_failure` | `:53` |
| Pool | `DBT_POOL="dbt_heavy"` (2 slot, tạo trong `src/airflow/entrypoint.sh:17`); `OPERATOR_ARGS={"append_env":True,"install_deps":False,"pool":"dbt_heavy"}` | `:56-58` |
| Múi giờ | `Asia/Ho_Chi_Minh`, `START=2026-12-01` | `:17-18` |

DAG dùng `DEFAULT_ARGS` (có callback): `alert_drill, cdc_slot_watchdog, iceberg_maintenance, ingest_crawl_analytics, ingest_files, lakehouse_cdc_refresh, lakehouse_core, lakehouse_ingest_raw, lakehouse_mart` (kiểm bằng `grep DEFAULT_ARGS`). **Không** có callback: `trang_thai_he_thong`, `connect_watchdog` (`retries=1`, `connect_watchdog.py:47`), `iot_alerts` (`retries=0`, `iot_alerts.py:76`), `demo_*`. Hai DAG cảnh báo (`connect_watchdog`, `iot_alerts`) tự ghi `alert_state`, nên lỗi nghiệp vụ hiện qua trang tình trạng, còn lỗi chính DAG đó chỉ thấy trong Airflow.

Tình trạng kênh: `ALERT_WEBHOOK_URL` hiện **rỗng** trong container (kiểm bằng `test -n`, không in giá trị). Tức mọi `PIPELINE LỖI` chỉ nằm trong log task Airflow. Kênh email/Telegram chưa có.

Định dạng POST (JSON): `{"dag","task","run_id","try_number","error"}`. Không có trường chuẩn của Slack/Teams/Telegram nên cần cầu nối nếu dùng kênh đó.

### A4.2 DAG `alert_drill` (`D/alert_drill.py`)

- Mục đích: diễn tập đường báo lỗi, không đụng dữ liệu. Không lịch (`schedule=None`), `max_active_runs=1`, dùng `DEFAULT_ARGS` (`alert_drill.py:11-12`).
- Một task `fail_on_purpose` = `DbtRunOperationLocalOperator` gọi macro `gov_setup` với `env={"TRINO_DBT_PASSWORD": "mat-khau-sai-co-y"}` (sai mật khẩu cố ý, dòng 19) -> Trino từ chối xác thực -> lỗi -> thử lại 2 lần (30 s) -> `alert_on_failure`.
- Chạy: `docker exec ioc-airflow airflow dags trigger alert_drill`; xem log task `fail_on_purpose`, tìm chuỗi `PIPELINE LỖI`; nếu có webhook thì kiểm bên nhận.
- Kết quả đã có: lần cuối `failed` ngày 01/12 (hiện trong `trang_thai.json`, hiện vàng vì là DAG demo).
- Chưa xác minh: lần diễn tập có gọi được webhook thật hay không (webhook rỗng).

### A4.3 Cảnh báo bên OpenMetadata (cùng biến `ALERT_WEBHOOK_URL`)

Xem mục B12 (`om-setup-alerts.py`).

---

# PHẦN B. OPENMETADATA

## B0. Bức tranh

OpenMetadata 2.1.1 (`docker.getcollate.io/openmetadata/server:2.1.1`, `docker-compose.yml:529-563`) chạy cùng Elasticsearch 9.3.0 (`:511-527`) và DB `openmetadata` trong `ioc-dwh-pg`. Nó **không** tự đi lấy dữ liệu: mọi thứ được đẩy vào bằng (1) các lần ingestion `metadata ingest` (chạy bằng container tạm), (2) các script Python gọi REST API. Đăng nhập script dùng `admin@open-metadata.org` + `OM_ADMIN_PASSWORD` (mặc định `admin` nếu không đặt, `om-api-client.py:25`).

```mermaid
flowchart TD
  subgraph SRC["Nguồn metadata"]
    TRN["Trino iceberg.*"]; DBT["dbt manifest/catalog/run_results"]; PG["Postgres nguồn ioc_laocai (dwh_reader)"]
    RP["Redpanda topics"]; S3["SeaweedFS (manifest thư mục)"]; SS["Superset API"]; AFD["Airflow REST"]; KC["Kafka Connect + slot WAL"]; GWD["data/ingest/*.jsonl, tokens.json"]
  end
  TRN & DBT & PG & RP & S3 & SS -->|"om-ingest.sh: container python:3.11-slim + metadata ingest"| OM[("OpenMetadata :8585")]
  AFD -->|om-sync-airflow.py| OM
  KC -->|om-sync-cdc.py| OM
  GWD -->|om-sync-gateway.py| OM
  Y["infra/openmetadata/*.yaml"] -->|"om-enrich / fill / data-products / tidy..."| OM
  OM -->|om-export-host-status.py| ST["may-chu.json -> trang tình trạng"]
```

### B0.1 Hợp đồng chung của các script `om-*.py`

- Nạp client bằng `importlib.import_module("om-api-client")` (tên có dấu `-` nên không `import` thường được). `om-api-client.py` giữ biến toàn cục `_token`, tự đăng nhập lần đầu (`POST /users/login`, mật khẩu base64) rồi gắn `Authorization: Bearer`.
- `call(method, path, body, content_type, missing_ok)`: HTTP lỗi -> `SystemExit("METHOD path: HTTP code ...")` (cắt 400 ký tự); `404` + `missing_ok=True` -> trả `None`. `listing(path)` đọc hết các trang bằng `limit=500&after=`. Timeout 60 s (`om-api-client.py:22-51`).
- Biến: `OM_URL` (mặc định `http://127.0.0.1:8585`), `OM_ADMIN_PASSWORD`.
- Hầu hết dùng `PUT` (tạo-hoặc-cập-nhật theo tên) hoặc `PATCH` JSON-Patch có kiểm "đã giống thì bỏ qua" nên **chạy lại an toàn** (idempotent). Ngoại lệ có xóa/ghi đè được ghi rõ ở từng mục.
- Script cần dữ liệu Airflow đọc `AIRFLOW_ADMIN_PASSWORD` (và `AIRFLOW_PORT`, mặc định 8085) từ `.env`; script cần nhóm model dbt import `src/airflow/dags/lakehouse_dag_groups.py`, nó đọc `src/dbt_lakehouse/target/manifest.json` **trên host** (cần `dbt parse`/`docs generate` đã chạy; thiếu manifest thì `om-pipeline-facts` bỏ phần đọc/ghi nhưng `om-assign-domains.py` sẽ lỗi).

---

## B1. `om-sync-all.sh`: thứ tự và cơ chế

`T/om-sync-all.sh` (32 dòng). Cách chạy: `bash scripts/tools/om-sync-all.sh [--no-profiler]`.

Cơ chế (dòng 9-30):
1. `exec 9>/tmp/ioc-om-sync.lock; flock -n 9` -> chạy chồng thì in "đang chạy ở tiến trình khác" và thoát mã 0. Tiến trình con chạy với `9>&-` để không giữ khóa.
2. `set -a; . ./.env; set +a`.
3. Trước **từng** bước chạy `om-sync-airflow.py --check-busy`: mã 3 = có run `ingest_raw_*`, `core_*`, `mart_*`, `lakehouse_daily`, `demo_*` đang `running/queued` -> **dừng toàn chuỗi** (`break`, mã thoát cuối 0 nếu chưa bước nào lỗi); mã khác 0 (không hỏi được Airflow) -> `exit 1`.
4. Một bước lỗi chỉ ghi vào `FAILED` rồi chạy tiếp; cuối cùng liệt kê và `exit 1`.

Thứ tự thật (dòng 13-17), kèm mục đích:

| # | Bước | Mục đích ngắn |
|---|---|---|
| 1 | `om-ingest.sh trino` | bảng/cột Iceberg |
| 2 | `om-ingest.sh dbt` | chạy `dbt docs generate` + `dbt test`, nạp lineage dbt, mô tả, test |
| 3 | `om-assign-dq-dimensions.py` | gán chiều chất lượng (phải sau ingest dbt) |
| 4 | `om-ingest.sh postgres` | bảng nguồn (160 bảng, đã lọc) |
| 5 | `om-ingest.sh redpanda` | topic |
| 6 | `om-ingest.sh s3` | thư mục S3 (tự sinh manifest) |
| 7 | `om-sync-airflow.py` | DAG, task, run |
| 8 | `om-sync-gateway.py` | gateway, tool thu thập, lineage file/IoT (phải trước bước 10) |
| 9 | `om-sync-cdc.py` | connector CDC + lineage CDC |
| 10 | `om-add-lineage.py` | lineage nguồn -> raw |
| 11 | `om-ingest.sh superset` | dashboard/chart/dataset + lineage mart -> chart |
| 12 | `om-assign-domains.py` | Domain 7 lĩnh vực + nhãn raw chưa dùng |
| 13 | `om-build-data-products.py` | 2 + 7 Data Product |
| 14 | `om-enrich-catalog.py` | mô tả bảng/cột, glossary, owner, PII |
| 15 | `om-fill-descriptions.py` | điền mô tả còn trống ở mọi thực thể |
| 16 | `om-tag-table-dag.py` | tag `DAG.*`, custom property, dòng "Sinh bởi" |
| 17 | `om-tidy-services.py` | tên/mô tả/owner service |
| 18 | `om-build-metrics.py` | KPI nháp |
| 19 | `om-refresh-lineage-edges.py` | gỡ pipeline khỏi cạnh, làm mới chỉ mục domain |
| 20 | `om-link-task-nodes.py` | nút tác vụ riêng từng bảng |
| 21 | (không `--no-profiler`) `om-ingest.sh profiler`, `om-push-sample-data.py` | profile + mẫu 20 dòng |
| 22 | `om-setup-alerts.py` | subscription cảnh báo + Tier |
| 23 | `om-certify-tables.py` | chứng nhận Gold/Silver/Bronze |
| 24 | `om-export-host-status.py` | `may-chu.json` |

Lưu ý: nếu bị `break` giữa chừng ở bước busy thì bước 24 cũng bị bỏ, `may-chu.json` không được làm mới.

Lịch hiện có (`crontab -l`): `0 6 * * 1-6 ... om-sync-all.sh --no-profiler` và `0 6 * * 0 ... om-sync-all.sh` (Chủ nhật có profiler), log `/tmp/om-sync-all.log`. Cron daemon đang chạy (`pgrep cron`) nhưng WSL chỉ chạy khi bật; `/tmp` mất sau khi WSL khởi động lại nên log không bền.

Không có trong `om-sync-all.sh` (chạy tay): `om-trim-catalog.py` (có xóa).

---

## B2. `om-ingest.sh <loại>` (ingestion bằng container tạm)

`T/om-ingest.sh` (34 dòng). Loại: `trino|dbt|postgres|redpanda|superset|s3|profiler` (thông báo dùng lỗi ở dòng 6 quên `s3`, chỉ là chữ).

Các bước thật:
1. `CFG=infra/openmetadata/ingest-$KIND.yaml`; thiếu file -> thoát (dòng 8).
2. Lấy token bot `ingestion-bot`: đăng nhập admin -> `GET /bots/name/ingestion-bot` -> `GET /users/auth-mechanism/<botUser.id>` -> `JWTToken` (dòng 11-15). Token chỉ nằm trong biến `OM_TOKEN` truyền vào container, không in.
3. `KIND=dbt`: chạy trong container `ioc-airflow` (qua `flock /tmp/ioc-demo-dbt.lock`): `dbt docs generate` rồi `dbt test`. Lý do thứ tự: `docs generate` ghi đè `run_results.json` bằng bản không có test nên phải chạy test **sau** để OM nhận kết quả (dòng 18-23). Test đỏ vẫn tiếp tục ingest. Đây là chỗ duy nhất `om-sync-all` **chạy dbt thật** (không trigger DAG), nó cạnh tranh `flock` với các luồng demo.
4. `KIND=s3`: chạy `om-s3-manifest.py` trước (dòng 25).
5. `docker run --rm --memory 900m --network uat_cmc_default` image `python:3.11-slim`, mount volume `ioc_om_ingest_venv:/venv` (cài `openmetadata-ingestion[trino,dbt,postgres,redpanda,superset,s3]==2.1.1.0` lần đầu, cần internet), mount `infra/openmetadata:/cfg:ro`, cert Trino và `src/dbt_lakehouse:/dbt:ro`. Biến môi trường chuyển vào: `OM_TOKEN, TRINO_ADMIN_PASSWORD, DWH_SRC_READER_PASSWORD, SUPERSET_ADMIN_PASSWORD, S3_ACCESS_KEY, S3_SECRET_KEY`.
6. Điền YAML bằng `string.Template.substitute(os.environ)` (nên mọi `$` thật trong YAML phải viết `$$`, ví dụ regex kết thúc `$$`) rồi `metadata ingest -c` (hoặc `metadata profile -c` cho `profiler`).

Idempotent: có (ingest cập nhật theo FQN). Mỗi lần chỉ một container (giới hạn 900 MB, phù hợp máy 10 GB).

### B2.1 Các file `ingest-*.yaml`

| File | Service OM | Nguồn đọc | Lọc/ghi chú quan trọng |
|---|---|---|---|
| `ingest-trino.yaml` | `ioc-trino` | `trino:8443`, user `admin`, catalog `iceberg`, kiểm cert `/certs/trino-cert.pem` | loại schema `information_schema`, `system`, `audit_*`, `dryrun_*` |
| `ingest-dbt.yaml` | `ioc-trino` | `/dbt/target/{catalog,manifest,run_results}.json` | `dbtUpdateDescriptions: true` (mô tả dbt ghi đè mô tả OM nếu model có description) |
| `ingest-postgres.yaml` | `ioc-laocai-nguon` | `postgres:5432` db `ioc_laocai`, user `dwh_reader` (chỉ đọc) | bộ lọc FQN 17 schema + bảng cụ thể (160 bảng) do `om-trim-catalog.py --apply` sinh, **đừng sửa tay**; `includeStoredProcedures: false` |
| `ingest-redpanda.yaml` | `ioc-redpanda` | `redpanda:9092` | loại topic `^_.*`, `^control-.*`; `generateSampleData: false` (không đọc message) |
| `ingest-s3.yaml` | `ioc-seaweedfs` | `http://seaweedfs:8333`, bucket `lakehouse`, `backup` | dùng `/cfg/s3-manifest.json` làm bản kê thư mục |
| `ingest-superset.yaml` | `ioc-superset` | `http://ioc-superset:8088` (tài khoản admin Superset) | `dbServicePrefixes: ["ioc-trino"]` để nối lineage mart -> dataset ảo; `includeDraftDashboard: true` |
| `ingest-profiler.yaml` | `ioc-trino` | như trino | chỉ schema `^mart_.*` và `^dwh$`; mẫu tĩnh 50.000 dòng; `threadCount: 1`, timeout 900 s |

Ghi chú: ingest dbt và ingest postgres không đọc giá trị dữ liệu; profiler tính thống kê trên mart/dwh (kể cả cột nhạy cảm, xem `B14`).

---

## B3. `om-s3-manifest.py` và `infra/openmetadata/s3-manifest.json`

- Làm gì: liệt kê thư mục cấp 1 trong `s3://lakehouse/warehouse/` và mọi thư mục cấp 1 của bucket `backup`, ghi `{"entries":[{"containerName","dataPath","unstructuredData":true}]}` (`T/om-s3-manifest.py:15-26`).
- Đầu vào: `S3_ACCESS_KEY`, `S3_SECRET_KEY`, `S3_ENDPOINT` (mặc định `http://127.0.0.1:8333`); dùng `boto3` trên host.
- Đầu ra: file `infra/openmetadata/s3-manifest.json` (**được commit trong git**, nên `git status` luôn báo sửa đổi mỗi khi schema Iceberg đổi; hiện sửa đổi 10 dòng). Hiện 21 mục, gồm cả `audit_mart_*` (7), `mart_dia_ban`, `testcdc`.
- Idempotent: có (ghi đè file). Chỉ đọc S3.
- Ghi chú: `ingest-s3.yaml` loại trừ không có `audit_*`, nên container `audit_mart_*` vẫn vào danh mục S3 dù không vào danh mục bảng Trino.

---

## B4. `om-sync-airflow.py`: DAG Airflow thành Pipeline trong OM

Thay cho connector Airflow chính thức (cần `apache-airflow==3.3.2`, server đang 3.4.0; `T/om-sync-airflow.py:7-8`).

| Mục | Chi tiết |
|---|---|
| Đầu vào | REST Airflow `http://127.0.0.1:${AIRFLOW_PORT:-8085}`; `AIRFLOW_ADMIN_PASSWORD` (bắt buộc), `AIRFLOW_ADMIN_USER` (mặc định `admin`), `OM_AIRFLOW_RUNS` (mặc định 5) |
| API OM | `PUT /services/pipelineServices` (`ioc-airflow`, `CustomPipeline`), `PUT /pipelines`, `GET /pipelines/name/...?fields=tasks`, `PUT /pipelines/{fqn}/status`, `GET /pipelines?service=ioc-airflow` |
| API Airflow | `/auth/token`, `/api/v2/dags?limit=100&exclude_stale=true`, `/dags/{id}/tasks`, `/dags/{id}/details`, `/dags/{id}/dagRuns?limit=5&order_by=-run_after`, `/dagRuns/{run}/taskInstances?limit=100` |
| Đầu ra | Mỗi DAG = 1 pipeline `ioc-airflow.<dag_id>`, task kèm `downstreamTasks`, `taskType` = operator, `sourceUrl`; mô tả = khối tự sinh + chữ tay; `Executions` = 5 run gần nhất |

Xử lý từng DAG (`sync`, dòng 44-70):
1. Lấy tasks + details; đọc pipeline cũ để giữ chữ tay (`old_tasks`).
2. `PUT /pipelines` với `description = desc.merge(cũ, desc.build(...))` và mỗi task `description = desc.keep_task_text(cũ, mới)`.
3. Với từng run (cũ -> mới) `PUT .../status` với `timestamp = start_date` (mili giây), `executionStatus` ánh xạ `success->Successful`, `failed|upstream_failed->Failed`, `skipped->Skipped`, còn lại `Pending`; `taskStatus` từng task.

Chế độ `--check-busy` (dòng 79-82, 85-91): đăng nhập, liệt kê run `running`/`queued` có tiền tố `ingest_raw_, core_, mart_, lakehouse_daily, demo_`; có thì in tên và thoát mã 3. Dùng bởi `om-sync-all.sh`.

Idempotent: có (PUT). Trạng thái run là ảnh chụp, không realtime. Không trigger DAG, không đọc log, không có owner.

### B4.1 Mô tả pipeline do ba file phối hợp

- `T/om-pipeline-facts.py` (chỉ tính): `schedule_text` diễn giải lịch ("Mỗi 5 phút", "Hằng ngày 02:00 giờ VN", "Tự chạy khi ... xong (Asset)", "Chạy liên tục", "Bấm tay"; dòng 38-48), `waits_notifies` (chờ/báo theo Asset), `dbt_facts` (đọc/ghi từ manifest dbt qua `lakehouse_dag_groups`), `steps` (sắp xếp tác vụ theo thứ tự phụ thuộc, gộp nhóm tác vụ Cosmos `raw./core./dq.` thành một dòng; dòng 104-133).
- `T/om-pipeline-description.py` (chỉ soạn): `build(dag_id, details, tasks)` ghép các mục cố định: Làm gì, Kích hoạt/lịch (kèm `max_active_runs`, số task song song, pool, số lần thử lại), Lấy dữ liệu từ, Ghi vào, Gọi những gì, Các bước, Chờ DAG nào, Báo cho, Khi lỗi, Ghi chú, Xem ở đâu (dòng 77-98). `merge(existing, auto)` chỉ thay đúng khối giữa `[//]: # (auto:begin)` và `[//]: # (auto:end)`; mô tả cũ do script đời trước ghi (chứa một trong 4 mốc `LEGACY`) bị thay hẳn; chữ tay khác giữ nguyên rồi nối khối vào cuối (dòng 24-33). Cũng đổi `<chữ>` thành `{chữ}` vì OM coi là thẻ HTML. Task nào mô tả bị người sửa tay (không mang dấu `[//]: # (auto)`) thì giữ (`keep_task_text`, dòng 57-59).
- `infra/openmetadata/dag-descriptions.yaml` (242 dòng): phần viết tay. Các khóa `mau_task` (regex mô tả task Cosmos, dòng 7-14), `nhom` (mặc định theo tiền tố DAG: `ingest_raw_`, `mart_`; dòng 16-28), `dag` (mô tả từng DAG; dòng 30-228), `collector` (đường ống `thu-thap-demo`; dòng 229+). Trường: `lam_gi, goi_gi, lay_tu, ghi_vao, cho, bao, khi_loi, ghi_chu, tasks{}`. DAG chưa có ở `dag:` vẫn được mô tả, ghi "(chưa có mô tả viết tay)".

Hệ quả cần nhớ: sửa tay mô tả trong OM **ngoài** khối auto thì được giữ; sửa **trong** khối auto sẽ bị ghi đè lần sau.

---

## B5. `om-sync-gateway.py`: gateway + tool thu thập + lineage file/IoT

`T/om-sync-gateway.py` (113 dòng). Chạy: `set -a; . ./.env; set +a; python3 scripts/tools/om-sync-gateway.py`.

| Mục | Chi tiết |
|---|---|
| Đầu vào | `data/ingest/access.log.jsonl` (sự kiện cổng), `data/ingest/tokens.json` (danh sách mã đơn vị: chỉ đọc `unit, created, revoked, source`; **không đọc/ghi giá trị mã**, dòng 45-50); thực thể OM đã có (`raw.ext_demo__*`, topic `iot.stations.raw`) |
| API OM | `PUT /services/apiServices` (`ioc-gateway`, `Rest`), `/apiCollections` (`cong-nguon-ngoai`), `/services/pipelineServices` (`ioc-collector`), `/services/storageServices` (`ioc-file-ngoai`), `PUT /pipelines` (`thu-thap-demo`), `PUT /pipelines/{fqn}/status`, `PUT /containers`, `PUT /apiEndpoints`, `PUT /lineage`, `DELETE /lineage/...` |
| Đầu ra | 5 endpoint (`ingest-forms`, `ingest-sheets`, `ingest-values`, `iot-partner`, `video`), pipeline `ioc-collector.thu-thap-demo` (3 task `tool_gui_file -> cong_kiem_tra -> du_bo_chuyen_inbox`), lineage: container file -> endpoint -> bảng raw `ext_demo__{forms,sheets,values}`; endpoint API đối tác -> endpoint proxy -> topic `iot.stations.raw` |
| Idempotent | Có. Gỡ cạnh trực tiếp file->raw cũ rồi nối lại qua cổng (`unlink` dòng 33-34 và 38-39) |

Xử lý lịch sử nhận file (dòng 53-78): lấy tối đa 50 sự kiện cuối của nguồn `demo` có `status` thuộc `complete|rejected|quarantined|denied`. Mỗi sự kiện = 1 lần chạy: `complete` -> 3 task Successful; `rejected/quarantined/denied` -> task 1 Successful, task 2 Failed, task 3 Skipped (dòng 65-66). `timestamp = time + i` mili giây để không trùng.

Hạn chế: chỉ nguồn `demo` (tên cứng `collector("demo")`, dòng 91); 3 file thử nghiệm (`forms.csv`, `sheets.csv`, `values.xlsx`) cứng trong mã; URL endpoint dùng `http://localhost:8090`.

---

## B6. `om-sync-cdc.py`: CDC

`T/om-sync-cdc.py` (96 dòng). Chạy trên host (cần `docker` và `localhost:8083`).

- Pipeline service `ioc-kafka-connect`; 2 pipeline `cdc-ioc-source` (task `doc_wal_postgres -> phat_su_kien_len_redpanda`) và `iceberg-sink-raw-cdc-ioc` (`doc_topic_redpanda -> ghi_changelog_iceberg`) (dòng 22-27).
- Trạng thái: `GET http://localhost:8083/connectors/{name}/status`; `ok = connector và mọi task đều RUNNING`; trạng thái run = Successful/Failed tại thời điểm chạy (dòng 30-36 hàm `connect_state`, dòng 58-69).
- Độ trễ slot: `docker exec ioc-laocai-pg18 psql -U postgres -d ioc_laocai ... pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn)) from pg_replication_slots where slot_name='dbz_ioc_cdc'` (dòng 40-44), ghi vào mô tả pipeline kèm cảnh báo trần `max_slot_wal_keep_size` 2 GB.
- Lineage một đường thẳng cho 4 bảng `report_form, report_sheet, report_row, report_cell`: `ioc-laocai-nguon...public.<t>` -> topic `ioc-redpanda."raw.cdc_ioc_public__<t>"` -> `raw.cdc_ioc_public__<t>` -> `raw.cdc_state_ioc_public__<t>` -> `silver.stg_<t>` (dòng 80-92). Thiếu thực thể thì bỏ qua cạnh và in thông báo; không gắn pipeline lên cạnh.
- Idempotent: có. Trạng thái "Successful/Failed" là ảnh chụp lúc chạy, không phải lịch sử.

Chỗ khác: `om-add-lineage.py` (mục B7) cũng nối CDC (bảng nguồn -> topic -> changelog -> `cdc_state`) bằng cạnh trùng đích; cả hai cùng `PUT /lineage` nên không nhân đôi.

---

## B7. Lineage

### B7.1 `om-add-lineage.py`: nguồn -> raw (khai báo tay, mức bảng)

`T/om-add-lineage.py` (126 dòng). Chạy sau ingest postgres/redpanda/trino/dbt **và sau `om-sync-gateway.py`**.

`edge(group, src, dst, note, dag_id)` (dòng 23-41): `GET /lineage/getLineageEdge/{src}/{dst}`; nếu cạnh đã có và `source != Manual` (ví dụ `DbtLineage`) thì **giữ nguyên**; nếu mô tả trùng thì bỏ qua; ngược lại `PUT /lineage` với `source: Manual`. Nếu cạnh đang gắn nút tác vụ `ioc-airflow-tac-vu.*` thì giữ `pipeline` đó (không gỡ nút do `om-link-task-nodes.py` gắn). Tên DAG chỉ ghi vào mô tả cạnh.

Bốn luồng:
1. Bảng nguồn Postgres -> `raw.<schema>__<bảng>` (quy ước tên; `ioc_laocai.<schema>.<bảng>` -> `ioc-trino.iceberg.raw.<schema>__<bảng>`, dòng 48-54).
2. Biểu phẳng: tối đa `REP_LIMIT=8` bảng đại diện mỗi kho -> `raw.bieu_so_lieu__<kho>`; `_bieu`, `_cot` -> `raw.bieu__danh_muc`, `raw.bieu__cot` (dòng 57-76).
3. CDC: bảng nguồn -> topic -> changelog -> `cdc_state` (dòng 79-85).
4. IoT: khai tay service `ioc-api-tram-quan-trac` + collection `open-v1` + endpoint `stations` (`https://iot.ccam.io.vn/v1/open`), topic `iot.stations.raw` -> `raw.iot__stations_raw` (dòng 88-101). Đường nóng TimescaleDB chỉ ghi trong mô tả, không có thực thể.

Kiểm chứng cuối (dòng 112-122): đếm bảng raw (trừ `cdc_public__*`, `cdc_state_public__*`) có ít nhất một cạnh vào, in `Bảng raw có nguồn phía trước: x/y` và liệt kê bảng thiếu. Cạnh dbt (silver trở lên) do `ingest dbt` tạo, không do script này.

### B7.2 `om-refresh-lineage-edges.py`: gỡ pipeline khỏi cạnh

Duyệt mọi bảng `ioc-trino.iceberg`, với mỗi cạnh đi vào: `PUT /lineage` ghi lại chỉ giữ `sqlQuery, columnsLineage, source, description, expression`, **bỏ trường `pipeline`** (trừ nút `ioc-airflow-tac-vu.` được giữ). Mục đích: lineage từng DAG không thành hình quạt 77-256 nút; ghi lại cũng làm chỉ mục lineage nhận Domain/Data Product mới. Chạy sau `om-build-data-products.py` (`T/om-refresh-lineage-edges.py:18-36`). Idempotent. Số lượng gọi API tỷ lệ với số cạnh (hàng trăm).

### B7.3 `om-link-task-nodes.py`: nút tác vụ riêng từng bảng

Service pipeline `ioc-airflow-tac-vu` (hiển thị "Tác vụ Airflow (từng bảng)"), tag `TacVu.TacVu`. Với mỗi model trong `lakehouse_dag_groups.grouped()` có bảng trong OM và thuộc lớp trong phạm vi (mặc định `raw, silver, dwh, dq, mart`): tạo pipeline `<dag>__<model>` (1 task, mô tả gồm DAG, lịch, đọc từ, ghi vào, "gọi gì") rồi `PUT /lineage` lại mọi cạnh **đi vào** bảng đó với `pipeline = nút của bảng đích` (giữ sqlQuery, cột, source). Bỏ qua bảng raw không có cạnh vào hoặc chưa model nào dùng (`T/om-link-task-nodes.py:75-109`). Tham số: `--layers mart,dwh,silver,raw`, `--remove` (gỡ pipeline khỏi mọi cạnh rồi xóa **cứng** service, dòng 56-66). Cần Airflow (đọc tên task qua `tag.task_of`). Idempotent. Doc nói 97 nút (07/12); chưa đo lại.

Chuỗi cố ý: `om-refresh-lineage-edges.py` (gỡ) rồi `om-link-task-nodes.py` (gắn lại nút riêng) nên cuối chuỗi mỗi cạnh vào bảng có đúng một nút của chính bảng đó.

---

## B8. `om-assign-domains.py`, `om-build-data-products.py`

### B8.1 Domain và nhãn "raw chưa dùng"

`T/om-assign-domains.py` (116 dòng). Không dùng `om-api-client` (tự gọi HTTP, tự đăng nhập).
- Domain: bảng cứng `DOMAINS` (dòng 27-35) 7 khóa: `chat_luong_du_lieu, chi_tieu, dieu_hanh, hoat_dong, moi_truong, tai_san_cong, tien_do_bieu`. Nếu manifest có DAG `mart_<khóa>` mà khóa không có trong `DOMAINS` thì **dừng** với "Thiếu tên Domain cho lĩnh vực mart" (dòng 63-65). Hiện không xảy ra vì `mart_dia_ban` do DAG `nap_crawl_analytics` dựng, bị loại khỏi `lakehouse_dag_groups.nodes()` (loại node tag `crawl`, `lakehouse_dag_groups.py:25-28`); nhưng nếu ai đưa mart `dia_ban` vào nhóm đêm mà quên thêm Domain thì cả `om-sync-all` bước 12 hỏng.
- Với mỗi Domain: `PUT /domains` (loại `Consumer-aligned`), gom bảng schema `mart_<khóa>` (+ schema `dq` cho `chat_luong_du_lieu`), `PUT /domains/{key}/assets/add`; sau đó đếm lại bảng đã gán, lệch thì `SystemExit`.
- Nhãn: classification `SuDungDuLieu`, tag `ChuaDungOTangSau`; gắn cho bảng `raw` mà model dbt không ai dùng (`unused_raw_models()`), gỡ nhãn nếu bảng nay đã được dùng (`PATCH` add/remove). In số thêm/gỡ và các model chưa có trong OM.

### B8.2 Data Product

`T/om-build-data-products.py` + `infra/openmetadata/data-products.yaml`. Chạy sau `om-assign-domains.py` và ingest superset.

- Domain nền tảng `nen_tang_du_lieu` (`Source-aligned`) + 2 sản phẩm dùng chung: `du_lieu_nguon_da_nap` (bảng Postgres nguồn + topic + raw đang dùng) và `kho_chuan_dung_chung` (silver + dwh; `consumesFrom` nguồn) (dòng 79-90).
- 7 sản phẩm lĩnh vực: bảng `mart_<khóa>` (+ `dq` cho chất lượng) + **dashboard Superset cố định theo FQN** + chart/dataset ở lineage lên 2 bước; `consumesFrom` `kho_chuan_dung_chung` (dòng 63-76).
- `put_product` (dòng 41-60): mô tả = mô tả yaml + DAG phụ trách + "Đầu vào" + "Đầu ra" (OM 2.1.1 không có input/output port nên ghi vào mô tả); giữ owner cũ; `PUT /dataProducts`, `PATCH consumesFrom`, `PUT /domains/{d}/assets/add`, `PUT /dataProducts/{n}/assets/add`; in số tài sản khai và số thấy qua `/search/query`.
- **Rủi ro:** `dashboard` trong yaml là FQN `ioc-superset.15` ... `.21` (id Superset: `tien_do_bieu`=15, `chat_luong_du_lieu`=16, `chi_tieu`=17, `hoat_dong`=18, `dieu_hanh`=19, `tai_san_cong`=20, `moi_truong`=21). Nếu dựng lại Superset (id đổi) mà không sửa yaml thì `GET /dashboards/name/...` lỗi `SystemExit`. Id hiện tại (kiểm trong DB Superset): `ioc-d1..d7` = 15..21 và `ioc-d8` = 23 (không có trong data product; dashboard 8 Địa bàn nằm ngoài bản đồ nghiệp vụ).
- Tên 9 sản phẩm = 2 dùng chung + 7 lĩnh vực.

---

## B9. `om-enrich-catalog.py`, `om-fill-descriptions.py`, `om-tag-table-dag.py`, `om-tidy-services.py`

Cả bốn: idempotent, **chỉ điền chỗ trống**, không đè chữ sửa tay (trừ `--force` ở enrich).

| Script | Dữ liệu yaml | Làm gì | API OM chính |
|---|---|---|---|
| `om-enrich-catalog.py` (138 dòng) | `catalog-descriptions.yaml` (`owner_team`, `tables`, `columns`, `glossary`, `services`) | Team `Đội dữ liệu` làm owner tạm; Glossary + thuật ngữ gắn bảng; mô tả bảng (kèm dòng "DAG Airflow phụ trách") và cột cho schema khác `raw`; owner nếu trống (bảng, Data Product, Domain); nhãn `PII.Sensitive` cho cột/bảng theo sổ `src/dbt_lakehouse/seeds/gov/pii_register.csv` (bảng raw nguồn có cột nhạy cảm + bảng silver/dwh dẫn xuất theo lineage hạ lưu 3 bước) | `PUT /teams`, `/glossaries`, `/glossaryTerms`, `PATCH /tables`, `/dataProducts`, `/domains`, `GET /lineage/table/{id}?downstreamDepth=3` |
| `om-fill-descriptions.py` (125 dòng) | `fill-descriptions.yaml` (`databases, schemas, topics, containers, api_collections, dashboards, tables, columns_exact, columns_patterns`, mẫu CDC) | Điền mô tả trống cho database, schema, topic, container, API collection, dashboard, chart, bảng, cột. Cột: tên chính xác -> mẫu regex (`_id`, `_at_utc`...) -> mô tả chung theo kiểu dữ liệu. Chart: lấy từ API Superset (cần `SUPERSET_ADMIN_PASSWORD`, `SUPERSET_PORT`; lỗi thì bỏ qua) | `PATCH` từng loại; `POST http://localhost:8088/api/v1/security/login`, `GET /api/v1/chart/` |
| `om-tag-table-dag.py` (93 dòng) | không | Với mỗi model dbt: tag `DAG.<dag>` (classification `DAG`, mutually exclusive), custom property `sinh_boi_dag`, `lich_chay`, `tac_vu` trên bảng, và dòng "Sinh bởi: ..." đầu mô tả trong khối `[//]: # (auto:begin dag)`...`(auto:end dag)`; tên tác vụ suy từ `task_of` (`raw.<n>_run`, `core.<n>.run`, ...; mart: `ghi_va_kiem_tra`) | `PUT /classifications`, `/tags`, `GET/PUT /metadata/types/...`, `PATCH /tables` |
| `om-tidy-services.py` (52 dòng) | `catalog-descriptions.yaml:services` | tên hiển thị tiếng Việt, mô tả, owner, domain nền tảng cho từng service; đặt `displayName` dataset Superset = dòng đầu mô tả (tiêu đề chart, <= 60 ký tự) thay cho `ioc_dN_cNN` | `PATCH /services/{kind}/{id}`, `/dashboard/datamodels/{id}` |

Lưu ý: `om-enrich-catalog.py` chỉ cập nhật mô tả khi `cur` rỗng hoặc bắt đầu bằng mô tả yaml (`:102`); mô tả dbt do `dbtUpdateDescriptions` ghi từ ingest dbt sẽ thắng ở lần ingest kế tiếp nếu model dbt có description. `om-tag-table-dag.py` import `om-sync-airflow` làm thư viện (đăng nhập + gọi Airflow), nên cũng cần `AIRFLOW_ADMIN_PASSWORD`.

---

## B10. `om-build-metrics.py` + `metrics-overrides.yaml`

- Làm gì: tạo KPI (`Metric`) **bản nháp** từ chart "số lớn" (`display == scalar`) của đặc tả Superset (`DASHBOARDS`, import qua `scripts/bi/superset_charts.py`), cộng chart khai `them: true` trong yaml (5 chart đo riêng: giờ trình-duyệt, % tiến độ Đề án XHCN, tỷ lệ lỗi DQ, độ phủ bảng phẳng, bụi PM2.5/PM10). `bo: true` thì bỏ chart.
- `describe(sql)` (dòng 35-56): từ SQL chart suy `metricType` (`PERCENTAGE` nếu có `100.0 *`; `COUNT` với `count(distinct x)`/`count(x)`/`count(*)`; `AVERAGE`, `SUM`, `MIN`; còn lại `OTHER`), mart nguồn (`from mart_x.y`), điều kiện `where`. Đơn vị suy từ tiêu đề (`tỷ đồng`, `%`, `µg`, `phút`, `giờ`).
- Tên KPI = `slug(tiêu đề)` (bỏ dấu, `[a-z0-9_]`, cắt 60). Trùng tên thì thêm hậu tố slug của dashboard.
- Tạo mới: `POST /metrics` đủ trường, tag `TrangThaiMetric.BanNhapChoNghiepVuDuyet`, owner = Team `Đội dữ liệu`, domain theo dashboard (qua `data-products.yaml`). Đã có: chỉ `PATCH` các trường **trống**, trừ trường khai trong yaml (`ten, mo_ta, cong_thuc, chu_so_huu`) luôn áp lại (dòng 65-124).
- Dashboard 8 (Địa bàn) không có Domain nên KPI của nó không có domain (map `DOMAIN_OF` chỉ có 7 dashboard).
- KPI chỉ là từ điển, không kiểm tra dữ liệu. Doc cũ ghi 31 KPI; chưa đếm lại.
- Phụ thuộc: cần chart đã ingest (`GET /dashboards?service=ioc-superset`) và cần `legacy/metabase/metabase_dashboards.py` còn tồn tại (xem 06b mục C1).

---

## B11. `om-assign-dq-dimensions.py`: chiều chất lượng

Connector dbt không đọc `meta.dimension`; OM 2.1.1 chỉ lưu chiều ở `TestDefinition`. Script (dòng 35-55):
- Bảng `GENERIC` (dòng 21): `not_null=Completeness`, `unique=Uniqueness`, `accepted_values=Validity`, `relationships=Integrity`.
- Test singular (`src/dbt_lakehouse/tests/**/*.sql`): đọc `'dimension': '<giá trị>'` trong file, chuẩn hóa qua `NAMES`; không khai thì `Validity` (ví dụ `assert_no_pii_columns`). OM đặt tên định nghĩa test singular là `<tên_file>_table` nên bỏ hậu tố.
- `PATCH /dataQuality/testDefinitions/{id}` thêm `/dataQualityDimension` (chỉ định nghĩa `provider == user`, chưa đúng chiều mới đổi).
- In phân bố test theo chiều; nếu còn "No Dimension" thì `sys.exit` mã khác 0 (làm bước này đỏ trong `om-sync-all`, nhưng chuỗi vẫn tiếp tục).
- Chạy **sau** `om-ingest.sh dbt` vì ingest có thể làm mất chiều.

---

## B12. `om-setup-alerts.py`: cảnh báo test lỗi và Tier

- `alert()` (dòng 18-31): `PUT /events/subscriptions` tên `ioc-test-loi-webhook`, loại `Observability`, tài nguyên `testCase`, điều kiện `GetTestCaseStatusUpdates` với kết quả `Failed` hoặc `Aborted`. Nơi nhận: luôn `Admins/ActivityFeed`; nếu `ALERT_WEBHOOK_URL` khác rỗng trong **môi trường của script** (đã nạp `.env`) thì thêm `External/Webhook`. Hiện webhook rỗng nên chỉ báo trong OM.
- `tiers()` (dòng 34-53): gắn `Tier.Tier1` cho bảng schema `mart_*`, `Tier2` cho `dwh`, `Tier3` cho `silver` (nếu chưa có tag `Tier.*`), qua `PATCH /tables`. Raw và nguồn không phân hạng.
- Cảnh báo chỉ nổ khi kết quả test **mới được nạp** (lúc ingest dbt trong `om-sync-all`), không phải lúc pipeline chạy xong. Thông báo chuông/Activity Feed: cấu hình rồi, chưa thấy tận mắt (theo doc OM); chưa xác minh.

---

## B13. `om-certify-tables.py`: chứng nhận

Quy tắc (`T/om-certify-tables.py:22-26`, `29-58`), chỉ bảng schema `mart_*`, `dwh`, `silver` có ít nhất 1 test:
- Có bất kỳ test không `Success` (Failed/Aborted/Queued/chưa có kết quả) -> **gỡ** chứng nhận.
- Mọi test `Success`: `mart_*` -> `Gold` nếu có test mức bảng (entityLink không có `::columns::`, ví dụ `assert_*`), không thì `Silver`; `dwh` -> `Silver`; `silver` -> `Bronze`.
- `PATCH /tables/{id}` add/remove `/certification`. OM tự hết hạn chứng nhận sau 30 ngày, chạy lại để gia hạn. Idempotent (`want == cur` thì giữ).
- Bảng `mart_dia_ban__*` (schema `mart_dia_ban`) cũng vào phạm vi do tiền tố `mart_`, nhưng chỉ được chứng nhận nếu có test trong OM.

---

## B14. Profiler và sample data

- `om-ingest.sh profiler` (`metadata profile`): xem `ingest-profiler.yaml`; chạy ~11 phút (theo doc OM); chỉ Chủ nhật hoặc khi gọi tay không `--no-profiler`.
- `om-push-sample-data.py` (77 dòng): với mỗi bảng `mart_*` và `dwh` chạy `SELECT <cột không nhạy cảm> FROM iceberg."schema"."bảng" LIMIT ${OM_SAMPLE_ROWS:-20}` qua Trino HTTPS (`localhost:8443`, user `admin`, `TRINO_ADMIN_PASSWORD`, kiểm cert) rồi `PUT /tables/{id}/sampleData`. Cột bị loại trước khi SELECT theo regex `SENSITIVE` (tên hiển thị, tài khoản, `user_id`, `ho_ten`, người..., `_by$`, email, điện thoại, địa chỉ, CCCD, `trich_yeu`, `nguyen_nhan`, `gia_tri_chu`; dòng 24-25) nên giá trị không rời Trino. Bảng lỗi ghi vào `failed`, cuối cùng `SystemExit` liệt kê. Cột mới kiểu nhạy cảm phải bổ sung regex tay; profiler vẫn tính thống kê tổng hợp trên cột đó.

---

## B15. `om-trim-catalog.py` (chạy tay, có xóa)

`T/om-trim-catalog.py`: phân loại bảng nguồn `ioc_laocai`: **giữ** nếu có cạnh lineage đi tới (downstream) -> raw, còn lại là "thừa". Mặc định chạy thử (in số giữ/thừa). `--apply`: (1) ghi bộ lọc FQN vào `infra/openmetadata/ingest-postgres.yaml` (thay đúng các dòng `useFqnForFiltering/schemaFilterPattern/tableFilterPattern`); (2) ghi danh sách xóa vào `plans/reports/om-gon-danh-muc-da-xoa.txt`; (3) `DELETE /tables/{id}?hardDelete=true&recursive=true` cho từng bảng thừa **trong OpenMetadata** (không đụng Postgres); (4) xóa schema `audit_*` còn sót trong `ioc-trino.iceberg` và schema nguồn rỗng. Không nằm trong `om-sync-all.sh` vì có xóa; chạy sau `om-add-lineage.py`. Idempotent. Hiện 160 bảng nguồn.

---

## B16. DAG Airflow và dbt hiện lên OpenMetadata thế nào

| Đối tượng | Hiện ở đâu trong OM | Tạo bởi |
|---|---|---|
| DAG Airflow | Pipelines -> service `ioc-airflow`: mô tả, Tasks, Executions (5 run) | `om-sync-airflow.py` |
| Nút tác vụ từng bảng | Pipelines -> service `ioc-airflow-tac-vu` (tag `TacVu`); biểu tượng trên cạnh lineage | `om-link-task-nodes.py` |
| Model/seed dbt | Tables `ioc-trino.iceberg.<schema>.<alias>` (cột, mô tả dbt) | `om-ingest.sh trino` + `dbt` |
| Lineage bảng-sang-bảng, lineage cột | Tab Lineage (source `DbtLineage`) | `om-ingest.sh dbt` |
| Test dbt | Observability -> Data Quality (test case, kết quả lần `dbt test` cuối) | `om-ingest.sh dbt` |
| Bảng <-> DAG sinh ra nó | tag `DAG.<dag>`, custom property, dòng "Sinh bởi" | `om-tag-table-dag.py` |
| Connector CDC | Pipelines -> service `ioc-kafka-connect` | `om-sync-cdc.py` |
| Tool thu thập file | Pipelines -> service `ioc-collector` | `om-sync-gateway.py` |

Cố ý **không** nối DAG với bảng bằng lineage (hình quạt). OpenLineage của Airflow bị tắt (`AIRFLOW__OPENLINEAGE__DISABLED=true`, `docker-compose.yml:281`).

---

## B17. So sánh mã với doc cũ (OpenMetadata và giám sát)

| Doc cũ nói | Mã/đo thực tế |
|---|---|
| ADR-004: OM chạy ingestion bằng CLI "từ Airflow", dùng OpenSearch heap 1 GB, nhận OpenLineage từ Airflow/dbt | Ingestion chạy bằng `docker run python:3.11-slim` trên host (`om-ingest.sh:27`); search là Elasticsearch 9.3.0 heap 512 MB (`docker-compose.yml:511-518`); OpenLineage tắt; lineage dbt lấy từ file manifest. ADR-004 vẫn ghi "ĐỀ XUẤT" dù đã triển khai |
| `trang-tinh-trang-he-thong.md`: "Không cần đăng nhập" | Đúng cho HTTP `:8090`, HTTPS `:8490` hỏi mật khẩu user `ioc` |
| Cùng doc: `data/status/` chưa nằm trong `.gitignore` | Đã có (`.gitignore:76`) |
| Cùng doc: nên đặt cron 5 phút cho `om-export-host-status.py` | Chưa đặt; chỉ chạy qua `om-sync-all` (cron 06:00). Hiện `may-chu.json` cũ 4 ngày |
| `dung-openmetadata-de-theo-doi.md`: cron "chưa có lượt tự chạy nào" | Có dấu vết chạy 17/12 06:00 (`may-chu.json`); lượt 18-21/12 chưa xác minh |
| Cùng doc: "7 dashboard / 59 chart" (07/12) | Superset hiện có 8 dashboard, 70 chart (đếm DB Superset 21/12); dashboard 8 chưa có data product/domain |
| Cùng doc: danh sách thứ tự không nhắc `om-assign-dq-dimensions.py` ở đúng vị trí | Thật: ngay sau ingest dbt (bước 3) |

---

## B18. Điểm cần lưu ý và rủi ro (giám sát + OM)

1. **Không có kênh cảnh báo ra ngoài.** `ALERT_WEBHOOK_URL` rỗng. Lỗi pipeline chỉ nằm trong log Airflow và trang tình trạng; cảnh báo OM chỉ ở chuông admin.
2. `trang_thai_he_thong`, `connect_watchdog`, `iot_alerts` không có `on_failure_callback`; bản thân lớp giám sát hỏng thì không ai báo, chỉ trang "số liệu cũ".
3. `may-chu.json` phụ thuộc cron 06:00 trên WSL (chỉ chạy khi WSL bật). Đang cũ 4 ngày và mất khối OM; khối "Hạ tầng" trên trang tình trạng đỏ/xám cho tới khi chạy lại.
4. `om-sync-all.sh` chạy `dbt test` thật trong container Airflow, có thể tranh `flock /tmp/ioc-demo-dbt.lock` và tải Trino; nếu ingest lúc pipeline đang chạy nó dừng cả chuỗi (không ghi `may-chu.json`).
5. `data-products.yaml` gắn cứng id dashboard Superset (`ioc-superset.15..21`); dựng lại dashboard làm đổi id thì `om-build-data-products.py` lỗi.
6. `om-assign-domains.py` dừng nếu có DAG `mart_*` mới mà thiếu tên Domain.
7. `om-link-task-nodes.py --remove` và `om-trim-catalog.py --apply` **xóa cứng** trong OM (không hoàn tác được ngoài chạy lại ingest).
8. `s3-manifest.json` nằm trong git nhưng bị sinh lại mỗi lần ingest s3 nên diff thường xuyên.
9. Mật khẩu admin OM mặc định `admin`; Team `Đội dữ liệu` là owner tạm.
10. `om-sync-cdc.py` gọi `docker exec ioc-laocai-pg18`: chỉ chạy được trên host có Docker.
11. Metric/KPI tự sinh phụ thuộc `legacy/metabase/metabase_dashboards.py`; xóa thư mục `legacy/` làm hỏng cả `om-build-metrics.py` lẫn dựng Superset.

## B19. Chưa xác minh

- Số thực thể OM hiện tại (bảng, pipeline, KPI, test): chưa đo lại bằng API (cần mật khẩu admin OM); các số trong doc cũ là của 07/12.
- Nguyên nhân `may-chu.json` không được làm mới từ 17/12 và việc cron `om-sync-all` có chạy các ngày 18-21/12 hay không.
- Cảnh báo ActivityFeed của OM đã nổ thật chưa; webhook ngoài chưa từng cấu hình.
- Số hiển thị "Insights", profiler, độ phủ mô tả/owner.
- `om-sync-cdc.py` chỉ mô tả 2 connector CDC; connector IoT `iceberg-sink-iot-stations-raw` không có pipeline riêng trong OM (chỉ nằm trong mô tả cạnh lineage).
