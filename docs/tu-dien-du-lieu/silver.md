# Từ điển dữ liệu: tầng Silver (làm sạch, chuẩn hóa)

32 bảng. Sinh tự động 2026-12-25 03:16 UTC.

## Schema `silver`

### `silver.ext_demo__bieu_danh_muc`

Danh mục biểu phẳng của bộ file ngoài thử nghiệm.

- Model: `ext_demo__bieu_danh_muc` (table); file: `models/silver/external/ext_demo__bieu_danh_muc.sql`
- Nguồn trực tiếp: nguồn:raw.ext_demo__forms

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Mã kho nộp biểu. |  |  |
| ten_bang | varchar | Tên bảng số liệu phẳng của biểu (schema ioc_<kho>_bieu). |  |  |
| ma_bieu | varchar | Mã biểu báo cáo. |  |  |
| ten_bieu | varchar | Tên biểu báo cáo. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu (cột phong ở nguồn). |  |  |
| loai_ky | varchar | Chu kỳ báo cáo của biểu. |  |  |
| ky_goc | varchar | Kỳ gốc mà chu kỳ báo cáo được tính từ đó. |  |  |

### `silver.ext_demo__bieu_so_lieu`

Số liệu ô của bộ file ngoài thử nghiệm.

- Model: `ext_demo__bieu_so_lieu` (table); file: `models/silver/external/ext_demo__bieu_so_lieu.sql`
- Nguồn trực tiếp: nguồn:raw.ext_demo__sheets, nguồn:raw.ext_demo__values

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Mã kho nộp biểu. |  |  |
| bang | varchar | Tên bảng số liệu phẳng chứa ô. |  |  |
| ky | varchar | Mã kỳ báo cáo của số liệu. |  |  |
| ma_dong | varchar | Mã dòng trong biểu. |  |  |
| thu_tu_dong | integer | Thứ tự dòng khi hiển thị. |  |  |
| loai_dong | varchar | Loại dòng theo nguồn (dòng dữ liệu, dòng tổng...). |  |  |
| cap | integer | Cấp bậc của dòng trong cây dòng của biểu. |  |  |
| phien_ban | integer | Số phiên bản số liệu đã duyệt. |  |  |
| duyet_boi | varchar | Tài khoản duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) | Thời điểm duyệt số liệu. |  |  |
| ngay_nhap_lieu | date | Ngày nhập liệu. |  |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |
| cot | varchar | Mã cột trong biểu. |  |  |
| gia_tri_chu | varchar | Giá trị của ô dạng chữ. |  |  |
| gia_tri_so | decimal(38,10) | Giá trị của ô dạng số; trống nếu ô là chữ. |  |  |
| nhan_cot | varchar | Nhãn cột do nguồn ngoài cung cấp; nguồn nội bộ để trống (nhãn lấy từ raw_bieu_cot). |  |  |

### `silver.ext_demo__report_form`

Biểu của bộ file ngoài THỬ NGHIỆM (ext_demo), cùng dạng với stg_report_form.

- Model: `ext_demo__report_form` (table); file: `models/silver/external/ext_demo__report_form.sql`
- Nguồn trực tiếp: nguồn:raw.ext_demo__forms

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | varchar | Khóa biểu: kho + ':' + id biểu; duy nhất trong toàn kho dữ liệu. |  |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn, ví dụ phường, sở); là phần đầu của các khóa. |  |  |
| form_id | uuid | Mã nội bộ (uuid) của biểu trong kho nguồn. |  |  |
| ma_bieu | varchar | Mã biểu báo cáo (ví dụ VP-01-3). |  |  |
| ma_hien_thi | varchar | Mã biểu hiển thị cho người dùng. |  |  |
| ten_bieu | varchar | Tên biểu báo cáo. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu. |  |  |
| ten_phong | varchar | Tên phòng hoặc đơn vị phụ trách biểu. |  |  |
| ma_nhom | varchar | Mã nhóm biểu. |  |  |
| ten_nhom | varchar | Tên nhóm biểu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính của số liệu trong biểu. |  |  |
| loai_bieu | varchar | Loại biểu theo nguồn (cột kind). |  |  |
| loai_ky | varchar | Chu kỳ báo cáo của biểu (ngày, tháng, quý, năm...). |  |  |
| ky_goc | varchar | Kỳ gốc (base_period) mà chu kỳ báo cáo được tính từ đó. |  |  |
| is_free | boolean | Cờ biểu tự do (is_free) theo nguồn. |  |  |
| sort_order | integer | Thứ tự sắp xếp biểu khi hiển thị. |  |  |
| da_khoa | boolean | Đúng nếu biểu đã bị khóa (nguồn có mốc locked_at_utc). |  |  |
| da_ngung | boolean | Đúng nếu biểu đã ngừng sử dụng (nguồn có mốc ngung_at_utc). |  |  |
| ten_bang_phang | varchar | Tên bảng số liệu phẳng của biểu ở schema ioc_<kho>_bieu: mã biểu viết thường, dấu '-' đổi thành '_'. |  |  |
| created_at_utc | timestamp(6) | Thời điểm tạo bản ghi ở nguồn (UTC). |  |  |
| updated_at_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất ở nguồn (UTC). |  |  |

### `silver.ext_demo__report_sheet`

Tờ khai của bộ file ngoài thử nghiệm.

