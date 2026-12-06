# Tool thu thập và cổng nhận file

Mọi nguồn ngoài đi qua gateway Nginx hiện tại (`ioc-gateway`): file, API trạm, camera.

## Sơ đồ

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
    T[Tool thu thập<br/>máy cán bộ] -->|"/ingest/ + mã kích hoạt"| G
    P[API trạm đối tác] <-->|"/iot-partner/"| G
    V[Người xem video] -->|"/video/ HLS"| G
    G[Gateway Nginx<br/>127.0.0.1:8090] --> I[ingest-api]
    G --> M[MediaMTX] --> C[Camera RTSP]
    IP[iot-poller] -->|"nội bộ :8080"| G
    I -->|chờ đủ bộ| S[data/ingest/staging]
    I -->|file lạ| Q[data/ingest/quarantine]
    S -->|đủ bộ| B[data/inbox/nguồn]
    B --> D[DAG ingest_files_nguồn] --> R[iceberg.raw.ext_*] --> K[mart]
```

| Cổng gateway | Phạm vi | Route |
|---|---|---|
| `127.0.0.1:8090` (trong container là 8081) | máy chủ (host) | `/health`, `/ingest/`, `/video/` |
| `gateway:8080` | mạng docker | thêm `/iot-partner/`, `/api/` |
| `gateway:5432`, `gateway:5442` | mạng docker | TCP tới DB; không mở ra host |

Route dùng chung: `infra/gateway/public-routes.conf`. Sửa xong: `docker exec ioc-gateway sh -c 'nginx -t && nginx -s reload'`.

## Giao thức cổng nhận file

| Lời gọi | Nội dung |
|---|---|
| `POST /ingest/v1/files` | `Authorization: Bearer <mã>`, `X-File-Name` (mã hóa URL), `X-Sha256`, body nhị phân |
| `GET /ingest/v1/me` | nguồn, đơn vị, bộ file cần, file đang chờ |
| `GET /ingest/v1/history` | 100 dòng nhật ký gần nhất của nguồn |

| Mã trả về | Ý nghĩa |
|---|---|
| 201 `complete` | đủ bộ, đã vào `data/inbox/<nguồn>/` |
| 202 `staged` | đã nhận, chờ đủ bộ |
| 422 `quarantined` | file không có trong hợp đồng, nằm ở `data/ingest/quarantine/<nguồn>/` |
| 422 `rejected` | sha256 sai hoặc nội dung bị cắt |
| 401 / 403 | thiếu, sai mã / mã đã thu hồi |
| 400 / 413 / 415 | tên file xấu hoặc rỗng / quá `INGEST_MAX_MB` (20) / không phải .csv, .xlsx |

Cổng chỉ kiểm tên file, dung lượng và sha256. Cột và kiểu dữ liệu do loader kiểm theo hợp đồng khi DAG chạy; bị từ chối thì xem `iceberg.gov.ingest_log` (chưa trả ngược về tool).

Chuyển vào inbox: đổi tên cả thư mục. Bộ cũ sang `data/ingest/archive/<nguồn>/` (giữ 5 bộ gần nhất). Nhật ký: `data/ingest/access.log.jsonl` (không ghi mã) và `docker logs ioc-gateway` (không ghi header Authorization).

## Cài đặt

```bash
docker compose --profile lakehouse up -d --no-deps ingest-api gateway
curl http://localhost:8090/ingest/health
```

Biến tùy chọn trong `.env`: `GATEWAY_PORT` (8090), `INGEST_MAX_MB` (20; tăng quá 25 phải sửa cả `client_max_body_size`).

Thêm nguồn mới: tạo `data/contracts/<nguồn>.yml` theo mẫu `demo.yml`. Mỗi thực thể ghi tên file trên dòng riêng, thụt đúng 4 dấu cách: `    file: ten.csv` (ingest-api không có thư viện YAML). Cần thêm model dbt `ext_<nguồn>__*`.

## Cấp và thu hồi mã

```bash
python3 scripts/tools/ingest-token.py create --source demo --unit "Đơn vị A"   # mã hiện đúng một lần
python3 scripts/tools/ingest-token.py list
python3 scripts/tools/ingest-token.py revoke <id>                              # có hiệu lực ngay
```

Mã gắn với một nguồn. `data/ingest/tokens.json` chỉ lưu băm sha256.

## Chạy tool trên Windows

Địa chỉ cổng: `http://localhost:8090` (WSL2 chuyển tiếp localhost sang Windows). Chi tiết và cách đóng gói .exe: `tools/collector/README.md`.

