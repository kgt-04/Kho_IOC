# Phase 10 — Camera: luồng thời gian thực (Redpanda → ClickHouse TTL) — máy 32 GB

## ĐIỀU CHỈNH PHẠM VI (01/12/2026, theo chủ dự án) — thay phần dưới nếu mâu thuẫn

### 10b. Xem camera RTSP trên trang IoT (02/12/2026) — ĐÃ DỰNG phần server + UI, chờ camera trả lời RTSP trở lại
`ioc-mediamtx` (compose profile `iot`) + trình phát riêng trong trang :8800 (khu phát chính, toàn màn hình, danh sách 9 camera, `/api/cameras`). 6 camera Lào Cai đã khai báo, 3 Trấn Yên chờ IP; lưới snapshot hoãn. Chi tiết, lỗi RTSP hiện tại: [reports/phase-17-camera-live-view-results.md](reports/phase-17-camera-live-view-results.md).

### 10a. Ghép stack trạm quan trắc IoT (làm trên máy 16 GB)
Nguồn: code của chủ dự án `src/iot_station` (= plans/261201-1038-camera-360-iot-pipeline): API đối tác → poller → Postgres + PostGIS + TimescaleDB → viewer Leaflet + Grafana (đã có alert).
- Poller gọi API đối tác **qua gateway** (reverse proxy HTTP, nhật ký) — điều chỉnh A2.
- Poller đẩy thêm JSON gốc vào **Redpanda** (topic `iot.stations.*`, có schema) — dùng chung bus với CDC (pha 09).
- **Lưu nóng = TimescaleDB sẵn có** (retention N ngày + continuous aggregate) thay ClickHouse ở dev (đổi D6); ClickHouse giữ làm phương án khi quy mô lớn / máy 32 GB.
- **Lưu lạnh + governance**: Redpanda → Iceberg `raw` → dbt silver/dwh → `mart_moi_truong` → Metabase; đối chiếu API ↔ bus ↔ Iceberg ↔ TimescaleDB.
- Giữ alert Grafana hiện có; bổ sung cảnh báo pipeline (poller ngừng, lệch đối chiếu) nếu thiếu.
- Đưa stack vào cấu trúc repo chung khi tái cấu trúc.

> **Cập nhật 01/12/2026 (ADR-003):** Grafana IoT đã gỡ — xem trực tiếp bằng trang HTML của viewer (:8800, có khung camera chờ MediaMTX WebRTC/HLS); 8 alert Grafana đã chuyển thành DAG Airflow `iot_alerts`; dashboard lạnh nằm trong Superset (dashboard 7).

**Trạng thái 10a (01/12/2026): ĐÃ CHẠY ĐẦU-CUỐI (bản nhanh)** — compose profile `iot` (ioc-iot-db/poller/viewer/grafana, dùng lại volume cũ),
poller → gateway `/iot-partner/` → API; ghi kép Redpanda `iot.stations.raw` → Iceberg `raw.iot__stations_raw` → dbt
`stg_iot_measurements` → `fct_iot_measurements` → `mart_moi_truong.{gia_tri_moi_nhat,theo_gio}` → Metabase dashboard 7;
retention nóng 10 ngày; đối chiếu ghi `gov.recon_result` (layer `iot`). Test kỹ + việc còn mở: [reports/phase-10a-iot-results.md](reports/phase-10a-iot-results.md).

**Cập nhật pha 14 (01/12/2026):** phần 10a nay có thêm cảnh báo hiện trên trang HTML (`/api/alerts`, bảng `alert_events`/`alert_state`) và lineage poller → TimescaleDB/Kafka → Iceberg → mart trong Marquez; xem [báo cáo pha 14](reports/phase-14-alerts-ui-lineage-results.md).

### 10b. Camera RTSP (sau này, khi có camera thật)
- Video **không đi qua Kafka**: media server (vd MediaMTX) nhận RTSP → phát lại WebRTC/HLS cho trình duyệt; xác thực + giới hạn truy cập qua gateway.
- GIS: lớp điểm camera (PostGIS) trên bản đồ, bấm điểm mở luồng trực tiếp.
- Kafka chỉ mang sự kiện/trạng thái camera (online/offline, sự kiện AI) → TimescaleDB/ClickHouse + Iceberg.
- Có thể làm demo nhẹ trước: MediaMTX + vài luồng RTSP giả lập (ffmpeg) hiển thị trên viewer bản đồ.

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D4, D6 · bản vẽ: "10k camera, lưu N ngày rồi xóa, lọc theo ngày lịch sử"

## Overview
- **Ưu tiên:** Theo nhu cầu · **Trạng thái:** 10a đã chạy bản nhanh (01/12, test kỹ hoãn); 10b chờ camera RTSP thật · **Ước lượng:** 4–6 ngày
- Dashboard trạng thái 10k camera gần thời gian thực + lịch sử N ngày tự xóa.

## Key Insights
- **Không truyền video** qua pipeline — chỉ sự kiện/trạng thái/metadata (video thuộc VMS).
- Ước tính: 10k camera × 1 sự kiện/10 giây ≈ 1.000 msg/s → 1 broker đủ ở dev; prod 3 broker.
- "Xóa sau N ngày" là tính năng TTL gốc của ClickHouse; Iceberg không hợp cho xóa theo hàng liên tục.

## Requirements
- Topic `camera.status`, `camera.events` (khóa = `camera_id`, 6–12 partition), hợp đồng qua Schema Registry.
- ClickHouse: bảng Kafka engine → materialized view → `MergeTree` có `TTL ts + INTERVAL N DAY`; bảng trạng thái mới nhất (`ReplacingMergeTree`).
- Kho lạnh dài hạn trên Iceberg **nếu** governance yêu cầu.
- Bộ giả lập 10k camera để thử tải.

## Architecture
`API camera →(WSO2)→ Redpanda → ClickHouse (N ngày, TTL) → dashboard thời gian thực` ; nhánh tùy chọn `Redpanda → Iceberg (lạnh)`.

## Related Code Files
- Tạo: `infra/clickhouse/`, `scripts/streaming/camera-simulator.py`, `src/streaming/` (schema Avro/JSON), service `clickhouse` (profile `streaming`)

## Implementation Steps
1. Chốt đặc tả dữ liệu camera và N ngày.
2. Tạo topic + schema; giả lập 10k camera.
3. Dựng ClickHouse, bảng/MV/TTL; trạng thái mới nhất.
4. Dashboard (Metabase có driver ClickHouse; hoặc Grafana nếu cần làm mới từng giây — chốt khi có đặc tả).
5. Thử tải, đo độ trễ, kiểm TTL xóa đúng; đối chiếu số sự kiện gửi ↔ nhận.

## Todo List
- [ ] Đặc tả · [ ] topic + schema · [ ] giả lập · [ ] ClickHouse + TTL · [ ] dashboard · [ ] thử tải + đối chiếu

## Success Criteria
- 10k camera giả lập, 1.000 msg/s ổn định; trạng thái mới nhất trễ < vài giây; truy vấn lịch sử N ngày < 2 giây; dữ liệu quá N ngày bị xóa; không mất sự kiện (đối chiếu đếm).

## Risk Assessment
- Phụ thuộc đặc tả camera chưa có; RAM cần 32 GB.

## Security Considerations
- Vị trí camera có thể nhạy cảm (hạ tầng an ninh) → phân quyền dashboard theo vai trò.

## Next Steps
- Phase 12 (bản đồ camera).
