# ADR-003: Apache Superset cho BI, trang HTML trực tiếp cho IoT, bỏ Grafana/Metabase

- **Trạng thái:** ĐÃ DUYỆT bởi chủ dự án (01/12/2026)
- **Ngày:** 01/12/2026
- **Thay thế:** các phần Metabase (ADR-001 D8/pha 08) và Grafana (pha 10a) của kiến trúc trước.

## 1. Bối cảnh

Lớp khai thác dữ liệu v1 gồm Metabase (7 dashboard trên `iceberg.mart_*` qua Trino), Grafana (trạm quan trắc + 8 alert) và hướng dẫn dùng DBeaver.
Chủ dự án yêu cầu: dùng **Apache Superset** thay Metabase, **bỏ Grafana**, hiển thị IoT/trạm quan trắc bằng **trang HTML trực tiếp**, không dùng DBeaver trong hướng dẫn.
Ràng buộc máy: WSL 10 GB RAM, không nâng; mỗi dịch vụ phải đặt `mem_limit`.

## 2. Quyết định

| # | Quyết định |
|---|---|
| S1 | **Superset 6.1.0** (image `apache/superset`, phát hành 07/09/2026) + driver `trino[sqlalchemy]` + `psycopg2`; container `ioc-superset`, profile `bi`, cổng `127.0.0.1:8088`, `mem_limit` 1,5 GB, gunicorn ít worker, **không Celery/Redis**, tắt Alerts & Reports/thumbnails |
| S2 | Metadata Superset ở DB `superset` trong `dwh-postgres` (role riêng). Dữ liệu đọc qua Trino bằng user `bi` (chỉ đọc `iceberg.mart_*`), TLS xác thực bằng `trino-cert.pem` |
| S3 | 7 dashboard dựng bằng REST API (`scripts/bi/provision-superset.py`, idempotent) từ đặc tả SQL cũ; vai trò `IOC Viewer` chỉ xem |
| S4 | **Bỏ Grafana** (container `ioc-iot-grafana`); IoT xem bằng **trang HTML** của viewer FastAPI (`:8800`): bản đồ, trạng thái trạm, giá trị mới nhất, biểu đồ 1h/24h/7d, heartbeat poller, khung camera. JS (Leaflet, Chart.js) phóng sẵn, không CDN |
| S5 | **8 alert Grafana chuyển thành DAG Airflow `iot_alerts`** (5 phút/lần): ghi log, POST webhook (`ALERT_WEBHOOK_URL`), chống lặp, có thông báo khôi phục |
| S6 | **Bỏ DBeaver** khỏi hướng dẫn; truy vấn ad-hoc dùng SQL Lab của Superset (admin) hoặc Trino CLI |
| S8 | Danh sách giao diện khai thác: Superset :8088 · trang HTML IoT :8800 · Storage S3 (SeaweedFS admin) :12535 — duyệt bucket landing/lakehouse/backup, file Parquet Iceberg, dung lượng · Airflow :8085 · Marquez :3010 |
| S7 | **Camera RTSP (sau này):** xem trực tiếp ngay trong trang HTML, qua MediaMTX (RTSP → WebRTC/HLS) gắn vào khung "Camera trực tiếp" đã chừa sẵn; không cần công cụ ngoài |

## 3. Đánh đổi

| Được | Mất / rủi ro |
|---|---|
| Superset: nhiều loại biểu đồ, RBAC theo dashboard/dataset, SQL Lab, mã nguồn mở Apache | Nặng hơn Metabase khi dựng chart (cấu hình chart nhiều thông số; dùng dataset ảo theo SQL để giữ đặc tả cũ) |
| Bỏ Grafana: bớt 1 container, 1 hệ thống, 1 bộ tài khoản | **Mất bộ alert dựng sẵn của Grafana** → viết lại thành DAG Airflow (tự bảo trì logic chống lặp/khôi phục, không có giao diện soạn luật) |
| IoT bằng HTML: đúng một nơi cho bản đồ + số liệu + (sau này) camera; không phụ thuộc Grafana | Tự bảo trì mã giao diện (nhỏ: ~300 dòng JS/CSS); không có công cụ dựng biểu đồ kéo-thả cho dữ liệu IoT (đã có Superset cho dữ liệu lạnh `mart_moi_truong`) |
| Không DBeaver: bớt công cụ ngoài, truy cập qua web | Người dùng quen DBeaver phải dùng SQL Lab hoặc Trino CLI |

## 4. Hệ quả / việc giữ lại

- Metabase và Grafana **không xóa dữ liệu**: DB `metabase` và volume Grafana (external) giữ nguyên; mã cấu hình chuyển vào `legacy/metabase/`, `legacy/grafana/` làm đặc tả.
- Dashboard IoT lạnh (`mart_moi_truong`) nằm trong Superset (dashboard 7); thời gian thực xem ở trang HTML `:8800`.
- Bảng đặc tả 8 alert và cách chuyển: xem `plans/261201-1002-lakehouse-target-architecture/reports/phase-13-superset-html-viewer-results.md`.
