# Pipeline 01: batch đêm, chặng nạp raw (13 DAG `ingest_raw_*`)

Tài liệu chi tiết cho chặng đầu của batch đêm: kéo dữ liệu từ DB nghiệp vụ IOC (qua gateway, catalog Trino `src_ioc`) vào tầng `iceberg.raw`. Không lặp lại tổng quan; xem [tong-quan-cac-pipeline.md](../tong-quan-cac-pipeline.md) cho bức tranh chung. Mọi khẳng định kèm nguồn `đường/dẫn:dòng` (đường dẫn tính từ gốc repo `/home/thanh/UAT_cmc`). Các số liệu "đo thực tế" lấy bằng lệnh chỉ đọc ngày 21/12/2026.

## 1. Bản đồ chặng và phạm vi

```mermaid
flowchart LR
  PG[("Postgres nguồn ioc_laocai")] --> GW["gateway:5432"]
  GW --> SRC["Trino catalog src_ioc (role dwh_reader, chỉ đọc)"]
  SRC --> CHK["kiem_tra_nguon (PythonOperator, pool dbt_heavy)"]
  CHK --> RAW["raw.* (Cosmos: 1 task = 1 lệnh dbt run cho 1 model)"]
  SRC --> RAW
  RAW -->|post_hook| REC[("iceberg.gov.recon_result")]
  RAW --> DONE["cong_bo_raw (EmptyOperator, phát Asset)"]
  DONE -->|đủ 13 Asset| CORE["core_silver_dwh"]
  REC -->|kiem_tra_doi_chieu| CORE
```

Trong phạm vi: 13 DAG `ingest_raw_*`, task `kiem_tra_nguon`, cấu hình chung Airflow/Cosmos, cách phân model vào DAG, bộ sinh model raw, 3 cách nạp, đối chiếu `recon`, bảng `gov.*`. Ngoài phạm vi (xem file khác): `core_silver_dwh`, `mart_*`, CDC liên tục Debezium (chỉ nêu phần model `raw_cdc_state_*` nằm trong DAG `ingest_raw_cdc_ioc`).

## 2. Cấu hình chung (`ioc_lakehouse_common.py`)

| Thành phần | Giá trị / hành vi | Nguồn |
|---|---|---|
| Múi giờ, `start_date` | `Asia/Ho_Chi_Minh`, 01/12/2026; `catchup=False` | `src/airflow/dags/ioc_lakehouse_common.py:17-18`; `lakehouse_ingest_raw.py:44` |
| Lịch | biến `LAKEHOUSE_CRON`, mặc định `0 2 * * *` (02:00 VN) | `lakehouse_ingest_raw.py:44`; `docker-compose.yml:293` |
| Số run đồng thời | `max_active_runs=1` mỗi DAG | `lakehouse_ingest_raw.py:44` |
| Số task đồng thời mỗi DAG | `AIRFLOW__CORE__MAX_ACTIVE_TASKS_PER_DAG=2`; `PARALLELISM=6` | `docker-compose.yml:266-267` |
| Pool | `dbt_heavy` = 2 slot, tạo idempotent mỗi lần container khởi động | `src/airflow/entrypoint.sh:17`; `ioc_lakehouse_common.py:56`; đo bằng `airflow pools list`: `dbt_heavy | 2` |
| Retry | `retries=2`, `retry_delay=30s` (tổng 3 lần chạy) | `ioc_lakehouse_common.py:53` |
| Callback lỗi | `alert_on_failure`: ghi log `PIPELINE LỖI` + POST JSON `{dag, task, run_id, try_number, error[:1000]}` tới `ALERT_WEBHOOK_URL` nếu đặt (timeout 10 giây, lỗi gửi chỉ ghi log) | `ioc_lakehouse_common.py:37-49` |
| Cosmos project | `dbt_project_path=/opt/dbt` (biến `DBT_PROJECT_DIR`), `manifest_path=<project>/target/manifest.json`, `project_name=ioc_lakehouse` | `ioc_lakehouse_common.py:19,25-29` |
| Cosmos profile | profile `ioc_lakehouse`, target `dev`, file `/opt/dbt/profiles.yml` | `ioc_lakehouse_common.py:30-33` |
| Cosmos execution | `ExecutionConfig(dbt_executable_path=DBT_BIN)`, `DBT_BIN` mặc định `/opt/venv/bin/dbt` (venv riêng, tách khỏi constraints Airflow) | `ioc_lakehouse_common.py:20,34` |
| Operator args | `append_env=True` (kế thừa env container, kể cả mật khẩu Trino), `install_deps=False`, `pool=dbt_heavy` | `ioc_lakehouse_common.py:58` |
| dbt profile | Trino, `method: ldap` (basic auth), user `dbt`, HTTPS, cert `/certs/trino-cert.pem`, `database: iceberg`, `schema: raw`, `threads: 2` | `src/dbt_lakehouse/profiles.yml` |

Biến môi trường container `ioc-airflow` liên quan (chỉ tên, không in giá trị bí mật; `docker-compose.yml:262-296`):

| Biến | Mặc định / ghi chú | Dùng ở |
|---|---|---|
| `LAKEHOUSE_CRON` | `0 2 * * *` | lịch 13 DAG raw |
| `SOURCE_MAX_DROP_PCT` | `20` (đọc bằng `os.getenv` trong script kiểm tra; không khai trong compose, nên dùng mặc định trong mã) | `lakehouse_source_check.py:37` |
| `TRINO_HOST` / `TRINO_PORT` / `TRINO_CERT` | `trino` / `8443` / `/certs/trino-cert.pem` | script kiểm tra và dbt |
| `TRINO_DBT_PASSWORD` | bắt buộc (compose báo lỗi nếu thiếu) | script kiểm tra (`os.environ[...]`, `:30`), `profiles.yml` |
| `DBT_PROJECT_DIR`, `DBT_BIN`, `TOOLS_PYTHON` | `/opt/dbt`, `/opt/venv/bin/dbt`, `/opt/venv/bin/python` | `ioc_lakehouse_common.py:19-21` |
| `ALERT_WEBHOOK_URL` | rỗng mặc định (`docker-compose.yml:296`); tài liệu cũ ghi "chưa cấu hình" | `alert_on_failure` |

Hệ quả cần nhớ: pool 2 slot dùng chung cho TẤT CẢ task Cosmos và `kiem_tra_nguon` của cả 13 DAG; 13 DAG cùng chạy lúc 02:00 sẽ xếp hàng chờ slot. Ví dụ đo thực tế (run `scheduled__2026-12-20T19:00:00+00:00` của `ingest_raw_skhcn`): `kiem_tra_nguon` xong lúc 02:05:08Z nhưng task model `raw_skhcn__so_lieu_run` chỉ bắt đầu lúc 02:29:42Z, tức xếp hàng khoảng 24 phút; bản thân lệnh dbt chạy 2,29 giây (log `task_id=raw.raw_skhcn__so_lieu_run`). Cũng ở ví dụ đó run bắt đầu 02:05Z (09:05 VN) so với lịch 02:00 VN (19:00Z); lý do trễ chưa xác minh (không có dữ liệu trong phạm vi đã đọc).

## 3. Cách phân model vào 13 DAG (`lakehouse_dag_groups.py`, `lakehouse_assets.py`)

### 3.1 Quy tắc

