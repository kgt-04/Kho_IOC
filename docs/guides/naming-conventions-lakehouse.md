# Quy ước đặt tên & phiên bản — Lakehouse IOC Lào Cai

> Theo [ADR-001](../adr/adr-001-lakehouse-target-architecture.md). Áp dụng từ pha 02. Thay đổi quy ước phải cập nhật file này trước.

## 1. Lưu trữ S3 (SeaweedFS)

| Bucket | Nội dung | Quy tắc |
|---|---|---|
| `landing` | File gốc đúng như nhận được (CSV/XLSX/JSON…) | **Chỉ thêm, không sửa/xóa**. Đường dẫn: `landing/<nguồn>/<thực_thể>/ingest_date=YYYY-MM-DD/<sha256>_<tên file>`; file bị từ chối: `landing/_rejected/...` |
| `lakehouse` | Dữ liệu + metadata Iceberg | Chỉ Trino ghi. Warehouse: `s3://lakehouse/warehouse/<namespace>/<bảng>` |
| `backup` | Bản sao lưu/dump | Theo chính sách retention |

## 2. Catalog & namespace (Trino)

| Catalog Trino | Trỏ tới | Quyền |
|---|---|---|
| `iceberg` | Lakehouse (Iceberg, catalog JDBC trong Postgres `iceberg_catalog`) | `dbt` ghi; `bi` chỉ đọc `mart_*` |
| `src_ioc` | DB nguồn `ioc_laocai` **qua gateway** (role `dwh_reader`, chỉ đọc) | `dbt` chỉ đọc |

| Namespace (schema Iceberg) | Vai trò | Ví dụ bảng |
|---|---|---|
| `raw` | Nguyên dạng từ nguồn + cột kỹ thuật | `raw.public__report_form`, `raw.ext_demo__forms` |
| `silver` | Làm sạch, hợp nhất, canonical (staging) | `silver.stg_report_sheet` |
| `dwh` | Dim/fact dùng chung | `dwh.dim_bieu`, `dwh.fct_trang_thai_bieu` |
| `mart_<lĩnh_vực>` | Bảng phục vụ BI/GIS | `mart_tien_do_bieu.*`, `mart_tai_san_cong.*` |
| `dq` | Kết quả chất lượng dữ liệu | `dq.acl_mo_coi` |
| `gov` | Governance: nhật ký chạy, đối chiếu, hợp đồng, PII | `gov.run_log`, `gov.recon_result` |

## 3. Tên bảng & cột
- `snake_case`, không dấu. Bảng raw: `<schema_nguồn>__<bảng_nguồn>` (hai dấu gạch dưới), tên gốc viết thường.
- Tiền tố silver/dwh: `stg_`, `int_`, `dim_`, `fct_`; mart theo tên câu hỏi nghiệp vụ.
- **Cột kỹ thuật** (mọi bảng raw):

| Cột | Ý nghĩa |
|---|---|
| `_loaded_at` | Thời điểm nạp (UTC) |
| `_run_id` | Mã lần chạy (khớp `gov.run_log`) |
| `_op` | `snapshot` (batch) · `c`/`u`/`d` (CDC) |
| `_source_file`, `_row_number` | Chỉ nguồn file: file gốc và số dòng |

## 4. Người dùng hệ thống

| User | Dùng cho | Quyền |
|---|---|---|
| `dwh_reader` (Postgres nguồn) | Trino `src_ioc` | SELECT theo bảng/cột, read-only |
| `dbt` (Trino) | dbt, loader | Ghi `iceberg.*`, đọc `src_ioc` |
| `bi` (Trino) | Apache Superset | Chỉ đọc `iceberg.mart_*` |
| `admin` (Trino) | Quản trị | Toàn quyền |

## 5. Phiên bản ghim (≥ 2 tuần tuổi tại 01/12/2026)

| Thành phần | Phiên bản | Ngày phát hành | Ghi chú |
|---|---|---|---|
| Trino | `trinodb/trino:483` | 2026-07-18 | 484 mới ra 30/11 → chưa dùng |
| SeaweedFS | `chrislusf/seaweedfs:4.53` | 2026-11-08 | Thay MinIO (đã archive) |
| Gateway giả lập | `nginx:1.30.6-alpine` | 2026-11-13 | Prod: WSO2 của tổ chức |
| dbt-core | `1.12.7` | 2026-11-12 | |
| dbt-trino | `1.12.0` | 2026-11-13 | Yêu cầu dbt-core ≥ 1.12 |
| PostgreSQL (nguồn, metadata) | `postgres:18` | – | Giữ như hiện tại |
| Apache Superset | `apache/superset:6.1.0` (image `ioc-superset:6.1.0` thêm driver) | 2026-09-07 | Pha 13 (thay Metabase, ADR-003) |
| trino (sqlalchemy) / psycopg2-binary | `0.339.0` / `2.9.13` | 2026-08-20 / 2026-09-09 | Driver trong image Superset |
| Chart.js / Leaflet | `4.4.1` / `1.9.4` | 2023-12 / 2023-05 | Phóng sẵn ở `src/iot_station/pipeline/viewer/static/libs/` (không CDN) |
| apache-airflow / astronomer-cosmos | `3.4.0` / `1.16.0` | 2026-11-06 / 2026-11-03 | Pha 07b (thay Dagster) |
| apache-airflow-providers-openlineage / openlineage-integration-common | `2.21.0` / `1.55.0` | 2026-11-01 / 2026-10-29 | Pha 07b |
| Marquez / marquez-web (image) | `0.51.1` | 2025-03-27 | Pha 07b (bản mới nhất của dự án) |
| trino (Python) / boto3 | `0.340.0` / `1.44.5` | 2026-09-23 / 2026-11-17 | Loader, venv công cụ trong image Airflow |

Redpanda, Debezium, Iceberg sink: ghim ở pha 09 (xem báo cáo pha 09).
