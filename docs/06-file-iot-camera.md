# 06. File sở ngành, IoT, camera

## File CSV/XLSX của sở ngành

```
máy trạm sở ──tool thu thập (chỉ đi ra)──▶ gateway ──▶ inbox/<nguồn>
DAG ingest_files_<nguồn> (@continuous): sensor chờ dấu vân tay (tên+kích thước+mtime) đổi
   ──▶ src/data_loader/load_files.py (kiểm hợp đồng) ──▶ raw.ext_<nguồn>__* ──▶ dbt build ext_<nguồn>__*+
```

- DAG **sinh từ `data/contracts/*.yml`**: thêm file hợp đồng là có DAG. Hiện chỉ nguồn `demo`.
- Hợp đồng cột: từ chối file sai cột/kiểu; chống nạp trùng bằng sha256. Kết quả ghi `gov.ingest_log`.
- Quy tắc chất lượng (trùng khóa, thiếu, lệch mã) khai trong hợp đồng; lỗi ghi `gov.dq_violation`, DAG có thêm task `bao_loi_don_vi` xuất báo cáo theo đơn vị cung cấp vào `data/outbox/bao-loi/`. Chi tiết, cách thêm nguồn mới: [12](12-nguon-moi-va-chat-luong-file.md).
- `@continuous`, sensor hết hạn sau 1 giờ (~24 run/ngày/nguồn); run hết hạn là `skipped`, không phải lỗi.
- Nạp tay: `python src/data_loader/load_files.py --source demo`.
- Tool thu thập `ioc-collector` mới là đề xuất, chưa có.

## IoT trạm quan trắc (cần `IOT_PARTNER_KEY`, chưa có ở UAT)

```
API đối tác iot.ccam.io.vn ──(qua gateway, có nhật ký)──▶ poller (30 giây, retry, rate limit)
   ├─ nóng: TimescaleDB + PostGIS (giữ 10 ngày) ──▶ trang HTML :8800 (bản đồ, biểu đồ, cảnh báo)
   └─ lạnh: Redpanda iot.stations.raw ──Kafka Connect (iceberg-sink-iot-stations-raw)──▶ raw ──▶ mart_moi_truong ──▶ Superset
```

| DAG | Việc |
|---|---|
| `iot_alerts` (5 phút) | 8 luật cảnh báo chạy SQL trên TimescaleDB; trạng thái ở Airflow Variable `iot_alerts_state` (không báo lại khi không đổi, báo khôi phục khi hết vi phạm); ghi `alert_events`/`alert_state`, log `IOT_ALERT`, POST webhook nếu có |
| `connect_watchdog` (5 phút) | restart task Kafka Connect FAILED (tối đa 3 lần liên tiếp) |

Khởi động (không gồm camera): `docker volume create station-pipeline_pgdata` (volume `external`, máy mới chưa có; DB tự khởi tạo ở lần đầu) rồi `docker compose --profile iot up -d iot-db iot-db-policy iot-poller iot-viewer` (~0,9 GB RAM).
Đường lạnh cần đăng ký connector một lần: `PUT http://kafka-connect:8083/connectors/iceberg-sink-iot-stations-raw/config` với `infra/cdc/connectors/iceberg-sink-iot-stations-raw.json` (`${env:...}` do Connect tự thay).
Khóa: `IOT_PARTNER_KEY` trong `.env`; thử `curl -H "X-Partner-Key: <khóa>" https://iot.ccam.io.vn/v1/open/stations/<mã trạm>`. Poller đi qua gateway `/iot-partner/`. Hiện có 1 trạm `CENVI-LC-DUSTROID-01` (7 chỉ số).
Thiếu khóa/DB thì `mart_moi_truong` lỗi (dashboard môi trường trống), `iot_alerts` lỗi `could not translate host name "iot-db"`, lineage IoT trong OM bị bỏ qua.
**Biến môi trường của shell ghi đè `.env` khi chạy `docker compose`**: nếu poller báo 401, kiểm `docker exec ioc-iot-poller sh -c 'printf %s "$PARTNER_KEY" | wc -c'` (khóa thật dài 57).

## Camera

9 camera RTSP (6 Lào Cai, 3 Trấn Yên) → MediaMTX (RTSP → HLS) → trang IoT trên trình duyệt. Video không qua Kafka hay lakehouse, không lưu. Cần `CAM_*` trong `.env`. Camera Trấn Yên đổi IP nên phải cập nhật địa chỉ khi mất hình.

## Gateway (cổng vào duy nhất cho nguồn ngoài)

Nginx; HTTP :8090, HTTPS :8490; hạn mức theo IP và theo mã đơn vị; nhật ký JSON. TCP: DB nguồn (`gateway:5432`). HTTP/HTTPS: file, video, API. Trang quản trị `/quan-tri/` (user `ioc`, mật khẩu `GATEWAY_UI_PASSWORD`): cấp/thu hồi mã đơn vị, thống kê, route, hạn mức, tab Đồng bộ dữ liệu. Chứng chỉ: `scripts/setup/generate-gateway-certs.sh` (cấp lại khi đổi IP). Trang tình trạng: `http://127.0.0.1:8090/trang-thai/`.