- Model: `ext_demo__report_sheet` (table); file: `models/silver/external/ext_demo__report_sheet.sql`
- Nguồn trực tiếp: nguồn:raw.ext_demo__sheets

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | Khóa tờ khai: kho + ':' + id tờ khai; duy nhất trong toàn kho dữ liệu. |  |  |
| form_key | varchar | Khóa biểu của tờ khai (nối với stg_report_form.form_key). |  |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn). |  |  |
| sheet_id | uuid | Mã nội bộ (uuid) của tờ khai trong kho nguồn. |  |  |
| form_id | uuid | Mã nội bộ (uuid) của biểu trong kho nguồn. |  |  |
| ky | varchar | Mã kỳ báo cáo; kỳ ngày có dạng D<yyyy>-<mm>-<dd> (ví dụ D2026-10-18). |  |  |
| ngay_ky | date | Ngày của kỳ khi mã kỳ có dạng D<yyyy>-<mm>-<dd>; trống với kỳ khác. |  |  |
| trang_thai | varchar | Trạng thái chuẩn của tờ khai: nhap, cho_duyet, da_duyet, tra_lai; chua_phat_sinh khi nguồn không ghi trạng thái. |  |  |
| current_version | integer | Số phiên bản hiện hành của tờ khai. |  |  |
| submitted_version | integer | Số phiên bản đã được trình duyệt. |  |  |
| approved_version | integer | Số phiên bản đã được duyệt. |  |  |
| submitted_at_utc | timestamp(6) | Thời điểm trình tờ khai (UTC). |  |  |
| submitted_by | varchar | Tài khoản trình tờ khai. |  |  |
| submitted_to | varchar | Người hoặc đơn vị nhận trình duyệt. |  |  |
| approved_at_utc | timestamp(6) | Thời điểm duyệt tờ khai (UTC). |  |  |
| approved_by | varchar | Tài khoản duyệt tờ khai. |  |  |
| returned_at_utc | timestamp(6) | Thời điểm trả lại tờ khai (UTC). |  |  |
| returned_by | varchar | Tài khoản trả lại tờ khai. |  |  |
| changed_at_utc | timestamp(6) | Thời điểm thay đổi gần nhất của tờ khai (UTC). |  |  |
| changed_by | varchar | Tài khoản thực hiện thay đổi gần nhất. |  |  |
| nguon_tao | varchar | Nguồn tạo tờ khai (cột source ở nguồn). |  |  |
| created_at_utc | timestamp(6) | Thời điểm tạo bản ghi ở nguồn (UTC). |  |  |
| updated_at_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất ở nguồn (UTC). |  |  |

### `silver.stg_analytics_attp`

Cơ sở thực phẩm, ĐÃ BỎ cột cá nhân (tên chủ cơ sở, tên cơ sở, điện thoại, địa chỉ).

- Model: `stg_analytics_attp` (table); file: `models/silver/crawl/stg_analytics_attp.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__attp_mo__tbl_mo_antoanthucpham

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| loai_hinh | varchar | Loại hình cơ sở thực phẩm ('Chưa rõ' nếu trống). |  |  |
| phan_tuyen | varchar | Phân tuyến quản lý cơ sở ('Chưa rõ' nếu trống). |  |  |
| xa_phuong | varchar | Xã, phường nơi có cơ sở. |  |  |
| ngay_cap_gcn | date | Ngày cấp giấy chứng nhận ATTP. |  |  |
| ngay_het_han_gcn | date | Ngày hết hạn giấy chứng nhận ATTP. |  |  |
| _loaded_at | timestamp(6) with time zone | Lần đầu hệ thống thấy dòng này ở bảng đồng bộ (_first_seen_at); đồng bộ chỉ giữ bản mới nhất. |  |  |

### `silver.stg_analytics_bts`

Trạm BTS (mã trạm, xã, nhà mạng, 4G/5G, hạn kiểm định).

- Model: `stg_analytics_bts` (table); file: `models/silver/crawl/stg_analytics_bts.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__bts_mo__tbl_mo_trambts

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tram | varchar | Mã trạm BTS. | not_null; unique |  |
| xa_phuong | varchar | Xã, phường nơi đặt trạm ('Chưa rõ' nếu trống). |  |  |
| don_vi_quan_ly | varchar | Đơn vị hoặc nhà mạng quản lý trạm ('Chưa rõ' nếu trống). |  |  |
| co_4g | boolean | Đúng nếu trạm có công nghệ 4G. |  |  |
| co_5g | boolean | Đúng nếu trạm có công nghệ 5G. |  |  |
| do_cao_cot_m | double | Độ cao cột ăng-ten (mét). |  |  |
| ngay_het_han_kiem_dinh | date | Ngày hết hạn giấy kiểm định (nguồn nhập lẫn hai định dạng ngày, đã thử cả hai). |  |  |

### `silver.stg_analytics_cau`

Cầu trên đường bộ, đã ép kiểu và tách tên xã (CSDL Mở - Cầu hầm đường bộ).

- Model: `stg_analytics_cau` (table); file: `models/silver/crawl/stg_analytics_cau.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__cau_mo__tbl_mo_thongtin_cauham_duongbo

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

### `silver.stg_analytics_cho`

Chợ trên địa bàn, đã ép kiểu số (CSDL Mở - Thông tin Chợ).

- Model: `stg_analytics_cho` (table); file: `models/silver/crawl/stg_analytics_cho.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__cho_mo__tbl_mo_thongtin_cho

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ten_cho | varchar | Tên chợ. | not_null |  |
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

### `silver.stg_analytics_dan_cu`

Thôn, tổ dân phố đang hoạt động (số hộ, dân số, diện tích), đã bỏ họ tên người.

- Model: `stg_analytics_dan_cu` (table); file: `models/silver/crawl/stg_analytics_dan_cu.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__dgh_mo__tbl_mo_diagioihanhchinh

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường (tên đơn vị hành chính cấp xã). |  |  |
| ten | varchar | Tên thôn hoặc tổ dân phố. |  |  |
| loai | varchar | Loại đơn vị: Thôn, Tổ hoặc Khác. |  |  |
| so_ho | double | Số hộ gia đình. |  |  |
| dan_so | double | Dân số (người). |  |  |
| dien_tich_km2 | double | Diện tích theo nguồn (km2); nguồn lẫn đơn vị nên chưa đáng tin. |  |  |

### `silver.stg_analytics_du_lich`

Tài nguyên du lịch (phân loại và địa bàn).

- Model: `stg_analytics_du_lich` (table); file: `models/silver/crawl/stg_analytics_du_lich.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__tai_nguyen_dl__tk_ketquadieutratainguyendulich

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Địa bàn (xã, phường) của tài nguyên du lịch ('Chưa rõ' nếu trống). |  |  |
| kieu_tai_nguyen | varchar | Kiểu tài nguyên du lịch (địa hình, hang động, di sản...). |  |  |
| kieu_di_san | varchar | Kiểu di sản của tài nguyên. |  |  |

