# Pipeline near-realtime trạm quan trắc (polling 24/7)

Nguồn: REST https://iot.ccam.io.vn/v1/open (X-Partner-Key). Xem docx kế hoạch bản 2.
Kiến trúc: Poller (Python) -> PostgreSQL+PostGIS+TimescaleDB -> Grafana + Viewer (Leaflet). Docker Compose.

| Phase | Nội dung | Trạng thái |
|---|---|---|
| 1 | DB schema (hypertable, cagg, view latest) `pipeline/db/init.sql` | done |
| 2 | Poller: phân trang, retry/backoff, 429, chống trùng, heartbeat `pipeline/poller/` | done |
| 3 | Viewer FastAPI + Leaflet (map, bảng, biểu đồ) `pipeline/viewer/` | done |
| 4 | Grafana provision datasource + dashboard + geomap `pipeline/grafana/` | done |
| 5 | docker-compose, .env (gitignored), chạy thật, kiểm thử E2E | done |
| 6 | Unit test normalize, code-review, docs | done |

Ràng buộc: key không vào git/log; cổng riêng 5440/3300/8800 (máy có container khác);
không dùng dữ liệu giả; mỗi file < 200 dòng.

Câu hỏi mở: tần suất cập nhật thật của trạm (trạm test đang OFFLINE), rate limit chính thức.
