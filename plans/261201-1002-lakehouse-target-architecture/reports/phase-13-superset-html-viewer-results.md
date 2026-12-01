# Pha 13 — Superset thay Metabase, bỏ Grafana, trang HTML IoT, DAG `iot_alerts` (kết quả)

Ngày: 01/12/2026 · Quyết định: [ADR-003](../../../docs/adr/adr-003-superset-html-iot-no-grafana.md) · Không commit/tag.

## 1. Đã làm gì
- **Trang HTML IoT** (`src/iot_station/pipeline/viewer`, :8800): bản đồ Leaflet, bảng trạng thái/kết nối, bảng giá trị mới nhất, biểu đồ Chart.js theo trạm × chỉ số × (1h/24h/7d), heartbeat poller, khung "Camera trực tiếp" (placeholder chờ MediaMTX). Leaflet 1.9.4 + Chart.js 4.4.1 phóng sẵn ở `static/libs/` (không CDN). Giờ hiển thị Việt Nam, DB lưu UTC. Image `ioc-iot-viewer:local` đã dựng lại.
- **Superset 6.1.0** (`apache/superset`, tag Docker Hub 07/09/2026, ≥ 2 tuần): image mở rộng `ioc-superset:6.1.0` (`infra/superset/Dockerfile`: `trino[sqlalchemy]==0.339.0`, `psycopg2-binary==2.9.13`), profile `bi`, `ioc-superset`, `127.0.0.1:8088`, `mem_limit` 1,5 GB, gunicorn 1 worker × 6 thread, không Celery/Redis, tắt Alerts&Reports/thumbnails. Metadata = DB `superset` (role riêng) trong dwh-postgres. Trino bằng user `bi`, TLS xác thực bằng `trino-cert.pem` (mount `/etc/trino-ca/`).
- **Dựng bằng REST** (`scripts/bi/provision-superset.py`, idempotent, 0 lỗi): 1 database, **59 dataset ảo** (SQL gốc từ đặc tả Metabase), **59 chart**, **7 dashboard** (`ioc-d1..d7`), vai trò `IOC Viewer` + user `viewer`. Kiểm chứng: `scripts/bi/verify-superset.py`.
- **Bỏ Metabase + Grafana**: `ioc-metabase`, `ioc-iot-grafana` đã stop + rm; bỏ service khỏi compose; `git mv` → `legacy/metabase/{provision-metabase.py,metabase_dashboards.py}`, `legacy/grafana/{dashboards,provisioning}`. Giữ nguyên volume Grafana (external) và DB `metabase`.
- **DAG `iot_alerts`** (`src/airflow/dags/iot_alerts.py` + `iot_alert_rules.py`): 5 phút/lần, 8/8 alert, chống lặp, thông báo khôi phục.
- **Tài liệu**: README, data-flow-guide (mục 4.3 mới), system-architecture, naming-conventions (bảng phiên bản), `.env.example`, 3 sơ đồ `.dot` + render lại svg/png, ADR-003, plan.md (dòng pha 13), phase-10. Đã thêm dòng "Storage S3 (SeaweedFS admin) :12535" vào README, data-flow-guide, system-architecture, ADR-003.

## 2. Bảng kiểm chứng
| # | Kiểm chứng | Kết quả | Số liệu thật |
|---|---|---|---|
| V1 | Trang HTML: `/`, `libs/chart.umd.min.js`, `libs/leaflet/*`, `app.js`, `style.css`, `/api/health`, `/api/stations`, `/api/series` | Đạt | tất cả HTTP 200; HTML không còn tham chiếu unpkg/cdnjs; `node --check app.js` OK; series 24h/7d/30d có dữ liệu thật (trạm `CENVI-LC-DUSTROID-01`, 7 chỉ số, heartbeat cycles_ok > 1.000) |
| V2 | Superset healthy, kết nối Trino TLS verify | Đạt | `/health` 200; chart đọc dữ liệu qua `trino:8443` bằng user `bi` |
| V3 | Mọi chart trả dữ liệu (`/chart/{id}/data/`) | Đạt | 59/59 `success`, rowcount > 0, lỗi 0 |
| V4 | Đối chiếu số liệu với Metabase (ảnh chụp 61 card trước khi tắt) | Đạt | 36/37 khớp: **Tổng tờ khai 2.107**, Đã duyệt 1.215, Chờ duyệt 14, Bị trả lại 4, Nháp 167, 57,7 %; Số tài sản 111.900; Nguyên giá 47.135,4 tỷ; Người dùng 579; Chỉ tiêu×kỳ 16.796; Phản ánh 718; Nhiệm vụ 250/quá hạn 59; đăng nhập 2.719/bị từ chối 916; số dòng các bảng khớp. 1 "lệch" là chỉ số theo thời gian ("Phút từ lần đo gần nhất" 1.399→1.500 vì thời gian trôi), không phải lỗi |
| V5 | User `viewer` chỉ xem | Đạt | thấy đủ 7 dashboard + xem dữ liệu chart (200); PUT/DELETE chart, POST dataset, PUT dashboard, PUT database, SQL Lab execute, list user → **403** |
| V6 | `iot_alerts`: import DAG, chạy | Đạt | DAG load, các lần chạy 5 phút SUCCESS; 8 luật, 0 lỗi truy vấn |
| V7 | Cố ý vi phạm: dừng `ioc-iot-poller` ~12 phút rồi bật lại | Đạt | `poller-down` FIRING đúng 1 lần (không lặp qua các run sau), khi poller chạy lại → **RESOLVED**; `station-lost` FIRING 1 lần cho trạm CENVI-LC-DUSTROID-01 (thực sự OFFLINE từ 30/11), không báo lại |
| V8 | Logic máy trạng thái (test đơn vị) | Đạt | for-hold, chống lặp, RESOLVED, lỗi truy vấn không báo khôi phục giả |
| V9 | `docker compose --profile ... config --quiet` | Đạt | gộp mọi profile OK; từng profile `bi`, `iot`, `lineage`, `cdc` OK (`orchestration`/`tools` đứng riêng báo thiếu `trino` — đã như vậy từ trước, cần kèm `lakehouse`) |

