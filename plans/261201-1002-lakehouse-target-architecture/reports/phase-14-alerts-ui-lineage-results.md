# Pha 14 — Cảnh báo IoT hiện trên trang HTML + lineage đầy đủ (01/12/2026)

## Việc 1 — Cảnh báo thật trên trang HTML IoT (:8800)

**Đã làm**
- `infra/iot/iot-alerts-schema.sql` (idempotent, chạy qua service `iot-db-policy`): bảng `alert_events` (sự kiện FIRING/RESOLVED: mã luật, trạm/chỉ số, giá trị, ngưỡng, mức độ, UTC), `alert_state` (đang FIRING), role ghi riêng `alert_writer` (INSERT/UPDATE hai bảng), `reader` được SELECT. Không đụng dữ liệu cũ. Biến `.env`/`.env.example`: `IOT_ALERT_WRITER_PASSWORD`.
- DAG `iot_alerts`: `persist()` ghi DB trước, rồi log/webhook (kênh phụ), rồi Variable. Ghi DB lỗi → task đỏ, lần sau tính lại (không mất sự kiện). Chống lặp/khôi phục giữ nguyên.
- Viewer: `GET /api/alerts?hours=&severity=&limit=`; `static/alerts.js` (66 dòng, không CDN): banner, chỉ báo `#alert-badge`, `#alerts-firing`, bảng lịch sử `#alerts-history` (lọc giờ/mức độ), vòng nét đứt quanh trạm trên bản đồ, polling 30 s, giờ VN.

**Kiểm chứng thật (UTC)**: dừng `ioc-iot-poller` 10:10:47 → 10:16:36 `alert_events` id 1 FIRING `poller-down` (353,5 s > 300) → `/api/alerts` `counts={firing:2,critical:2}` (+ `station-lost` Trấn Yên, cảnh báo thật có từ 09:42:51) → bật lại 10:16:55 → 10:17:44 id 2 RESOLVED; lịch sử có cả 2 sự kiện; `alert_state` còn 1 dòng. HTML (curl) có `#alert-banner, #alert-badge, #alerts-firing, #alert-hours, #alert-sev, #alerts-history`; `alerts.js` HTTP 200. Poller đã bật lại, bình thường. **Chưa kiểm bằng trình duyệt thật** (không chụp màn hình): cấu trúc DOM kiểm qua HTML tĩnh + mã JS; lớp CSS `bad/warn/ok`, `sev-critical`, `st-FIRING`.
Lưu ý: sự kiện FIRING của `station-lost` (trước pha này) không có trong lịch sử vì chỉ có trong Variable cũ; bảng `alert_state` có dòng đó.

## Việc 2 — Lineage đầy đủ

- `src/data_loader/lineage_events.py` (stdlib, HTTP, `OPENLINEAGE_URL`, lỗi chỉ log) + `load_files.py` bọc từng thực thể: START → COMPLETE/FAIL (facet `ioc_loader`: status, sha256, rowCount, contract, reason; input `s3://landing/<key>`, output `iceberg.raw.ext_<nguồn>__<thực thể>`). Thử thật: loaded (COMPLETE), duplicate (COMPLETE), rejected (FAILED) bằng nguồn thử `lineagetest` (đã dọn: bảng, đối tượng landing, ingest_log/recon_result, job/dataset Marquez).
- `scripts/tools/emit-static-lineage.py` + DAG `lineage_registry` (02:30 hằng ngày, chạy tay): 15 job (poller→TimescaleDB, poller→Kafka, sink IoT, Debezium ×4, sink CDC ×4, dbt merge cdc_state ×4), đọc `infra/cdc/connectors/*.json`. DAG chạy `success` (tay 10:32 UTC; theo lịch 02:30 VN cũng `success`).
- Compose: loader/airflow có `OPENLINEAGE_URL`; airflow mount connectors + script, `IOT_ALERTS_WRITE_URL`, `IOT_DB_NAME`. `config --quiet` hợp lệ mọi profile.

