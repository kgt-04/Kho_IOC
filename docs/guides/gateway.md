# API/File Gateway

Nginx (`ioc-gateway`), giữ vai trò WSO2 ở bản dựng tại máy: cửa vào cho **nguồn bên ngoài**. Cấu hình ở `infra/gateway/`.

## Gateway cover những gì

```
 BÊN NGOÀI                          GATEWAY (Nginx)                      BÊN TRONG
 Máy đơn vị (tool thu thập) ──file──▶ /ingest/      ─────────▶ ingest-api ─▶ inbox ─▶ Airflow ─▶ raw
 Người xem                  ──web───▶ /trang-thai/  ─────────▶ trang tình trạng
 Người xem                  ──video─▶ /video/       ─────────▶ MediaMTX (9 camera)
 API đối tác trạm quan trắc ◀─gọi ra─ /iot-partner/ ◀───────── poller IoT ─▶ Kafka, TimescaleDB
 DB nguồn ioc_laocai        ◀─TCP──── :5432         ◀───────── Trino (nạp batch đêm)
```

### Đi qua gateway

| Luồng | Gateway làm gì |
|---|---|
| Đơn vị gửi file CSV/XLSX | Mã hoá HTTPS, hạn mức, chặn file quá lớn và phương thức lạ, ghi nhật ký; `ingest-api` phía sau kiểm mã đơn vị, hợp đồng file, sha256, cách ly file lạ |
| Xem trang tình trạng hệ thống | HTTPS, đòi mật khẩu, chỉ cho đọc |
| Xem video camera (HLS) | HTTPS, đòi mật khẩu; không lộ API quản trị của MediaMTX |
| Lấy số đo từ API đối tác IoT (chiều ra) | Một điểm gọi ra duy nhất, kiểm chứng chỉ của đối tác, ghi nhật ký; chỉ dịch vụ trong Docker gọi được |
| Trino đọc DB nguồn (batch) | Chuyển tiếp TCP, chỉ cho mạng nội bộ, ghi nhật ký kết nối |

### KHÔNG đi qua gateway

| Luồng | Lý do |
|---|---|
| CDC: Debezium đọc DB nguồn | Nguồn nội bộ do mình nắm, nối thẳng `postgres:5432` (ADR-004) |
| MediaMTX kéo RTSP từ camera | Giao thức RTSP, MediaMTX tự kết nối tới camera |
| Crawler lấy dữ liệu analytics.laocai.gov.vn | Công cụ chạy tay trên máy, gọi thẳng qua HTTPS |
| Giao diện quản trị: Superset, Airflow, OpenMetadata, Trino, SeaweedFS | Mỗi cái có cổng riêng chỉ nghe `127.0.0.1` và đăng nhập riêng |
| Kafka, S3, các database của kho | Chỉ trong mạng Docker hoặc `127.0.0.1` |

### Chức năng

| Nhóm | Có | Chưa có |
|---|---|---|
| Mã hoá | HTTPS TLS 1.2/1.3 | Chứng chỉ CA công, HSTS |
| Xác thực | Mã theo đơn vị (cấp, thu hồi), mật khẩu cho trang và video | Đăng nhập một lần (SSO), phân quyền theo vai trò |
| Chống lạm dụng | Hạn mức theo IP và theo mã, giới hạn kết nối, cỡ file, phương thức | Chặn IP tự động, danh sách IP cho phép, WAF |
| Kiểm file | Đuôi file, dung lượng, sha256, đúng hợp đồng, cách ly | Quét mã độc |
| Theo dõi | Nhật ký JSON có `request_id`, healthcheck, **thống kê lưu lượng trên cổng quản trị** | Cảnh báo tự động |
| Quản lý API | **Cổng quản trị `/quan-tri/`**: cấp/thu hồi mã, thống kê theo đơn vị, xem hạn mức và tình trạng ([gateway-quan-tri](gateway-quan-tri.md)); CLI `ingest-token.py`; endpoint hiện trên OpenMetadata | Cổng tự đăng ký cho đơn vị (kiểu WSO2), đổi hạn mức trên giao diện |
| Sẵn sàng cao | Tự khởi động lại | Chạy nhiều bản |

## 1. Cổng và đường dẫn

