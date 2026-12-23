# Cổng chia sẻ dữ liệu cho đội khác (đăng nhập, tải file, nhật ký vào/ra)

Một app web nhỏ (`src/share_portal/server.py`, chỉ dùng thư viện chuẩn Python, container `ioc-share-portal`, 192 MB RAM) cho đội khác **đăng nhập, xem danh sách và tải file** bất cứ lúc nào, trong khi mọi lần vào/ra đều được ghi nhật ký. Thư mục chia sẻ gắn **chỉ đọc**, app không có chức năng tải lên.

## 1. Bật và quản lý người dùng

```powershell
mkdir data\share, data\share-state                      # trên Linux: chown 1000:1000 data/share-state
docker compose --profile share up -d share-portal       # mặc định chỉ nghe 127.0.0.1:8100

docker exec -it ioc-share-portal python /app/server.py adduser quan_tri --admin --team IOC
docker exec -it ioc-share-portal python /app/server.py adduser doi_a --team "Đội A" --allow mart_chi_tieu,mart_dieu_hanh
docker exec    ioc-share-portal python /app/server.py list
docker exec -it ioc-share-portal python /app/server.py passwd doi_a      # cấp lại mật khẩu
docker exec    ioc-share-portal python /app/server.py disable doi_a      # khóa ngay (enable để mở lại)
```
- Mật khẩu chỉ hiện **một lần** lúc tạo; trong file chỉ lưu băm (PBKDF2-SHA256, 200.000 vòng). Gửi mật khẩu cho đội kia bằng kênh khác với kênh gửi đường dẫn.
- `--allow` là danh sách thư mục con của `data/share` mà đội đó được vào (`'*'` là tất cả). **Không có `--allow` thì không có quyền nào.** Người dùng chỉ thấy thư mục và file trong phạm vi của họ; vào đường dẫn khác nhận 404 và bị ghi nhật ký `denied`.
- Mở trang: http://127.0.0.1:8100 (đăng nhập quản trị để xem **Nhật ký** ở thanh trên).

## 2. Đưa dữ liệu vào để chia sẻ

Chép (hoặc xuất) file vào `data/share/<thư_mục_theo_đội_hoặc_chủ_đề>/`. **Không đưa vào đây:**
- Bản dump gốc `ioc_laocai-*.dump` (còn cột cá nhân), file `secret-*.yaml`, `.env`, khóa, chứng chỉ.
- Dữ liệu chưa bỏ cột cá nhân. Chỉ chia sẻ bảng `mart_*` hoặc `silver` (đã loại cột cá nhân) hoặc bản đã chạy `post_restore_sanitize.sql`.
- Dữ liệu chưa được chủ dữ liệu (tỉnh) đồng ý cho đội kia dùng.

Người tải bấm **SHA-256** cạnh file rồi so với `sha256sum` sau khi tải để chắc file không hỏng. Tải lớn có thể tiếp tục khi đứt (hỗ trợ `Range`, ví dụ `curl -C - -b cookie ...`).

## 3. Nhật ký vào/ra (phần quan trọng nhất)

Ghi tại `data/share-state/audit-YYYY-MM-DD.jsonl`, mỗi dòng một sự kiện JSON, giờ Việt Nam:

| Sự kiện | Ý nghĩa |
|---|---|
| `login_ok`, `login_fail` (kèm `reason`), `login_locked`, `logout` | Đăng nhập, sai mật khẩu/không có user/user bị khóa, bị khóa do thử sai nhiều, đăng xuất |
| `list`, `checksum` | Xem thư mục, tính SHA-256 |
| `download_start`, `download_end` | Bắt đầu tải (file, kích thước, vùng Range) và kết thúc (số byte thực gửi, `complete`/`aborted`/`short`, số giây) |
| `denied` | Truy cập khi chưa đăng nhập, ngoài phạm vi, không phải quản trị, yêu cầu từ trang khác |
| `busy`, `download_range_invalid` | Quá số lượt tải đồng thời, Range sai |
| `admin_adduser/passwd/disable/enable`, `audit_export`, `server_start/stop` | Thao tác quản trị và vòng đời máy chủ |

Mỗi bản ghi có `user`, `ip`, `ua` (trình duyệt/công cụ), `path`.

