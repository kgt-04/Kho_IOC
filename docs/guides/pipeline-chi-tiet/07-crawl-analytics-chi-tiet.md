# Pipeline crawl `analytics.laocai.gov.vn`: chi tiết từng bước

> Đọc kèm: [crawl-analytics-luong-day-du](../crawl-analytics-luong-day-du.md) (cách chạy ngắn gọn), [bao-cao-crawl-analytics-laocai](../bao-cao-crawl-analytics-laocai.md)
> (kết quả quét 11.988 CSDL), [doi-chieu-3992-csdl-voi-db-dump](../doi-chieu-3992-csdl-voi-db-dump.md). Mã: `src/analytics_crawler/`, `src/data_loader/`,
> `src/dbt_lakehouse/crawl_project/`.

## 0. Hai pipeline dùng chung một bộ crawler

| | A. 3 CSDL có mart (giữ dữ liệu) | B. Toàn bộ CSDL (kiểm thử, không giữ) |
|---|---|---|
| Lệnh | `scripts/tools/crawl-va-nap.sh <csdl>…` rồi DAG `nap_crawl_analytics` | `python3 src/analytics_crawler/run_crawl_flow.py` |
| Tải | `main.py --db <id> --with-rows` (đủ dòng) | `crawl_database` trong `run_crawl_flow.py` (`SAMPLE_ROWS`, mặc định lấy mẫu 1.000 dòng/bảng khi truyền `--sample 1000`) |
| Raw | `iceberg.raw.ext_analytics__<csdl>__<bảng>` (`load_crawl.py`) | `iceberg.raw.ext_analytics__<csdl40>_<id8>__<bảng60>` (`crawl_flow_loader.py`), **xóa ngay sau lô** |
| Silver | 3 model tay `stg_analytics_{cho,cau,attp}` (project chính, tag `crawl`) | 1.700+ model `an_<bảng>` do macro `crawl_union` (project `crawl_project`), **xóa sau lô** |
| Mart | `mart_dia_ban__{cho,cau,attp}` → dashboard “8. Địa bàn” | chưa có |
| Mục đích | đưa dữ liệu thật lên dashboard | chứng minh mọi loại bảng chạy được qua luồng |

## 1. Bộ crawler `src/analytics_crawler`

### 1.1 Nguyên tắc: CHỈ ĐỌC
`client.py:35-42` (`_assert_read_only`) chạy khi khởi tạo: từ chối mọi endpoint không phải GET/POST, và mọi đường dẫn chứa các từ
`delete, remove, create, update, rename, move, backup, copy, import, execute, query, drop, truncate`. `call()` (`client.py:80`) chỉ nhận **tên** endpoint trong
allowlist `config.ENDPOINTS` (`config.py:40-50`), không cho truyền method/path tùy ý. Các POST đều là truy vấn đọc.

| Tên | Method + đường dẫn (sau `/api/data-hub-app/api/v1`) | Dùng để |
|---|---|---|
| `tree` | POST `/database/partition-group/tree/order` | toàn bộ cây nhóm + CSDL trong 1 lời gọi (~6 MB, 11.988 CSDL) |
| `db_info` | GET `/database/{db_id}/info` | tên, tổng dòng, dung lượng |
| `db_summary` | GET `/database/{db_id}/tables/summary` | `totalTables`, `totalRecords` (nhẹ, dùng cho quét) |
| `tables` | POST `/database/{db_id}/tables/list-internal-tables` | danh sách bảng (phân trang) |
| `table_schema` | POST `/database/{db_id}/tables/{table}/metadata/search` | cột và kiểu |
| `table_rows` | POST `/database/{db_id}/tables/{table}/data/filter` | dòng dữ liệu (phân trang) |

### 1.2 Xác thực và token (`client.py`, `token_util.py`)
- Token JWT gửi qua `Authorization: Bearer`. Hạn đọc từ claim `exp` (`token_util.jwt_claims`).
- **Có cơ chế tự làm mới** (`client.py:104-150`): khi token còn dưới `REFRESH_MARGIN_SEC` (600 giây) hoặc khi gặp HTTP 401, client gọi
  `GET /api/user-app/auth/authenticate/{user}/refresh-token` với header `X-Refresh-Token`. Cần **`CRAWL_REFRESH_TOKEN`** và **`CRAWL_USERNAME`** trong `.env`
  (lấy từ `localStorage` của trang: `refreshToken`, `C_USER_DATA.userName`). Refresh token **xoay vòng**, nên mỗi lần làm mới client ghi lại cả hai vào `.env`
  (`token_util.write_env`) và dùng khóa file `.env.lock` để job và UI không làm mới đồng thời.
  **Hiện `.env` chỉ có `CRAWL_TOKEN`, nên token hết hạn là luồng dừng.** Thêm hai biến trên thì luồng chạy được qua nhiều ngày mà không cần dán lại.
