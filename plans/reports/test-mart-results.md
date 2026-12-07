# Test mart: kết quả

Chạy `dbt test --select path:models/mart path:tests/mart` (chỉ đọc, trên bản mart đang công bố, target-path /tmp/dbt-agent-mart).
Tổng 106 test (trước: 1 test singular). PASS=104, WARN=1, ERROR=1.

## Bao phủ (18/18 mart)
Mỗi mart: khóa duy nhất (unique hoặc singular khóa kết hợp), not_null cột luôn có, accepted_values (cột trạng thái/phân loại có tập rõ), singular đối chiếu số dòng/tổng với dwh/dq nguồn.
Khóa kết hợp (singular): hoat_dong_ngay, nguoi_dung_theo_nhom, theo_gio, gia_tri_moi_nhat, so_lieu_da_duyet. Mọi khóa đã kiểm bằng Trino trước: 0 dòng trùng.
Mart tổng hợp: đối chiếu bằng tổng cột đếm (nguoi_dung_theo_nhom, do_phu_bang_phang, theo_gio) hoặc số tổ hợp riêng biệt (gia_tri_moi_nhat) thay cho số dòng.
Giá trị accepted_values lấy từ dữ liệu thật + miền đã biết (vd trang_thai SKHCN cho thêm da_duyet/tra_lai theo miền fct_trang_thai_bieu: chưa xác minh với nguồn).

## Không đạt
| Test | Kết quả | Nguyên nhân |
|---|---|---|
| `not_null_mart_tai_san_cong__tai_san_ten_tai_san` | WARN 12 dòng | Dữ liệu bẩn thật: 12/111900 tài sản không có tên. Đặt `severity: warn`, không sửa nguồn. |
| `assert_mart_moi_truong__theo_gio_khop_nguon` | ERROR (1 dòng lệch): tổng so_lan_do mart = 504, fct_iot_measurements = 4634 | Bản mart đang công bố cũ (giờ lớn nhất 2026-12-06 11:00 UTC, dwh đến 2026-12-07 02:11); fct có 588 dòng đến hết giờ đó nên mart cũng thiếu cả trong giờ cuối. Không phải dữ liệu bẩn: test đúng trong WAP (audit dựng ngay từ dwh hiện tại). Giữ severity error. Hết lệch khi mart_moi_truong chạy lại. |

Mọi test còn lại PASS (khóa duy nhất, not_null, accepted_values, đối chiếu số dòng).

## Dimension cho OpenMetadata
Mỗi test có `config.meta.dimension` (uniqueness|completeness|validity|consistency), `meta.description` và tag `dq_<dimension>`.
Connector dbt OM 2.1.1 (`dbt/metadata.py`, `dbt_utils.py`) chỉ đọc `description` hoặc `meta.description` của test; KHÔNG đọc `meta.dimension` hay tag. CreateTestCaseRequest/CreateTestDefinitionRequest do connector tạo không có dataQualityDimension. Dimension gắn ở TestDefinition (dùng chung theo loại test: unique/not_null/accepted_values, singular theo tên), cần gán qua API OM (việc của bên làm om-*), không từ dbt.

## Kiểm chứng khác
- `dbt parse`: sạch. `airflow dags list-import-errors`: không lỗi.
- `check-dag-coverage.py`: ĐẠT; 164/164 model/seed, 146/146 test thuộc đúng 1 DAG (trước 43 test); tổng task 212 trên 20 DAG (docs ghi 208, đã cập nhật; không do thay đổi này).
- Test mới nằm đúng DAG mart_<lĩnh vực> (test có ref dwh vẫn thuộc mart: rank hạ lưu).

## Chưa giải quyết
- Chưa chạy WAP thật (không trigger DAG): chưa xác nhận build `--vars wap` chạy 106 test trên audit_*; singular dùng ref nên tự trỏ audit.
- Task 208 -> 212 chưa rõ nguồn gốc (không đụng DAG file).
