# Nối phần còn thiếu vào OpenMetadata 2.1.1 (UAT), 03/12/2026

| # | Mục | Kết quả | Bằng chứng (API) |
|---|---|---|---|
| 1 | Lineage nguồn -> raw | Đạt | Postgres ingest 100% (904 bảng); Redpanda 100% (9 topic); cạnh: 95 bảng, 51 biểu phẳng (đại diện), 21 danh mục biểu, 12 CDC, 2 IoT, 3 file; 116/116 bảng raw (trừ sandbox cũ) có cạnh đi vào; chạy lại không tạo thêm |
| 2 | Superset | Đạt | 7 dashboard, 59 chart, 59 data model; 59/59 data model có mart phía trước (15 mart) và chart phía sau |
| 3 | Airflow | Đạt theo phương án nhẹ | 30/30 DAG, task + 5 run gần nhất; cạnh nguồn -> raw gắn DAG nạp |
| 4 | Profiler + sample | Đạt, còn lỗi nhỏ | 32/32 bảng mart_*/dwh có profile, 418/418 cột; workflow 99,6%, lỗi chỉ số độ dài trên cột uuid; sample 32/32 bảng, không có cột nhạy cảm |
| 5 | Cảnh báo test lỗi | Cấu hình sẵn, TẮT | `ioc-test-loi-webhook` enabled=false, resource testCase; ALERT_WEBHOOK_URL rỗng; chưa gửi thử |
| 6 | Đồng bộ tự động | Script đạt, chưa đặt cron | `om-sync-all.sh --no-profiler` chạy trọn ~6 phút, mọi workflow 100%; dòng cron trong doc |

## Ghi chú
- Connector Airflow: `import metadata...airflow.connection` -> `ModuleNotFoundError: No module named 'airflow'` (cả chế độ REST API); extra ghim apache-airflow==3.3.2, server 3.4.0. Không cài; dùng `om-sync-airflow.py` (chỉ đọc REST API, không trigger).
- Profiler riêng ~11 phút; Trino sát trần 1,5 GB trong lúc chạy.
- Đồng bộ có chạy `dbt test` (flock), 42/42 Success.
- Nhánh chưa chạy thật: bỏ qua khi pipeline bận (mã 3), khóa chống chồng, bật webhook, chạy trọn om-sync-all kèm profiler (các bước đã chạy lẻ).
- Giới hạn còn lại: mục 8 của `docs/guides/dung-openmetadata-de-theo-doi.md`.

## File
- `scripts/tools/`: om-ingest.sh (sửa), om-api-client.py, om-add-lineage.py, om-sync-airflow.py, om-push-sample-data.py, om-setup-alerts.py, om-sync-all.sh
- `infra/openmetadata/`: ingest-{postgres,redpanda,superset,profiler}.yaml
- `.env.example`: thêm OM_ADMIN_PASSWORD

## Câu hỏi mở
1. Webhook nhận cảnh báo là dịch vụ nào (định quyết định type destination)?
2. Có cài cron theo dòng đề xuất không?
3. Mật khẩu admin OM vẫn mặc định: đổi khi nào (nhớ đặt OM_ADMIN_PASSWORD)?
4. Dùng tài khoản admin Superset cho ingestion; có cần user chỉ đọc riêng?