### `silver.stg_analytics_ngan_sach_chi`

_Chưa có mô tả bảng._

- Model: `stg_analytics_ngan_sach_chi` (table); file: `models/silver/crawl/stg_analytics_ngan_sach_chi.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__chi_ns__tk_csdl_chingansach_chitieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường (cột nguon_xa của nguồn gom 99 xã). |  |  |
| nam | integer | Năm báo cáo. |  |  |
| thang | integer | Tháng báo cáo. |  |  |
| ngay | integer | Ngày báo cáo. |  |  |
| ma_chi_tieu | varchar | Mã chỉ tiêu chi. |  |  |
| noi_dung_chi_tieu | varchar | Nội dung chỉ tiêu chi (đã bỏ khoảng trắng đầu). |  |  |
| cap_chi_tieu | integer | Cấp bậc của chỉ tiêu: số khoảng trắng đầu tên chia 4; cấp 0 là tổng, đã gồm các cấp con. |  |  |
| nsdp_ty | double | Chi ngân sách địa phương (tỷ đồng). |  |  |
| ns_tinh_ty | double | Chi ngân sách cấp tỉnh (tỷ đồng). |  |  |
| ns_xa_ty | double | Chi ngân sách cấp xã (tỷ đồng). |  |  |
| nstw_ty | double | Chi ngân sách trung ương (tỷ đồng). |  |  |

### `silver.stg_analytics_ngan_sach_thu`

_Chưa có mô tả bảng._

- Model: `stg_analytics_ngan_sach_thu` (table); file: `models/silver/crawl/stg_analytics_ngan_sach_thu.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__thu_ns__tk_thungansach_v4_thunsnn_capns

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường (cột nguon_xa của nguồn gom 99 xã). |  |  |
| nam | integer | Năm kết sổ. |  |  |
| thang | integer | Tháng kết sổ. |  |  |
| ngay | integer | Ngày kết sổ. |  |  |
| cap_ngan_sach | varchar | Cấp ngân sách (chuẩn hóa 'Ngân sách cấp huyện'). |  |  |
| thu_dong | double | Tổng thu của khoản kết sổ (đồng); có thể âm do điều chỉnh. |  |  |

### `silver.stg_analytics_sat_lo`

Điểm nguy cơ sạt lở đất, lũ quét (không có địa chỉ cụ thể).

- Model: `stg_analytics_sat_lo` (table); file: `models/silver/crawl/stg_analytics_sat_lo.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__sat_lo_mo__tbl_mo_thongtin_khuvuc_nguyco_satlo_luquet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| xa_phuong | varchar | Xã, phường nơi có điểm nguy cơ ('Chưa rõ' nếu trống). |  |  |
| muc_do_nguy_co | varchar | Mức độ nguy cơ sạt lở ('Chưa đánh giá' nếu trống). |  |  |
| so_ho_anh_huong | integer | Số hộ bị ảnh hưởng. |  |  |
| so_khau_anh_huong | integer | Số nhân khẩu bị ảnh hưởng. |  |  |

### `silver.stg_analytics_xang_dau`

Cửa hàng xăng dầu, 1 dòng/cửa hàng, đã bỏ liên hệ và địa chỉ.

- Model: `stg_analytics_xang_dau` (table); file: `models/silver/crawl/stg_analytics_xang_dau.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__xd_mo__tbl_mo_thongtin_cuahang_xangdau

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ten_cua_hang | varchar | Tên cửa hàng xăng dầu. | not_null; unique |  |
| xa_phuong | varchar | Xã, phường nơi đặt cửa hàng ('Chưa rõ' nếu trống). |  |  |
| dien_tich_m2 | double | Diện tích cửa hàng (m2). |  |  |
| co_chong_set | boolean | Đúng nếu cửa hàng có hệ thống chống sét. |  |  |
| so_cot_bom | integer | Số cột bơm. |  |  |
| so_voi_bom | integer | Số vòi bơm. |  |  |

### `silver.stg_audit_record`

Nhật ký thao tác người dùng đã làm sạch; đã bỏ cột chi tiết văn bản tự do.

- Model: `stg_audit_record` (table); file: `models/silver/stg_audit_record.sql`
- Nguồn trực tiếp: raw.public__audit_record

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| audit_id | uuid | Mã bản ghi nhật ký. | unique; not_null |  |
| tenant_id | uuid | Mã đơn vị thuê (tenant). |  |  |
| actor_user_id | uuid | Mã tài khoản thực hiện thao tác. |  |  |
| action | varchar | Mã hành động đầy đủ (ví dụ ui.xem_bieu). |  |  |
| nhom_hanh_dong | varchar | Nhóm hành động: phần của action trước dấu chấm đầu tiên. |  |  |
| la_hanh_vi_giao_dien | boolean | Đúng nếu action bắt đầu bằng 'ui.' (thao tác trên giao diện, thường là nhiễu khi thống kê). |  |  |
| target_type | varchar | Loại đối tượng bị tác động. |  |  |
| target_id | varchar | Mã đối tượng bị tác động. |  |  |
| ket_qua | varchar | Kết quả thao tác (ok hoặc denied). |  |  |
| kho | varchar | Kho hoặc phạm vi nơi xảy ra thao tác (scope_store). |  |  |
| created_at_utc | timestamp(6) | Thời điểm ghi nhật ký (UTC). |  |  |
| ngay | date | Ngày ghi nhật ký (cắt từ created_at_utc). |  |  |

### `silver.stg_bieu_danh_muc`

Danh mục biểu có bảng số liệu phẳng, gộp từ các kho.

