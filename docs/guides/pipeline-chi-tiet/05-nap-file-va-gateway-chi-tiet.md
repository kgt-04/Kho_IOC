# Nạp file sở ngành, tool thu thập, ingest-api và Gateway Nginx: chi tiết

Tài liệu này đi sâu vào ba phần nối tiếp nhau của luồng "đơn vị gửi file -> lakehouse". Bức tranh tổng quan đã có ở `docs/guides/tong-quan-cac-pipeline.md`, không nhắc lại ở đây.

- Phần A: pipeline nạp file (hợp đồng cột, DAG `ingest_files_<nguồn>`, loader, bảng `raw.ext_*`, `gov.ingest_log`, adapter dbt, các DAG demo).
- Phần B: tool thu thập `ioc-collector` và cổng nhận file `ioc-ingest-api`.
- Phần C: Gateway Nginx `ioc-gateway` (HTTP 8090, HTTPS 8490, TCP 5432/5442, hạn mức, nhật ký, chứng chỉ, bộ kiểm thử 28 ca).
- Phần D: runbook (file riêng `05b-runbook-nap-file-va-gateway.md`).
- Cuối: chỗ mã khác tài liệu cũ, điểm cần lưu ý và rủi ro, chưa xác minh.

Quy ước nguồn: `đường/dẫn:dòng` là vị trí trong repo `/home/thanh/UAT_cmc`. Mục "quan sát" là kết quả lệnh chỉ đọc chạy ngày 2026-12-21 trên hệ thống đang chạy.

## 0. Bản đồ toàn luồng

```mermaid
flowchart LR
    subgraph MAY["Máy đơn vị"]
        T["ioc_collector.py<br/>quét thư mục"]
    end
    subgraph GW["ioc-gateway (Nginx)"]
        H["8081 HTTP<br/>host 127.0.0.1:8090"]
        S["8444 HTTPS<br/>host :8490"]
        N["8080 mạng docker"]
    end
    subgraph API["ioc-ingest-api :8000"]
        A1["kiểm mã, tên, đuôi, cỡ, sha256"]
        A2["staging/nguồn"]
        A3["quarantine/nguồn"]
    end
    subgraph DATA["thư mục host data/"]
        IB["inbox/nguồn"]
        AR["ingest/archive/nguồn (giữ 5)"]
        CT["contracts/nguồn.yml"]
    end
    subgraph AF["ioc-airflow: DAG ingest_files_nguồn"]
        W["wait_inbox_change<br/>sensor 60s"] --> L["load_files<br/>load_files.py"] --> D["dbt_build_downstream<br/>ext_nguồn__*+"]
    end
    T -->|"POST /ingest/v1/files"| S
    T -.->|"HTTP trên máy"| H
    S --> A1
    H --> A1
    A1 -->|"thiếu bộ"| A2
    A1 -->|"file ngoài hợp đồng"| A3
    A2 -->|"đủ bộ: rename thư mục"| IB
    IB -->|"bộ cũ"| AR
    CT --> A1
    IB --> W
    CT --> L
    L --> R["iceberg.raw.ext_nguồn__thực_thể"]
    L --> G["iceberg.gov.ingest_log<br/>gov.recon_result"]
    D --> SV["silver stg_*"] --> M["dwh / mart"]
```

Hai điểm cần nắm ngay:

1. Cách ly file lạ nằm ở `ingest-api`, KHÔNG nằm ở loader. Loader chỉ đọc đúng các file tên trong hợp đồng; file khác trong inbox bị bỏ qua và không bị di chuyển.
2. Không có bucket `inbox` trên S3. Inbox là thư mục host `data/inbox/<nguồn>` (mount vào Airflow là `/data/inbox/<nguồn>`). Mã loader ghi rõ "ADR-004: không còn tầng landing S3" (`src/data_loader/load_files.py:7`); cột `landing_key` của `gov.ingest_log` luôn NULL (`src/data_loader/load_files.py:49,57,61,66` truyền `None`).

---

# PHẦN A. PIPELINE NẠP FILE

## A1. Hợp đồng cột `data/contracts/<nguồn>.yml`

### Mục đích
Quy định tên file, sheet, cột bắt buộc/tùy chọn và kiểu của từng thực thể. Là nguồn sự thật chung cho ba nơi: DAG (tên nguồn), loader (kiểm cột), ingest-api (danh sách file của bộ).

### Cấu trúc đầy đủ

```yaml
source: demo                 # chỉ để đọc; KHÔNG code nào dùng (xem lưu ý)
entities:
  <tên_thực_thể>:
    file: ten-file.csv       # bắt buộc. Thụt đúng 4 dấu cách (ingest-api đọc bằng regex)
    sheet: tên_sheet         # chỉ cho .xlsx; bỏ trống = sheet đầu tiên
    required: {cột: kiểu}    # thiếu cột / ô rỗng / sai kiểu => TỪ CHỐI cả file
    optional: {cột: kiểu}    # có cột thì ô không rỗng phải đúng kiểu
```

| Trường | Ai đọc | Nguồn mã | Ghi chú |
|---|---|---|---|
| tên file hợp đồng (`<nguồn>`) | DAG, loader, ingest-api | `src/airflow/dags/ingest_files.py:66`, `src/data_loader/load_files.py:72`, `src/ingest_api/file_store.py:23` | Tên nguồn = tên file bỏ `.yml` |
| `source:` | không ai | (không có truy cập `contract["source"]`) | Có trong `demo.yml:5` nhưng thuần mô tả |
| `entities.<e>` | loader | `load_files.py:76` | Thứ tự khai báo = thứ tự nạp |
| `file` | loader + ingest-api | `load_files.py:47`, `file_store.py:27` | ingest-api dùng regex `^ {4}file:...`, nên YAML kiểu `{file: x.csv}` một dòng sẽ KHÔNG được nhận ra |
| `sheet` | loader | `load_files.py:54` (`spec.get("sheet")`) | CSV bỏ qua trường này |
| `required`, `optional` | loader | `load_files.py:55`, `contract_validation.py:38-46` | Mặc định `{}` nếu không khai |

### Kiểu dữ liệu (`src/data_loader/contract_validation.py:11-17`)

| Kiểu | Biểu thức kiểm | Chấp nhận | Lưu ý |
|---|---|---|---|
| `text` | luôn đúng | mọi chuỗi | |
| `int` | `[-+]?\d+` | `42`, `-3` | |
| `numeric` | `[-+]?\d+([.,]\d+)?` | `1.5`, `1,5` | Chấp nhận dấu phẩy nhưng adapter `ext_demo__bieu_so_lieu` chỉ nhận số dạng chấm (xem A6) |
| `date` | `\d{4}-\d{2}-\d{2}` | `2026-11-24` | Chỉ kiểm hình dạng, `2026-13-45` vẫn qua |
| `timestamp` | `\d{4}-\d{2}-\d{2}([ T]\d{2}:\d{2}(:\d{2})?)?` | `2026-11-24`, `2026-11-24 09:10`, `2026-11-24T09:10:00` | Rộng hơn mức Trino `cast(... as timestamp)` chắc chắn nhận (chưa xác minh) |

Kiểu ngoài 5 kiểu trên (vd `float`) làm loader văng `KeyError` ở `TYPE_CHECKS[typ]` (`contract_validation.py:53`), không bắt lỗi, không ghi `ingest_log`.

### Chuẩn hóa trước khi kiểm (`contract_validation.py:20-35`, `load_files.py:28-42`)

- Tên cột trong file: `strip`, chữ thường, mọi chuỗi ký tự ngoài `a-z0-9` thành `_`, cắt `_` hai đầu (`Form Code ` -> `form_code`). Khóa trong hợp đồng KHÔNG được chuẩn hóa, nên phải khai sẵn dạng chữ thường/gạch dưới.
- Mỗi ô về chuỗi: `None` -> `""`; `datetime` -> `YYYY-MM-DD HH:MM:SS` (nếu giờ=phút=giây=0 thì chỉ `YYYY-MM-DD`); `date` -> ISO; số thực nguyên (`3.0`) -> `3`; còn lại `str(v).strip()`.
- Dòng toàn ô rỗng bị bỏ. Dòng ngắn được đệm `None`, dòng dài bị cắt theo số cột header (`load_files.py:39-41`).

### Ví dụ thật: `data/contracts/demo.yml`

| Thực thể | File | Sheet | required | optional |
|---|---|---|---|---|
| `forms` | `forms.csv` | | `form_code, form_name, department_code, department_name, period_type` (text) | |
| `sheets` | `sheets.csv` | | `form_code` text, `period` date, `status` text | `submitted_by` text, `submitted_at` timestamp, `approved_by` text, `approved_at` timestamp |
| `values` | `values.xlsx` | `values` | `form_code` text, `period` date, `row_no` int, `column_key` text, `value` text | `row_label`, `column_label` (text) |

Cột thừa ngoài hợp đồng: CHO PHÉP, vẫn nạp vào raw (mọi cột header đều thành cột varchar) và bị bỏ qua ở silver (`contract_validation.py:6`).

### Thêm nguồn mới (checklist theo mã)
1. Tạo `data/contracts/<nguồn>.yml` (mẫu `demo.yml`). DAG `ingest_files_<nguồn>` tự xuất hiện khi Airflow parse lại thư mục DAG (`ingest_files.py:66-67`).
2. Thêm khai báo bảng vào `src/dbt_lakehouse/models/raw/_sources_external.yml` (hiện chỉ có 3 bảng `ext_demo__*`, source `raw_ext`). Tài liệu cũ chỉ nhắc adapter, nhưng adapter dùng `{{ source('raw_ext', 'ext_<nguồn>__<e>') }}` nên thiếu mục này dbt báo lỗi. (Suy ra từ adapter demo.)
3. Viết adapter dbt `ext_<nguồn>__*` (A6) vì DAG chọn `ext_<nguồn>__*+`.
4. Cấp mã cho đơn vị (B3).

