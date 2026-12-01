-- Bảng metadata cho Iceberg JDBC catalog (Trino KHÔNG tự tạo). Chạy trên DB iceberg_catalog, idempotent.
--   docker exec -i ioc-dwh-pg psql -U dwh -d iceberg_catalog -f - < infra/postgres/iceberg-jdbc-catalog-schema.sql
-- Schema V1 của Iceberg (có cột iceberg_type) để catalog không phải tự nâng cấp.
CREATE TABLE IF NOT EXISTS iceberg_namespace_properties (
    catalog_name   VARCHAR(255) NOT NULL,
    namespace      VARCHAR(255) NOT NULL,
    property_key   VARCHAR(255),
    property_value VARCHAR(1000),
    PRIMARY KEY (catalog_name, namespace, property_key)
);

CREATE TABLE IF NOT EXISTS iceberg_tables (
    catalog_name               VARCHAR(255) NOT NULL,
    table_namespace            VARCHAR(255) NOT NULL,
    table_name                 VARCHAR(255) NOT NULL,
    metadata_location          VARCHAR(1000),
    previous_metadata_location VARCHAR(1000),
    iceberg_type               VARCHAR(5),
    PRIMARY KEY (catalog_name, table_namespace, table_name)
);

ALTER TABLE iceberg_namespace_properties OWNER TO iceberg_catalog;
ALTER TABLE iceberg_tables OWNER TO iceberg_catalog;
