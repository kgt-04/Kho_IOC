# Mở cổng cho bên ngoài lấy dữ liệu

Mục tiêu: BE/app của đơn vị khác gọi API lấy dữ liệu địa bàn (chợ, cầu, xăng dầu, BTS, sạt lở, du lịch...) bất kỳ lúc nào, mỗi đơn vị một mã riêng, thu hồi được, có nhật ký ai gọi gì.

## 1. Cổng nào mở, cổng nào không

| Cổng (host) | Phục vụ | Mở ra ngoài? |
|---|---|---|
| **8491 HTTPS** | **CHỈ `/data/v1/...`** (API dữ liệu). Mọi đường dẫn khác trả 404 | **Có, đây là cổng duy nhất nên mở** |
| 8490 HTTPS | `/data/`, nhưng kèm `/quan-tri/` (cấp, thu hồi mã, dán token), `/trang-thai/`, `/video/`, `/ingest/` | Không. Chỉ dùng trong mạng nội bộ |
| 8090 HTTP | như 8490, không mã hóa | Không (chỉ 127.0.0.1) |
| 8088 Superset, 8085 Airflow, 8443 Trino, 8585 OpenMetadata, 12535 S3 admin, 8100 cổng file | giao diện nội bộ | Không |

Cổng 8491 được thêm vì 8490 dùng chung bộ route với trang quản trị: mở 8490 ra mạng là lộ luôn trang cấp mã, chỉ còn mật khẩu bảo vệ.

## 2. Bật cổng 8491

```powershell
# 1) Cấp lại chứng chỉ có đúng tên/IP mà bên ngoài sẽ gọi (CA giữ nguyên, chạy trong container vì server.key thuộc root)
docker run --rm -v "${PWD}:/r" -w /r alpine:3.20 sh -c "apk add -q bash openssl && bash scripts/setup/generate-gateway-certs.sh data.ten-mien.vn 10.1.2.3"
# 2) Bind 8491 ra mạng: thêm vào .env  GATEWAY_DATA_BIND=0.0.0.0   (mặc định 127.0.0.1, chỉ máy này)
docker compose --profile lakehouse up -d --no-deps gateway
# 3) Windows Firewall: chỉ cho dải IP của đơn vị gọi vào, không mở cho mọi nơi
New-NetFirewallRule -DisplayName "IOC data API 8491" -Direction Inbound -Protocol TCP -LocalPort 8491 -Action Allow -RemoteAddress 10.0.0.0/8
```

Bên gọi tin chứng chỉ bằng `infra/gateway/secrets/ca.crt` (`curl --cacert ca.crt`), hoặc dùng chứng chỉ do CA công cấp thì không cần file này.

## 3. Cấp mã cho từng đơn vị
Cổng quản trị (mạng nội bộ, `https://127.0.0.1:8490/quan-tri/`, user `ioc` + `GATEWAY_UI_PASSWORD`) → tab **Đơn vị và mã** → nguồn `api:<bộ>` (vd. `api:xang_dau`, `api:cho`, `api:ha_tang`) + tên đơn vị → chép mã (hiện một lần). Mỗi mã chỉ đọc đúng bộ được cấp. Thu hồi ở cùng chỗ, hiệu lực ngay.

```bash
curl --cacert ca.crt -H "Authorization: Bearer $MA" https://data.ten-mien.vn:8491/data/v1/xang_dau/manifest
curl --cacert ca.crt -H "Authorization: Bearer $MA" "https://data.ten-mien.vn:8491/data/v1/xang_dau/changes?since=19"
```
Cách gọi (manifest, tải bảng, chỉ phần thay đổi, ETag, 410 tải lại) xem [dong-bo-analytics-va-api-du-lieu.md](dong-bo-analytics-va-api-du-lieu.md) mục 5. Hạn mức 5 yêu cầu/giây/mã và 10 yêu cầu/giây/IP (vượt trả 429). Mọi lần gọi có nhật ký (`docker logs ioc-gateway`, tab Đơn vị và mã).

Các bộ có API: `xang_dau`, `cho`, `cau_duong`, `attp`, `ha_tang`, `dia_gioi`, `thien_tai`, `du_lich_van_hoa`, `co_so_xa_hoi`, `san_pham_khu_cn`. Bộ `ngan_sach` (thu, chi theo xã) **không** có API, chỉ dùng cho dashboard.

## 4. Ba cách đưa cổng 8491 tới bên gọi