---

## A2. DAG `ingest_files_<nguồn>` (`src/airflow/dags/ingest_files.py`)

### Mục đích
Mỗi nguồn trong `data/contracts/` có đúng một DAG, chạy liên tục: đợi inbox đổi -> nạp -> dbt build.

### Kích hoạt
`schedule="@continuous"`, `max_active_runs=1`, `catchup=False`, `start_date=START` (2026-12-01 Asia/Ho_Chi_Minh, `ioc_lakehouse_common.py:20`), tags `lakehouse, ingest, <nguồn>` (`ingest_files.py:40-48`). Xong một run thì run kế tiếp bắt đầu ngay.

Quan sát: `airflow dags details ingest_files_demo` cho `timetable_summary=@continuous`, `max_active_runs=1`, `is_paused=False`, `max_active_tasks=2`.

### Sơ đồ một vòng

```mermaid
flowchart TD
    S([run mới bắt đầu]) --> W{"wait_inbox_change<br/>PythonSensor reschedule<br/>poke 60s, timeout 3600s"}
    W -->|"dấu vân tay khác Variable inbox_fp_nguồn"| V["Variable.set ngay"] --> L["load_files<br/>BashOperator"]
    W -->|"hết 3600s, soft_fail"| SK["task skipped<br/>load, dbt skipped<br/>run = success"]
    L -->|"exit 0"| D["dbt_build_downstream<br/>select ext_nguồn__*+"]
    L -->|"exit khác 0, thử lại 2 lần cách 30s"| F["failed<br/>dbt = upstream_failed<br/>alert_on_failure"]
    D --> E([run kết thúc, run kế tiếp bắt đầu])
    SK --> E
    F --> E
```

### Task 1: `wait_inbox_change` (`ingest_files.py:49-50`)

| Mục | Giá trị |
|---|---|
| Loại | `PythonSensor`, `mode="reschedule"`, `poke_interval=60`, `timeout=3600`, `soft_fail=True`, `retries=0` |
| Đầu vào | thư mục `$DATA_DIR/inbox/<nguồn>` (`DATA_DIR` mặc định `/data`, `ioc_lakehouse_common.py:25`), Airflow Variable `inbox_fp_<nguồn>` |
| Hàm | `inbox_changed(source)` (`ingest_files.py:30-36`) |

Xử lý:

1. `fingerprint(source)` (`:21-27`): liệt kê mọi FILE trực tiếp trong thư mục (không đệ quy), tạo chuỗi `tên:kích_thước:int(mtime)` cho từng file, sắp xếp, nối bằng `|`, băm sha256. Thư mục không tồn tại hoặc rỗng -> `""`.
2. Nếu `fp` khác rỗng và khác `Variable.get("inbox_fp_<nguồn>", default="")` thì `Variable.set` NGAY (ghi chú trong mã: giống cursor sensor Dagster, để file lỗi không bị nạp lặp vô hạn) rồi trả `True`; ngược lại `False`.
3. Sensor đạt -> task kế chạy. Hết `timeout=3600` giây thì task `skipped` (do `soft_fail`) và hai task sau cũng `skipped`; run vẫn tính `success`.

Quan sát (2026-12-21): run `scheduled__2026-12-21T04:56:14` chạy 04:58:46 -> 05:59:21, state `success`, 3 task đều `skipped` (sensor chờ đủ 1 giờ không thấy đổi). `Variable inbox_fp_demo` đã tồn tại. Kết quả: khoảng 24 run mỗi ngày mỗi nguồn khi không có file mới (đúng docstring `ingest_files.py:5-6`).

Idempotency:
- Chạy lại sensor không có tác dụng phụ ngoài `Variable.set` khi thấy đổi.
- Xóa Variable `inbox_fp_<nguồn>` -> lần poke sau luôn "đổi" -> loader chạy, gặp `duplicate` (A4) rồi vẫn chạy `dbt build` (tốn khoảng 3 phút theo `tool-thu-thap-va-cong-nhan-file.md`).
- ingest-api cố tình `os.utime` từng file lúc chuyển bộ (`file_store.py:70-71`) để mtime mới. Hệ quả: gửi lại CÙNG nội dung vẫn kích hoạt cả vòng loader + dbt; loader log `duplicate`. Quan sát `gov.ingest_log`: 75 dòng `duplicate`, 59 `loaded`, 11 `rejected` (toàn bộ nguồn).

Lỗi thường gặp:
- Sensor "treo" lâu: xem D2.
- mtime lấy phần nguyên giây (`int`), sao chép file giữ nguyên tên/kích thước/mtime thì KHÔNG bị phát hiện (hiếm).

### Task 2: `load_files` (`ingest_files.py:51-54`)

Lệnh thật:
```
cd /opt/loader && /opt/venv/bin/python load_files.py --source <nguồn> --dir /data/inbox/<nguồn>
```
`LOADER_DIR` mặc định `/opt/loader`, `PY_BIN` = `TOOLS_PYTHON` mặc định `/opt/venv/bin/python` (`ioc_lakehouse_common.py:22-24`). Mã trả về 0 nếu mọi thực thể OK hoặc `duplicate`; 1 nếu có thực thể `rejected` hoặc `recon_fail` (`load_files.py:97`). Chi tiết ở A3-A5.

Thử lại / cảnh báo: `DEFAULT_ARGS` gồm `retries=2`, `retry_delay=30s`, `on_failure_callback=alert_on_failure` (`ioc_lakehouse_common.py:49-52`). Hết lần thử thì ghi log `PIPELINE LỖI` và POST webhook nếu có biến `ALERT_WEBHOOK_URL` (`:36-46`). Vì file sai không tự đổi, 3 lần chạy (1 + 2 thử lại) đều lặp lại cùng lỗi và mỗi lần ghi thêm dòng `rejected` vào `gov.ingest_log` (giải thích vì sao `rejected` nhiều).

### Task 3: `dbt_build_downstream` (`ingest_files.py:55-61`)

- Operator Cosmos `DbtBuildLocalOperator`, `select = "ext_<nguồn>__*+"` = các model adapter và MỌI model phụ thuộc phía sau (silver canonical, dwh, mart; xem A6) kèm test của chúng (lệnh `dbt build`).
- `append_env=True`, `install_deps=False`, `pool="dbt_heavy"` (`ioc_lakehouse_common.py:58`; pool tối đa 2 task đồng thời, tạo trong `entrypoint.sh`, chưa kiểm tay).
- dbt dùng `profiles.yml` ở `/opt/dbt`, target `dev`, kết nối Trino bằng chứng chỉ `/certs/trino-cert.pem`.
- Thử lại như task 2. Model hoặc test lỗi -> task failed.

### Cách chạy tay
```bash
# kích hoạt một run (sensor vẫn phải thấy inbox đổi mới chạy tiếp)
docker exec ioc-airflow airflow dags trigger ingest_files_demo
# chạy thẳng loader, bỏ qua sensor
docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py --source demo
# ép sensor coi là "có thay đổi"
docker exec ioc-airflow airflow variables delete inbox_fp_demo
```
`dags trigger` không ép sensor đạt; muốn nạp ngay thì dùng lệnh thứ hai hoặc xóa Variable.

### Cách kiểm tra
```bash
docker exec ioc-airflow airflow dags list-runs ingest_files_demo
docker exec ioc-airflow airflow tasks states-for-dag-run ingest_files_demo "<run_id>" -o plain
```
Kèm truy vấn `gov.ingest_log` ở A5.

---

## A3. Loader `src/data_loader/load_files.py`

### Mục đích
Đọc file CSV/XLSX theo hợp đồng, kiểm, chống trùng, ghi `iceberg.raw.ext_<nguồn>__<thực_thể>` và nhật ký.

### Tham số và môi trường

| Tham số / biến | Mặc định | Nguồn |
|---|---|---|
| `--source` | bắt buộc | `load_files.py:90` |
| `--dir` | `$DATA_DIR/inbox/<nguồn>` | `:97` |
| `--purge` | tắt | `:92`: drop mọi bảng `raw.ext_<nguồn>__*`, không đụng file nguồn |
| `DATA_DIR` | `/data` | `:25` |
| `TRINO_HOST` / `TRINO_PORT` | `trino` / `8443` | `lakehouse_writer.py:25` |
| `TRINO_DBT_PASSWORD` | bắt buộc (`os.environ[...]`) | `:27` |
| `TRINO_CERT` | `/certs/trino-cert.pem` | `:28` |
| `LOADER_BATCH` | `500` | `:12`: số dòng mỗi `INSERT` |

Kết nối: Trino qua HTTPS, user `dbt`, basic auth, catalog `iceberg`. Nhật ký chạy: logging mức INFO nhưng thông báo chính dùng `print`.

### Các module liên quan

| File | Vai trò |
|---|---|
| `load_files.py` | luồng chính (A3) |
| `contract_validation.py` | chuẩn hóa tên/giá trị, kiểm hợp đồng (A1) |
| `lakehouse_writer.py` | kết nối Trino, tạo `gov.*`, ghi bảng, sha256, đối chiếu, nhật ký |
| `load_crawl.py`, `crawl_*`, `pii_content_scan.py`, `testcdc_loader.py` | thuộc luồng khác (crawl analytics, CDC thử); ngoài phạm vi tài liệu này |

### Xử lý từng thực thể: `load_entity` (`load_files.py:45-68`)