- Danh sách node lấy từ `manifest.json` (`MANIFEST`, `lakehouse_dag_groups.py:12`); loại mọi node có tag `crawl` hoặc phụ thuộc node `crawl` (`:25-28`). Tức nhánh crawl không vào batch đêm.
- `dag_of(node)` (`:31-50`), phần liên quan raw:
  - đường dẫn `models/raw/cdc/` -> `ingest_raw_cdc_ioc` (`:37-38`);
  - tên bắt đầu `raw_bieu_so_lieu__`, `raw_bieu_cot`, `raw_bieu_danh_muc` -> `ingest_raw_bieu_phang` (`:40-41`);
  - còn lại trong `models/raw/generated/` -> `ingest_raw_<schema nguồn>` với `<schema>` = phần tên model giữa `raw_` và `__` đầu tiên bằng regex `raw_([a-z0-9_]+?)__` (`:42-43`). Model raw nằm ngoài `generated/` và không thuộc 2 nhóm trên trả `None` (chưa phân loại; script `scripts/tools/check-dag-coverage.py` sẽ báo lỗi theo docstring `:4`, tôi chưa chạy script đó).
- Model bị `enabled=false` không có trong manifest nên không vào DAG nào (ví dụ 4 bảng `public.report_{form,sheet,row,cell}` khi `cdc_enabled: true`, xem 5.1).
- Chuẩn Asset (`lakehouse_assets.py:7-11`): mỗi DAG raw phát `Asset("lakehouse/raw/<hậu tố sau ingest_raw_>")` ở task `cong_bo_raw`; `core_silver_dwh` có lịch = danh sách đủ Asset của MỌI DAG raw (`src/airflow/dags/lakehouse_core.py:21-25`). Vì vậy 13 DAG phải cùng phát thì core mới chạy; một nhóm lỗi thì core đứng chờ (xem 9).
- Lý do tách theo schema nguồn: một nguồn hỏng không chặn nạp nguồn khác (docstring `lakehouse_ingest_raw.py:3-4`) và giảm kích thước đồ thị task mỗi DAG. Lý do "13" là kết quả cơ học của quy tắc trên: 11 schema nguồn + `bieu_phang` + `cdc_ioc` (không có tài liệu thiết kế riêng giải thích con số này; chưa xác minh ý đồ khác).
- Nhãn `chua_dung_o_tang_sau`: model raw mà không model nào phía sau `ref` tới (`unused_raw_models`, `:96-100`). Vẫn nạp bình thường; chỉ dùng cho doc DAG và tag `co_model_chua_dung` (`lakehouse_ingest_raw.py:41-43,48`).

### 3.2 Danh sách đầy đủ nhóm -> model -> bảng nguồn (đo bằng `lakehouse_dag_groups.grouped()` trong container)

Tổng 104 model (66 model mang nhãn chưa dùng ở tầng sau). Alias bảng đích là `raw.<schema>__<bảng>` (`generate-dbt-lakehouse-raw.py:107`); tên model là `raw_` + alias.

| DAG | Số model (chưa dùng) | Nguồn (`src_ioc.<schema>`) -> bảng raw |
|---|---|---|
| `ingest_raw_public` | 26 (18) | `public`: `access_daily`, `aspnetroles`, `aspnetuserroles`, `aspnetusers`, `audit_record`, `auth_session`, `background_job_run`, `dl_bo`, `dl_canh_bao`, `dl_chi_tieu`, `dl_don_vi`, `dl_gia_tri`, `ioc_permission_group`, `ioc_site`, `ioc_xa`, `org_position`, `org_title`, `org_unit`, `platform_tenant`, `report_cell_change`, `report_chuoi_duyet`, `report_form_acl`, `report_form_phien_ban`, `report_han_nop`, `report_version`, `user_org_unit` (mỗi bảng -> `raw.public__<bảng>`) |
| `ingest_raw_khcnbc` | 6 (4) | `khcnbc`: `report_cell`, `report_cell_change`, `report_form`, `report_row`, `report_sheet`, `report_version` |
| `ingest_raw_phuonglaocai` | 6 (4) | như trên cho schema `phuonglaocai` |
| `ingest_raw_snnmt` | 6 (4) | như trên cho `snnmt` |
| `ingest_raw_syt` | 6 (4) | như trên cho `syt` |
| `ingest_raw_xatranyen` | 6 (4) | như trên cho `xatranyen` |
| `ingest_raw_tinh_uy` | 13 (12) | `tinh_uy`: `don_vi`, `fact_data_model`, `tu_bao_cao`, `tu_chi_tieu`, `tu_chi_tieu_loai_ky`, `tu_giao_chi_tieu`, `tu_ke_hoach`, `tu_ky`, `tu_lien_ket_stc`, `tu_nhom`, `tu_so_lieu`, `tu_van_ban`, `tu_van_ban_chi_tieu` |
| `ingest_raw_skhcn` | 5 (3) | `skhcn`: `chi_tieu`, `ke_hoach`, `nhom`, `phan_cong`, `so_lieu` |
| `ingest_raw_ioc_dieu_hanh` | 3 (1) | `ioc_dieu_hanh`: `danh_muc`, `nhiem_vu`, `phan_anh` |
| `ingest_raw_ioc_dean_xhcn` | 7 (4) | `ioc_dean_xhcn`: `xh_bao_cao`, `xh_co_quan`, `xh_ke_hoach`, `xh_ky`, `xh_moc`, `xh_nhiem_vu`, `xh_tieu_chi` |
| `ingest_raw_ioc_stc_bieu` | 7 (6) | `ioc_stc_bieu`: `cd_cau`, `cd_doan_tuyen`, `cd_tuyen_duong`, `tsc_bien_dong`, `tsc_hao_mon_khau_hao`, `tsc_kiem_ke`, `tsc_tai_san` |
| `ingest_raw_bieu_phang` | 9 (0) | `raw_bieu_cot` (-> `raw.bieu__cot`), `raw_bieu_danh_muc` (-> `raw.bieu__danh_muc`), `raw_bieu_so_lieu__{khcnbc,phuonglaocai,snnmt,stc,syt,ttcntt,xatranyen}` (-> `raw.bieu_so_lieu__<kho>`) |
| `ingest_raw_cdc_ioc` | 4 (2) | `raw_cdc_state_ioc_public__report_{cell,form,row,sheet}` (đọc changelog Iceberg `raw.cdc_ioc_public__*`, không đọc DB nguồn) |

Ghi chú:
- `ingest_raw_public` KHÔNG chứa `report_form/report_sheet/report_row/report_cell` vì 4 bảng này đã chuyển sang CDC (5.1). `report_version` vẫn nạp batch.
- Danh sách bảng nguồn thật nằm ở `RAW_TABLES` (`scripts/tools/generate-dbt-raw-layer.py:16-37`), do bộ sinh raw dùng lại (`generate-dbt-lakehouse-raw.py:22-25`). Schema khóa engine (`ENGINES`) = `phuonglaocai, xatranyen, khcnbc, snnmt, syt` (`generate-dbt-raw-layer.py:14`).
- Kho `stc` có schema phẳng `ioc_stc_bieu` nhưng bảng báo cáo của kho stc nằm ở schema `public` (xem `kho_engines` trong `dbt_project.yml`).

## 4. DAG `ingest_raw_<nhóm>` (`lakehouse_ingest_raw.py`)

