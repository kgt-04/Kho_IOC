# Pha 10a — Ghép stack trạm quan trắc IoT vào lakehouse IOC (bản nhanh) — 01/12/2026

## Luồng đã chạy
```
API đối tác (iot.ccam.io.vn) <-https- ioc-gateway :8080/iot-partner/ (nhật ký "api ...") <-http- ioc-iot-poller (30 s)
   ├─> ioc-iot-db (TimescaleDB, volume cũ station-pipeline_pgdata) ─> ioc-iot-viewer :8800 · ioc-iot-grafana :3300 (8 alert)
   └─> Redpanda topic iot.stations.raw (3 partition, key = mã trạm, giữ 7 ngày)
         └─> Iceberg sink "iceberg-sink-iot-stations-raw" (commit 60 s) ─> iceberg.raw.iot__stations_raw
               └─> dbt: silver.stg_iot_measurements ─> dwh.fct_iot_measurements ─> mart_moi_truong.{gia_tri_moi_nhat, theo_gio}
                     └─> Metabase "7. Môi trường – trạm quan trắc" (user Trino bi)
đối chiếu: scripts/lakehouse/iot-recon-timescale-kafka-iceberg.py ─> iceberg.gov.recon_result (layer 'iot')
```

## Kiểm chứng (số liệu thật, 06:42–06:56 UTC)
| Bước | Kết quả |
|---|---|
| Chuyển DB cũ -> mới (cùng volume) | trước/sau khớp: stations 1, parameters 7, measurements 7, raw_responses 1, station_status 1, latest 7, hourly 7, heartbeat cycles_ok 909 -> 910 |
| API -> gateway | 40 dòng nhật ký `api ... status=200 upstream=103.21.148.22:443 upstream_status=200` trong 10 phút; TLS verify upstream bật |
| poller -> DB + Kafka | `chu kỳ: 1 trạm, 0 dòng đo mới, 0 lỗi \| kafka lũy kế: gửi 26, lỗi 0, kẹt 0` |
| Kafka -> Iceberg raw | lần 1: high-watermark 18 = 18 dòng (offset 0..17); recon: 20 = 20, trễ 1 bản tin |
| dbt run/test | 4 model PASS (fct 7 dòng, mart 7 + 7); 5 test not_null PASS |
| Phân quyền | `bi` đọc `mart_moi_truong.gia_tri_moi_nhat` OK; `bi` đọc `dwh.fct_iot_measurements` -> Access Denied |
| Metabase | dashboard 7 (id 20) đủ 7 card ok; cả script: lỗi truy vấn 0 |
| Governance | `gov.recon_result` layer iot: run iot-recon-973b68b5f2d7 — bus->raw 20/20 OK; TimescaleDB->fct 7/7 (1 giờ) OK |
| Lưu nóng | retention measurements + raw_responses = 10 ngày; continuous aggregate refresh start_offset 9 ngày (giữ tổng hợp giờ cũ); nén 30 ngày giữ nguyên |
| Alert Grafana | 8 rule health=ok, gồm "Hệ thống ngừng lấy dữ liệu từ API quá 5 phút" (heartbeat) — đã có sẵn, không cần thêm. "Trạm OFFLINE/không có số đo mới" đang firing ĐÚNG (trạm không có số đo mới từ 30/11 07:48 UTC) |

Lưu ý dữ liệu: API hiện chỉ có 1 trạm và số đo đứng yên từ 30/11 -> đối chiếu theo giờ mới có 1 giờ; cần chạy lại khi trạm có số đo mới.

## Thay đổi file
Sửa:
- `docker-compose.yml`: profile `iot` — iot-db, iot-db-policy (one-shot), iot-poller, iot-viewer, iot-grafana; volume external `station-pipeline_pgdata`, `station-pipeline_grafana-data`
- `infra/gateway/nginx.conf`: location `/iot-partner/` (proxy https, resolver động, log_format `gw_api`, không log key)
- `.env` (thêm IOT_*; chép từ ~/camera_360/pipeline/.env, không in), `.env.example` (giá trị giả)
- `src/cam_306/pipeline/poller/{main.py,config.py,requirements.txt}` (ghi kép Kafka, KAFKA_BOOTSTRAP rỗng = tắt)
- `src/cam_306/pipeline/grafana/provisioning/datasources/postgres.yml` (url `${DB_HOST}:5432`), `src/cam_306/pipeline/docker-compose.yml` (DB_HOST: db)
- `scripts/dwh/metabase_dashboards.py` (dashboard 7)
- `phase-10-camera-streaming-hot-path.md` (trạng thái 10a)

Tạo:
- `src/cam_306/pipeline/poller/kafka_sink.py`
- `infra/iot/iot-hot-retention-policy.sql`
- `infra/cdc/connectors/iceberg-sink-iot-stations-raw.json` (control topic riêng `control-iceberg-iot`)
- `src/dbt_lakehouse/models/raw/iot/_sources_iot.yml`, `models/silver/iot/{stg_iot_measurements.sql,_schema_iot.yml}`,
  `models/dwh/fct_iot_measurements.sql`, `models/mart/moi_truong/mart_moi_truong__{gia_tri_moi_nhat,theo_gio}.sql` (schema đặt trong config model, không sửa dbt_project.yml)
- `scripts/lakehouse/iot-recon-timescale-kafka-iceberg.py`

