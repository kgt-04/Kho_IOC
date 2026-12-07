# Trang tình trạng hệ thống

Một màn hình tiếng Việt cho người không vào Airflow/OpenMetadata, để biết hệ thống có ổn không.

**Mở:** http://127.0.0.1:8090/trang-thai/ (cổng gateway, chỉ máy chủ truy cập được). Trang tự làm mới 30 giây. Không cần đăng nhập, không chứa mật khẩu/token.

## Cách hoạt động
- DAG Airflow `trang_thai_he_thong` (mỗi 5 phút, nhẹ, không dùng pool `dbt_heavy`) ghi `data/status/trang_thai.json`.
- `scripts/tools/om-export-host-status.py` ghi `data/status/may-chu.json` (container, RAM, tóm tắt OpenMetadata). Airflow không thấy Docker nên phần này chạy trên máy chủ. `om-sync-all.sh` gọi ở cuối chuỗi; muốn cập nhật mỗi 5 phút thì thêm cron: `*/5 * * * * cd /home/thanh/UAT_cmc && set -a && . ./.env && set +a && python3 scripts/tools/om-export-host-status.py >/dev/null 2>&1`.
- `ioc-ingest-api` phục vụ HTML/JS tĩnh (`src/ingest_api/status_page/`, route `/trang-thai/`), gateway chuyển tiếp (`infra/gateway/public-routes.conf`).

## Đọc từng khối (xanh = tốt, vàng = nên xem, đỏ = cần xử lý, xám = chưa có dữ liệu)
| Khối | Nói gì | Đỏ khi |
|---|---|---|
| Thanh trên cùng | Tóm tắt toàn hệ thống; đỏ nếu số liệu cũ hơn 15 phút | có khối đỏ |
| 1. DAG pipeline | Mỗi DAG: kết quả lần chạy xong gần nhất, giờ, đang chạy hay không | lần cuối của DAG chính bị lỗi. DAG demo lỗi chỉ vàng; DAG liên tục tự chạy lại chỉ vàng; quá lịch thì vàng |
| 2. Kiểm tra chất lượng | Tổng/đạt/cảnh báo/lỗi theo nhật ký dbt (`gov.run_log`, bản mới nhất mỗi test), danh sách chưa đạt; kèm số liệu OpenMetadata | có test lỗi; vàng khi có cảnh báo |
| 3. Cảnh báo đang bật | Cảnh báo IoT, cảnh báo Kafka Connect, connector CDC không RUNNING, sự cố chưa đóng của OpenMetadata | mức critical hoặc connector lỗi |
| 4. Độ tươi | Lần nạp raw thành công theo nguồn, lõi silver/dwh, từng mart, bản tin IoT mới nhất, lần gọi API trạm | quá 2 lần ngưỡng (raw/mart 26 giờ; IoT bản tin 2 giờ) |
| 5. Hạ tầng | Container chạy/khỏe, RAM từng container, RAM trống của máy | container tắt/unhealthy; vàng khi RAM trống dưới 500 MB hoặc container dùng trên 90% giới hạn |

Đường nhanh: Airflow :8085, OpenMetadata :8585, Superset :8088, trang IoT :8800 (nút trên đầu trang).

## Giới hạn
- Độ trễ CDC (slot) chưa đo; chỉ có trạng thái connector.
- Khối 5 và phần OpenMetadata chỉ mới khi `om-export-host-status.py` chạy (không có cron thì tối đa mỗi ngày); trang báo vàng/đỏ khi cũ trên 30 phút/6 giờ.
- Kiểm tra chất lượng theo nhật ký dbt: dbt "cảnh báo" được OpenMetadata tính là "lỗi", nên hai con số có thể lệch (1 test `ten_tai_san` rỗng hiện đang như vậy). Test bị xóa khỏi dự án vẫn nằm trong nhật ký tối đa 14 ngày.
- Container chạy một lần (restart=no, ví dụ `ioc-iot-db-policy`) kết thúc là bình thường, hiện xám/vàng, không đỏ.
- Phụ thuộc DAG chạy được: nếu Airflow tắt thì trang báo đỏ "số liệu cũ".
- Thư mục `data/status/` chưa nằm trong `.gitignore`.
