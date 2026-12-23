# Đồng bộ định kỳ từ analytics.laocai.gov.vn và API dữ liệu cho bên ngoài

Mục tiêu: **kéo dữ liệu theo lịch, chỉ ghi phần thay đổi, mọi lần kiểm đều có nhật ký**, rồi **mở cổng cho bên ngoài (BE/app) lấy dữ liệu** qua gateway.
Theo dõi **10 nhóm, 37 CSDL cấp tỉnh, 154 bảng, khoảng 103 nghìn dòng** (xăng dầu, chợ, cầu/đoạn đường/tuyến đường, an toàn thực phẩm, trạm BTS và bưu chính, địa giới hành chính, khu vực sạt lở, du lịch/di tích/thờ tự/lễ hội, cơ sở giáo dục/y tế/dược, OCOP/khu công nghiệp/khu kinh tế). Danh sách ở `src/data_loader/analytics_sync/watchlist.json`. **Cố ý không lấy** CSDL chứa dữ liệu cá nhân (người dùng, khai sinh/khai tử/hôn nhân, khám chữa bệnh, người có công, cán bộ, hội viên...) và chưa lấy 4.185 CSDL nhân theo từng xã/phường. Dòng bị bỏ/sửa ở nguồn bị **xóa hẳn** khỏi lakehouse (`"keep_deleted": false`, chỉ giữ bản mới nhất). Sau mỗi lần đồng bộ DAG dựng lại `tag:crawl` (silver + `mart_dia_ban`) cho dashboard "Địa bàn".
Mã: `src/data_loader/analytics_sync/`, DAG `src/airflow/dags/dong_bo_analytics.py`, API `src/ingest_api/data_api.py`, tab Đồng bộ ở [cổng quản trị](gateway-quan-tri.md).

## 1. Cách hoạt động

```
Airflow dong_bo_analytics (08:00 và 17:00; 08:00 là chế độ verify)
  └─ analytics_sync.run ─ 1 lời gọi/CSDL lấy danh sách bảng ─ dấu vân tay mỗi bảng (số dòng, dung lượng, phiên bản cấu trúc)
        ├─ không đổi ─▶ chỉ ghi sự kiện "không đổi" (không tải gì)
        └─ đổi / verify ─▶ tải bảng ─ băm từng dòng ─ so với lần trước
                 ├─ lakehouse: raw.ext_sync__<csdl>__<bảng>  (chỉ CHÈN dòng mới, ĐÁNH DẤU dòng mất bằng _deleted_at; không ghi đè)
                 ├─ bản xuất cho API: data/export/<bộ>/ (manifest, bảng hiện tại, nhật ký thay đổi)
                 └─ nhật ký: data/sync/state.sqlite + events.jsonl + iceberg.gov.analytics_sync_log
```

- **Không dùng `lastDataUpdatedAt`** để phát hiện thay đổi: trang chạy job làm mới hàng loạt (đo: 94% bảng xăng dầu báo "vừa cập nhật" trong cùng 14 phút) nên mốc này đổi hằng ngày dù dữ liệu không đổi.
- **Dòng "sửa"** được ghi là 1 dòng bị bỏ + 1 dòng mới (bảng nguồn không có khóa chính ổn định).
- Hai bảng nguồn chỉ khác hoa/thường (`tk_XangDau` 231 dòng, `tk_xangdau` 185 dòng) được gán **hai bảng lakehouse riêng** (bảng đến sau có hậu tố băm, tên cố định trong `state.sqlite`).
- Chạy lại an toàn: trước khi chèn luôn loại hash đã có; mất `state.sqlite` thì dựng lại từ chính bảng lakehouse.

## 2. Lịch và tần suất cập nhật của dữ liệu
- Lịch: `0 8,17 * * *` giờ VN (biến `SYNC_CRON`); lúc 08:00 (`SYNC_VERIFY_HOUR`) chạy **verify**: tải đủ các bảng và so nội dung từng dòng (bắt được sửa dòng mà số dòng không đổi).
- Mỗi lần kiểm thường chỉ 2 lời gọi trang. Số liệu hiện có: **số dòng của 102/103 CSDL xăng dầu không đổi trong 13 ngày (08 đến 21/12)**; bảng `ct_SanLuongXangDau` có kỳ báo cáo theo năm; còn lại là danh bạ cửa hàng. Tần suất đổi thực tế **chưa đủ dữ liệu**:
  tab Đồng bộ hiển thị "giờ trung bình giữa 2 lần đổi" từng bảng, tự tính khi có ít nhất 2 lần đổi. Sau 1 đến 2 tuần nên chỉnh lịch theo số đó.