- Không làm mới được thì (`client.py:152-173`) in `401: token hết hạn — tạm dừng`, đọc lại `.env` mỗi 30 giây tối đa `TOKEN_WAIT_SEC` (43.200 giây = 12 giờ); có token mới
  thì chạy tiếp, hết hạn chờ thì ném `AuthError` (luồng báo `DỪNG: token hết hạn`).

### 1.3 Giới hạn tốc độ và thử lại
- `_throttle()` (`client.py:69`): khóa chung, mỗi lời gọi cách nhau tối thiểu `DELAY_SEC` (mặc định 0,3 giây; **toàn tiến trình**, không theo luồng) nên số luồng không làm nhanh hơn trần
  khoảng 1/`DELAY_SEC` lời gọi/giây (`.env` hiện đặt khoảng 3,4 lời gọi/giây).
- `call()` bọc `tenacity`: thử lại `MAX_RETRIES` (4) lần, chờ lũy thừa tối đa 20 giây, khi `RetryableHTTP` (HTTP 429, ≥500, hoặc 401 vừa đổi token) hoặc lỗi truyền tải `httpx`.
  429/5xx tôn trọng header `Retry-After`. Lỗi 4xx khác (ví dụ 404 do tên bảng có `/`) **không thử lại**, ném `HTTPStatusError`.
- `paged()` (`client.py:175`): phân trang `pageNumber` từ 0, `pageSize = PAGE_SIZE` (500), dừng khi `last` hoặc nội dung rỗng.

### 1.4 Biến môi trường chính (`config.py`)
| Biến | Mặc định | Ý nghĩa |
|---|---|---|
| `BASE_URL` | `https://analytics.laocai.gov.vn` | |
| `CRAWL_TOKEN`, `CRAWL_REFRESH_TOKEN`, `CRAWL_USERNAME` | rỗng | xác thực (mục 1.2) |
| `CONCURRENCY` / `DELAY_SEC` / `TIMEOUT_SEC` / `MAX_RETRIES` / `PAGE_SIZE` | 2 / 0,3 / 60 / 4 / 500 | tốc độ và thử lại |
| `DATA_DIR` | `data` | thư mục gốc (`crawl.sqlite`, `raw/`); luồng đủ đặt `data/crawl_flow` |
| `STORAGE_MODE` | `full` | `full` = `rows.jsonl`, `gzip` = `rows.jsonl.gz`, `none` = chỉ đếm |
| `SAMPLE_ROWS` | 0 | >0: dừng sau N dòng mỗi bảng (`crawlers/database.py:122`) |
| `ROWS_DIR` | `RAW_DIR` | nơi ghi file dòng (có thể sang ổ khác) |
| `MIN_FREE_GB` / `MAX_DATA_GB` | 5 / 0 | chốt chặn đĩa (mục 1.6) |
| `TOKEN_WAIT_SEC` | 43200 | chờ token mới tối đa |

### 1.5 Quét metadata (trước khi tải dữ liệu), toàn bộ CHỈ ĐỌC
| Script | Ghi ra | Việc |
|---|---|---|
| `crawlers/tree.py` `crawl_tree` | `data/raw/tree.json`, bảng `nodes` | 1 lời gọi `tree`, duyệt đệ quy, lấy các nút `type == DATABASE`; `use_cache` dùng lại `tree.json` |
| `scan.py` | `data/crawl/scan.jsonl` | mỗi CSDL 1 lời gọi `db_summary` → `{id, name, tables, records}`; chạy lại bỏ qua CSDL đã quét; `--report` thống kê |
| `scan_tables.py` | `data/crawl/tables.jsonl` | cho CSDL có `records > 0`: danh sách bảng `{db_id, db, table, rows, bytes, type}`; lỗi thì ghi dòng `{error}` |
| `scan_schemas.py` | `data/crawl/schemas.jsonl` | mỗi **tên bảng** lấy 1 bảng đại diện nhiều dòng nhất, ghi cột `[tên, kiểu, khóa chính]` |

