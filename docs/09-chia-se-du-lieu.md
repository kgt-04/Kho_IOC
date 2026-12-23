# 09. Chia sẻ dữ liệu ra ngoài

Hiện dùng cách đơn giản nhất: **gửi tay file zip** (luồng [04](04-dong-bo-analytics.md) tự đóng lại sau mỗi lần đồng bộ).

`data/giao-doi-tac/du-lieu-ioc-lao-cai-moi-nhat.zip`: 10 bộ, 154 bảng, mỗi bảng một CSV UTF-8, kèm `README.txt` (thời điểm đóng gói). Chỉ bản mới nhất. Chưa gồm ngân sách theo xã, IoT, camera.

Trước khi gửi:
- Đã bỏ cột họ tên, CCCD, điện thoại, email, địa chỉ hộ kinh doanh, tọa độ điểm ATTP. Còn cột `dia_chi` của cơ sở công (chợ, trường, điểm du lịch, hạ tầng, khu công nghiệp); đối tác ngoài cơ quan nhà nước thì rà lại.
- Zip lấy dữ liệu của lần đồng bộ gần nhất; kiểm `README.txt` xem đã đúng ngày.
- Không gửi dump gốc, `.env`, `secret-*.yaml`, file trong `data/tai-khoan/`.

## Các cách khác (đã dựng, chưa mở ra ngoài)

| Cách | Trạng thái |
|---|---|
| API `/data/v1/` cổng 8491 (mã Bearer theo đơn vị) | chạy, nghe `0.0.0.0`, chưa cấp mã. Chi tiết [04](04-dong-bo-analytics.md) |
| Cổng chia sẻ file `ioc-share-portal` (:8100, profile `share`) | chạy, chưa có tài khoản. Đăng nhập theo đội, mỗi tài khoản chỉ thấy thư mục được cấp, nhật ký vào/ra từng lần tải (chuỗi băm, ghi ở `data/share-state/`). File để ở `data/share/`. Tạo tài khoản: `docker exec -it ioc-share-portal python /app/server.py adduser <tên> [--admin]`. IP thật chỉ ghi đúng khi đi qua proxy (`PORTAL_TRUST_PROXY=1`) |
| LAN | cần mở firewall cổng 8491 cho dải `10.161.10.0/23` bằng quyền admin: `scripts/setup/mo-cong-lan-8491.ps1` (chưa chạy; `-Remove` để gỡ). Chứng chỉ gateway có IP `10.161.10.54`; đổi IP thì cấp lại |
| Tunnel (Cloudflare quick tunnel qua `--protocol http2`; mạng công ty chặn UDP) | đã thử được, đã dừng. Địa chỉ đổi mỗi lần; mã trong header là lớp bảo vệ duy nhất |

Máy UAT không chạy 24/7 ổn định (Windows tự khởi động lại, Docker cần đăng nhập). Cần lấy bất kỳ lúc nào thì chuyển các service trên sang máy Linux/VM luôn bật.

Nơi lưu dữ liệu đưa ra ngoài: không dùng SFTP backup (`ioc-backup-ro`, tài khoản chỉ đọc, chứa dump gốc và file cấu hình bí mật). Đưa lên cloud ngoài nước (Azure/SharePoint) cần pháp chế và an ninh thông tin duyệt (dữ liệu hành chính; Nghị định 13/2023 về dữ liệu cá nhân).