## SỰ CỐ & cách xử lý tạm (cần quyết định)
1. **Kafka Connect chính (ioc-kafka-connect) không ghi được config topic** từ khi Redpanda khởi động lại lúc 06:35 (có crash report): `Failed to write connector configuration/root configuration/session key ... TimeoutException`. CDC sink vẫn commit dữ liệu nhưng không đổi cấu hình được. Cách sửa chuẩn: `docker restart ioc-kafka-connect` — **chưa làm** (bị chặn quyền + thỏa thuận không dừng Connect).
   - Tạm thời: chạy worker Connect RIÊNG `ioc-kafka-connect-iot-tmp` (docker run, cùng image, group `ioc-connect-iot`, topic `_connect_iot_*`, heap 384 MB, cổng 127.0.0.1:8084) chứa connector IoT. Không nằm trong compose.
   - Khi Connect chính hồi phục: `curl -X DELETE localhost:8084/connectors/iceberg-sink-iot-stations-raw`, PUT file JSON lên :8083 (offset tiếp tục theo Iceberg/consumer group), rồi `docker rm -f ioc-kafka-connect-iot-tmp`.
   - Có 1 request thăm dò `_probe` (PUT rồi DELETE, đều timeout) có thể còn xếp hàng ở worker chính — sau khi hồi phục kiểm `curl localhost:8083/connectors`, xóa `_probe` nếu có.
2. Sửa `nginx.conf` bằng editor -> file bind-mount đổi inode, `nginx -s reload` không thấy; `docker restart` lỗi mount (Docker Desktop) -> phải `docker compose up -d --force-recreate gateway`. **Gateway gián đoạn ~20 s lúc 06:39–06:40** (Debezium tự kết nối lại, RUNNING). Lần sau: recreate ngay.
3. Stack cũ `station-pipeline` gián đoạn ~10 s khi chuyển (stop cũ 06:42:35 -> poller mới chạy 06:42:44); do dùng chung volume nên không chạy song song được. Container cũ chỉ `docker stop` (giữ để rollback: stop ioc-iot-* rồi `docker start station-pipeline-*`).

## RAM (sau khi xong, dagster đã bật lại)
ioc-iot-db ~110 MB, grafana ~90, viewer ~43, poller ~29 (≈ bằng stack cũ); worker Connect tạm +~510 MB. Free `available` ≈ 1,66 GB.
Dagster được tạm stop 06:49–06:53 để chạy worker tạm + dbt, đã bật lại.

## Cách chạy
```bash
cd /home/thanh/UAT_cmc && set -a && . ./.env && set +a
docker compose --profile iot up -d                     # cần gateway (lakehouse) + redpanda (cdc) đang chạy
docker logs --since 5m ioc-gateway | grep " api "      # nhật ký gọi API đối tác
curl -X PUT -H 'Content-Type: application/json' --data @infra/cdc/connectors/iceberg-sink-iot-stations-raw.json \
     localhost:8083/connectors/iceberg-sink-iot-stations-raw/config   # (hiện tại: :8084 worker tạm)
docker compose --profile tools --profile lakehouse run --rm -T dbt-trino run -s +mart_moi_truong__gia_tri_moi_nhat +mart_moi_truong__theo_gio
python3 scripts/lakehouse/iot-recon-timescale-kafka-iceberg.py
python3 scripts/dwh/provision-metabase.py
```

## HOÃN (test kỹ + hoàn thiện)
- Test poller: unit test kafka_sink (Redpanda chết -> DB vẫn ghi, đếm lỗi), chạy lại tests/test_normalize.py trong image; thử tắt Redpanda có kiểm soát.
- dbt: test unique tổ hợp (trạm, chỉ số, thời điểm), freshness source, accepted_range; model incremental (hiện full rebuild mỗi lần).
- Lịch: dbt IoT + recon chưa đưa vào Dagster (chạy tay). Alert Grafana cho lệch đối chiếu / lỗi Kafka (hiện chỉ log `kafka lũy kế ... lỗi N`).
- Schema Registry cho `iot.stations.raw` chưa đăng ký; bảo trì Iceberg (compact file nhỏ do commit 60 s) chưa gắn.
- Kiểm chứng retention xóa thật sau 10 ngày; đối chiếu theo giờ khi trạm có số đo mới (hiện 1 giờ dữ liệu).
- Unit test/recon API -> bus (so số request 200 ở gateway với số bản tin Kafka).
- Không review bằng code-reviewer agent (ưu tiên tốc độ).

## Rủi ro
- Worker Connect tạm ngoài compose: reboot máy vẫn tự chạy (restart unless-stopped) nhưng dễ bị quên; tốn ~0,5 GB RAM.
- Redpanda dev-container từng crash -> cả bus CDC + IoT; poller chịu được (đếm lỗi, DB vẫn ghi) nhưng bản tin quá 30 s bị bỏ -> lỗ hổng Iceberg (recon sẽ báo).
- Iceberg nhận bản tin mỗi 30 s kể cả khi dữ liệu không đổi (~2 KB × 2.880/ngày/trạm) — chấp nhận ở quy mô 1 trạm; nhiều trạm cần chỉ gửi khi đổi hoặc compaction.
- `assert_recon_latest_ok` sẽ FAIL nếu lần recon iot mới nhất lệch -> chặn `dbt test` chung (cố ý).

## Câu hỏi mở
1. Cho phép restart `ioc-kafka-connect` để chuyển connector IoT về worker chính và gỡ worker tạm?
2. Có xóa hẳn container/thư mục stack cũ `~/camera_360/pipeline` không (đang giữ để rollback)?
3. Gửi Kafka mọi lần lấy (yêu cầu hiện tại) hay chỉ khi có số đo mới?
4. Múi giờ chuẩn cho mart: hiện lưu UTC (`gio_utc`) + hiển thị giờ VN (`gio_vn`, `thoi_diem_do_vn`).
