# 10. Từ điển dữ liệu

Kết quả sinh tự động ở `docs/tu-dien-du-lieu/` (xem `README.md` trong thư mục đó): `tong-quan.md`, một file `.md` mỗi tầng và `tu-dien-du-lieu.xlsx`.

## Cách sinh

Cần `src/dbt_lakehouse/target/manifest.json` (thư mục `target/` bị gitignore, máy mới chưa có): chạy `docker exec ioc-airflow sh -c "cd /opt/dbt && /opt/venv/bin/dbt parse --profiles-dir /opt/dbt"` trước. Script chạy trong container Airflow, chỉ đọc file (không chạy dbt; chỉ bước xuất cột raw ở mục dưới gọi Trino):

```powershell
docker cp scripts\tools\gen-tu-dien-du-lieu.py ioc-airflow:/tmp/
docker cp infra\openmetadata\catalog-descriptions.yaml ioc-airflow:/tmp/
docker exec ioc-airflow /opt/venv/bin/python /tmp/gen-tu-dien-du-lieu.py --out /tmp/td_out
foreach($f in 'tong-quan.md','raw.md','silver.md','dwh.md','mart.md','dq.md','tu-dien-du-lieu.xlsx'){ docker cp "ioc-airflow:/tmp/td_out/$f" "docs\tu-dien-du-lieu\$f" }
```

Chạy thẳng trên máy chủ cũng được nếu có Python với `pyyaml` và `openpyxl`: `python scripts/tools/gen-tu-dien-du-lieu.py` (ghi vào `docs/tu-dien-du-lieu/`). Lệnh in tỷ lệ cột có mô tả theo tầng và 30 bảng silver/dwh/mart thiếu mô tả nhiều nhất.

## Cột và mô tả của tầng raw (tùy chọn, nên làm)

`catalog.json` chỉ phủ một phần bảng raw. Để có đủ cột (Trino) và mô tả lấy từ chú thích (COMMENT) của DB nguồn:

```powershell
$sql = "select n.nspname, c.relname, a.attname, format_type(a.atttypid,a.atttypmod), replace(replace(coalesce(col_description(c.oid,a.attnum),''), E'\t',' '), E'\n',' ') from pg_class c join pg_namespace n on n.oid=c.relnamespace join pg_attribute a on a.attrelid=c.oid and a.attnum>0 and not a.attisdropped where c.relkind in ('r','p') and n.nspname not in ('pg_catalog','information_schema','pg_toast') union all select n.nspname, c.relname, '', '', replace(replace(obj_description(c.oid),E'\t',' '),E'\n',' ') from pg_class c join pg_namespace n on n.oid=c.relnamespace where c.relkind in ('r','p') and obj_description(c.oid) is not null and n.nspname not in ('pg_catalog','information_schema','pg_toast')"
$out = docker exec ioc-laocai-pg18 psql -U postgres -d ioc_laocai -At -F "`t" -c $sql
[IO.File]::WriteAllLines("$env:TEMP\raw-comments.tsv", $out, (New-Object Text.UTF8Encoding $false))
docker cp "$env:TEMP\raw-comments.tsv" ioc-airflow:/tmp/raw-comments.tsv
docker cp scripts\tools\xuat-cot-raw-tu-dien.py ioc-airflow:/tmp/
docker exec -e PYTHONPATH=/opt/loader -e DATA_DIR=/data ioc-airflow /opt/venv/bin/python /tmp/xuat-cot-raw-tu-dien.py --comments /tmp/raw-comments.tsv --out /tmp/raw-extra.json
```

Rồi chạy lệnh sinh ở trên: script tự nhận `/tmp/raw-extra.json` (hoặc truyền `--raw-extra`). Kết quả lần gần nhất: 596 bảng raw đều có danh sách cột (9.597 cột), 95% bảng và 13% cột có mô tả (DB nguồn chỉ chú thích 1.277 cột raw).

## Nguồn dữ liệu

| Thông tin | Lấy từ |
|---|---|
| Danh sách bảng, tầng, nguồn trực tiếp (bảng cha), test dbt | `src/dbt_lakehouse/target/manifest.json` |
| Cột và kiểu | tầng raw: Trino qua `xuat-cot-raw-tu-dien.py`; các tầng khác: `catalog.json` cùng thư mục (do `dbt docs generate`), cộng cột khai báo trong yml và cột có mô tả trong `catalog-descriptions.yaml` |
| Mô tả bảng | `description:` trong yml dbt; trống thì lấy `tables:` của `infra/openmetadata/catalog-descriptions.yaml` |
| Mô tả cột | `description:` của cột trong yml dbt; trống thì lấy `columns:` của `catalog-descriptions.yaml` |
| Cờ cá nhân | `SENSITIVE`/`APPROVED` của `src/data_loader/giam_sat_san_pham.py` (cùng định nghĩa với DAG `giam_sat_chat_luong`); sổ `seeds/gov/pii_register.csv` (cột đã loại) ghi riêng ở `tong-quan.md` |

Tầng: schema `raw`, `silver`, `dwh`, `dq` giữ nguyên; mọi schema `mart_*` gộp thành `mart`.

## Quy ước

- Một mô tả chỉ viết ở một chỗ: `catalog-descriptions.yaml` (cũng dùng cho OpenMetadata, chạy `om-enrich-catalog.py` để đẩy lên OM) hoặc yml dbt. Yml dbt thắng khi trùng.
- Khóa trong `catalog-descriptions.yaml`: `<schema>.<bảng>` (bảng là `alias`, không phải tên model), ví dụ `dwh.dim_bieu`.
- Cờ `NGHI CÁ NHÂN` là tên cột khớp mẫu cá nhân mà chưa được duyệt; sửa bằng cách bỏ cột ở silver hoặc thêm vào `APPROVED` kèm lý do. `ĐÃ DUYỆT` là cột đã có lý do trong `APPROVED`.
- Cột "Nguồn mô tả": `dbt`, `om` (từ `catalog-descriptions.yaml`) hoặc trống (thiếu).

## Bổ sung mô tả

1. Mở `tong-quan.md` hoặc sheet `Độ phủ mô tả`, lấy bảng thiếu nhiều nhất.
2. Thêm mô tả cột vào mục `columns:` của `infra/openmetadata/catalog-descriptions.yaml` (hoặc `description:` của cột trong yml dbt của model).
3. Sinh lại từ điển (lệnh ở trên); tỷ lệ phủ tăng ở `tong-quan.md`.
4. Muốn OpenMetadata có cùng mô tả: `python3 scripts/tools/om-enrich-catalog.py` (chỉ ghi vào chỗ còn trống).

## Giới hạn đã biết

- **Raw chỉ biết cột của các bảng có trong `catalog.json`.** Phần còn lại (bảng raw sinh tự động từ DB nguồn) cần `dbt docs generate`, lệnh này truy vấn Trino nên nặng RAM; chạy lúc rảnh, rồi sinh lại từ điển. Raw không có mô tả cột (nguồn không có).
- **`catalog.json` có thể cũ hơn manifest**: bảng mới thêm chưa có kiểu cột cho tới khi chạy `dbt docs generate` (ngày của hai file in ở `tong-quan.md`).
- Từ điển không kiểm cột cá nhân trên dữ liệu thật; việc đó do `giam_sat_chat_luong` (quét `information_schema`) làm.
