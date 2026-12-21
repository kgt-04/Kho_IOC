# Pipeline IoT trạm quan trắc và camera: chi tiết từng bước

> Kiểm theo mã và hệ thống đang chạy ngày **21/12/2026** (chỉ đọc: `docker logs`, `psql SELECT`, truy vấn Trino SELECT, `curl` GET).
> Tài liệu này là bản **chi tiết**; bản tổng quan ở [tong-quan-cac-pipeline](../tong-quan-cac-pipeline.md) (mục 4 và 5), không lặp lại ở đây.
> **Không chứa** mật khẩu, khóa API hay RTSP URL có mật khẩu. Chỉ ghi **tên** biến môi trường chứa chúng.
> Nguồn ghi dạng `đường/dẫn:dòng`. Viết tắt đường dẫn: `P/` = `src/iot_station/pipeline/`, `D/` = `src/airflow/dags/`.

## 0. Bản đồ thành phần và số liệu đang chạy

```mermaid
flowchart LR
  API["API đối tác<br/>iot.ccam.io.vn/v1/open"] -->|"HTTPS, X-Partner-Key"| GW["gateway :8080<br/>/iot-partner/"]
  GW --> POL["ioc-iot-poller<br/>30 giây/chu kỳ"]
  POL -->|"① 1 transaction/trạm"| TS[("ioc-iot-db<br/>TimescaleDB + PostGIS")]
  POL -->|"② JSON gốc, key = mã trạm"| RP[["Redpanda<br/>iot.stations.raw"]]
  RP -->|"commit 60 giây"| SINK["Kafka Connect<br/>iceberg-sink-iot-stations-raw"]
  SINK --> RAW[("iceberg.raw.iot__stations_raw")]
  RAW --> STG["silver.stg_iot_measurements"] --> FCT["dwh.fct_iot_measurements"]
  FCT --> M1["mart_moi_truong.theo_gio"]
  FCT --> M2["mart_moi_truong.gia_tri_moi_nhat"]
  TS --> VW["ioc-iot-viewer :8800<br/>FastAPI + Leaflet"]
  TS -->|"reader (chỉ đọc)"| AL["DAG iot_alerts<br/>5 phút"]
  AL -->|"alert_writer"| TS
  AL -.->|"log IOT_ALERT, webhook"| EXT["log Airflow / ALERT_WEBHOOK_URL"]
  CAM["9 camera RTSP"] -->|"RTSP/TCP, chỉ khi có người xem"| MTX["ioc-mediamtx<br/>HLS :8888"]
  MTX -->|"HLS"| VW
  VW -->|"/api/cameras"| MTX
```

| Thành phần | Container | Cổng host (chỉ 127.0.0.1) | Nguồn khai báo |
|---|---|---|---|
| TimescaleDB | `ioc-iot-db` | `${IOT_DB_PORT:-5440}` | `docker-compose.yml:426-448` |
| Một lần: policy + schema cảnh báo | `ioc-iot-db-policy` (restart `no`) | – | `docker-compose.yml:451-467` |
| Poller | `ioc-iot-poller` (128 MB) | – | `docker-compose.yml:469-488` |
| Viewer | `ioc-iot-viewer` (128 MB) | `${IOT_VIEWER_PORT:-8800}` → 8000 | `docker-compose.yml:490-504` |
| MediaMTX | `ioc-mediamtx` (256 MB) | 8888 (HLS), 8889 (WebRTC), 9997 (API), 8189/udp | `docker-compose.yml:64-83` |
| Sink | `ioc-kafka-connect` (profile `cdc`) | 8083 | `infra/cdc/connectors/iceberg-sink-iot-stations-raw.json` |

Tất cả service IoT/camera thuộc **profile `iot`** (`docker compose --profile iot up -d`, ghi chú `docker-compose.yml:423`). Sink cần thêm profile `cdc` (Redpanda + Kafka Connect), gateway cần profile lakehouse.

Số liệu đo lúc viết (để bạn đối chiếu "bình thường trông thế nào"):

| Mục | Giá trị quan sát |
|---|---|
| Số trạm trong `stations` | **1** (`CENVI-LC-DUSTROID-01`, "Trạm DUSTROID Trấn Yên", ONLINE) |
| Chỉ số mỗi trạm | 7: `HUMIDITY`, `PM1`, `PM10`, `PM100`, `PM2.5`, `PRESSURE`, `TEMPERATURE` |
| Khoảng cách `measured_at` (PM2.5, 24 giờ gần nhất) | trung vị 32 giây, nhỏ nhất 18, lớn nhất 42 |
| Chu kỳ poller | `cycles_ok` 23.767, `cycles_failed` 1; `last_cycle_ms` ≈ 10.000-12.600 |
| Độ trễ API đối tác (log gateway) | `GET /stations` 0,116 giây; `GET /stations/{code}` **13,5 giây** |
| Redpanda `iot.stations.raw` | 3 partition, chỉ partition 1 có bản tin (khóa = 1 mã trạm); `retention.ms` = 604800000 (7 ngày) |
| `raw.iot__stations_raw` | 22.860 dòng từ 01/12/2026, 205 file Parquet (~3 MB), 3.706 snapshot, payload trung bình 1.625 ký tự |
| `silver`/`dwh` | 126.224 dòng, khóa (trạm, chỉ số, thời điểm đo) không trùng; mart `theo_gio` 1.274 dòng |
| `alert_events` | 13 cặp (luật, trạng thái); nhiều nhất `pressure-swing` 129 lần FIRING |
| Kích thước DB nóng | 67 MB; `measurements` 2 chunk (7 ngày/chunk), chưa nén |

---

## 1. Poller (`ioc-iot-poller`)

Mã: `P/poller/` (`main.py`, `api_client.py`, `normalize.py`, `repository.py`, `kafka_sink.py`, `config.py`). Image `python:3.11-slim`, chạy user `poller`, phụ thuộc `httpx 0.28.1`, `psycopg 3.2.3`, `confluent-kafka 2.6.1` (`P/poller/requirements.txt`).

### 1.1 Mục đích, kích hoạt

Lấy số đo mới nhất của mọi trạm từ API đối tác mỗi 30 giây, ghi **hai đường song song**: DB nóng (đã chuẩn hóa) và Redpanda (JSON gốc). Chạy 24/7 (`restart: unless-stopped`), không có lịch: là vòng lặp `while not stop.is_set()` (`main.py:47-84`). Dừng êm khi nhận SIGTERM/SIGINT.

### 1.2 Đầu vào: biến môi trường

| Biến trong compose | Biến trong poller (`config.py`) | Mặc định | Ý nghĩa |
|---|---|---|---|
| `IOT_PARTNER_KEY` (bắt buộc, `docker-compose.yml:477`) | `PARTNER_KEY` | – (thiếu thì `SystemExit`, `config.py:25-27`) | Khóa đối tác, gửi ở header `X-Partner-Key`. Không bao giờ log |
| (cố định) `http://gateway:8080/iot-partner` | `API_BASE_URL` | `https://iot.ccam.io.vn/v1/open` | Poller gọi **qua gateway**, không ra Internet trực tiếp |
| `IOT_DB_USER/PASSWORD/NAME` | `DATABASE_URL` | – | Poller ghi bằng tài khoản chủ DB |
| `IOT_POLL_INTERVAL_SEC` | `POLL_INTERVAL_SEC` | 30 | Chu kỳ (giây) |
| `IOT_KAFKA_BOOTSTRAP` (mặc định `redpanda:9092`, dấu `-` nên đặt rỗng được) | `KAFKA_BOOTSTRAP` | rỗng = tắt Kafka | |
| (cố định) | `KAFKA_TOPIC` | `iot.stations.raw` | |
| – (chưa cho đặt từ compose) | `WORKERS` / `HTTP_TIMEOUT_SEC` / `PAGE_SIZE` / `MAX_RETRIES` / `MAX_RPS` / `AUTH_BACKOFF_SEC` / `LOG_LEVEL` | 8 / 20 / 200 / 3 / 10 / 300 / INFO | `config.py:12-19` |

### 1.3 Gọi API đối tác (`api_client.py`)

- **Xác thực:** header cố định `X-Partner-Key` + `Accept: application/json`, tạo một lần trong `httpx.Client` (`api_client.py:51`).
- **Đường đi:** poller → `gateway:8080/iot-partner/...` → nginx `rewrite ^/iot-partner/(.*)$ /v1/open/$1` → `https://iot.ccam.io.vn` (`infra/gateway/nginx.conf:83-101`). Gateway chỉ cho dải `172.16/12`, `192.168/16`, `10/8`, kiểm chứng chỉ TLS của đối tác, `proxy_connect_timeout 5s`, `proxy_read_timeout 30s`. Cổng HTTP mở ra host (8081) **không có** `/iot-partner/` (`nginx.conf:65`).
- **Hai loại gọi:**
  1. `GET /stations?page=<n>&size=200` (trang bắt đầu từ 0, tối đa 200), lặp đến khi `page*size >= total` hoặc trang rỗng (`api_client.py:84-93`). Lấy danh sách `code`.
  2. `GET /stations/{code}` (mã được `quote`) cho **từng trạm**, chạy song song `WORKERS=8` luồng (`main.py:23-34`, `api_client.py:95`).
- **Giới hạn tốc độ phía mình:** `_RateLimiter` chia đều khe thời gian giữa các luồng, tổng `MAX_RPS=10` request/giây (`api_client.py:31-45`).
- **Retry (`_get`, `api_client.py:57-82`):** tối đa `MAX_RETRIES=3` lần.

| Kết quả | Hành vi |
|---|---|
| 200 | trả JSON |
| 401/403 | ném `AuthError`, **không retry** |
| 404 | ném `NotFound` (chỉ ảnh hưởng 1 trạm) |
| 429 | đọc `Retry-After` (số giây, kẹp 1-60; dạng khác hoặc rác = 5 giây), ngủ rồi `continue` **không backoff thêm** |
| 5xx, lỗi mạng (DNS, timeout, TLS, reset) | ghi cảnh báo, ngủ `min(2**lần, 20)` giây (2, 4, 8…) rồi thử lại |
| hết 3 lần | `RuntimeError("GET … thất bại sau 3 lần")` |

Lưu ý: nhánh 429 `continue` sau khi ngủ nhưng vòng `for` vẫn tăng `attempt`, nên 3 lần 429 liên tiếp cũng dừng.

### 1.4 Một chu kỳ (`run_cycle`, `main.py:17-44`; vòng lặp `main.py:47-84`)

```mermaid
sequenceDiagram
  participant M as main loop
  participant A as PartnerApi
  participant K as KafkaSink
  participant R as repository
  M->>M: nếu conn None/closed thì connect
  M->>A: iter_stations() lấy danh sách code
  par 8 luồng, mỗi trạm
    M->>A: get_station(code)
    A-->>M: detail JSON
    M->>K: send(code, detail) không bao giờ ném lỗi
    M->>R: save_station_detail(conn, detail)
  end
  M->>K: flush(5 giây)
  M->>R: write_heartbeat(ok, lỗi, số trạm, cycle_ms)
  M->>M: stop.wait(max(1, 30 - cycle_ms/1000))
```

