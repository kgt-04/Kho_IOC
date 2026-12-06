# Pha 15 — Bộ tài liệu mô hình dữ liệu (dim/fact/mart): kết quả

Ngày 02/12/2026 (số liệu Trino lúc 09:03 giờ VN).

## File đã tạo
- `docs/guides/data-model/`: `README.md`, `00-tong-quan-mo-hinh.md`, `01-dim/` (dim-bieu, dim-don-vi, dim-nguoi-dung, dim-ky), `02-fact/` (10 fact: fct-trang-thai-bieu, fct-so-lieu-da-duyet, fct-chi-tieu-tinh-uy, fct-chi-tieu-skhcn, fct-nhiem-vu, fct-phan-anh, fct-tien-do-de-an-xhcn, fct-tai-san-cong, fct-hoat-dong-nguoi-dung, fct-iot-measurements), `03-silver-stg-va-canonical.md`, `04-ma-tran-dim-fact-mart-dashboard.md`, `05-huong-dan-them-dim-fact-moi.md`, `06-quy-tac-nghiep-vu-va-chat-luong.md`.
- Sơ đồ: `docs/architecture/diagrams/mo-hinh-sao-dim-fact.{dot,svg,png}` (PNG đã mở kiểm tra: đọc được, dấu tiếng Việt đúng; bố cục cạnh hơi rối).
- `README.md` gốc: thêm 1 dòng link (đã sửa thành công).

## Kiểm tra tên bảng (tự động)
Script quét mọi `dim_/fct_/stg_/ext_/dq_/raw_` và `mart_x.y` trong doc, đối chiếu `iceberg.information_schema.tables` (180 bảng). Đã xác minh 71 tên tồn tại (có chuẩn hóa alias: `dq_x`→`dq.x`, `raw_x`→`raw.x`). 14 tên "không có" đều dự kiến: đề xuất cải tiến chưa cài (`dim_ngay`, `dim_tram`, `dim_chi_so`), ví dụ mẫu `fct_hop_dong` / `stg_hop_dong` / `mart_mua_sam.hop_dong` / `raw_ioc_mua_sam__hop_dong`, và mảnh tiền tố (`dq_sheet_`, `ext_demo__`, `raw_bieu_`, `ext_sources` là biến, `fct_hoat_dong`, `fct_iot` là tên rút gọn). Không có bảng thật bị thiếu. Số cột/kiểu lấy trực tiếp từ `information_schema.columns`; số dòng đếm trực tiếp (14 dwh + 20 bảng mart/dq/silver).

## Phát hiện đáng chú ý (bất nhất)
1. `ttcntt` có số liệu phẳng (3 111 dòng) nhưng không có biểu/tờ khai → vắng trong `dim_bieu`; 10 `ma_bieu` (stc 1, ttcntt 9) của `fct_so_lieu_da_duyet` không có trong `dim_bieu`.
2. `dq.so_lieu_phang_trung_o` không nằm trong `dq_ket_qua_tong_hop` và chưa có mart.
3. 4 fact không có test dbt: `fct_so_lieu_da_duyet`, `fct_chi_tieu_skhcn`, `fct_tien_do_de_an_xhcn`, `fct_hoat_dong_nguoi_dung`.
4. `dim_nguoi_dung` có `user_name/display_name/ma_can_bo` nhưng không thuộc `pii_register` nên test PII không bắt.
5. `fct_chi_tieu_skhcn`: 1 dòng `nhap` có `so_duyet` (trái quy ước "chỉ khi da_duyet").
6. Hệ mã kỳ không thống nhất (D/T/Q/N của biểu; L2025-06 của Tỉnh ủy; T/Q của XHCN); chỉ 16/38 `ky_ma` Tỉnh ủy có trong `dim_ky`; `dim_ky.nam/thang` null với T/Q/N.
7. `fct_hoat_dong_nguoi_dung.ngay` là ngày UTC (lệch ≤7h so với VN); `qua_han` phụ thuộc `current_date` lúc chạy.
8. `fct_tai_san_cong.ngay_ghi_tang` có giá trị 1900-12-31 và 2027-07-01 (dữ liệu nguồn).
9. Chỉ 1 test `relationships` ở dwh (`fct_trang_thai_bieu.form_key → dim_bieu`).
10. Chart Superset chưa có cho `so_lieu_da_duyet`, `danh_sach_bieu`, `mart_chi_tieu.skhcn`.

## Chỗ lệch Kimball + khuyến nghị (không cài)
Fact phi chuẩn hóa/nhúng thuộc tính dim; `dim_ky` lỏng; không `dim_ngay`; nhiều hệ mã kỳ; fact không FK/test tới dim; không SCD2 (SCD1 + snapshot Iceberg 7 ngày); không surrogate key; không conformed dim thực sự; fact tổng hợp mất `actor_user_id`. Khuyến nghị: `dim_ngay`+bảng ánh xạ kỳ, thêm `relationships` và test hạt cho fact, `dbt snapshot` cho `dim_don_vi`/`dim_nguoi_dung`, thêm `form_key` vào `fct_so_lieu_da_duyet`, bổ sung `ttcntt`, đưa cột định danh vào `pii_register`.

## Chưa kiểm chứng
- Superset thực tế đang có đúng 7 dashboard/chart theo `legacy/metabase/metabase_dashboards.py` (đọc mã provision, không gọi API Superset).
- Cosmos tự nhận model mới: dựa vào comment `ioc_lakehouse_common.py` (manifest sinh bởi `dbt parse` lúc khởi động container), chưa thử thêm model thật.
- Ý nghĩa nghiệp vụ `tien_do`, `trang_thai_id`, `phan` (đọc từ tên cột/dữ liệu).
- Lệnh `dbt build -s +<model>` trong ví dụ mẫu chưa chạy (RAM hạn chế, không khởi động container).
- Lịch sử time travel chỉ đo cho `dim_bieu` (11 snapshot).

## Câu hỏi mở
- `user_name/display_name/ma_can_bo` ở `dim_nguoi_dung` có được phép giữ không?
- Ý nghĩa `loai_so_lieu` NULL ở Tỉnh ủy (khung chưa có số hay loại khác)?
- Có cần bổ sung `ttcntt` vào `dim_bieu` (cần nguồn `report_form`)?
- Nên thống nhất hệ mã kỳ giữa các nguồn?
- Nên thêm chart Superset cho `so_lieu_da_duyet`/`skhcn`?
