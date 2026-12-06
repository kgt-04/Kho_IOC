# Tài Liệu Kiến Trúc & Đặc Tả Cơ Sở Dữ Liệu IOC Lào Cai

Tài liệu này phân tích chi tiết toàn bộ cấu trúc, các miền nghiệp vụ (domains), mô hình dữ liệu lõi, khối lượng bản ghi và cách thức khai phá cơ sở dữ liệu `ioc_laocai`.

---

## 1. Tổng Quan Cơ Sở Dữ Liệu

- **Hệ quản trị**: PostgreSQL 18.6
- **Nguồn gốc bản dump**: Trích xuất từ máy chủ điều hành (`42.96.42.18`) ngày 26/11/2026 lúc 20:06.
- **Định dạng lưu trữ**: PostgreSQL Custom Archive (`pg_dump -Fc`, Archive version 1.16).
- **Quy mô đối tượng**:
  - **18 Schemas** phân quyền theo lĩnh vực và địa phương.
  - **908 Bảng dữ liệu (Tables)**.
  - **17,400 Đối tượng CSDL** (bao gồm 13,434 Comments mô tả cột/bảng, 844 Constraints, 260 Indexes, 93 Foreign Keys, Sequences, Functions).
  - **Tổng dung lượng nén**: ~132 MB (khi giải nén nạp đầy đủ > 500 MB+ dữ liệu thô).
- **Ứng dụng vận hành**:
  - Backend API: `.NET Core` (`ioc-laocai-api:20261126-1905-3500d9e4`)
  - Frontend Web: React / SPA (`ioc-laocai-web:20261126-1912-f1cbf550`)

---

## 2. Phân Rã 18 Schemas & Miền Nghiệp Vụ (Domains)

| STT | Schema | Số bảng | Mục đích nghiệp vụ & Đối tượng sử dụng |
| :---: | :--- | :---: | :--- |
| 1 | `public` | 132 | **Lõi hệ thống**: Xác thực tài khoản (ASP.NET Identity), cây cơ cấu tổ chức (`org_unit`), động cơ biểu mẫu động (`report_*`), kho chỉ tiêu điều hành (`dl_*`), màn hình dashboard (`ioc_*`). |
| 2 | `ioc_phuonglaocai_bieu` | 236 | **Biểu mẫu Phường Lào Cai**: Toàn bộ bảng biểu mẫu chuyên biệt phục vụ thu thập số liệu cấp phường/xã. |
| 3 | `ioc_stc_bieu` | 159 | **Biểu mẫu Sở Tài chính**: Chuyên sâu quản lý tài sản công (`tsc_tai_san`, `tsc_bien_dong`, `tsc_kiem_ke`, `tsc_hao_mon_khau_hao`), ngân sách, thu chi, đầu tư. |
| 4 | `ioc_xatranyen_bieu` | 95 | **Biểu mẫu Xã Trấn Yên**: Các biểu mẫu thống kê phát triển kinh tế - xã hội cấp xã. |
| 5 | `ioc_khcnbc_bieu` | 88 | **Biểu mẫu Khoa học Công nghệ & Bưu chính**: Chỉ số hạ tầng số, bưu chính, công nghệ thông tin. |
| 6 | `ioc_snnmt_bieu` | 41 | **Biểu mẫu Nông nghiệp & Môi trường**: Sản xuất nông lâm nghiệp, tài nguyên, quan trắc môi trường. |
| 7 | `ioc_ttcntt_bieu` | 32 | **Biểu mẫu Trung tâm CNTT**: Chỉ số vận hành kỹ thuật số, giám sát dịch vụ công. |
| 8 | `tinh_uy` | 31 | **Khối Tỉnh ủy**: CSDL chuyên biệt phục vụ lãnh đạo Tỉnh ủy (`tu_chi_tieu`, `tu_giao_chi_tieu`, `tu_bao_cao`, `tu_ke_hoach`, `fact_data_model`). |
| 9 | `ioc_dean_xhcn` | 16 | **Đề án Chuyển đổi số & Xã hội**: Theo dõi tiến độ đề án, nhiệm vụ, chỉ tiêu, tiêu chí (`xh_nhiem_vu`, `xh_tieu_chi`, `de_an_bao_cao`). |
| 10 | `skhcn` | 14 | **Sở Khoa học Công nghệ**: Phân công báo cáo, kế hoạch, giám sát số liệu nghiệp vụ. |
| 11 | `phuonglaocai` | 12 | **Phường Lào Cai (Nghiệp vụ riêng)**: Quản lý biểu mẫu và báo cáo nội bộ của phường. |
| 12 | `xatranyen` | 9 | **Xã Trấn Yên (Nghiệp vụ riêng)**: Quản lý báo cáo số liệu địa bàn xã. |
| 13 | `ioc_dieu_hanh` | 8 | **Trung tâm Điều hành chung**: Dữ liệu điều hành tổng thể của tỉnh. |
| 14 | `khcnbc` | 8 | **Nghiệp vụ Bưu chính - KHCN**: Quản lý hồ sơ, số liệu chuyên ngành. |
| 15 | `snnmt` | 8 | **Nghiệp vụ Sở Nông nghiệp**: Số liệu báo cáo định kỳ sở ngành. |
| 16 | `syt` | 8 | **Sở Y tế**: Quản lý báo cáo y tế, cơ sở khám chữa bệnh. |
| 17 | `bao_cao_tm` | 6 | **Báo cáo Thương mại**: Thống kê thương mại, thị trường, lưu chuyển hàng hóa. |
| 18 | `ioc_syt_bieu` | 5 | **Biểu mẫu Y tế**: Các bảng biểu nhập liệu chỉ tiêu ngành y tế. |

