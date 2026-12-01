-- Schema pipeline trạm quan trắc. Chạy tự động lần đầu khi container DB khởi tạo.
CREATE EXTENSION IF NOT EXISTS timescaledb;
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE stations (
  code               text PRIMARY KEY,
  name               text,
  station_type       text,
  status             text,
  environment_type   text,
  province_key       text,
  admin_unit_key     text,
  address            text,
  location_name      text,
  lat                double precision,
  lng                double precision,
  geom               geometry(Point, 4326),
  location_status    text,
  connection_status  text,
  last_received_at   timestamptz,
  latest_measured_at timestamptz,
  managing_unit      text,
  operating_unit     text,
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX stations_geom_idx ON stations USING gist (geom);

CREATE TABLE parameters (
  code   text PRIMARY KEY,
  name   text,
  "group" text,
  unit   text
);

-- Chống trùng bằng khóa (trạm, chỉ số, thời điểm đo): INSERT ... ON CONFLICT DO NOTHING
CREATE TABLE measurements (
  station_code text NOT NULL,
  param_code   text NOT NULL,
  measured_at  timestamptz NOT NULL,
  value        double precision,
  PRIMARY KEY (station_code, param_code, measured_at)
);
SELECT create_hypertable('measurements', 'measured_at', chunk_time_interval => INTERVAL '7 days');

-- Bản gốc: chỉ ghi khi dữ liệu mới (measured_at đổi), để chạy lại được
CREATE TABLE raw_responses (
  fetched_at   timestamptz NOT NULL DEFAULT now(),
  station_code text NOT NULL,
  body         jsonb NOT NULL
);
SELECT create_hypertable('raw_responses', 'fetched_at', chunk_time_interval => INTERVAL '7 days');
CREATE INDEX raw_responses_station_idx ON raw_responses (station_code, fetched_at DESC);

-- Lịch sử trạng thái kết nối: chỉ ghi khi connection_status hoặc last_received_at đổi
CREATE TABLE station_status (
  station_code      text NOT NULL,
  observed_at       timestamptz NOT NULL DEFAULT now(),
  connection_status text,
  last_received_at  timestamptz
);
SELECT create_hypertable('station_status', 'observed_at', chunk_time_interval => INTERVAL '30 days');

-- Nhịp tim của poller: một dòng duy nhất, dùng để cảnh báo poller chết
CREATE TABLE poller_heartbeat (
  id               int PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  last_attempt_at  timestamptz,
  last_success_at  timestamptz,
  last_error       text,
  cycles_ok        bigint NOT NULL DEFAULT 0,
  cycles_failed    bigint NOT NULL DEFAULT 0,
  stations_seen    int,
  last_cycle_ms    int
);
INSERT INTO poller_heartbeat (id) VALUES (1);

-- Giá trị mới nhất mỗi (trạm, chỉ số): poller upsert, tránh quét toàn hypertable ở mỗi lần viewer hỏi
CREATE TABLE latest_measurements (
  station_code text NOT NULL,
  param_code   text NOT NULL,
  measured_at  timestamptz NOT NULL,
  value        double precision,
  PRIMARY KEY (station_code, param_code)
);

CREATE VIEW v_latest_measurements AS
SELECT l.station_code, l.param_code, p.name AS param_name, p."group" AS param_group,
       p.unit, l.value, l.measured_at
FROM latest_measurements l
LEFT JOIN parameters p ON p.code = l.param_code;

-- Tổng hợp theo giờ (continuous aggregate)
CREATE MATERIALIZED VIEW measurements_hourly
WITH (timescaledb.continuous) AS
SELECT station_code, param_code,
       time_bucket('1 hour', measured_at) AS bucket,
       avg(value) AS avg_value, min(value) AS min_value, max(value) AS max_value, count(*) AS n
FROM measurements
GROUP BY station_code, param_code, time_bucket('1 hour', measured_at)
WITH NO DATA;
SELECT add_continuous_aggregate_policy('measurements_hourly',
  start_offset => INTERVAL '30 days', end_offset => INTERVAL '1 hour', schedule_interval => INTERVAL '15 minutes');

-- Nén số đo cũ và xóa bản gốc cũ để DB không phình vô hạn
ALTER TABLE measurements SET (timescaledb.compress,
  timescaledb.compress_segmentby = 'station_code,param_code', timescaledb.compress_orderby = 'measured_at DESC');
SELECT add_compression_policy('measurements', INTERVAL '30 days');
SELECT add_retention_policy('raw_responses', INTERVAL '90 days');
SELECT add_retention_policy('station_status', INTERVAL '365 days');
