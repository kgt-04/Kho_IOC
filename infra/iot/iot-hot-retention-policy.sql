-- Lưu NÓNG trạm quan trắc (pha 10a): TimescaleDB chỉ giữ :days ngày số đo + bản gốc;
-- lưu LẠNH dài hạn ở Iceberg (iceberg.raw.iot__stations_raw -> dbt silver/dwh/mart_moi_truong).
-- Idempotent: chạy lại mỗi lần `docker compose --profile iot up` (service iot-db-policy).
--   psql -v days=10 -f iot-hot-retention-policy.sql
\set ON_ERROR_STOP on

SELECT remove_retention_policy('measurements', if_exists => true);
SELECT add_retention_policy('measurements', make_interval(days => :days));

SELECT remove_retention_policy('raw_responses', if_exists => true);
SELECT add_retention_policy('raw_responses', make_interval(days => :days));

-- Giữ continuous aggregate measurements_hourly lâu hơn số đo thô: cửa sổ làm mới PHẢI nằm trong vùng
-- còn dữ liệu thô (nếu refresh vùng chunk đã xóa, Timescale sẽ xóa luôn dòng tổng hợp tương ứng).
SELECT remove_continuous_aggregate_policy('measurements_hourly', if_exists => true);
SELECT add_continuous_aggregate_policy('measurements_hourly',
  start_offset => make_interval(days => greatest(:days - 1, 1)),
  end_offset => INTERVAL '1 hour', schedule_interval => INTERVAL '15 minutes');

SELECT proc_name, hypertable_name, config FROM timescaledb_information.jobs
WHERE proc_name IN ('policy_retention', 'policy_refresh_continuous_aggregate', 'policy_compression')
ORDER BY hypertable_name, proc_name;