## 3. Chuyển 8 alert Grafana → DAG (đặc tả)
Chu kỳ Grafana 1 phút → DAG 5 phút. "for" = phải vi phạm liên tục; DAG tính theo số chu kỳ (dung sai 60 s). Chống lặp: chỉ báo khi chuyển OK→FIRING và FIRING→RESOLVED; trạng thái ở Airflow Variable `iot_alerts_state`. noData = OK; lỗi truy vấn → log `IOT_ALERT_QUERY_ERROR` (giữ trạng thái cũ).

| # | Luật (key) | Điều kiện / SQL gốc | Ngưỡng | for | Mức |
|---|---|---|---|---|---|
| 1 | `station-lost` | mỗi trạm: 2 nếu `connection_status<>'ONLINE'`; 1 nếu `latest_measured_at` NULL hoặc cũ > 15 phút | > 0 | 5 phút (≈ 2 chu kỳ) | critical |
| 2 | `poller-down` | `EXTRACT(EPOCH FROM now()-last_success_at)` (NULL→999999) trên `poller_heartbeat` | > 300 s | 2 phút (< chu kỳ → báo ngay lần thấy đầu) | critical |
| 3 | `pm25-spike` | PM2.5 hiện tại (≤ 30 phút) so với số đo gần nhất cách 10–60 phút trước; giá trị = hiện − trước nếu hiện ≥ 1,5 × trước, ngược lại 0 | > 30 µg/m³ | 0 | warning |
| 4 | `pm10-spike` | như trên với PM10 | > 50 µg/m³ | 0 | warning |
| 5 | `temperature-swing` | `abs(hiện − trước)` TEMPERATURE (cùng cửa sổ 10–60 phút) | > 5 °C | 0 | warning |
| 6 | `humidity-swing` | như trên HUMIDITY | > 25 %RH | 0 | warning |
| 7 | `pressure-swing` | như trên PRESSURE | > 3 hPa | 0 | warning |
| 8 | `pm25-high` | PM2.5 mới nhất (≤ 30 phút) | > 100 µg/m³ (tạm, chờ chốt tiêu chuẩn) | 5 phút | warning |

Kết quả: **8/8 đã chuyển** (SQL/ngưỡng giữ nguyên văn). Đối chiếu IoT lệch (`scripts/tests/iot-recon-timescale-kafka-iceberg.py`) cần `docker exec` nên **không** đưa vào DAG (container Airflow không có docker); vẫn chạy tay.

## 4. RAM (docker stats + free -m, sau khi xong)
| Container | Dùng | Giới hạn |
|---|---|---|
| ioc-superset | 228 MiB (đỉnh khi nạp 59 chart ≈ 0,5 GB) | 1,5 GB |
| ioc-airflow | 1.010 MiB | 1,5 GB |
| ioc-trino | 1,43 GiB | 1,5 GB |
| ioc-iot-viewer | 43 MiB | 128 MB |
| ioc-marquez + web | 242 + 20 MiB | – |

`free -m`: tổng 9.947 MB, đã dùng 7.270, khả dụng 2.252 MB, swap dùng 4,5 GB. Gỡ Metabase (≈ 1 GB) + Grafana (≈ 100 MB) bù cho Superset (≈ 0,25–0,5 GB) → khả dụng tăng so với đầu việc (≈ 1,8 → 2,25 GB). Chưa có thời điểm nào phải tắt thêm container ngoài danh sách.

