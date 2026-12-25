# Từ điển dữ liệu: tầng DQ (phép kiểm tra chất lượng)

18 bảng. Sinh tự động 2026-12-25 03:16 UTC.

## Schema `dq`

### `dq.acl_mo_coi`

Phép kiểm tra: quyền truy cập trỏ tới biểu không tồn tại. Mỗi dòng là một lỗi.

- Model: `dq_acl_mo_coi` (table); file: `models/dq/dq_acl_mo_coi.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_report_form_acl

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| acl_id | uuid | _thiếu_ |  |  |
| kho | varchar | _thiếu_ |  |  |
| ma_bieu | varchar | _thiếu_ |  |  |
| user_name | varchar | _thiếu_ |  |  |
| quyen | varchar | _thiếu_ |  |  |
| created_at_utc | timestamp(6) | _thiếu_ |  |  |

### `dq.acl_trung`

Phép kiểm tra TRÙNG: cùng một quyền (kho, biểu, người dùng, quyền) được cấp nhiều lần.

- Model: `dq_acl_trung` (table); file: `models/dq/dq_acl_trung.sql`
- Nguồn trực tiếp: silver.stg_report_form_acl

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| ma_bieu | ? | Mã biểu |  |  |
| user_name | ? | Tài khoản được cấp quyền |  |  |
| quyen | ? | Quyền được cấp |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |
| cac_acl_id | ? | Danh sách mã quyền trong nhóm trùng |  |  |

### `dq.bieu_han_nop_khong_phat_sinh`

Phép kiểm tra THIẾU: biểu đang bật hạn nộp mà chưa có tờ khai, hoặc tờ khai mới nhất cũ hơn dq_ngay_khong_phat_sinh ngày (mặc định 60).

- Model: `dq_bieu_han_nop_khong_phat_sinh` (table); file: `models/dq/dq_bieu_han_nop_khong_phat_sinh.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_report_han_nop, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| ma_bieu | ? | Mã biểu |  |  |
| chu_ky | ? | Chu kỳ hạn nộp (tuần, tháng...) |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ten_phong | ? | Tên phòng phụ trách biểu |  |  |
| so_to_khai | ? | Số tờ khai đã có của biểu |  |  |
| ky_moi_nhat | ? | Ngày kỳ của tờ khai mới nhất |  |  |
| nguyen_nhan | ? | Nguyên nhân phân loại lỗi |  |  |

### `dq.bieu_thieu_truong`

Phép kiểm tra THIẾU: biểu thiếu trường bắt buộc (mã biểu, tên biểu, mã phòng, loại kỳ).