### 4.1 Cấu trúc

```mermaid
flowchart LR
  A["kiem_tra_nguon"] --> B["raw.raw_<model>_run (mỗi model 1 task)"]
  B --> C["cong_bo_raw (outlet Asset)"]
```

- DAG dựng động từ `grouped()` cho mọi `dag_id` bắt đầu `ingest_raw_` (`:63-66`). `get_parsing_context().dag_id` giúp khi chạy task chỉ dựng đúng 1 DAG (đỡ RAM/CPU, `:63`).
- Task group `raw` do Cosmos `DbtTaskGroup` sinh từ manifest (`LoadMode.DBT_MANIFEST`), chọn model bằng `path:<original_file_path>` của từng thành viên (`:50-54`; `lakehouse_dag_groups.py:91-93`). `test_behavior=AFTER_EACH` được khai, nhưng danh sách chọn chỉ gồm file model nên không có task test nào trong DAG raw: đo thật `airflow tasks list ingest_raw_syt` chỉ ra `cong_bo_raw`, `kiem_tra_nguon` và 6 task `raw.raw_syt__*_run`. KHÁC doc cũ: `docs/guides/tong-quan-cac-pipeline.md:70` viết "test chạy ngay sau từng model"; thực tế không có test dbt ở chặng raw, cổng kiểm là `assert_recon_latest_ok` ở `core_silver_dwh` (mục 8.3).
- Cosmos chạy mỗi task bằng lệnh dbt riêng (thấy trong log): `dbt run --select fqn:ioc_lakehouse.raw.generated.raw_skhcn__so_lieu --project-dir /tmp/<tmp> --profiles-dir /opt/dbt --profile ioc_lakehouse --target dev`. Mỗi lệnh chạy cả 2 project hook (`gov_setup` ở `on-run-start`, `log_run_results` ở `on-run-end`; log: "Finished running 2 project hooks, 1 table model"). Nên mỗi model ghi 1 dòng vào `gov.run_log` và gây thêm snapshot Iceberg (xem 8.5).
- `cong_bo_raw` là `EmptyOperator` với `outlets=[raw_asset(dag_id)]` (`:55`); chỉ chạy khi mọi task `raw.*` thành công (mặc định `all_success`), vì `raw >> done` (`:56`).
- `kiem_tra_nguon` chỉ tạo khi nhóm có nguồn DB hoặc kho biểu phẳng (`if spec["sources"] or spec["flat_kho"]`, `:57-59`), nên `ingest_raw_cdc_ioc` không có (chú thích tại `:57`).
- `doc_md` của DAG liệt kê các model mang nhãn chưa dùng (`:41-43`); tag `lakehouse`, `raw`, và `co_model_chua_dung` nếu có.

### 4.2 Tham số chạy tay

`Param cho_phep_tut_so_dong` (boolean, mặc định `False`): "Bỏ chặn khi số dòng nguồn giảm có chủ đích" (`:46-47`). `check_source` ghép thành `allow_drop` và truyền cho script (`:23-25`).

### 4.3 Hàm `source_spec` (xác định bảng cần kiểm)

- `sources`: lấy từ `depends_on.nodes` của các model, giữ id có dạng `source.<project>.src_ioc__<schema>.<bảng>`, tách thành cặp `[schema, bảng]` (`:31-36`). Chỉ phụ thuộc `source()` được phát hiện; model dùng `api.Relation.create` (`raw_bieu_cot`, `raw_bieu_danh_muc`) hoặc pass-through (`raw_bieu_so_lieu__*`) không có source.
- `flat_kho`: các kho suy ra từ tên model `raw_bieu_so_lieu__<kho>` (`:35`). Vì vậy kho `ttcntt` chỉ được kiểm khi model `raw_bieu_so_lieu__ttcntt` có mặt (có).

### 4.4 Task `check_source`

- Chạy script bằng subprocess `PY_BIN lakehouse_source_check.py '<json spec>'` (`:25`), in stdout và 2000 ký tự cuối stderr (`:26`), exit khác 0 thì `RuntimeError("Kiểm tra nguồn không đạt, chặn nạp raw")` (`:27-28`). Không đặt timeout cho subprocess (không thấy trong mã).
- Dùng pool `dbt_heavy` (`:58`), tức chiếm 1/2 slot khi chạy.
- Lỗi -> Airflow retry 2 lần cách 30 giây (mục 2), hết lượt -> `alert_on_failure`, task `raw.*` ở trạng thái `upstream_failed`, `cong_bo_raw` không chạy, Asset không phát.

## 5. Task `kiem_tra_nguon` chi tiết (`lakehouse_source_check.py`)

Kết nối Trino bằng user `dbt`, `https`, `BasicAuthentication("dbt", TRINO_DBT_PASSWORD)`, `verify=TRINO_CERT` (`:27-30`). Chỉ chạy SELECT.

### 5.1 Bước 1: truy cập được

Với mỗi schema trong `spec["sources"]` và mỗi kho phẳng (`ioc_<kho>_bieu` có `_bieu`, `_cot`), truy vấn:
`select table_name from src_ioc.information_schema.tables where table_schema = '<schema>'` (`:52-63`). Thiếu bảng -> lỗi "không thấy bảng nguồn <schema>: [...]". Có lỗi ở bước này thì dừng, không sang bước 2 (`:64-65`).

### 5.2 Bước 2: số dòng không tụt quá ngưỡng

- Ngưỡng: `SOURCE_MAX_DROP_PCT` (mặc định 20) (`:37`). Điều kiện chặn: `before > 0 and now < before * (1 - 20/100)` (`:43`).
- Mốc so sánh cho bảng nguồn DB: `src_rows` mới nhất (`order by checked_at desc limit 1`) trong `iceberg.gov.recon_result` với `target_table = '"iceberg"."raw"."<schema>__<bảng>"'` (`:72-73`). Chuỗi này khớp cách `reconcile` ghi `'{{ tgt }}'` (`reconcile.sql:44`; giá trị thật đo được: `"iceberg"."raw"."syt__report_version"`).
- Bảng kiểm ("bảng chính", `MAIN_TABLES`, `:12-19`); schema không có trong từ điển dùng 3 bảng `report_form, report_sheet, report_cell` (`REPORT_ENGINE_TABLES`, `:20`), giao với bảng thật của nhóm; nếu giao rỗng thì lấy 2 bảng đầu theo thứ tự chữ (`:69`):

| Schema | Bảng được đếm |
|---|---|
| `public` | `report_form`, `report_sheet`, `report_cell`, `org_unit`, `aspnetusers` (chỉ `org_unit`, `aspnetusers` thực sự kiểm vì 3 bảng đầu bị tắt do CDC) |
| `tinh_uy` | `tu_chi_tieu`, `tu_so_lieu` |
| `skhcn` | `chi_tieu`, `so_lieu` |
| `ioc_dieu_hanh` | `nhiem_vu`, `phan_anh` |
| `ioc_dean_xhcn` | `xh_nhiem_vu`, `xh_bao_cao` |
| `ioc_stc_bieu` | `tsc_tai_san`, `tsc_bien_dong` |
| engine (khcnbc, phuonglaocai, snnmt, syt, xatranyen) | `report_form`, `report_sheet`, `report_cell` |