## 3. Token (bạn cấp định kỳ)
Vào cổng quản trị → tab **Đồng bộ dữ liệu** → dán token vào ô → **Lưu token** (kèm refresh token và tên đăng nhập nếu muốn tự làm mới). Token lưu ở `data/sync/token.json` (0600, đã gitignore), không bao giờ hiện lại; trang chỉ báo "còn X giờ" (đỏ khi hết, vàng khi dưới 6 giờ).
Token hết hạn thì task Airflow **lỗi có thông báo rõ** (mã thoát 3) và nhật ký ghi `token_expired`; dán token mới là lần chạy kế tiếp tự chạy tiếp, không mất gì.

## 4. Nhật ký và ghi chú "không đổi"
Mỗi lần kiểm ghi sự kiện cho **từng bảng**, kể cả khi không đổi. Loại sự kiện: `unchanged` (không đổi, kèm "lần kiểm thứ N liên tiếp"), `changed` (+x dòng, -y dòng), `baseline` (nạp nền lần đầu), `content_same` (dấu vân tay đổi nhưng nội dung giữ nguyên), `table_new`, `table_dropped`, `structure_changed`, `db_missing`, `db_resolved` (CSDL bị tạo lại với id mới), `token_expired`, `error`, `export`.
Xem ở tab Đồng bộ (có ô ẩn/hiện dòng "không đổi"), hoặc truy vấn `iceberg.gov.analytics_sync_log` bằng Trino.

## 5. API cho BE lấy dữ liệu
Địa chỉ: `https://<máy chủ>:8490/data/v1/xang_dau/...` (thử cục bộ: `http://127.0.0.1:8090/data/v1/xang_dau/...`). Chỉ đọc, header `Authorization: Bearer <mã>`.
**Cấp mã:** cổng quản trị → tab Đơn vị và mã → nguồn `api:xang_dau` + tên đơn vị (ví dụ "BE app") → chép mã (hiện một lần). Thu hồi cũng ở đó, hiệu lực ngay. Mã tải file không đọc được API này và ngược lại.

| Đường dẫn | Trả về |
|---|---|
| `GET /data/v1/xang_dau/manifest` | `version`, `updated_at`, danh sách bảng: `rows`, `version`, `etag`, `columns`, `contact_columns_excluded` |
| `GET /data/v1/xang_dau/tables/<id>?format=ndjson\|json\|csv&limit=&offset=` | dữ liệu **hiện tại** của bảng; mỗi dòng có `_row_id`; ETag, `304` nếu `If-None-Match` khớp |
| `GET /data/v1/xang_dau/changes?since=<version>` | **chỉ phần thay đổi** sau phiên bản đó: `tables.<id>.added` (dòng) và `removed` (`_row_id`); `410` + `full_reload` nếu quá cũ |

`<id>` là `xd_chinh.ct_cuahangxangdau`, `xd_chinh.ct_sanluongxangdau`, `xd_mo.tbl_mo_thongtin_cuahang_xangdau`, ... (xem manifest). Cách BE nên gọi:
1. Lần đầu: đọc `manifest`, tải từng bảng (`format=json` hoặc `ndjson`), lưu `manifest.version`.
2. Định kỳ (ví dụ mỗi 5 đến 15 phút): `GET changes?since=<version đã lưu>`; rỗng thì không có gì mới; có thì áp `added` (thêm theo `_row_id`) và `removed` (xóa theo `_row_id`), rồi lưu `version` mới.
3. Gặp `410`: tải lại toàn bộ bảng.

```bash
curl -H "Authorization: Bearer $MA" https://<máy chủ>:8490/data/v1/xang_dau/manifest
curl -H "Authorization: Bearer $MA" "https://<máy chủ>:8490/data/v1/xang_dau/changes?since=19"
```
Hạn mức: 5 yêu cầu/giây/mã và 10 yêu cầu/giây/IP (vượt trả `429`). Mọi lần gọi ghi nhật ký kèm mã (thống kê theo đơn vị ở tab Đơn vị và mã).
**Bảo mật dữ liệu:** bản xuất **tự bỏ cột số điện thoại và email** (`export.exclude_contact` trong `watchlist.json`); còn tên doanh nghiệp, địa chỉ, mã số thuế là thông tin của tổ chức, cần cân nhắc trước khi mở rộng người dùng. Luôn dùng HTTPS khi gọi từ máy khác (đặt `GATEWAY_BIND=0.0.0.0`, xem [gateway](gateway.md)).