**Số liệu Marquez** (API, 10:32 UTC): 213 job ns `ioc-lakehouse`, 271 dataset Trino; kafka 5, s3 landing 3, postgres iot 2, cdc 4, partner API 1.
- Chuỗi file: `s3://landing/demo/forms/…_forms.csv → loader.demo.forms → raw.ext_demo__forms → ingest_files_demo.dbt_build_downstream → mart_tien_do_bieu.so_lieu_da_duyet / dwh.dim_bieu` — đồ thị 131 node / 212 cạnh.
- Chuỗi IoT: `https://iot.ccam.io.vn/v1/open/stations → iot-poller.api_to_kafka → topic iot.stations.raw → kafka-connect.iceberg-sink-iot-stations-raw → raw.iot__stations_raw → stg_iot_measurements → fct_iot_measurements → mart_moi_truong.gia_tri_moi_nhat|theo_gio` — 18 node / 17 cạnh; nhánh nóng `→ iot-poller.api_to_timescaledb → postgres://iot-db:5432 stations.public.measurements`.
- Chuỗi CDC: `postgres://cdc-sandbox:5432 ioc_cdc_sandbox.public.report_form → debezium job → topic raw.cdc_public__report_form → sink → iceberg.raw.cdc_public__report_form → dbt.cdc_state_merge.report_form → iceberg.raw.cdc_state_public__report_form` — 7 node / 6 cạnh.
- Mở đồ thị: http://127.0.0.1:3010 → namespace `ioc-lakehouse` → Datasets → bấm dataset (hướng dẫn ở data-flow guide mục 3).

## RAM
Khả dụng 2,0–3,1 GB suốt pha; không phải dừng `ioc-marquez-web`. Container mới: không có (viewer/loader tạo lại image nhỏ). Airflow ~0,98/1,5 GB, Trino 1,44/1,5 GB.

## Việc ngoài danh sách (cần lưu ý)
- Phát hiện 2 task Kafka Connect `FAILED` (`iceberg-sink-iot-stations-raw` từ 09:09 UTC, `iceberg-sink-raw-cdc` 10:19 UTC); đã `POST …/tasks/0/restart` (204), lag về 0, không mất dữ liệu. Connector không tự phục hồi.
- Thao tác CDC thật ở **sandbox** (không phải DB nguồn): insert/update/delete 1 biểu tạm `DEMO-DOC-01` (đã xóa; `cdc_state_public__report_form`=270 như cũ) và chạy `dbt run tag:cdc` (MERGE). Chạy loader lại nguồn `demo` (3 duplicate) và `dbt test` (PASS).
- Viết lại `docs/guides/data-flow-guide.md` thành mục lục + 4 file ở `docs/guides/data-flow/` (01 cơ chế, 02 bốn luồng, 03 tầng/điều phối/gov/UI, 04 chín ví dụ); sơ đồ `luong-du-lieu-v1` (.dot/.svg/.png) có nhãn giao thức:cổng. Cập nhật README, system-architecture (đánh dấu LỊCH SỬ mục 1–7, nhãn `[cũ]` cho Metabase/DBeaver trong Mermaid), ADR-002/003, plan.md, phase-10.

## Ví dụ trong doc đã chạy lại lệnh tự kiểm chứng thành công (10:3x UTC)
1 (mart 9316), 2 (0,3509 giờ), 3 (PL08 hai kho), 4 (ingest_log 32/36/4), 5 (`/api/alerts`, `/api/stations`, `/api/series`, HTML, offset Kafka/Iceberg), 6 (CDC 3 sự kiện + state 270), 7 (permission denied + test PASS), 9 (recon FAIL 04:09:31, run alert_drill, run_log). Ví dụ 8 (một ngày) chỉ kiểm bằng `airflow dags list-runs`/`tasks list`; thời lượng bảo trì 03:30 **chưa kiểm chứng**.

## Vấn đề còn lại / hoãn
- Chưa chụp giao diện bằng trình duyệt (chỉ curl); chưa test tải 100 cảnh báo.
- Run theo lịch 02:00 `lakehouse_daily` `failed` ở `raw_xatranyen__report_sheet_run` (chưa điều tra; run tay `success`).
- Lineage nhánh pass-through biểu phẳng không có dataset nguồn Postgres; chưa gắn parent-run Airflow ↔ loader.
- Không có chart Superset cho `so_lieu_da_duyet`; bucket `lock-test` còn sót; webhook trống.
- Chưa tự động cảnh báo connector `FAILED`.
