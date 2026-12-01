# Kiến trúc hệ thống

```
API đối tác (REST, X-Partner-Key)
   │ GET /stations (page,size<=200)  ->  GET /stations/{code} (song song 8 luồng)
   ▼
poller (Python)  ── retry/backoff, 429, heartbeat ──┐
   │ 1 transaction / trạm                           │
   ▼                                                ▼
PostgreSQL 16 + PostGIS + TimescaleDB ◄──── viewer (FastAPI + Leaflet, :8800)
   │                                         Grafana 11 (dashboard + geomap, :3300)
```

## Bảng (pipeline/db/init.sql)
| Bảng | Vai trò |
|---|---|
| stations | danh mục + trạng thái hiện tại, `geom` Point 4326 |
| parameters | danh mục chỉ số (code, name, group, unit) |
| measurements | hypertable (7 ngày/chunk), PK (station_code, param_code, measured_at) |
| raw_responses | hypertable, JSON gốc, chỉ khi có số đo mới |
| station_status | hypertable, lịch sử đổi trạng thái kết nối |
| poller_heartbeat | 1 dòng: lần thử/thành công gần nhất, lỗi, số chu kỳ |
| latest_measurements | giá trị mới nhất mỗi (trạm, chỉ số), poller upsert |
| v_latest_measurements | view: latest_measurements + danh mục chỉ số |
| measurements_hourly | continuous aggregate theo giờ (avg/min/max/n), refresh 15 phút |

## Mở rộng sau này
Poller × N chia nhóm trạm -> hàng đợi (Redpanda/SQS) -> writer batch -> Postgres; bản gốc sang object storage.
Chỉ cần khi số trạm lớn hoặc đối tác cung cấp webhook/MQTT (xem docx kế hoạch, mục 6).
