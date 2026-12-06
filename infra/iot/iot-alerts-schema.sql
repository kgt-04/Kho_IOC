-- Cảnh báo IoT hiện trên trang HTML :8800 (pha 14). Idempotent: chạy lại mỗi lần `docker compose --profile iot up` (service iot-db-policy).
--   psql -v wpw=<mật khẩu role alert_writer> -f iot-alerts-schema.sql
-- Thời điểm lưu UTC (timestamptz); giao diện đổi sang giờ Việt Nam. Không đụng dữ liệu cũ (chỉ CREATE ... IF NOT EXISTS).
\set ON_ERROR_STOP on

-- Nhật ký sự kiện: mỗi lần chuyển trạng thái FIRING / RESOLVED của (luật, trạm/chỉ số). Chỉ thêm, không sửa.
CREATE TABLE IF NOT EXISTS alert_events (
  id           bigserial PRIMARY KEY,
  event_at     timestamptz NOT NULL,
  status       text NOT NULL CHECK (status IN ('FIRING', 'RESOLVED')),
  rule_key     text NOT NULL,
  title        text NOT NULL,
  severity     text NOT NULL CHECK (severity IN ('critical', 'warning')),
  station_code text NOT NULL,      -- mã trạm; luật hệ thống (poller-down) dùng 'poller'
  value        double precision,
  threshold    double precision,
  description  text
);
CREATE INDEX IF NOT EXISTS alert_events_event_at_idx ON alert_events (event_at DESC);

-- Trạng thái HIỆN TẠI: chỉ các cảnh báo đang FIRING (RESOLVED thì xóa dòng; lịch sử nằm ở alert_events).
CREATE TABLE IF NOT EXISTS alert_state (
  rule_key     text NOT NULL,
  station_code text NOT NULL,
  title        text NOT NULL,
  severity     text NOT NULL CHECK (severity IN ('critical', 'warning')),
  value        double precision,
  threshold    double precision,
  description  text,
  firing_since timestamptz NOT NULL,
  updated_at   timestamptz NOT NULL,
  PRIMARY KEY (rule_key, station_code)
);

-- Role ghi riêng cho DAG (reader chỉ đọc; không dùng superuser). Mật khẩu từ biến psql :wpw
SELECT format('CREATE ROLE alert_writer LOGIN PASSWORD %L NOSUPERUSER NOCREATEDB NOCREATEROLE', :'wpw')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'alert_writer') \gexec
SELECT format('ALTER ROLE alert_writer PASSWORD %L', :'wpw') \gexec
ALTER ROLE alert_writer SET statement_timeout = '15s';
SELECT format('GRANT CONNECT ON DATABASE %I TO alert_writer', current_database()) \gexec
GRANT USAGE ON SCHEMA public TO alert_writer;
GRANT SELECT, INSERT ON alert_events TO alert_writer;
GRANT USAGE ON SEQUENCE alert_events_id_seq TO alert_writer;
GRANT SELECT, INSERT, UPDATE, DELETE ON alert_state TO alert_writer;
GRANT SELECT ON alert_events, alert_state TO reader;
