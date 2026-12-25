# Từ điển dữ liệu: tầng DWH (dim/fct dùng chung)

14 bảng. Sinh tự động 2026-12-25 03:16 UTC.

## Schema `dwh`

### `dwh.dim_bieu`

Danh mục biểu báo cáo đã chuẩn hóa, một dòng một biểu, kèm cờ đã có bảng phẳng. Dùng nối với các bảng số liệu.

- Model: `dim_bieu` (table); file: `models/dwh/dim_bieu.sql`
- Nguồn trực tiếp: silver.stg_bieu_danh_muc, silver.stg_report_form

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| form_key | varchar | Khóa biểu: kho + ':' + id biểu; duy nhất trong toàn kho dữ liệu. | unique; not_null |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn, ví dụ phường, sở); là phần đầu của các khóa. |  |  |
| ma_bieu | varchar | Mã biểu báo cáo (ví dụ VP-01-3). |  |  |
| ma_hien_thi | varchar | Mã biểu hiển thị cho người dùng. |  |  |
| ten_bieu | varchar | Tên biểu báo cáo. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu. |  |  |
| ten_phong | varchar | Tên phòng hoặc đơn vị phụ trách biểu. |  |  |
| ma_nhom | varchar | Mã nhóm biểu. |  |  |
| ten_nhom | varchar | Tên nhóm biểu. |  |  |
| loai_ky | varchar | Chu kỳ báo cáo của biểu (ngày, tháng, quý, năm...). |  |  |
| da_khoa | boolean | Đúng nếu biểu đã bị khóa (nguồn có mốc locked_at_utc). |  |  |
| da_ngung | boolean | Đúng nếu biểu đã ngừng sử dụng (nguồn có mốc ngung_at_utc). |  |  |
| ten_bang_phang | varchar | Tên bảng số liệu phẳng của biểu ở schema ioc_<kho>_bieu: mã biểu viết thường, dấu '-' đổi thành '_'. |  |  |
| has_bang_phang | boolean | Đúng nếu biểu đã có bảng số liệu phẳng đã duyệt (khớp tên bảng trong stg_bieu_danh_muc). |  |  |

### `dwh.dim_don_vi`

Cây đơn vị hành chính/cơ quan (cấp, đường dẫn từ gốc). Dùng để gom số liệu theo đơn vị.

- Model: `dim_don_vi` (table); file: `models/dwh/dim_don_vi.sql`
- Nguồn trực tiếp: silver.stg_org_unit

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| org_unit_id | uuid | Mã đơn vị. | unique; not_null |  |
| ten_don_vi | varchar | Tên đơn vị. |  |  |
| ma_don_vi | varchar | Mã đơn vị. |  |  |
| parent_id | uuid | Mã đơn vị cấp trên; trống nếu là đơn vị gốc. |  |  |
| cap | integer | Cấp trong cây đơn vị (1 là gốc). |  |  |
| duong_dan | varchar | Đường dẫn từ gốc đến đơn vị, nối tên bằng ' > '. |  |  |
| sort_order | integer | Thứ tự sắp xếp trong cùng cấp. |  |  |

### `dwh.dim_ky`

Danh mục kỳ báo cáo (tháng, quý, năm) tách ngày, tháng, năm từ mã kỳ.

- Model: `dim_ky` (table); file: `models/dwh/dim_ky.sql`
- Nguồn trực tiếp: silver.stg_bieu_so_lieu, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ky | varchar | Mã kỳ báo cáo (ví dụ D2026-10-18). | unique; not_null |  |
| ngay | date | Ngày của kỳ khi mã kỳ có dạng D<yyyy>-<mm>-<dd>; trống với kỳ khác. |  |  |
| loai_ky_code | varchar | Ký tự đầu của mã kỳ (D là kỳ ngày). |  |  |
| nam | integer | Năm của kỳ (tách từ mã kỳ dạng ngày). |  |  |
| thang | integer | Tháng của kỳ (tách từ mã kỳ dạng ngày). |  |  |

### `dwh.dim_nguoi_dung`

Danh mục người dùng hệ thống kèm đơn vị chính và nhóm quyền. Chứa thông tin cá nhân dạng tên tài khoản; đã loại mật khẩu, email, số điện thoại.

