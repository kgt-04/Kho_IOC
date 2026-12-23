# 07. Giám sát, OpenMetadata, Superset

## Giám sát (Airflow, mỗi 5 phút)

| DAG | Việc |
|---|---|
| `trang_thai_he_thong` | gom tình trạng ra `/data/status/trang_thai.json` cho trang `http://127.0.0.1:8090/trang-thai/` |
| `cdc_slot_watchdog` | slot CDC giữ > 500 MB WAL hoặc không active |
| `connect_watchdog` | tự phục hồi task Kafka Connect lỗi |
| `iot_alerts` | 8 luật trạm quan trắc |
| `alert_drill` | diễn tập cảnh báo (chạy tay) |

Mọi DAG lỗi đi cùng đường: `on_failure_callback` → log + POST `ALERT_WEBHOOK_URL`. Kênh thật (email/Telegram) chưa cấu hình.

## OpenMetadata (`http://127.0.0.1:8585`)

Chạy bằng `docker-compose.om.yml` (OM 2.1.1 + OpenSearch 2.19.2, DB `openmetadata` trong `ioc-dwh-pg`; khởi tạo bằng `scripts/setup/om-init-db.sh`). Mật khẩu admin: `OM_ADMIN_PASSWORD` trong `.env`. Cần ~3 GB RAM.

Đồng bộ đầy đủ (chạy tay, chạy trong WSL, nặng RAM nên không chạy cùng crawl):
```
bash scripts/tools/om-sync-all.sh [--no-profiler]
```
Gồm: ingestion Trino/dbt/Airflow/Superset/Redpanda/S3, lineage mức bảng, **lineage mức cột** (`om-column-lineage.py`, phân tích SQL dbt đã biên dịch bằng `sqlglot`), mô tả và nhãn, domain, chứng nhận bảng, 9 data product (`infra/openmetadata/data-products.yaml`, dashboard dò theo `dashboard_no` vì id Superset đổi mỗi lần dựng), CDC (`om-sync-cdc.py`), gateway (`om-sync-gateway.py`), khối "Cấu thành" của chart/KPI (`om-kpi-summary.py`), profiler, kiểm tra chất lượng.

Cập nhật trạng thái DAG mỗi 15 phút: tác vụ Windows `IOC-OpenMetadata-Live-Sync` (`scripts/setup/om-live-task.ps1`, không cần quyền admin) chạy `om-sync-live.sh`.

Xem một chart/KPI cấu thành thế nào, từ gọn đến chi tiết:
1. Mô tả của chart: khối "Cấu thành" (dataset → bảng mart → dwh → silver → raw → bảng nguồn → DAG nạp).
2. Tab **Lineage** của chart hoặc bảng mart: mở từng tầng bằng mũi tên (đừng mở Service Lineage cả Superset).
3. Bật **Column Level Lineage**, bấm một cột.

Giới hạn: lineage nguồn Postgres → raw chỉ mức bảng; chart → dataset Superset theo tên cột trùng; bảng `crawl_silver` chưa có lineage cột; CDC, IoT, file chưa có lineage cột. Bảng `ext_sync__*` chỉ vào OM sau khi thêm vào cấu hình ingest (`infra/openmetadata/ingest-trino.yaml`).

Chạy ingestion từ WSL: `scripts/tools/om-ingest.sh` (tên mạng Docker tự dò: `cmc_uat_default` hoặc `uat_cmc_default`).

## Superset (`http://127.0.0.1:8088`)

- Dựng dashboard/chart từ mart: `python scripts/bi/provision-superset.py [--only <số>]` (trong container `python:3.12-alpine` cùng mạng Docker; mật khẩu truyền bằng biến môi trường).
- Kiểm tra: `scripts/bi/verify-superset.py`.
- User `bi` chỉ đọc `mart_*`. Dashboard 1–7 theo mart đêm; **8 "Địa bàn"** (slug `ioc-d8`, 25+ thẻ gồm bản đồ điểm và ngân sách) theo `mart_dia_ban`.
- Dashboard đứng yên ban ngày: `cdc_lam_moi` lỗi/pause hoặc connector CDC FAILED.