- Biểu phẳng (`flat_kho` không rỗng): đếm `src_ioc."ioc_<kho>_bieu"."_bieu"` so với `count(*)` trong `iceberg.raw.bieu__danh_muc where kho = '<kho>'`; tương tự `_cot` so với `raw.bieu__cot` (`:75-80`). Nếu bảng raw chưa tồn tại thì `before=None` (chỉ ghi "chưa có mốc"). Lưu ý: khi nhóm có `flat_kho`, bước đếm bảng chính bị bỏ qua (`:68`, điều kiện `if not spec["flat_kho"]`), nhưng nhóm này vốn không có `sources`.
- Chưa có mốc (không có dòng recon) -> in "ĐẠT (chưa có mốc)" và không chặn (`:41-42`).
- Vượt ngưỡng và `allow_drop=True` -> in "CẢNH BÁO (được phép bằng tham số)" nhưng không lỗi (`:44-47`).
- Lưu ý logic nền: sau một lần chạy được phép tụt, recon mới ghi `src_rows` mới nên lần sau mốc tự hạ theo (suy ra từ `:72-73` + hook `reconcile`; không kiểm bằng thực nghiệm).

Ví dụ log thực tế (nhóm skhcn, 21/12/2026): `ĐẠT: src_ioc.skhcn thấy đủ 5 bảng`, `ĐẠT: skhcn.chi_tieu = 283 dòng (lần trước 283)`, `ĐẠT: skhcn.so_lieu = 19 dòng (lần trước 19)`.

Giới hạn: chỉ 2-5 bảng mỗi nhóm được đếm; bảng watermark/append (`report_version`, `audit_record`, `*.report_cell_change`) và hầu hết bảng `public.*` khác không có kiểm số dòng nguồn. Không kiểm độ tươi (freshness), không kiểm schema/cột, không có timeout.

### 5.3 Cách chạy tay

```bash
docker exec ioc-airflow /opt/venv/bin/python /opt/airflow/dags/lakehouse_source_check.py \
  '{"sources": [["skhcn","chi_tieu"],["skhcn","so_lieu"]], "flat_kho": [], "allow_drop": false}'
# exit 0 = đạt; exit 1 = in "KHÔNG ĐẠT: ..."
```

(Dạng spec theo `source_spec`, `lakehouse_ingest_raw.py:31-36`; lệnh này tôi dựng từ mã, chưa chạy nguyên văn.)

## 6. Catalog `src_ioc` (cách đọc DB nguồn)

`infra/trino/etc/catalog/src_ioc.properties`:
- `connector.name=postgresql`, `connection-url=jdbc:postgresql://gateway:5432/ioc_laocai`: đi qua gateway (giả lập WSO2), role chỉ đọc `dwh_reader` (quyền theo bảng/cột) (comment dòng 1).
- `decimal-mapping=allow_overflow`, `decimal-default-scale=10`, `decimal-rounding-mode=HALF_UP`: `numeric` không khai độ chính xác -> `decimal(38,10)` làm tròn HALF_UP.
- `unsupported-type-handling=CONVERT_TO_VARCHAR`: kiểu lạ thành chuỗi, không rơi cột.
- `case-insensitive-name-matching=true`: `AspNetUsers` truy cập bằng tên chữ thường.

Phân quyền Trino (`infra/trino/etc/rules.json`): user `dbt` chỉ `SELECT` trên `src_ioc` và có quyền ghi đầy đủ trên `iceberg`; chỉ `admin|dbt` được `EXECUTE` hàm `src_ioc.system.query` (pass-through, dùng cho biểu phẳng); user `bi` chỉ đọc `mart_*`. Mật khẩu/URL kết nối không ghi ở đây.

Quyền cột bên Postgres (`dwh_reader`) định nghĩa ở `infra/postgres/create-source-reader.sql`; tôi không đọc nội dung file này (chưa xác minh chi tiết quyền cột).

## 7. Bộ sinh model raw (`generate-dbt-lakehouse-raw.py` + `lakehouse-raw-load-modes.json`)

### 7.1 Đầu vào, đầu ra

| Mục | Chi tiết |
|---|---|
| Danh sách bảng + cột loại trừ | `RAW_TABLES`, `EXCLUDE`, `BIEU_KHO` dùng lại từ `scripts/tools/generate-dbt-raw-layer.py` (`generate-dbt-lakehouse-raw.py:22-25`) |
| Khóa chính | đọc trực tiếp Postgres nguồn bằng `docker exec ioc-laocai-pg18 psql -U postgres -d ioc_laocai` với `PGOPTIONS=-c default_transaction_read_only=on` (`:38-42`), truy vấn `pg_index` (`PK_SQL`, `:27-31`). Lưu ý: đường này đi thẳng container Postgres, không qua gateway |
| Cách nạp | `scripts/tools/lakehouse-raw-load-modes.json` (bảng không liệt kê = full) |
| Đầu ra | `src/dbt_lakehouse/models/raw/generated/raw_<schema>__<bảng>.sql` (102 file model, đo `ls`: 103 file kể cả `_sources.yml`), `raw_bieu_so_lieu__<kho>.sql`, `_sources.yml` (`:94-119`) |
| Xóa trước khi sinh | `for old in OUT.glob("*.sql"): old.unlink()` (`:94-95`): mọi sửa tay trong `generated/*.sql` mất khi chạy lại |

Chạy lại khi thêm bảng: `python3 scripts/tools/generate-dbt-lakehouse-raw.py` (cần Docker và container `ioc-laocai-pg18` chạy trên máy host). Sau đó phải làm mới `manifest.json` (`dbt parse`) vì DAG dựng từ manifest; `entrypoint.sh` chỉ chạy `dbt parse` lúc container khởi động (`src/airflow/entrypoint.sh:18`), nên thêm model giữa chừng cần chạy tay `docker exec -w /opt/dbt ioc-airflow /opt/venv/bin/dbt parse` rồi chờ DAG processor (`AIRFLOW__DAG_PROCESSOR__REFRESH_INTERVAL=120`, `docker-compose.yml:278`).

### 7.2 Kiểm tra bắt buộc cho bảng tăng dần (`load_modes`, `:45-57`)

Với mỗi bảng trong `incremental_watermark` hoặc `append` của JSON, generator `sys.exit` nếu: không có trong `RAW_TABLES`, hoặc khóa chính nguồn khác `[key]` (phải đúng 1 cột), hoặc cột mốc không thuộc nhóm `timestamp*` `NOT NULL` (`NOT_NULL_SQL`, `:34-35`).

### 7.3 Loại cột nhạy cảm (`EXCLUDE`, `generate-dbt-raw-layer.py:43-53`)

| Bảng | Cột bị loại khỏi raw |
|---|---|
| `public.AspNetUsers` | `PasswordHash`, `SecurityStamp`, `ConcurrencyStamp`, `cccd_protected`, `PhoneNumber`, `Email`, `NormalizedEmail`, `avatar_url`, `cover_image_url`, `search_text` |
| `public.auth_session` | `refresh_hash`, `previous_refresh_hash`, `id_token_enc`, `idp_sub`, `idp_sid`, `user_agent`, `ip_address` |
| `public.AspNetRoles` | `ConcurrencyStamp` |
| `ioc_stc_bieu.tsc_tai_san` | `thong_tin_chung_nguoi_quan_ly` (tên cá nhân) |
| `report_version` (public + 5 engine) | `snapshot` |