```mermaid
flowchart TD
    A["đường dẫn = dir/spec.file"] --> B{"file tồn tại?"}
    B -->|không| R1["log rejected: không thấy file<br/>return False"]
    B -->|có| C["sha256 file<br/>read_table"]
    C --> D{"validate hợp đồng<br/>có lỗi?"}
    D -->|có| R2["log rejected (tối đa 20 lỗi)<br/>raw GIỮ NGUYÊN, return False"]
    D -->|không| E{"max(_sha256) của raw<br/>== sha256 file?"}
    E -->|bằng| DUP["log duplicate, return True"]
    E -->|khác / chưa có bảng| W["create or replace table<br/>insert từng lô 500 dòng"]
    W --> RC{"count(*) bảng == số dòng file?"}
    RC -->|bằng| OK["log loaded, return True"]
    RC -->|lệch| RF["log recon_fail, return False"]
```

Từng bước với mã thật:

1. Thiếu file: `lake.log_ingest(..., None, None, 0, "rejected", "không thấy file ...")` (`:48-51`).
2. Băm sha256 toàn file theo khối 1 MiB (`lakehouse_writer.py:15-20`). `read_table`: CSV đọc `utf-8-sig` (bỏ BOM) bằng `csv.reader`; XLSX mở `read_only=True, data_only=True`, lấy sheet theo `sheet` hoặc sheet đầu (`load_files.py:28-42`). `data_only=True` nghĩa là ô công thức chỉ có giá trị đã lưu cache; công thức chưa tính -> rỗng.
3. `validate(...)` (`contract_validation.py:38-58`):
   - Thiếu cột bắt buộc -> trả đúng 1 lỗi `[entity] thiếu cột bắt buộc: a, b (có: ...)`.
   - Duyệt từng dòng (số dòng tính từ 2, dòng 1 là header); ô rỗng ở cột bắt buộc -> `dòng n: 'col' bắt buộc nhưng rỗng`; sai kiểu -> `dòng n: 'col'='v' không phải kiểu`. Dừng sau 20 lỗi và thêm dòng "... (còn lỗi khác, đã dừng ở 20)".
   - Nếu có lỗi: `log_ingest(..., digest, None, len(rows), "rejected", "\n".join(errors))`; message cắt 2000 ký tự.
4. Chống trùng: `loaded_sha` = `select max(_sha256) from raw."ext_<nguồn>__<e>"` (`lakehouse_writer.py:68-74`), bảng chưa có -> `TrinoUserError` -> `None`. Bằng sha256 file -> log `duplicate`, không ghi, không đối chiếu, trả `True`.
5. Ghi: `write_table` (`lakehouse_writer.py:49-61`):
   ```sql
   create or replace table iceberg.raw."ext_<nguồn>__<e>"
     ("<cột>" varchar, ..., _source_file varchar, _sha256 varchar, _row_number integer,
      _loaded_at timestamp(6) with time zone, _run_id varchar, _op varchar)
   insert into <bảng> values (...), (...)   -- 500 dòng mỗi lệnh
   ```
   Giá trị ghi bằng literal đã escape (nhân đôi dấu nháy), không dùng prepared statement vì Trino đẩy câu lệnh chuẩn bị vào HTTP header, lô lớn vượt giới hạn (`:55-56`). `_row_number` = số dòng trong file gốc nếu không có dòng trống bị bỏ (bắt đầu từ 2); `_op` luôn `'snapshot'`; `_run_id` dạng `loader-<12 hex>`.
6. Đối chiếu: `reconcile_rows` (`:82-87`) chạy `select count(*)` và ghi `gov.recon_result` (`layer='file->raw'`, `source_ref='file:<tên file>'`, `src_rows`, `tgt_rows`, `status` OK/FAIL, các cột chữ ký/mẫu để NULL).
7. Ghi `loaded` hoặc `recon_fail`.

### Hành vi cấp nguồn: `load_source` (`:71-77`)
Mở một kết nối, `ensure_gov` (tạo schema `iceberg.gov`, `iceberg.raw`, bảng `ingest_log`, `recon_result` nếu chưa có), sinh `run_id`, rồi nạp TUẦN TỰ từng thực thể. Không dừng khi một thực thể lỗi: các thực thể còn lại vẫn được nạp. Trả `all(results)`.

Hệ quả cần nhớ: nếu `sheets` bị từ chối còn `forms` hợp lệ, `forms` vẫn được thay trong raw; không có giao dịch xuyên thực thể. Sau đó task `load_files` fail nên `dbt_build_downstream` KHÔNG chạy: raw và silver lệch nhau cho tới khi gửi bộ đúng.

### Idempotency
- Gửi lại cùng file đã nạp: `duplicate`, không ghi.
- Gửi file khác nội dung: `create or replace` thay TOÀN BỘ bảng (snapshot đầy đủ, không cộng dồn, không giữ lịch sử trong raw).
- Hợp đồng đổi mà file không đổi: vẫn `duplicate` (chỉ so sha256 file).
- `--purge` xóa bảng để nạp lại từ đầu.

### Xử lý lỗi và điểm yếu đã đọc ra từ mã
| Tình huống | Điều xảy ra (theo mã) | Có ghi `ingest_log`? |
|---|---|---|
| Thiếu file / thiếu cột / sai kiểu / ô bắt buộc rỗng | `rejected`, raw giữ nguyên | có |
| Sai mã hóa CSV (không phải UTF-8) | `UnicodeDecodeError` không bắt, tiến trình thoát mã 1 | KHÔNG |
| `.xlsx` không có sheet tên `sheet` khai trong hợp đồng | `KeyError` không bắt | KHÔNG |
| Kiểu lạ trong hợp đồng | `KeyError` | KHÔNG |
| Header sau chuẩn hóa trùng tên / rỗng | `create table` có thể lỗi (chưa xác minh bằng chạy) | KHÔNG |
| Lô `INSERT` thứ 2 trở đi lỗi (Trino chết, mạng) | Bảng đã tạo với `_sha256` của file. Lần thử lại (retry của Airflow) thấy `max(_sha256) == digest` -> `duplicate` -> task THÀNH CÔNG dù bảng thiếu dòng (suy ra từ mã `load_files.py:60` + `lakehouse_writer.py:52-60`; chưa tái hiện) | chỉ dòng lỗi ngoại lệ không có |
| Đối chiếu lệch | `recon_fail`, exit 1 | có |

### Cách chạy tay và kiểm tra
```bash
docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py --source demo
# ra dạng:  ĐÃ NẠP   forms  forms.csv: 2 dòng -> iceberg.raw."ext_demo__forms" (đối chiếu OK)
#           BỎ QUA   forms  forms.csv: raw đã chứa đúng file này (sha256 trùng)
#           TỪ CHỐI  sheets sheets.csv: ...
docker exec -w /opt/loader ioc-airflow /opt/venv/bin/python load_files.py --source demo --purge
```
Truy vấn kiểm tra (Trino, chỉ đọc) ở A5.

---

## A4. Chống trùng sha256 và đường đi của file

Có HAI lớp sha256 khác nhau, đừng nhầm:

| Lớp | Ở đâu | Dùng làm gì |
|---|---|---|
| Cổng | ingest-api (`server.py:120-121`) | So `X-Sha256` do tool gửi với nội dung nhận được; sai thì trả 422 để tool gửi lại. KHÔNG chống trùng |
| Loader | `load_files.py:60` | So sha256 file trong inbox với `max(_sha256)` trong bảng raw; trùng thì bỏ qua |

Cách ly file lạ / sai:
- File tên ngoài hợp đồng: ingest-api đưa vào `data/ingest/quarantine/<nguồn>/<thời gian>-<số>-<tên>` (B2). Đây là nơi duy nhất có "cách ly".
- File đúng tên nhưng sai cột/kiểu: KHÔNG bị cách ly. Nó nằm nguyên trong `data/inbox/<nguồn>`, loader ghi `rejected` và bỏ qua. Sửa bằng cách gửi bộ mới (inbox bị thay thế).

---

## A5. `iceberg.gov.ingest_log` và `iceberg.gov.recon_result`

### `gov.ingest_log` (`lakehouse_writer.py:39-41`)

| Cột | Kiểu | Ý nghĩa |
|---|---|---|
| `run_id` | varchar | `loader-<12 hex>`, chung cho mọi thực thể của một lần chạy |
| `logged_at` | timestamp(6) with time zone | `current_timestamp` lúc ghi |
| `source` | varchar | tên nguồn |
| `entity` | varchar | tên thực thể |
| `file` | varchar | tên file theo hợp đồng |
| `sha256` | varchar | NULL khi thiếu file |
| `landing_key` | varchar | luôn NULL (di sản ADR-004) |
| `row_count` | bigint | số dòng dữ liệu (không tính dòng trống); `0` khi thiếu file |
| `status` | varchar | `loaded`, `duplicate`, `rejected`, `recon_fail` |
| `message` | varchar | lỗi, cắt 2000 ký tự; chuỗi rỗng nếu không có |

Không có khóa chính; bảng chỉ thêm, không sửa. Ghi bằng prepared statement tham số `?` (`:77-79`).

### `gov.recon_result` (`:43-46`)
`run_id, checked_at, layer, target_table, source_ref, src_rows, tgt_rows, src_sig, tgt_sig, sample_k, sample_match, status, note`. Loader file chỉ điền `layer='file->raw'`, `target_table`, `source_ref='file:<file>'`, `src_rows`, `tgt_rows`, `status`. Cùng định nghĩa với macro dbt `gov_setup` (`src/dbt_lakehouse/macros/governance/gov-setup.sql`, chỉ trích dẫn từ comment `:42`, chưa đọc macro).

