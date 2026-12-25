# Từ điển dữ liệu: tầng Mart (sản phẩm cho dashboard)

45 bảng. Sinh tự động 2026-12-25 03:16 UTC.

## Schema `mart_chat_luong_du_lieu`

### `mart_chat_luong_du_lieu.acl_mo_coi`

Danh sách quyền truy cập trỏ tới biểu không còn tồn tại (quyền mồ côi). Trả lời: quyền nào cần dọn.

- Model: `mart_chat_luong_du_lieu__acl_mo_coi` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__acl_mo_coi.sql`
- Nguồn trực tiếp: dq.acl_mo_coi

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| acl_id | uuid | _thiếu_ | unique; not_null |  |
| kho | varchar | Kho nơi quyền được cấp. |  |  |
| ma_bieu | varchar | Mã biểu mà quyền trỏ tới nhưng biểu không còn tồn tại. | not_null |  |
| user_name | varchar | _thiếu_ |  |  |
| quyen | varchar | Loại quyền (xem, nhập, duyệt). |  |  |
| created_at_utc | timestamp(6) | _thiếu_ |  |  |

### `mart_chat_luong_du_lieu.acl_trung`

Phép kiểm tra TRÙNG: cùng một quyền (kho, biểu, người dùng, quyền) được cấp nhiều lần. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__acl_trung` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__acl_trung.sql`
- Nguồn trực tiếp: dq.acl_trung

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu | not_null |  |
| ma_bieu | ? | Mã biểu |  |  |
| user_name | ? | Tài khoản được cấp quyền |  |  |
| quyen | ? | Quyền được cấp |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |
| cac_acl_id | ? | Danh sách mã quyền trong nhóm trùng |  |  |

### `mart_chat_luong_du_lieu.bieu_han_nop_khong_phat_sinh`

Phép kiểm tra THIẾU: biểu đang bật hạn nộp mà chưa có tờ khai, hoặc tờ khai mới nhất cũ hơn dq_ngay_khong_phat_sinh ngày (mặc định 60). Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__bieu_han_nop_khong_phat_sinh` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__bieu_han_nop_khong_phat_sinh.sql`
- Nguồn trực tiếp: dq.bieu_han_nop_khong_phat_sinh

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu | not_null |  |
| ma_bieu | ? | Mã biểu |  |  |
| chu_ky | ? | Chu kỳ hạn nộp (tuần, tháng...) |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ten_phong | ? | Tên phòng phụ trách biểu |  |  |
| so_to_khai | ? | Số tờ khai đã có của biểu |  |  |
| ky_moi_nhat | ? | Ngày kỳ của tờ khai mới nhất |  |  |
| nguyen_nhan | ? | Nguyên nhân phân loại lỗi |  |  |

### `mart_chat_luong_du_lieu.bieu_thieu_truong`

Phép kiểm tra THIẾU: biểu thiếu trường bắt buộc (mã biểu, tên biểu, mã phòng, loại kỳ). Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__bieu_thieu_truong` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__bieu_thieu_truong.sql`
- Nguồn trực tiếp: dq.bieu_thieu_truong

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | ? | Khóa biểu (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| ma_bieu | ? | Mã biểu |  |  |
| ten_bieu | ? | Tên biểu |  |  |
| truong_thieu | ? | Các trường còn thiếu, cách nhau bằng dấu phẩy |  |  |

### `mart_chat_luong_du_lieu.bieu_trung_ma`

Phép kiểm tra TRÙNG: định nghĩa biểu bị nhân đôi theo (kho, mã biểu) hoặc theo form_key. Mỗi dòng là một nhóm trùng. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__bieu_trung_ma` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__bieu_trung_ma.sql`
- Nguồn trực tiếp: dq.bieu_trung_ma

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kieu_trung | ? | Kiểu trùng (trùng mã, trùng khóa, trùng biểu-kỳ) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| khoa | ? | Khóa bị trùng |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |
| cac_form_key | ? | Danh sách form_key trong nhóm trùng |  |  |

### `mart_chat_luong_du_lieu.do_phu_bang_phang`

Mỗi kho (đơn vị nộp biểu) có bao nhiêu biểu và bao nhiêu biểu đã có bảng số liệu phẳng (tỷ lệ phần trăm). Trả lời: kho nào còn thiếu bảng phẳng.

- Model: `mart_chat_luong_du_lieu__do_phu_bang_phang` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__do_phu_bang_phang.sql`
- Nguồn trực tiếp: dwh.dim_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Kho nộp biểu. | unique; not_null |  |
| tong_bieu | bigint | Tổng số biểu. | not_null |  |
| so_bieu_co_bang_phang | bigint | Số biểu đã có bảng phẳng. |  |  |
| pct | decimal(38,16) | Tỷ lệ phủ (%). |  |  |

### `mart_chat_luong_du_lieu.fct_trang_thai_trung`

Phép kiểm tra TRÙNG: fact tiến độ phải 1 dòng trên tờ khai; sheet_key lặp là join với dim_bieu bị nhân dòng. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__fct_trang_thai_trung` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__fct_trang_thai_trung.sql`
- Nguồn trực tiếp: dq.fct_trang_thai_trung

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |

### `mart_chat_luong_du_lieu.han_nop_mo_coi`

Danh sách hạn nộp báo cáo trỏ tới biểu không còn tồn tại. Trả lời: hạn nộp nào cần dọn.

- Model: `mart_chat_luong_du_lieu__han_nop_mo_coi` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__han_nop_mo_coi.sql`
- Nguồn trực tiếp: dq.han_nop_mo_coi

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| han_nop_id | uuid | _thiếu_ | unique; not_null |  |
| kho | varchar | Kho áp dụng hạn nộp. |  |  |
| ma_bieu | varchar | Mã biểu mà hạn nộp trỏ tới nhưng biểu không còn tồn tại. | not_null |  |
| chu_ky | varchar | Chu kỳ nộp (tháng, quý, năm...). |  |  |
| dang_bat | boolean | Đúng nếu quy tắc hạn nộp đang bật. |  |  |
| hieu_luc_tu | date | _thiếu_ |  |  |

### `mart_chat_luong_du_lieu.ket_qua_tong_hop`

Tổng hợp các phép kiểm tra chất lượng dữ liệu: kiểm tra nào, mức độ, số dòng lỗi trên tổng số dòng. Trả lời: dữ liệu đang có lỗi gì, nặng tới đâu.

- Model: `mart_chat_luong_du_lieu__ket_qua_tong_hop` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__ket_qua_tong_hop.sql`
- Nguồn trực tiếp: dq.ket_qua_tong_hop

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kiem_tra | varchar | Tên phép kiểm tra. | unique; not_null |  |
| muc_do | varchar | Mức độ nghiêm trọng (cao, trung bình, thấp). | not_null; accepted_values[cao,trung_binh,thap] |  |
| so_dong_loi | bigint | Số dòng bị lỗi. | not_null |  |
| tong_dong | bigint | Tổng số dòng được kiểm. | not_null |  |
| chay_luc | timestamp(6) with time zone | Lúc chạy kiểm tra. |  |  |