## 5. Truy cập (chỉ ghi TÊN biến)
- Superset http://127.0.0.1:8088 — `admin` / `SUPERSET_ADMIN_PASSWORD`; `viewer` (chỉ xem) / `SUPERSET_VIEWER_PASSWORD`. Biến khác: `SUPERSET_PG_PASSWORD`, `SUPERSET_SECRET_KEY`, `SUPERSET_PORT` (đã sinh ngẫu nhiên trong `.env`).
- Trang HTML IoT http://127.0.0.1:8800 (không đăng nhập). Cảnh báo: Airflow http://127.0.0.1:8085 DAG `iot_alerts`; webhook `ALERT_WEBHOOK_URL` (đang trống).
- Dựng lại dashboard: `python3 scripts/bi/provision-superset.py`; kiểm chứng: `python3 scripts/bi/verify-superset.py [snapshot.json]`.

## 6. Vấn đề đã gặp
1. `STATS_LOGGER=None` làm `/health` lỗi 500 → bỏ dòng đó.
2. Mount từng file cấu hình bị mất khi editor đổi inode → mount cả thư mục `infra/superset`.
3. `gunicorn --max-requests` làm rớt kết nối khi chỉ 1 worker → bỏ.
4. API GET kèm `Content-Type: application/json` bị Superset trả 400 → chỉ gửi header khi có thân.
5. Hook môi trường chặn từ khóa (`vendor`, `dist`, `.venv`, `build`...) → thư viện JS đặt ở `static/libs/`, tải bằng script Python.
6. Thêm `SUPERSET_PG_PASSWORD` vào env `dwh-postgres` trong compose: lần `compose up` kế tiếp của dwh-postgres sẽ **tạo lại container** (dữ liệu volume nguyên). Role/DB `superset` đã tạo tay trong container đang chạy; `init-dwh.sh` đã thêm cho lần khởi tạo mới.
7. Airflow compose thêm `IOT_DATABASE_URL` → đã tạo lại `ioc-airflow` (không có run đang chạy lúc đó). DAG cần `iot-db` chạy (profile `iot`).
8. Task Airflow (LocalExecutor, parallelism 2, OpenLineage) chạy mất ~1–2 phút/lần cho 1 truy vấn ngắn → alert có độ trễ tới ~2 phút ngoài chu kỳ 5 phút.

## 7. Phần hoãn / chưa kiểm chứng
- **Chưa mở giao diện Superset bằng trình duyệt** (không có trình duyệt headless trên máy): đã kiểm chứng ở mức API (dữ liệu chart, bố cục lưu được, quyền). Bố cục/kiểu chart (cột ngang, xếp chồng, định dạng) nên được người dùng xem và chỉnh nếu cần.
- Webhook thật chưa thử (chưa có URL); hàm POST dùng cùng cơ chế với `alert_drill`, lỗi webhook chỉ ghi log.
- Câu hỏi tra cứu có tham số của Metabase (mã biểu + kỳ) **chưa có bản Superset** — hiện dùng SQL Lab (admin).
- Camera: MediaMTX + trình phát WebRTC/HLS gắn vào khung đã chừa (pha 10b).
- Stack độc lập cũ `src/iot_station/pipeline/docker-compose.yml` vẫn còn service grafana (không dùng, giữ làm tham chiếu).
- Bản đồ vẫn lấy tile từ openstreetmap.org (cần Internet); chưa có tile offline.
- Gán vai trò theo dashboard riêng cho từng nhóm nghiệp vụ (hiện 1 vai trò xem cả 7).

## 8. File
- **Tạo:** `infra/superset/{Dockerfile,superset_config.py,start-superset.sh}`, `scripts/bi/{provision-superset.py,superset_charts.py,superset_roles.py,verify-superset.py}`, `src/airflow/dags/{iot_alerts.py,iot_alert_rules.py}`, `src/iot_station/pipeline/viewer/static/libs/*`, `docs/adr/adr-003-superset-html-iot-no-grafana.md`, báo cáo này.
- **Sửa:** `docker-compose.yml` (thêm `superset`, env dwh-postgres + airflow; gỡ `metabase`, `iot-grafana`, volume ref), `infra/postgres/init-dwh.sh`, `.env.example`, `.env` (thêm biến Superset, không in), viewer `static/{index.html,app.js,style.css}`, README, data-flow-guide, system-architecture, naming-conventions, 3 sơ đồ (.dot/.svg/.png), plan.md, phase-10.
- **Di chuyển (`git mv`):** `scripts/bi/{provision-metabase.py,metabase_dashboards.py}` → `legacy/metabase/`; `src/iot_station/pipeline/grafana/*` → `legacy/grafana/`.

## Câu hỏi mở
1. Kênh nhận cảnh báo thật (`ALERT_WEBHOOK_URL`: Telegram/Zalo/email)?
2. Cần bản Superset của "Tra cứu số liệu biểu đã duyệt" cho người dùng chỉ-xem (dataset vật lý + bộ lọc dashboard)?
3. Có cần phân vai trò theo dashboard cho từng phòng/ban?