- **Xem:** trang **Nhật ký** (quản trị, lọc theo user và sự kiện, tải file thô theo ngày) hoặc `docker exec ioc-share-portal tail -n 50 /state/audit-$(date +%F).jsonl`.
- **Chống sửa:** mỗi dòng chứa `prev` là SHA-256 của dòng liền trước (nối cả qua ngày). Kiểm bằng `docker exec ioc-share-portal python /app/server.py verify-log`. Đã thử: sửa một dòng hoặc xóa một dòng giữa chừng thì báo `ĐỨT CHUỖI` kèm file và số dòng.
- **Giới hạn của chuỗi băm:** cắt bỏ **đuôi** file thì không phát hiện được. Muốn chống cả điều đó, định kỳ chép `data/share-state/audit-*.jsonl` sang nơi người quản trị khác giữ (hoặc ghi lại giá trị "Băm cuối" mà `verify-log` in ra mỗi ngày vào nơi khác).
- **IP thật:** nếu truy cập trực tiếp qua Docker Desktop, mọi yêu cầu hiện cùng một IP cổng ảo (`172.18.0.1`). Muốn ghi đúng IP người dùng thì phải đi qua proxy/tunnel chạy **trên chính máy này** (xem mục 4) và đặt `PORTAL_TRUST_PROXY=1`. Chỉ bật khi cổng 8100 không mở trực tiếp cho ai (để họ không giả được header `X-Forwarded-For`).

## 4. Mở cho đội khác truy cập từ bên ngoài

**Đừng chuyển cổng (port-forward) từ router thẳng vào máy này** và đừng đặt `PORTAL_BIND=0.0.0.0` trên mạng không tin cậy: HTTP thuần gửi mật khẩu và file dạng rõ, máy Windows này còn chạy cả stack dữ liệu. Chọn một trong các cách (theo thứ tự nên dùng):

1. **VPN công ty hoặc cùng mạng nội bộ.** Đặt `PORTAL_BIND` là IP LAN của máy (không phải `0.0.0.0`), mở **một** quy tắc tường lửa chỉ cho dải IP của đội kia vào cổng 8100. Chưa có HTTPS, nên chỉ dùng trong mạng tin cậy.
2. **Tunnel đi ra (Cloudflare Tunnel hoặc Tailscale Funnel/Serve).** Tiến trình tunnel chạy **như chương trình Windows** trên máy này, kết nối tới `http://127.0.0.1:8100`. Không phải mở cổng nào vào máy, có HTTPS, và có thể đặt thêm lớp đăng nhập (Cloudflare Access: giới hạn theo email công ty). Đặt `PORTAL_TRUST_PROXY=1` và `PORTAL_SECURE_COOKIE=1` trong `.env`, rồi `docker compose --profile share up -d share-portal`.
3. **Reverse proxy có HTTPS (Caddy/nginx) chạy trên máy này** nếu có IP công cộng và tên miền. Giới hạn IP nguồn ở proxy, `PORTAL_TRUST_PROXY=1`, `PORTAL_SECURE_COOKIE=1`.

Trước khi mở ra ngoài, làm lần lượt: (a) chỉ để dữ liệu đã được duyệt vào `data/share`; (b) mỗi đội một tài khoản với `--allow` hẹp nhất; (c) kiểm `verify-log` và xem trang Nhật ký đã ghi IP đúng chưa.

## 5. Chạy 24/7 trên máy này: những điều cần biết

Đây là máy Windows làm việc chứ không phải máy chủ. Các điểm sẽ làm cổng "không phải lúc nào cũng lên":
- **Windows Update khởi động lại máy**, và Docker Desktop thường chỉ lên sau khi có người đăng nhập. Container đã có `restart: unless-stopped` nên tự lên theo Docker, nhưng nếu máy dừng ở màn hình đăng nhập thì cổng vẫn tắt.
- **Chế độ ngủ:** `powercfg /change standby-timeout-ac 0` và `powercfg /change hibernate-timeout-ac 0` để máy cắm điện không ngủ.
- **RAM:** khi chạy cả stack, Windows chỉ còn khoảng 0,6 GB trống; cổng chỉ dùng thêm khoảng 15–20 MB (đo thực tế 13,7 MB lúc rảnh) nhưng máy đã rất sát giới hạn.
- Vì vậy nếu đội khác cần lấy dữ liệu **thật sự mọi lúc**, nên chuyển đúng service này sang một máy Linux/VM luôn bật. Chỉ cần chép `src/share_portal`, `docker-compose.yml`, thư mục `data/share` và `data/share-state` rồi chạy `docker compose --profile share up -d share-portal`; không phải cài gì thêm.

## 6. Giới hạn đã biết

- Chưa có đổi mật khẩu tự phục vụ và chưa có xác thực hai lớp (MFA); quản trị cấp lại mật khẩu bằng `passwd`. Nếu cần MFA thì đặt Cloudflare Access hoặc proxy có SSO phía trước.
- Phiên đăng nhập lưu trong bộ nhớ: khởi động lại container thì mọi người phải đăng nhập lại (hết hạn sau 8 giờ).
- Khóa đăng nhập tính theo cặp (IP, user) 5 lần/15 phút. Khóa theo riêng IP (30 lần) và riêng user (20 lần) ở ngưỡng cao hơn để một người gõ sai không khóa cả cơ quan dùng chung IP.
- Tối đa 4 lượt tải đồng thời (`PORTAL_MAX_DOWNLOADS`); lượt thứ 5 nhận 503 và bị ghi `busy`.
- Không hỗ trợ `HEAD`, không có tải thư mục dạng zip.
