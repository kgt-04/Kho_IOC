# Tài liệu chi tiết từng pipeline

> Bản đồ tổng: [tong-quan-cac-pipeline](../tong-quan-cac-pipeline.md). Các doc dưới đây đi sâu từng task, SQL, tham số, trạng thái, xử lý lỗi và cách chạy tay.
> Viết ngày **21/12/2026** từ mã trong repo và hệ thống đang chạy (lệnh chỉ đọc); mục “Chưa xác minh” cuối mỗi doc liệt kê chỗ chưa kiểm được.

| Doc | Nội dung |
|---|---|
| [01-batch-dem-nap-raw](01-batch-dem-nap-raw.md) | Batch đêm, chặng raw: 13 DAG `ingest_raw_*` (104 model), `kiem_tra_nguon`, 3 cách nạp, đối chiếu, bộ sinh model |
| [02-batch-dem-silver-dwh-mart-va-bao-tri](02-batch-dem-silver-dwh-mart-va-bao-tri.md) | `core_silver_dwh`, dq, 7 DAG mart (Write–Audit–Publish), `iceberg_maintenance`, `gov_compact`, Asset |
| [03-cdc-chi-tiet](03-cdc-chi-tiet.md) | CDC 4 bảng báo cáo: Debezium, Redpanda, Iceberg sink, `cdc_state`, `cdc_lam_moi`, watchdog, runbook |
| [04-iot-va-camera-chi-tiet](04-iot-va-camera-chi-tiet.md) | Poller, TimescaleDB, đường lạnh, viewer, 8 luật cảnh báo, MediaMTX và 9 camera |
| [05-nap-file-va-gateway-chi-tiet](05-nap-file-va-gateway-chi-tiet.md) · [05b-runbook](05b-runbook-nap-file-va-gateway.md) | Nạp file theo hợp đồng cột, `ingest-api`, gateway Nginx (route, hạn mức, HTTPS), 28 ca test |
| [06a-giam-sat-va-openmetadata-chi-tiet](06a-giam-sat-va-openmetadata-chi-tiet.md) | Trang tình trạng, callback cảnh báo, từng script `om-*` và thứ tự 24 bước của `om-sync-all.sh` |
| [06b-bi-sao-luu-trien-khai-chi-tiet](06b-bi-sao-luu-trien-khai-chi-tiet.md) | Superset (8 dashboard), sao lưu/khôi phục, `docker-compose.yml`, chuyển máy |
| [07-crawl-analytics-chi-tiet](07-crawl-analytics-chi-tiet.md) | Crawler analytics, hai pipeline, luồng đủ theo lô, PII, retention |

## Phát hiện xuyên suốt (cần quyết định hoặc xử lý)

**Lỗi đang tồn tại**
1. `iceberg_maintenance` chạy chồng `gov_setup` làm lỗi `TABLE_ALREADY_EXISTS gov.run_log`; lịch sử nằm lạc ở `gov.run_log_moi` (13.087 dòng so với 1.430 ở `gov.run_log`). Chưa có khóa chống chạy chồng pipeline đêm (doc 02).
2. `ingest_files_demo`: 34 run lỗi, run cuối kẹt khoảng 4 ngày; nguyên nhân chưa tìm (doc 05).
3. Cảnh báo `poller-down` bật sai khi một trạm lỗi thường trực (doc 04).
4. Cron `om-sync-all` 06:00 không chạy từ 18 đến 21/12; file trạng thái máy chủ cũ 4 ngày (doc 06a).

**Rủi ro mất dữ liệu hoặc không khôi phục được**
5. Sao lưu: không có lịch, bản mới nhất 03/12, cùng một máy, **không gồm** DB nguồn, TimescaleDB IoT, `.env`, secrets, `data/` (doc 06b).
6. Cấu hình CDC của DB nguồn (`wal_level`, `max_slot_wal_keep_size`, slot, publication) chỉ nằm trong volume, không có trong repo; tắt rồi bật CDC bằng script không xóa offset connector nên có thể hụt dữ liệu (doc 03).
7. Ghi raw nạp file không nguyên tử; lô lỗi giữa chừng có thể bị coi là `duplicate` và task vẫn xanh (doc 05). Hook xóa khóa thiếu của bảng watermark dùng `NOT IN` (doc 01).
8. Silver/dwh/dq ghi `CREATE OR REPLACE` thẳng, không qua WAP; chỉ mart giữ bản cũ khi test lỗi (doc 02).

**Cổng chất lượng yếu hơn kỳ vọng**
9. DAG raw không có task test; đối chiếu `FAIL` chỉ ghi `gov.recon_result`, không làm đỏ DAG. Cổng chặn duy nhất là `assert_recon_latest_ok` ở `core_silver_dwh` (doc 01).
10. Đối chiếu CDC chỉ so số dòng (dung sai 50), 4 model `cdc_state` không có hook đối chiếu (doc 03).
11. Cảnh báo ra ngoài chưa có: `ALERT_WEBHOOK_URL` rỗng; `trang_thai_he_thong`, `connect_watchdog`, `iot_alerts` không có callback lỗi (doc 06a, 02, 03).

**Hiệu năng và hạ tầng**
12. Pool `dbt_heavy` 2 slot cho mọi task dbt: thời gian đêm chủ yếu là xếp hàng (doc 01, 02). 66/104 model raw không có tầng sau dùng nhưng vẫn nạp mỗi đêm (doc 01).
13. Tổng `mem_limit` trong compose khoảng 12,2 GB, lớn hơn RAM máy 9,9 GB; Airflow, OpenMetadata, Trino không có healthcheck (doc 06b).
14. Camera Trấn Yên cần chạy tay script làm mới IP sau mỗi lần MediaMTX khởi động lại; xem camera từ máy khác không chạy (doc 04).
15. Hạn mức theo IP ở gateway đếm chung vì mọi request từ host hiện cùng IP `172.26.0.1` (doc 05).

**Tài liệu cũ lệch với mã** (đã sửa trong tổng quan: số DAG raw 13, mart 18, mô tả sao lưu, không có test ở DAG raw): `luong-lakehouse-daily.md`, `data-flow/05b`, `tool-thu-thap-va-cong-nhan-file.md`,
`gateway.md`, `camera-connection-troubleshooting.md`, `ADR-004`, `src/iot_station/pipeline/docker-compose.yml`.