- Model: `stg_bieu_danh_muc` (table); file: `models/silver/stg_bieu_danh_muc.sql`
- Nguồn trực tiếp: raw.bieu__danh_muc, silver.ext_demo__bieu_danh_muc

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Mã kho nộp biểu. |  |  |
| ten_bang | varchar | Tên bảng số liệu phẳng của biểu (schema ioc_<kho>_bieu). |  |  |
| ma_bieu | varchar | Mã biểu báo cáo. |  |  |
| ten_bieu | varchar | Tên biểu báo cáo. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu (cột phong ở nguồn). |  |  |
| loai_ky | varchar | Chu kỳ báo cáo của biểu. |  |  |
| ky_goc | varchar | Kỳ gốc mà chu kỳ báo cáo được tính từ đó. |  |  |

### `silver.stg_bieu_so_lieu`

Số liệu từng ô của các biểu phẳng, gộp về một dạng chung (kho, biểu, kỳ, dòng, cột, giá trị).

- Model: `stg_bieu_so_lieu` (table); file: `models/silver/stg_bieu_so_lieu.sql`
- Nguồn trực tiếp: raw.bieu_so_lieu__khcnbc, raw.bieu_so_lieu__phuonglaocai, raw.bieu_so_lieu__snnmt, raw.bieu_so_lieu__stc, raw.bieu_so_lieu__syt, raw.bieu_so_lieu__ttcntt, raw.bieu_so_lieu__xatranyen, silver.ext_demo__bieu_so_lieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Mã kho nộp biểu. |  |  |
| bang | varchar | Tên bảng số liệu phẳng chứa ô. |  |  |
| ky | varchar | Mã kỳ báo cáo của số liệu. |  |  |
| ma_dong | varchar | Mã dòng trong biểu. |  |  |
| thu_tu_dong | integer | Thứ tự dòng khi hiển thị. |  |  |
| loai_dong | varchar | Loại dòng theo nguồn (dòng dữ liệu, dòng tổng...). |  |  |
| cap | integer | Cấp bậc của dòng trong cây dòng của biểu. |  |  |
| phien_ban | integer | Số phiên bản số liệu đã duyệt. |  |  |
| duyet_boi | varchar | Tài khoản duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) | Thời điểm duyệt số liệu. |  |  |
| ngay_nhap_lieu | date | Ngày nhập liệu. |  |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |
| cot | varchar | Mã cột trong biểu. |  |  |
| gia_tri_chu | varchar | Giá trị của ô dạng chữ. |  |  |
| gia_tri_so | decimal(38,10) | Giá trị của ô dạng số; trống nếu ô là chữ. |  |  |
| nhan_cot | varchar | Nhãn cột do nguồn ngoài cung cấp; nguồn nội bộ để trống (nhãn lấy từ raw_bieu_cot). |  |  |

### `silver.stg_de_an_xhcn_bao_cao`

Báo cáo Đề án xã hội hóa đã làm sạch.

- Model: `stg_de_an_xhcn_bao_cao` (table); file: `models/silver/stg_de_an_xhcn_bao_cao.sql`
- Nguồn trực tiếp: raw.ioc_dean_xhcn__xh_bao_cao

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| bao_cao_id | uuid | Mã báo cáo. |  |  |
| loai | varchar | Loại báo cáo: tc (tiêu chí) hoặc nv (nhiệm vụ). |  |  |
| ma | varchar | Mã nhiệm vụ (loại nv) hoặc số thứ tự tiêu chí (loại tc). |  |  |
| phan | varchar | Phần của đề án mà báo cáo thuộc về. |  |  |
| ky_ma | varchar | Mã kỳ báo cáo. |  |  |
| pct | integer | Phần trăm hoàn thành. |  |  |
| tien_do | varchar | Tiến độ theo nguồn. |  |  |
| trang_thai_duyet | varchar | Trạng thái duyệt báo cáo (cột duyet ở nguồn). |  |  |
| nop_luc_utc | timestamp(6) | Thời điểm nộp báo cáo (UTC). |  |  |
| duyet_luc_utc | timestamp(6) | Thời điểm duyệt báo cáo (UTC). |  |  |
| phien_ban | integer | Số phiên bản báo cáo. |  |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |

### `silver.stg_dia_ban_diem`

Lớp điểm tọa độ WGS84 đã làm sạch (đảo kinh/vĩ độ ngược, đổi VN2000 sang WGS84). Điểm không có tọa độ hợp lệ bị loại.

- Model: `stg_dia_ban_diem` (table); file: `models/silver/crawl/stg_dia_ban_diem.sql`
- Nguồn trực tiếp: nguồn:raw.ext_sync__bts_mo__tbl_mo_trambts, nguồn:raw.ext_sync__cau_mo__tbl_mo_thongtin_cauham_duongbo, nguồn:raw.ext_sync__sat_lo_mo__tbl_mo_thongtin_khuvuc_nguyco_satlo_luquet, nguồn:raw.ext_sync__tai_nguyen_dl__tk_ketquadieutratainguyendulich, nguồn:raw.ext_sync__thang_canh_mo__tbl_mo_danhlam_thangcanh, nguồn:raw.ext_sync__xd_mo__tbl_mo_thongtin_cuahang_xangdau

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| loai | varchar | Loại điểm: Trạm BTS, Cửa hàng xăng dầu, Cầu, Tài nguyên du lịch hoặc Điểm nguy cơ sạt lở. |  |  |
| ten | varchar | Tên điểm (trống với điểm nguy cơ sạt lở). |  |  |
| xa_phuong | varchar | Xã, phường nơi có điểm. |  |  |
| thuoc_tinh | varchar | Thuộc tính phụ của điểm: nhà mạng (BTS), tình trạng (cầu), kiểu tài nguyên (du lịch), mức nguy cơ (sạt lở). |  |  |
| vi_do | double | Vĩ độ WGS84 sau khi làm sạch (đảo ngược nếu ghi ngược, đổi VN2000 sang WGS84). | not_null |  |
| kinh_do | double | Kinh độ WGS84 sau khi làm sạch. | not_null |  |

### `silver.stg_dieu_hanh_nhiem_vu`

Nhiệm vụ điều hành đã làm sạch.

