# API/File Gateway

Nginx (`ioc-gateway`), giữ vai trò WSO2 ở bản dựng tại máy: **mọi luồng vào từ nguồn đi qua đây**. Cấu hình ở `infra/gateway/`.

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
