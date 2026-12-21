# Cổng quản trị gateway (`/quan-tri/`)

Giao diện web để **quản lý gateway** thay cho dòng lệnh: cấp và thu hồi mã đơn vị, xem thống kê theo đơn vị, lưu lượng qua gateway, route và hạn mức, tình trạng các thành phần.
Mã: `src/ingest_api/admin_api.py`, `admin_stats.py`, `admin_page/`; cấu hình: `infra/gateway/public-routes.conf`, `nginx.conf`. Hướng dẫn gateway: [gateway](gateway.md).

## 1. Mở trang

| Cách | Địa chỉ |
|---|---|
| HTTPS (khuyên dùng, máy khác gọi được khi `GATEWAY_BIND=0.0.0.0`) | `https://127.0.0.1:8490/quan-tri/` |
| HTTP trên chính máy này | `http://127.0.0.1:8090/quan-tri/` |

Trình duyệt hỏi mật khẩu: user `ioc`, mật khẩu `GATEWAY_UI_PASSWORD` trong `.env`. **Khác `/trang-thai/`, cổng quản trị luôn hỏi mật khẩu**, kể cả HTTP trên máy này.

## 2. Năm tab (tab **Đồng bộ dữ liệu**: xem [dong-bo-analytics-va-api-du-lieu](dong-bo-analytics-va-api-du-lieu.md))

| Tab | Làm được | Nguồn dữ liệu |
|---|---|---|
| **Đơn vị và mã** | Xem mọi mã (id, nguồn, đơn vị, ngày tạo, hiệu lực/thu hồi); **cấp mã mới** (chọn nguồn có hợp đồng, nhập tên đơn vị; mã hiện **một lần**); **thu hồi** (hiệu lực ngay, có hỏi xác nhận); số lần gọi 24 giờ, kết quả 7 ngày (`complete`, `staged`, `quarantined`, `rejected`, `denied`), lần cuối và file cuối | `data/ingest/tokens.json`, `access.log.jsonl` |
| **Lưu lượng** | 24 giờ gần nhất: số yêu cầu, bị hạn mức (429), từ chối 401/403, lỗi 5xx, độ trễ p50/p95, theo nhóm route, theo mã trạng thái, IP gọi nhiều nhất, theo giờ | nhật ký JSON của Nginx (`data/gateway-log/access-YYYY-MM-DD.jsonl`) |
| **Route và hạn mức** | Bảng route (phương thức, có hỏi mật khẩu không, dịch vụ phía sau, cỡ body tối đa, vùng hạn mức · tốc độ · burst), các vùng hạn mức, số kết nối tối đa mỗi IP. **Chỉ xem** | đọc thẳng `nginx.conf`, `public-routes.conf`, `server-common.conf` đang chạy |
| **Đồng bộ dữ liệu** | Trạng thái token (còn mấy giờ) + ô dán token mới; từng bảng đang theo dõi (lần kiểm cuối, lần đổi cuối, số lần kiểm liên tiếp không đổi, tần suất đổi); các lần chạy; **nhật ký từng lần kiểm, kể cả "không đổi"**; bộ dữ liệu đang phục vụ qua API | `data/sync/state.sqlite` |
| **Tình trạng** | Kết nối TCP tới ingest-api, gateway, DB nguồn qua gateway (5432), MediaMTX; dung lượng ổ đĩa; số file cách ly và chờ đủ bộ. Không gọi API đối tác (tránh tốn hạn mức) | kiểm tra TCP trực tiếp |

## 3. Bảo mật (hai lớp, và không có đường vòng)

1. **Nginx luôn hỏi mật khẩu** (`auth_basic` cố định, không phụ thuộc `$gw_realm`). Thiếu file mật khẩu thì Nginx lỗi chứ không mở.
2. **Khóa nội bộ `X-Admin-Key`:** Nginx gắn khóa từ `infra/gateway/secrets/admin-proxy.conf` (ghi đè mọi giá trị client tự gửi); ingest-api so với `ADMIN_PROXY_KEY` (so sánh hằng thời gian).
   Container khác trong mạng Docker gọi thẳng `ingest-api:8000/quan-tri/` sẽ nhận 403. **Chưa đặt khóa thì quản trị tắt** (503), không phải mở.