- Model: `stg_dieu_hanh_nhiem_vu` (table); file: `models/silver/stg_dieu_hanh_nhiem_vu.sql`
- Nguồn trực tiếp: raw.ioc_dieu_hanh__nhiem_vu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| nhiem_vu_id | uuid | Mã nhiệm vụ. |  |  |
| ma_co_quan | varchar | Mã cơ quan giao nhiệm vụ. |  |  |
| nguon | varchar | Nguồn phát sinh nhiệm vụ. |  |  |
| ma_nguon | varchar | Mã nhiệm vụ ở hệ thống nguồn. |  |  |
| trich_yeu | varchar | Nội dung tóm tắt của nhiệm vụ. |  |  |
| don_vi_chu_tri | varchar | Đơn vị chủ trì thực hiện. |  |  |
| ngay_giao | date | Ngày giao nhiệm vụ. |  |  |
| han_hoan_thanh | date | Hạn phải hoàn thành. |  |  |
| ngay_hoan_thanh | date | Ngày thực tế hoàn thành; trống nếu chưa xong. |  |  |
| trang_thai | varchar | Trạng thái nhiệm vụ theo nguồn. |  |  |
| phan_tram | integer | Phần trăm hoàn thành. |  |  |
| nhom | varchar | Nhóm nhiệm vụ. |  |  |
| thuong_xuyen | boolean | Đúng nếu là nhiệm vụ thường xuyên. |  |  |
| tien_do | varchar | Tiến độ thực hiện theo nguồn. |  |  |
| nap_luc_utc | timestamp(6) | Thời điểm nạp bản ghi vào kho điều hành (UTC). |  |  |
| cap_nhat_luc_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất (UTC). |  |  |

### `silver.stg_dieu_hanh_phan_anh`

Phản ánh hiện trường đã làm sạch.

- Model: `stg_dieu_hanh_phan_anh` (table); file: `models/silver/stg_dieu_hanh_phan_anh.sql`
- Nguồn trực tiếp: raw.ioc_dieu_hanh__phan_anh

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| phan_anh_id | uuid | Mã phản ánh. |  |  |
| ma_co_quan | varchar | Mã cơ quan tiếp nhận. |  |  |
| nguon | varchar | Nguồn phản ánh. |  |  |
| ma_nguon | varchar | Mã phản ánh ở hệ thống nguồn. |  |  |
| ma | varchar | Mã phản ánh. |  |  |
| ma_linh_vuc | varchar | Mã lĩnh vực của phản ánh. |  |  |
| linh_vuc | varchar | Tên lĩnh vực của phản ánh. |  |  |
| ma_to_dan_pho | varchar | Mã tổ dân phố nơi phát sinh phản ánh. |  |  |
| to_dan_pho | varchar | Tên tổ dân phố nơi phát sinh phản ánh. |  |  |
| khu_vuc | varchar | Khu vực phát sinh phản ánh. |  |  |
| phong_xu_ly | varchar | Phòng được giao xử lý. |  |  |
| thoi_diem_tiep_nhan_utc | timestamp(6) | Thời điểm tiếp nhận phản ánh (UTC). |  |  |
| han_xu_ly_utc | timestamp(6) | Hạn xử lý phản ánh (UTC). |  |  |
| thoi_diem_xu_ly_utc | timestamp(6) | Thời điểm xử lý xong (UTC); trống nếu chưa xử lý. |  |  |
| trang_thai | varchar | Trạng thái xử lý phản ánh. |  |  |
| nap_luc_utc | timestamp(6) | Thời điểm nạp bản ghi vào kho điều hành (UTC). |  |  |

### `silver.stg_iot_measurements`

Số đo trạm quan trắc (parse JSON gốc), khử trùng theo (trạm, chỉ số, thời điểm đo).

- Model: `stg_iot_measurements` (table); file: `models/silver/iot/stg_iot_measurements.sql`
- Nguồn trực tiếp: nguồn:raw.iot__stations_raw

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tram | varchar | Mã trạm quan trắc. | not_null |  |
| ten_tram | varchar | Tên trạm quan trắc. |  |  |
| loai_moi_truong | varchar | Loại môi trường của trạm (environment_type). |  |  |
| ma_don_vi_hanh_chinh | varchar | Mã đơn vị hành chính của trạm (admin_unit_key). |  |  |
| vi_do | double | Vĩ độ trạm. |  |  |
| kinh_do | double | Kinh độ trạm. |  |  |
| trang_thai_ket_noi | varchar | Trạng thái kết nối của trạm (ONLINE, OFFLINE). |  |  |
| ma_chi_so | varchar | Mã chỉ số đo. | not_null |  |
| ten_chi_so | varchar | Tên chỉ số đo. |  |  |
| nhom_chi_so | varchar | Nhóm chỉ số đo. |  |  |
| don_vi | varchar | Đơn vị đo của chỉ số. |  |  |
| gia_tri | double | Giá trị đo. |  |  |
| thoi_diem_do | timestamp(6) with time zone | Thời điểm thiết bị đo (measured_at). | not_null |  |
| thoi_diem_lay | timestamp(6) with time zone | Thời điểm hệ thống lấy dữ liệu từ API đối tác. |  |  |

### `silver.stg_nguoi_dung`

Tài khoản người dùng đã làm sạch; đã bỏ mật khẩu băm, email, điện thoại, CCCD, ảnh.