Kết quả quét: 11.988 CSDL, 3.992 có dữ liệu, 11.932 bảng (toàn `STRUCTURED`), 1.724 tên bảng, 23,5 triệu dòng, 6,83 GB.
`generate-crawl-models.py` đọc `tables.jsonl` để sinh model; luồng đủ đọc `scan.jsonl`.

### 1.6 Tải một CSDL: `crawlers/database.py::crawl_database`
Trình tự (mỗi bước ghi log có `step`/`db_id` cho UI):
1. `db_info` + `db_summary` → `raw/db/<id>/info.json`, `upsert_db`.
2. `tables` (phân trang) → danh sách bảng; **mỗi bảng** qua `_crawl_table`:
   - bảng không phải `STRUCTURED`: chỉ lưu metadata;
   - `table_schema` → `schema.json`;
   - nếu `with_rows`: `_crawl_rows` ghi từng dòng ra `rows.jsonl[.gz]` (stream, không giữ cả bảng trong RAM); mode `none` chỉ đếm;
   - đối chiếu `rows_crawled == rows_on_ui`, khác thì log `LỆCH số dòng` (đây là điều **bình thường khi lấy mẫu**).
3. `_summarize` đặt trạng thái CSDL:

| Trạng thái | Khi nào |
|---|---|
| `PARTIAL` | ít nhất 1 bảng lỗi (ví dụ trang trả 500/404, tên bảng có ký tự lạ) |
| `EMPTY` | không có bảng |
| `EMPTY_TABLES` | có bảng nhưng 0 dòng |
| `MISMATCH` | số dòng lấy được khác số dòng UI (luôn xảy ra khi lấy mẫu) |
| `OK` | còn lại |
Luồng đủ coi `OK` và `MISMATCH` là tải được; các trạng thái khác ghi vào lý do lỗi (`crawl <status>`), CSDL xếp chạy lại.
4. Chốt chặn đĩa `disk_guard.problem()` (`disk_guard.py:14`): dừng nếu ổ chứa `ROWS_DIR` còn dưới `MIN_FREE_GB` hoặc đã ghi quá `MAX_DATA_GB`. `run_crawl_flow.py` còn tự kiểm
   ổ `C:` (`/mnt/c`) còn tối thiểu 8 GB vì ổ ảo WSL không phản ánh ổ vật lý.

Checkpoint: bảng `task_state` trong `crawl.sqlite` (`storage.py`); `is_done` giúp `main.py` bỏ qua CSDL đã xong trừ khi `--force`.

### 1.7 CLI, giao diện web, quản lý job
- `main.py`: `--db`, `--force`, `--limit`, `--with-rows`, `--store`, `--workers`; mỗi lần chạy là một **job** ghi vào `data/jobs.sqlite` (`jobs_store.py`: bảng `jobs`, `events`, `results`).
- Giao diện web `python3 -m web.server` (cổng **8765**): API `GET /api/overview`, `/api/jobs`, `/api/jobs/<id>/events`, `/api/dbs`, `/api/dbs/<id>`, `/api/dbs/<id>/tables/<bảng>/rows`,
  `/api/dbs/<id>/live-tables`; `POST /api/jobs` (chạy), `/api/jobs/<id>/stop`, `/api/token` (đặt token/refresh token), `/api/dbs/<id>/purge`. Sinh qua `web/job_launcher.py`.
- `purge.py`: `python purge.py [--db ID] [--rows-only] --yes` xóa dữ liệu thô và checkpoint của crawler (không đụng lakehouse).
- `validate.py`: xuất `data/report.csv` đối chiếu số dòng UI và số dòng tải.
- `run_testcdc.py`: kiểm **chỉ nạp raw** cho toàn bộ CSDL (không dbt); đã chạy 3.943 CSDL, 3.926 đạt.

## 2. Pipeline A: 3 CSDL có mart (giữ dữ liệu)

```
crawl-va-nap.sh <csdl>…  ─┬─▶ main.py --db <csdl> --with-rows   (máy chủ, cần token)  ──▶ data/crawl/raw/db/<id>/...
                          └─▶ docker exec ioc-airflow load_crawl.py                    ──▶ iceberg.raw.ext_analytics__<csdl>__<bảng>
DAG nap_crawl_analytics (bấm tay, schedule=None):  nap_raw (load_crawl.py) ──▶ silver_va_mart (dbt build tag:crawl)
```