Quan sát: có thêm dòng `file->raw` của các bảng `ext_analytics__*` (luồng crawl dùng chung `reconcile_rows`).

### Truy vấn kiểm tra
```sql
select logged_at, entity, file, row_count, status, substr(message,1,120)
from iceberg.gov.ingest_log where source = 'demo' order by logged_at desc limit 20;

select checked_at, target_table, src_rows, tgt_rows, status
from iceberg.gov.recon_result where layer = 'file->raw' order by checked_at desc limit 10;

select _source_file, substr(_sha256,1,16), count(*), max(_loaded_at)
from iceberg.raw.ext_demo__values group by 1, 2;
```
Chạy qua `docker exec -i -w /opt/loader ioc-airflow /opt/venv/bin/python -` với `lakehouse_writer.connect()`.

Quan sát (2026-12-21): `ext_demo__values` có 42 dòng, `_loaded_at` 2026-12-03 09:27:36, `_op='snapshot'`. Dòng `rejected` gần nhất là các lần thử với `period='khong-phai-ngay'` và thiếu cột `status` (kịch bản thử 2026-12-03).

---

## A6. Thư mục inbox và adapter dbt `ext_*`

### Inbox

| Đường dẫn host | Trong container Airflow | Ghi bởi | Đọc bởi |
|---|---|---|---|
| `data/inbox/<nguồn>/` | `/data/inbox/<nguồn>/` | ingest-api (`_promote`), hoặc chép tay | sensor, loader |
| `data/inbox/_demo_state/c.json` | | DAG `demo_c_cdc` | (luồng C, ngoài phạm vi) |
| `data/inbox/_demo_b_bad/` | | `demo_b_file` bước `tu_choi_file_sai`, xóa sau khi chạy | |
| `data/samples/demo/` | `/data/samples/demo/` | `scripts/tools/generate-sample-files.py` | `demo_b_file` |

Hiện `data/inbox/demo/` có `forms.csv` (194 byte), `sheets.csv` (500), `values.xlsx` (7743) mtime 2026-12-11 14:48. Chép tay vào thư mục này cũng kích hoạt sensor (không cần qua ingest-api), nhưng không có kiểm tên/sha256/đủ bộ.

### Adapter dbt (`src/dbt_lakehouse/models/silver/external/`)
Mỗi adapter chỉ ánh xạ cột raw sang mô hình canonical dùng chung với hệ thống nội bộ; bảng raw khai báo ở `raw/_sources_external.yml` (source `raw_ext`).

| Model | Đọc từ | Ra (model canonical) | Điểm đáng chú ý |
|---|---|---|---|
| `ext_demo__report_form` | `ext_demo__forms` | `stg_report_form` | `form_key = 'demo:' || md5_uuid('demo|' || form_code)`; `loai_ky` day/week/month/quarter/year -> ngay/tuan/thang/quy/nam; `loai_bieu='file'`; `ten_bang_phang = lower(replace(form_code,'-','_'))` |
| `ext_demo__report_sheet` | `ext_demo__sheets` | `stg_report_sheet` | `trang_thai`: draft->nhap, submitted->cho_duyet, approved->da_duyet, returned->tra_lai; giá trị lạ giữ chữ thường để test `accepted_values` bắt; `cast(nullif(submitted_at,'') as timestamp(6))` |
| `ext_demo__bieu_so_lieu` | `ext_demo__values` JOIN `ext_demo__sheets` | `stg_bieu_so_lieu` | Chỉ lấy ô thuộc tờ khai `approved`; bỏ ô `value` rỗng; `gia_tri_so` chỉ khi khớp `^-?[0-9]+(\.[0-9]+)?$` (số dạng phẩy -> NULL dù đã qua kiểm `numeric`); `ma_dong = md5_hex(form|period|row_no)` |
| `ext_demo__bieu_danh_muc` | `ext_demo__forms` | `stg_bieu_danh_muc` | `kho='demo'`, `ky_goc` NULL |

Thành phần chạy tiếp sau `ext_demo__*+` trong danh sách demo B: `stg_report_form, stg_report_sheet, stg_bieu_so_lieu, stg_bieu_danh_muc`, rồi `dim_bieu, fct_trang_thai_bieu, fct_so_lieu_da_duyet` và 3 mart `mart_tien_do_bieu__*` (`demo_dag_a_db_va_b_file.py:67-70`). Mã thật của chúng nằm ở các pipeline dbt khác, không mô tả ở đây.

---

## A7. Dữ liệu mẫu `scripts/tools/generate-sample-files.py`

- Sinh vào `data/samples/demo/` (`:9`), KHÔNG vào `data/inbox/demo/`. Chép sang inbox hoặc gửi qua tool để nạp.
- `forms.csv`: 2 biểu `DM-01-1`, `DM-01-2` (department `DM`, period_type `day`).
- `sheets.csv`: 6 tờ khai ngày 2026-11-24..26 với trạng thái `approved, approved, submitted, approved, draft, returned`.
- `values.xlsx` (sheet `values`): 14 ô-hàng x 3 cột (`target`, `actual`, `note`) = 42 dòng; kỳ 2026-11-26 của `DM-01-1` có 2 hàng và chưa duyệt nên không vào số liệu đã duyệt.
- Quan sát: `data/samples/demo/` còn thêm `test.xlsx` không do script này sinh.

---

## A8. Các DAG demo (mô tả đúng hành vi)

Dùng chung `src/airflow/dags/demo_flows_common.py`.

| Điểm chung | Mã |
|---|---|
| `schedule=None`, `is_paused_upon_creation=False`, `max_active_runs=1`, tag `demo` | `demo_flows_common.py:96-98` |
| Tham số `chi_buoc` (enum `tat_ca`, `1`..`n`): bước không chọn bị `AirflowSkipException` | `:84-100` |
| Mỗi bước 1 `PythonOperator` `b<số>_<tên>`, `retries=0`, `trigger_rule="none_failed"`, `priority_weight=100` | `:103-109` |
| Bước nào mã có chuỗi `dbt(` thì vào pool `dbt_heavy`, còn lại `default_pool` | `:104` |
| Truy vấn Trino bằng `PY_BIN -c` + `trino.dbapi`; `expect()` ném `AssertionError` nếu sai | `:19-58` |
| `dbt()` chạy `--target-path /tmp/dbt-demo/target --log-path /tmp/dbt-demo/logs` (không đè artifact pipeline đêm) | `:68-71` |
| `loader()` chạy `load_files.py` với `OPENLINEAGE_URL=disabled` | `:74-75` |

### `demo_a_db_batch` (luồng A, DB nghiệp vụ, `demo_dag_a_db_va_b_file.py:7-62`)
Không phải luồng file, mô tả để đối chiếu. Sáu bước: xem nguồn `src_ioc.ioc_dieu_hanh.phan_anh` (đọc qua catalog Trino `src_ioc` -> `gateway:5432`, `infra/trino/etc/catalog/src_ioc.properties:3`) -> `dbt run raw_ioc_dieu_hanh__phan_anh` -> `stg_dieu_hanh_phan_anh` -> `fct_phan_anh` -> `mart_dieu_hanh__phan_anh` -> `dbt test` kèm `assert_recon_latest_ok`, `assert_no_pii_columns`. Mỗi bước dùng `same()` khẳng định số dòng bằng bước trước và > 0.

### `demo_b_file` (luồng B, file, `:64-143`)
Bảy bước:

| # | task_id | Làm gì | Khẳng định |
|---|---|---|---|
| 1 | `b1_xem_file` | in cỡ 3 file mẫu và 4 dòng đầu `sheets.csv` | không |
| 2 | `b2_nap_hop_le` | `load_files.py --source demo --purge` rồi `--source demo --dir data/samples/demo` | đúng 3 lần `ĐÃ NẠP` |
| 3 | `b3_tu_choi_file_sai` | chép mẫu sang `data/inbox/_demo_b_bad`, cắt cột `status` khỏi `sheets.csv`, nạp (mã thoát 1 hoặc 2 chấp nhận), xóa thư mục | có `TỪ CHỐI`, đếm dòng raw không đổi |
| 4 | `b4_gui_lai_trung` | nạp mẫu lần nữa | 3 lần `BỎ QUA`, số dòng không đổi |
| 5 | `b5_silver` | `dbt run` 8 model (4 adapter + 4 `stg_*`) | số tờ khai raw = silver (`kho='demo'`) |
| 6 | `b6_mart` | `dbt run` 6 model dim/fct/mart | số tờ khai raw = mart |
| 7 | `b7_nhat_ky` | `dbt test` 14 model; in 9 dòng `ingest_log` mới nhất | không |

Cảnh báo quan trọng: bước 2 `--purge` rồi nạp từ `data/samples/demo` GHI ĐÈ cùng các bảng `raw.ext_demo__*` mà DAG thật `ingest_files_demo` dùng. Nếu inbox thật đang chứa bộ khác bộ mẫu, raw sẽ chuyển sang dữ liệu mẫu và chỉ trở lại sau khi inbox đổi và DAG thật chạy. Không có khóa chặn hai bên chạy chồng nhau.

### `demo_e2e` (`demo_dag_e2e.py`)
Schedule `None`. Dùng `TriggerDagRunOperator` chạy tuần tự `demo_a_db_batch -> demo_b_file -> demo_c_cdc -> demo_d_iot`, `conf={"chi_buoc":"tat_ca"}`, `wait_for_completion=True`, `poke_interval=10`, `trigger_rule="all_done"` (một luồng lỗi vẫn chạy tiếp luồng sau), rồi `ket_qua_chung` (`EmptyOperator`, `all_success`) nên đỏ nếu bất kỳ luồng nào lỗi.