- Model: `stg_nguoi_dung` (table); file: `models/silver/stg_nguoi_dung.sql`
- Nguồn trực tiếp: raw.public__aspnetusers

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| user_id | uuid | Mã tài khoản người dùng. | unique; not_null |  |
| tenant_id | uuid | Mã đơn vị thuê (tenant) của tài khoản. |  |  |
| user_name | varchar | Tên đăng nhập. |  |  |
| display_name | varchar | Tên hiển thị. |  |  |
| chuc_danh_hien_thi | varchar | Chức danh hiển thị của tài khoản (cột title ở nguồn). |  |  |
| gioi_tinh | integer | Giới tính theo nguồn. |  |  |
| ma_can_bo | varchar | Mã cán bộ (employee_id). |  |  |
| external_ref | varchar | Mã tham chiếu tới hệ thống ngoài. |  |  |
| ma_nhom_quyen | varchar | Mã nhóm quyền của tài khoản. |  |  |
| trang_thai_code | integer | Mã trạng thái tài khoản theo nguồn. |  |  |
| must_change_password | boolean | Đúng nếu tài khoản bắt buộc đổi mật khẩu ở lần đăng nhập sau. |  | ĐÃ DUYỆT: cờ true/false bắt đổi mật khẩu |
| da_xoa | boolean | Đúng nếu tài khoản đã bị xóa mềm (có mốc deleted_at_utc). |  |  |
| deleted_at_utc | timestamp(6) | Thời điểm xóa mềm tài khoản (UTC); trống nếu chưa xóa. |  |  |

### `silver.stg_org_unit`

Đơn vị/cơ quan đã làm sạch.

- Model: `stg_org_unit` (table); file: `models/silver/stg_org_unit.sql`
- Nguồn trực tiếp: raw.public__org_unit

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| org_unit_id | uuid | Mã đơn vị. | unique; not_null |  |
| tenant_id | uuid | Mã đơn vị thuê (tenant). |  |  |
| ten_don_vi | varchar | Tên đơn vị. |  |  |
| ma_don_vi | varchar | Mã đơn vị. |  |  |
| parent_id | uuid | Mã đơn vị cấp trên; trống nếu là đơn vị gốc. |  |  |
| sort_order | integer | Thứ tự sắp xếp trong cùng cấp. |  |  |
| da_xoa | boolean | Đúng nếu đơn vị đã bị xóa mềm. |  |  |

### `silver.stg_report_form`

Biểu báo cáo đã làm sạch, gộp từ các kho nộp biểu (và bộ file ngoài thử nghiệm).

- Model: `stg_report_form` (table); file: `models/silver/stg_report_form.sql`
- Nguồn trực tiếp: raw.cdc_state_ioc_public__report_form, raw.khcnbc__report_form, raw.phuonglaocai__report_form, raw.snnmt__report_form, raw.syt__report_form, raw.xatranyen__report_form, silver.ext_demo__report_form

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | varchar | Khóa biểu: kho + ':' + id biểu; duy nhất trong toàn kho dữ liệu. | unique; not_null |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn, ví dụ phường, sở); là phần đầu của các khóa. |  |  |
| form_id | uuid | Mã nội bộ (uuid) của biểu trong kho nguồn. |  |  |
| ma_bieu | varchar | Mã biểu báo cáo (ví dụ VP-01-3). |  |  |
| ma_hien_thi | varchar | Mã biểu hiển thị cho người dùng. |  |  |
| ten_bieu | varchar | Tên biểu báo cáo. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu. |  |  |
| ten_phong | varchar | Tên phòng hoặc đơn vị phụ trách biểu. |  |  |
| ma_nhom | varchar | Mã nhóm biểu. |  |  |
| ten_nhom | varchar | Tên nhóm biểu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính của số liệu trong biểu. |  |  |
| loai_bieu | varchar | Loại biểu theo nguồn (cột kind). |  |  |
| loai_ky | varchar | Chu kỳ báo cáo của biểu (ngày, tháng, quý, năm...). |  |  |
| ky_goc | varchar | Kỳ gốc (base_period) mà chu kỳ báo cáo được tính từ đó. |  |  |
| is_free | boolean | Cờ biểu tự do (is_free) theo nguồn. |  |  |
| sort_order | integer | Thứ tự sắp xếp biểu khi hiển thị. |  |  |
| da_khoa | boolean | Đúng nếu biểu đã bị khóa (nguồn có mốc locked_at_utc). |  |  |
| da_ngung | boolean | Đúng nếu biểu đã ngừng sử dụng (nguồn có mốc ngung_at_utc). |  |  |
| ten_bang_phang | varchar | Tên bảng số liệu phẳng của biểu ở schema ioc_<kho>_bieu: mã biểu viết thường, dấu '-' đổi thành '_'. |  |  |
| created_at_utc | timestamp(6) | Thời điểm tạo bản ghi ở nguồn (UTC). |  |  |
| updated_at_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất ở nguồn (UTC). |  |  |

### `silver.stg_report_form_acl`

Quyền truy cập từng biểu theo người dùng.

- Model: `stg_report_form_acl` (table); file: `models/silver/stg_report_form_acl.sql`
- Nguồn trực tiếp: raw.public__report_form_acl

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| acl_id | uuid | Mã bản ghi quyền. |  |  |
| kho | varchar | Kho nơi quyền được cấp. |  |  |
| ma_bieu | varchar | Mã biểu mà quyền áp dụng. |  |  |
| user_name | varchar | Tên đăng nhập được cấp quyền. |  |  |
| quyen | varchar | Loại quyền được cấp trên biểu (xem, nhập, duyệt). |  |  |
| cap_them | boolean | Quyền cấp thêm theo nguồn (cột cap_them). |  |  |
| het_han_utc | timestamp(6) | Thời điểm quyền hết hiệu lực (UTC); trống nếu không hết hạn. |  |  |
| created_at_utc | timestamp(6) | Thời điểm cấp quyền (UTC). |  |  |

### `silver.stg_report_han_nop`

Hạn nộp báo cáo theo biểu và chu kỳ.

- Model: `stg_report_han_nop` (table); file: `models/silver/stg_report_han_nop.sql`
- Nguồn trực tiếp: raw.public__report_han_nop

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| han_nop_id | uuid | Mã quy tắc hạn nộp. |  |  |
| kho | varchar | Kho áp dụng hạn nộp. |  |  |
| ma_bieu | varchar | Mã biểu có hạn nộp. |  |  |
| dang_bat | boolean | Đúng nếu quy tắc hạn nộp đang bật. |  |  |
| chu_ky | varchar | Chu kỳ nộp (tháng, quý, năm...). |  |  |
| thu | integer | Thứ trong tuần phải nộp (với chu kỳ theo tuần). |  |  |
| ngay | integer | Ngày trong tháng phải nộp. |  |  |
| thang | integer | Tháng phải nộp (với chu kỳ quý, năm). |  |  |
| gio | varchar | Giờ phải nộp. |  |  |
| bao_cao_ky_truoc | boolean | Cờ bao_cao_ky_truoc của nguồn: hạn nộp áp dụng cho báo cáo của kỳ trước. |  |  |
| hieu_luc_tu | date | Thời điểm quy tắc bắt đầu có hiệu lực. |  |  |
| cap_nhat_luc | timestamp(6) with time zone | Thời điểm cập nhật quy tắc gần nhất. |  |  |