Chi tiết quan trọng:

1. Thứ tự **Kafka trước, DB sau** cho từng trạm (`main.py:36-41`). Lỗi 1 trạm (404, lỗi mạng sau 3 lần, lỗi ghi DB) chỉ vào danh sách `errors`, không làm hỏng trạm khác.
2. `AuthError` được ném lại từ `fetch` và thoát khỏi `pool.map`; `main` bắt riêng (`main.py:67-70`): ghi `last_error = "AUTH: … (kiểm tra PARTNER_KEY)"`, **chờ `AUTH_BACKOFF_SEC=300` giây** thay vì 30.
3. Lỗi khác ngoài `run_cycle` (kết nối DB, v.v.): `log.exception`, đóng và đặt `conn=None` để chu kỳ sau kết nối lại (`main.py:71-78`).
4. Thời gian ngủ = `max(1, chu_kỳ - thời_gian_đã_dùng)`: chu kỳ là **30 giây từ lúc bắt đầu**, không phải 30 giây sau khi xong. Nếu một chu kỳ dài hơn 30 giây, chu kỳ sau bắt đầu sau đúng 1 giây.
5. **Heartbeat chỉ coi là thành công khi `n_err == 0`** (`main.py:62-63`). Một trạm lỗi liên tục (ví dụ 404) làm `last_success_at` đứng yên dù các trạm khác vẫn vào DB (xem mục 9, rủi ro R1).

### 1.5 Chuẩn hóa JSON (`normalize.py`, hàm thuần, có test `P/poller/tests/test_normalize.py`)

Cấu trúc JSON `/stations/{code}` (xác nhận qua bản tin Redpanda mới nhất): khóa cấp ngoài `station`, `description`, `managing_unit`, `operating_unit`, `commissioned_at`, `latest_measured_at`, `parameters`; `station` có `code, name, station_type, status, environment_type, province_key, admin_unit_key, address, location_name, lat, lng, coordinate_system, location_status, connection_status, last_received_at`; mỗi phần tử `parameters` có `code, name, group, unit, value, measured_at`.

| Hàm | Quy tắc |
|---|---|
| `parse_ts` (`normalize.py:7-11`) | ISO 8601, thay `Z` bằng `+00:00`; rỗng thì `None` |
| `to_float` (`:14-20`) | ép `float`; **NaN, Infinity, chuỗi rác → `None`** (tránh làm hỏng JSON trả về và DB) |
| `station_row` (`:23-37`) | gộp `station{}` với `latest_measured_at`, `managing_unit`, `operating_unit` ở cấp ngoài |
| `measurement_rows` (`:40-52`) | mỗi chỉ số một dòng `(station_code, param_code, measured_at, value)`; **bỏ riêng chỉ số** nếu thiếu `code`, thiếu `measured_at` hoặc `measured_at` rác (không bỏ cả trạm) |
| `parameter_rows` (`:55-58`) | danh mục `(code, name, group, unit)` |

### 1.6 Ghi DB nóng (`repository.save_station_detail`, `repository.py:51-77`)

Kết nối `autocommit=True`, `connect_timeout=10`, `statement_timeout=30000`, `idle_in_transaction_session_timeout=60000` (`repository.py:45-48`). **Mỗi trạm một transaction** gồm:

1. `SELECT connection_status, last_received_at FROM stations WHERE code=…` (lấy trạng thái trước).
2. `UPSERT_STATION`: `INSERT … ON CONFLICT (code) DO UPDATE` mọi cột, `geom = ST_SetSRID(ST_MakePoint(lng, lat), 4326)` (NULL nếu thiếu tọa độ), `updated_at = now()` (`repository.py:9-27`).
3. Nếu `(connection_status, last_received_at)` **khác** trạng thái trước → `INSERT INTO station_status`.
4. `INSERT INTO parameters … ON CONFLICT (code) DO UPDATE` (danh mục chỉ số).
5. `INSERT INTO measurements … SELECT * FROM unnest(...) ON CONFLICT DO NOTHING` (khóa chính `(station_code, param_code, measured_at)`), `inserted = rowcount` (`repository.py:29-33`).
6. `UPSERT_LATEST` vào `latest_measurements`, **chỉ ghi đè khi `EXCLUDED.measured_at > measured_at` hiện có** (`repository.py:36-42`).
7. Nếu `inserted > 0` → `INSERT INTO raw_responses (station_code, body)` (JSON gốc dạng `jsonb`). Tức bản gốc **chỉ lưu khi có số đo mới**.

**Idempotency:** chạy lại/trùng chu kỳ an toàn: `measurements` bỏ qua trùng, `latest_measurements` không lùi, `raw_responses` không thêm khi `inserted=0`. Hàm trả số dòng đo mới (log dạng `chu kỳ: 1 trạm, 7 dòng đo mới, 0 lỗi`).

Quan sát: `station_status` có 18.472 dòng sau ~11 ngày vì `last_received_at` đổi gần như **mọi chu kỳ** (đối tác cập nhật mỗi ~30 giây), nên điều kiện "chỉ ghi khi đổi" thực tế ghi gần như mỗi chu kỳ; retention 365 ngày (`init.sql:108`) → xem R6.

### 1.7 Ghi kép sang Redpanda (`kafka_sink.py`)

- Bật khi `KAFKA_BOOTSTRAP` khác rỗng. Producer: `acks=all`, `enable.idempotence=true`, `compression.type=lz4`, `linger.ms=100`, `message.timeout.ms=30000`, `queue.buffering.max.messages=100000`, `client.id=iot-station-poller` (`kafka_sink.py:28-37`).
- Mỗi trạm mỗi chu kỳ **một bản tin**, khóa = mã trạm (nên một trạm luôn vào một partition, đúng với quan sát). Giá trị là **phong bì cố định** (`kafka_sink.py:53-58`): `{station_code, fetched_at (UTC, mili giây), source: "partner-api", payload: <chuỗi JSON gốc>}`. Phong bì cố định để sink Iceberg tạo bảng có schema ổn định.
- **Khác với DB:** Kafka gửi **mọi lần** lấy được, kể cả khi số đo không đổi (DB chỉ ghi `raw_responses` khi có số đo mới). Vì vậy raw Iceberg có bản ghi trùng nội dung, silver khử trùng (mục 3).
- Lỗi Kafka (thiếu thư viện, hàng đợi đầy, broker chết) **không làm dừng ghi DB**: chỉ tăng `failed` và log (`kafka_sink.py:38-40, 64-67`). Cuối chu kỳ `flush(5s)` trả số bản tin còn kẹt, log `kafka lũy kế: gửi X, lỗi Y, kẹt Z`.
- Hệ quả của ghi kép không có transaction chung: nếu ghi DB lỗi sau khi đã gửi Kafka, Kafka có dữ liệu mà DB nóng không có (và ngược lại khi Kafka lỗi). Đối chiếu bằng mục 8.3.

### 1.8 Xử lý lỗi, cách chạy tay, kiểm tra

| Tình huống | Nhận biết | Ai cảnh báo |
|---|---|---|
| Poller chết/treo | `last_success_at` cũ; luật `poller-down` (mục 5); badge "poller: …" đỏ trên trang :8800 (quá 300 giây, `app.js:51`) | DAG `iot_alerts` |
| Key bị từ chối | log `AUTH: HTTP 401/403`, `last_error` bắt đầu bằng `AUTH:` | `poller-down` sau >300 giây |
| API đối tác chậm/lỗi | log `GET … lỗi mạng` / `HTTP 5xx`, `cycles_failed` tăng | `poller-down` |
| Kafka lỗi | log `Kafka giao lỗi` / `kẹt N` | **không** có cảnh báo riêng (xem R4) |

Chạy tay/kiểm tra:

```bash
docker logs --tail 30 ioc-iot-poller
docker exec ioc-iot-db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "select * from poller_heartbeat"'
curl -s http://127.0.0.1:8800/api/health          # success_age_sec nên < 60
docker compose --profile iot up -d iot-poller      # dựng/khởi động lại (hành động, không phải kiểm tra)
```

Test đơn vị: `P/poller/tests/test_normalize.py` (7 test: `parse_ts`, `station_row`, 7 chỉ số, thiếu thời điểm, tọa độ null, `parameter_rows`, NaN/Inf).

Lỗi thường gặp: `Thiếu PARTNER_KEY` (container thoát ngay); compose không lên vì thiếu `IOT_PARTNER_KEY`/`IOT_DB_*` (dùng `:?` nên báo lỗi rõ); đặt `IOT_KAFKA_BOOTSTRAP=` rỗng thì tắt Kafka mà không báo.

### 1.9 Công cụ khảo sát API (không chạy trong pipeline)

| Script | Việc | Ghi chú |
|---|---|---|
| `src/iot_station/call-partner-api.py` | `GET` dò các đường dẫn phổ biến (`PROBE_PATHS`) hoặc đường dẫn truyền vào; bắt lỗi theo loại (DNS, TLS, timeout, 401/403/404/429); lưu response vào `api-output/`, in schema JSON và trường tọa độ; nghỉ 0,5 giây giữa 2 lần; gặp 429 chờ `Retry-After` | đọc khóa từ `.env` cạnh script (khóa tên `X-Partner-Key`) hoặc biến môi trường; **không phải** `IOT_PARTNER_KEY` của compose |
| `src/iot_station/measure-api-update-frequency-and-rate-limit.py` | (1) thử tham số lọc `/stations?size=…&province_key=…`; (2) burst 30 request liên tiếp tới `/stations/CENVI-LC-DUSTROID-01`, dừng khi gặp mã khác 200; (3) poll N phút, ghi `poll-log.jsonl`, tính khoảng cách `measured_at` và độ trễ nhận | cứng base URL `https://iot.ccam.io.vn/v1/open` và mã trạm; gọi **thẳng** API (không qua gateway), cần khóa trong `.env` của thư mục `src/iot_station/` |

Tôi **không chạy** hai script này khi viết tài liệu (sẽ tiêu hạn mức đối tác). Kết quả đo hạn mức của đối tác: **chưa xác minh** (xem mục 11).

---

## 2. Cơ sở dữ liệu nóng TimescaleDB (`ioc-iot-db`)

Image `timescale/timescaledb-ha:pg16`, `mem_limit 512m`. Volume `iot_pgdata` (ghi chú compose: dùng lại volume của stack cũ `station-pipeline`, `docker-compose.yml:424`). Script khởi tạo chạy **chỉ khi volume trống** (`docker-entrypoint-initdb.d`): `init.sql` rồi `02-create-reader-role.sh` (đọc `READER_PASSWORD` từ môi trường container).

### 2.1 Schema (`P/db/init.sql`)