## Kịch bản demo

1. Cấp mã cho nguồn `demo`, chép mã.
2. Chép `data/samples/demo/` ra một thư mục trên máy gửi.
3. Mở tool, nhập địa chỉ, mã, thư mục; bấm **Kiểm tra kết nối**.
4. Nhập sai một ký tự của mã: bị chặn. Sửa lại.
5. Tạm bỏ `values.xlsx`, sửa `forms.csv`, bấm **Gửi ngay**: "chờ đủ bộ", inbox chưa đổi.
6. Trả `values.xlsx` (sửa một số ở dòng thuộc tờ khai đã duyệt), thêm một file `la.csv`: bộ được nhận, `la.csv` bị cách ly.
7. Mở Airflow (`http://127.0.0.1:8085`), DAG `ingest_files_demo`: cảm biến thấy file trong khoảng 60 giây, sau đó `load_files` rồi `dbt_build_downstream` (khoảng 3 phút trên máy dev).
8. Kiểm qua Trino:
   ```sql
   select _source_file, _sha256, count(*) from iceberg.raw.ext_demo__values group by 1, 2;
   select * from iceberg.mart_tien_do_bieu.so_lieu_da_duyet where kho = 'demo';
   ```
9. Thu hồi mã, bấm **Gửi ngay**: bị chặn.
10. Khôi phục dữ liệu mẫu: cấp mã mới, gửi bản gốc `data/samples/demo/`, chờ DAG, rồi thu hồi mã.

## Camera qua gateway

- HLS: `http://localhost:8090/video/<path>/index.m3u8` (path: `kt1`..`kt4`, `cl1`, `cl2`). Chỉ HLS; API MediaMTX và WebRTC không đi qua gateway.
- **Trang IoT (:8800) chưa chuyển sang đường này**, vẫn gọi thẳng `:8888`. File giao diện nằm trong image `ioc-iot-viewer`, đổi cần dựng lại image.
- Khi được phép dựng lại: trong `src/iot_station/pipeline/viewer/static/camera.js` đổi `HLS_BASE` thành `location.protocol + "//" + location.hostname + ":8090/video"`. MediaMTX trả cookie `cookieCheck`, trang :8800 gọi sang :8090 là khác origin nên phải thử trên trình duyệt (có thể cần `xhrSetup: withCredentials` cho hls.js). Sau khi chạy ổn mới bỏ mở cổng 8888.

## Giới hạn

- Chưa TLS, chỉ nghe ở `127.0.0.1`. Máy khác chưa gọi vào được; mở ra mạng ngoài phải có TLS trước.
- `/video/` không yêu cầu đăng nhập (giống cổng 8888 hiện tại).
- Các cổng cũ của MediaMTX (8888, 8889) vẫn mở ở localhost.
- Chưa giới hạn tần suất, chưa quét mã độc, mã chưa có hạn dùng.
- Nếu bộ mới đến đúng lúc loader đang đọc bộ cũ, một lượt nạp có thể trộn hai bộ; lượt sau nạp lại theo bộ mới.
- Cảm biến Airflow ghi dấu vân tay trước khi nạp: bộ bị loader từ chối không tự chạy lại.
- Đây là gateway giả lập cho dev; production dùng WSO2 hoặc cổng được duyệt đứng trước `ingest-api`.