**`load_crawl.py`** (đọc `<dir>/raw/db/<id>/{info,summary}.json` và `tables/<bảng>/rows.jsonl[.gz]`):
1. `slug` tên CSDL và bảng → thực thể `<csdl>__<bảng>`; tính `sha256` file dòng; nếu `gov.ingest_log` đã có cùng sha256 thì **bỏ qua** (“không đổi”).
2. `read_rows`: đọc hết file vào RAM, gộp khóa mọi dòng, chuẩn tên cột (`slug`, thêm hậu tố `_2`… nếu trùng), mọi giá trị thành chữ (lồng nhau → JSON).
3. `lake.write_table` ghi `iceberg.raw.ext_analytics__…` (mọi cột `varchar`, thêm cột kỹ thuật `_source_file`, `_sha256`, `_loaded_at`), `reconcile_rows` đối chiếu số dòng, ghi `gov.ingest_log`
   và `gov.recon_result` (`loaded` hoặc `recon_failed`).

**dbt (project chính, `tag:crawl`, bị loại khỏi `lakehouse_dag_groups.nodes()` nên không lọt vào pipeline đêm):**
- `models/silver/crawl/stg_analytics_{cho,cau,attp}.sql`: đổi tên cột, `try_cast` sang số (`nam_xay_dung`, `dien_tich_dat_m2`…), thay trống bằng nhãn (“Chưa xếp hạng”); ATTP bỏ cột cá nhân.
- `models/mart/dia_ban/mart_dia_ban__{cho,cau,attp}.sql` (alias `cho`, `cau`, `attp`): lấy silver, không dữ liệu cá nhân.
- Dashboard `8. Địa bàn` dựng bằng `scripts/bi/provision-superset.py --only 8` (định nghĩa trong `legacy/metabase/metabase_dashboards.py`).

## 3. Pipeline B: luồng đủ theo lô (`run_crawl_flow.py`)

### 3.1 Cấu trúc mã (đã tách để dễ đọc)
| File | Vai trò |
|---|---|
| `run_crawl_flow.py` | điều phối: tham số, vòng lặp lô, tải song song, đối chiếu, retention |
| `crawl_flow_state.py` | đường dẫn, `latest()` (bản ghi cuối thắng), `report()` |
| `crawl_flow_dbt.py` | sinh model cho bảng mới (`ensure_models`), chạy dbt + thử lại (`run`) |
| `crawl_flow_pii.py` | ghi cột nghi chứa dữ liệu cá nhân theo nội dung (`record`) |
| `crawl_flow_cdc.py` | tạm dừng/bật lại DAG `cdc_lam_moi` quanh lúc chạy |
| `src/data_loader/crawl_flow_loader.py` | tiến trình nạp chạy **trong container** `ioc-airflow`, nhận lệnh JSON qua stdin |
| `src/data_loader/crawl_flow_clean.py` | kiểm và dọn file S3 mồ côi |
| `src/data_loader/crawl_names.py` | quy ước tên (dùng chung máy chủ và container, chỉ stdlib) |
| `src/data_loader/pii_content_scan.py` | quét nội dung ô |
| `src/dbt_lakehouse/crawl_project/` | project dbt riêng, mount ở `/opt/dbt/crawl_project` |

### 3.2 Tham số dòng lệnh
`--sample N` (lấy mẫu mỗi bảng), `--batch N` (số CSDL/lô, mặc định 100), `--limit N`, `--only <từ khóa tên CSDL>`, `--redo` (bỏ qua bản ghi đạt), `--keep-silver`,
`--keep-raw` (chẩn đoán), `--keep-cdc`; chế độ riêng: `--report`, `--verify`, `--purge`.

### 3.3 Chọn việc và chia lô
- Đọc `data/crawl/scan.jsonl`, lấy CSDL có `records > 0` (3.992).
- Bỏ CSDL đã đạt (bản ghi cuối trong `data/crawl_flow/ket-qua.jsonl` có `ok: true`), lọc `--only`.
- Sắp theo `(họ, số dòng)`: `family()` bỏ hậu tố `- Xã/Phường …` và `_v…` rồi hạ chữ thường, nên các CSDL cùng loại của từng xã nằm gần nhau, và **cùng một lô thường có ít loại bảng** (ít model phải chạy).
- Chia lô `--batch` CSDL. Mỗi lô là đơn vị retention: xong lô là xóa hết.