| Bảng/View | Kiểu | Khóa, cấu hình | Vai trò |
|---|---|---|---|
| `stations` | bảng thường | PK `code`; `geom geometry(Point,4326)` + GiST `stations_geom_idx`; `updated_at` | danh mục + trạng thái hiện tại (`init.sql:5-26`) |
| `parameters` | bảng thường | PK `code`; cột `"group"` | danh mục chỉ số |
| `measurements` | **hypertable** theo `measured_at`, chunk **7 ngày** | PK `(station_code, param_code, measured_at)`; nén `segmentby station_code,param_code`, `orderby measured_at DESC` | số đo (`init.sql:36-43, 104-106`) |
| `raw_responses` | hypertable theo `fetched_at`, chunk 7 ngày | index `(station_code, fetched_at DESC)`; `body jsonb` | JSON gốc, chỉ khi có số đo mới |
| `station_status` | hypertable theo `observed_at`, chunk 30 ngày | – | lịch sử `connection_status`/`last_received_at` |
| `poller_heartbeat` | bảng 1 dòng (`CHECK id=1`) | `last_attempt_at, last_success_at, last_error, cycles_ok, cycles_failed, stations_seen, last_cycle_ms` | nhịp tim poller |
| `latest_measurements` | bảng thường | PK `(station_code, param_code)` | giá trị mới nhất, tránh quét hypertable |
| `v_latest_measurements` | view | join `latest_measurements` với `parameters` | trang viewer dùng |
| `measurements_hourly` | **continuous aggregate** | `time_bucket('1 hour', measured_at)`, `avg/min/max/count` mỗi (trạm, chỉ số, giờ), `WITH NO DATA` | tổng hợp theo giờ (`init.sql:92-101`) |
| `alert_events`, `alert_state` | bảng thường, tạo bởi `iot-db-policy` | xem 2.3 | cảnh báo |

### 2.2 Chính sách lưu giữ (lưu "nóng" 10 ngày)

`init.sql` đặt sẵn: nén `measurements` sau 30 ngày, giữ `raw_responses` 90 ngày, `station_status` 365 ngày, làm mới aggregate mỗi 15 phút với `start_offset 30 ngày`. **Sau đó** service một lần `iot-db-policy` chạy `infra/iot/iot-hot-retention-policy.sql -v days=${IOT_HOT_RETENTION_DAYS:-10}` (idempotent: xóa rồi thêm lại policy) để **ghi đè**:

| Policy | Giá trị đang chạy (đọc từ `timescaledb_information.jobs`) |
|---|---|
| `policy_retention` `measurements` | `drop_after 10 days`, chạy mỗi 1 ngày |
| `policy_retention` `raw_responses` | `drop_after 10 days` |
| `policy_refresh_continuous_aggregate` `measurements_hourly` | `start_offset 9 days` (= days-1), `end_offset 1 hour`, mỗi 15 phút |
| `policy_retention` `station_status` | 365 ngày (từ `init.sql`) |
| `policy_compression` `measurements` | sau 30 ngày (từ `init.sql`) |

Ý nghĩa và hệ quả:

- Lưu **lạnh** dài hạn nằm ở Iceberg (mục 3); DB nóng chỉ giữ cửa sổ gần. Cửa sổ làm mới aggregate phải **nằm trong vùng còn dữ liệu thô** (`iot-hot-retention-policy.sql:13-14`), nếu không Timescale xóa luôn dòng tổng hợp.
- Retention xóa **nguyên chunk 7 ngày** khi chunk đã quá hạn, nên thực tế giữ 10-17 ngày (đang thấy số đo từ 10/12 khi hôm nay 21/12).
- Policy nén 30 ngày **không bao giờ kích hoạt** vì dữ liệu bị xóa ở 10 ngày (R5). `measurements_hourly` không có retention nên giữ lâu hơn số đo thô.
- Aggregate chỉ phục vụ API `/api/series` khi `hours > 72` (mục 4).

### 2.3 Schema cảnh báo và vai trò (`infra/iot/iot-alerts-schema.sql`, `P/db/reader-role.sql`)

| Đối tượng | Chi tiết |
|---|---|
| `alert_events` | `id bigserial PK`, `event_at timestamptz`, `status` ∈ {`FIRING`,`RESOLVED`}, `rule_key`, `title`, `severity` ∈ {`critical`,`warning`}, `station_code` (luật hệ thống dùng `'poller'`), `value`, `threshold`, `description`; index `event_at DESC`. **Chỉ thêm, không sửa** |
| `alert_state` | PK `(rule_key, station_code)`; chỉ chứa cảnh báo **đang FIRING**; RESOLVED thì xóa dòng; có `firing_since`, `updated_at` |
| Role `reader` | `LOGIN`, `default_transaction_read_only = on`, `statement_timeout 15s`, `SELECT` mọi bảng (cả bảng tạo sau, qua `ALTER DEFAULT PRIVILEGES`); dùng cho viewer và DAG đọc |
| Role `alert_writer` | tạo `IF NOT EXISTS`, đặt lại mật khẩu mỗi lần chạy, `statement_timeout 15s`; `SELECT, INSERT` trên `alert_events` (+ sequence), `SELECT, INSERT, UPDATE, DELETE` trên `alert_state`; `reader` được `SELECT` hai bảng này |

`alert_state` **dùng chung** với DAG `connect_watchdog` (luật `connect-task-failed`), vì vậy `iot_alerts` chỉ dọn các `rule_key` của 8 luật IoT (mục 5.3).

### 2.4 Kiểm tra DB nóng

```bash
docker exec ioc-iot-db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "<SQL>"'
```
- Còn dữ liệu mới: `select param_code, max(measured_at) from measurements group by 1;`
- Job nền: `select hypertable_name, proc_name, schedule_interval, config from timescaledb_information.jobs;`
- Dung lượng: `select pg_size_pretty(pg_database_size(current_database()));`
- Chunk: `select chunk_name, range_start, range_end, is_compressed from timescaledb_information.chunks where hypertable_name='measurements';`

Lỗi thường gặp: sửa `init.sql` **không** có tác dụng trên volume cũ (phải áp tay hoặc dựng volume mới); mật khẩu `reader` đổi trong `.env` không tự đổi trong DB.

---

## 3. Đường lạnh: Redpanda → Iceberg → dbt

### 3.1 Redpanda topic `iot.stations.raw`

Tạo tự động khi poller gửi lần đầu: 3 partition, 1 replica. `retention.ms = 604800000` (7 ngày, cấu hình động, không thấy trong repo). Khóa là mã trạm. Quan sát: `LOG-START-OFFSET` partition 1 là 15.570 trong khi bảng raw giữ đủ từ offset 0, nghĩa là Kafka đã xóa bản cũ nhưng Iceberg đã nhận trước đó.

### 3.2 Connector `iceberg-sink-iot-stations-raw` (`infra/cdc/connectors/iceberg-sink-iot-stations-raw.json`)

| Tham số | Giá trị | Ý nghĩa |
|---|---|---|
| `connector.class`, `tasks.max` | `IcebergSinkConnector`, 1 | sink Iceberg chính thức, phiên bản 1.12.0 (theo REST status) |
| `topics` | `iot.stations.raw` | |
| `consumer.override.auto.offset.reset` | `earliest` | connector mới đọc từ đầu topic |
| `key.converter` / `value.converter` | `StringConverter` / `JsonConverter` (`schemas.enable=false`) | giá trị là phong bì JSON phẳng |
| `transforms.kafka` | `KafkaMetadataTransform`, `field_name=_kafka`, `nested=false` | thêm cột `_kafka_topic`, `_kafka_partition`, `_kafka_offset`, `_kafka_timestamp` |
| `iceberg.tables` | `raw.iot__stations_raw` | bảng đích duy nhất (không route theo trường) |
| Catalog | `JdbcCatalog` trên `dwh-postgres/iceberg_catalog`, `warehouse s3://lakehouse/warehouse`, `S3FileIO` tới `seaweedfs:8333`, path-style | khóa/mật khẩu là `${env:…}` (Kafka Connect config provider), **không** nằm trong file |
| `tables.auto-create-enabled`, `evolve-schema-enabled`, `schema-force-optional` | `true` | tự tạo bảng, tự thêm cột, mọi cột nullable |
| auto-create props | `format-version 2`, Parquet, nén `zstd`, `metadata.delete-after-commit=true`, `previous-versions-max 100` | |
| `write.target-file-size-bytes` | 67.108.864 (64 MB) | nhưng commit mỗi 60 giây nên file rất nhỏ (205 file ≈ 3 MB) |
| `iceberg.control.topic` | `control-iceberg-iot` (1 partition) | topic điều phối riêng, **không dùng chung** với sink CDC |
| `iceberg.control.commit.interval-ms` / `timeout-ms` | 60000 / 60000 | **commit mỗi 60 giây** → độ trễ Iceberg ≥ 1 phút, và sinh 1 snapshot/phút |

Trạng thái lúc viết: connector `RUNNING`, task 0 `RUNNING`.

Bảng raw (`describe`): `station_code varchar`, `fetched_at varchar` (ISO-8601 UTC), `source varchar`, `payload varchar` (chuỗi JSON gốc), `_kafka_topic varchar`, `_kafka_partition bigint`, `_kafka_offset bigint`, `_kafka_timestamp bigint`. **Append-only**, mỗi lần poller lấy trạm là 1 dòng (không khử trùng ở raw).

**Đăng ký connector:** chưa có script riêng cho connector IoT (`docs/guides/trien-khai-sang-may-khac.md:26`). Cách làm tương tự `scripts/tools/setup-cdc-ioc-laocai.sh:36`: `PUT /connectors/<tên>/config` với nội dung file JSON (cần biến `env` cho Connect). Máy hiện tại đã đăng ký sẵn.

**Idempotency/chống mất dữ liệu:** Connect commit offset + dữ liệu theo giao thức control topic của sink Iceberg; nếu sink dừng, dữ liệu vẫn nằm ở Redpanda tối đa 7 ngày rồi mất. Đối chiếu số bản tin ↔ số dòng raw bằng mục 8.3.

**Bảo trì:** DAG `iceberg_maintenance` (03:30 giờ VN) chạy macro `iceberg_maintenance` cho mọi bảng thuộc schema `raw`, `silver`, `dwh`, `dq`, `gov`, `mart_*`, `audit_*`: `optimize` (gom file nhỏ), `expire_snapshots` (giữ `ICEBERG_RETENTION`, mặc định 7 ngày), `remove_orphan_files` (`src/dbt_lakehouse/macros/governance/iceberg-maintenance.sql:9-26`). Bảng `raw.iot__stations_raw` nằm trong phạm vi này.

### 3.3 Mô hình dbt đi sau (`src/dbt_lakehouse/`)

Mặc định mọi model là `table` + `on_table_exists: replace` (`dbt_project.yml:37-39`): **dựng lại toàn bộ** mỗi lần chạy, không tăng dần.