| Cách | Khi nào | Lưu ý |
|---|---|---|
| **A. VPN hoặc mạng nội bộ công ty** (khuyên dùng khi bên gọi cùng tổ chức) | BE ở cùng mạng/VPN | Không lộ ra Internet. Bind `0.0.0.0` + firewall theo dải IP như mục 2 |
| **B. Tunnel** (Cloudflare Tunnel, Tailscale) | Bên gọi ở ngoài, máy này không có IP công cộng | Không mở cổng vào máy. Trỏ tunnel tới `https://127.0.0.1:8491` (bỏ kiểm tra chứng chỉ phía tunnel, hoặc dùng `originServerName`). Cần tài khoản dịch vụ tunnel. IP bên gọi trong nhật ký sẽ là IP tunnel, cần cấu hình header gốc nếu muốn ghi đúng |
| **C. Mở cổng trên router (port-forward)** | Không khuyên dùng | Cổng 8491 trở thành mục tiêu quét Internet trực tiếp vào máy cá nhân chạy cả hệ thống dữ liệu |

## 4b. Không có quyền admin trên máy (trường hợp thực tế của máy UAT này)
Không thể tạo rule Windows Firewall, nên dùng một trong hai cách sau, cả hai không cần admin:
1. **Thử LAN trước, không cần làm gì thêm:** Docker Desktop thường tự có rule cho phép kết nối vào cổng nó publish. Từ máy kia chạy `curl.exe -k https://<IP máy UAT>:8491/health`. Trả `ok` là dùng được ngay (IP và tên máy đã có trong chứng chỉ). Treo hoặc timeout thì firewall đang chặn, chuyển sang cách 2 (hoặc nhờ IT mở cổng TCP 8491 cho dải IP đơn vị gọi).
2. **Cloudflare quick tunnel (không cần admin, không cần tài khoản):** máy UAT chủ động nối ra Internet nên không phải mở cổng nào. Tải `cloudflared-windows-amd64.exe` từ trang release chính thức của Cloudflare, kiểm tra chữ ký (`Get-AuthenticodeSignature`), rồi chạy
   `cloudflared.exe tunnel --url https://127.0.0.1:8491 --no-tls-verify`
   Lệnh in ra địa chỉ `https://<ngẫu nhiên>.trycloudflare.com` có chứng chỉ hợp lệ; bên gọi dùng địa chỉ đó thay `https://<IP>:8491`, header vẫn `Authorization: Bearer <mã>`. Địa chỉ **đổi mỗi lần chạy lại**, không có cam kết hoạt động của Cloudflare với quick tunnel, và đây là **mở public** (cổng 8491 chỉ có `/data/`, mã trong header là lớp bảo vệ duy nhất). Muốn địa chỉ cố định thì cần tài khoản Cloudflare và named tunnel. Kiểm tra chính sách mạng công ty có cho phép chạy tunnel không trước khi dùng.

## 5. Trước khi mở cho đơn vị đầu tiên
- **Máy này không chạy 24/7 ổn định** (Windows Update tự khởi động lại, Docker Desktop chỉ lên khi có người đăng nhập, RAM trống rất ít). Nếu bên ngoài cần lấy bất kỳ lúc nào, nên chuyển đúng stack này sang một máy Linux hoặc VM luôn bật.
- **Dữ liệu xuất ra:** bản xuất tự bỏ điện thoại, email và mọi cột định danh cá nhân (họ tên và CCCD bí thư, trưởng thôn, người đại diện, chủ cơ sở, giám đốc, hiệu trưởng, số nhà), bỏ thêm địa chỉ và tên hộ kinh doanh ở bộ `attp`, địa chỉ hộ dân ở bộ `thien_tai`. Địa chỉ của tổ chức công (di tích, bưu cục, cửa hàng xăng dầu, nhà thuốc) vẫn có. Cấu hình ở `src/data_loader/analytics_sync/export.py` (`PERSON`) và `watchlist.json` (`export.exclude_columns`).
- **Đơn vị nhận cần có căn cứ** (văn bản của chủ dữ liệu) trước khi cấp mã. Dữ liệu là của tỉnh, không phải của đội dựng hệ thống.
- **Bản xuất cũ** (tạo trước khi có bộ lọc cá nhân mới) phải dựng lại: xóa `data/export/` rồi chạy `python -m analytics_sync.run --mode export` trong `/opt/loader` của container Airflow. Chưa làm thì **chưa cấp mã cho ai**.
- **Token analytics hết hạn mỗi 24 giờ** và phải dán tay (ở cổng quản trị hoặc `scripts/tools/sync-dat-token.ps1`). Hết hạn thì dữ liệu API đứng ở bản cũ, không mất.