Quan sát: các DAG demo và `ingest_files_demo` có trong `airflow dags list`, cột paused = False.

---

# PHẦN B. TOOL THU THẬP VÀ INGEST-API

## B1. Tool `ioc-collector` (`tools/collector/`)

Chạy trên máy đơn vị (Windows/Linux), chỉ dùng stdlib Python >= 3.9.

| File | Vai trò | Dòng |
|---|---|---|
| `ioc_collector.py` | điểm vào: không tham số = GUI; `--check` kiểm kết nối; `--once` quét-gửi một lượt | 56 |
| `collector_core.py` | cấu hình, gọi cổng, chọn file, thử lại | 131 |
| `collector_gui.py` | giao diện tkinter (không đọc chi tiết trong tài liệu này) | 114 |

Tham số dòng lệnh: `--once`, `--check`, `--url`, `--folder`, `--ca` (file `ca.crt` khi cổng HTTPS dùng CA riêng), `--config` (mặc định `<config_dir>/config.json`); mã kích hoạt lấy từ biến `IOC_TOKEN` hoặc `config.json`. `config_dir` = `%APPDATA%\IOCCollector` hoặc `~/.ioc_collector` (`collector_core.py:15-17`); `state.json` cạnh `config.json`.

Mã thoát `--once`: 0 = được nhận hoặc không có gì mới; 1 = có file `rejected`/`quarantined`/thiếu bộ hoặc `staged` mà chưa `complete`; 2 = lỗi cấu hình, mạng, mã (`ioc_collector.py:33-52`).

### Thuật toán `sync` (`collector_core.py:96-131`)

1. `check` = `GET <url>/ingest/v1/me` lấy `source`, `required` (danh sách file hợp đồng), `staged` (file đang chờ trong staging và sha256).
2. `scan(folder)`: đọc mọi `.csv`/`.xlsx` ở thư mục (không đệ quy), bỏ tên bắt đầu `~$` hoặc `.`; tính sha256 từng file.
3. Trạng thái nằm ở `state.json`, khóa `"<url>|<nguồn>"` gồm `delivered` (bộ đã giao thành công) và `refused` (file bị từ chối + sha256).
4. `changed` = có file trong hợp đồng mà sha256 khác bản đã `delivered`.
5. Gửi (`todo`): file đã `refused` với đúng sha256 thì bỏ qua. File ngoài hợp đồng: gửi (cổng sẽ cách ly; vì lần đầu `refused` ghi lại nên mỗi nội dung gửi một lần). File trong hợp đồng: chỉ gửi khi `changed` và cổng chưa giữ đúng bản đó trong staging.
6. `POST /ingest/v1/files`, header `X-File-Name` (quote URL), `X-Sha256`, `Content-Type: application/octet-stream`, `Authorization: Bearer <mã>`.
7. Kết quả: `complete` -> `delivered` = bộ hiện tại; `staged` -> giữ; trạng thái khác -> `refused[tên]=sha`. 401/403 -> ném `GatewayError`, dừng.
8. Nếu `changed` mà thư mục thiếu file hợp đồng -> báo `(bộ file) thiếu bộ`.

Thử lại (`call`, `:40-73`): lỗi mạng hoặc HTTP >= 500, hoặc phản hồi có `"retry": true` (429, 502 và 422 do sha sai/cắt) chờ 2, 4, 8 giây rồi mới `GatewayError`. Timeout mỗi lần 60 giây. Với `localhost`/`127.0.0.1` tool bỏ qua proxy hệ thống. `--ca` hoặc `IOC_CA_FILE` thêm CA vào xác thực TLS (vẫn kiểm tên máy).

### Chỗ khác với `docs/guides/tool-thu-thap-va-cong-nhan-file.md`
Xem mục E.

## B2. `ioc-ingest-api` (`src/ingest_api/`)

Container `ioc-ingest-api`, image `python:3.12-alpine`, chạy `python -u /app/server.py` (`docker-compose.yml`, mục `ingest-api`). Chỉ stdlib, `ThreadingHTTPServer`, nghe `0.0.0.0:$PORT` (mặc định 8000), user 1000:1000, `mem_limit 128m`. Mount: `./src/ingest_api:/app:ro`, `./data:/data`, `./data/contracts:/data/contracts:ro`. Không mở cổng host; chỉ gateway gọi tới (`ingest-api:8000`). Healthcheck `wget http://127.0.0.1:8000/health` mỗi 30 giây.

| Biến | Mặc định | Dùng ở |
|---|---|---|
| `DATA_DIR` | `/data` | `token_store.py:114`, `file_store.py` |
| `INGEST_MAX_MB` | `20` | `server.py:18`; nginx cho phép tới 25 MB (`public-routes.conf:8`) |
| `PORT` | `8000` | `server.py:143` |
| `TZ` | `<+07>-7` (compose) | giờ trong nhật ký |

### Endpoint

| Phương thức, đường dẫn (sau khi gateway cắt `/ingest`) | Xác thực | Trả về |
|---|---|---|
| `GET /health` | không | `{"status":"ok"}` |
| `GET /trang-thai/...` | không (gateway hỏi mật khẩu ở HTTPS) | trang HTML/JSON tình trạng, xem B5 |
| `GET /v1/me` | Bearer | `source, unit, required, staged, max_bytes` |
| `GET /v1/history` | Bearer | tối đa 100 dòng nhật ký gần nhất của nguồn |
| `POST /v1/files` | Bearer | xem bảng mã trả về |

Qua gateway: `/ingest/health`, `/ingest/v1/me`, `/ingest/v1/files`, `/ingest/v1/history`. Lưu ý `/trang-thai/` được gateway proxy riêng chứ không qua `/ingest/`.

### Xác thực (`server.py:37-47`, `token_store.py`)
- Header `Authorization: Bearer <mã>`. Thiếu: 401 "thiếu mã kích hoạt". Không khớp băm: 401 "mã kích hoạt không đúng". Khớp nhưng `revoked`: 403.
- `lookup` băm sha256 mã, duyệt từng bản ghi trong `tokens.json`, so `hmac.compare_digest` (`token_store.py:159-165`). Đọc lại file mỗi request, nên thu hồi có hiệu lực ngay.
- Mã dạng `ioc_` + `token_urlsafe(32)`; id 8 hex; bản ghi `{hash, source, unit, created, revoked}`. File `data/ingest/tokens.json` quyền 0600, chỉ lưu băm. Không có hạn dùng.
- Mỗi mã gắn với MỘT nguồn: file gửi bằng mã đó chỉ vào nguồn đó. "Khóa theo sở" thực chất là mã theo đơn vị (`unit` chỉ là nhãn mô tả), không có cấu trúc sở/ngành.

### Luồng POST `/v1/files` (`server.py:67-139`)

Thứ tự kiểm tra:

| # | Điều kiện | Mã | status | Ghi nhật ký |
|---|---|---|---|---|
| 1 | thiếu hoặc sai `Content-Length` (không số) | 411 | rejected | không |
| 2 | `Content-Length` âm | 400 | rejected | không |
| 3 | mã thiếu/sai | 401 | rejected (POST) | `denied` |
| 4 | mã bị thu hồi | 403 | rejected | `denied` |
| 5 | đường dẫn khác `/v1/files` | 404 | rejected | `rejected` |
| 6 | `safe_name` sai: rỗng, > 150 ký tự, bắt đầu `.`, có `/ \ :` hoặc ký tự điều khiển, khác `basename` | 400 | rejected | `rejected` |
| 7 | đuôi không phải `.csv`/`.xlsx` (không phân biệt hoa thường) | 415 | rejected | `rejected` |
| 8 | `Content-Length` bằng 0 | 400 | rejected | `rejected` |
| 9 | lớn hơn `INGEST_MAX_MB` | 413 | rejected | `rejected` |
| 10 | nhận thiếu byte hoặc sha256 lệch `X-Sha256` | 422 | rejected + `retry:true` | `rejected` |
| 11 | tên file không có trong hợp đồng (so khớp đúng từng ký tự) | 422 | quarantined | `quarantined` + `path` |
| 12 | lỗi ghi đĩa (`OSError`) | 500 | error + gợi ý gửi lại | `error` |
| 13 | nhận, còn thiếu file của bộ | 202 | staged | `staged` |
| 14 | nhận, đủ bộ | 201 | complete | `complete` |

Khi từ chối ở bước 3-9, server `drain` đọc bỏ body (tối đa 2 x `MAX_BYTES`) để proxy nhận được phản hồi (`:98-105`). Lưu ý các request GET chưa xác thực được ghi `denied` với trường `action` (`:56`).

Xử lý nhận (`receive`, `:107-139`): ghi stream vào file tạm `data/ingest/tmp/<ngẫu nhiên>` vừa ghi vừa băm sha256 -> kiểm sha -> `chmod 644` -> hoặc `quarantine` hoặc `accept`; `finally` xóa file tạm nếu còn.

### Vùng chờ và chuyển bộ (`file_store.py`)

| Thư mục | Nội dung |
|---|---|
| `data/ingest/tmp/` | file đang nhận |
| `data/ingest/staging/<nguồn>/` | file hợp lệ đã nhận, chờ đủ bộ (cùng tên file đến sau ghi đè) |
| `data/ingest/quarantine/<nguồn>/` | file ngoài hợp đồng, tên `YYYYmmdd-HHMMSS-<6 số>-<tên>` |
| `data/ingest/archive/<nguồn>/<ts>/` | bộ cũ, giữ `KEEP_ARCHIVES=5` thư mục mới nhất |
| `data/ingest/access.log.jsonl` | nhật ký, một dòng JSON mỗi sự kiện |
| `data/ingest/tokens.json` | kho băm mã |