```mermaid
flowchart LR
  S["source('iot','iot__stations_raw')<br/>models/raw/iot/_sources_iot.yml"] --> A["silver.stg_iot_measurements"]
  A --> B["dwh.fct_iot_measurements"]
  B --> C["mart_moi_truong.theo_gio"]
  B --> D["mart_moi_truong.gia_tri_moi_nhat"]
```

**Không có model raw cho IoT**: bảng raw do Connect ghi, dbt chỉ khai báo `source` (`_sources_iot.yml`). Vì vậy `core_silver_dwh` không phải đợi một `ingest_raw_*` riêng cho IoT.

#### `silver.stg_iot_measurements` (`models/silver/iot/stg_iot_measurements.sql`)

Mục đích: tách số đo từ JSON gốc, khử trùng.

| Bước | Logic |
|---|---|
| `src` | đọc raw, `from_iso8601_timestamp(fetched_at)`, `json_parse(payload)`, bỏ `payload is null` |
| `params` | `cross join unnest(cast(json_extract(j,'$.parameters') as array(json)))` → mỗi chỉ số một dòng |
| `parsed` | `ma_tram` = `$.station.code` (rơi về `station_code`), `ten_tram`, `loai_moi_truong` (`environment_type`), `ma_don_vi_hanh_chinh` (`admin_unit_key`), `vi_do`/`kinh_do` (`try_cast … as double`), `trang_thai_ket_noi`, `ma_chi_so`, `ten_chi_so`, `nhom_chi_so`, `don_vi`, `gia_tri` (`try_cast … double`), `thoi_diem_do` (`try(from_iso8601_timestamp(measured_at))`), `thoi_diem_lay` |
| `ranked` | bỏ dòng thiếu `ma_chi_so`/`thoi_diem_do`; `row_number() over (partition by ma_tram, ma_chi_so, thoi_diem_do order by thoi_diem_lay desc, _kafka_offset desc)` |
| kết quả | giữ `rn = 1`: **bản lấy mới nhất** cho mỗi (trạm, chỉ số, thời điểm đo) |

Hạt: `(ma_tram, ma_chi_so, thoi_diem_do)`. Test (`_schema_iot.yml`): `not_null` cho `ma_tram`, `ma_chi_so`, `thoi_diem_do`. Test kỹ hơn (unique tổ hợp, freshness, accepted_range) ghi chú là **hoãn**.

#### `dwh.fct_iot_measurements` (`models/dwh/fct_iot_measurements.sql`)

Thêm hai cột thời gian: `gio = date_trunc('hour', thoi_diem_do at time zone 'UTC')` (khớp `time_bucket` TimescaleDB để đối chiếu) và `ngay = ` ngày giờ VN. Cột: `ma_tram, ma_chi_so, thoi_diem_do, gio, ngay, gia_tri, ten_tram, loai_moi_truong, ma_don_vi_hanh_chinh, vi_do, kinh_do, ten_chi_so, nhom_chi_so, don_vi, thoi_diem_lay`. Test `not_null` cho `ma_tram`, `gio`.

#### `mart_moi_truong.theo_gio` (`models/mart/moi_truong/mart_moi_truong__theo_gio.sql`)

Nhóm theo `(ma_tram, ma_chi_so, gio)`: `gia_tri_tb` (avg), `gia_tri_min`, `gia_tri_max`, `so_lan_do` (count), `gio_utc`, `gio_vn` (giờ VN, `timestamp(6)`), kèm `ten_tram`, `ten_chi_so`, `don_vi` (`max()`).

#### `mart_moi_truong.gia_tri_moi_nhat` (`…__gia_tri_moi_nhat.sql`)

`row_number() over (partition by ma_tram, ma_chi_so order by thoi_diem_do desc) = 1`. Cột: định danh trạm (kể cả `vi_do`, `kinh_do`), `ma_chi_so`, `ten_chi_so`, `nhom_chi_so`, `don_vi`, `gia_tri`, `thoi_diem_do_vn`, `so_phut_tu_lan_do = date_diff('minute', thoi_diem_do, current_timestamp)`.

**Lưu ý:** `so_phut_tu_lan_do` được tính **lúc dựng bảng**, không phải lúc xem. Lúc kiểm tra, mart cho giá trị 17 phút dù DB nóng mới hơn nhiều giờ, vì mart chỉ dựng khi pipeline chạy (xem 3.4).

#### Test đối chiếu mart (tag `dq_consistency`)

- `assert_mart_moi_truong__gia_tri_moi_nhat_khop_nguon.sql`: số dòng mart = số tổ hợp riêng biệt `(ma_tram, ma_chi_so)` của fct, và khác 0.
- `assert_mart_moi_truong__theo_gio_khop_nguon.sql`: tổng `so_lan_do` = số dòng fct, và khác 0.

### 3.4 Khi nào dbt chạy

| DAG | Lịch/kích hoạt | Mô hình IoT |
|---|---|---|
| `ingest_raw_*` | `0 2 * * *` giờ VN (`LAKEHOUSE_CRON`) | không có raw IoT |
| `core_silver_dwh` | Asset: chạy khi **mọi** nhóm `ingest_raw_*` đã phát Asset kể từ lần trước (`lakehouse_core.py:19-22`) | `stg_iot_measurements`, `fct_iot_measurements` (mọi model dưới `models/silver/`, `models/dwh/`: `lakehouse_dag_groups.py:44-45`) |
| `mart_moi_truong` | Asset `lakehouse/core_silver_dwh` | 2 mart, theo Write-Audit-Publish: `ghi_va_kiem_tra` (`dbt build --vars '{wap: true}'` ghi vào `audit_<schema>` rồi chạy test) → `cong_bo_mart` (`publish_marts`); test lỗi thì mart đang phục vụ giữ bản cũ (`lakehouse_mart.py:19-37`) |

Hệ quả: dữ liệu IoT tới mart có độ trễ tới **một ngày** (nhịp đêm), dù DB nóng/trang :8800 gần thời gian thực. Mỗi lần dựng lại silver quét **toàn bộ** raw (không incremental); với 1 trạm (22.860 dòng × ~1,6 KB) nhẹ, nhưng tăng tuyến tính theo số trạm và thời gian (R8).

Chạy tay chuỗi IoT: kích hoạt `core_silver_dwh` hoặc `mart_moi_truong` từ Airflow (`docker exec ioc-airflow airflow dags trigger mart_moi_truong`, lưu ý mart đọc silver/dwh hiện có). Kiểm tra:

```sql
-- Trino (qua lake.q): 
select count(*), count(distinct (ma_tram, ma_chi_so, thoi_diem_do)), max(thoi_diem_do) from iceberg.silver.stg_iot_measurements;
select * from iceberg.mart_moi_truong.gia_tri_moi_nhat;
```
Lệnh mẫu chạy Trino: `docker exec -i -w /opt/loader ioc-airflow /opt/venv/bin/python -` với `import lakehouse_writer as lake; cur = lake.connect().cursor(); lake.q(cur, "…")`.

---

## 4. Viewer và trang HTML :8800 (`ioc-iot-viewer`)

Mã: `P/viewer/` (`app.py` 105 dòng, `cameras_api.py` 92 dòng, `static/`). Image `python:3.11-slim`, `fastapi 0.115.6`, `uvicorn 0.34.0`, user `viewer`, cổng 8000 trong container. Đọc DB bằng role `reader` (`DATABASE_URL` trong compose), **mỗi request mở một kết nối mới** (`app.py:20-23`, không pool).

### 4.1 Biến môi trường

| Biến | Mặc định | Dùng ở |
|---|---|---|
| `DATABASE_URL` | bắt buộc | `app.py:13` |
| `STALE_SEC` | 900 | `app.py:14`: quá ngưỡng không có số đo mới = "cũ" |
| `MEDIAMTX_API_URL` | `http://mediamtx:9997` (compose đặt cùng giá trị) | `cameras_api.py:15` |
| `MEDIAMTX_HLS_URL` | `http://mediamtx:8888` | `cameras_api.py:16` (cho `?probe=1`) |

### 4.2 Các endpoint

| Endpoint | Nguồn dữ liệu | Hành vi |
|---|---|---|
| `GET /api/health` | `poller_heartbeat` | trả `last_attempt_at, last_success_at, last_error, cycles_ok, cycles_failed, stations_seen, last_cycle_ms, success_age_sec` (giây từ `last_success_at`), `stale_sec` (`app.py:26-34`) |
| `GET /api/stations` | `stations` + `v_latest_measurements` | mỗi trạm kèm `params[]` (giá trị mới nhất), `data_age_sec`, `stale = (age is null hoặc > STALE_SEC)` (`app.py:37-54`) |
| `GET /api/stations/{code}` | gọi lại `stations()` rồi lọc | 404 nếu không có (`app.py:72-77`) |
| `GET /api/series?station=&param=&hours=` | `hours` 1-2160 (mặc định 24) | **≤ 72 giờ** đọc `measurements` (điểm thô); **> 72 giờ** đọc `measurements_hourly` (`avg_value`), trả `[{t, v}]` (`app.py:57-69`) |
| `GET /api/alerts?hours=&severity=&limit=` | `alert_state` + `alert_events` (left join `stations` lấy tên) | `hours` 1-2160 (mặc định 24), `severity` ∈ {critical, warning} (regex), `limit` 1-1000 (mặc định 200). Trả `available`, `counts {firing, critical, warning}`, `firing[]` (nghiêm trọng trước, rồi mới nhất trước), `history[]` (mới trước). Bảng chưa có (`UndefinedTable`) → `available:false` (`app.py:80-102`) |
| `GET /api/cameras[?probe=1]` | `static/cameras.json` + API MediaMTX | xem mục 7.3 |
| `GET /` và tĩnh | `StaticFiles(directory="static", html=True)` | trang `index.html` |

Giờ trong JSON là UTC (ISO-8601); trình duyệt đổi sang `Asia/Ho_Chi_Minh` (`app.js:4`).

### 4.3 Trang HTML (`static/index.html`, `app.js`, `alerts.js`, `camera.js`)

Thư viện đóng gói sẵn trong `static/libs/` (Leaflet, Chart.js, hls.js), nên không cần CDN. **Ngoại lệ:** nền bản đồ lấy từ máy chủ ô công cộng `tile.openstreetmap.org` nên cần Internet (`app.js:18-19`).

| Khối | Mã | Hành vi |
|---|---|---|
| Tiêu đề: huy hiệu cảnh báo và poller | `app.js:45-62`, `alerts.js` | huy hiệu poller: xanh nếu `success_age_sec ≤ 300` và không lỗi, vàng nếu có `last_error`, đỏ nếu quá 300 giây hoặc `null`; `title` hiện `last_error` |
| Bản đồ Leaflet | `app.js:14-35, 64-78` | mặc định cả Việt Nam (tâm 16,0 / 106,3, zoom 6; zoom 5-18; giới hạn khung 2-29°N, 94-121°E); marker tròn theo trạng thái: `ok` (ONLINE và không cũ), `warn` (ONLINE nhưng `stale`), `bad` (không ONLINE); nút "VN" và "Trạm" |
| Bảng trạng thái trạm + heartbeat | `app.js:80-87` | nhấp hàng chọn trạm |
| Cảnh báo đang bật + lịch sử | `alerts.js` | banner, danh sách, bộ lọc 6 giờ/24 giờ/7 ngày/30 ngày và mức độ; **vòng viền đứt** quanh trạm đang có cảnh báo (đỏ nếu có `critical`); làm mới 30 giây |
| Giá trị mới nhất | `app.js:89-94` | bảng mọi chỉ số mọi trạm |
| Biểu đồ chuỗi thời gian | `app.js:107-118` | Chart.js; chọn trạm, chỉ số (mặc định PM2.5), 1 giờ/24 giờ/7 ngày; có `chartSeq` để bỏ kết quả muộn |
| Camera trực tiếp | `camera.js` | mục 7 |

