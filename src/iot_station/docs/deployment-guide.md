# Hướng dẫn chạy pipeline trạm quan trắc (near-realtime)

Poller gọi API đối tác mỗi 30 giây 24/7 -> PostgreSQL/PostGIS/TimescaleDB -> Grafana + Viewer.

## Chạy
```bash
cd pipeline
cp .env.example .env      # điền PARTNER_KEY, đổi các mật khẩu (chỉ dùng chữ-số-_-); KHÔNG commit .env
docker compose up -d --build
docker compose ps
```

| Thành phần | URL (chỉ localhost) | Ghi chú |
|---|---|---|
| Viewer (bản đồ, danh sách, biểu đồ) | http://localhost:8800 | tự làm mới 15 giây |
| Grafana (dashboard + geomap) | http://localhost:3300 | xem không cần đăng nhập; admin: `GRAFANA_ADMIN_PASSWORD` trong .env |
| PostgreSQL | localhost:5440 | `DB_USER` (ghi, dùng cho poller); role `reader` chỉ đọc cho Grafana + viewer |

Cổng 3300/5440/8800 chọn để không đụng container khác trên máy (3000, 5433, 5434).

## Vận hành
- Log poller: `docker compose logs -f poller` (mỗi chu kỳ 1 dòng: số trạm, dòng đo mới, lỗi).
- Sức khỏe: `GET /api/health` của viewer, hoặc ô "Poller: lần thành công cách đây" trên Grafana (đỏ > 300 giây).
- Container có `restart: unless-stopped`: tự khởi động lại khi máy/docker khởi động.
- Đổi chu kỳ: `POLL_INTERVAL_SEC` trong .env rồi `docker compose up -d poller`.
- Dừng: `docker compose down` (giữ dữ liệu). Xóa cả dữ liệu: `docker compose down -v`.
- Test chuẩn hóa: `cd pipeline/poller && python3 -m pytest -q tests`.

## Bảo mật và dung lượng
- Grafana và viewer dùng role `reader` (chỉ đọc, statement_timeout 15s), không dùng superuser. Poller dùng `DB_USER`.
- Poller giới hạn `MAX_RPS` (mặc định 10 request/giây tổng); khi 401/403 chờ `AUTH_BACKOFF_SEC` (300s) thay vì dội API.
- Số đo nén sau 30 ngày; `raw_responses` xóa sau 90 ngày; `station_status` sau 365 ngày (sửa trong `db/init.sql`).
- `init.sql` chỉ chạy khi volume DB còn trống. Đổi schema trên DB đang chạy phải viết migration riêng (chưa có).
- Viewer escape toàn bộ dữ liệu từ API đối tác trước khi hiển thị (chống XSS).

## Cảnh báo (Grafana Alerting)
Luật nằm ở `pipeline/grafana/provisioning/alerting/alert-rules.yml`, chạy mỗi phút, thư mục "Trạm quan trắc". Xem tại Grafana: Alerting > Alert rules, hoặc panel "Cảnh báo đang bật" trên dashboard.

| Luật | Điều kiện | Chờ |
|---|---|---|
| Trạm OFFLINE / không có số đo mới | OFFLINE, hoặc ONLINE nhưng > 15 phút không có số đo mới | 5 phút |
| Ngừng lấy dữ liệu từ API | poller không thành công > 300 giây | 2 phút |
| PM2.5 tăng đột biến | tăng ≥ 30 µg/m³ và ≥ 1,5 lần so với 10-60 phút trước | 0 |
| PM10 tăng đột biến | tăng ≥ 50 µg/m³ và ≥ 1,5 lần | 0 |
| Nhiệt độ biến động | đổi ≥ 5 °C so với 10-60 phút trước | 0 |
| Độ ẩm biến động | đổi ≥ 25 %RH | 0 |
| Áp suất biến động | đổi ≥ 3 hPa | 0 |
| PM2.5 mức cao (ngưỡng tạm) | PM2.5 > 100 µg/m³ | 5 phút |

- Các luật biến động chỉ xét trạm có số đo trong 30 phút gần nhất, nên trạm OFFLINE không gây báo trùng.
- Ngưỡng là giá trị tạm, chờ chốt (câu hỏi 5 trong docx). Sửa trong file YAML rồi `docker compose restart grafana`.
- **Chưa có kênh gửi thông báo** (email/Telegram/Zalo/webhook). Hiện cảnh báo chỉ hiện trong Grafana.

## Hành vi chính
- Chống trùng: khóa (station_code, param_code, measured_at), `ON CONFLICT DO NOTHING` (đối tác hiệu chỉnh giá trị cùng thời điểm sẽ KHÔNG được cập nhật).
- Giá trị không hợp lệ (NaN, chuỗi rác) lưu NULL; chỉ số có thời điểm đo rác bị bỏ riêng, không bỏ cả trạm.
- Bản gốc (`raw_responses`) và lịch sử kết nối (`station_status`) chỉ ghi khi dữ liệu đổi.
- Lỗi mạng/5xx: retry backoff 2/4/8 giây; 429: chờ theo Retry-After; 401/403: dừng chu kỳ và ghi `last_error`.
- DB sập: poller không chết, chu kỳ sau tự kết nối lại.
- Trạng thái màu: xanh = ONLINE và có số đo trong 15 phút; cam = ONLINE nhưng dữ liệu cũ; đỏ = OFFLINE.

## Giới hạn đã biết
- Trạm test CENVI-LC-DUSTROID-01 đã OFFLINE từ 14:48 (giờ VN) ngày 30/11/2026 nên dữ liệu đứng yên; pipeline vẫn poll bình thường.
- Tần suất cập nhật thật của trạm và rate limit chính thức chưa biết (xem docx kế hoạch).
- Grafana cho xem ẩn danh (Viewer) vì chỉ bind localhost. Muốn mở ra ngoài phải tắt `GF_AUTH_ANONYMOUS_ENABLED` và đặt reverse proxy + TLS.