- Model: `dim_nguoi_dung` (table); file: `models/dwh/dim_nguoi_dung.sql`
- Nguồn trực tiếp: dwh.dim_don_vi, silver.stg_nguoi_dung, silver.stg_user_org_unit

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| user_id | uuid | Mã tài khoản người dùng. | unique; not_null |  |
| user_name | varchar | Tên đăng nhập. |  |  |
| display_name | varchar | Tên hiển thị. |  |  |
| ma_can_bo | varchar | Mã cán bộ (employee_id). |  |  |
| ma_nhom_quyen | varchar | Mã nhóm quyền của tài khoản. |  |  |
| trang_thai_code | integer | Mã trạng thái tài khoản theo nguồn. |  |  |
| da_xoa | boolean | Đúng nếu tài khoản đã bị xóa mềm (có mốc deleted_at_utc). |  |  |
| don_vi_chinh_id | uuid | Mã đơn vị chính của người dùng. |  |  |
| don_vi_chinh | varchar | Tên đơn vị chính của người dùng. |  |  |
| ten_chuc_vu | varchar | Tên chức vụ (nối từ danh mục chức vụ). |  |  |
| ten_chuc_danh | varchar | Tên chức danh (nối từ danh mục chức danh). |  |  |

### `dwh.fct_chi_tieu_skhcn`

Chỉ tiêu Sở KHCN theo kỳ (số nhập, số duyệt), đã bỏ chỉ tiêu bị xóa.

- Model: `fct_chi_tieu_skhcn` (table); file: `models/dwh/fct_chi_tieu_skhcn.sql`
- Nguồn trực tiếp: silver.stg_skhcn_so_lieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| so_lieu_id | uuid | Mã ô số liệu (chỉ tiêu x kỳ). |  |  |
| ma_chi_tieu | varchar | Mã chỉ tiêu. |  |  |
| khoi | varchar | Khối chỉ tiêu. |  |  |
| stt | varchar | Số thứ tự chỉ tiêu. |  |  |
| ten_chi_tieu | varchar | Tên chỉ tiêu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính của chỉ tiêu. |  |  |
| loai_ky | varchar | Loại kỳ báo cáo của chỉ tiêu. |  |  |
| ky_ma | varchar | Mã kỳ báo cáo. |  |  |
| trang_thai | varchar | Trạng thái số liệu (nhập, trình, duyệt). |  |  |
| so_nhap | decimal(38,10) | Số do đơn vị nhập (cột gia_tri_so). |  |  |
| so_duyet | decimal(38,10) | Số đã được duyệt; chỉ có khi trạng thái là da_duyet. |  |  |
| chu_duyet | varchar | Giá trị dạng chữ đã duyệt. |  |  |
| nhap_luc_utc | timestamp(6) | Thời điểm nhập số liệu (UTC). |  |  |
| trinh_luc_utc | timestamp(6) | Thời điểm trình duyệt (UTC). |  |  |
| duyet_luc_utc | timestamp(6) | Thời điểm duyệt (UTC). |  |  |

### `dwh.fct_chi_tieu_tinh_uy`

Chỉ tiêu Tỉnh ủy theo kỳ, đã tính tỷ lệ đạt kế hoạch.

- Model: `fct_chi_tieu_tinh_uy` (table); file: `models/dwh/fct_chi_tieu_tinh_uy.sql`
- Nguồn trực tiếp: silver.stg_tinh_uy_chi_tieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| fact_id | uuid | Mã dòng số liệu chỉ tiêu. | unique; not_null |  |
| chi_tieu_ma | varchar | Mã chỉ tiêu. |  |  |
| stt | varchar | Số thứ tự chỉ tiêu. |  |  |
| ten_chi_tieu | varchar | Tên chỉ tiêu. |  |  |
| don_vi_tinh | varchar | Đơn vị tính. |  |  |
| khoi | varchar | Tên khối. |  |  |
| linh_vuc | varchar | Tên lĩnh vực. |  |  |
| don_vi_chu_tri | varchar | Đơn vị chủ trì chỉ tiêu. |  |  |
| don_vi_cha | varchar | Đơn vị cấp trên của đơn vị chủ trì. |  |  |
| ky_ma | varchar | Mã kỳ số liệu. |  |  |
| ten_ky | varchar | Tên kỳ số liệu hiển thị (cột ky_so_lieu). |  |  |
| loai_ky | varchar | Loại kỳ: thang, quy, 6thang, 9thang, nam. |  |  |
| nam | integer | Năm của số liệu. |  |  |
| loai_so_lieu | varchar | Loại số liệu: uoc_tinh (ước tính) hoặc chinh_thuc (chính thức). |  |  |
| ke_hoach_nam | decimal(38,10) | Kế hoạch cả năm. |  |  |
| gia_tri | decimal(38,10) | Giá trị thực hiện của kỳ. |  |  |
| gia_tri_chu | varchar | Giá trị thực hiện dạng chữ. |  |  |
| ty_le_dat_ke_hoach_pct | double | Tỷ lệ đạt kế hoạch (%) = giá trị / kế hoạch năm x 100; trống nếu chưa có kế hoạch hoặc kế hoạch bằng 0. |  |  |
| nguoi_duyet | varchar | Người duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) with time zone | Thời điểm duyệt. |  |  |

