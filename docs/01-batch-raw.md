# 01. Batch DB nguồn → raw

Nguồn: DB `ioc_laocai` (Postgres, chỉ đọc), Trino đọc qua catalog `src_ioc` (qua gateway `gateway:5432`, user `dwh_reader` có quyền theo bảng/cột). Đích: `iceberg.raw`.

## DAG

`ingest_raw_<nhóm>`, sinh tự động từ manifest dbt bằng `src/airflow/dags/lakehouse_dag_groups.py`. Lịch `0 2 * * *` (biến `LAKEHOUSE_CRON`), máy tắt lúc 02:00 thì chạy bù khi bật lại.

Quy tắc nhóm: model `raw_<schema>__<bảng>` thuộc DAG `ingest_raw_<schema>`; riêng `raw_bieu_so_lieu__<kho>` (biểu phẳng) gộp vào `ingest_raw_bieu_phang`. Hiện 594 model raw, 51 DAG. Nhóm gồm: `public`, `tinh_uy`, `ioc_stc_bieu`, `ioc_dean_xhcn`, `ioc_dieu_hanh`, `khcnbc`, `phuonglaocai`, `snnmt`, `syt`, `skhcn`, `xatranyen`, `kho_ioc`, `nq57`, `bao_cao_tm`, `cap_tren`, các `*ct` (stcct, sytct, ...), các `*bc` (thuebc, ...), `cdc_ioc`.

Mỗi DAG: `kiem_tra_nguon` → các model raw (Cosmos, 1 task/model) → `cong_bo_raw` (phát Asset).

- **`kiem_tra_nguon`:** mọi bảng nguồn thấy được; số dòng không tụt quá `SOURCE_MAX_DROP_PCT` (20%) so với lần đối chiếu trước. Tụt có chủ đích: chạy tay với tham số `cho_phep_tut_so_dong=true`. Tên schema lấy từ manifest (schema thật `kho-ioc`, không phải `kho_ioc`).
- Nhóm `cdc_ioc` đọc changelog Iceberg, không có bước kiểm nguồn (xem [03-cdc](03-cdc.md)).
- Một nhóm lỗi không chặn nhóm khác.

## Cách nạp một bảng (`scripts/tools/lakehouse-raw-load-modes.json`)

| Kiểu | Bảng | Mỗi lần chạy |
|---|---|---|
| `full` (mặc định) | hầu hết | `CREATE OR REPLACE` cả bảng |
| `incremental_watermark` | `public.report_version` | merge dòng có mốc thời gian khác đích; xóa khóa không còn ở nguồn |
| `append` | `audit_record`, `report_cell_change` | thêm dòng có mốc mới (lùi 3 ngày) |

Mỗi model: `select_except(source(...), [cột loại])` + post-hook `reconcile`. Cột loại là cột cá nhân/nhạy cảm.

## Đối chiếu

Post-hook ghi `iceberg.gov.recon_result`: bảng `full` so số dòng, checksum, 50 dòng mẫu; bảng tăng dần so số dòng và max mốc. `FAIL` chỉ ghi vào bảng đó, không làm đỏ DAG raw. Cổng chặn là task `kiem_tra_doi_chieu` đầu `core_silver_dwh`.

Giới hạn: bảng watermark sửa dòng mà không đổi mốc thì không được nạp; chỉ checksum toàn bảng (`recon_mode: full`) hằng tuần phát hiện.

## Tham số

| Mục | Giá trị |
|---|---|
| Pool | `dbt_heavy` = **2 slot** (giới hạn RAM). 51 DAG chạy tuần tự, lần đầu mất vài giờ |
| Thử lại | 2 lần, cách 30 giây; hết lượt thì log `PIPELINE LỖI` và POST `ALERT_WEBHOOK_URL` nếu có |
| Mỗi DAG | tối đa 1 run đồng thời |

## Chạy và kiểm tra

```
airflow dags trigger ingest_raw_<nhóm>            # trong container ioc-airflow
airflow dags list-runs ingest_raw_<nhóm>
```
Đối chiếu: `select * from iceberg.gov.recon_result order by checked_at desc` (Trino). Kiểm phủ model ↔ DAG: `scripts/tools/check-dag-coverage.py`.