### 3.4 Một lô, từng bước
1. **Kiểm Trino** (`wait_trino`): lệnh `ping` (`select 1`); không trả lời thì đợi 20 giây, tối đa 30 lần (~10 phút), rồi `DỪNG`.
2. **Tải và nạp song song 3 luồng** (`one(d)`), cho mỗi CSDL:
   - kiểm đĩa (`disk_guard` + ổ C ≥ 8 GB), vi phạm thì `DỪNG`;
   - `crawl_database(..., with_rows=True, force=True)` ghi `data/crawl_flow/raw/db/<id>/…` (`gzip`);
   - lệnh `load` tới loader (container): với mỗi `tables/*/rows.jsonl.gz` gọi `load_table` → `iceberg.raw."ext_analytics__<csdl40>_<id8>__<bảng60>"`;
   - **luôn** `shutil.rmtree` thư mục tải (retention 1), kể cả khi lỗi.
   Các lệnh tới loader đi qua một khóa nên **nạp tuần tự**, chỉ phần tải API chạy song song.
3. **dbt** (`crawl_flow_dbt.run`): lấy tập tên model `an_<bảng>` từ tên bảng raw vừa nạp (`model_name_of_raw`, biểu thức chính quy), `ensure_models` sinh file model còn thiếu,
   chạy `dbt run -s <model…> --threads 4` trong container (`--project-dir /opt/dbt/crawl_project`, `--target-path /tmp/crawl-target`). Model lỗi (`Database/Compilation/Runtime Error in model …`)
   được thử lại tối đa 2 lần, mỗi lần `--threads 1` sau 20 giây (Trino 1,5 GB hay quá tải). Nếu dbt không in dòng tổng `PASS=… ERROR=…` thì **coi cả lô lỗi**. Nội dung lỗi ghi vào `data/crawl_flow/loi-dbt.log`
   (raw sắp bị xóa nên phải giữ lại để chẩn đoán).
4. **Đối chiếu** (`count`): đếm silver theo `csdl_id` (id8) trên các model của lô, so với `rows_loaded` raw của từng CSDL → `lech = {id8: [raw, silver]}`.
5. **Quyết định “đạt”** (`why_not_ok`): CSDL đã nạp được vẫn bị đánh dấu **không đạt** (xếp chạy lại lần sau, lý do ghi vào `ket-qua.jsonl`) nếu số dòng lệch hoặc một model của nó lỗi.
6. **Cột cá nhân nghi ngờ**: gom `pii_suspects` từ lệnh `load` → `pii-nghi-ngo.jsonl` (bỏ cột đã bị lọc theo tên).
7. **Retention**: `purge` (xóa dòng silver của các `csdl_id` trong lô), `drop_raw` (xóa bảng raw), trừ khi `--keep-silver`/`--keep-raw`.
8. **Ghi sổ**: thêm một dòng mỗi CSDL vào `ket-qua.jsonl` và một dòng lô vào `ket-qua-lo.jsonl`
   (`models`, `models_ok`, `models_err`, `rows_loaded`, `silver_rows`, `lech`, `pii_cot_moi`, `seconds`, `giay_tai_va_nap`, `giay_dbt`); in `lô n/N […]` và cờ `<-- LỆCH/LỖI` nếu có.

Khi bắt đầu, luồng còn: tạm dừng `cdc_lam_moi` (`crawl_flow_cdc.pause_while_running`, tự bật lại bằng `atexit`/SIGTERM, trừ khi DAG đã bị người dùng pause từ trước) và `drop_raw_orphans`
(xóa bảng raw dở dang của lần chạy trước theo mẫu tên `_<hex8>__`).

### 3.5 Lệnh của loader (stdin JSON → `KQ {…}` trên stdout)
`load`, `count`, `purge`, `drop_raw`, `drop_raw_orphans`, `drop_silver`, `ping`, `verify_clean`, `clean_orphans`. Mọi ngoại lệ trả về `{"errors": [...]}` chứ không làm sập tiến trình.
Loader cố ý **không** ghi `gov.ingest_log`/`recon_result` (hàng chục nghìn lần ghi sẽ làm phình metadata Iceberg).