Cả trang làm mới mỗi **15 giây** (`REFRESH_MS`, `app.js:3`). Dữ liệu đối tác coi là không tin cậy: mọi chuỗi qua hàm `esc()` trước khi đưa vào HTML (`app.js:6-7`).

### 4.4 Kiểm tra, lỗi thường gặp

```bash
curl -s http://127.0.0.1:8800/api/health
curl -s "http://127.0.0.1:8800/api/alerts?hours=24&severity=critical"
curl -s http://127.0.0.1:8800/api/stations | head -c 600
```
- Banner "Chưa có bảng cảnh báo…" nghĩa là `alert_events/alert_state` chưa có → chạy lại `iot-db-policy` (`docker compose --profile iot up iot-db-policy`).
- Badge "mất kết nối viewer": viewer hoặc DB chết.
- Trang trống bản đồ: máy không ra được `tile.openstreetmap.org`.
- Thêm trạm mới vào `/api/stations` là tự động (không có danh sách cứng); không có cơ chế **xóa** trạm khỏi `stations` (R7).

---

## 5. DAG `iot_alerts` và 8 luật cảnh báo

Mã: `D/iot_alerts.py` (77 dòng), `D/iot_alert_rules.py` (107 dòng). Chuyển nguyên văn 8 alert Grafana (Grafana đã gỡ 01/12/2026, ADR-003, `docker-compose.yml:506`).

### 5.1 Tham số DAG

| Mục | Giá trị |
|---|---|
| `dag_id`, lịch | `iot_alerts`, `*/5 * * * *` (múi giờ Airflow `Asia/Ho_Chi_Minh`) |
| `catchup`, `max_active_runs`, `retries` | `False`, 1, 0 (`iot_alerts.py:75-76`) |
| Task | một `PythonOperator` `check_alerts` |
| Biến môi trường (container `ioc-airflow`, `docker-compose.yml:297-300`) | `IOT_DATABASE_URL` (role `reader`, đọc luật, `readonly`, `statement_timeout 20000` ms), `IOT_ALERTS_WRITE_URL` (role `alert_writer`), `ALERT_WEBHOOK_URL` (tùy chọn; **đang rỗng** lúc kiểm) |
| Airflow Variable | `iot_alerts_state` (JSON; hiện là `{}`: không có vi phạm) |
| Phụ thuộc | profile `iot` phải chạy (cùng mạng compose với `iot-db`) |

### 5.2 Tám luật

Mỗi luật có: `key`, `title`, `severity`, `for_sec` (phải vi phạm **liên tục** ít nhất ngần này giây), `sql` trả về `(station, value)`, `threshold` (vi phạm khi `value > threshold`). Ngưỡng và SQL giữ nguyên bản Grafana (`iot_alert_rules.py:1-5`).

| # | `key` | Mức | `for_sec` | Ngưỡng | Ý nghĩa của `value` |
|---|---|---|---|---|---|
| 1 | `station-lost` | critical | 300 | `> 0` | 2 = trạm không ONLINE; 1 = ONLINE nhưng quá 15 phút không có số đo mới; 0 = tốt |
| 2 | `poller-down` | critical | 0 | `> 300` | số giây từ `last_success_at` (999999 nếu chưa có) |
| 3 | `pm25-spike` | warning | 0 | `> 30` µg/m³ | mức tăng PM2.5 nếu ≥ 1,5 lần so với 10-60 phút trước |
| 4 | `pm10-spike` | warning | 0 | `> 50` µg/m³ | như trên cho PM10 |
| 5 | `temperature-swing` | warning | 0 | `> 5` °C | `abs(hiện tại − trước)` |
| 6 | `humidity-swing` | warning | 0 | `> 25` %RH | như trên |
| 7 | `pressure-swing` | warning | 0 | `> 3` hPa | như trên |
| 8 | `pm25-high` | warning | 300 | `> 100` µg/m³ | PM2.5 hiện tại; ngưỡng tạm "chờ chốt tiêu chuẩn" |

SQL thật (`iot_alert_rules.py`):

**1. `station-lost`** (`:39-42`)
```sql
SELECT code AS station, CASE WHEN connection_status<>'ONLINE' THEN 2
  WHEN latest_measured_at IS NULL OR now()-latest_measured_at>interval '15 minutes' THEN 1 ELSE 0 END AS value FROM stations
```
Mô tả cảnh báo: "Trạm OFFLINE (2) hoặc ONLINE nhưng quá 15 phút không có số đo mới (1)".

**2. `poller-down`** (`:43-45`; ghi chú: Grafana `for=2m` nhỏ hơn chu kỳ 5 phút nên báo ngay)
```sql
SELECT 'poller' AS station, COALESCE(EXTRACT(EPOCH FROM now()-last_success_at),999999) AS value FROM poller_heartbeat
```

**3-7. Năm luật "biến động"** sinh từ hàm `_swing(param, …, threshold, kind)` (`:17-28, 46-52`), cùng một khung SQL:
```sql
WITH cur AS (SELECT station_code, value, measured_at FROM latest_measurements
  WHERE param_code='<PARAM>' AND value IS NOT NULL AND measured_at > now() - interval '30 minutes')
SELECT c.station_code AS station, <EXPR> AS value
FROM cur c JOIN LATERAL (SELECT m.value FROM measurements m
  WHERE m.station_code=c.station_code AND m.param_code='<PARAM>' AND m.value IS NOT NULL
    AND m.measured_at <= c.measured_at - interval '10 minutes' AND m.measured_at > c.measured_at - interval '60 minutes'
  ORDER BY m.measured_at DESC LIMIT 1) pv ON true
```
`<EXPR>` với `kind='spike'` (PM2.5, PM10): `CASE WHEN c.value >= 1.5*pv.value THEN c.value - pv.value ELSE 0 END`; với `kind='abs'` (nhiệt độ, độ ẩm, áp suất): `abs(c.value - pv.value)`. Tham số: `PM2.5`/30, `PM10`/50, `TEMPERATURE`/5, `HUMIDITY`/25, `PRESSURE`/3. So sánh với **số đo gần nhất cách ít nhất 10 phút và không quá 60 phút trước** số đo hiện tại. Chỉ xét trạm có số đo trong 30 phút gần nhất.

**8. `pm25-high`** (`:53-56`)
```sql
SELECT station_code AS station, value FROM latest_measurements
WHERE param_code='PM2.5' AND value IS NOT NULL AND measured_at > now() - interval '30 minutes'
```

### 5.3 Máy trạng thái `evaluate()` (`iot_alert_rules.py:59-88`) và `persist()` (`iot_alerts.py:33-55`)

Hàm thuần, tách khỏi Airflow để dễ kiểm thử. Trạng thái: dict `"<rule>|<station>"` → `{first_seen, firing, value}`.

```mermaid
stateDiagram-v2
  [*] --> OK
  OK --> PENDING: value > threshold lần đầu (ghi first_seen)
  PENDING --> FIRING: held >= for_sec - 60 giây (phát sự kiện FIRING)
  PENDING --> OK: hết vi phạm (xóa trạng thái, không sự kiện)
  FIRING --> FIRING: vẫn vi phạm (im lặng, chỉ cập nhật value)
  FIRING --> OK: hết vi phạm (phát RESOLVED, xóa trạng thái)
```

Quy tắc chi tiết:

1. Với mỗi luật: chạy SQL; lỗi (kết nối, timeout 20 giây…) → thêm vào `errors`, **giữ nguyên trạng thái** của luật đó (không báo RESOLVED giả), các luật khác vẫn chạy.
2. `bad = {station: value | value > threshold}` (bỏ `None`).
3. Vi phạm lần đầu: tạo `first_seen = now`, `firing=false`. `held = now − first_seen`. Khi `held ≥ for_sec − TOLERANCE_SEC (60)` và chưa firing → đặt `firing=true`, phát **FIRING**. Hệ quả với chu kỳ 5 phút: luật `for_sec=0` báo ngay ở lần chạy đầu thấy vi phạm; luật `for_sec=300` báo ở **lần chạy thứ hai** liên tiếp (held = 300 ≥ 240).
4. Đang FIRING mà vẫn vi phạm: im lặng (chống lặp), chỉ cập nhật `value`.
5. Khóa của luật không còn trong `bad`: nếu đã `firing` → phát **RESOLVED** (giá trị lần cuối), luôn xóa khóa.
6. Giá trị `value`/`first_seen` ghi vào trạng thái **mới** `new`; `state` cũ không bị sửa.

Quy trình `check_alerts` (`iot_alerts.py:58-72`):

| Bước | Việc | Nếu lỗi |
|---|---|---|
| 1 | đọc `Variable iot_alerts_state` (JSON hỏng → `{}`) | – |
| 2 | `evaluate(RULES, _run_sql, state, now)` | lỗi từng luật nằm trong `errors` |
| 3 | `persist(events, new, now)`: một giao dịch bằng `alert_writer` | **task lỗi trước** khi báo và trước khi lưu Variable → lần chạy sau tính lại, không mất sự kiện |
| 4 | `notify(events)` | lỗi webhook chỉ ghi log |
| 5 | log `IOT_ALERT_QUERY_ERROR` cho từng luật lỗi | – |
| 6 | `Variable.set(iot_alerts_state, new)` | – |
| 7 | nếu **cả 8 luật** lỗi → `RuntimeError` (task failed) | `retries=0` |

`persist` (`iot_alerts.py:33-55`): `INSERT` mỗi sự kiện vào `alert_events` (mô tả lấy từ `RULES[…]["desc"]`); `DELETE FROM alert_state WHERE rule_key = ANY(<8 luật>) AND (rule_key||'|'||station_code) <> ALL(<danh sách đang firing>)` (chỉ dọn dòng của 8 luật IoT, vì `connect-task-failed` dùng chung bảng); rồi `UPSERT` từng dòng đang firing với `firing_since` = thời điểm sự kiện FIRING vừa phát, hoặc `first_seen` nếu FIRING đã có từ trước.

### 5.4 Ba đường báo