### `silver.stg_report_sheet`

Tờ khai (biểu x kỳ x đơn vị) đã làm sạch với trạng thái chuẩn hóa.

- Model: `stg_report_sheet` (table); file: `models/silver/stg_report_sheet.sql`
- Nguồn trực tiếp: raw.cdc_state_ioc_public__report_sheet, raw.khcnbc__report_sheet, raw.phuonglaocai__report_sheet, raw.snnmt__report_sheet, raw.syt__report_sheet, raw.xatranyen__report_sheet, silver.ext_demo__report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | Khóa tờ khai: kho + ':' + id tờ khai; duy nhất trong toàn kho dữ liệu. | unique; not_null |  |
| form_key | varchar | Khóa biểu của tờ khai (nối với stg_report_form.form_key). | not_null; relationships→stg_report_form.form_key |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn). |  |  |
| sheet_id | uuid | Mã nội bộ (uuid) của tờ khai trong kho nguồn. |  |  |
| form_id | uuid | Mã nội bộ (uuid) của biểu trong kho nguồn. |  |  |
| ky | varchar | Mã kỳ báo cáo; kỳ ngày có dạng D<yyyy>-<mm>-<dd> (ví dụ D2026-10-18). |  |  |
| ngay_ky | date | Ngày của kỳ khi mã kỳ có dạng D<yyyy>-<mm>-<dd>; trống với kỳ khác. |  |  |
| trang_thai | varchar | Trạng thái chuẩn của tờ khai: nhap, cho_duyet, da_duyet, tra_lai; chua_phat_sinh khi nguồn không ghi trạng thái. |  |  |
| current_version | integer | Số phiên bản hiện hành của tờ khai. |  |  |
| submitted_version | integer | Số phiên bản đã được trình duyệt. |  |  |
| approved_version | integer | Số phiên bản đã được duyệt. |  |  |
| submitted_at_utc | timestamp(6) | Thời điểm trình tờ khai (UTC). |  |  |
| submitted_by | varchar | Tài khoản trình tờ khai. |  |  |
| submitted_to | varchar | Người hoặc đơn vị nhận trình duyệt. |  |  |
| approved_at_utc | timestamp(6) | Thời điểm duyệt tờ khai (UTC). |  |  |
| approved_by | varchar | Tài khoản duyệt tờ khai. |  |  |
| returned_at_utc | timestamp(6) | Thời điểm trả lại tờ khai (UTC). |  |  |
| returned_by | varchar | Tài khoản trả lại tờ khai. |  |  |
| changed_at_utc | timestamp(6) | Thời điểm thay đổi gần nhất của tờ khai (UTC). |  |  |
| changed_by | varchar | Tài khoản thực hiện thay đổi gần nhất. |  |  |
| nguon_tao | varchar | Nguồn tạo tờ khai (cột source ở nguồn). |  |  |
| created_at_utc | timestamp(6) | Thời điểm tạo bản ghi ở nguồn (UTC). |  |  |
| updated_at_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất ở nguồn (UTC). |  |  |

### `silver.stg_skhcn_so_lieu`

Số liệu chỉ tiêu Sở KHCN, nối chỉ tiêu và số liệu.

- Model: `stg_skhcn_so_lieu` (table); file: `models/silver/stg_skhcn_so_lieu.sql`
- Nguồn trực tiếp: raw.skhcn__chi_tieu, raw.skhcn__so_lieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| so_lieu_id | uuid | Mã ô số liệu (chỉ tiêu x kỳ). |  |  |
| chi_tieu_id | uuid | Mã chỉ tiêu. |  |  |
| ma_chi_tieu | varchar | Mã chỉ tiêu. |  |  |
| khoi | varchar | Khối chỉ tiêu. |  |  |
| stt | varchar | Số thứ tự chỉ tiêu. |  |  |
| ten_chi_tieu | varchar | Tên chỉ tiêu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính của chỉ tiêu. |  |  |
| loai_ky | varchar | Loại kỳ báo cáo của chỉ tiêu. |  |  |
| ky_ma | varchar | Mã kỳ báo cáo. |  |  |
| trang_thai | varchar | Trạng thái số liệu (nhập, trình, duyệt). |  |  |
| phien_ban | integer | Số phiên bản số liệu. |  |  |
| so_nhap | decimal(38,10) | Số do đơn vị nhập (cột gia_tri_so). |  |  |
| so_duyet | decimal(38,10) | Số đã được duyệt; chỉ có khi trạng thái là da_duyet. |  |  |
| chu_duyet | varchar | Giá trị dạng chữ đã duyệt. |  |  |
| nhap_luc_utc | timestamp(6) | Thời điểm nhập số liệu (UTC). |  |  |
| trinh_luc_utc | timestamp(6) | Thời điểm trình duyệt (UTC). |  |  |
| duyet_luc_utc | timestamp(6) | Thời điểm duyệt (UTC). |  |  |
| nop_lan_dau_utc | timestamp(6) | Thời điểm nộp lần đầu (UTC). |  |  |
| chi_tieu_da_xoa | boolean | Đúng nếu chỉ tiêu đã bị xóa. |  |  |

### `silver.stg_tai_san_cong`

Tài sản công đã làm sạch; đã bỏ cột tên cá nhân người quản lý.