- Model: `dq_bieu_thieu_truong` (table); file: `models/dq/dq_bieu_thieu_truong.sql`
- Nguồn trực tiếp: dwh.dim_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | ? | Khóa biểu (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| ma_bieu | ? | Mã biểu |  |  |
| ten_bieu | ? | Tên biểu |  |  |
| truong_thieu | ? | Các trường còn thiếu, cách nhau bằng dấu phẩy |  |  |

### `dq.bieu_trung_ma`

Phép kiểm tra TRÙNG: định nghĩa biểu bị nhân đôi theo (kho, mã biểu) hoặc theo form_key. Mỗi dòng là một nhóm trùng.

- Model: `dq_bieu_trung_ma` (table); file: `models/dq/dq_bieu_trung_ma.sql`
- Nguồn trực tiếp: dwh.dim_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kieu_trung | ? | Kiểu trùng (trùng mã, trùng khóa, trùng biểu-kỳ) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| khoa | ? | Khóa bị trùng |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |
| cac_form_key | ? | Danh sách form_key trong nhóm trùng |  |  |

### `dq.fct_trang_thai_trung`

Phép kiểm tra TRÙNG: fact tiến độ phải 1 dòng trên tờ khai; sheet_key lặp là join với dim_bieu bị nhân dòng.

- Model: `dq_fct_trang_thai_trung` (table); file: `models/dq/dq_fct_trang_thai_trung.sql`
- Nguồn trực tiếp: dwh.fct_trang_thai_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |

### `dq.han_nop_mo_coi`

Phép kiểm tra: hạn nộp trỏ tới biểu không tồn tại. Mỗi dòng là một lỗi.

- Model: `dq_han_nop_mo_coi` (table); file: `models/dq/dq_han_nop_mo_coi.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_report_han_nop

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| han_nop_id | uuid | _thiếu_ |  |  |
| kho | varchar | _thiếu_ |  |  |
| ma_bieu | varchar | _thiếu_ |  |  |
| chu_ky | varchar | _thiếu_ |  |  |
| dang_bat | boolean | _thiếu_ |  |  |
| hieu_luc_tu | date | _thiếu_ |  |  |

### `dq.ket_qua_tong_hop`

Tổng hợp kết quả các phép kiểm tra dq (số dòng lỗi trên tổng dòng).

- Model: `dq_ket_qua_tong_hop` (table); file: `models/dq/dq_ket_qua_tong_hop.sql`
- Nguồn trực tiếp: dq.acl_mo_coi, dq.acl_trung, dq.bieu_han_nop_khong_phat_sinh, dq.bieu_thieu_truong, dq.bieu_trung_ma, dq.fct_trang_thai_trung, dq.han_nop_mo_coi, dq.kho_ngoai_danh_muc, dq.loai_ky_ngoai_danh_muc, dq.ma_ky_lech, dq.ma_trang_thai_la, dq.sheet_da_duyet_thieu_so_lieu, dq.sheet_lech_bieu, dq.sheet_thieu_trang_thai, dq.sheet_thieu_truong, dq.sheet_trung_khoa, dwh.dim_bieu, dwh.fct_trang_thai_bieu, silver.stg_report_form_acl, silver.stg_report_han_nop, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kiem_tra | varchar | _thiếu_ |  |  |
| muc_do | varchar | _thiếu_ |  |  |
| so_dong_loi | bigint | _thiếu_ |  |  |
| tong_dong | bigint | _thiếu_ |  |  |
| chay_luc | timestamp(6) with time zone | _thiếu_ |  |  |

### `dq.kho_ngoai_danh_muc`

Phép kiểm tra LỆCH MÃ: mã kho/đơn vị cung cấp không thuộc danh mục kho đã khai báo (kho_bieu, ext_sources). Mỗi dòng là một cặp (bảng, kho) lạ.

- Model: `dq_kho_ngoai_danh_muc` (table); file: `models/dq/dq_kho_ngoai_danh_muc.sql`
- Nguồn trực tiếp: silver.stg_bieu_so_lieu, silver.stg_report_form, silver.stg_report_form_acl, silver.stg_report_han_nop, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| bang | ? | Bảng nguồn có mã kho lạ |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| so_dong | ? | Số dòng bị ảnh hưởng |  |  |

### `dq.loai_ky_ngoai_danh_muc`

Phép kiểm tra LỆCH MÃ: loại kỳ của biểu ngoài danh mục chuẩn (ngay, thang, quy, nam; chữ thường).

- Model: `dq_loai_ky_ngoai_danh_muc` (table); file: `models/dq/dq_loai_ky_ngoai_danh_muc.sql`
- Nguồn trực tiếp: dwh.dim_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | ? | Khóa biểu (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| ma_bieu | ? | Mã biểu |  |  |
| loai_ky | ? | Loại kỳ của biểu (ngay, thang, quy, nam) |  |  |
| nguyen_nhan | ? | Nguyên nhân phân loại lỗi |  |  |

### `dq.ma_ky_lech`

Phép kiểm tra LỆCH MÃ: mã kỳ sai quy ước, ngày không tồn tại, hoặc tiền tố kỳ không khớp loại kỳ của biểu.

- Model: `dq_ma_ky_lech` (table); file: `models/dq/dq_ma_ky_lech.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| loai_ky_bieu | ? | Loại kỳ khai báo của biểu (chữ thường) |  |  |
| nguyen_nhan | ? | Nguyên nhân phân loại lỗi |  |  |

### `dq.ma_trang_thai_la`

Phép kiểm tra LỆCH MÃ: trạng thái tờ khai ngoài danh mục chuẩn (nhap, cho_duyet, da_duyet, tra_lai, chua_phat_sinh).

- Model: `dq_ma_trang_thai_la` (table); file: `models/dq/dq_ma_trang_thai_la.sql`
- Nguồn trực tiếp: silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| trang_thai | ? | Trạng thái tờ khai |  |  |
| nguon_tao | ? | Nguồn tạo tờ khai (seed, api, demo_cdc...) |  |  |

### `dq.sheet_da_duyet_thieu_so_lieu`

Phép kiểm tra: tờ khai đã duyệt mà thiếu số liệu phẳng. Mỗi dòng là một lỗi.

- Model: `dq_sheet_da_duyet_thieu_so_lieu` (table); file: `models/dq/dq_sheet_da_duyet_thieu_so_lieu.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_bieu_so_lieu, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | _thiếu_ |  |  |
| kho | varchar | _thiếu_ |  |  |
| ma_bieu | varchar | _thiếu_ |  |  |
| ten_bieu | varchar | _thiếu_ |  |  |
| ky | varchar | _thiếu_ |  |  |
| approved_at_utc | timestamp(6) | _thiếu_ |  |  |
| has_bang_phang | boolean | _thiếu_ |  |  |
| nguyen_nhan | varchar | _thiếu_ |  |  |

### `dq.sheet_lech_bieu`

Phép kiểm tra LỆCH MÃ: tờ khai trỏ tới form_key không có trong danh mục biểu.

- Model: `dq_sheet_lech_bieu` (table); file: `models/dq/dq_sheet_lech_bieu.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| trang_thai | ? | Trạng thái tờ khai |  |  |
| nguon_tao | ? | Nguồn tạo tờ khai (seed, api, demo_cdc...) |  |  |

### `dq.sheet_thieu_trang_thai`

Phép kiểm tra: tờ khai không có trạng thái gốc (không tính dữ liệu seed).

- Model: `dq_sheet_thieu_trang_thai` (table); file: `models/dq/dq_sheet_thieu_trang_thai.sql`
- Nguồn trực tiếp: silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | _thiếu_ |  |  |
| kho | varchar | _thiếu_ |  |  |
| form_key | varchar | _thiếu_ |  |  |
| ky | varchar | _thiếu_ |  |  |
| nguon_tao | varchar | _thiếu_ |  |  |
| updated_at_utc | timestamp(6) | _thiếu_ |  |  |

### `dq.sheet_thieu_truong`

Phép kiểm tra THIẾU: tờ khai thiếu trường theo trạng thái (đã trình thiếu thời điểm trình, đã duyệt thiếu thời điểm hoặc người duyệt, bị trả thiếu thời điểm trả, kỳ ngày không đọc được).

- Model: `dq_sheet_thieu_truong` (table); file: `models/dq/dq_sheet_thieu_truong.sql`
- Nguồn trực tiếp: silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| trang_thai | ? | Trạng thái tờ khai |  |  |
| nguon_tao | ? | Nguồn tạo tờ khai (seed, api, demo_cdc...) |  |  |
| truong_thieu | ? | Các trường còn thiếu, cách nhau bằng dấu phẩy |  |  |

### `dq.sheet_trung_khoa`

Phép kiểm tra TRÙNG: tờ khai bị nhân đôi theo sheet_key hoặc theo (biểu, kỳ). Mỗi dòng là một nhóm trùng.

- Model: `dq_sheet_trung_khoa` (table); file: `models/dq/dq_sheet_trung_khoa.sql`
- Nguồn trực tiếp: silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kieu_trung | ? | Kiểu trùng (trùng mã, trùng khóa, trùng biểu-kỳ) |  |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| khoa | ? | Khóa bị trùng |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |

### `dq.so_lieu_phang_trung_o`

Phép kiểm tra: ô số liệu bị trùng dòng giống hệt trong bảng phẳng.

- Model: `dq_so_lieu_phang_trung_o` (table); file: `models/dq/dq_so_lieu_phang_trung_o.sql`
- Nguồn trực tiếp: silver.stg_bieu_so_lieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | _thiếu_ |  |  |
| bang | varchar | _thiếu_ |  |  |
| ky | varchar | _thiếu_ |  |  |
| ma_dong | varchar | _thiếu_ |  |  |
| cot | varchar | _thiếu_ |  |  |
| so_ban_ghi | bigint | _thiếu_ |  |  |

