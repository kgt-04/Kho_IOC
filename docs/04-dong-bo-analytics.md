# 04. Đồng bộ analytics.laocai.gov.vn → kho → zip giao đối tác

Nguồn: `analytics.laocai.gov.vn` (API, **chỉ đọc**, cần token của một tài khoản quản trị, sống ~24 giờ). Code: `src/data_loader/analytics_sync/`. DAG: `dong_bo_analytics`, cron `30 9,17 * * *` (09:30 và 17:30 giờ VN).

## Dữ liệu lấy

`analytics_sync/watchlist.json`: 10 nhóm, 37 CSDL cấp tỉnh (chợ, cầu đường, an toàn thực phẩm, xăng dầu, hạ tầng, địa giới, thiên tai, du lịch văn hóa, cơ sở xã hội, sản phẩm khu công nghiệp) = 154 bảng, ~103 nghìn dòng; cộng thu và chi ngân sách theo xã/phường (~199 CSDL xã gom bằng `database_prefixes`, ~1.584 bảng).

- **Raw không chứa cột cá nhân** (email, điện thoại, họ tên, CCCD, người đại diện, giám đốc/hiệu trưởng, số nhà, fax...): `lakeio.safe_columns` lọc khi nạp, `lakeio.ensure` tự gỡ cột cũ còn sót. Test `assert_no_pii_columns` chặn `core_silver_dwh` nếu raw có cột trong sổ PII. Dòng vẫn băm trên nội dung đủ nên dò đổi/xóa không ảnh hưởng.
- Chỉ giữ **bản mới nhất** (`keep_deleted: false`): dòng bị sửa/xóa ở nguồn bị thay/xóa hẳn, không giữ lịch sử.
- **Không lấy** CSDL dữ liệu cá nhân (khai sinh/khai tử, hộ tịch, khám chữa bệnh, người có công, cán bộ, hội viên, ...); test báo lỗi nếu ai thêm nhầm. Không có bản đồ điểm hộ kinh doanh ATTP.
- Chưa lấy ~4.185 CSDL nhân theo từng xã ngoài ngân sách.

## Chạy

```
dong_bo ──▶ dong_goi_zip
        └─▶ silver_va_mart
```

| Task | Việc |
|---|---|
| `dong_bo` | `analytics_sync.run`: lần 09:30 chế độ `verify` (tải đủ, so từng dòng); lần 17:30 chế độ `check` (so dấu vân tay, chỉ tải bảng đổi). Tự thử lại 3 lần cách 20 phút. Hết token thì lỗi rõ, dữ liệu cũ giữ nguyên |
| `dong_goi_zip` | đóng `data/giao-doi-tac/du-lieu-ioc-lao-cai-moi-nhat.zip` (mỗi bảng một CSV UTF-8 + `README.txt`; **ghi đè**, chỉ một bản, tự xóa bản theo ngày giờ cũ) |
| `silver_va_mart` | `dbt build` silver `stg_analytics_*` và `mart_dia_ban` |

Đích raw: `iceberg.raw.ext_sync__<csdl>__<bảng>`. Trạng thái: `data/sync/state.sqlite` (không chạy hai lượt đồng thời). Nhật ký từng lần kiểm có trong tab Đồng bộ của cổng quản trị.

## `mart_dia_ban` (dashboard "8. Địa bàn")

`attp`, `bts`, `cau`, `cho`, `dan_cu`, `diem`, `du_lich`, `sat_lo`, `xang_dau`, `thu_ngan_sach`, `chi_ngan_sach`. Bản đồ điểm: `diem` (~6.700 điểm có tọa độ hợp lệ trong biên Lào Cai). Silver `stg_analytics_ngan_sach_thu/chi` đọc `ext_sync__thu_ns__*` và `ext_sync__chi_ns__*` (khai báo trong `models/silver/crawl/_sources_crawl.yml`).

Lưu ý ngân sách: chỉ tiêu chi có cấp bậc, **không cộng các cấp với nhau**; tổng chi NSĐP 2026 ~40 nghìn tỷ cho 99 xã chưa được đối chiếu nghiệp vụ.

## Token (việc tay hằng ngày)

Dán token mới trước 09:30. Hai cách:
1. `https://127.0.0.1:8490/quan-tri/` → tab **Đồng bộ dữ liệu** → dán → Lưu token.
2. Điền `CRAWL_TOKEN` vào `.env`, chạy `scripts/tools/sync-dat-token.ps1`.

Token lưu ở `data/sync/token.json` (gitignore; engine tự bỏ ký tự BOM). Một token dán lúc ~09:00 phủ cả lần 09:30 và 17:30 cùng ngày. Dán trễ thì lần 09:30 vẫn lấy được nếu trước ~10:30 (3 lần thử lại). Không dán token vào chat hay commit.

## API `/data/v1/` cho đối tác (đã gác)

Gateway có API đọc theo mã đơn vị (`Authorization: Bearer <mã>`, ETag, chỉ trả phần thay đổi, 5 yêu cầu/giây/mã) trên cổng 8491, cấp mã ở `/quan-tri/`. Hiện **không cấp mã nào**; đối tác nhận file zip gửi tay. Bản xuất nằm ở `data/export/` (dựng bằng `analytics_sync.run --mode export`, đã lọc cột họ tên, CCCD, điện thoại, email, địa chỉ hộ kinh doanh). Cổng 8491 vẫn nghe `0.0.0.0` (`GATEWAY_DATA_BIND` trong `.env`); đổi về `127.0.0.1` nếu không dùng.

## Chạy tay

```
docker exec -e TZ=Asia/Ho_Chi_Minh -w /opt/loader ioc-airflow /opt/venv/bin/python -u -m analytics_sync.run --mode check   # hoặc verify | export
docker exec -e PYTHONPATH=/opt/loader -e DATA_DIR=/data ioc-airflow /opt/venv/bin/python -m analytics_sync.dong_goi        # chỉ đóng zip
```