### `dwh.fct_hoat_dong_nguoi_dung`

Số lượt thao tác của người dùng gom theo ngày, hành động, kết quả, kho. Nguồn của mart hoạt động.

- Model: `fct_hoat_dong_nguoi_dung` (table); file: `models/dwh/fct_hoat_dong_nguoi_dung.sql`
- Nguồn trực tiếp: silver.stg_audit_record

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ngay | date | Ngày ghi nhật ký (cắt từ created_at_utc). |  |  |
| nhom_hanh_dong | varchar | Nhóm hành động: phần của action trước dấu chấm đầu tiên. |  |  |
| action | varchar | Mã hành động đầy đủ (ví dụ ui.xem_bieu). |  |  |
| la_hanh_vi_giao_dien | boolean | Đúng nếu action bắt đầu bằng 'ui.' (thao tác trên giao diện, thường là nhiễu khi thống kê). |  |  |
| ket_qua | varchar | Kết quả thao tác (ok hoặc denied). |  |  |
| kho | varchar | Kho hoặc phạm vi nơi xảy ra thao tác (scope_store). |  |  |
| so_luot | bigint | Số lượt thao tác (số dòng nhật ký) trong nhóm. |  |  |
| so_nguoi_dung | bigint | Số người dùng khác nhau thực hiện thao tác trong nhóm. |  |  |

### `dwh.fct_iot_measurements`

Sự kiện số đo trạm quan trắc, hạt (trạm, chỉ số, thời điểm đo); `gio` = giờ UTC (đối chiếu TimescaleDB).

- Model: `fct_iot_measurements` (table); file: `models/dwh/fct_iot_measurements.sql`
- Nguồn trực tiếp: silver.stg_iot_measurements

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tram | varchar | Mã trạm quan trắc. | not_null |  |
| ma_chi_so | varchar | Mã chỉ số đo. |  |  |
| thoi_diem_do | timestamp(6) with time zone | Thời điểm thiết bị đo (measured_at). |  |  |
| gio | timestamp(6) with time zone | Giờ của thời điểm đo, cắt theo UTC (khớp time_bucket của TimescaleDB khi đối chiếu). | not_null |  |
| ngay | date | Ngày của thời điểm đo theo giờ Việt Nam. |  |  |
| gia_tri | double | Giá trị đo. |  |  |
| ten_tram | varchar | Tên trạm quan trắc. |  |  |
| loai_moi_truong | varchar | Loại môi trường của trạm (environment_type). |  |  |
| ma_don_vi_hanh_chinh | varchar | Mã đơn vị hành chính của trạm (admin_unit_key). |  |  |
| vi_do | double | Vĩ độ trạm. |  |  |
| kinh_do | double | Kinh độ trạm. |  |  |
| ten_chi_so | varchar | Tên chỉ số đo. |  |  |
| nhom_chi_so | varchar | Nhóm chỉ số đo. |  |  |
| don_vi | varchar | Đơn vị đo của chỉ số. |  |  |
| thoi_diem_lay | timestamp(6) with time zone | Thời điểm hệ thống lấy dữ liệu từ API đối tác. |  |  |

### `dwh.fct_nhiem_vu`

Nhiệm vụ điều hành đã tính cờ quá hạn và hoàn thành trễ.

- Model: `fct_nhiem_vu` (table); file: `models/dwh/fct_nhiem_vu.sql`
- Nguồn trực tiếp: silver.stg_dieu_hanh_nhiem_vu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| nhiem_vu_id | uuid | Mã nhiệm vụ. | unique; not_null |  |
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
| qua_han | boolean | Đúng nếu chưa hoàn thành và hạn hoàn thành đã qua so với ngày chạy pipeline. |  |  |
| hoan_thanh_tre | boolean | Đúng nếu đã hoàn thành nhưng sau hạn. |  |  |

### `dwh.fct_phan_anh`

Phản ánh hiện trường đã tính giờ xử lý và cờ xử lý trễ.