| Đường | Cách | Ghi chú |
|---|---|---|
| **DB** | `alert_events` (nhật ký) + `alert_state` (đang bật) | hiển thị ở `/api/alerts` và trang :8800; trang `trang_thai_he_thong` cũng đọc `alert_state` (`trang_thai_he_thong_collect.py:80-92`) |
| **Log** | `log.warning("IOT_ALERT %s", json)` mỗi sự kiện | tìm trong log task Airflow: `grep IOT_ALERT` |
| **Webhook** | `POST` JSON tới `ALERT_WEBHOOK_URL` nếu đặt, timeout 10 giây | nội dung = sự kiện: `status, rule, title, severity, station, value, threshold, description, at`; hiện **chưa cấu hình** |

### 5.5 Chạy tay, kiểm tra

```bash
docker exec ioc-airflow airflow dags trigger iot_alerts
docker exec ioc-airflow airflow dags list-runs iot_alerts | head
docker exec ioc-airflow airflow variables get iot_alerts_state          # {} khi mọi thứ ổn
curl -s "http://127.0.0.1:8800/api/alerts?hours=6"
```
Log thành công mẫu: `iot_alerts: 8 luật, 0 đang vi phạm, 0 sự kiện mới, 0 lỗi truy vấn`.

Quan sát lịch sử: `pressure-swing` đã bật/tắt 129 lần (ngưỡng 3 hPa trong 10-60 phút dễ vượt); `station-lost` có 1 sự kiện RESOLVED nhưng 0 FIRING trong bảng (chưa rõ nguyên nhân, mục 11).

### 5.6 Lỗi thường gặp

- `UndefinedTable alert_events`: chưa chạy `iot-db-policy`.
- `password authentication failed` ở `IOT_ALERTS_WRITE_URL`: `IOT_ALERT_WRITER_PASSWORD` trong `.env` khác mật khẩu role (service `iot-db-policy` đặt lại mật khẩu mỗi lần chạy; chạy lại để đồng bộ).
- Mọi luật lỗi: `iot-db` không chạy hoặc `IOT_DATABASE_URL` sai (`RuntimeError … kiểm tra iot-db`).
- Cảnh báo "kẹt" FIRING vĩnh viễn: Variable bị xóa/sửa tay làm lệch `alert_state`; xóa dòng tương ứng ở cả hai nơi.

---

## 6. Dòng thời gian một sự cố (ví dụ `station-lost`)

| T | Sự kiện |
|---|---|
| 00:00 | trạm ngừng gửi; `latest_measured_at` đứng yên |
| 00:15 | `now − latest_measured_at > 15 phút`: `value = 1` |
| 00:15-00:20 | lần chạy `iot_alerts` đầu thấy vi phạm: ghi `first_seen` (chưa báo vì `for_sec=300`) |
| +5 phút | lần chạy thứ hai: `held = 300 ≥ 240` → **FIRING** (DB, log, webhook nếu có) |
| sau đó | im lặng, `alert_state.value/updated_at` cập nhật mỗi 5 phút |
| trạm gửi lại | lần chạy kế: khóa biến mất khỏi `bad` → **RESOLVED**, xóa dòng `alert_state` |

Tổng độ trễ báo ≈ 15 phút (ngưỡng dữ liệu cũ) + 5-10 phút (chu kỳ DAG và `for`).

---

## 7. Camera: MediaMTX và trang xem

### 7.1 Cấu hình MediaMTX (`infra/mediamtx/mediamtx.yml`, image `bluenviron/mediamtx:1.21.4`)

| Khóa | Giá trị | Ý nghĩa |
|---|---|---|
| `rtmp`, `srt` | `no` | tắt |
| `api`, `apiAddress` | `yes`, `:9997` | API quản trị |
| `hls`, `hlsAddress`, `hlsAllowOrigins` | `yes`, `:8888`, `http://127.0.0.1:8800` và `http://localhost:8800` | CORS chỉ cho trang viewer chạy ở localhost |
| `webrtc`, `webrtcAddress`, `webrtcLocalUDPAddress`, `webrtcAdditionalHosts` | `yes`, `:8889`, `:8189`, `127.0.0.1` | WebRTC bật nhưng **trang IoT chỉ dùng HLS** (`camera.js:43`) |
| `authInternalUsers` | `any` được `read` (xem, không cần mật khẩu); `api` + `metrics` chỉ từ `127.0.0.1`, `::1`, `172.16.0.0/12` | không ai được publish |
| `readTimeout` | `20s` | chờ phản hồi RTSP (mặc định 10 giây hay hết hạn qua WAN) |
| `pathDefaults.rtspTransport` | `tcp` | không dùng UDP |
| `pathDefaults.sourceOnDemand` | `yes` | chỉ kéo luồng khi có người xem |
| `sourceOnDemandStartTimeout` / `CloseAfter` | `30s` / `20s` | chờ keyframe H.265 2560x1440; ngắt sau 20 giây không ai xem |

**Không ghi hình**, không lưu video ở đâu (không qua Kafka, không vào lakehouse).

### 7.2 Khai báo 9 camera

Tên path ↔ cách khai báo (`docker-compose.yml:64-83`, `static/cameras.json`):

| Path | Tên hiển thị | Khu | Nguồn RTSP khai báo ở |
|---|---|---|---|
| `kt1`…`kt4` | Chợ Kim Tân 1-4 | Lào Cai | biến `MTX_PATHS_KT<n>_SOURCE` trong compose = `rtsp://${CAM_LAOCAI_USER}:${CAM_LAOCAI_PASS_URLENC}@${CAM_KT<n>_RTSP_HOSTPORT}` |
| `cl1`, `cl2` | Cốc Lếu 1-2 | Lào Cai | `MTX_PATHS_CL<n>_SOURCE`, host:cổng ở `CAM_CL<n>_RTSP_HOSTPORT` |
| `ty1`…`ty3` | Trấn Yên 1-3 | Trấn Yên | **không có** trong compose (xem 7.4) |

Cơ chế: MediaMTX nhận biến `MTX_PATHS_<TÊN>_SOURCE` làm ghi đè cấu hình và tự tạo path `<tên>`. Mật khẩu **chỉ** nằm trong `.env` (biến `CAM_LAOCAI_USER`, `CAM_LAOCAI_PASS_URLENC` (đã URL-encode), `CAM_*_RTSP_HOSTPORT`, và `CAM_TRANYEN_USER`, `CAM_TRANYEN_PASS_URLENC` cho Trấn Yên). Thêm camera = thêm một dòng `MTX_PATHS_…` vào compose + một phần tử vào `static/cameras.json` (viewer build vào image, nên cần dựng lại `iot-viewer`).

Trạng thái đang chạy (API MediaMTX): 6 path `kt1-4`, `cl1-2` tồn tại, `ready=false`, 0 reader (đúng với on-demand khi không ai xem). `/api/cameras` trả `idle` cho 6 camera Lào Cai và `offline`, ghi chú "chưa khai báo path" cho `ty1-3`. Tôi **không** gọi `?probe=1` (sẽ kéo thật 6 luồng, xem R9).

### 7.3 Viewer nhúng HLS thế nào (`cameras_api.py`, `camera.js`)

`GET /api/cameras` (`cameras_api.py:70-92`) đọc `cameras.json`, hỏi `GET {MTX_API}/v3/paths/list?itemsPerPage=200` (cache 5 giây), rồi gán trạng thái theo thứ tự:

| Điều kiện | `status` |
|---|---|
| phần tử có khóa `pending` | `pending` (hiện "CHỜ IP"; nút bị khóa) |
| không gọi được API MediaMTX | `unknown` ("không gọi được MediaMTX") |
| path không có trong MediaMTX | `offline` ("chưa khai báo path") |
| `info.ready` = true | `online` (kèm codec, độ phân giải từ `tracks2`) |
| `?probe=1` và kéo thử thất bại | `offline` ("không kéo được luồng") |
| còn lại | `idle` (sẵn sàng, chưa ai xem) |

`?probe=1` (`_run_probe`, `:44-59`): với mọi path không `pending`, gọi `GET {MTX_HLS}/<path>/index.m3u8` (timeout 20 giây) bằng **6 luồng song song**, `200` = kéo được; kết quả cache 30 giây.

Trình phát (`camera.js`): dựng URL `http(s)://<hostname trang>:8888/<path>/index.m3u8` (`camera.js:14, 43`), tức **trình duyệt kết nối thẳng cổng 8888 của MediaMTX** (bind `127.0.0.1`), không qua `/video/` của gateway. Dùng `hls.js` (`lowLatencyMode`) khi MSE hỗ trợ H.265, hoặc HLS gốc (Safari); nếu không hỗ trợ H.265 thì hiện thông báo thay vì hình đen (`camera.js:18-41`). Danh sách làm mới mỗi 15 giây; nút Toàn màn hình, Bật tiếng, Tải lại, **Kiểm tra kết nối** (gọi `probe=1`). Codec thực tế: H.265 2560x1440, ~25 fps, 1,5-1,9 Mbps (kt1 có thêm âm thanh G.711) theo `camera-connection-troubleshooting.md:19`.

Gateway có `location /video/` (HLS, mật khẩu cơ bản, 60 yêu cầu/giây/IP, chỉ GET/HEAD/OPTIONS, `infra/gateway/public-routes.conf:19-36`) để xem từ xa, nhưng trang viewer **chưa dùng** đường này (xem R10).

### 7.4 Camera Trấn Yên (IP đổi) và `refresh-tranyen-camera-ips.py`

Ba camera Trấn Yên là camera Uniview qua dịch vụ EZCloud, **IP công cộng đổi**. Script `scripts/tools/refresh-tranyen-camera-ips.py`:

1. Với mỗi `ty1..ty3` (slug `cmctranyen1..3`): `GET http://en.ezcloud.uniview.com/<slug>` **không theo redirect**, đọc header `Location` dạng `http://<IP>:88`, lấy `<IP>`.
2. Hỏi API MediaMTX `GET /v3/config/paths/get/<ty>`: nếu `source` đã chứa `@<IP>:<cổng>` → in "IP không đổi", bỏ qua.
3. Khác hoặc chưa có → `PATCH /v3/config/paths/patch/<ty>` hoặc `POST /v3/config/paths/add/<ty>` với `source = rtsp://<user>:<mật khẩu>@<IP>:1558/media/video1` (mật khẩu từ `CAM_TRANYEN_USER`, `CAM_TRANYEN_PASS_URLENC` trong `.env`, không in ra).
4. Cờ: `--api` (mặc định `http://127.0.0.1:9997`), `--port` (1558), `--dry-run`. Mã thoát khác 0 nếu không lấy được IP hoặc lỗi gọi API.

**Path tạo bằng API không bền qua restart MediaMTX** (ghi trong docstring script). MediaMTX khởi động lúc 01:54 hôm nay và hiện chưa có `ty*` ⇒ Trấn Yên đang **offline**. Không có lịch tự chạy: crontab của người dùng chỉ có công việc OpenMetadata; tài liệu `docs/architecture/ha-tang-hien-tai.md:109` ghi là lệnh chạy tay. Việc còn mở: tự động hóa (cron/DAG) hoặc đưa vào compose khi có IP cố định. Phần "Trấn Yên chưa có IP, chưa khai báo path" trong chú thích compose (`docker-compose.yml:67-69`) và `camera-connection-troubleshooting.md:31` đã lạc hậu so với script này.