Cột loại được truyền vào `select_except(...)` dưới dạng chữ thường (`generate-dbt-lakehouse-raw.py:104`). Mã model thực tế khớp (ví dụ `raw_public__aspnetusers.sql`). Bảo hiểm thứ hai: test `assert_no_pii_columns` ở `core_silver_dwh` (mục 8.3).

### 7.4 Công tắc CDC (`cdc_switch`, `:60-63`)

Với alias bắt đầu `public__report_`, model có `enabled=not (var('cdc_enabled', false) and '<bảng>' in var('cdc_tables', []))`. Hiện `dbt_project.yml` đặt `cdc_enabled: true`, `cdc_tables: [report_form, report_sheet, report_row, report_cell]` (`src/dbt_lakehouse/dbt_project.yml`). Hệ quả đáng chú ý:
- `public.report_form/sheet/row/cell` KHÔNG nạp batch (tắt, không có trong manifest).
- Hàm này cũng áp cho `public__report_version`, `public__report_cell_change`, `public__report_chuoi_duyet`, `public__report_form_acl`, `public__report_form_phien_ban` vì tên cũng bắt đầu `public__report_`, nhưng chỉ có hiệu lực khi tên bảng nằm trong `cdc_tables`, nên 5 bảng này vẫn bật.
- `public.report_sheet` được cấu hình `incremental_watermark` trong JSON, nhưng model bị tắt khi `cdc_enabled`; chế độ này chỉ có hiệu lực nếu quay về nạp batch (đặt `cdc_enabled: false`). KHÁC doc cũ: `docs/guides/co-che-nap-va-cong-bo-du-lieu.md:9` và `tong-quan-cac-pipeline.md:80` liệt `public.report_sheet` như đang nạp theo watermark.

## 8. Ba cách nạp, macro và hook

Phân bố hiện tại (đếm file sinh): 5 file `incremental` (`report_sheet`, `report_version`, `audit_record`, `public.report_cell_change`, `phuonglaocai.report_cell_change`), trong đó `report_sheet` đang tắt (7.4); bảng còn lại là `full` hoặc biểu phẳng.

### 8.1 `full` (mặc định)

Mẫu file sinh (ví dụ `raw_public__org_unit.sql`):

```sql
{{ config(alias='public__org_unit', post_hook="{{ reconcile(source('src_ioc__public', 'org_unit'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'org_unit'), []) }}
```

- Materialization mặc định của dự án là `table` với `+on_table_exists: replace` (`dbt_project.yml`): `CREATE OR REPLACE TABLE` mỗi đêm, giữ lịch sử snapshot Iceberg (comment trong `dbt_project.yml`). Schema đích `raw` (`+schema: raw`), nhờ macro `generate-schema-name.sql` (tôi chưa đọc nội dung macro này).
- `select_except` (`macros/select-except.sql:3-22`): lúc parse trả stub `select 1 as _parse_stub`; lúc chạy đọc cột nguồn bằng `adapter.get_columns_in_relation`, nếu 0 cột thì `raise_compiler_error("Không đọc được cột ... kiểm tra quyền dwh_reader / gateway")` (`:9-11`); chọn mọi cột trừ danh sách loại (so sánh chữ thường); cột kiểu `json` được bọc `json_format(...)` vì Iceberg không có kiểu JSON (`:14-15`); thêm 3 cột kỹ thuật (mục 8.6).
- Khóa dùng cho mẫu đối chiếu là khóa chính nguồn; toàn bộ model trong `generated/` có khóa (không có model nào truyền `[]` cho bảng DB; kiểm bằng grep).
- Idempotent: chạy lại thay thế hoàn toàn, kết quả cùng nguồn thì cùng dữ liệu (trừ `_loaded_at`, `_run_id`).

### 8.2 `incremental_watermark` (`report_sheet`, `report_version`)

Mẫu (`raw_public__report_version.sql`, cùng dạng với `report_sheet`):

```sql
{{ config(alias='public__report_version', materialized='incremental', incremental_strategy='merge', unique_key='id',
    on_schema_change='append_new_columns', views_enabled=false,
    full_refresh=(true if var('full_refresh', false) else none),
    post_hook=["{{ raw_delete_missing_keys(source(...), 'id') }}", "{{ reconcile_incremental(source(...), 'id', 'updated_at_utc') }}"]) }}
{{ select_except(source(...), ['snapshot']) }}
{{ raw_delta_filter(source(...), 'id', 'updated_at_utc', 'watermark') }}
```

Từng bước (`macros/raw-incremental-load.sql`):
1. Lần đầu (`is_incremental()` sai): không WHERE, nạp đủ.
2. Các lần sau (`:10-18`): `where id in (select id from (select id, updated_at_utc from <nguồn> except select id, updated_at_utc from <đích>))`. So cặp (khóa, mốc): bắt dòng mới, dòng sửa (mốc đổi) và dòng chèn lùi ngày; nguồn chỉ đọc 2 cột để tìm khóa thay đổi, sau đó đọc đủ cột cho các khóa đó (comment `:6-8`).
3. Merge theo `unique_key='id'` (`incremental_strategy='merge'`).
4. post_hook 1 `raw_delete_missing_keys` (`:31-33`): `delete from <đích> where id not in (select id from <nguồn>)`: xóa dòng đã bị xóa cứng ở nguồn.
5. post_hook 2 `reconcile_incremental` (8.4).

Mốc: `report_version.updated_at_utc`, `report_sheet.updated_at_utc` (JSON `:4-5`). Lý do trong JSON: 1.627 / 3.268 dòng; 4 dòng chèn lùi ngày bắt bằng so cặp.
Giới hạn: sửa dòng mà không đổi mốc thì không nạp (chỉ checksum hằng tuần phát hiện) (`co-che-nap-va-cong-bo-du-lieu.md:16`; logic nhất quán với mã). Rủi ro suy luận (chưa kiểm bằng thực nghiệm): nếu nguồn trả rỗng bất thường (lỗi gateway nhưng truy vấn vẫn thành công), hook xóa khóa sẽ xóa hết bảng đích; `kiem_tra_nguon` không đếm `report_version`. Với `NOT IN` thì khóa NULL ở nguồn sẽ làm hook không xóa gì, nhưng khóa là PK nên không xảy ra.

### 8.3 `append` (`audit_record`, `public.report_cell_change`, `phuonglaocai.report_cell_change`)

Config `incremental_strategy='append'`, `unique_key='id'`, mốc: `created_at_utc` (audit_record), `at_utc` (2 bảng change). Bộ lọc `raw_delta_filter(..., 'append')` (`:19-26`):

```sql
-- since = max(mốc đích) - append_lookback_days (mặc định 3), truy vấn bằng run_query rồi chèn literal để đẩy lọc xuống Postgres
where <mốc> >= timestamp '<since>'
  and id not in (select id from <đích> where <mốc> >= timestamp '<since>')
```

- Đích rỗng (`since is None`) thì không có WHERE, nạp đủ (`:22`).
- Biến `append_lookback_days` (`var('append_lookback_days', 3)`, `:20`), đổi bằng `--vars '{append_lookback_days: 7}'`.
- Chống trùng nhờ `NOT IN` khóa đã có trong cửa sổ, không nhờ `unique_key` (strategy append của dbt không dùng `unique_key` để merge; chưa xác minh hành vi chính xác của dbt-trino với tham số này).
- Không xử lý sửa/xóa và dòng chèn lùi quá 3 ngày; đối chiếu nhẹ báo lệch số dòng thì nạp lại toàn bộ (`co-che-nap-va-cong-bo-du-lieu.md:17`).
- Đo thực tế: `public__audit_record` 47.700 dòng, recon `light` OK.