- Model: `fct_phan_anh` (table); file: `models/dwh/fct_phan_anh.sql`
- Nguồn trực tiếp: silver.stg_dieu_hanh_phan_anh

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| phan_anh_id | uuid | Mã phản ánh. | unique; not_null |  |
| ma_co_quan | varchar | Mã cơ quan tiếp nhận. |  |  |
| nguon | varchar | Nguồn phản ánh. |  |  |
| ma | varchar | Mã phản ánh. |  |  |
| ma_linh_vuc | varchar | Mã lĩnh vực của phản ánh. |  |  |
| linh_vuc | varchar | Tên lĩnh vực của phản ánh. |  |  |
| to_dan_pho | varchar | Tên tổ dân phố nơi phát sinh phản ánh. |  |  |
| khu_vuc | varchar | Khu vực phát sinh phản ánh. |  |  |
| phong_xu_ly | varchar | Phòng được giao xử lý. |  |  |
| trang_thai | varchar | Trạng thái xử lý phản ánh. |  |  |
| thoi_diem_tiep_nhan_utc | timestamp(6) | Thời điểm tiếp nhận phản ánh (UTC). |  |  |
| han_xu_ly_utc | timestamp(6) | Hạn xử lý phản ánh (UTC). |  |  |
| thoi_diem_xu_ly_utc | timestamp(6) | Thời điểm xử lý xong (UTC); trống nếu chưa xử lý. |  |  |
| gio_xu_ly | double | Số giờ từ lúc tiếp nhận đến lúc xử lý xong. |  |  |
| xu_ly_tre | boolean | Đúng nếu xử lý xong sau hạn xử lý. |  |  |

### `dwh.fct_so_lieu_da_duyet`

Từng ô số liệu của biểu đã duyệt, đã gắn tên biểu và nhãn cột. Nguồn của mart số liệu đã duyệt.

- Model: `fct_so_lieu_da_duyet` (table); file: `models/dwh/fct_so_lieu_da_duyet.sql`
- Nguồn trực tiếp: raw.bieu__cot, silver.stg_bieu_danh_muc, silver.stg_bieu_so_lieu

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| kho | varchar | Mã kho nộp biểu. |  |  |
| ma_bieu | varchar | Mã biểu (nối từ danh mục biểu phẳng). |  |  |
| ten_bieu | varchar | Tên biểu (nối từ danh mục biểu phẳng). |  |  |
| bang | varchar | Tên bảng số liệu phẳng chứa ô. |  |  |
| ky | varchar | Mã kỳ báo cáo của số liệu. |  |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |
| ma_dong | varchar | Mã dòng trong biểu. |  |  |
| thu_tu_dong | integer | Thứ tự dòng khi hiển thị. |  |  |
| loai_dong | varchar | Loại dòng theo nguồn (dòng dữ liệu, dòng tổng...). |  |  |
| cap | integer | Cấp bậc của dòng trong cây dòng của biểu. |  |  |
| cot | varchar | Mã cột trong biểu. |  |  |
| nhan_cot | varchar | Nhãn cột: lấy từ raw_bieu_cot, nếu trống thì lấy nhãn do nguồn ngoài cung cấp. |  |  |
| thu_tu_cot | integer | Thứ tự cột khi hiển thị (raw_bieu_cot). |  |  |
| gia_tri_so | decimal(38,10) | Giá trị của ô dạng số; trống nếu ô là chữ. |  |  |
| gia_tri_chu | varchar | Giá trị của ô dạng chữ. |  |  |
| phien_ban | integer | Số phiên bản số liệu đã duyệt. |  |  |
| duyet_boi | varchar | Tài khoản duyệt số liệu. |  |  |
| duyet_luc | timestamp(6) | Thời điểm duyệt số liệu. |  |  |

### `dwh.fct_tai_san_cong`

Tài sản công một dòng một tài sản, đủ nguyên giá, giá trị còn lại, hao mòn.

- Model: `fct_tai_san_cong` (table); file: `models/dwh/fct_tai_san_cong.sql`
- Nguồn trực tiếp: silver.stg_tai_san_cong

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| ma_tai_san | varchar | Mã tài sản công. | unique; not_null |  |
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

### `dwh.fct_tien_do_de_an_xhcn`

Báo cáo tiến độ Đề án xã hội hóa, đã gắn tên nhiệm vụ hoặc tiêu chí.