---

## 3. Khám Phá Chi Tiết Các Mô Hình Dữ Liệu Lõi (Core Models)

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
erDiagram
    org_unit ||--o{ AspNetUsers : "chứa người dùng"
    AspNetUsers ||--o{ report_sheet : "thay đổi / nộp"
    report_form ||--o{ report_sheet : "được tạo theo kỳ"
    report_sheet ||--o{ report_row : "chứa các dòng"
    report_row ||--o{ report_cell : "chứa các ô giá trị"
    report_sheet ||--o{ report_cell_change : "lưu vết audit log"
    dl_bo ||--o{ dl_chi_tieu : "nhóm chỉ tiêu"
    dl_chi_tieu ||--o{ dl_gia_tri : "giá trị theo kỳ"
    ioc_site ||--o{ ioc_site_screen : "chứa màn hình"
    ioc_site ||--o{ ioc_so_lieu_trang_lien_ket : "hiển thị số liệu"
```

### 3.1. Động Cơ Biểu Mẫu Nhập Liệu Động (Dynamic Reporting Engine)
Đây là trái tim của hệ thống nơi người dùng nhập liệu, duyệt và kết xuất báo cáo:
- **`public.report_form`**:
  - Đại diện cho một mẫu biểu báo cáo (Ví dụ: Biểu VP-03-1 `Tổng hợp tiến độ xử lý văn bản`, Biểu tài sản công, Biểu ngân sách).
  - Thuộc tính nổi bật: `code`, `display_code`, `name`, `dept_code`, `dept_name`, `period_type` (ngay, tuan, thang, quy, nam), `formulas_json` (chứa toàn bộ công thức tính toán và ràng buộc tổng hợp tự động dạng JSON).
- **`public.report_sheet`**:
  - Thể hiện một tờ khai / một kỳ nộp cụ thể của một biểu mẫu gắn với một đơn vị.
  - Các trường trạng thái: `period` (ví dụ `D2026-10-18`), `current_version`, `approved_version`, `status`, `submitted_by`, `approved_by`, `returned_by`.
- **`public.report_row`**:
  - Các dòng của biểu mẫu, có phân cấp cha-con (`level`, `ordinal`, `kind`, `extra_json`).
- **`public.report_cell`** *(1,436,490 dòng - Bảng lớn nhất hệ thống)*:
  - Lưu trữ giá trị thực tế tại tọa độ giao nhau giữa dòng và cột: `(row_id, col_key)`.
  - Giá trị tách biệt: `num_value` (numeric độ chính xác cao `numeric(28,6)`) và `text_value` (dữ liệu chuỗi/văn bản).
- **`public.report_cell_change`** *(124,983 dòng)*:
  - Audit log chi tiết từng hành vi nhập liệu của cán bộ: ghi nhận `sheet_id`, `row_ref`, `col_key`, `old_value`, `new_value`, `action`, `user_name`, `at_utc`. Cực kỳ giá trị cho bài toán Data Lineage & Data Quality.

---

### 3.2. Kho Chỉ Tiêu Thống Kê & Data Lake (`dl_*`)
Phục vụ lưu trữ dữ liệu phân tích chỉ số kinh tế - xã hội:
- **`public.dl_chi_tieu`**:
  - Danh mục chỉ tiêu (Ví dụ: Thôn thông minh, Tỷ lệ giải ngân, Tăng trưởng GRDP).
  - Trường `nguong jsonb`: Định nghĩa các ngưỡng cảnh báo màu (xanh, vàng, đỏ).
  - Trường `thuoc_tinh jsonb`: Cấu hình breadcrumbs hiển thị (`"hl": "Tổng quan điều hành ›"`).
- **`public.dl_gia_tri`**:
  - Lưu trữ giá trị thực tế của từng chỉ tiêu theo đơn vị (`ma_don_vi`) và kỳ thời gian (`ky`), gồm cả cột số (`so`) và chuỗi (`chu`).
- **`public.dl_ban_ghi` & `public.dl_phieu`**:
  - Bản ghi thu thập dữ liệu gốc từ các nguồn gửi về.

---

### 3.3. Tầng Màn Hình & Dashboard Điều Hành IOC (`ioc_*`)
- **`public.ioc_site`**: Danh mục các cổng điều hành (IOC Tỉnh, IOC Sở Tài chính, IOC Phường Lào Cai, v.v.).
- **`public.ioc_site_screen`**: Cấu hình các màn hình trực quan hóa, layout dashboard.
- **`public.ioc_so_lieu_trang_lien_ket`**:
  - Cầu nối liên kết dữ liệu giữa tầng biểu mẫu/chỉ tiêu với các widget trực quan trên dashboard.
  - Chứa `noi_dung` (JSON cấu hình hiển thị widget), `so_lien_ket`, `kich_thuoc`.
- **`public.ioc_so_lieu_trang_ghi_de`**: Cơ chế cho phép lãnh đạo hoặc quản trị viên can thiệp ghi đè số liệu hiển thị trong các trường hợp điều hành đặc biệt.

---

### 3.4. Quản Lý Tổ Chức & Người Dùng
- **`public.org_unit`**:
  - Cây danh mục cơ cấu tổ chức hình cây (`id`, `parent_id`, `name`, `code`, `sort_order`).
  - Phân cấp: Sở Tài chính -> Ban Lãnh đạo -> Văn phòng Sở -> Các phòng chuyên môn (Phòng Ngân sách, Hành chính sự nghiệp, Giá công sản, v.v.).
- **`public."AspNetUsers"`**:
  - Quản lý tài khoản cán bộ đăng nhập vào hệ thống.
  - Các thông tin bảo mật: `cccd_protected` (mã hóa qua Data Protection Keys trong `khoa-giai-ma.tgz`), `cccd_last4`, `permission_group_code`, `external_ref`.

---

## 4. Thống Kê Các Bảng Dữ Liệu Lớn Nhất (Top Data Tables)

| Bảng CSDL | Schema | Dung lượng thô | Số lượng dòng | Ý nghĩa nghiệp vụ |
| :--- | :--- | :---: | :---: | :--- |
| **`report_cell`** | `public` | 185.53 MB | 1,436,490 | Dữ liệu từng ô giá trị của toàn bộ biểu mẫu |
| **`tsc_tai_san`** | `ioc_stc_bieu` | 53.23 MB | 111,902 | Danh mục tài sản công Sở Tài chính quản lý |
| **`report_version`** | `public` | 48.58 MB | 3,270 | Bản chụp phiên bản hoàn thành biểu mẫu |
| **`report_cell_change`** | `public` | 36.54 MB | 124,983 | Nhật ký sửa đổi ô dữ liệu (Audit log) |
| **`tsc_bien_dong`** | `ioc_stc_bieu` | 36.09 MB | 231,561 | Lịch sử biến động tăng/giảm tài sản |
| **`tsc_kiem_ke`** | `ioc_stc_bieu` | 35.50 MB | 217,472 | Dữ liệu các đợt kiểm kê tài sản công |
| **`report_form_config`** | `public` | 29.05 MB | 314 | Cấu hình biểu mẫu, nhãn cột, JSON công thức |
| **`tsc_hao_mon_khau_hao`** | `ioc_stc_bieu` | 26.51 MB | 205,448 | Dữ liệu khấu hao định kỳ tài sản công |
| **`report_row`** | `public` | 15.77 MB | 147,117 | Danh mục dòng biểu mẫu |
| **`app_log`** | `public` | 14.60 MB | 7,340 | Nhật ký lỗi & cảnh báo hệ thống |
| **`audit_record`** | `public` | 12.28 MB | 47,702 | Nhật ký truy cập & thao tác người dùng |
| **`fact_data_model`** | `tinh_uy` | 10.89 MB | 16,798 | Fact table phân tích dữ liệu Tỉnh ủy |
| **`dl_ban_ghi`** | `public` | 8.47 MB | 2,283 | Bản ghi thu thập số liệu thô |

---

## 5. Hướng Dẫn Vọc & Khai Phá CSDL Bằng Tool `dump_explorer.py`

Nhằm giúp Data Engineer có thể **vọc ngay lập tức mọi bảng dữ liệu mà không cần cài đặt hoặc chờ nạp PostgreSQL 18**, dự án đã trang bị công cụ đọc binary stream độc lập [scripts/tools/dump_explorer.py](../../scripts/tools/dump_explorer.py).

### 5.1. Liệt kê các Schema và số lượng bảng
```bash
python3 scripts/tools/dump_explorer.py schemas
```

### 5.2. Liệt kê bảng trong một Schema cụ thể
```bash
# Xem các bảng trong public
python3 scripts/tools/dump_explorer.py tables --schema public

# Xem các bảng trong khối Tỉnh ủy
python3 scripts/tools/dump_explorer.py tables --schema tinh_uy

# Xem các bảng trong biểu mẫu Sở Tài chính
python3 scripts/tools/dump_explorer.py tables --schema ioc_stc_bieu
```

### 5.3. Xem cấu trúc DDL (CREATE TABLE) của một bảng
```bash
# Xem DDL bảng report_form
python3 scripts/tools/dump_explorer.py schema report_form

# Xem DDL bảng fact_data_model của Tỉnh ủy
python3 scripts/tools/dump_explorer.py schema fact_data_model --schema tinh_uy
```

### 5.4. Xem trước (Preview) dữ liệu thực tế từ bản dump
```bash
# Xem 5 dòng đầu tiên của bảng org_unit (cơ cấu tổ chức)
python3 scripts/tools/dump_explorer.py preview org_unit --limit 5

# Xem 10 dòng đầu của cấu hình biểu mẫu report_form
python3 scripts/tools/dump_explorer.py preview report_form --limit 10

# Xem số liệu chỉ tiêu điều hành dl_chi_tieu
python3 scripts/tools/dump_explorer.py preview dl_chi_tieu --limit 5
```

### 5.5. Trích xuất trực tiếp dữ liệu ra file CSV
```bash
# Xuất dữ liệu bảng cơ cấu tổ chức ra CSV
python3 scripts/tools/dump_explorer.py export org_unit --out data_org_unit.csv

# Xuất dữ liệu chỉ tiêu ra CSV
python3 scripts/tools/dump_explorer.py export dl_chi_tieu --out data_chi_tieu.csv
```

---

## 6. Định Hướng Triển Khai Cho Bài Toán DE (Khớp Với `promt.txt`)

1. **Điểm chạm kéo dữ liệu người dùng nhập liệu**:
   - Khi người dùng bấm nút nhập liệu trên Web tra cứu, dữ liệu được ghi vào `public.report_sheet`, `public.report_row`, `public.report_cell` và được ghi vết trong `public.report_cell_change`.
   - Với các chỉ tiêu thống kê điều hành, điểm chạm là `public.dl_gia_tri` và `public.dl_ban_ghi`.
2. **Xây dựng Pipeline DBT đưa vào Kho & Monitor Data Quality**:
   - **Tầng Staging**: Tạo các model `stg_report_cells`, `stg_report_forms`, `stg_org_units`, `stg_dl_chi_tieu`.
   - **Tầng Intermediate**: Pivot tọa độ `(row_id, col_key)` trong `report_cell` thành dạng bảng cột chuẩn quan hệ (relational format), kết hợp với bảng danh mục đơn vị `org_unit`.
   - **Tầng Marts**: Đưa lên các bảng Fact phục vụ trực tiếp cho Dashboard và báo cáo tổng hợp.
   - **Data Quality Tests**: Giám sát các trường hợp ô giá trị bất thường (`num_value` âm, lệch kỳ báo cáo, nộp muộn sau `report_han_nop`).