### 8.4 Nạp lại toàn bộ và `recon_mode`

- `full_refresh=(true if var('full_refresh', false) else none)` trong config (mọi model tăng dần): `--vars '{full_refresh: true}'` ép tạo lại bảng; `none` thì tuân theo cờ CLI `--full-refresh`. (`raw-incremental-load.sql:3` + model sinh.)
- `on_schema_change='append_new_columns'`: cột mới ở nguồn tự thêm vào đích (cột có sẵn không đổi kiểu).

### 8.5 Hook đối chiếu (`macros/governance/reconcile.sql`, `reconcile_incremental`)

`reconcile(src_from, key, layer='raw', sample_k=50, ...)` (`reconcile.sql:10-51`) chạy dạng `insert into iceberg.gov.recon_result with ... select ...`:
1. Dryrun (`--vars '{dryrun: true}'`) hoặc parse: trả `select 1`, không ghi (`:12`).
2. Cột so sánh = cột bảng đích trừ `_loaded_at`, `_run_id`, `_op` (`:13-15`); kiểu cột nguồn lấy theo tên nếu khác (ví dụ json -> varchar) (`:16-23`).
3. Số dòng nguồn `s.n` và đích `t.n`.
4. Chữ ký bảng: `to_hex(xxhash64(concat(coalesce(checksum(<cột>), X'00'), ...)))` (`gov_table_sig`, `:63-65`): không phụ thuộc thứ tự dòng. Cột json được `json_format`, varbinary giữ nguyên (`gov_col_expr`, `:54-61`).
5. Mẫu: chọn K=50 khóa từ đích theo `xxhash64(concat_ws('|', <khóa>, '<invocation_id>'))` (tất định trong 1 truy vấn, đổi giữa các lần chạy nhờ `invocation_id`) (`:31-35`), băm cả dòng từng cột rồi ghép (`gov_row_sig`, `:68-70`), đếm số khóa trùng hash giữa nguồn và đích (`m.matched`).
6. Trạng thái: `OK` nếu `s.n = t.n and s.sig = t.sig and matched = k_count`, ngược lại `FAIL`; `note` NULL (`:44-50`).

Quan trọng: hook chỉ GHI kết quả, không làm task dbt lỗi khi `FAIL`. Task `raw.*` vẫn xanh, DAG raw vẫn phát Asset. Chỉ `kiem_tra_doi_chieu` ở `core_silver_dwh` mới chặn (8.7).

`reconcile_incremental` (`raw-incremental-load.sql:37-47`):
- Mặc định (`recon_mode` = `light`): chỉ `count(*)` và `max(<mốc>)` mỗi phía, ghi `note='light'`, `sample_k/sample_match` NULL; `OK` khi cả hai khớp.
- `--vars '{recon_mode: full}'` (hằng tuần): gọi `reconcile(src, [key])` như bảng full (checksum toàn bảng + 50 mẫu, `note` NULL).
- Không có DAG đêm nào tự đặt `recon_mode: full`; lịch "hằng tuần" nằm ngoài các DAG raw (doc cũ chỉ ghi lệnh; DAG nào chạy tuần là chưa xác minh trong phạm vi file này).

Chi phí: mỗi bảng full đọc nguồn qua gateway 3 lần (nạp, chữ ký, mẫu); với bảng ~1,4 triệu dòng đây là chỗ tốn thời gian chính (suy luận từ cấu trúc truy vấn, chưa đo từng pha). Thời gian dbt thực tế mỗi model nhỏ chỉ 1-3 giây (log `raw_skhcn__so_lieu`: 2,29 giây).

### 8.6 Cột kỹ thuật

| Cột | Giá trị | Nguồn |
|---|---|---|
| `_loaded_at` | `current_timestamp` lúc nạp | `select-except.sql:17` |
| `_run_id` | `invocation_id` của lệnh dbt | `select-except.sql:18` |
| `_op` | `'snapshot'` (mọi bảng batch) | `select-except.sql:19` |

Bảng CDC khác: `_op` là `snapshot|c|u|d`, `_loaded_at` lấy từ `_ts_ms` (`macros/cdc-current-state-from-changelog.sql`, 3 dòng cuối trong select).

Trong bảng tăng dần, dòng cũ giữ `_loaded_at` cũ; chỉ dòng mới/đổi có `_loaded_at` mới.

### 8.7 Biểu phẳng (`bieu_passthrough_from`, `raw_bieu_*`)

- `raw_bieu_danh_muc` -> `raw.bieu__danh_muc`; `raw_bieu_cot` -> `raw.bieu__cot`: `union all` các kho trong `var('kho_bieu')` = `[stc, phuonglaocai, xatranyen, khcnbc, snnmt, ttcntt, syt]`; cột thiếu ở kho nào thì thay bằng `cast(null as varchar)` (`raw_bieu_danh_muc.sql`, `raw_bieu_cot.sql`). Hai model này KHÔNG có post_hook đối chiếu.
- `raw_bieu_so_lieu__<kho>` -> `raw.bieu_so_lieu__<kho>`: unpivot toàn bộ bảng biểu của kho (danh sách từ `src_ioc.ioc_<kho>_bieu._bieu`) thành dạng dài, chạy trên Postgres nguồn qua `TABLE(src_ioc.system.query(query => '...'))` (`macros/bieu-so-lieu-passthrough.sql:8-26`): `to_jsonb(t)`, `jsonb_each(j - cột_hệ_thống)`, bỏ giá trị null; cột đầu ra `kho, bang, ky, ma_dong (md5 nội dung dòng), thu_tu_dong, loai_dong, cap, phien_ban, duyet_boi, duyet_luc, ngay_nhap_lieu, ngay_so_lieu, cot, gia_tri_chu, gia_tri_so (numeric(38,10))`, cộng 3 cột kỹ thuật với `_op = 'snapshot'`. Mô hình: `table` full mỗi đêm.
- Hook: `reconcile(bieu_passthrough_from('<kho>'), [], src_label='pg passthrough ioc_<kho>_bieu')`: key rỗng nên chỉ so số dòng và chữ ký (không có mẫu) (`reconcile.sql:30,46,47`).
- Lỗi thường gặp: kho có tên bảng/cột lạ làm SQL pass-through lỗi; do chuỗi SQL chèn nguyên tên bảng, tên cột đặc biệt chưa được quote ngoài `"<b>"` (chưa xác minh bằng thực nghiệm).

### 8.8 DAG `ingest_raw_cdc_ioc` (phần liên quan chặng raw)

4 model `raw_cdc_state_ioc_public__report_{form,sheet,row,cell}` (`models/raw/cdc/*.sql`): `incremental` merge theo `id`, tag `cdc`, `enabled=var('cdc_enabled', false)`, post_hook `delete from {{ this }} where _op = 'd'`. Nội dung từ macro `cdc_current_state` (`macros/cdc-current-state-from-changelog.sql`): lấy sự kiện cuối mỗi khóa (`row_number() over (partition by id order by _lsn desc, _kafka_offset desc)`), chỉ đọc sự kiện có `_ts_ms >= max(_loaded_at)` đã nạp, giải mã kiểu Debezium. Không có hook `reconcile` trong model; đối chiếu CDC là macro `cdc_recon_all`/`recon_adhoc` (layer `raw_cdc`) chạy ở DAG `cdc_lam_moi` (ngoài file này). Thực tế mỗi run đêm cực ngắn (run 07/12: ~1 phút) và task thấy 17-24 giây/model.