- Model: `stg_tai_san_cong` (table); file: `models/silver/stg_tai_san_cong.sql`
- Nguồn trực tiếp: raw.ioc_stc_bieu__tsc_tai_san

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tai_san | varchar | Mã tài sản công. |  |  |
| ten_tai_san | varchar | Tên tài sản. |  |  |
| ma_loai | bigint | Mã loại tài sản. |  |  |
| ten_loai | varchar | Tên loại tài sản. |  |  |
| ma_nhom | varchar | Mã nhóm tài sản. |  |  |
| ten_nhom | varchar | Tên nhóm tài sản. |  |  |
| ma_don_vi | bigint | Mã đơn vị quản lý tài sản. |  |  |
| ten_don_vi | varchar | Tên đơn vị quản lý tài sản. |  |  |
| nguon_hinh_thanh | varchar | Nguồn hình thành tài sản. |  |  |
| so_luong | decimal(28,6) | Số lượng. |  |  |
| trang_thai_id | integer | Mã trạng thái tài sản. |  |  |
| ngay_ghi_tang | timestamp(6) with time zone | Ngày ghi tăng tài sản. |  |  |
| nguyen_gia | decimal(28,6) | Nguyên giá (đồng). |  |  |
| gia_tri_con_lai | decimal(28,6) | Giá trị còn lại (đồng). |  |  |
| hao_mon_luy_ke | decimal(28,6) | Giá trị hao mòn lũy kế. |  |  |
| khau_hao_luy_ke | decimal(28,6) | Giá trị khấu hao lũy kế. |  |  |
| dien_tich | decimal(28,6) | Diện tích (đất, nhà, công trình). |  |  |
| nam_xay_dung | integer | Năm xây dựng. |  |  |
| nap_luc | timestamp(6) with time zone | Thời điểm nạp bản ghi vào kho nguồn. |  |  |

### `silver.stg_tinh_uy_chi_tieu`

Số liệu chỉ tiêu Tỉnh ủy đã làm sạch.

- Model: `stg_tinh_uy_chi_tieu` (table); file: `models/silver/stg_tinh_uy_chi_tieu.sql`
- Nguồn trực tiếp: raw.tinh_uy__fact_data_model

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| fact_id | uuid | Mã dòng số liệu chỉ tiêu. |  |  |
| chi_tieu_id | uuid | Mã chỉ tiêu. |  |  |
| chi_tieu_ma | varchar | Mã chỉ tiêu. |  |  |
| stt | varchar | Số thứ tự chỉ tiêu. |  |  |
| ten_chi_tieu | varchar | Tên chỉ tiêu. |  |  |
| stt_cha | varchar | Số thứ tự của chỉ tiêu cha. |  |  |
| ten_chi_tieu_cha | varchar | Tên chỉ tiêu cha. |  |  |
| don_vi_tinh | varchar | Đơn vị tính. |  |  |
| loai_ky_so_lieu | varchar | Loại kỳ của số liệu. |  |  |
| loai_so_lieu | varchar | Loại số liệu: uoc_tinh (ước tính) hoặc chinh_thuc (chính thức). |  |  |
| ke_hoach_nam | decimal(38,10) | Kế hoạch cả năm. |  |  |
| ke_hoach_nam_chu | varchar | Kế hoạch cả năm dạng chữ. |  |  |
| gia_tri | decimal(38,10) | Giá trị thực hiện của kỳ. |  |  |
| gia_tri_chu | varchar | Giá trị thực hiện dạng chữ. |  |  |
| ky_ma | varchar | Mã kỳ số liệu. |  |  |
| ten_ky | varchar | Tên kỳ số liệu hiển thị (cột ky_so_lieu). |  |  |
| loai_ky | varchar | Loại kỳ: thang, quy, 6thang, 9thang, nam. |  |  |
| nam | integer | Năm của số liệu. |  |  |
| ap_dung | boolean | Cờ áp dụng của chỉ tiêu theo nguồn. |  |  |
| linh_vuc_ma | varchar | Mã lĩnh vực. |  |  |
| linh_vuc | varchar | Tên lĩnh vực. |  |  |
| khoi_ma | varchar | Mã khối. |  |  |
| khoi | varchar | Tên khối. |  |  |
| don_vi_chu_tri | varchar | Đơn vị chủ trì chỉ tiêu. |  |  |
| don_vi_chu_tri_ma | varchar | Mã đơn vị chủ trì. |  |  |
| don_vi_cha | varchar | Đơn vị cấp trên của đơn vị chủ trì. |  |  |
| don_vi_cha_ma | varchar | Mã đơn vị cấp trên. |  |  |
| nguoi_duyet | varchar | Người duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) with time zone | Thời điểm duyệt. |  |  |
| cap_nhat_luc | timestamp(6) with time zone | Thời điểm cập nhật gần nhất. |  |  |
| thu_tu | integer | Thứ tự sắp xếp khi hiển thị. |  |  |
| nguon_ghi | varchar | Nguồn ghi số liệu. |  |  |

### `silver.stg_user_org_unit`

Quan hệ người dùng thuộc đơn vị nào, chức vụ, chức danh.

- Model: `stg_user_org_unit` (table); file: `models/silver/stg_user_org_unit.sql`
- Nguồn trực tiếp: raw.public__org_position, raw.public__org_title, raw.public__user_org_unit

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| user_org_unit_id | uuid | Mã bản ghi quan hệ người dùng thuộc đơn vị. |  |  |
| user_id | uuid | Mã tài khoản người dùng. | relationships→stg_nguoi_dung.user_id |  |
| org_unit_id | uuid | Mã đơn vị mà người dùng thuộc về. | relationships→stg_org_unit.org_unit_id |  |
| position_id | uuid | Mã chức vụ. |  |  |
| ten_chuc_vu | varchar | Tên chức vụ (nối từ danh mục chức vụ). |  |  |
| title_id | uuid | Mã chức danh. |  |  |
| ten_chuc_danh | varchar | Tên chức danh (nối từ danh mục chức danh). |  |  |
| is_primary | boolean | Đúng nếu đây là đơn vị chính của người dùng. |  |  |
| da_xoa | boolean | Đúng nếu quan hệ đã bị xóa mềm. |  |  |