- Model: `fct_tien_do_de_an_xhcn` (table); file: `models/dwh/fct_tien_do_de_an_xhcn.sql`
- Nguồn trực tiếp: raw.ioc_dean_xhcn__xh_nhiem_vu, raw.ioc_dean_xhcn__xh_tieu_chi, silver.stg_de_an_xhcn_bao_cao

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| bao_cao_id | uuid | Mã báo cáo. |  |  |
| loai | varchar | Loại báo cáo: tc (tiêu chí) hoặc nv (nhiệm vụ). |  |  |
| ma | varchar | Mã nhiệm vụ (loại nv) hoặc số thứ tự tiêu chí (loại tc). |  |  |
| ten_nhiem_vu | varchar | Tên nhiệm vụ của đề án (khi loại báo cáo là nv). |  |  |
| ten_tieu_chi | varchar | Tên tiêu chí của đề án (khi loại báo cáo là tc). |  |  |
| phan | varchar | Phần của đề án mà báo cáo thuộc về. |  |  |
| ky_ma | varchar | Mã kỳ báo cáo. |  |  |
| pct | integer | Phần trăm hoàn thành. |  |  |
| tien_do | varchar | Tiến độ theo nguồn. |  |  |
| trang_thai_duyet | varchar | Trạng thái duyệt báo cáo (cột duyet ở nguồn). |  |  |
| nop_luc_utc | timestamp(6) | Thời điểm nộp báo cáo (UTC). |  |  |
| duyet_luc_utc | timestamp(6) | Thời điểm duyệt báo cáo (UTC). |  |  |
| phien_ban | integer | Số phiên bản báo cáo. |  |  |
| ngay_so_lieu | date | Ngày mà số liệu phản ánh. |  |  |

### `dwh.fct_trang_thai_bieu`

Tiến độ nhập, trình, duyệt của từng tờ khai (một biểu, một kỳ). Nguồn của mart tiến độ biểu.

- Model: `fct_trang_thai_bieu` (table); file: `models/dwh/fct_trang_thai_bieu.sql`
- Nguồn trực tiếp: dwh.dim_bieu, silver.stg_report_sheet

| Cột | Kiểu | Mô tả | Test/khóa | Cá nhân |
|---|---|---|---|---|
| sheet_key | varchar | Khóa tờ khai: kho + ':' + id tờ khai; duy nhất trong toàn kho dữ liệu. | unique; not_null |  |
| kho | varchar | Mã kho nộp biểu (đơn vị hoặc hệ thống nguồn). |  |  |
| form_key | varchar | Khóa biểu của tờ khai (nối với stg_report_form.form_key). | not_null; relationships→dim_bieu.form_key |  |
| ma_bieu | varchar | Mã biểu báo cáo (ví dụ VP-01-3). |  |  |
| ten_bieu | varchar | Tên biểu báo cáo. |  |  |
| ma_phong | varchar | Mã phòng hoặc đơn vị phụ trách biểu. |  |  |
| ten_phong | varchar | Tên phòng hoặc đơn vị phụ trách biểu. |  |  |
| ky | varchar | Mã kỳ báo cáo; kỳ ngày có dạng D<yyyy>-<mm>-<dd> (ví dụ D2026-10-18). |  |  |
| ngay_ky | date | Ngày của kỳ khi mã kỳ có dạng D<yyyy>-<mm>-<dd>; trống với kỳ khác. |  |  |
| trang_thai | varchar | Trạng thái chuẩn của tờ khai: nhap, cho_duyet, da_duyet, tra_lai; chua_phat_sinh khi nguồn không ghi trạng thái. | accepted_values[nhap,cho_duyet,da_duyet,tra_lai,chua_phat_sinh] |  |
| nguon_tao | varchar | Nguồn tạo tờ khai (cột source ở nguồn). |  |  |
| current_version | integer | Số phiên bản hiện hành của tờ khai. |  |  |
| approved_version | integer | Số phiên bản đã được duyệt. |  |  |
| submitted_at_utc | timestamp(6) | Thời điểm trình tờ khai (UTC). |  |  |
| submitted_by | varchar | Tài khoản trình tờ khai. |  |  |
| approved_at_utc | timestamp(6) | Thời điểm duyệt tờ khai (UTC). |  |  |
| approved_by | varchar | Tài khoản duyệt tờ khai. |  |  |
| returned_at_utc | timestamp(6) | Thời điểm trả lại tờ khai (UTC). |  |  |
| returned_by | varchar | Tài khoản trả lại tờ khai. |  |  |
| updated_at_utc | timestamp(6) | Thời điểm cập nhật bản ghi gần nhất ở nguồn (UTC). |  |  |
| gio_tu_trinh_den_duyet | double | Số giờ từ lúc trình đến lúc duyệt. |  |  |
| da_duyet | boolean | Đúng nếu trạng thái là da_duyet. |  |  |
| bi_tra_lai | boolean | Đúng nếu trạng thái là tra_lai. |  |  |
| cho_duyet | boolean | Đúng nếu trạng thái là cho_duyet. |  |  |