### `mart_chat_luong_du_lieu.kho_ngoai_danh_muc`

Phép kiểm tra LỆCH MÃ: mã kho/đơn vị cung cấp không thuộc danh mục kho đã khai báo (kho_bieu, ext_sources). Mỗi dòng là một cặp (bảng, kho) lạ. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__kho_ngoai_danh_muc` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__kho_ngoai_danh_muc.sql`
- Nguồn trực tiếp: dq.kho_ngoai_danh_muc

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| bang | ? | Bảng nguồn có mã kho lạ | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| so_dong | ? | Số dòng bị ảnh hưởng |  |  |

### `mart_chat_luong_du_lieu.loai_ky_ngoai_danh_muc`

Phép kiểm tra LỆCH MÃ: loại kỳ của biểu ngoài danh mục chuẩn (ngay, thang, quy, nam; chữ thường). Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__loai_ky_ngoai_danh_muc` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__loai_ky_ngoai_danh_muc.sql`
- Nguồn trực tiếp: dq.loai_ky_ngoai_danh_muc

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | ? | Khóa biểu (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| ma_bieu | ? | Mã biểu |  |  |
| loai_ky | ? | Loại kỳ của biểu (ngay, thang, quy, nam) |  |  |
| nguyen_nhan | ? | Nguyên nhân phân loại lỗi |  |  |

### `mart_chat_luong_du_lieu.loi_db_chi_tiet`

Từng bản ghi lỗi của dữ liệu nguồn DB kèm kho và mô tả, để đơn vị biết sửa bản ghi nào.

- Model: `mart_chat_luong_du_lieu__loi_db_chi_tiet` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__loi_db_chi_tiet.sql`
- Nguồn trực tiếp: dq.acl_mo_coi, dq.acl_trung, dq.bieu_han_nop_khong_phat_sinh, dq.bieu_thieu_truong, dq.bieu_trung_ma, dq.fct_trang_thai_trung, dq.han_nop_mo_coi, dq.kho_ngoai_danh_muc, dq.loai_ky_ngoai_danh_muc, dq.ma_ky_lech, dq.ma_trang_thai_la, dq.sheet_da_duyet_thieu_so_lieu, dq.sheet_lech_bieu, dq.sheet_thieu_truong, dq.sheet_trung_khoa

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kiem_tra | ? | Tên phép kiểm tra dq. |  |  |
| loai_loi | ? | trung, thieu hoặc lech_ma. |  |  |
| kho | ? | Mã kho (đơn vị cung cấp). |  |  |
| doi_tuong | ? | Khóa nhận diện bản ghi lỗi (mã biểu, khóa tờ khai, ...). |  |  |
| mo_ta | ? | Mô tả lỗi bằng lời. |  |  |

### `mart_chat_luong_du_lieu.loi_db_theo_kho`

Lỗi chất lượng dữ liệu nguồn DB (trùng, thiếu, lệch mã) gom theo kho, tức đơn vị cung cấp. Trả lời: kho nào đang có dữ liệu lỗi gì, bao nhiêu.

- Model: `mart_chat_luong_du_lieu__loi_db_theo_kho` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__loi_db_theo_kho.sql`
- Nguồn trực tiếp: dq.acl_mo_coi, dq.acl_trung, dq.bieu_han_nop_khong_phat_sinh, dq.bieu_thieu_truong, dq.bieu_trung_ma, dq.fct_trang_thai_trung, dq.han_nop_mo_coi, dq.kho_ngoai_danh_muc, dq.loai_ky_ngoai_danh_muc, dq.ma_ky_lech, dq.ma_trang_thai_la, dq.sheet_da_duyet_thieu_so_lieu, dq.sheet_lech_bieu, dq.sheet_thieu_truong, dq.sheet_trung_khoa

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kiem_tra | ? | Tên phép kiểm tra dq (xem mart ket_qua_tong_hop). |  |  |
| loai_loi | ? | trung (trùng khóa/mã), thieu (thiếu trường, thiếu số liệu), lech_ma (mã không khớp danh mục hoặc quan hệ). |  |  |
| kho | ? | Mã kho (đơn vị cung cấp); KHONG-RO-DON-VI nếu bản ghi không có kho. |  |  |
| so_loi | ? | Số bản ghi lỗi của kho theo phép kiểm tra. |  |  |

### `mart_chat_luong_du_lieu.loi_file_chi_tiet`

Từng dòng lỗi của file nguồn ngoài, kèm dòng/cột/giá trị để đơn vị cung cấp sửa. Giá trị ở cột cá nhân đã che.

- Model: `mart_chat_luong_du_lieu__loi_file_chi_tiet` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__loi_file_chi_tiet.sql`
- Nguồn trực tiếp: nguồn:gov.dq_violation

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| nguon | ? | Mã nguồn dữ liệu. |  |  |
| ma_don_vi | ? | Mã đơn vị cung cấp (KHONG-RO-DON-VI nếu không xác định). |  |  |
| ten_don_vi | ? | Tên đơn vị cung cấp. |  |  |
| thuc_the | ? | Thực thể của hợp đồng. |  |  |
| tep | ? | Tên file nguồn. |  |  |
| dong | ? | Số dòng trong file (dòng 1 là tiêu đề; 0 là lỗi cấp file hoặc dòng tổng kết). |  |  |
| cot | ? | Cột bị lỗi. |  |  |
| gia_tri | ? | Giá trị sai (che *** nếu là cột cá nhân). |  |  |
| loai_loi | ? | Loại lỗi (xem mart loi_file_theo_don_vi). |  |  |
| muc_do | ? | reject hoặc warn. |  |  |
| mo_ta | ? | Mô tả lỗi bằng lời. |  |  |
| ghi_nhan_luc | ? | Thời điểm bộ nạp ghi nhận lỗi. |  |  |

### `mart_chat_luong_du_lieu.loi_file_theo_don_vi`

Lỗi chất lượng file nguồn ngoài (trùng khóa, thiếu, lệch mã, sai hợp đồng) gom theo đơn vị cung cấp. Trả lời: đơn vị nào đang gửi dữ liệu lỗi, loại lỗi gì, bao nhiêu.

- Model: `mart_chat_luong_du_lieu__loi_file_theo_don_vi` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__loi_file_theo_don_vi.sql`
- Nguồn trực tiếp: nguồn:gov.dq_violation

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| nguon | ? | Mã nguồn dữ liệu (tên hợp đồng data/contracts/<nguồn>.yml). |  |  |
| ma_don_vi | ? | Mã đơn vị cung cấp lấy từ cột unit của file hoặc provider của hợp đồng; KHONG-RO-DON-VI nếu không xác định. |  |  |
| ten_don_vi | ? | Tên đơn vị cung cấp (nếu có trong file hoặc hợp đồng). |  |  |
| thuc_the | ? | Thực thể của hợp đồng (ví dụ forms, sheets, values). |  |  |
| tep | ? | Tên file nguồn bị lỗi. |  |  |
| loai_loi | ? | Loại lỗi: thieu_cot, thieu_bat_buoc, sai_kieu, trung_khoa, lech_ma, thieu_ty_le, it_dong, thieu_file, sai_hop_dong. |  |  |
| muc_do | ? | reject = file bị từ chối (raw giữ bản cũ); warn = file đã nạp nhưng cần đơn vị sửa. | accepted_values[reject,warn] |  |
| so_loi | ? | Số dòng lỗi cùng loại trong file. |  |  |
| ghi_nhan_luc | ? | Thời điểm bộ nạp ghi nhận lỗi. |  |  |

### `mart_chat_luong_du_lieu.ma_ky_lech`

Phép kiểm tra LỆCH MÃ: mã kỳ sai quy ước, ngày không tồn tại, hoặc tiền tố kỳ không khớp loại kỳ của biểu. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__ma_ky_lech` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__ma_ky_lech.sql`
- Nguồn trực tiếp: dq.ma_ky_lech

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| loai_ky_bieu | ? | Loại kỳ khai báo của biểu (chữ thường) |  |  |
| nguyen_nhan | ? | Nguyên nhân phân loại lỗi |  |  |

### `mart_chat_luong_du_lieu.ma_trang_thai_la`

Phép kiểm tra LỆCH MÃ: trạng thái tờ khai ngoài danh mục chuẩn (nhap, cho_duyet, da_duyet, tra_lai, chua_phat_sinh). Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__ma_trang_thai_la` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__ma_trang_thai_la.sql`
- Nguồn trực tiếp: dq.ma_trang_thai_la

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| trang_thai | ? | Trạng thái tờ khai |  |  |
| nguon_tao | ? | Nguồn tạo tờ khai (seed, api, demo_cdc...) |  |  |

### `mart_chat_luong_du_lieu.sheet_da_duyet_thieu_so_lieu`

Tờ khai đã duyệt nhưng không tìm thấy số liệu phẳng của kỳ đó. Trả lời: tờ khai nào duyệt rồi mà số liệu chưa về kho.

- Model: `mart_chat_luong_du_lieu__sheet_da_duyet_thieu_so_lieu` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__sheet_da_duyet_thieu_so_lieu.sql`
- Nguồn trực tiếp: dq.sheet_da_duyet_thieu_so_lieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | _thiếu_ | unique; not_null |  |
| kho | varchar | _thiếu_ |  |  |
| ma_bieu | varchar | _thiếu_ | not_null |  |
| ten_bieu | varchar | _thiếu_ |  |  |
| ky | varchar | _thiếu_ | not_null |  |
| approved_at_utc | timestamp(6) | _thiếu_ |  |  |
| has_bang_phang | boolean | _thiếu_ |  |  |
| nguyen_nhan | varchar | Gợi ý nguyên nhân thiếu số liệu. | accepted_values[bieu_chua_co_bang_phang,thieu_so_lieu_ky] |  |

### `mart_chat_luong_du_lieu.sheet_lech_bieu`

Phép kiểm tra LỆCH MÃ: tờ khai trỏ tới form_key không có trong danh mục biểu. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__sheet_lech_bieu` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__sheet_lech_bieu.sql`
- Nguồn trực tiếp: dq.sheet_lech_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| trang_thai | ? | Trạng thái tờ khai |  |  |
| nguon_tao | ? | Nguồn tạo tờ khai (seed, api, demo_cdc...) |  |  |

### `mart_chat_luong_du_lieu.sheet_thieu_truong`

Phép kiểm tra THIẾU: tờ khai thiếu trường theo trạng thái (đã trình thiếu thời điểm trình, đã duyệt thiếu thời điểm hoặc người duyệt, bị trả thiếu thời điểm trả, kỳ ngày không đọc được). Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__sheet_thieu_truong` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__sheet_thieu_truong.sql`
- Nguồn trực tiếp: dq.sheet_thieu_truong

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | ? | Khóa tờ khai (kho:id) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| form_key | ? | Khóa biểu (kho:id) |  |  |
| ky | ? | Mã kỳ báo cáo (D ngày, T tháng, Q quý, N năm) |  |  |
| trang_thai | ? | Trạng thái tờ khai |  |  |
| nguon_tao | ? | Nguồn tạo tờ khai (seed, api, demo_cdc...) |  |  |
| truong_thieu | ? | Các trường còn thiếu, cách nhau bằng dấu phẩy |  |  |

### `mart_chat_luong_du_lieu.sheet_trung_khoa`

Phép kiểm tra TRÙNG: tờ khai bị nhân đôi theo sheet_key hoặc theo (biểu, kỳ). Mỗi dòng là một nhóm trùng. Trả lời: dữ liệu nguồn nào cần đơn vị cung cấp sửa.

- Model: `mart_chat_luong_du_lieu__sheet_trung_khoa` (table); file: `models/mart/chat_luong_du_lieu/mart_chat_luong_du_lieu__sheet_trung_khoa.sql`
- Nguồn trực tiếp: dq.sheet_trung_khoa

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kieu_trung | ? | Kiểu trùng (trùng mã, trùng khóa, trùng biểu-kỳ) | not_null |  |
| kho | ? | Mã kho / đơn vị cung cấp dữ liệu |  |  |
| khoa | ? | Khóa bị trùng |  |  |
| so_ban_ghi | ? | Số bản ghi trùng nhau |  |  |

## Schema `mart_chi_tieu`

### `mart_chi_tieu.skhcn`

Chỉ tiêu của Sở Khoa học và Công nghệ: số nhập, số được duyệt theo kỳ. Trả lời: số liệu chỉ tiêu ngành KHCN đã duyệt chưa và bao nhiêu.

- Model: `mart_chi_tieu__skhcn` (table); file: `models/mart/chi_tieu/mart_chi_tieu__skhcn.sql`
- Nguồn trực tiếp: dwh.fct_chi_tieu_skhcn

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| so_lieu_id | uuid | Mã ô số liệu (chỉ tiêu x kỳ). | unique; not_null |  |
| ma_chi_tieu | varchar | Mã chỉ tiêu. | not_null |  |
| khoi | varchar | Khối chỉ tiêu. |  |  |
| stt | varchar | Số thứ tự chỉ tiêu. |  |  |
| ten_chi_tieu | varchar | Tên chỉ tiêu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính của chỉ tiêu. |  |  |
| loai_ky | varchar | Loại kỳ báo cáo của chỉ tiêu. |  |  |
| ky_ma | varchar | Mã kỳ báo cáo. | not_null |  |
| trang_thai | varchar | Trạng thái số liệu (nhập, trình, duyệt). | accepted_values[nhap,cho_duyet,da_duyet,tra_lai] |  |
| so_nhap | decimal(38,10) | Số do đơn vị nhập. |  |  |
| so_duyet | decimal(38,10) | Số đã được duyệt. |  |  |
| chu_duyet | varchar | Giá trị dạng chữ đã duyệt. |  |  |
| nhap_luc_utc | timestamp(6) | Thời điểm nhập số liệu (UTC). |  |  |
| trinh_luc_utc | timestamp(6) | Thời điểm trình duyệt (UTC). |  |  |
| duyet_luc_utc | timestamp(6) | Thời điểm duyệt (UTC). |  |  |

### `mart_chi_tieu.tinh_uy`

Chỉ tiêu của Tỉnh ủy theo kỳ: kế hoạch năm, giá trị thực hiện và tỷ lệ đạt kế hoạch. Trả lời: chỉ tiêu nào đạt/chưa đạt, đơn vị nào chủ trì.

- Model: `mart_chi_tieu__tinh_uy` (table); file: `models/mart/chi_tieu/mart_chi_tieu__tinh_uy.sql`
- Nguồn trực tiếp: dwh.fct_chi_tieu_tinh_uy

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| fact_id | uuid | Mã dòng số liệu chỉ tiêu. | unique; not_null |  |
| chi_tieu_ma | varchar | Mã chỉ tiêu. | not_null |  |
| stt | varchar | Số thứ tự chỉ tiêu. |  |  |
| ten_chi_tieu | varchar | Tên chỉ tiêu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính. |  |  |
| khoi | varchar | Tên khối. |  |  |
| linh_vuc | varchar | Tên lĩnh vực. |  |  |
| don_vi_chu_tri | varchar | Đơn vị chủ trì chỉ tiêu. |  |  |
| don_vi_cha | varchar | Đơn vị cấp trên của đơn vị chủ trì. |  |  |
| ky_ma | varchar | Mã kỳ số liệu. | not_null |  |
| ten_ky | varchar | Tên kỳ số liệu hiển thị (cột ky_so_lieu). |  |  |
| loai_ky | varchar | Loại kỳ: thang, quy, 6thang, 9thang, nam. | accepted_values[thang,quy,6thang,9thang,nam] |  |
| nam | integer | Năm của số liệu. |  |  |
| loai_so_lieu | varchar | Loại số liệu: uoc_tinh (ước tính) hoặc chinh_thuc (chính thức). | accepted_values[uoc_tinh,chinh_thuc] |  |
| ke_hoach_nam | decimal(38,10) | Kế hoạch cả năm. |  |  |
| gia_tri | decimal(38,10) | Giá trị thực hiện của kỳ. |  |  |
| gia_tri_chu | varchar | Giá trị thực hiện dạng chữ. |  |  |
| ty_le_dat_ke_hoach_pct | double | Tỷ lệ đạt kế hoạch (%); trống nếu chưa có kế hoạch. |  |  |
| nguoi_duyet | varchar | Người duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) with time zone | Thời điểm duyệt. |  |  |

## Schema `mart_dia_ban`

### `mart_dia_ban.attp`

Số cơ sở thực phẩm và tình trạng giấy chứng nhận ATTP theo xã, loại hình (không có dữ liệu cá nhân).

- Model: `mart_dia_ban__attp` (table); file: `models/mart/dia_ban/mart_dia_ban__attp.sql`
- Nguồn trực tiếp: silver.stg_analytics_attp

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| loai_hinh | varchar | Loại hình cơ sở thực phẩm. |  |  |
| phan_tuyen | varchar | Phân tuyến quản lý cơ sở. |  |  |
| so_co_so | bigint | Số cơ sở trong nhóm (xã, loại hình, phân tuyến). | not_null |  |
| co_ngay_cap_gcn | bigint | Số cơ sở có ngày cấp giấy chứng nhận ATTP. |  |  |
| gcn_het_han | bigint | Số cơ sở có giấy chứng nhận đã hết hạn. |  |  |
| gcn_sap_het_han_90_ngay | bigint | Số cơ sở có giấy chứng nhận sẽ hết hạn trong 90 ngày tới. |  |  |

### `mart_dia_ban.bts`

Trạm BTS theo xã, phường và nhà mạng (4G/5G, kiểm định hết hạn).

- Model: `mart_dia_ban__bts` (table); file: `models/mart/dia_ban/mart_dia_ban__bts.sql`
- Nguồn trực tiếp: silver.stg_analytics_bts

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| don_vi_quan_ly | varchar | Đơn vị hoặc nhà mạng quản lý trạm. |  |  |
| so_tram | bigint | Số trạm BTS. |  |  |
| tram_4g | bigint | Số trạm có 4G. |  |  |
| tram_5g | bigint | Số trạm có 5G. |  |  |
| kiem_dinh_het_han | bigint | Số trạm có giấy kiểm định đã hết hạn. |  |  |
| kiem_dinh_sap_het_han_90_ngay | bigint | Số trạm có giấy kiểm định sẽ hết hạn trong 90 ngày tới. |  |  |
| do_cao_cot_tb_m | double | Độ cao cột trung bình (mét, làm tròn 1 chữ số). |  |  |

### `mart_dia_ban.cau`

Cầu đường bộ (tuyến, tình trạng, tải trọng, tọa độ).

- Model: `mart_dia_ban__cau` (table); file: `models/mart/dia_ban/mart_dia_ban__cau.sql`
- Nguồn trực tiếp: silver.stg_analytics_cau

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ten_cau | varchar | Tên cầu. |  |  |
| ten_tuyen | varchar | Tên tuyến đường mà cầu thuộc về. |  |  |
| ly_trinh | varchar | Lý trình của cầu trên tuyến. |  |  |
| xa_phuong | varchar | Xã, phường nơi có cầu (tách từ chuỗi JSON của nguồn). |  |  |
| tinh_trang | varchar | Tình trạng cầu ('Chưa đánh giá' nếu trống). |  |  |
| loai_ket_cau | varchar | Loại kết cấu cầu. |  |  |
| cap_ky_thuat | varchar | Cấp kỹ thuật của cầu. |  |  |
| tai_trong_thiet_ke | varchar | Tải trọng thiết kế. |  |  |
| han_che_tai_trong | boolean | Đúng nếu cầu đang bị hạn chế tải trọng. |  |  |
| nam_xay_dung | integer | Năm xây dựng. |  |  |
| chieu_dai_m | double | Chiều dài cầu (mét). |  |  |
| vi_do | double | Vĩ độ. |  |  |
| kinh_do | double | Kinh độ. |  |  |
| _loaded_at | timestamp(6) with time zone | Lần đầu hệ thống thấy dòng này ở bảng đồng bộ (_first_seen_at); đồng bộ chỉ giữ bản mới nhất. |  |  |

### `mart_dia_ban.chi_ngan_sach`

_Chưa có mô tả bảng._

- Model: `mart_dia_ban__chi_ngan_sach` (table); file: `models/mart/dia_ban/mart_dia_ban__chi_ngan_sach.sql`
- Nguồn trực tiếp: silver.stg_analytics_ngan_sach_chi

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| nam | integer | Năm báo cáo. |  |  |
| thang | integer | Tháng báo cáo. |  |  |
| ma_chi_tieu | varchar | Mã chỉ tiêu chi. |  |  |
| noi_dung_chi_tieu | varchar | Nội dung chỉ tiêu chi. |  |  |
| cap_chi_tieu | integer | Cấp bậc của chỉ tiêu; cấp 0 đã gồm các cấp con nên không cộng các cấp với nhau. |  |  |
| chi_nsdp_ty | double | Chi ngân sách địa phương trong tháng (tỷ đồng, tổng các ngày báo cáo). |  |  |
| chi_ns_tinh_ty | double | Chi ngân sách cấp tỉnh trong tháng (tỷ đồng). |  |  |
| chi_ns_xa_ty | double | Chi ngân sách cấp xã trong tháng (tỷ đồng). |  |  |

### `mart_dia_ban.cho`

Chợ trên địa bàn (hạng, tình trạng, PCCC, vốn đầu tư).

- Model: `mart_dia_ban__cho` (table); file: `models/mart/dia_ban/mart_dia_ban__cho.sql`
- Nguồn trực tiếp: silver.stg_analytics_cho

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ten_cho | varchar | Tên chợ. |  |  |
| xa_phuong | varchar | Địa chỉ (xã, phường) của chợ, lấy từ cột dia_chi của nguồn. |  |  |
| tinh_trang | varchar | Tình trạng hoạt động của chợ. |  |  |
| hang_cho | varchar | Hạng chợ ('Chưa xếp hạng' nếu trống). |  |  |
| hinh_thuc_dau_tu | varchar | Hình thức đầu tư ('Chưa rõ' nếu trống). |  |  |
| mo_hinh_quan_ly | varchar | Mô hình tổ chức quản lý chợ. |  |  |
| he_thong_pccc | varchar | Tình trạng hệ thống phòng cháy chữa cháy. |  |  |
| ve_sinh_nuoc | varchar | Tình trạng nhà vệ sinh và nước sinh hoạt. |  |  |
| nam_xay_dung | integer | Năm đầu tư xây dựng chợ. |  |  |
| so_ho_kinh_doanh | integer | Số hộ kinh doanh cố định. |  |  |
| dien_tich_dat_m2 | double | Diện tích đất của chợ (m2). |  |  |
| von_dau_tu_trieu | double | Tổng vốn đầu tư (triệu đồng). |  |  |
| _loaded_at | timestamp(6) with time zone | Lần đầu hệ thống thấy dòng này ở bảng đồng bộ (_first_seen_at); đồng bộ chỉ giữ bản mới nhất. |  |  |

### `mart_dia_ban.dan_cu`

Thôn, tổ dân phố, số hộ, dân số theo xã, phường (đã khử trùng nguồn; không có diện tích vì nguồn lẫn đơn vị).

- Model: `mart_dia_ban__dan_cu` (table); file: `models/mart/dia_ban/mart_dia_ban__dan_cu.sql`
- Nguồn trực tiếp: silver.stg_analytics_dan_cu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| so_don_vi | bigint | Số thôn và tổ dân phố đang hoạt động. |  |  |
| so_thon | bigint | Số thôn. |  |  |
| so_to_dan_pho | bigint | Số tổ dân phố. |  |  |
| tong_ho | double | Tổng số hộ. |  |  |
| tong_dan_so | double | Tổng dân số (người). |  |  |

### `mart_dia_ban.diem`

Lớp điểm tọa độ WGS84 (trạm BTS, cửa hàng xăng dầu, cầu, tài nguyên du lịch, điểm nguy cơ sạt lở) cho bản đồ.

- Model: `mart_dia_ban__diem` (table); file: `models/mart/dia_ban/mart_dia_ban__diem.sql`
- Nguồn trực tiếp: silver.stg_dia_ban_diem

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| loai | varchar | Loại điểm: Trạm BTS, Cửa hàng xăng dầu, Cầu, Tài nguyên du lịch hoặc Điểm nguy cơ sạt lở. |  |  |
| ten | varchar | Tên điểm (trống với điểm nguy cơ sạt lở). |  |  |
| xa_phuong | varchar | Xã, phường nơi có điểm. |  |  |
| thuoc_tinh | varchar | Thuộc tính phụ của điểm: nhà mạng (BTS), tình trạng (cầu), kiểu tài nguyên (du lịch), mức nguy cơ (sạt lở). |  |  |
| vi_do | double | Vĩ độ WGS84 sau khi làm sạch (đảo ngược nếu ghi ngược, đổi VN2000 sang WGS84). |  |  |
| kinh_do | double | Kinh độ WGS84 sau khi làm sạch. |  |  |

### `mart_dia_ban.du_lich`

Tài nguyên du lịch theo địa bàn và kiểu tài nguyên.

- Model: `mart_dia_ban__du_lich` (table); file: `models/mart/dia_ban/mart_dia_ban__du_lich.sql`
- Nguồn trực tiếp: silver.stg_analytics_du_lich

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Địa bàn (xã, phường). |  |  |
| kieu_tai_nguyen | varchar | Kiểu tài nguyên du lịch. |  |  |
| kieu_di_san | varchar | Kiểu di sản. |  |  |
| so_tai_nguyen | bigint | Số tài nguyên du lịch trong nhóm. |  |  |

### `mart_dia_ban.sat_lo`

Điểm nguy cơ sạt lở theo xã, phường và mức độ, số hộ và nhân khẩu ảnh hưởng.

- Model: `mart_dia_ban__sat_lo` (table); file: `models/mart/dia_ban/mart_dia_ban__sat_lo.sql`
- Nguồn trực tiếp: silver.stg_analytics_sat_lo

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| muc_do_nguy_co | varchar | Mức độ nguy cơ sạt lở. |  |  |
| so_diem | bigint | Số điểm nguy cơ. |  |  |
| so_ho_anh_huong | bigint | Tổng số hộ bị ảnh hưởng. |  |  |
| so_khau_anh_huong | bigint | Tổng số nhân khẩu bị ảnh hưởng. |  |  |

### `mart_dia_ban.thu_ngan_sach`

_Chưa có mô tả bảng._

- Model: `mart_dia_ban__thu_ngan_sach` (table); file: `models/mart/dia_ban/mart_dia_ban__thu_ngan_sach.sql`
- Nguồn trực tiếp: silver.stg_analytics_ngan_sach_thu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| nam | integer | Năm kết sổ. |  |  |
| thang | integer | Tháng kết sổ. |  |  |
| cap_ngan_sach | varchar | Cấp ngân sách. |  |  |
| thu_ty_dong | double | Tổng thu trong tháng (tỷ đồng), kể cả khoản điều chỉnh âm. |  |  |
| so_khoan | bigint | Số khoản kết sổ trong tháng. |  |  |

### `mart_dia_ban.xang_dau`

Cửa hàng xăng dầu theo xã, phường (số cửa hàng, diện tích, cột bơm, chống sét).

- Model: `mart_dia_ban__xang_dau` (table); file: `models/mart/dia_ban/mart_dia_ban__xang_dau.sql`
- Nguồn trực tiếp: silver.stg_analytics_xang_dau

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường. |  |  |
| so_cua_hang | bigint | Số cửa hàng xăng dầu. |  |  |
| tong_dien_tich_m2 | double | Tổng diện tích các cửa hàng (m2). |  |  |
| tong_cot_bom | bigint | Tổng số cột bơm. |  |  |
| co_chong_set | bigint | Số cửa hàng có hệ thống chống sét. |  |  |

## Schema `mart_dieu_hanh`

### `mart_dieu_hanh.de_an_xhcn`

Báo cáo tiến độ Đề án xã hội hóa theo từng nhiệm vụ/tiêu chí và kỳ (phần trăm, trạng thái duyệt). Trả lời: đề án đang chậm ở nhiệm vụ nào.

- Model: `mart_dieu_hanh__de_an_xhcn` (table); file: `models/mart/dieu_hanh/mart_dieu_hanh__de_an_xhcn.sql`
- Nguồn trực tiếp: dwh.fct_tien_do_de_an_xhcn

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| bao_cao_id | uuid | Mã báo cáo. | unique; not_null |  |
| loai | varchar | Loại báo cáo: tc (tiêu chí) hoặc nv (nhiệm vụ). | accepted_values[nv,tc] |  |
| ma | varchar | Mã nhiệm vụ (loại nv) hoặc số thứ tự tiêu chí (loại tc). | not_null |  |
| ten_nhiem_vu | varchar | Tên nhiệm vụ của đề án. |  |  |
| ten_tieu_chi | varchar | Tên tiêu chí của đề án. |  |  |
| phan | varchar | Phần của đề án mà báo cáo thuộc về. |  |  |
| ky_ma | varchar | Mã kỳ báo cáo. | not_null |  |
| pct | integer | Phần trăm hoàn thành. |  |  |
| tien_do | varchar | Tiến độ theo nguồn. |  |  |
| trang_thai_duyet | varchar | Trạng thái duyệt báo cáo. | accepted_values[nhap,cho,da_duyet] |  |
| nop_luc_utc | timestamp(6) | Thời điểm nộp báo cáo (UTC). |  |  |
| duyet_luc_utc | timestamp(6) | Thời điểm duyệt báo cáo (UTC). |  |  |
| phien_ban | integer | Số phiên bản báo cáo. |  |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |

### `mart_dieu_hanh.nhiem_vu`

Mỗi dòng là một nhiệm vụ điều hành (ngày giao, hạn, trạng thái, % hoàn thành). Trả lời: nhiệm vụ nào quá hạn, hoàn thành trễ, đơn vị nào chủ trì.

- Model: `mart_dieu_hanh__nhiem_vu` (table); file: `models/mart/dieu_hanh/mart_dieu_hanh__nhiem_vu.sql`
- Nguồn trực tiếp: dwh.fct_nhiem_vu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| nhiem_vu_id | uuid | Mã nhiệm vụ. | unique; not_null |  |
| ma_co_quan | varchar | Mã cơ quan giao nhiệm vụ. | not_null |  |
| nguon | varchar | Nguồn phát sinh nhiệm vụ. |  |  |
| ma_nguon | varchar | Mã nhiệm vụ ở hệ thống nguồn. |  |  |
| trich_yeu | varchar | Nội dung tóm tắt của nhiệm vụ. |  |  |
| don_vi_chu_tri | varchar | Đơn vị chủ trì thực hiện. |  |  |
| ngay_giao | date | Ngày giao nhiệm vụ. |  |  |
| han_hoan_thanh | date | Hạn phải hoàn thành. |  |  |
| ngay_hoan_thanh | date | Ngày thực tế hoàn thành; trống nếu chưa xong. |  |  |
| trang_thai | varchar | Trạng thái nhiệm vụ. | not_null; accepted_values[dang_thuc_hien,hoan_thanh] |  |
| phan_tram | integer | Phần trăm hoàn thành. |  |  |
| nhom | varchar | Nhóm nhiệm vụ. |  |  |
| thuong_xuyen | boolean | Đúng nếu là nhiệm vụ thường xuyên. |  |  |
| qua_han | boolean | Đúng nếu đã quá hạn mà chưa xong. |  |  |
| hoan_thanh_tre | boolean | Đúng nếu hoàn thành nhưng sau hạn. |  |  |

### `mart_dieu_hanh.phan_anh`

Mỗi dòng là một phản ánh hiện trường của người dân (lĩnh vực, khu vực, trạng thái, thời gian xử lý). Trả lời: phản ánh nào xử lý trễ, lĩnh vực nào nhiều phản ánh nhất.

- Model: `mart_dieu_hanh__phan_anh` (table); file: `models/mart/dieu_hanh/mart_dieu_hanh__phan_anh.sql`
- Nguồn trực tiếp: dwh.fct_phan_anh

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| phan_anh_id | uuid | Mã phản ánh. | unique; not_null |  |
| ma_co_quan | varchar | Mã cơ quan tiếp nhận. | not_null |  |
| nguon | varchar | Nguồn phản ánh. |  |  |
| ma | varchar | Mã phản ánh. |  |  |
| ma_linh_vuc | varchar | Mã lĩnh vực của phản ánh. |  |  |
| linh_vuc | varchar | Lĩnh vực của phản ánh. |  |  |
| to_dan_pho | varchar | Tên tổ dân phố nơi phát sinh phản ánh. |  |  |
| khu_vuc | varchar | Khu vực phát sinh phản ánh. |  |  |
| phong_xu_ly | varchar | Phòng được giao xử lý. |  |  |
| trang_thai | varchar | Trạng thái xử lý. | not_null; accepted_values[dang_xu_ly,da_xu_ly] |  |
| thoi_diem_tiep_nhan_utc | timestamp(6) | Lúc tiếp nhận (UTC). | not_null |  |
| han_xu_ly_utc | timestamp(6) | Hạn xử lý (UTC). |  |  |
| thoi_diem_xu_ly_utc | timestamp(6) | Thời điểm xử lý xong (UTC); trống nếu chưa xử lý. |  |  |
| gio_xu_ly | double | Số giờ từ tiếp nhận đến xử lý xong. |  |  |
| xu_ly_tre | boolean | Đúng nếu xử lý quá hạn. |  |  |

## Schema `mart_hoat_dong`

### `mart_hoat_dong.hoat_dong_ngay`

Số lượt thao tác và số người dùng theo ngày và loại hành động (đăng nhập, xem, nhập biểu...). Trả lời: hệ thống được dùng nhiều hay ít mỗi ngày.

- Model: `mart_hoat_dong__hoat_dong_ngay` (table); file: `models/mart/hoat_dong/mart_hoat_dong__hoat_dong_ngay.sql`
- Nguồn trực tiếp: dwh.fct_hoat_dong_nguoi_dung

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ngay | date | Ngày phát sinh. | not_null |  |
| nhom_hanh_dong | varchar | Nhóm hành động: phần của action trước dấu chấm đầu tiên. |  |  |
| action | varchar | Hành động cụ thể. | not_null |  |
| la_hanh_vi_giao_dien | boolean | Đúng nếu action bắt đầu bằng 'ui.' (thao tác trên giao diện, thường là nhiễu khi thống kê). |  |  |
| ket_qua | varchar | Kết quả thao tác (ok hoặc denied). | accepted_values[ok,denied] |  |
| kho | varchar | Kho hoặc phạm vi nơi xảy ra thao tác (scope_store). |  |  |
| so_luot | bigint | Số lượt thao tác. | not_null |  |
| so_nguoi_dung | bigint | Số người dùng khác nhau. |  |  |

### `mart_hoat_dong.nguoi_dung_theo_nhom`

Số tài khoản theo từng nhóm quyền (kể cả tài khoản đã xóa). Trả lời: mỗi nhóm quyền có bao nhiêu người.

- Model: `mart_hoat_dong__nguoi_dung_theo_nhom` (table); file: `models/mart/hoat_dong/mart_hoat_dong__nguoi_dung_theo_nhom.sql`
- Nguồn trực tiếp: dwh.dim_nguoi_dung

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_nhom_quyen | varchar | Nhóm quyền ('Chưa gán' nếu chưa có). | not_null |  |
| da_xoa | boolean | Đúng nếu tài khoản đã bị xóa. | not_null |  |
| so_nguoi_dung | bigint | Số tài khoản. | not_null |  |

## Schema `mart_moi_truong`

### `mart_moi_truong.gia_tri_moi_nhat`

Giá trị đo mới nhất của từng chỉ số tại từng trạm quan trắc môi trường, kèm số phút từ lần đo cuối. Trả lời: lúc này chỉ số nào đang bao nhiêu, trạm nào mất tín hiệu.

- Model: `mart_moi_truong__gia_tri_moi_nhat` (table); file: `models/mart/moi_truong/mart_moi_truong__gia_tri_moi_nhat.sql`
- Nguồn trực tiếp: dwh.fct_iot_measurements

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tram | ? | Mã trạm quan trắc. | not_null |  |
| ma_chi_so | ? | Mã chỉ số đo. | not_null |  |
| thoi_diem_do_vn | ? | Thời điểm đo (giờ Việt Nam). | not_null |  |
| gia_tri | ? | Giá trị đo gần nhất. | not_null |  |
| loai_moi_truong | ? | Loại môi trường của trạm. |  |  |
| ma_don_vi_hanh_chinh | ? | Mã đơn vị hành chính của trạm. |  |  |
| vi_do | ? | Vĩ độ trạm. |  |  |
| kinh_do | ? | Kinh độ trạm. |  |  |
| nhom_chi_so | ? | Nhóm chỉ số đo. |  |  |
| don_vi | ? | Đơn vị đo của chỉ số. |  |  |
| ten_tram | ? | Tên trạm quan trắc. |  |  |
| ten_chi_so | ? | Tên chỉ số đo. |  |  |
| so_phut_tu_lan_do | ? | Số phút từ lần đo cuối đến nay. |  |  |

### `mart_moi_truong.theo_gio`

Giá trị trung bình, nhỏ nhất, lớn nhất của mỗi chỉ số quan trắc theo từng giờ. Trả lời: xu hướng chỉ số môi trường trong ngày.

- Model: `mart_moi_truong__theo_gio` (table); file: `models/mart/moi_truong/mart_moi_truong__theo_gio.sql`
- Nguồn trực tiếp: dwh.fct_iot_measurements

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tram | ? | Mã trạm quan trắc. | not_null |  |
| ma_chi_so | ? | Mã chỉ số đo. | not_null |  |
| gio_utc | ? | Giờ (UTC) của nhóm số đo. | not_null |  |
| so_lan_do | ? | Số lần đo trong giờ. | not_null |  |
| ten_tram | ? | Tên trạm quan trắc. |  |  |
| ten_chi_so | ? | Tên chỉ số đo. |  |  |
| don_vi | ? | Đơn vị đo của chỉ số. |  |  |
| gio_vn | ? | Giờ (múi giờ Việt Nam). |  |  |
| gia_tri_tb | ? | Giá trị trung bình trong giờ. |  |  |
| gia_tri_min | ? | Giá trị nhỏ nhất. |  |  |
| gia_tri_max | ? | Giá trị lớn nhất. |  |  |

## Schema `mart_tai_san_cong`

### `mart_tai_san_cong.tai_san`

Mỗi dòng là một tài sản công (nhà, đất, xe...) với đơn vị quản lý, nguyên giá, giá trị còn lại, hao mòn. Trả lời: tài sản công của từng đơn vị trị giá bao nhiêu.

- Model: `mart_tai_san_cong__tai_san` (table); file: `models/mart/tai_san_cong/mart_tai_san_cong__tai_san.sql`
- Nguồn trực tiếp: dwh.fct_tai_san_cong

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tai_san | varchar | Mã tài sản công. | unique; not_null |  |
| ten_tai_san | varchar | Tên tài sản. | not_null |  |
| ma_loai | bigint | Mã loại tài sản. |  |  |
| ten_loai | varchar | Tên loại tài sản. |  |  |
| ma_nhom | varchar | Mã nhóm tài sản. |  |  |
| ten_nhom | varchar | Tên nhóm tài sản. |  |  |
| ma_don_vi | bigint | Mã đơn vị quản lý tài sản. |  |  |
| ten_don_vi | varchar | Đơn vị quản lý. |  |  |
| nguon_hinh_thanh | varchar | Nguồn hình thành tài sản. |  |  |
| so_luong | decimal(28,6) | Số lượng. |  |  |
| trang_thai_id | integer | Mã trạng thái tài sản. |  |  |
| ngay_ghi_tang | timestamp(6) with time zone | Ngày ghi tăng tài sản. |  |  |
| nguyen_gia | decimal(28,6) | Nguyên giá (đồng). |  |  |
| gia_tri_con_lai | decimal(28,6) | Giá trị còn lại (đồng). |  |  |
| hao_mon_luy_ke | decimal(28,6) | Hao mòn lũy kế. |  |  |
| khau_hao_luy_ke | decimal(28,6) | Giá trị khấu hao lũy kế. |  |  |
| dien_tich | decimal(28,6) | Diện tích (đất, nhà, công trình). |  |  |
| nam_xay_dung | integer | Năm xây dựng. |  |  |
| nap_luc | timestamp(6) with time zone | Thời điểm nạp bản ghi vào kho nguồn. |  |  |

## Schema `mart_tien_do_bieu`

### `mart_tien_do_bieu.danh_sach_bieu`

Danh mục các biểu báo cáo (mã, tên, phòng phụ trách, loại kỳ) và biểu nào đã có bảng số liệu phẳng. Trả lời: có những biểu nào, thuộc kho nào.

- Model: `mart_tien_do_bieu__danh_sach_bieu` (table); file: `models/mart/tien_do_bieu/mart_tien_do_bieu__danh_sach_bieu.sql`
- Nguồn trực tiếp: dwh.dim_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | varchar | Khóa biểu: kho + ':' + id biểu; duy nhất trong toàn kho dữ liệu. | unique; not_null |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn, ví dụ phường, sở); là phần đầu của các khóa. | not_null |  |
| ma_bieu | varchar | Mã biểu. | not_null |  |
| ma_hien_thi | varchar | Mã biểu hiển thị cho người dùng. |  |  |
| ten_bieu | varchar | Tên biểu. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu. |  |  |
| ten_phong | varchar | Tên phòng hoặc đơn vị phụ trách biểu. |  |  |
| ma_nhom | varchar | Mã nhóm biểu. |  |  |
| ten_nhom | varchar | Tên nhóm biểu. |  |  |
| loai_ky | varchar | Chu kỳ báo cáo (tháng, quý, năm...). |  |  |
| da_khoa | boolean | Đúng nếu biểu đã bị khóa (nguồn có mốc locked_at_utc). |  |  |
| da_ngung | boolean | Đúng nếu biểu đã ngừng sử dụng (nguồn có mốc ngung_at_utc). |  |  |
| ten_bang_phang | varchar | Tên bảng số liệu phẳng của biểu ở schema ioc_<kho>_bieu: mã biểu viết thường, dấu '-' đổi thành '_'. |  |  |
| has_bang_phang | boolean | Đúng nếu biểu đã có bảng số liệu phẳng trong kho. |  |  |

### `mart_tien_do_bieu.so_lieu_da_duyet`

Mỗi dòng là một ô số liệu của biểu đã được duyệt (biểu, kỳ, dòng, cột, giá trị). Trả lời: giá trị ô X của biểu B kỳ K là bao nhiêu và ai duyệt. Bảng rất lớn (hơn 1 triệu dòng).

- Model: `mart_tien_do_bieu__so_lieu_da_duyet` (table); file: `models/mart/tien_do_bieu/mart_tien_do_bieu__so_lieu_da_duyet.sql`
- Nguồn trực tiếp: dwh.fct_so_lieu_da_duyet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Kho/đơn vị nộp biểu. | not_null |  |
| ma_bieu | varchar | Mã biểu. | not_null |  |
| ten_bieu | varchar | Tên biểu (nối từ danh mục biểu phẳng). |  |  |
| bang | varchar | Tên bảng số liệu phẳng chứa ô. |  |  |
| ky | varchar | Mã kỳ báo cáo. | not_null |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |
| ma_dong | varchar | Mã dòng trong biểu. | not_null |  |
| thu_tu_dong | integer | Thứ tự dòng khi hiển thị. |  |  |
| loai_dong | varchar | Loại dòng theo nguồn (dòng dữ liệu, dòng tổng...). |  |  |
| cap | integer | Cấp bậc của dòng trong cây dòng của biểu. |  |  |
| cot | varchar | Mã cột trong biểu. | not_null |  |
| nhan_cot | varchar | Tên cột (nhãn hiển thị). |  |  |
| thu_tu_cot | integer | Thứ tự cột khi hiển thị (raw_bieu_cot). |  |  |
| gia_tri_so | decimal(38,10) | Giá trị dạng số của ô. |  |  |
| gia_tri_chu | varchar | Giá trị dạng chữ của ô. |  |  |
| phien_ban | integer | Số phiên bản số liệu đã duyệt. |  |  |
| duyet_boi | varchar | Tài khoản duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) | Lúc duyệt số liệu. |  |  |

### `mart_tien_do_bieu.trang_thai_bieu`

Mỗi dòng là một tờ khai (một biểu của một đơn vị trong một kỳ) kèm trạng thái đang nhập, chờ duyệt, đã duyệt hay bị trả lại. Trả lời: bao nhiêu tờ khai đã duyệt, bao nhiêu đang chờ, mất bao lâu từ lúc trình đến lúc duyệt.

- Model: `mart_tien_do_bieu__trang_thai_bieu` (table); file: `models/mart/tien_do_bieu/mart_tien_do_bieu__trang_thai_bieu.sql`
- Nguồn trực tiếp: dwh.fct_trang_thai_bieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | Khóa tờ khai: kho + ':' + id tờ khai; duy nhất trong toàn kho dữ liệu. | unique; not_null |  |
| kho | varchar | Kho/đơn vị nộp biểu (ví dụ phường, sở). |  |  |
| form_key | varchar | Khóa biểu của tờ khai (nối với stg_report_form.form_key). | not_null |  |
| ma_bieu | varchar | Mã biểu báo cáo. |  |  |
| ten_bieu | varchar | Tên biểu. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu. |  |  |
| ten_phong | varchar | Tên phòng hoặc đơn vị phụ trách biểu. |  |  |
| ky | varchar | Mã kỳ báo cáo. | not_null |  |
| ngay_ky | date | Ngày của kỳ khi mã kỳ có dạng D<yyyy>-<mm>-<dd>; trống với kỳ khác. |  |  |
| trang_thai | varchar | Trạng thái tờ khai: đang nhập, chờ duyệt, đã duyệt, trả lại. | not_null; accepted_values[nhap,cho_duyet,da_duyet,tra_lai,chua_phat_sinh] |  |
| nguon_tao | varchar | Nguồn tạo tờ khai (cột source ở nguồn). |  |  |
| current_version | integer | Số phiên bản hiện hành của tờ khai. |  |  |
| approved_version | integer | Số phiên bản đã được duyệt. |  |  |
| submitted_at_utc | timestamp(6) | Lúc đơn vị trình tờ khai (giờ UTC). |  |  |
| submitted_by | varchar | Tài khoản trình tờ khai. |  |  |
| approved_at_utc | timestamp(6) | Lúc tờ khai được duyệt (giờ UTC). |  |  |
| approved_by | varchar | Tài khoản duyệt tờ khai. |  |  |
| returned_at_utc | timestamp(6) | Thời điểm trả lại tờ khai (UTC). |  |  |
| returned_by | varchar | Tài khoản trả lại tờ khai. |  |  |
| updated_at_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất ở nguồn (UTC). |  |  |
| gio_tu_trinh_den_duyet | double | Số giờ từ lúc trình đến lúc duyệt. |  |  |
| da_duyet | boolean | Đúng nếu tờ khai đã duyệt. |  |  |
| bi_tra_lai | boolean | Đúng nếu tờ khai bị trả lại. |  |  |
| cho_duyet | boolean | Đúng nếu tờ khai đang chờ duyệt. |  |  |