| Cổng trên máy | Dùng cho | Mật khẩu trang/video |
|---|---|---|
| `127.0.0.1:8090` (HTTP) | Dùng ngay trên máy chủ | Không hỏi |
| `8490` (HTTPS, mặc định chỉ `127.0.0.1`) | Máy đơn vị gọi vào | Có (user `ioc`) |
| `gateway:8080` (mạng Docker) | Dịch vụ nội bộ (poller IoT) | Không hỏi |
| `gateway:5432`, `5442` (mạng Docker) | Chuyển tiếp TCP tới Postgres nguồn | Do Postgres kiểm |

| Đường dẫn | Chuyển tới | Xác thực | Hạn mức | Phương thức |
|---|---|---|---|---|
| `/ingest/` | `ingest-api` (nhận file) | Mã đơn vị (Bearer) | 10 yêu cầu/giây mỗi IP, 5/giây mỗi mã; file ≤ 25 MB | GET, HEAD, POST |
| `/video/` | MediaMTX (HLS) | Mật khẩu (HTTPS) | 60/giây mỗi IP | GET, HEAD, OPTIONS |
| `/trang-thai/` | Trang tình trạng | Mật khẩu (HTTPS) | 10/giây mỗi IP | GET, HEAD |
| `/health` | Gateway | Không | – | |
| `/iot-partner/` | API đối tác trạm quan trắc | Khóa đối tác; **chỉ mạng Docker** | – | |

Mỗi IP tối đa 40 kết nối đồng thời.

## 2. Bật HTTPS

```bash
bash scripts/setup/generate-gateway-certs.sh                  # localhost
bash scripts/setup/generate-gateway-certs.sh ioc.tinh.local 10.1.2.3   # thêm tên/IP máy chủ
docker compose --profile lakehouse up -d --no-deps gateway
bash scripts/tests/test-gateway.sh                            # 28 phép kiểm
```
Sinh ra trong `infra/gateway/secrets/` (không commit): CA riêng, chứng chỉ máy chủ, file mật khẩu. Mật khẩu nằm ở `GATEWAY_UI_PASSWORD` trong `.env`. Chưa chạy script thì gateway vẫn chạy, chỉ không có cổng HTTPS.

## 3. Cho đơn vị khác gửi file

1. Sinh chứng chỉ có tên hoặc IP máy chủ (mục 2), đặt `GATEWAY_BIND=0.0.0.0` trong `.env`, chạy lại `up -d --no-deps gateway`, mở cổng 8490 ở tường lửa.
2. Cấp mã: `python3 scripts/tools/ingest-token.py create --source <nguồn> --unit "<tên đơn vị>"` (cần hợp đồng `data/contracts/<nguồn>.yml`). Mã chỉ hiện một lần.
3. Gửi cho đơn vị: địa chỉ `https://<máy chủ>:8490`, mã, và file `infra/gateway/secrets/ca.crt` (**không gửi** `ca.key`, `server.key`).
4. Máy đơn vị: `python ioc_collector.py --once --url https://<máy chủ>:8490 --ca ca.crt --folder <thư mục>` (hoặc điền vào giao diện).

Thu hồi: `ingest-token.py revoke <id>` (hiệu lực ngay).

## 4. Nhật ký và vận hành

Mỗi yêu cầu một dòng JSON: `docker logs ioc-gateway`. Có `request_id` (cũng trả về ở header `X-Request-ID`), IP, đường dẫn (đã cắt query), mã trả về, thời gian. **Không** ghi mã đơn vị, mật khẩu, khóa đối tác.

```bash
docker logs --since 1h ioc-gateway | grep '"status":4'                    # yêu cầu bị từ chối
docker exec ioc-gateway sh -c 'nginx -t && nginx -s reload'               # áp dụng sau khi sửa cấu hình
docker exec ioc-gateway wget -qO- http://127.0.0.1:8080/nginx-status      # số kết nối
```

| Mã | Nghĩa |
|---|---|
| 401 / 403 | Thiếu hoặc sai mã / mã đã thu hồi |
| 413 | File quá lớn |
| 429 | Gửi quá nhanh; tool tự thử lại |
| 502 | Dịch vụ phía sau chưa chạy; tool tự thử lại |

## 5. Chưa có (việc cho môi trường thật)

- Chứng chỉ do CA công cấp (hiện là CA tự tạo) và HSTS.
- Quản lý API kiểu WSO2: cổng đăng ký cho đơn vị, thống kê theo đơn vị trên giao diện.
- Gửi nhật ký sang hệ thống lưu trữ, cảnh báo khi nhiều yêu cầu bị từ chối.
- Quét mã độc file nhận vào.
- Dự phòng (hiện một container).