`accept` (`:81-91`) chạy dưới `threading.Lock`: đặt file vào staging, tính `missing` = file hợp đồng chưa có. Nếu đủ: file thừa trong staging (do hợp đồng đã bỏ file) bị cách ly, rồi `_promote`:
1. `rename(inbox -> archive/<ts>)` nếu inbox cũ tồn tại.
2. `os.utime` mọi file trong staging (mtime mới để sensor chắc chắn thấy).
3. `rename(staging -> inbox)`; lỗi thì trả inbox cũ về chỗ.
4. Xóa archive cũ vượt 5.
Đổi tên thư mục cùng ổ đĩa (mount `./data` chung) nên không có file dở dang trong inbox, nhưng có một khoảnh khắc inbox không tồn tại.

Hợp đồng đọc bằng regex 4 dấu cách (`file_store.py:20-27`) vì image không có PyYAML; tên file có thể bọc nháy đơn/kép hoặc kèm `# comment`.

Nhật ký `access.log.jsonl`: các trường `time` (ISO có múi giờ), `source`, `token_id`, `file`, `bytes`, `sha256`, `status` (`denied, rejected, error, quarantined, staged, complete, token_created, token_revoked`), `reason`, `path` (đường dẫn cách ly), `action` (với GET bị từ chối). Không ghi mã. Quan sát: dòng cuối là `denied` "thiếu mã kích hoạt" và một dòng `token_revoked` 2026-12-11.

### Idempotency và xử lý lỗi
- Tool gửi lại cùng file: ghi đè staging cùng tên, bộ đủ thì lại chuyển và đẩy bộ cũ vào archive (cùng nội dung cũng được chuyển; mtime mới nên DAG chạy lại, loader sẽ `duplicate`).
- Staging KHÔNG có hạn: file chờ bộ lâu ngày vẫn nằm đó và có thể kết hợp với file gửi sau thành "bộ" (xem rủi ro).
- Cổng không kiểm cột/kiểu; kết quả loader chưa trả ngược về tool (`gov.ingest_log`).

## B3. Cấp, liệt kê, thu hồi mã: `scripts/tools/ingest-token.py`

```bash
python3 scripts/tools/ingest-token.py create --source demo --unit "Đơn vị A"   # mã hiện đúng một lần
python3 scripts/tools/ingest-token.py list
python3 scripts/tools/ingest-token.py revoke <id>
```
Chạy trên HOST (dùng `DATA_DIR=<repo>/data`, import trực tiếp `src/ingest_api`, `:12-18`). `create` từ chối nếu `contract_files(source)` rỗng (chưa có hợp đồng hoặc không có dòng `file:`). Ghi nhật ký `token_created`/`token_revoked` vào `access.log.jsonl`. Thu hồi nhiều lần không sao (giữ thời điểm đầu). Mã mất: không khôi phục được, cấp mã mới.

## B4. `scripts/tools/crawl-va-nap.sh`
Không thuộc luồng file đơn vị: crawl `analytics.laocai.gov.vn` rồi `load_crawl.py` tạo `raw.ext_analytics__*`; xem `07-crawl-analytics-chi-tiet.md`.

## B5. Trang trạng thái `/trang-thai/` (qua ingest-api)
`status_page.py`: tệp tĩnh `index.html, style.css, app.js, render.js` (danh sách trắng) và hai JSON `trang-thai.json`, `may-chu.json` đọc từ `DATA_DIR/status/trang_thai.json` và `may-chu.json`. Thiếu file thì trả `{}` mã 200. Header `Cache-Control: no-store`. Dữ liệu do DAG `trang_thai_he_thong` (có trong `airflow dags list`) và `scripts/tools/om-export-host-status.py` ghi (theo docstring `status_page.py:3`).

---

# PHẦN C. GATEWAY NGINX

## C1. Triển khai

- Container `ioc-gateway`, image `nginx:1.30.6-alpine`, `mem_limit 64m`, `restart: unless-stopped`; mount cả thư mục `./infra/gateway` -> `/etc/nginx:ro` (mount thư mục để editor đổi inode không làm container mất file) (`docker-compose.yml`, mục `gateway`).
- Cổng host quan sát bằng `docker port ioc-gateway`: `8081/tcp -> 127.0.0.1:8090`, `8444/tcp -> 127.0.0.1:8490`. Biến `.env`: `GATEWAY_PORT` (8090), `GATEWAY_HTTPS_PORT` (8490), `GATEWAY_BIND` (127.0.0.1; đặt `0.0.0.0` để máy khác vào), `GATEWAY_UI_PASSWORD`.
- Healthcheck compose: `wget -qO- http://127.0.0.1:8081/health` mỗi 30 giây, 3 lần thử, `depends_on postgres healthy`. `worker_processes 1`, `worker_connections 512` (`nginx.conf:4-5`).

## C2. Bản đồ server và route

```mermaid
flowchart LR
    subgraph Host
        H1["127.0.0.1:8090"]
        H2["GATEWAY_BIND:8490"]
    end
    subgraph GW["ioc-gateway"]
        S81["http 8081<br/>realm off, không mật khẩu"]
        S444["https 8444<br/>realm IOC Lao Cai"]
        S80["http 8080<br/>mạng docker, realm off"]
        T5432["stream 5432"]
        T5442["stream 5442"]
    end
    H1 --> S81
    H2 --> S444
    S81 & S444 & S80 --> PR["public-routes.conf<br/>/ingest/ /video/ /trang-thai/ /health"]
    S80 --> IOT["/iot-partner/ -> iot.ccam.io.vn"]
    S80 --> NS["/nginx-status chỉ 127.0.0.1"]
    PR --> ING["ingest-api:8000"]
    PR --> MTX["mediamtx:8888"]
    T5432 --> PG["postgres:5432"]
    T5442 --> SB["cdc-sandbox:5432"]
    TR["Trino catalog src_ioc"] --> T5432
    DBZ["Debezium sandbox"] --> T5442
    POL["iot-poller"] --> S80
```

### Bảng server

| Server | Listen | Include | Thêm | Nguồn |
|---|---|---|---|---|
| HTTP host | 8081 (`127.0.0.1:8090`) | `server-common` + `public-routes`; `$gw_realm off` | `location / { return 404; }` | `nginx.conf:66-72` |
| HTTP docker | 8080 | như trên | `/iot-partner/`, `/nginx-status`, `location /` 404 | `:75-107` |
| HTTPS | 8444 ssl (`:8490`) | như trên; `$gw_realm "IOC Lao Cai"` | `location /` 404 | `https-server.conf:1-16` |
| Stream DB | 5432 | | allow 172.16/12, 192.168/16, 10/8, deny all; `proxy_pass postgres:5432`; connect timeout 5s | `nginx.conf:13-21` |
| Stream CDC sandbox | 5442 | | như trên; phân giải động qua `resolver 127.0.0.11`; `proxy_timeout 1h` | `:24-35` |

### Bảng route (`public-routes.conf`)

| Route | Phương thức | Upstream | Xác thực | Hạn mức | Khác |
|---|---|---|---|---|---|
| `/ingest/` | GET, HEAD, POST (khác: 405) | `ingest-api:8000`, bỏ tiền tố `/ingest` | Bearer, do ingest-api kiểm | `ip_ingest` 10 r/s burst 20; `token_ingest` 5 r/s burst 15 (cả hai `nodelay`) | `client_max_body_size 25m`, `client_body_timeout 60s`, `proxy_read_timeout 60s` (`:5-17`) |
| `/video/` | GET, HEAD, OPTIONS | `mediamtx:8888` (HLS), bỏ tiền tố `/video` | `auth_basic $gw_realm`, file `secrets/htpasswd` | `ip_video` 60 r/s burst 120 | xóa header `Authorization` trước khi chuyển; viết lại `Location` và cookie path về `/video/`; `proxy_buffering off` (`:20-36`) |
| `/trang-thai` | | | | | 301 -> `/trang-thai/` (`:39`) |
| `/trang-thai/` | GET, HEAD | `ingest-api:8000` | `auth_basic $gw_realm` | `ip_page` 10 r/s burst 30 | `proxy_read_timeout 15s`, xóa `Authorization` (`:40-51`) |
| `/health` | mọi | trả `200 ok` text | không | không | `access_log off` (`server-common.conf:20`) |
| `/iot-partner/` | mọi | `https://iot.ccam.io.vn/v1/open/...` | allow 3 dải riêng, deny all; khóa đối tác `X-Partner-Key` chuyển nguyên | không | chỉ server 8080; `proxy_ssl_verify on`, CA hệ thống, depth 3; connect 5s, read 30s (`nginx.conf:83-101`) |
| `/nginx-status` | | `stub_status` | chỉ 127.0.0.1 trong container | | chỉ server 8080, `access_log off` (`:104`) |
| mọi route khác | | | | | 404 JSON |

Các giá trị `$ingest_upstream`, `$video_upstream`, `$status_upstream` đặt qua biến + `resolver 127.0.0.11 valid=10s` để Nginx khởi động được dù dịch vụ phía sau chưa chạy; khi đó trả 502 JSON.

Các cổng/đường dẫn quan sát (2026-12-21): `GET 8090/health` 200 `ok`; `/ingest/health` 200 `{"status": "ok"}`; `/ingest/v1/me` không mã 401; `/trang-thai/` qua 8090 200 không mật khẩu; `DELETE /ingest/v1/files` 405; HTTPS `/trang-thai/` không mật khẩu 401 kèm `WWW-Authenticate: Basic realm="IOC Lao Cai"`; `/video/kt1/index.m3u8` qua 8090 trả 302 (do MediaMTX, chưa xác minh đích).