### 7.5 Script kiểm tra từng camera và tài liệu sự cố

- `scripts/tools/test-camera-rtsp.py`: kiểm **tuần tự**, mỗi camera 4 bước (DNS, TCP, RTSP `OPTIONS` không cần mật khẩu, `DESCRIBE` có xác thực Digest/Basic lấy codec trong SDP), không in mật khẩu; tùy chọn `--only kt1,cl1`, `--gap`, `--timeout`, `--path`. Chỉ nhóm 6 camera Lào Cai (`CAMERAS`). Bảng kết luận (`DNS_LỖI`, `CỔNG_ĐÓNG/BỊ_CHẶN`, `TCP_MỞ_NHƯNG_RTSP_IM`, `SAI_TÀI_KHOẢN/MẬT_KHẨU`, `SAI_ĐƯỜNG_DẪN_LUỒNG`, `OK_KÉO_ĐƯỢC`) ở `docs/guides/camera-connection-troubleshooting.md:91-100`.
- `docs/guides/camera-connection-troubleshooting.md`: hiện trạng ngày 02/12/2026: từ mạng CMC (IP máy chủ) TCP nối được nhưng RTSP `OPTIONS` im lặng, từ mạng 4G kéo đủ 6 camera, nên nghi chặn/anti-flood theo IP nguồn sau lần kéo song song. Kèm checklist phía camera và phía mình. Trạng thái hiện tại của kết nối từ máy chủ tới camera: **chưa xác minh** (không thử kéo để tránh làm khóa tiếp).

---

## 8. Cách chạy tay và kiểm tra toàn luồng

### 8.1 Dựng/khởi động

```bash
docker compose --profile iot up -d            # iot-db, iot-db-policy (một lần), iot-poller, iot-viewer, mediamtx
# sink Iceberg cần: profile cdc (redpanda, kafka-connect) và lakehouse (gateway, trino, seaweedfs) đã chạy
```

### 8.2 Kiểm tra theo chặng (chỉ đọc)

| Chặng | Lệnh | Mong đợi |
|---|---|---|
| Poller | `docker logs --tail 5 ioc-iot-poller` | dòng `chu kỳ: N trạm, … 0 lỗi | kafka lũy kế: gửi …, lỗi 0, kẹt 0` mỗi ~30 giây |
| Gateway | `docker logs --tail 4 ioc-gateway` (lọc `/iot-partner/`) | `status 200`, xem `duration` (hiện ~13 giây cho chi tiết trạm) |
| DB nóng | `select * from poller_heartbeat` | `last_success_at` trong ≤ 60 giây |
| Redpanda | `docker exec ioc-redpanda rpk topic describe iot.stations.raw -p` | `HIGH-WATERMARK` tăng mỗi chu kỳ |
| Sink | `docker exec ioc-kafka-connect curl -s localhost:8083/connectors/iceberg-sink-iot-stations-raw/status` | `RUNNING`, task 0 `RUNNING` |
| Raw | `select max(from_iso8601_timestamp(fetched_at)) from iceberg.raw.iot__stations_raw` | chậm hơn `fetched_at` hiện tại ≤ ~1-2 phút |
| Mart | `select max(thoi_diem_do_vn) from iceberg.mart_moi_truong.gia_tri_moi_nhat` | mới tới lần dựng gần nhất (có thể cũ tới 1 ngày) |
| Cảnh báo | `airflow dags list-runs iot_alerts` | run `success` mỗi 5 phút |
| Trang | `curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8800/` | 200 |

### 8.3 Đối chiếu có sẵn

`scripts/tests/iot-recon-timescale-kafka-iceberg.py` (cần `.env`: `TRINO_ADMIN_PASSWORD`…): (1) số bản tin Kafka trong vùng đã commit (`max(_kafka_offset)+1` mỗi partition) = `count(*)` raw (không mất/trùng) cùng độ trễ; (2) số đo theo **giờ UTC** của `measurements` (DB nóng) = `iceberg.dwh.fct_iot_measurements` trong cửa sổ đã đóng. Ghi kết quả vào `iceberg.gov.recon_result` (layer `iot`); thoát 1 nếu không đạt. Cần chạy `dbt run -s +fct_iot_measurements` sau khi sink commit. Kịch bản trình diễn: `scripts/demo/flows/d-iot.sh` (8 bước, chỉ đọc) và DAG `demo_d_iot`.

---

## 9. RUNBOOK

Quy ước: khối "Hành động" là việc **thay đổi trạng thái hệ thống**, chỉ làm khi có quyền và hiểu hậu quả.

### 9.1 Poller dừng hoặc không cập nhật

1. Triệu chứng: huy hiệu "poller: N phút trước" đỏ; cảnh báo `poller-down`.
2. Kiểm tra: `docker ps | grep ioc-iot-poller`; `docker logs --tail 50 ioc-iot-poller`; `select * from poller_heartbeat`.
3. Phân loại theo log:
   - `Thiếu PARTNER_KEY`/`DATABASE_URL`: sửa `.env`, dựng lại.
   - `AUTH: HTTP 401/403`: khóa bị thu hồi/sai (`IOT_PARTNER_KEY`); poller chờ 300 giây giữa các lần thử; xin khóa mới từ đối tác.
   - `GET … lỗi mạng` hoặc `HTTP 5xx`: xem 9.2.
   - `chu kỳ lỗi` kèm lỗi DB: xem `ioc-iot-db`, 9.3.
   - Log "chu kỳ: … N lỗi" với `last_error` `CODE: 404`: một trạm bị đối tác gỡ; heartbeat không bao giờ thành công (R1). Xử lý: gỡ trạm khỏi `stations` (xóa tay) hoặc sửa mã.
4. Hành động: `docker compose --profile iot up -d iot-poller` (hoặc `docker restart ioc-iot-poller`). Poller tự kết nối lại DB và Kafka; dữ liệu trong khoảng dừng **không** được bù ở API (API chỉ trả số đo mới nhất), nên khoảng đó thiếu số đo.

### 9.2 API đối tác lỗi hoặc đổi

| Dấu hiệu | Nguyên nhân khả dĩ | Việc làm |
|---|---|---|
| gateway log `502/504`, poller `GET … lỗi mạng` | đối tác sập; DNS; TLS | thử `curl` từ trong mạng docker tới `http://gateway:8080/iot-partner/stations` (cần khóa; không in ra); kiểm chứng chỉ (gateway `proxy_ssl_verify on`) |
| `429` | quá hạn mức | giảm `MAX_RPS`/số trạm; poller đã tự chờ `Retry-After` |
| chi tiết trạm > 20 giây | `HTTP_TIMEOUT_SEC=20` ngắn hơn độ trễ đối tác (đang ~13,5 giây, sát ngưỡng) | tăng `HTTP_TIMEOUT_SEC` (và ghi nhớ gateway `proxy_read_timeout 30s`) |
| JSON đổi cấu trúc | đối tác đổi schema | poller chuẩn hóa chịu thiếu trường (`.get`), nhưng đổi `station.code`/`parameters[]` làm `KeyError` cho trạm đó (lỗi ghi vào `errors`); sửa `normalize.py`; JSON gốc vẫn vào Redpanda/raw nên có thể dựng lại sau |
| đổi base URL | đối tác đổi domain | sửa `set $iot_partner_host` và `rewrite` ở `infra/gateway/nginx.conf:89-90` rồi nạp lại gateway |

Khảo sát bằng `call-partner-api.py`/`measure-…py` (mục 1.9) khi cần hiểu thay đổi, nhớ dùng khóa riêng và tôn trọng hạn mức.

### 9.3 TimescaleDB đầy hoặc chậm

1. Dung lượng: `pg_database_size`, `df -h` trên máy chủ (volume `iot_pgdata`), kích thước từng bảng/chunk. Hiện 67 MB.
2. Retention có chạy không: `select * from timescaledb_information.job_stats js join timescaledb_information.jobs j using (job_id) where j.proc_name='policy_retention';`. Nếu job lỗi, chunk cũ không bị xóa.
3. Hành động khi cần giải phóng ngay: giảm `IOT_HOT_RETENTION_DAYS` rồi chạy lại `docker compose --profile iot up iot-db-policy`; hoặc `select drop_chunks('measurements', older_than => interval '10 days');` (**xóa dữ liệu**; chỉ làm khi Iceberg đã có bản sao, kiểm bằng mục 8.3).
4. Nguồn phình dự kiến: `station_status` (R6) và `raw_responses` (`jsonb`, ~1,6 KB/lần có số đo mới, ~23 MB cho ~13.000 dòng).
5. `iot-db` giới hạn RAM 512 MB; OOM-kill sẽ làm poller log lỗi kết nối rồi tự nối lại khi DB lên.
6. Khi DB mất, **viewer và `iot_alerts` đều lỗi**; đường lạnh (Redpanda → Iceberg) vẫn chạy nếu poller còn nối được Kafka (poller ghi Kafka trước DB, `main.py:36-41`; nhưng một chu kỳ lỗi ở bước DB vẫn đã gửi Kafka).

### 9.4 Sink Iceberg lỗi

1. Nhận biết: cảnh báo `connect-task-failed` (do `connect_watchdog`), mục "Connect" trên trang `/trang-thai`, hoặc raw không tăng: `select max(from_iso8601_timestamp(fetched_at)) from iceberg.raw.iot__stations_raw`.
2. Xem trạng thái và trace: `docker exec ioc-kafka-connect curl -s localhost:8083/connectors/iceberg-sink-iot-stations-raw/status`.
3. Tự phục hồi: DAG `connect_watchdog` (5 phút) restart task `FAILED` tối đa `CONNECT_WATCHDOG_MAX_RESTARTS` (mặc định 3) lần liên tiếp rồi dừng restart nhưng giữ cảnh báo FIRING đến khi hết lỗi (`D/connect_watchdog_logic.py:58-89`). Nguyên nhân thường gặp: `dwh-postgres` (catalog JDBC) khởi động lại làm mất kết nối.
4. Hành động tay: `docker exec ioc-kafka-connect curl -s -X POST localhost:8083/connectors/iceberg-sink-iot-stations-raw/tasks/0/restart`. Nếu connector mất cấu hình (máy mới): đăng ký lại bằng `PUT /connectors/iceberg-sink-iot-stations-raw/config` với file JSON (cần các biến `env` của Connect).
5. Khoảng thời gian dừng: Redpanda giữ 7 ngày nên sink chạy lại sẽ bù từ offset đã commit. Dừng quá 7 ngày thì mất bản tin ở Iceberg; vẫn có số đo ở DB nóng trong 10-17 ngày để dựng bổ sung thủ công.
6. Kiểm sau khi sửa: `iot-recon-timescale-kafka-iceberg.py` (8.3); đợi commit 60 giây rồi so `count(*)` raw với tổng `max(_kafka_offset)+1`.
7. Lỗi thường gặp: không có schema Iceberg `raw`; `iceberg.control.topic` chưa tạo (sink tự tạo, cần quyền); sai `${env:…}` (mật khẩu catalog/S3).