## 9. Các bảng `gov.*` liên quan

Đo tại `iceberg.gov` ngày 21/12/2026: `pii_register`, `recon_result`, `run_log`, `ingest_log`, và một bảng thừa `run_log_moi`.

| Bảng | Tạo bởi | Cột | Ghi bởi chặng raw |
|---|---|---|---|
| `gov.recon_result` | `gov_setup` (`macros/governance/gov-setup.sql:4-9`) | `run_id, checked_at timestamp(6) with time zone, layer, target_table, source_ref, src_rows, tgt_rows, src_sig, tgt_sig, sample_k, sample_match, status, note` | mỗi model raw (hook), `layer='raw'`; `note='light'` cho bảng tăng dần |
| `gov.run_log` | `gov_setup` (`:10-14`) | `run_id, logged_at, command, node_id, resource_type, status, rows_affected, execution_seconds, message` | `log_run_results` (`on-run-end`): 1 dòng/node/lệnh; bỏ qua nếu `dryrun` (`:19`); `message` cắt 500 ký tự |
| `gov.ingest_log` | loader file (ngoài chặng này) | ví dụ cột: run, thời điểm, nguồn, bảng, tên file, hash, số dòng, trạng thái, ghi chú (đo 1 dòng mẫu) | không dùng ở chặng raw DB |
| `gov.pii_register` | dbt seed `seeds/gov/pii_register.csv` | danh sách cột nhạy cảm | đọc bởi `assert_no_pii_columns` |

Thống kê recon thực tế (`group by layer, note, status`, đo 21/12/2026): `raw/full OK = 2.502` (mới nhất 02:31Z), `raw/light OK = 88`, `raw/full FAIL = 5` (lần mới nhất 03/12/2026, đã được lần OK sau ghi đè nên không còn chặn). `assert_recon_latest_ok` chỉ xét bản ghi mới nhất theo cặp `(target_table, note)` (`tests/gov/assert_recon_latest_ok.sql:5-17`).

`run_log_moi` (13.087 dòng) có vẻ là bảng trung gian còn sót của macro `gov_compact` (CTAS `_moi` -> drop -> rename, `macros/governance/gov-compact.sql:15-23`); lần gọn có thể bị dừng giữa chừng hoặc lỗi rename. Chưa xác minh nguyên nhân; nên kiểm tra thủ công trước khi xóa (không xóa trong phạm vi tài liệu này).

Vấn đề kích thước: mỗi lần ghi tạo snapshot Iceberg và metadata tăng bình phương, đo cũ 8,8 GB cho ~5.700 dòng (comment `gov-compact.sql:2-6`); `gov_compact` gọi từ DAG `iceberg_maintenance` 03:30 (`:9`). Vì mỗi model raw = 1 lệnh dbt = 1 insert `run_log` + 1 insert `recon_result` (+ `gov_setup` 2 lệnh `create ... if not exists`), chặng raw là nguồn sinh snapshot chính cho `gov.*`.

## 10. Cổng chặn phía sau (để hiểu raw lỗi hiện ra ở đâu)

`core_silver_dwh` (`src/airflow/dags/lakehouse_core.py:21-40`): lịch = đủ 13 Asset; `kiem_tra_doi_chieu` (`dbt test --select assert_recon_latest_ok`, `lakehouse_dag_groups.py:18`) chạy TRƯỚC silver; sau khi dựng xong là `kiem_tra_pii` (`assert_no_pii_columns`). Test PII (`tests/gov/assert_no_pii_columns.sql`) join `information_schema.columns` với `pii_register` trên các schema `raw, silver, dwh, mart_*, audit_mart_*`. Nói cách khác: raw "xanh" ≠ dữ liệu đúng; chỉ khi `assert_recon_latest_ok` không có dòng nào thì core mới chạy.

## 11. Chạy tay, chạy lại, nạp lại

Tất cả lệnh chạy trong host qua `docker exec`. Chưa chạy nguyên văn các lệnh trigger (để tránh ghi dữ liệu); cú pháp suy từ CLI Airflow và mã.

| Mục tiêu | Lệnh |
|---|---|
| Danh sách DAG raw | `docker exec ioc-airflow airflow dags list \| grep ingest_raw` (13 dòng) |
| Chạy 1 nhóm | `docker exec ioc-airflow airflow dags trigger ingest_raw_skhcn` |
| Chạy đủ 13 nhóm | `for d in public khcnbc phuonglaocai snnmt syt xatranyen tinh_uy skhcn ioc_dieu_hanh ioc_dean_xhcn ioc_stc_bieu bieu_phang cdc_ioc; do docker exec ioc-airflow airflow dags trigger ingest_raw_$d; done` (cần thêm `cdc_ioc`; `luong-lakehouse-daily.md:82` liệt 12 DAG, thiếu `cdc_ioc`) |
| Cho phép số dòng nguồn giảm | trigger kèm conf `'{"cho_phep_tut_so_dong": true}'` (cờ `--conf`/`-c` của `airflow dags trigger`; chưa xác minh cú pháp trên Airflow 3.x của bản này) hoặc dùng "Trigger DAG w/ config" trên UI |
| Chạy lại task lỗi | UI hoặc `airflow tasks clear ingest_raw_<nhóm> -t 'raw.raw_<model>_run'` |
| Chạy 1 model bằng dbt | `docker exec -w /opt/dbt ioc-airflow /opt/venv/bin/dbt run --select raw_public__org_unit` (cùng project/profile với Cosmos, `ioc_lakehouse_common.py:3`) |
| Nạp lại toàn bộ 1 bảng tăng dần | `... dbt run --select raw_public__report_version --vars '{full_refresh: true, recon_mode: full}'` (khớp `co-che-nap-va-cong-bo-du-lieu.md:24`) |
| Đối chiếu đầy đủ hằng tuần | `... dbt run --select <model> --vars '{recon_mode: full}'` |
| Đối chiếu độc lập 1 bảng | `... dbt run-operation recon_adhoc --args '{src: src_ioc.public.org_unit, tgt: iceberg.raw.public__org_unit, key: [id]}'` (`reconcile.sql:72-73`) |
| Dry run (không ghi recon/run_log) | thêm `--vars '{dryrun: true}'` (macro trả `select 1`; riêng materialization vẫn tạo bảng, chưa xác minh) |
| Sinh lại model raw | `python3 scripts/tools/generate-dbt-lakehouse-raw.py`, sau đó `dbt parse` (7.1) |

## 12. Kiểm tra kết quả

```sql
-- trạng thái đối chiếu mới nhất theo bảng (Trino, user admin/dbt)
select target_table, status, coalesce(note,'full') muc, src_rows, tgt_rows, checked_at
from iceberg.gov.recon_result where layer = 'raw' order by checked_at desc limit 50;

-- node raw của lần chạy gần đây
select node_id, status, rows_affected, round(execution_seconds,1), message
from iceberg.gov.run_log where node_id like 'model.ioc_lakehouse.raw_%' order by logged_at desc limit 50;

-- những bảng đang FAIL (giống test assert_recon_latest_ok)
-- chạy: dbt test --select assert_recon_latest_ok
```

