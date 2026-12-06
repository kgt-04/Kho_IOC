# Kết quả chạy thật demo luồng A, B (2026-12-03)

Chạy: `bash scripts/demo/demo.sh a all`, `... b all`, bước đơn `a 4`, `b 3`, `reset b`. Tất cả ĐẠT (mã 0).

## Luồng A - DB nghiệp vụ IOC (phản ánh hiện trường), tổng ~169 s
| Bước | Hàm | Kết quả | Giây | Bằng chứng | Lời thoại |
|---|---|---|---|---|---|
| 1 | xem_nguon_ioc | ĐẠT | 14 | nguồn 718 dòng (671 đã xử lý, 47 đang xử lý) | "Đây là dữ liệu tại nguồn IOC, hệ thống demo chỉ đọc. Có 718 phản ánh, ta sẽ theo con số này qua từng tầng." |
| 2 | nap_raw_tu_nguon | ĐẠT | 48 | 718 = 718; recon 50/50 mẫu khớp | "Dữ liệu được chụp vào tầng raw trên Iceberg. Hệ thống tự đối chiếu số dòng, chữ ký bảng và 50 dòng mẫu." |
| 3 | bien_doi_silver | ĐẠT | 25 | 718 = 718 | "Tầng silver chuẩn hóa tên cột. Không mất, không nhân dòng." |
| 4 | tao_dwh | ĐẠT | 33 (chạy đơn: 18) | 671 có giờ xử lý, TB 138 giờ, 51 trễ hạn | "Tầng kho dữ liệu tính thêm thời gian xử lý và cờ trễ hạn. Đây là chỉ số lãnh đạo cần." |
| 5 | tao_mart | ĐẠT | 13 | 718; top lĩnh vực: Vệ sinh môi trường 195 | "Mart là bảng công bố cho báo cáo. Ví dụ phản ánh nhiều nhất là vệ sinh môi trường." |
| 6 | doi_chieu_va_kiem_thu | ĐẠT | 29 | dbt test 4/4 (unique, not_null, recon, cấm PII); nguồn = mart = 718 | "Mỗi lần chạy đều có kiểm thử và nhật ký trong schema gov. Số ở mart khớp số ở nguồn." |
| 7 | mo_giao_dien | ĐẠT | 7 | :8088, :8085, :8585 trả HTTP 200 | "Người dùng xem trên Superset, vận hành xem Airflow. Nguồn gốc dữ liệu tra trên OpenMetadata." |

## Luồng B - File CSV/XLSX, tổng ~311 s
| Bước | Hàm | Kết quả | Giây | Bằng chứng | Lời thoại |
|---|---|---|---|---|---|
| 1 | xem_file_va_hop_dong | ĐẠT | 0 | 3 file + demo.yml | "Đơn vị ngoài gửi file CSV, Excel. Hợp đồng dữ liệu quy định cột nào bắt buộc, kiểu gì." |
| 2 | nap_file_hop_le | ĐẠT | 54 | nạp 2/6/42 dòng; _sha256 trùng sha256sum file trên đĩa | "File hợp lệ vào raw. Mỗi dòng mang tên file và mã băm nên truy được về đúng file gốc." |
| 3 | tu_choi_file_sai_hop_dong | ĐẠT | 71 (chạy đơn: 60) | thiếu cột status; dòng 3 sai kiểu date; raw giữ 2/6/42; log rejected | "File sai bị chặn ngay tại cửa, nêu rõ dòng và cột. Dữ liệu đang có không bị ảnh hưởng." |
| 4 | gui_lai_file_trung | ĐẠT | 39 | 3 x BỎ QUA, số dòng không đổi | "Gửi lại cùng file không làm nhân đôi số liệu." |
| 5 | bien_doi_silver_tu_file | ĐẠT | 40 | 8 model; tờ khai demo raw 6 = silver 6 | "Dữ liệu file được ánh xạ về cùng mô hình chuẩn với các hệ thống nội bộ." |
| 6 | tao_mart_tu_file | ĐẠT | 75 | mart 6 tờ khai, 36 ô (= ô của tờ đã duyệt ở raw) | "Mart hiện đủ 6 tờ khai theo trạng thái. Chỉ số liệu đã duyệt mới được công bố." |
| 7 | nhat_ky_va_kiem_thu | ĐẠT | 32 | dbt Done PASS=15 (gồm 2 hook), ERROR=0; ingest_log có loaded/duplicate/rejected; recon OK | "Toàn bộ việc nhận, bỏ qua, từ chối đều có nhật ký để kiểm toán." |

`reset b`: ĐẠT, 70 s (purge ext_demo__*, nạp lại mẫu gốc, dbt run PASS=16 gồm 2 hook; thư mục _demo_b_bad đã xóa).

## Lưu ý khi trình bày
- Bước B5, B6 dựng lại cả bảng hợp nhất mọi nguồn (stg_bieu_so_lieu, fct_so_lieu_da_duyet ~1,27 triệu dòng); chậm nhất ~40 s/model, mỗi bước vẫn < 2 phút.
- B7 kiểm tra đủ 3 trạng thái trên toàn lịch sử ingest_log, không riêng lần chạy này; nên chạy đúng thứ tự.
- A7 chỉ kiểm tra trang web mở được. Chưa kiểm tra đồ thị lineage trong OpenMetadata, chưa kiểm tra dashboard Superset. dbtx gọi dbt thường nên không khẳng định lần chạy demo xuất hiện trên lineage.
- Dữ liệu nguồn phản ánh mới nhất: 2026-09-30.
- Sửa nhỏ phần lọc log sau khi chạy all (A: gộp stderr của dbt, ẩn dòng INFO; B: hiện thêm dòng PASS), không đổi logic đạt/không. A đã chạy lại bước đơn 4 sau sửa; B chạy lại bước 3 và reset, chưa chạy lại b all sau khi thêm PASS vào bộ lọc.

## Câu hỏi còn mở
- Trước demo có cần mở sẵn và xác nhận tab Lineage của mart_dieu_hanh.phan_anh trên OpenMetadata không?