### 9.5 Camera mất hình

1. Mở trang :8800 mục Camera, đọc trạng thái từng camera và dòng ghi chú:
   - "Không gọi được MediaMTX": `docker ps | grep ioc-mediamtx`; khởi động `docker compose --profile iot up -d mediamtx`.
   - `offline`, "chưa khai báo path": biến `MTX_PATHS_<TÊN>_SOURCE` thiếu hoặc rỗng (`CAM_*_RTSP_HOSTPORT` trong `.env`); với `ty*` xem bước 4.
   - `offline`, "không kéo được luồng" (sau "Kiểm tra kết nối"): camera/mạng.
   - "Trình duyệt không giải mã được H.265": dùng Edge có tiện ích HEVC hoặc Safari (phụ thuộc trình duyệt có hỗ trợ H.265 qua MSE; trang tự kiểm và báo); hoặc cấu hình luồng phụ H.264 trên camera.
2. Xem log: `docker logs --tail 50 ioc-mediamtx` (có chuỗi RTSP đã che mật khẩu hay không: **chưa xác minh**, nên cẩn thận khi dán log). Lỗi `request timed out` = camera không đáp RTSP.
3. Kiểm tra tay tuần tự (không kéo song song): `python3 scripts/tools/test-camera-rtsp.py --only kt1 --timeout 12`, đọc bảng kết luận ở `camera-connection-troubleshooting.md`. `TCP_MỞ_NHƯNG_RTSP_IM` = chặn IP hoặc hết phiên phía camera/NVR (đã gặp 02/12 từ mạng CMC); thử từ mạng khác để phân biệt; liên hệ quản trị camera theo checklist mục 5 của tài liệu đó.
4. Trấn Yên: `python3 scripts/tools/refresh-tranyen-camera-ips.py --dry-run` (xem IP hiện tại và việc sẽ làm), rồi chạy không `--dry-run`; thực hiện lại **sau mỗi lần MediaMTX khởi động lại**. Nếu "KHÔNG lấy được IP từ EZCloud": dịch vụ EZCloud hoặc slug đổi.
5. Cảnh báo: **không** bấm "Kiểm tra kết nối" liên tục: nó kéo 6 luồng song song, đúng kiểu thao tác bị nghi gây khóa IP ở camera.
6. Khi camera H.265 chiếm băng thông: mỗi camera tối đa 1 kết nối RTSP; MediaMTX ngắt sau 20 giây không ai xem.

---

## 10. Điểm cần lưu ý và rủi ro

| # | Rủi ro / phát hiện | Mức | Căn cứ |
|---|---|---|---|
| R1 | `poller-down` có thể báo sai/kẹt: heartbeat chỉ ghi `last_success_at` khi **cả chu kỳ không lỗi trạm nào**. Một trạm 404/lỗi thường trực làm `poller-down` bật dù các trạm khác vẫn vào DB | Cao | `main.py:62-63`, `repository.py:83-90` |
| R2 | Độ trễ chi tiết trạm ~13,5 giây (gateway log), `HTTP_TIMEOUT_SEC=20`, 8 luồng. Với N trạm, chu kỳ ≈ ⌈N/8⌉ × 13,5 giây: **quá 16 trạm là vượt 30 giây**, và vượt 20 giây độ trễ là hết hạn rồi retry dội API. Hạn mức đối tác chưa đo | Cao khi mở rộng | gateway log; `config.py:12-17` |
| R3 | Poller lúc này chỉ phục vụ **1 trạm**; viewer/luật không giả định gì sai nhưng các số "bình thường" ở trên chỉ đúng cho 1 trạm | Thông tin | DB `stations` |
| R4 | Không có cảnh báo riêng cho Kafka lỗi/kẹt ở poller (chỉ log). Sink lỗi được `connect_watchdog` báo, nhưng Redpanda đầy/poller không gửi được thì chỉ lộ qua đối chiếu | Trung bình | `kafka_sink.py:38-67` |
| R5 | Policy nén `measurements` 30 ngày vô hiệu vì retention 10 ngày; cấu hình `init.sql` (raw 90 ngày, aggregate 30 ngày) bị ghi đè bởi `iot-db-policy`, dễ gây hiểu lầm khi đọc `init.sql` | Thấp | `init.sql:104-108`, `iot-hot-retention-policy.sql` |
| R6 | `station_status` ghi gần mỗi chu kỳ (vì `last_received_at` đổi liên tục), retention 365 ngày: ~2.900 dòng/trạm/ngày ≈ 1 triệu dòng/trạm/năm | Thấp | `repository.py:59`, DB: 18.472 dòng/11 ngày |
| R7 | Trạm bị đối tác gỡ vẫn nằm ở `stations` mãi: `station-lost` bật vĩnh viễn, bản đồ vẫn vẽ | Trung bình | `repository.py` không có xóa |
| R8 | dbt dựng lại silver từ **toàn bộ** raw mỗi lần (không incremental); raw lớn theo ~1 dòng/trạm/30 giây (≈ 2.880 dòng, ~4,7 MB payload/trạm/ngày, nén Parquet nhỏ hơn). Chi phí tăng tuyến tính | Trung bình dài hạn | `stg_iot_measurements.sql`, `dbt_project.yml:37-39` |
| R9 | Nút "Kiểm tra kết nối" kéo **6 luồng song song** (`max_workers=6`), trái với checklist "không kéo song song 6 luồng" của tài liệu camera, nơi đã nghi đây là nguyên nhân bị chặn IP ngày 02/12 | Trung bình | `cameras_api.py:55`, `camera-connection-troubleshooting.md:125` |
| R10 | `camera.js` ghép `hostname:8888` trực tiếp (cổng bind `127.0.0.1`), nên xem camera **chỉ hoạt động khi trình duyệt chạy trên chính máy chủ** (hoặc có tunnel); CORS cũng chỉ cho `:8800` ở localhost. Đường `/video/` của gateway (có mật khẩu) chưa được trang dùng | Trung bình | `camera.js:14`, `mediamtx.yml:12,16`, `docker-compose.yml:80` |
| R11 | Trấn Yên offline sau mỗi lần MediaMTX khởi động lại (path API không bền) và không có lịch làm mới IP; chú thích compose và doc camera còn ghi "chưa có IP" | Trung bình | `refresh-tranyen-camera-ips.py:6`, `docker-compose.yml:67-69` |
| R12 | `iot_alerts`: nếu `persist` thành công nhưng `Variable.set` lỗi, lần sau FIRING bị ghi lặp (sự kiện trùng) | Thấp | `iot_alerts.py:65-69` |
| R13 | Luật spike/swing và `pm25-high` chỉ xét số đo trong 30 phút gần nhất: khi trạm ngừng gửi, cảnh báo đang bật sẽ **RESOLVED** (vì khóa biến mất khỏi kết quả) dù nguyên nhân là mất dữ liệu; `station-lost` mới báo mất dữ liệu | Thấp | `iot_alert_rules.py:21-22, 54-55, 84-87` |
| R14 | `pressure-swing` (3 hPa/10-60 phút) rất nhạy: 129 lần bật/tắt, dễ gây nhiễu | Thấp | DB `alert_events` |
| R15 | Compose độc lập `P/docker-compose.yml` đã lạc hậu: còn Grafana (`./grafana` không còn), không có Kafka, không có `iot-db-policy` (nghĩa là không có retention 10 ngày hay bảng cảnh báo). Chạy nó thay cho compose gốc sẽ ra hệ thống khác | Thấp | `P/docker-compose.yml`, `docker-compose.yml:506-507` |
| R16 | Gateway giới hạn đường gọi ra đúng một đối tác; poller bắt buộc phụ thuộc gateway (nếu gateway chết thì poller dừng) | Thông tin | `docker-compose.yml:478` |
| R17 | Nền bản đồ phụ thuộc OpenStreetMap công cộng (Internet) | Thấp | `app.js:18-19` |
| R18 | Đăng ký connector sink IoT chưa có script; máy mới phải làm tay | Trung bình | `trien-khai-sang-may-khac.md:26` |
| R19 | Camera mở thẳng Internet, tài khoản dùng chung cho 6 camera Lào Cai (một cặp `CAM_LAOCAI_USER/PASS`); khuyến nghị đổi mật khẩu, tài khoản chỉ đọc, allowlist IP | Cao (bảo mật) | `camera-connection-troubleshooting.md:149-151` |

Ghi chú cơ chế an toàn đã có: role `reader` chỉ đọc, `alert_writer` quyền tối thiểu; viewer escape HTML; API MediaMTX giới hạn IP; poller không log khóa; connector dùng `${env:…}`; MediaMTX không cho publish.

---

## 11. Chưa xác minh

- **Hạn mức (rate limit) và tần suất cập nhật chính thức của API đối tác**: hai script khảo sát không được chạy; chỉ biết thực nghiệm: dữ liệu đổi mỗi ~18-42 giây, `GET /stations/{code}` mất ~13 giây hiện tại. Nguyên nhân độ trễ cao (đối tác hay đường truyền) chưa rõ.
- **Trạng thái kết nối RTSP từ máy chủ tới 6 camera Lào Cai hiện tại**: không thử kéo. Tình trạng 02/12 (chặn từ mạng CMC) có còn không là chưa biết.
- **Hoạt động thực của EZCloud** (302 → `http://<IP>:88`) và việc camera Trấn Yên kéo được qua cổng 1558: chỉ đọc mã/docstring script, không chạy.
- **Cấu hình `retention.ms` 7 ngày của topic**: là cấu hình động, không thấy trong repo; ai đặt và có giữ khi dựng máy mới chưa rõ.
- **`station-lost`: 1 sự kiện RESOLVED không có FIRING** trong `alert_events`: chưa tìm nguyên nhân (có thể FIRING ghi trước khi bảng tồn tại hoặc bị xóa).
- **Webhook**: `ALERT_WEBHOOK_URL` đang rỗng; định dạng nhận phía đích chưa kiểm.
- **Log MediaMTX có che mật khẩu RTSP hay không**: chưa xác minh (log lúc kiểm không chứa chuỗi nguồn).
- **Hành vi khi số trạm lớn** (hàng chục/hàng trăm): chưa thử; các con số ở R2 và R8 là tính từ mã và số liệu 1 trạm.
- **Cách DAG `lakehouse_daily` còn hiện trong `airflow dags list`** dù `docs/guides/luong-lakehouse-daily.md` ghi đã bỏ và không có file `lakehouse_daily.py` trong thư mục DAG: ngoài phạm vi tài liệu này, chưa tìm hiểu.
- **Có dùng WebRTC không**: cấu hình bật (8889, 8189/udp) nhưng không thấy mã trang nào dùng; chưa xác minh có công cụ khác dùng.
