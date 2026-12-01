# DBT — DWH IOC Lào Cai (raw → silver → gold)

Pipeline ELT trên **PostgreSQL** (container `ioc-dwh-pg`, DB `ioc_dwh`). Nguồn là CSDL `ioc_laocai`
(container `ioc-laocai-pg18`), đọc **chỉ đọc** qua `postgres_fdw` bằng role `dwh_reader`.

```
ioc_laocai ──fdw──► src_* (foreign tables) ──► raw ──► silver ──► gold ──► BI (role bi_reader)
                                               bản sao  stg_*      dim_/fct_/dq_
                                               vật lý   hợp nhất 6 kho
```

| Tầng | Schema | Nội dung |
|---|---|---|
| raw | `raw` | Bản sao vật lý 1:1 (`raw_<nguồn>__<bảng>`), thêm `_loaded_at`. **Đã loại cột nhạy cảm.** Số liệu biểu phẳng ~600 bảng được unpivot thành dạng dài (`raw_bieu_so_lieu__<kho>`) |
| silver | `silver` | `stg_*`: đổi tên sang tiếng Việt không dấu, ép kiểu, hợp nhất `report_*` của 6 kho (cột `kho`), khóa `<kho>:<uuid>` |
| gold | `gold` | `dim_*`, `fct_*` cho dashboard; `dq_*` là mart chất lượng dữ liệu |

## Chạy

```bash
cp .env.example .env            # điền mật khẩu (openssl rand -hex 16); KHÔNG đặt POSTGRES_*
set -a; . ./.env; set +a

# 1. Hạ tầng + role chỉ đọc ở nguồn (1 lần)
docker compose up -d dwh-postgres
docker exec -i ioc-laocai-pg18 psql -U postgres -d ioc_laocai \
  -v pw="$DWH_SRC_READER_PASSWORD" -f /scripts/dwh/create-source-reader.sql

# 2. dbt (container, profile tools)
alias dbt='docker compose --profile tools run --rm dbt'
dbt deps
dbt run-operation import_foreign_schemas   # tạo foreign tables từ models/raw/_sources.yml
dbt build                                   # run + test toàn bộ
dbt source freshness                        # (khi có cấu hình freshness)
```

Kết nối BI: `host=localhost port=5434 db=ioc_dwh user=bi_reader` — chỉ thấy schema `gold`.

## Quy ước & bảo mật
- **Thêm bảng nguồn vào raw:** sửa `RAW_TABLES`/`EXCLUDE` trong `scripts/dwh/generate-dbt-raw-layer.py`,
  chạy lại script, cấp quyền ở `scripts/dwh/create-source-reader.sql`, rồi `import_foreign_schemas`.
- **Cột nhạy cảm** (mật khẩu băm, CCCD, token, email, SĐT, snapshot nhị phân) bị chặn 2 lớp: không cấp
  quyền cột cho `dwh_reader` ở nguồn + `select_except` ở raw. Test `assert-raw-khong-chua-cot-nhay-cam`
  chặn tái phạm.
- Dữ liệu cá nhân công dân (`ioc_dieu_hanh.asxh_*`) **không** được nạp.
- `tests/` chứa test tổng quát; `models/**/_schema.yml` chứa test theo model.