## C3. Xác thực

| Lớp | Áp ở | Cơ chế | Dữ liệu |
|---|---|---|---|
| Mật khẩu trang/video | HTTPS 8444 (`$gw_realm` = "IOC Lao Cai") | `auth_basic` + `secrets/htpasswd` (user `ioc`, băm apr1) | mật khẩu = `GATEWAY_UI_PASSWORD` trong `.env`, script sinh nếu thiếu |
| Mã đơn vị | `/ingest/` | Bearer do ingest-api kiểm (B2) | `data/ingest/tokens.json` |
| Khóa đối tác | `/iot-partner/` | `X-Partner-Key` đi nguyên xuống đối tác, gateway không kiểm | poller giữ khóa |
| Danh sách IP | stream 5432/5442, `/iot-partner/` | `allow` 3 dải riêng, `deny all` | |
| HTTP host 8090, docker 8080 | | không mật khẩu (`auth_basic off`) vì chỉ nghe localhost / mạng docker | |

Phản hồi 401 của `auth_basic` và 403 của `deny` là trang HTML mặc định của Nginx, KHÔNG phải JSON (không có `error_page` cho 401/403). Quan sát `Content-Type: text/html` ở 401 HTTPS.

## C4. Hạn mức (`nginx.conf:55-63`, `public-routes.conf`, `server-common.conf:7`)

| Vùng | Khóa | Tốc độ | Bộ nhớ | Dùng ở | Burst |
|---|---|---|---|---|---|
| `ip_ingest` | `$binary_remote_addr` | 10 r/s | 5 MB | `/ingest/` | 20 |
| `token_ingest` | `$http_authorization` (nguyên chuỗi `Bearer ...`) | 5 r/s | 5 MB | `/ingest/` | 15 |
| `ip_video` | `$binary_remote_addr` | 60 r/s | 5 MB | `/video/` | 120 |
| `ip_page` | `$binary_remote_addr` | 10 r/s | 5 MB | `/trang-thai/` | 30 |
| `conn_ip` | `$binary_remote_addr` | `limit_conn conn_ip 40` | 5 MB | mọi server HTTP | 40 kết nối |

Chung: `limit_req_status 429`, `limit_conn_status 429`, `limit_req_log_level warn`. Tất cả `nodelay`: vượt burst bị 429 ngay, không xếp hàng. Khóa rỗng không áp dụng vùng (không gửi `Authorization` thì `token_ingest` bỏ qua, còn vùng IP vẫn áp dụng), ghi chú ở `nginx.conf:55`. "Theo mã đơn vị" nghĩa là theo nguyên chuỗi header `Authorization`, nên đổi mã = khóa mới; mỗi mã có hạn mức riêng.

Nhận xét: quan sát nhật ký, mọi request từ host qua `127.0.0.1:8090` hiện với `client` = `172.26.0.1` (IP gateway của mạng docker), nên hạn mức IP và `limit_conn` đếm chung cho toàn bộ truy cập từ máy chủ. Với client ở máy khác qua 8490 chưa quan sát; có thể cũng bị NAT thành một IP tùy chế độ chuyển cổng (chưa xác minh).

## C5. Nhật ký

- HTTP (`nginx.conf:46-53`) ra `/dev/stdout`, định dạng `gw_json` (`escape=json`), một dòng mỗi yêu cầu. Trường: `time` (ISO8601), `type` ("http"), `request_id`, `client`, `scheme`, `method`, `path` (đã CẮT query string nhờ `map $request_uri $log_path`), `status`, `bytes` (body_bytes_sent), `duration` (request_time, giây), `upstream` (địa chỉ), `upstream_status`, `user` (remote_user của basic auth), `agent`.
- Stream (`:8-10`): `gw_tcp`: `time`, `type` ("tcp"), `client`, `port` (server_port), `upstream`, `status`, `in` (bytes_received), `out` (bytes_sent), `duration` (session_time).
- KHÔNG ghi header `Authorization`, `X-Partner-Key`, query string. Bộ kiểm thử xác nhận không thấy mã và mật khẩu trong log (C9).
- `/health` và `/nginx-status` tắt log (`access_log off`).
- `X-Request-ID` (= `$request_id`) được thêm vào phản hồi (`server-common.conf:6`) và chuyển xuống upstream (`proxy-common.conf:8`), dùng để đối chiếu với `access.log.jsonl` (ingest-api không ghi request_id vào file đó, chỉ tool có thể ghi lại header).
- Header bảo mật mọi phản hồi (`always`): `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN`, `Referrer-Policy: no-referrer`. `server_tokens off` và `proxy_hide_header Server`. Không bật HSTS (chứng chỉ tự ký).

## C6. Lỗi JSON và healthcheck

`error_page` (trong `server-common.conf`) trả `application/json; charset=utf-8`:

| Mã | Nội dung `reason` | `status` | `retry` |
|---|---|---|---|
| 404 | không có đường dẫn này | rejected | |
| 405 | phương thức không được phép | rejected | |
| 413 | file quá lớn | rejected | |
| 429 | gửi quá nhiều yêu cầu, thử lại sau | rejected | true |
| 502, 503, 504 | dịch vụ phía sau chưa sẵn sàng | error | true |

Tool thu thập tự thử lại khi có `retry:true` hoặc 5xx. Mã khác (401, 403) do Nginx hoặc ingest-api tự trả. 401 từ ingest-api là JSON; 401 từ `auth_basic` là HTML.

Healthcheck: `GET /health` trả `ok\n` từ chính Nginx (không chứng minh ingest-api còn sống); `GET /ingest/health` đi tới ingest-api và chứng minh upstream sống.

## C7. Proxy DB Postgres (stream) và API đối tác

- `:5432` -> `postgres:5432` (DB nguồn `ioc_laocai`). Trino đọc qua `jdbc:postgresql://gateway:5432/ioc_laocai` (`infra/trino/etc/catalog/src_ioc.properties:3`). Xác thực vẫn do Postgres. Tên `postgres` phân giải lúc nginx khởi động nên gateway phụ thuộc `postgres` healthy.
- `:5442` -> `cdc-sandbox:5432` (profile `cdc`), phân giải động; Trino catalog `src_cdc_sandbox` và connector `infra/cdc/connectors/debezium-source-cdc-sandbox.json` đi qua đây. Connector thật `debezium-source-cdc-ioc.json` dùng thẳng host `postgres` (không qua gateway).
- Cả hai chỉ cho dải riêng 172.16/12, 192.168/16, 10/8; cổng không publish ra host.
- `/iot-partner/` chuyển `http://gateway:8080/iot-partner/<x>` thành `https://iot.ccam.io.vn/v1/open/<x>`; `iot-poller` đặt `API_BASE_URL: http://gateway:8080/iot-partner` (`docker-compose.yml:478`). Xác thực TLS đối tác bật (`proxy_ssl_verify on`).

## C8. Chứng chỉ: `scripts/setup/generate-gateway-certs.sh`

```bash
bash scripts/setup/generate-gateway-certs.sh                       # localhost, 127.0.0.1
bash scripts/setup/generate-gateway-certs.sh ioc.laocai.local 10.1.2.3   # thêm tên/IP máy chủ
docker compose --profile lakehouse up -d --no-deps gateway
```

| Bước | Hành vi |
|---|---|
| CA | Chỉ tạo khi chưa có `secrets/ca.key`: RSA 3072, 3650 ngày, `CN=IOC Lao Cai Gateway CA` |
| Chứng chỉ máy chủ | LUÔN cấp lại: khóa RSA 2048 mới, `CN=ioc-gateway`, 825 ngày, SAN gồm `localhost`, `127.0.0.1` và các đối số (IP nếu khớp `^[0-9.]+$`, còn lại DNS), `serverAuth` |
| Mật khẩu | Đọc `GATEWAY_UI_PASSWORD` từ `.env`; chưa có thì `openssl rand -hex 12` và THÊM vào `.env`; ghi `secrets/htpasswd` dạng `ioc:<apr1>` |
| Bật HTTPS | ghi `secrets/enable-https.conf` = `include /etc/nginx/https-server.conf;` |

`nginx.conf:110` include `secrets/enable-https*.conf`; chưa có thì không có cổng HTTPS nhưng gateway vẫn chạy. TLS 1.2 và 1.3, `ssl_session_cache shared:SSL:5m`, timeout 1 giờ (`https-server.conf`).

Quan sát (chỉ đọc cert): `server.crt` hết hạn 2029-03-15 (GMT), `ca.crt` hết hạn 2036-12-08; SAN hiện chỉ `localhost` và `127.0.0.1`. `htpasswd` có đúng một user `ioc`. Quyền: `ca.key`, `server.key` 0600.

## C9. Bộ kiểm thử `scripts/tests/test-gateway.sh` (28 ca)

Chạy: `bash scripts/tests/test-gateway.sh`. Nạp `.env`, dùng `H=http://127.0.0.1:${GATEWAY_PORT}`, `S=https://127.0.0.1:${GATEWAY_HTTPS_PORT}`, CA `infra/gateway/secrets/ca.crt`. Tạo một mã thử (nguồn `demo`, đơn vị "KIEM THU GATEWAY") rồi thu hồi ở cuối. Đầu ra `ĐẠT/LỖI`, mã thoát khác 0 nếu có lỗi. Cần HTTPS đã bật và `GATEWAY_UI_PASSWORD`.

