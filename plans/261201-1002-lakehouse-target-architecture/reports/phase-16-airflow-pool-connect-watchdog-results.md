# Pha 16: pool dbt_heavy + connect_watchdog (02/12/2026)

## Vấn đề
1. `parallelism=2` toàn cục: khi `lakehouse_daily` chạy (~22-31 phút) mọi DAG khác bị xếp hàng. Số đo trước sửa (iot_alerts, lịch 5 phút): run 02:00 chờ 1082 s, run 02:10 chờ 494 s.
2. Task Kafka Connect FAILED khi dwh-postgres khởi động lại, không tự phục hồi (3 lần).

## Thay đổi
- `docker-compose.yml` (service airflow): `PARALLELISM` 2 -> 6; thêm `CONNECT_URL`; mount `src/airflow/entrypoint.sh` vào `/entrypoint.sh` (entrypoint nằm trong image, mount để khỏi dựng lại image).
- `src/airflow/entrypoint.sh`: `airflow pools set dbt_heavy 2 "..."` sau `db migrate` (idempotent).
- `ioc_lakehouse_common.py`: `OPERATOR_ARGS["pool"]="dbt_heavy"`. Áp cho DbtDag (Cosmos chuyển operator_args vào mọi task, gồm test), `ingest_files_*` (dbt_build_downstream), `iceberg_maintenance`. Loader/sensor/DAG nhẹ dùng default_pool.
- `connect_watchdog.py` + `connect_watchdog_logic.py` (logic thuần, test được): 5 phút, default_pool, max_active_runs=1, retries 1. GET `kafka-connect:8083/connectors?expand=status`; task FAILED -> POST `/connectors/<n>/tasks/<id>/restart`; connector FAILED -> `/restart?includeTasks=true&onlyFailed=true`. Tối đa `CONNECT_WATCHDOG_MAX_RESTARTS` (3) lần liên tiếp rồi dừng restart, giữ FIRING. Ghi `alert_events`/`alert_state` bằng role alert_writer (rule `connect-task-failed`, critical, station_code = `<connector>/task-<id>`, mô tả có dòng đầu trace), chống lặp, RESOLVED khi hết lỗi, webhook phụ qua `notify`. State ở Variable `connect_watchdog_state`. Ghi DB lỗi -> raise trước khi restart/đổi state. Không đụng RUNNING/PAUSED.
- `iot_alerts.py`: sửa `DELETE FROM alert_state` chỉ xóa dòng của 8 luật IoT (bảng dùng chung; nếu không sẽ xóa nhầm cảnh báo connect mỗi 5 phút).
- `src/airflow/tests/test_connect_watchdog_logic.py`: 5 test đạt (RUNNING/PAUSED không đụng; FAILED->restart->RESOLVED; dừng sau 3 lần mà không báo lặp; connector FAILED; restart lỗi vẫn tính lần).
- Tài liệu: data-flow-guide.md, data-flow/03-*.md, ADR-002, README, plan.md.

## Kiểm chứng
Run bù `scheduled__2026-12-01T19:00` kết thúc `success` (01:46-02:17 UTC) mới recreate ioc-airflow (`up -d --no-deps airflow`). compose `config --quiet` OK (không profile, lakehouse, tất cả profile).
- Pool: sau recreate `dbt_heavy`=2 slot, PARALLELISM=6. Chạy tay lakehouse_daily (02:19-02:45 UTC, success, 26 phút, nhanh hơn lần trước 31 phút bù): lấy mẫu 93 lần/10 s số task running trong pool: 2 (83 lần), 1 (9), 0 (1); KHÔNG lần nào > 2.
- Không bỏ đói: trong lúc run, các run iot_alerts và connect_watchdog theo lịch (02:30...02:50) bắt đầu sau 0,7-1,2 s (trước sửa: 494-1082 s).
- Watchdog trên connector thử `wd-test-sink` (sink Iceberg tạo tạm, catalog trỏ container `wd-test-pg` đang dừng; topic `wd.test`): task FAILED ("Failed to connect jdbc...") -> watchdog restart 1/3 (vẫn lỗi), `/api/alerts` hiện FIRING critical `connect-task-failed` (`wd-test-sink/task-0`, value 1, threshold 3) -> bật `wd-test-pg` -> restart 2/3 -> task RUNNING -> lần sau RESOLVED; `history` có FIRING 02:22:36 và RESOLVED 02:24:47, `firing` rỗng. Lần chạy khi connector khỏe: không sự kiện.
- Dọn: xóa connector, container `wd-test-pg`, topic `wd.test`, `control-wd-test`; còn 3 connector gốc. Hai dòng lịch sử `alert_events` của lần thử còn lại (bảng chỉ thêm, theo thiết kế).
- RAM ioc-airflow (giới hạn 1536m): đỉnh 1,353 GiB khi run đầy (2 dbt + task nhẹ), trước đó 1,22 GiB khi parallelism=2; nghỉ ~1,0 GiB.

## Còn lại / hạn chế
- Chưa thử đúng kịch bản dwh-postgres restart (cấm). Chưa chạy thật tình huống vượt 3 lần ở Connect (đã có unit test).
- Lúc `iot_alerts` chạy khi đang có cảnh báo connect FIRING chưa quan sát trực tiếp (SQL đã giới hạn theo rule_key; vòng thử rơi vào khoảng giữa hai run).
- Cảnh báo FIRING sinh ngay lần phát hiện đầu (trước khi biết restart có hiệu quả): lỗi thoáng qua vẫn tạo cặp FIRING/RESOLVED.
- Connect không trả lời: task `watch` đỏ (retries 1), không báo cảnh báo riêng.

## Câu hỏi mở
- Số lần restart tối đa 3 và việc báo ngay lần đầu có phù hợp, hay chỉ báo sau lần restart thất bại thứ 1?
- Có muốn cảnh báo riêng khi chính Kafka Connect không phản hồi?