Kiểm bằng Airflow: `airflow dags list-runs ingest_raw_<nhóm>`; `airflow tasks states-for-dag-run`; log task ở `/opt/airflow/logs/dag_id=<dag>/run_id=<run>/task_id=<task>/attempt=<n>.log`. Số đo mẫu 21/12/2026: `ingest_raw_public` run `scheduled__2026-12-20T19:00:00+00:00` thành công từ 02:10:57Z đến 02:29:36Z (~19 phút, gồm xếp hàng pool); `run_log` 24 giờ gần nhất: 60 dòng model raw `success`, tổng `execution_seconds` ≈ 473 (tính từ đoạn log, bao gồm các dòng CDC lặp theo nhiều lần chạy).

## 13. Lỗi thường gặp

| Triệu chứng | Nguyên nhân khả dĩ | Cách xử lý |
|---|---|---|
| `kiem_tra_nguon` báo "không thấy bảng nguồn <schema>" | quyền `dwh_reader` thiếu bảng, gateway/Postgres nguồn lỗi, bảng đổi tên | kiểm `src_ioc.information_schema.tables`; sửa quyền; nếu bảng bị bỏ thật thì sửa `RAW_TABLES` rồi chạy lại generator |
| `... tụt quá 20%` | nguồn bị xóa dữ liệu hoặc lỗi nạp phía nguồn | xác minh nguồn; nếu cố ý thì trigger với `cho_phep_tut_so_dong=true`; điều chỉnh `SOURCE_MAX_DROP_PCT` (đặt trong env container, cần tạo lại container) |
| Task model raw lỗi "Không đọc được cột của ..." | `get_columns_in_relation` trả rỗng: mất quyền, bảng đổi, gateway chưa lên | kiểm quyền/gateway (`select-except.sql:9-11`) |
| Task xếp hàng rất lâu (hàng chục phút) | 13 DAG chung pool 2 slot (mục 2) | chờ; không tăng pool nếu RAM Trino 1,5 GB đã sát (tài liệu cũ nêu rủi ro OOM) |
| DAG raw xanh nhưng `core_silver_dwh` không chạy hoặc dừng ở `kiem_tra_doi_chieu` | recon `FAIL` (số dòng/chữ ký/mẫu) hoặc 1 trong 13 DAG chưa phát Asset | xem câu SQL ở mục 12; nạp lại bảng đó với `full_refresh + recon_mode full`, rồi chạy lại DAG |
| Bảng append lệch số dòng | nguồn sửa/xóa dòng cũ hoặc chèn lùi quá 3 ngày | nạp lại toàn bộ bảng (mục 11) |
| Bảng watermark không thấy dòng sửa | sửa không đổi `updated_at_utc` | `recon_mode: full` phát hiện; nạp lại toàn bộ |
| Thêm bảng nguồn mà DAG không có | chưa chạy generator, hoặc chưa `dbt parse`, hoặc DAG processor chưa quét lại | mục 7.1 |
| Lỗi Iceberg catalog thoáng qua | đã gặp ở spike pha 02 (comment `ioc_lakehouse_common.py:52`) | tự retry 2 lần/30 giây |

## 14. Điểm cần lưu ý và rủi ro

1. Doc cũ lệch mã (cần sửa): (a) `luong-lakehouse-daily.md:22,69,82` ghi 12 DAG raw và vòng lặp trigger thiếu `cdc_ioc`, mã có 13; (b) `tong-quan-cac-pipeline.md:70` ghi test chạy ngay sau từng model, mã không có task test ở DAG raw; (c) `co-che-nap-va-cong-bo-du-lieu.md:9` và `tong-quan-cac-pipeline.md:80` coi `public.report_sheet` đang nạp watermark, nhưng model bị tắt do `cdc_enabled`; (d) `tong-quan-cac-pipeline.md:83` nói "sau mỗi bảng raw có đối chiếu 50 dòng mẫu": chỉ đúng cho bảng full (và bảng tăng dần khi `recon_mode: full`); bảng tăng dần hằng ngày chỉ so số dòng và max mốc; `raw_bieu_cot`, `raw_bieu_danh_muc`, 4 model CDC không có hook đối chiếu; biểu phẳng không có mẫu.
2. Recon `FAIL` không làm đỏ DAG raw; chỉ chặn ở core. Cần theo dõi thêm (ví dụ cảnh báo riêng) nếu muốn biết sớm.
3. Pool 2 slot cho 13 DAG: thời gian đêm bị chi phối bởi xếp hàng và overhead mỗi lệnh dbt (khởi động + 2 hook + insert gov), không phải truy vấn dữ liệu.
4. `kiem_tra_nguon` bao phủ hẹp: 2-5 bảng mỗi nhóm; không bao phủ bảng watermark/append, không có timeout subprocess. Hook xóa khóa của bảng watermark có rủi ro khi nguồn rỗng bất thường (suy luận).
5. Mỗi model raw = 1 snapshot Iceberg ở `run_log` + `recon_result` -> phình metadata; đã có `gov_compact` nhưng còn bảng `run_log_moi` tồn dư (13.087 dòng).
6. Bộ sinh xóa sạch `generated/*.sql` trước khi sinh; mọi chỉnh tay mất. Bộ sinh đọc Postgres trực tiếp qua `docker exec` (không qua gateway), nên chỉ chạy được trên máy có container nguồn.
7. `manifest.json` là nguồn dựng DAG và chỉ được làm mới lúc khởi động container; sửa model xong mà quên `dbt parse` thì DAG không đổi.
8. `unique_key` đặt cho bảng `append` có thể gây hiểu nhầm (không phải cơ chế chống trùng; chống trùng là `NOT IN` trong bộ lọc).
9. Số lượng 66/104 model "chưa dùng ở tầng sau" vẫn nạp mỗi đêm, tốn pool và băng thông qua gateway.
10. Cờ `recon_mode: full` hằng tuần không thấy DAG đêm nào đặt; nếu không có lịch ngoài, bảng tăng dần chỉ được so nhẹ.

## 15. Chưa xác minh

- Lý do run đo ở mục 2 bắt đầu muộn hơn lịch 02:00 VN khoảng 7 giờ.
- Hành vi chính xác của dbt-trino với `incremental_strategy='append'` + `unique_key`.
- Cú pháp `--conf` khi trigger DAG có `Param` trên Airflow 3.x của bản này; tôi chưa trigger bất kỳ DAG nào.
- Nội dung `macros/generate-schema-name.sql`, `infra/postgres/create-source-reader.sql` (quyền cột `dwh_reader`) và script `scripts/tools/check-dag-coverage.py`.
- DAG/lịch nào chạy `recon_mode: full` hằng tuần.
- Hành vi `dryrun` đối với materialization (chỉ đọc mã macro reconcile/log).
- Có hay không giới hạn kích thước/thời gian đọc nguồn lớn (`public.report_cell_change` engine lớn nhất, `ioc_stc_bieu.tsc_*` ~766 nghìn dòng): số liệu từ `lakehouse-raw-load-modes.json`, không đo lại.
- Nguyên nhân tồn tại `gov.run_log_moi`.