3. **Chống gửi chéo trang:** thao tác ghi (POST) đòi header `X-Quan-Tri: 1` và `Content-Type: application/json` (trình duyệt không gửi chéo trang được nếu không qua preflight).
4. Dữ liệu vào được kiểm: nguồn chỉ `[a-z0-9_]` và phải có hợp đồng `data/contracts/<nguồn>.yml`; tên đơn vị 1 đến 60 ký tự; body tối đa 4 KB; chỉ GET/HEAD/POST.
5. Giao diện dựng DOM bằng `textContent`, không gán `innerHTML`, nên tên đơn vị hay nội dung nhật ký không chèn được mã.
6. Mã kích hoạt **không lưu dạng gốc** (chỉ băm sha256). Mọi cấp/thu hồi ghi vào `data/ingest/access.log.jsonl` kèm `actor` (user đăng nhập, lấy từ Nginx chứ không từ client).

## 4. Cài đặt lần đầu (hoặc trên máy mới)

```bash
bash scripts/setup/generate-gateway-certs.sh [tên-hoặc-IP-máy-chủ ...]   # sinh chứng chỉ, mật khẩu, ADMIN_PROXY_KEY, thư mục nhật ký
docker compose --profile lakehouse up -d --no-deps gateway ingest-api    # áp dụng (tạo lại 2 container, mất vài giây)
bash scripts/tests/test-gateway-quan-tri.sh                              # kiểm: phải 38 đạt, 0 lỗi
```

Script sinh `ADMIN_PROXY_KEY` vào `.env` (chỉ khi chưa có), `infra/gateway/secrets/admin-proxy.conf` và thư mục `data/gateway-log/` (mode 777: Nginx ghi file, ingest-api xóa file cũ).

## 5. Biến môi trường

| Biến | Mặc định | Ý nghĩa |
|---|---|---|
| `ADMIN_PROXY_KEY` | sinh tự động | khóa Nginx → ingest-api; rỗng = tắt cổng quản trị |
| `GATEWAY_LOG_KEEP_DAYS` | 14 | số ngày giữ nhật ký JSON của gateway (tự xóa file cũ hơn, kiểm mỗi giờ khi có người mở tab Lưu lượng) |
| `GATEWAY_UI_PASSWORD` | sinh tự động | mật khẩu user `ioc` |

## 6. Việc thường làm

| Việc | Cách |
|---|---|
| Cấp mã cho đơn vị mới | tab **Đơn vị và mã** → chọn nguồn, nhập tên → **Cấp mã mới** → chép mã ngay (không xem lại được) → gửi cho đơn vị cùng `--ca ca.crt` của tool thu thập |
| Thu hồi mã bị lộ | bấm **Thu hồi** ở dòng tương ứng; thử gọi lại sẽ nhận 403 |
| Đơn vị báo "bị chặn" | tab **Lưu lượng**: xem 429 (vượt hạn mức) hay 401/403 (sai/thu hồi mã); tab **Đơn vị và mã**: xem kết quả 7 ngày của mã đó |
| Đổi hạn mức | sửa `infra/gateway/nginx.conf` (vùng `limit_req_zone`) hoặc `public-routes.conf` (`burst`), rồi `docker exec ioc-gateway sh -c 'nginx -t && nginx -s reload'`; tab **Route và hạn mức** phản ánh ngay |
| Đổi mật khẩu | sửa `GATEWAY_UI_PASSWORD` trong `.env`, chạy lại `generate-gateway-certs.sh` (cấp lại cả chứng chỉ máy chủ), `nginx -s reload` |
| Xoay khóa nội bộ | xóa dòng `ADMIN_PROXY_KEY` trong `.env`, chạy lại `generate-gateway-certs.sh`, áp dụng bằng `up -d --no-deps gateway ingest-api` |
| Xem nhật ký thô | `data/gateway-log/access-YYYY-MM-DD.jsonl` (mỗi dòng một yêu cầu, không có Authorization/khóa, đã cắt query string) |

## 7. Giới hạn đã biết

- Một tài khoản dùng chung (`ioc`) cho mọi người quản trị; nhật ký ghi `actor=ioc`. Muốn phân quyền theo người cần SSO hoặc nhiều tài khoản `htpasswd`.
- Hạn mức **chỉ xem**, chưa sửa được trên giao diện (sửa cấu hình rồi reload; tránh để giao diện ghi vào file cấu hình của cổng).
- Hạn mức theo IP đếm chung khi mọi yêu cầu đi qua cùng một IP nội bộ (ví dụ `172.26.0.1` từ máy chủ).
- Thống kê lưu lượng đọc tối đa 24 MB nhật ký mỗi ngày; nhật ký chỉ có từ lúc bật tính năng này.
- Giờ trong biểu đồ theo giờ địa phương của ingest-api (`TZ +07`); Nginx ghi giờ UTC.
- Test tích hợp `test-gateway-quan-tri.sh` tạo một mã thử rồi thu hồi ngay (để lại 2 dòng nhật ký `token_created`/`token_revoked`).
