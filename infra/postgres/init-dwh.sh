#!/usr/bin/env bash
# ==============================================================================
# Khởi tạo DWH lần đầu (chạy tự động bởi docker-entrypoint-initdb.d, chỉ 1 lần).
#  - schema: raw / silver / gold  (+ src_* tạo bởi macro import_foreign_schemas)
#  - foreign server `ioc_src` trỏ về CSDL nguồn bằng role CHỈ ĐỌC dwh_reader
#  - role bi_reader: chỉ SELECT trên schema gold
# Mật khẩu lấy từ biến môi trường, không hard-code.
# ==============================================================================
set -euo pipefail

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v bi_pw="$DWH_BI_PASSWORD" -v src_pw="$DWH_SRC_READER_PASSWORD" \
  -v mb_pw="$DWH_METABASE_PASSWORD" -v ic_pw="$ICEBERG_CATALOG_PASSWORD" -v af_pw="$AIRFLOW_PG_PASSWORD" -v mq_pw="$MARQUEZ_PG_PASSWORD" -v ss_pw="$SUPERSET_PG_PASSWORD" <<'SQL'
CREATE EXTENSION IF NOT EXISTS postgres_fdw;

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;

-- Nguồn: service `postgres` trong cùng compose network (cổng nội bộ 5432)
CREATE SERVER IF NOT EXISTS ioc_src
  FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host 'postgres', port '5432', dbname 'ioc_laocai', fetch_size '10000');

CREATE USER MAPPING IF NOT EXISTS FOR CURRENT_USER
  SERVER ioc_src OPTIONS (user 'dwh_reader', password :'src_pw');

-- BI: chỉ đọc gold
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bi_reader') THEN
    CREATE ROLE bi_reader LOGIN;
  END IF;
END $$;
ALTER ROLE bi_reader PASSWORD :'bi_pw';
GRANT CONNECT ON DATABASE ioc_dwh TO bi_reader;
GRANT USAGE ON SCHEMA gold TO bi_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA gold GRANT SELECT ON TABLES TO bi_reader;
REVOKE ALL ON SCHEMA raw, silver FROM PUBLIC;

-- Metabase: DB metadata riêng (không lẫn dữ liệu phân tích)
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='metabase') THEN CREATE ROLE metabase LOGIN; END IF; END $$;
ALTER ROLE metabase PASSWORD :'mb_pw';
SELECT 'CREATE DATABASE metabase OWNER metabase' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname='metabase')\gexec

-- Lakehouse: catalog Iceberg (JDBC) cho Trino
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='iceberg_catalog') THEN CREATE ROLE iceberg_catalog LOGIN; END IF; END $$;
ALTER ROLE iceberg_catalog PASSWORD :'ic_pw';
SELECT 'CREATE DATABASE iceberg_catalog OWNER iceberg_catalog' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname='iceberg_catalog')\gexec

-- Airflow (pha 07b, thay Dagster 01/12/2026): metadata điều phối
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='airflow') THEN CREATE ROLE airflow LOGIN; END IF; END $$;
ALTER ROLE airflow PASSWORD :'af_pw';
SELECT 'CREATE DATABASE airflow OWNER airflow' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname='airflow')\gexec

-- Marquez (profile lineage): backend OpenLineage
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='marquez') THEN CREATE ROLE marquez LOGIN; END IF; END $$;
ALTER ROLE marquez PASSWORD :'mq_pw';
SELECT 'CREATE DATABASE marquez OWNER marquez' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname='marquez')\gexec

-- Superset (pha 13, thay Metabase 01/12/2026): metadata BI
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='superset') THEN CREATE ROLE superset LOGIN; END IF; END $$;
ALTER ROLE superset PASSWORD :'ss_pw';
SELECT 'CREATE DATABASE superset OWNER superset' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname='superset')\gexec
SQL

# Bảng metadata Iceberg JDBC catalog (Trino không tự tạo) — file mount ở /docker-entrypoint-initdb.d nếu có
if [ -f /lakehouse/iceberg-jdbc-catalog-schema.sql ]; then
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname iceberg_catalog -f /lakehouse/iceberg-jdbc-catalog-schema.sql
fi