**`testcdc_loader.load_table`** (dùng bởi `load`): đọc file theo luồng; cột = `slug(khóa)[:100]` (trùng thì thêm `_2`…); tạo bảng `varchar` (`create or replace`, trừ chế độ `append`);
`INSERT … VALUES` chia lô ≤ 600.000 ký tự hoặc 1.000 dòng. **`append=True`** (bảng trùng tên khác hoa/thường trong cùng CSDL, ví dụ `TK_X` và `tk_x`): không tạo lại bảng, **thêm cột còn thiếu**
bằng `alter table … add column`, rồi chèn có danh sách cột. Đồng thời quét nội dung từng ô bằng `ColumnScan`.

### 3.6 Quy ước đặt tên (`crawl_names.py`)
- `slug(text, limit)`: bỏ dấu, `đ→d`, chữ thường, ký tự lạ thành `_`; vượt `limit` thì cắt rồi thêm `_<md5 6 ký tự>`. **Phần bị cắt được `rstrip("_")`** để không tạo ra `__` (lỗi đã gặp: `__` là dấu ngăn cách phần tên).
- Bảng raw: `ext_analytics__<slug(csdl,40)>_<id8>__<slug(bảng,60)>` (đúng **3 phần** ngăn bởi `__`); `id8` = 8 ký tự hex đầu của id CSDL.
- Model: `an_<slug(bảng,60)>` (gom mọi CSDL có bảng cùng tên). `RAW` (regex) và `model_name_of_raw` tách tên bảng raw → tên model, có test trên 11.932 bảng thật.
- `family(name)`: họ CSDL để gom lô.

### 3.7 Project dbt `crawl_project`
- `dbt_project.yml`: profile `ioc_lakehouse`; model `incremental` chiến lược `delete+insert`, `unique_key: csdl_id`, `on_schema_change: sync_all_columns`, schema `crawl_silver`, tag `crawl_silver`;
  biến `pii_tokens` (danh sách mẫu tên cột cá nhân).
- `macros/generate-schema-name.sql`: dùng đúng tên schema khai báo (không thêm tiền tố).
- `models/silver/an_<bảng>.sql` (1.700+ file, mỗi file một dòng `{{ crawl_union('<bảng>') }}`), sinh bởi `scripts/tools/generate-crawl-models.py` từ `tables.jsonl`; file có dấu “sinh tự động” mới bị ghi đè/xóa khi sinh lại.
- **`macros/crawl-union.sql` (`crawl_union(tbl)`):**
  1. một truy vấn `information_schema.columns` lấy **cả tên bảng raw lẫn cột** khớp `ext_analytics__%__<tbl>` (thay cho một lần `get_columns_in_relation` cho mỗi bảng ở bản cũ: 
     mỗi model nhanh hơn khoảng 2 lần với 30 bảng, đo thật; SQL biên dịch giống hệt);
  2. chỉ giữ bảng có đúng 3 phần, phần bảng khớp `tbl`, phần CSDL kết thúc `_[0-9a-f]{8}`;
  3. cho từng cột: bỏ cột bắt đầu bằng `_` (kỹ thuật), bỏ cột cá nhân (`crawl_is_pii`: khớp mẫu theo **từng đoạn** tên cột, ví dụ `dien_thoai` khớp `dien_thoai_ban`, `ten_thoai` thì không);
  4. tập cột = hợp các cột còn lại, bảng thiếu cột nào điền `cast(null as varchar)` (các CSDL cùng họ có thể lệch phiên bản cột);
  5. `select '<id8>' as csdl_id, '<tên csdl>' as csdl, <cột…>, current_timestamp as nap_luc from raw… union all …`; không có bảng raw nào thì trả bảng rỗng đúng cột.
  Silver **toàn kiểu `varchar`** (chưa ép số/ngày).

### 3.8 Dữ liệu cá nhân (hai lớp)
1. **Theo tên cột** (`pii_tokens`, 79 mẫu, gồm tên viết liền như `socccd`, `sdtdidong`): cột bị loại khỏi silver.
2. **Theo nội dung** (`pii_content_scan.ColumnScan`): đếm ô giống số điện thoại di động VN, CCCD 12 số, email; cột có ≥ 5 ô và ≥ 30% ô khớp được ghi vào `pii-nghi-ngo.jsonl`
   (`id = <bảng>.<cột>`, loại, số ô, tỷ lệ; **không lưu giá trị**). Chỉ báo, không tự loại: cần người rà rồi thêm vào `pii_tokens`. CMND 9 số chỉ lọc theo tên (quét nội dung báo nhầm tọa độ, mã).