| # | Nhóm | Ca (kỳ vọng) |
|---|---|---|
| 1 | Cơ bản | `/health` qua HTTP: 200 |
| 2 | | `/health` qua HTTPS tin đúng CA: 200 |
| 3 | | HTTPS không tin CA: curl mã 60 (chứng chỉ không xác thực được) |
| 4 | | TLS 1.1 bị từ chối |
| 5 | | đường dẫn lạ `/khong-co`: 404 |
| 6 | | lỗi 404 trả JSON có `"reason"` |
| 7 | | `/iot-partner/x` trên 8090: 404 (không mở ra ngoài) |
| 8 | | `/nginx-status` trên 8090: 404 |
| 9 | Header | có `X-Content-Type-Options: nosniff` |
| 10 | | có `X-Request-ID` |
| 11 | | không lộ phiên bản Nginx (`Server: nginx/x.y`) |
| 12 | Xác thực | `/ingest/v1/me` không mã: 401 |
| 13 | | mã sai: 401 |
| 14 | | mã đúng qua HTTPS: 200 |
| 15 | | `ioc_collector.py --check --url $S --ca $CA`: mã thoát 0 |
| 16 | | `/trang-thai/` HTTPS không mật khẩu: 401 |
| 17 | | sai mật khẩu: 401 |
| 18 | | đúng mật khẩu: 200 |
| 19 | | `/trang-thai/` HTTP trên máy: 200 |
| 20 | | `/video/kt1/index.m3u8` HTTPS không mật khẩu: 401 |
| 21 | Chặn lạm dụng | `DELETE /ingest/v1/files`: 405 |
| 22 | | `POST /trang-thai/`: 405 |
| 23 | | file 27 MB: 413 |
| 24 | | 80 request đồng thời: có ít nhất một 429 |
| 25 | | sau `revoke` (chờ 3 giây): 403 |
| 26 | Nhật ký | log 3 phút gần nhất là JSON có `request_id` (> 5 dòng) |
| 27 | | log KHÔNG chứa mã đơn vị |
| 28 | | log KHÔNG chứa mật khẩu |

Ghi chú: ca 24 có thể bị 429 do `limit_conn 40` chứ không chỉ do `limit_req`. Ca 15 ghi cấu hình thử ở `/tmp/gw-test/config.json`. Chưa chạy lại bộ kiểm trong lần viết tài liệu này (script tạo/thu hồi mã, ghi `access.log.jsonl`).

---

# PHẦN D. RUNBOOK

Đã tách sang [05b-runbook-nap-file-va-gateway.md](05b-runbook-nap-file-va-gateway.md): D1 file bị từ chối, D2 sensor kẹt, D3 chứng chỉ hết hạn, D4 đổi hạn mức, D5 xem log gateway, D6 cấp/thu hồi mã.

# E. Chỗ mã khác tài liệu cũ

| Tài liệu cũ | Điều đọc từ mã |
|---|---|
| `tool-thu-thap-va-cong-nhan-file.md`, mục "Giới hạn": "Chưa TLS, chỉ nghe ở 127.0.0.1" | Đã có HTTPS 8444 -> host 8490 với TLS 1.2/1.3 và cổng bind theo `GATEWAY_BIND` (mặc định `127.0.0.1`) |
| Cùng mục: "Chưa giới hạn tần suất" | Có `limit_req`/`limit_conn` (C4) |
| Bảng cổng ghi 8090 chỉ có `/health`, `/ingest/`, `/video/`; `gateway:8080` thêm `/iot-partner/`, `/api/` | 8090 còn có `/trang-thai/`; không có route `/api/` nào trong `nginx.conf`/`public-routes.conf` |
| Bảng mã trả về chỉ liệt kê 201, 202, 422, 401/403, 400/413/415 | Còn 405 (Nginx), 411 (thiếu Content-Length), 429, 500, 502/503/504 |
| `gateway.md` mục "KHÔNG đi qua gateway": CDC nối thẳng `postgres:5432` | Đúng với connector `ioc`; connector sandbox `debezium-source-cdc-sandbox.json` đi qua `gateway:5442` |
| `gateway.md`: "Xem video camera (9 camera)" so với `tool-thu-thap...`: path `kt1..kt4, cl1, cl2` (6) | Chưa xác minh số camera thực tế (không đọc cấu hình MediaMTX) |
| `tool-thu-thap...`: thêm nguồn mới chỉ cần hợp đồng + model dbt `ext_<nguồn>__*` | Còn phải khai bảng raw trong `raw/_sources_external.yml` (adapter dùng `source('raw_ext', ...)`) |
| Docstring `load_files.py:8-11` mô tả "log rejected" đủ trường hợp | Không đủ: lỗi mã hóa, thiếu sheet, kiểu lạ làm loader văng ngoại lệ, không ghi `ingest_log` |
| Mô tả "cách ly file lạ/sai" ở nhiều nơi | Chỉ file tên ngoài hợp đồng bị cách ly (ingest-api); file sai nội dung nằm lại inbox |
| Hợp đồng "linh hoạt bên trong, chặt ở biên": `numeric` nhận dấu phẩy | Silver demo chỉ chuyển số dạng chấm (`ext_demo__bieu_so_lieu.sql`) |

# F. Điểm cần lưu ý và rủi ro

1. Ghi raw không nguyên tử: `create or replace table` rồi `INSERT` nhiều lô, mỗi dòng mang `_sha256`. Nếu lỗi giữa chừng, lần retry thấy `max(_sha256)` trùng và coi là `duplicate`, task xanh dù bảng thiếu dòng. Đề xuất (không làm trong tài liệu này): kiểm `count(*)` hoặc ghi vào bảng tạm rồi đổi tên.
2. Không có giao dịch xuyên thực thể: `forms` mới + `sheets` cũ có thể cùng tồn tại trong raw sau một lần nạp một phần; dbt bị chặn nên silver giữ bản trước.
3. Sensor ghi Variable trước khi nạp: file bị loader từ chối KHÔNG tự chạy lại, phải đổi file hoặc xóa Variable (docstring và `tool-thu-thap` cũng nêu).
4. Retry task `load_files` 2 lần là vô ích với lỗi hợp đồng (không đổi) và nhân 3 dòng `rejected` mỗi lần; các lỗi thoáng qua của Trino thì được phục hồi (nhưng xem rủi ro 1).
5. `demo_b_file` ghi đè raw của DAG thật `ingest_files_demo` (cùng `ext_demo__*`), không có khóa chống chạy chồng.
6. Staging không có thời hạn: file gửi dở từ nhiều tuần trước vẫn được ghép với file mới thành "bộ" hợp lệ; không có công cụ dọn staging tự động.
7. Cơ chế "đổi tên thư mục" có khoảnh khắc `inbox/<nguồn>` không tồn tại; loader đang chạy dở có thể báo "không thấy file" cho các thực thể sau (`docs` cũ đã nêu rủi ro trộn bộ).
9. `/video/` và `/trang-thai/` qua HTTP 8090 không hỏi mật khẩu (thiết kế dev, chỉ localhost). Khi đặt `GATEWAY_BIND=0.0.0.0` chỉ nên mở 8490.
10. Hạn mức IP và `limit_conn` đếm theo IP mà gateway nhìn thấy; từ host là `172.26.0.1` chung, có thể bóp client hợp lệ hoặc không phân biệt client thật.
11. `token_ingest` khóa theo nguyên chuỗi `Authorization`: kẻ tấn công đổi chuỗi mã sai liên tục sinh khóa mới trong vùng nhớ 5 MB (chỉ bị `ip_ingest` chặn). Mã không có hạn dùng.
12. Mã kích hoạt lưu rõ trong `config.json` trên máy đơn vị (README tool đã cảnh báo); CA riêng chung cho mọi đơn vị, `ca.key` nằm trong cây thư mục dự án (đã loại khỏi commit theo comment script).
14. Hợp đồng có kiểu `date` chỉ kiểm hình dạng; ngày sai (`2026-13-45`) qua cổng loader nhưng làm `date(period)` trong adapter dbt lỗi, task `dbt_build_downstream` đỏ.
15. ingest-api đọc toàn bộ `access.log.jsonl` mỗi lần `GET /v1/history` (`file_store.py:100-105`) và băm lại mọi file staging mỗi `GET /v1/me` (`:44-48`): chậm dần khi log lớn (không có xoay vòng).

# G. Chưa xác minh

- Nguyên nhân các run `failed` của `ingest_files_demo` (34 run; run cuối 2026-12-17 là sensor bị mất kết nối/khởi động lại?). Chưa đọc log task.
- `cast('...T..' as timestamp(6))` với chuỗi `YYYY-MM-DDTHH:MM` hoặc không giây trong Trino (kiểu `timestamp` của hợp đồng rộng hơn).
- Hành vi `create or replace table` khi header sau chuẩn hóa trùng tên hoặc rỗng.
- `entrypoint.sh` tạo pool `dbt_heavy` (comment ở `ioc_lakehouse_common.py:55-56`); chưa mở file.
- Macro `gov_setup` (`gov-setup.sql`) và nội dung DAG `trang_thai_he_thong`: chỉ dựa vào docstring/comment.
- `collector_gui.py` (giao diện) chưa đọc.
- Số camera/path thực tế của MediaMTX (9 hay 6) và vì sao `/video/kt1/index.m3u8` trả 302.
- Client ở máy khác qua cổng 8490 có hiện đúng IP thật hay bị NAT (ảnh hưởng hạn mức IP).
- Bộ `test-gateway.sh` chưa chạy lại trong lần viết (có ghi tác dụng phụ: tạo/thu hồi mã, dòng log).
- Việc reload Nginx khi đổi kích thước `limit_req_zone` (kiến thức chung, chưa thử).
- Cách `airflow tasks clear` / clear run để gỡ run kẹt (chưa chạy thử).