## 6. Thêm bộ dữ liệu mới
Sửa `src/data_loader/analytics_sync/watchlist.json`: thêm khóa bộ (tên chữ thường, số, `_`) với `databases` = {bí danh: tên hiển thị chính xác của CSDL trên trang}; chạy `python -m analytics_sync.run --mode check` (nạp nền) trong `/opt/loader`; bộ mới tự có API `api:<bộ>`.
CSDL được tìm theo **tên** nên bị tạo lại với id mới vẫn nhận diện được (ghi `db_resolved`); mất hẳn thì ghi `db_missing`.

**Nhiều CSDL cùng tên gốc theo xã, phường** (vd. "CSDL Thu ngân sách - Phường Cam Đường"): khai `database_prefixes` = {khóa: tên gốc} thay vì liệt kê từng CSDL. Engine khớp CSDL cấp tỉnh (nguồn "Toàn tỉnh") và mọi bản "<tên gốc> - Phường|Xã|Thị trấn|Đặc khu <tên>", rồi **gộp chung một bảng** theo loại bảng (`raw.ext_sync__<khóa>__<bảng>`) với thêm cột `nguon_xa`, thay vì mỗi xã một bảng (hàng nghìn bảng Iceberg nhỏ). Bộ `ngan_sach` (thu, chi ngân sách, khoảng 100 CSDL mỗi loại) dùng cách này, đặt `"export": {"enabled": false}` nên không có API, chỉ nội bộ. Lưu ý khi dựng lại state từ lakehouse (mất `state.sqlite`): `live_hashes` lọc theo `nguon_xa`, nếu không xã nạp sau sẽ xóa dòng của xã nạp trước (đã có test).
**Cố ý không lấy** các CSDL theo xã có dữ liệu cá nhân hoặc CCCD (trang thiết bị CNTT có cột "Số CCCD người sử dụng", người dùng, hội viên, người có công, khai sinh/khai tử...), và các bản theo xã trùng hệt bản cấp tỉnh (sạt lở, cầu: cùng số dòng).

**Bản xuất (API) bỏ cột định danh cá nhân:** `export.PERSON` luôn bỏ họ tên/CCCD bí thư, trưởng thôn, người đại diện, chủ cơ sở, giám đốc, hiệu trưởng, số nhà...; `export.exclude_columns` (regex, theo bộ) bỏ thêm, vd. `attp` bỏ `dia_chi`, `ten_co_so` (tên hộ kinh doanh). Bảng raw trong lakehouse vẫn đủ cột (chỉ nội bộ), nên model silver phải chọn cột rõ ràng. Mở cổng cho bên ngoài: xem [mo-cong-ra-ngoai.md](mo-cong-ra-ngoai.md).

## 7. Kiểm thử
```bash
python3 scripts/tests/test-analytics-sync.py          # tích hợp trên trang thật + lakehouse; MÔ PHỎNG thay đổi nên làm bẩn nhật ký: sau đó dựng lại nền sạch (xóa data/sync/state.sqlite, bảng ext_sync__*, data/export rồi chạy lại)
bash scripts/tests/test-gateway-data-api.sh           # 31 ca: xác thực, phân quyền, định dạng, ETag, chỉ phần thay đổi, hạn mức, thu hồi
bash scripts/tests/test-gateway-quan-tri.sh           # cổng quản trị (38 ca)
```

## 8. Giới hạn đã biết
- Dữ liệu nằm ở lakehouse và `data/export/` **trên máy chạy hệ thống**. Môi trường thật nên chạy trên máy chủ của công ty, sao lưu sang kho công ty (xem [06b](pipeline-chi-tiet/06b-bi-sao-luu-trien-khai-chi-tiet.md)).
- Một thay đổi trong 1 lần chạy làm tăng `version` theo từng bảng (không phải một số cho cả lần chạy).
- Nhật ký thay đổi giữ 60 phiên bản gần nhất mỗi bảng; quá cũ thì `410` và tải lại.
- Token do người dán định kỳ (hoặc dùng refresh token); chưa có cảnh báo ra ngoài khi sắp hết hạn ngoài trạng thái ở tab Đồng bộ và task Airflow lỗi.
