# 02. raw → silver → dwh → mart

Nối bằng Airflow Asset, không có lịch riêng:

```
ingest_raw_* (đủ mọi nhóm phát Asset) ──▶ core_silver_dwh ──▶ mart_* (7 DAG)
```

## `core_silver_dwh`

1. `kiem_tra_doi_chieu`: mọi kết quả `gov.recon_result` mới nhất phải đạt, nếu không **chặn** (test `assert_recon_latest_ok`).
2. silver (làm sạch, hợp nhất) → dwh (`dim_*`, `fct_*`).
3. `kiem_tra_pii`: không cột cá nhân nào lọt vào silver/dwh.
4. `cong_bo_core`: phát Asset cho các mart.

Chỉ chạy khi **mọi** `ingest_raw_*` đã xong, nên một nhóm nạp lỗi hoặc chưa chạy sẽ giữ cả tầng này.

## `mart_*`

| DAG | Nội dung |
|---|---|
| `mart_chat_luong_du_lieu` | 5 mart + 6 bảng `dq` (ghi thẳng, không qua WAP) |
| `mart_tien_do_bieu` | tiến độ biểu |
| `mart_dieu_hanh` | điều hành, nhiệm vụ, đề án |
| `mart_chi_tieu` | chỉ tiêu (kể cả tỉnh ủy) |
| `mart_hoat_dong` | hoạt động, người dùng theo nhóm |
| `mart_moi_truong` | trạm quan trắc (cần IoT) |
| `mart_tai_san_cong` | tài sản công |

`mart_dia_ban` không có DAG riêng: dựng bởi `dong_bo_analytics` ([04](04-dong-bo-analytics.md)).

**Write–Audit–Publish:** `ghi_va_kiem_tra` (dbt ghi vào `audit_<schema>`, nằm ở `warehouse/tmp/`, và chạy test) → `cong_bo_mart` (chỉ khi test đạt mới `publish_marts` vào bảng `mart_*` ở `warehouse/mart/` mà Superset đọc). Test lỗi thì dashboard giữ bản cũ.

## Cấu trúc dbt (`src/dbt_lakehouse/models`)

`raw/` (generated + `cdc/`) · `silver/` (kể cả `crawl/`) · `dwh/` · `dq/` · `mart/<lĩnh vực>/`. Model gắn tag `crawl` bị loại khỏi `core_silver_dwh` và mart đêm.

## Bảo trì

`iceberg_maintenance`, 03:30 hằng ngày: `optimize`, `expire_snapshots` (giữ `ICEBERG_RETENTION`, mặc định 3 ngày; ngưỡng tối thiểu của Trino đã hạ từ 7d xuống 3d trong `infra/trino/etc/catalog/iceberg.properties`, nên mất time travel quá 3 ngày), `remove_orphan_files`, rồi `gov_compact` dựng lại bảng nhật ký `gov` khi quá 300 snapshot. Bỏ qua thì file nhỏ và snapshot tăng làm truy vấn chậm dần.

## Kiểm tra

| Câu hỏi | Cách xem |
|---|---|
| Mart không đổi dù pipeline xong | task `ghi_va_kiem_tra` của DAG mart tương ứng (test lỗi → WAP giữ bản cũ) |
| `core_silver_dwh` không chạy | nhóm `ingest_raw_*` nào chưa `success` (Airflow, lưới DAG) |
| Chạy tay một tầng | `docker exec ioc-airflow sh -c 'cd /opt/dbt && /opt/venv/bin/dbt build --select <model> --profiles-dir /opt/dbt'` |