### 3.9 Retention và kiểm xóa thật
- Ba tầng xóa sau mỗi lô: thư mục tải → dòng silver → bảng raw.
- **File vật lý trên S3** (`crawl_flow_clean.py`): `drop table` của Trino/Iceberg không dọn hết khi bảng lỗi giữa chừng hoặc tiến trình bị ngắt (đã thấy 38 file mồ côi sau `--purge`).
  `verify_clean` liệt kê thư mục dưới `warehouse/crawl_silver/` và `warehouse/raw/` không còn bảng nào trỏ tới (so với `location` trong `show create table`); `clean_orphans` xóa chúng.
  Chỉ đụng schema `crawl_silver` và bảng raw có id8 hex; 3 CSDL của dashboard không bị đụng.
- `--purge` = `drop_silver` + `clean_orphans` + xóa thư mục tải rồi `verify_clean`. `--verify` chỉ kiểm.

## 4. File trạng thái của pipeline B (`data/crawl_flow/`)
| File | Nội dung |
|---|---|
| `ket-qua.jsonl` | mỗi CSDL: `ok`, `why`, `tables`, `rows_file`, `rows_loaded`, `sample` (nhiều dòng cùng `id`: dòng cuối thắng) |
| `ket-qua-lo.jsonl` | mỗi lô: số model, dòng raw/silver, `lech`, thời gian từng giai đoạn |
| `loi-dbt.log` | nội dung lỗi dbt của từng lô |
| `pii-nghi-ngo.jsonl` | cột nghi chứa dữ liệu cá nhân |
| `luong.log` | log chạy (nên chuyển hướng stdout vào đây) |
| `crawl.sqlite`, `raw/` | checkpoint và file tải tạm |
Cả thư mục nằm trong `.gitignore`.

## 5. Xử lý lỗi: bảng tra
| Tình huống | Luồng làm gì |
|---|---|
| Token hết hạn, **không** có refresh token | chờ `.env` đổi tối đa 12 giờ rồi `DỪNG`; chạy lại là tiếp tục |
| Trang trả 500/404 cho một bảng | bảng đó bỏ qua, CSDL `PARTIAL` → xếp chạy lại |
| Tên bảng có `/` hoặc ký tự điều khiển | lỗi 404/URL không hợp lệ, như trên |
| Trino sập giữa lúc nạp | CSDL đang nạp lỗi (`TrinoConnectionError`), xếp chạy lại; lô sau đợi Trino sống lại; bảng raw dở dang bị `drop_raw_orphans` dọn ở lần chạy sau |
| Model dbt lỗi do quá tải | thử lại 2 lần từng model; vẫn lỗi thì CSDL liên quan không đạt, nội dung lỗi ở `loi-dbt.log` |
| Số dòng raw ≠ silver | CSDL lệch không đạt, `lech` chỉ rõ CSDL và số dòng |
| Ổ đĩa gần đầy | `DỪNG` ngay |
| Bảng mới xuất hiện sau lần quét | model được tự sinh (`thêm model cho bảng mới`); CSDL mới tạo trên trang phải quét lại `scan.jsonl` mới thấy |

## 6. Rủi ro và việc còn lại
- Chưa dùng tự làm mới token: thêm `CRAWL_REFRESH_TOKEN` + `CRAWL_USERNAME` vào `src/analytics_crawler/.env` để chạy liên tục nhiều ngày.
- `.env` chứa token và refresh token: không commit; refresh token bị lộ có thể dùng lại nhiều ngày, hãy đăng xuất trên trang khi xong để vô hiệu.
- Nạp bằng `INSERT … VALUES` qua Trino 1,5 GB là nút thắt (Trino từng sập 4 lần trong một ngày chạy). Hướng cải thiện: Parquet thẳng S3, một bảng theo loại bảng có `csdl_id` (cần đổi cấu hình Trino).
- Silver toàn `varchar`, chưa có mart cho 1.700+ loại bảng; chỉ 3 CSDL có mart.
- Lô Chi ngân sách ngày đầu còn thiếu dữ liệu silver nhưng đã bị ghi “đạt” (trước khi có luật “đạt theo từng CSDL”): chạy lại bằng `--only "chi ngân sách" --redo`.
- Quét cá nhân theo nội dung mới áp dụng cho lô chạy từ sau khi thêm; dữ liệu các lô trước đã bị xóa.
