# Pipeline chi tiết 02: batch đêm sau raw (silver, dwh, dq, mart) và bảo trì Iceberg

> Kiểm chứng ngày **21/12/2026** bằng đọc mã (`src/airflow/dags/`, `src/dbt_lakehouse/`, `infra/trino/etc/rules.json`), lệnh chỉ đọc trên hệ thống đang chạy (`airflow dags list/details/list-runs`, `airflow tasks list`, log trong `/opt/airflow/logs`, truy vấn Trino SELECT) và đọc DagBag trong container. Không chạy lại pipeline, không ghi dữ liệu.
> Không lặp lại tổng quan: xem [tong-quan-cac-pipeline.md](../tong-quan-cac-pipeline.md). Chặng raw (nạp từ nguồn) nằm ở file chi tiết khác trong thư mục này; file này bắt đầu từ lúc **đủ Asset raw**.
> Nguồn dẫn dạng `đường/dẫn:dòng`. Viết tắt: `dbt/` = `src/dbt_lakehouse/`, `dags/` = `src/airflow/dags/`.

## Mục lục

1. [Bức tranh các chặng và bảng tham số](#1-bức-tranh-các-chặng-và-bảng-tham-số)
2. [Cơ chế chung](#2-cơ-chế-chung)
3. [DAG `core_silver_dwh`](#3-dag-core_silver_dwh)
4. [Cách dựng silver, dwh, seed và danh sách model](#4-cách-dựng-silver-dwh-seed-và-danh-sách-model)
5. [Tầng dq](#5-tầng-dq)
6. [Bảy DAG `mart_*` và Write–Audit–Publish](#6-bảy-dag-mart_-và-writeauditpublish)
7. [Test mart đối chiếu dwh](#7-test-mart-đối-chiếu-dwh)
8. [Danh sách mart theo DAG](#8-danh-sách-mart-theo-dag)
9. [DAG `iceberg_maintenance`](#9-dag-iceberg_maintenance)
10. [Kiểm phủ DAG](#10-kiểm-phủ-dag)
11. [Superset đọc mart](#11-superset-đọc-mart)
12. [Chạy tay, chạy lại khi lỗi](#12-chạy-tay-chạy-lại-khi-lỗi)
13. [Lỗi đã biết và chỗ mã khác doc cũ](#13-lỗi-đã-biết-và-chỗ-mã-khác-doc-cũ)
14. [Điểm cần lưu ý và rủi ro](#14-điểm-cần-lưu-ý-và-rủi-ro)
15. [Chưa xác minh](#15-chưa-xác-minh)

---

## 1. Bức tranh các chặng và bảng tham số

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  RAW["13 DAG ingest_raw_*<br/>phát Asset lakehouse/raw/*"] -->|"đủ 13 Asset<br/>kể từ lần chạy trước"| CORE
  subgraph CORE["core_silver_dwh (36 model/seed, 60 task)"]
    direction LR
    R["kiem_tra_doi_chieu<br/>assert_recon_latest_ok"] --> C["core (Cosmos)<br/>seed + silver + dwh<br/>test sau từng model"] --> P["kiem_tra_pii<br/>assert_no_pii_columns"] --> D["cong_bo_core"]
  end
  D -->|"Asset lakehouse/core_silver_dwh"| M
  subgraph M["7 DAG mart_* (chung pool 2 slot)"]
    direction LR
    Q["(chỉ mart_chat_luong_du_lieu)<br/>dq.* 6 model"] --> W["ghi_va_kiem_tra<br/>dbt build wap=true<br/>vào audit_mart_*"] --> U["cong_bo_mart<br/>publish_marts"]
  end
  U --> BI["Superset (user bi)<br/>chỉ đọc mart_*"]
  MAINT["iceberg_maintenance<br/>03:30, lịch riêng"] -.-> CORE
  MAINT -.-> M
```

| DAG | Lịch / kích hoạt | Số task | Nguồn |
|---|---|---|---|
| `core_silver_dwh` | Asset: đủ 13 `lakehouse/raw/*` | 60 (đo bằng `airflow tasks list`) | `dags/lakehouse_core.py:19-36` |
| `mart_chat_luong_du_lieu` | Asset `lakehouse/core_silver_dwh` | 8 (6 `dq.*` + 2) | `dags/lakehouse_mart.py:19-43` |
| `mart_chi_tieu`, `mart_dieu_hanh`, `mart_hoat_dong`, `mart_moi_truong`, `mart_tai_san_cong`, `mart_tien_do_bieu` | Asset `lakehouse/core_silver_dwh` | 2 mỗi DAG | cùng file |
| `iceberg_maintenance` | cron `MAINTENANCE_CRON` (mặc định `30 3 * * *`, giờ VN) | 2 | `dags/iceberg_maintenance.py:12` |

Tham số / biến môi trường liên quan (mặc định đọc từ mã):

| Tên | Mặc định | Dùng ở | Nguồn |
|---|---|---|---|
| `DBT_PROJECT_DIR` | `/opt/dbt` | mọi DAG dbt, nơi đọc `target/manifest.json` | `dags/ioc_lakehouse_common.py:21`, `dags/lakehouse_dag_groups.py:12` |
| `DBT_BIN` | `/opt/venv/bin/dbt` | operator Cosmos | `dags/ioc_lakehouse_common.py:22` |
| Pool `dbt_heavy` | 2 slot (xác nhận `airflow pools list`) | mọi task dbt/Cosmos | `dags/ioc_lakehouse_common.py:57,59` |
| `retries` / `retry_delay` | 2 / 30 giây | mọi task | `dags/ioc_lakehouse_common.py:54` |
| `ALERT_WEBHOOK_URL` | không đặt | `alert_on_failure` | `dags/ioc_lakehouse_common.py:38-50` |
| `MAINTENANCE_CRON` | `30 3 * * *` | `iceberg_maintenance` | `dags/iceberg_maintenance.py:12` |
| `ICEBERG_RETENTION` | `7d` | `iceberg_maintenance` | `dags/iceberg_maintenance.py:22` |
| `GOV_COMPACT_SNAPSHOTS` | `300` | `gov_compact` | `dags/iceberg_maintenance.py:31` |
| var dbt `wap` | false | `generate_schema_name` | `dbt/macros/generate-schema-name.sql:9` |
| var dbt `dryrun` | false | `generate_schema_name`, `publish_marts`, `log_run_results` | `dbt/macros/generate-schema-name.sql:8` |
| var dbt `cdc_enabled`, `cdc_tables` | `true`, 4 bảng `report_*` | `union_engines` (silver đọc CDC state) | `dbt/dbt_project.yml:21-22` |
| var dbt `ext_sources` | `[demo]` | adapter `ext_*` trong silver | `dbt/dbt_project.yml:18` |

Số đo thật (log Airflow 21/12/2026, máy dev 10 GB, có việc chạy chồng): `core_silver_dwh` chạy 02:32:09 → 02:43:21 UTC (~11 phút); `mart_chat_luong_du_lieu` 02:43:48 → 02:48:07; `mart_tien_do_bieu` 02:50:44 → 02:52:14, trong đó `dbt build` 24 mục (3 model + 21 test) mất ~55 giây và bảng lớn nhất `so_lieu_da_duyet` (1.267.318 dòng) dựng 38,7 giây.

---

## 2. Cơ chế chung

### 2.1 Phân model vào DAG: `lakehouse_dag_groups.py`

Mục đích: một nơi duy nhất quyết định model/seed/test thuộc DAG nào. Không import Airflow nên script kiểm phủ dùng lại được (`dags/lakehouse_dag_groups.py:1-5`).

| Hàm | Việc | Nguồn |
|---|---|---|
| `nodes()` | Đọc `manifest.json`; **loại** mọi node có tag `crawl` và node phụ thuộc node `crawl` (nhánh `nap_crawl_analytics` chạy tay, không vào core/mart đêm) | `dags/lakehouse_dag_groups.py:22-28` |
| `dag_of(node)` | Seed → `core_silver_dwh`; `models/silver`, `models/dwh` → core; `models/dq` → `mart_chat_luong_du_lieu`; `models/mart/<x>/` → `mart_<x>`; `models/raw/...` → `ingest_raw_*` | `dags/lakehouse_dag_groups.py:31-50` |
| `grouped()` | Gom node theo DAG, sắp theo tên | `dags/lakehouse_dag_groups.py:53-60` |
| `foreign_tests(dag_id)` | Test chạm model của DAG này nhưng có model cha ở DAG **phía sau** (thứ hạng raw < core < mart) thì thuộc DAG hạ lưu nhất; trả về để **loại** khỏi DAG này | `dags/lakehouse_dag_groups.py:63-80` |
| `mart_tests()` | Mọi test có ít nhất một model mart làm cha (104 test); dùng để loại khỏi nhóm `dq` | `dags/lakehouse_dag_groups.py:83-88` |
| `select_paths(members)` | Sinh selector `path:<original_file_path>` cho Cosmos, không cần gắn tag trong `dbt_project.yml` | `dags/lakehouse_dag_groups.py:91-93` |
| `RECON_TEST`, `PII_TEST` | Tên test singular chạy thành task riêng trong core | `dags/lakehouse_dag_groups.py:18-19` |

Hệ quả: thêm model vào `models/silver|dwh` tự vào core; thêm thư mục `models/mart/<lĩnh vực>/` tự sinh DAG `mart_<lĩnh vực>` (sau `dbt parse` để manifest mới). `models/mart/dia_ban` (3 model, tag `crawl`) **không** có DAG đêm; bảng `iceberg.mart_dia_ban.*` do DAG `nap_crawl_analytics` dựng (chạy tay).

### 2.2 Asset nối chặng

```python
# dags/lakehouse_assets.py:7-11
def raw_asset(dag_id): return Asset(f"lakehouse/raw/{dag_id.removeprefix('ingest_raw_')}")
CORE_ASSET = Asset("lakehouse/core_silver_dwh")
```

- Core: `schedule=[raw_asset(d) for d in _grouped if d.startswith("ingest_raw_")]` (`dags/lakehouse_core.py:21`). Airflow 3 chạy DAG khi **mọi** Asset trong danh sách đã được cập nhật kể từ lần chạy trước của DAG đó. Danh sách lấy từ manifest nên hiện có **13** Asset (12 nhóm nguồn + `cdc_ioc`); `airflow assets list` xác nhận 13 `lakehouse/raw/*` + `lakehouse/core_silver_dwh`. Doc cũ ghi "đủ 12".
- Mart: `schedule=[CORE_ASSET]` (`dags/lakehouse_mart.py:23`).
- Task phát Asset là `EmptyOperator` có `outlets` (`cong_bo_raw`, `cong_bo_core`): chỉ chạy khi mọi task trước đạt, nên Asset chỉ phát khi cả chặng đạt.
- Run theo Asset không có `logical_date` (cột rỗng trong `list-runs`); run id dạng `asset_triggered__<thời điểm>_<mã>`.

### 2.3 Cosmos, pool, thử lại, cảnh báo

- `OPERATOR_ARGS = {"append_env": True, "install_deps": False, "pool": "dbt_heavy"}` (`dags/ioc_lakehouse_common.py:59`): mọi task dbt kế thừa env container (mật khẩu Trino), không chạy `dbt deps`, tranh nhau 2 slot. Tối đa 2 task dbt chạy cùng lúc **trên toàn hệ thống**, nên 7 DAG mart "song song" thực chất xếp hàng.
- Cùng `profiles.yml` với chạy tay: user Trino `dbt`, catalog `iceberg`, `threads: 2`, TLS qua `/certs/trino-cert.pem` (`dbt/profiles.yml`).
- `DEFAULT_ARGS`: 2 lần thử lại cách 30 giây, `on_failure_callback=alert_on_failure` (`dags/ioc_lakehouse_common.py:54`). Callback chạy **sau khi hết lần thử lại**: ghi log `PIPELINE LỖI: {...}` và POST JSON tới `ALERT_WEBHOOK_URL` nếu đặt (`:38-50`). Webhook hiện **chưa cấu hình** (doc cũ `luong-lakehouse-daily.md` mục 6), nên cảnh báo duy nhất là log và trạng thái đỏ trên UI.
- `dbt_operator_args()` (`dags/ioc_lakehouse_common.py:62-65`) cấp `project_dir`, `profile_config`, `dbt_executable_path` cho operator Cosmos dựng tay (`kiem_tra_doi_chieu`, `kiem_tra_pii`, `ghi_va_kiem_tra`, `cong_bo_mart`).

### 2.4 Hook dbt: nhật ký `gov` cho **mỗi** task

`dbt_project.yml:25-28` khai `on-run-start: gov_setup()` và `on-run-end: log_run_results(results)`.

- `gov_setup` (`dbt/macros/governance/gov-setup.sql:2-14`): `create schema if not exists iceberg.gov` và `create table if not exists` cho `gov.recon_result`, `gov.run_log`. Idempotent.
- `log_run_results` (`:18-30`): ghi một dòng/node (`run_id`, `command`, `node_id`, `status`, `rows_affected`, `execution_seconds`, `message` cắt 500 ký tự) vào `gov.run_log`; bỏ qua khi `dryrun`.
- Mỗi task Cosmos là một lần gọi dbt riêng nên **mỗi task** tạo ít nhất 1 snapshot cho `gov.run_log` (thêm khi đối chiếu ghi `recon_result`). Đây là gốc của việc cần `gov_compact` (mục 9.3). Log mẫu: task `core.stg_report_form.run` ghi "2 project hooks, 1 table model, PASS=3".

---

## 3. DAG `core_silver_dwh`

Mã: `dags/lakehouse_core.py` (36 dòng). Thứ tự: `kiem_tra_doi_chieu >> core >> kiem_tra_pii >> cong_bo_core` (`:36`). `max_active_runs=1`, `catchup=False`, tags `lakehouse`, `core`.

### 3.1 Kích hoạt

Đủ 13 Asset raw (mục 2.2). Ngày thường 02:00 các `ingest_raw_*` chạy cùng lịch `LAKEHOUSE_CRON`; khi cái cuối phát Asset thì core khởi động. Nếu một nhóm raw lỗi, core **không** chạy (đứng chờ). Chạy lại riêng nhóm lỗi có đủ để core tự chạy hay không: chưa kiểm chứng bằng thử nghiệm (doc cũ nói cần trigger tay; mục 15). Trigger tay core luôn được: `airflow dags trigger core_silver_dwh`.

### 3.2 Task `kiem_tra_doi_chieu` (chốt chặn trước silver)

- `DbtTestLocalOperator(select="assert_recon_latest_ok")` (`dags/lakehouse_core.py:25`), tức `dbt test --select assert_recon_latest_ok`.
- Test (`dbt/tests/gov/assert_recon_latest_ok.sql:1-14`) đọc `iceberg.gov.recon_result`, tách hai mức bằng `coalesce(note,'full')`: mức `light` (đối chiếu nhẹ hằng ngày của bảng nạp tăng dần) và mức `full` (checksum toàn bảng). Với **mỗi cặp (target_table, mức)** lấy lần `checked_at` mới nhất và trả về dòng có `status <> 'OK'`. Test đạt khi **không trả dòng nào**.
- Vì sao tách mức: FAIL của lần checksum hằng tuần không bị lần đối chiếu nhẹ hôm sau (OK) che mất. Gỡ bằng cách nạp lại `{full_refresh: true, recon_mode: full}` (chú thích trong file test).
- `recon_result` (post-hook `reconcile` của raw ghi): cột `run_id, checked_at, layer, target_table, source_ref, src_rows, tgt_rows, src_sig, tgt_sig, sample_k, sample_match, status, note` (`gov-setup.sql:4-9`). Trạng thái 21/12/2026: ~2.770 dòng lịch sử, **151 cặp (bảng, mức) mới nhất, 0 cặp không đạt** (khớp việc `kiem_tra_doi_chieu` đạt trong các run hôm nay).
- Hết thử lại mà vẫn FAIL: task đỏ, `core` không chạy (mọi task đầu của core là hạ lưu của `kiem_tra_doi_chieu`, xác nhận bằng DagBag), `alert_on_failure` log + webhook.
- Chạy tay: `docker exec -w /opt/dbt ioc-airflow /opt/venv/bin/dbt test --select assert_recon_latest_ok`. Xem dòng lỗi: `select * from iceberg.gov.recon_result where status <> 'OK' order by checked_at desc`.
- Lỗi thường gặp: nguồn thay đổi giữa lúc nạp và lúc đối chiếu gây FAIL giả (`co-che-nap-va-cong-bo-du-lieu.md` mục 1): nạp lại model đó rồi clear task.

### 3.3 Nhóm `core` (Cosmos `DbtTaskGroup`)

Cấu hình (`dags/lakehouse_core.py:26-33`):

| Tham số | Giá trị | Ý nghĩa |
|---|---|---|
| `load_method` | `DBT_MANIFEST` | Đọc `target/manifest.json` (sinh bởi `dbt parse` lúc khởi động container), không parse dbt khi Airflow phân tích DAG |
| `test_behavior` | `AFTER_EACH` | Model có test sinh 2 task `core.<m>.run` rồi `core.<m>.test`; model không test chỉ có `core.<m>_run` |
| `select` | `path:` của 36 model/seed | Chỉ model của core |
| `should_detach_multiple_parents_tests` | `True` | Test nhiều model cha (`relationships`) tách thành task riêng chạy **sau khi mọi model cha dựng và test xong** |
| `exclude` | `foreign_tests(core)` | Loại 14 test đối chiếu mart với dwh (chạy ở DAG mart, mục 7) |

Hệ quả đo bằng DagBag:
- `core.stg_report_form.run` chỉ có hạ lưu là `core.stg_report_form.test`; `.test` mới mở cho model con (`core.dim_bieu.run`) và test `relationships`. Test lỗi (severity error) thì model con **không chạy**.
- Test `relationships_fct_trang_thai_bieu_form_key__...__ref_dim_bieu__test` có tiền nhiệm `dim_bieu.test` và `fct_trang_thai_bieu.test`, hạ lưu là `kiem_tra_pii`. Đây là sửa lỗi cũ: test từng chạy ngay sau `dim_bieu` rồi so với `fct_trang_thai_bieu` **bản cũ** (`luong-lakehouse-daily.md` mục 4, "hai lần core lỗi").
- Có 4 test detach `relationships_*`; 2 cái trên `stg_user_org_unit` đặt `severity: warn` (`dbt/models/silver/_schema.yml:177-184`).
- Seed `pii_register` là `core.pii_register.seed` + `core.pii_register.test`; phụ thuộc `kiem_tra_doi_chieu`.

Tính chất ghi: model chạy `CREATE OR REPLACE TABLE` (`+materialized: table`, `+on_table_exists: replace`, `dbt_project.yml:37-39`). **Không có WAP ở silver/dwh**: bảng cũ bị thay ngay khi model dựng xong, test chạy sau. Nếu test fail, bảng mới (có thể sai) đã được ghi và mart không chạy, nhưng ai đọc trực tiếp silver/dwh vẫn thấy dữ liệu mới.

Idempotency: chạy lại cả DAG an toàn (mọi bảng dựng lại từ raw). Chạy lại một task `core.<m>.run` cũng an toàn; model con đã chạy xong **không** tự chạy lại (phải clear task con).

### 3.4 `kiem_tra_pii`

- `DbtTestLocalOperator(select="assert_no_pii_columns")` (`dags/lakehouse_core.py:34`); có 18 tiền nhiệm (task cuối của core và các test `relationships`).
- Test (`dbt/tests/gov/assert_no_pii_columns.sql:1-5`): join `information_schema.columns` với seed `pii_register` theo tên cột (không phân biệt hoa thường) trong schema `raw`, `silver`, `dwh`, `mart_%` và `audit_mart_%`. Có dòng là FAIL. **Không quét `dq` và `gov`.**
- `pii_register` (`dbt/seeds/gov/pii_register.csv`, schema `gov`, 19 dòng): tên cột nhạy cảm cùng lý do (hash mật khẩu, security stamp, cccd, phone, email, avatar, token, `user_agent`, `ip_address`, `snapshot`, `thong_tin_chung_nguoi_quan_ly`...).
- Chỉ theo **tên cột**: dữ liệu cá nhân nằm trong cột khác tên không bị bắt (quét theo nội dung chỉ có ở luồng crawl).
- FAIL: `cong_bo_core` không chạy, mart không chạy; silver/dwh đã ghi (mục 3.3). Xử lý: bỏ cột khỏi model/raw (`select_except`) rồi chạy lại.

### 3.5 `cong_bo_core`

`EmptyOperator(outlets=[CORE_ASSET])` (`dags/lakehouse_core.py:35`). Phát Asset `lakehouse/core_silver_dwh` làm 7 DAG mart tự chạy. Clear task này phát lại Asset và kích hoạt mart lần nữa.

### 3.6 Kiểm tra kết quả core

```sql
select table_schema, count(*) from iceberg.information_schema.tables
where table_schema in ('silver','dwh') group by 1;      -- 24 và 14 (đo 21/12/2026)
select node_id, status, rows_affected, execution_seconds from iceberg.gov.run_log
order by logged_at desc limit 50;                        -- kết quả từng node lần gần nhất
```

`silver` có 24 bảng nhưng core chỉ có 21 model silver: 3 bảng còn lại là model `crawl` (`stg_analytics_*`, ngoài DAG đêm).

---

## 4. Cách dựng silver, dwh, seed và danh sách model

### 4.1 Cơ chế

| Cơ chế | Chi tiết | Nguồn |
|---|---|---|
| Hợp nhất 6 engine báo cáo | Macro `union_engines(table, cols)` sinh `union all` qua `var('kho_engines')` (public, phuonglaocai, xatranyen, khcnbc, snnmt, syt); chọn cột **theo tên**; `public` đổi nhãn thành `kho='stc'` | `dbt/macros/union-engines-and-ext.sql:4-10` |
| Đọc CDC thay batch | Khi `cdc_enabled` và bảng thuộc `cdc_tables` (`report_form/sheet/row/cell`), kho `public` đọc `raw_cdc_state_ioc_public__<bảng>` thay `raw_public__<bảng>` | `:7` |
| Nguồn ngoài | `union_ext(entity, cols)` nối `ext_<nguồn>__<thực thể>` cho mỗi `var('ext_sources')` (hiện `demo`), chọn cột theo tên | `:14-19` |
| Hợp đồng enforced | 4 model `stg_report_form`, `stg_report_sheet`, `stg_bieu_danh_muc`, `stg_bieu_so_lieu` khai `contract: {enforced: true}` và `data_type` từng cột; lệch tên/kiểu thì dbt từ chối dựng | `dbt/models/silver/_schema.yml:8,55,110,128` |
| Khóa thay thế | Khóa chuỗi ghép `kho || ':' || id` (`form_key`, `sheet_key`) có test `unique`, `not_null`; không dùng hash. Mã dòng biểu phẳng ở raw là `md5(nội dung dòng)` | `dbt/models/silver/stg_report_form.sql:10`, `stg_report_sheet.sql:10-11`, `macros/bieu-so-lieu-passthrough.sql:71` |
| Chuẩn hóa | `ngay_ky` từ kỳ `D2026-10-18` bằng `regexp_like`; `coalesce(status,'chua_phat_sinh')`; tên cột Việt hóa | `stg_report_sheet.sql:16-18` |
| Bỏ cột nhạy cảm sớm | `select_except(relation, exclude)` ở raw: đọc cột thật của bảng nguồn, bỏ cột trong danh sách, thêm `_loaded_at`, `_run_id`, `_op`; kiểu JSON ép thành chuỗi | `dbt/macros/select-except.sql:3-22` |
| Dim / fact | `dim_*` là bảng làm sạch kèm cờ (`has_bang_phang`, `da_xoa`); `fct_*` hạt mịn 1 dòng/đối tượng; giá trị phụ thuộc "bây giờ" (quá hạn, số phút từ lần đo) tính theo giờ chạy | `dwh/dim_bieu.sql:6`, `dwh/fct_nhiem_vu.sql:3-5` |
| Helper | `md5_hex`, `md5_uuid`, `hours_between` (`date_diff` ms / 3,6 triệu) | `union-engines-and-ext.sql:23-35` |
| Test khai báo | silver: `unique`/`not_null` khóa, `accepted_values` trạng thái, `relationships` (một số `warn`); dwh: `unique`/`not_null` khóa, `relationships` `fct_trang_thai_bieu.form_key → dim_bieu` | `silver/_schema.yml`, `dwh/_schema.yml:4-58` |

Giới hạn đã nêu ở doc cũ (không kiểm lại lần này): `stg_bieu_so_lieu` nhánh nội bộ nhận mọi ô không null, không lọc `phien_ban`/`duyet_luc` (`05b` mục 9 #3); `dim_ky` chỉ nhận kỳ dạng ngày (`dim_ky.sql:3-8`).

### 4.2 Danh sách model core (36)

**Seed (1):** `pii_register`: sổ cột nhạy cảm cho test PII.

**Silver (21):**

| Model | Mô tả |
|---|---|
| `stg_report_form` | Định nghĩa biểu mọi kho = 6 engine ∪ nguồn ngoài (contract) |
| `stg_report_sheet` | Tờ khai = biểu × kỳ; trạng thái `nhap/cho_duyet/da_duyet/tra_lai/chua_phat_sinh` (contract) |
| `stg_bieu_danh_muc` | Danh mục biểu có số liệu phẳng: (kho, bảng) → mã biểu (contract) |
| `stg_bieu_so_lieu` | Số liệu biểu phẳng dạng dài, 1 dòng = 1 ô (contract) |
| `stg_report_form_acl` | Quyền truy cập từng biểu theo người dùng |
| `stg_report_han_nop` | Hạn nộp báo cáo theo biểu |
| `stg_nguoi_dung` | Người dùng, đã bỏ mật khẩu/email/SĐT/CCCD/ngày sinh |
| `stg_org_unit` | Cây đơn vị, cờ `da_xoa` |
| `stg_user_org_unit` | Người dùng thuộc đơn vị, kèm chức vụ/chức danh |
| `stg_audit_record` | Nhật ký thao tác, bỏ cột `detail` (văn bản tự do) |
| `stg_dieu_hanh_nhiem_vu` | Nhiệm vụ điều hành |
| `stg_dieu_hanh_phan_anh` | Phản ánh hiện trường (đã ẩn danh ở nguồn) |
| `stg_de_an_xhcn_bao_cao` | Báo cáo Đề án xã, phường XHCN (`loai` = `tc`/`nv`) |
| `stg_skhcn_so_lieu` | Số liệu Sở KHCN: ô chỉ tiêu × kỳ |
| `stg_tinh_uy_chi_tieu` | Chỉ tiêu Tỉnh ủy (đã làm phẳng) |
| `stg_tai_san_cong` | Tài sản công, không có tên người quản lý |
| `stg_iot_measurements` | Số đo trạm quan trắc tách từ JSON `iceberg.raw.iot__stations_raw` |
| `ext_demo__report_form`, `ext_demo__report_sheet`, `ext_demo__bieu_danh_muc`, `ext_demo__bieu_so_lieu` | Adapter nguồn `demo` (CSV/XLSX) sang 4 hợp đồng canonical |

**Dwh (14):**

| Model | Mô tả |
|---|---|
| `dim_bieu` | Biểu mọi kho + `has_bang_phang` (join danh mục) |
| `dim_don_vi` | Cây đơn vị + đường dẫn + cấp (đệ quy), bỏ đơn vị xóa mềm |
| `dim_ky` | Kỳ báo cáo từ tờ khai ∪ số liệu phẳng |
| `dim_nguoi_dung` | Người dùng + đơn vị chính, không dữ liệu nhạy cảm |
| `fct_trang_thai_bieu` | Tiến độ nhập/trình/duyệt, 1 dòng/tờ khai, kèm `gio_tu_trinh_den_duyet` |
| `fct_so_lieu_da_duyet` | Số liệu phẳng dạng dài kèm nhãn cột/tên biểu |
| `fct_chi_tieu_skhcn` | Chỉ tiêu Sở KHCN × kỳ (số nhập, số duyệt) |
| `fct_chi_tieu_tinh_uy` | Chỉ tiêu Tỉnh ủy: kế hoạch năm vs giá trị đã duyệt |
| `fct_hoat_dong_nguoi_dung` | Hoạt động theo ngày × hành động |
| `fct_nhiem_vu` | Nhiệm vụ điều hành + `qua_han`, `hoan_thanh_tre` |
| `fct_phan_anh` | Phản ánh hiện trường |
| `fct_tai_san_cong` | 1 dòng/tài sản |
| `fct_tien_do_de_an_xhcn` | Tiến độ Đề án XHCN (`nv`/`tc`) |
| `fct_iot_measurements` | Số đo trạm, hạt (ma_tram, ma_chi_so, thoi_diem_do) |

(Mô tả lấy từ dòng chú thích đầu mỗi file `.sql`; số lượng đối chiếu bằng `airflow tasks list` và DagBag: 21 silver + 14 dwh + 1 seed = 36.)

---

## 5. Tầng dq

Sáu model, schema `dq` (`dbt_project.yml:46-47`), alias bỏ tiền tố `dq_`. Thuộc DAG `mart_chat_luong_du_lieu` (`dags/lakehouse_dag_groups.py:95,125-126`), **không** thuộc core. Ghi **thẳng** vào `dq.*` (không WAP), không có test.

| Model (bảng) | Logic | Đo 21/12/2026 (`so_dong_loi / tong_dong`) |
|---|---|---|
| `dq_acl_mo_coi` (`dq.acl_mo_coi`) | `stg_report_form_acl` ⟕ `dim_bieu` theo (kho, ma_bieu), giữ dòng không có biểu | 19 / 782 |
| `dq_han_nop_mo_coi` | `stg_report_han_nop` ⟕ `dim_bieu`, giữ dòng mồ côi | 89 / 243 |
| `dq_sheet_da_duyet_thieu_so_lieu` | Tờ khai `da_duyet` mà `stg_bieu_so_lieu` không có (kho, bảng, kỳ); cột `nguyen_nhan` = `bieu_chua_co_bang_phang` hoặc `thieu_so_lieu_ky` | 4 / 2.107 |
| `dq_sheet_thieu_trang_thai` | Tờ khai `chua_phat_sinh` mà `nguon_tao <> 'seed'` | 0 / 2.107 |
| `dq_so_lieu_phang_trung_o` | Nhóm (kho, bảng, kỳ, ma_dong, cột) có > 1 dòng | 0 dòng |
| `dq_ket_qua_tong_hop` | 1 dòng/kiểm tra: `kiem_tra`, `muc_do`, `so_dong_loi`, `tong_dong`, `chay_luc`; danh sách **4** kiểm tra khai cứng trong Jinja (`dq_ket_qua_tong_hop.sql:3-8`) | 4 dòng |

Mức độ khai cứng: acl `cao`, han_nop `trung_binh`, sheet_da_duyet `cao`, thieu_trang_thai `thap`. Số đo đọc từ `iceberg.mart_chat_luong_du_lieu.ket_qua_tong_hop` (chạy lúc 06:00 UTC ngày 21/12).

Phụ thuộc trong DAG (DagBag): 4 model kiểm tra → `dq.dq_ket_qua_tong_hop_run` → `ghi_va_kiem_tra`; `dq.dq_so_lieu_phang_trung_o_run` nối thẳng `ghi_va_kiem_tra`. `dq_so_lieu_phang_trung_o` được dựng nhưng **không** vào `dq_ket_qua_tong_hop` và không có mart: không ai đọc kết quả của nó (mục 13).

Cấu hình nhóm: `DbtTaskGroup(group_id="dq", select=select_paths(dq), exclude=mart_tests())` với `test_behavior=AFTER_EACH` (`dags/lakehouse_mart.py:30-36`). `exclude=mart_tests()` là sửa lỗi cũ: nhóm dq từng kéo theo test đối chiếu mart với dwh, chạy khi bảng mart còn **bản cũ**; test mart giờ chỉ chạy ở `ghi_va_kiem_tra` trên bản audit (mục 7). Hiện nhóm dq chỉ có task `*_run` vì không test nào gắn model dq.

Chạy tay riêng dq: `dbt run --select path:models/dq` (cần `dim_bieu` và silver đã có); xem kết quả: `select * from iceberg.dq.ket_qua_tong_hop`.

---

## 6. Bảy DAG `mart_*` và Write–Audit–Publish

Mã: `dags/lakehouse_mart.py`. Hàm `build(dag_id, members)` dựng DAG; vòng ở `:40-43` chỉ dựng DAG đang được hỏi (`get_parsing_context().dag_id`) để đỡ RAM.

### 6.1 Cấu trúc 2 bước

```python
# dags/lakehouse_mart.py:25-29
write_audit = DbtBuildLocalOperator(task_id="ghi_va_kiem_tra", select=" ".join(marts), vars={"wap": True}, **dbt_operator_args())
publish = DbtRunOperationLocalOperator(task_id="cong_bo_mart", macro_name="publish_marts", args={"models": marts}, **dbt_operator_args())
write_audit >> publish
```

Với `mart_chat_luong_du_lieu`, nhóm `dq` được nối trước `write_audit` (`:36`).

### 6.2 Biến `wap` và schema `audit_*`

`generate_schema_name` (`dbt/macros/generate-schema-name.sql:6-10`):

```jinja
{%- set name = target.schema if custom_schema_name is none else custom_schema_name | trim -%}
{%- if var('dryrun', false) -%}dryrun_{{ name }}
{%- elif var('wap', false) and node.resource_type == 'model' and name.startswith('mart_') -%}audit_{{ name }}
{%- else -%}{{ name }}{%- endif -%}
```

- Dùng đúng tên schema khai báo, **không** ghép tiền tố target schema.
- `wap=true`: chỉ **model** có schema bắt đầu `mart_` đổi sang `audit_<schema>`. Model dq, silver, dwh không đổi. Test đọc bản audit vì `ref('mart_x')` trong cùng lần chạy trỏ tới relation ở schema audit.
- Schema mart khai ở `dbt_project.yml:50-65` (6 thư mục) và bằng `config(schema='mart_moi_truong')` trong 2 file của `moi_truong` (dòng 1), vì `dbt_project.yml` **không** liệt kê `moi_truong`.
- Trino hiện có 7 schema audit: `audit_mart_chat_luong_du_lieu` (5 bảng), `chi_tieu` (2), `dieu_hanh` (3), `hoat_dong` (2), `moi_truong` (2), `tai_san_cong` (1), `tien_do_bieu` (3): đúng số bảng mart.
- Bảng audit **không bị xóa sau publish**; lần sau bị ghi đè bằng `CREATE OR REPLACE`.

### 6.3 Bước `ghi_va_kiem_tra`: `dbt build --select <các mart> --vars '{wap: true}'`

- **Đầu vào**: bảng dwh/dq/silver đã có; danh sách mart của DAG (`marts` = node có đường dẫn `models/mart/`, `dags/lakehouse_mart.py:20`).
- **Xử lý**: `dbt build` dựng từng mart vào `audit_mart_<x>.<alias>` (CTAS) rồi chạy mọi test gắn các mart đó. Chọn test theo kiểu eager mặc định (test có **ít nhất một** cha được chọn), nên test đối chiếu mart với dwh cũng chạy; không dùng `--indirect-selection cautious`, nếu không các test này bị bỏ qua (`co-che-nap-va-cong-bo-du-lieu.md` mục 2).
- **Log thật** (`mart_tien_do_bieu`, 21/12/2026 02:50-02:51): "1 of 22 OK created sql table model audit_mart_tien_do_bieu.danh_sach_bieu [CREATE TABLE (717 rows)]", `trang_thai_bieu` 2.107 dòng/14,16 giây, `so_lieu_da_duyet` 1.267.318 dòng/38,69 giây, "Done. PASS=24 WARN=0 ERROR=0 SKIP=0 TOTAL=24".
- **Đầu ra**: bảng `audit_mart_*` và kết quả test. Test `severity: warn` không làm task đỏ (hiện chỉ `not_null` của `mart_tai_san_cong__tai_san.ten_tai_san`, `mart/tai_san_cong/_schema_tai_san_cong.yml:21`).
- **Lỗi**: test error hoặc model lỗi thì `dbt build` thoát khác 0, task đỏ, thử lại tối đa 2 lần (mỗi lần dựng lại toàn bộ audit), `cong_bo_mart` thành `upstream_failed`, **bảng `mart_*` đang phục vụ BI giữ nguyên bản cũ**.

### 6.4 Bước `cong_bo_mart`: macro `publish_marts`

Nguồn `dbt/macros/publish-marts.sql:8-30`. Quy trình:

1. Đang parse (`execute` false) thì trả rỗng (`:9`).
2. Từ chối khi `dryrun` (`:10`) hoặc `models` không phải danh sách (`:11`).
3. **Pha kiểm tra toàn bộ trước khi đổi bất cứ thứ gì** (`:12-22`): mỗi tên phải có trong `graph.nodes`; schema suy từ `node.schema` (bỏ tiền tố `audit_`) phải bắt đầu `mart_`; bảng nguồn `audit_<schema>.<alias>` phải tồn tại (`adapter.get_relation`), nếu không báo "chưa có audit_... (chạy dbt run --vars '{wap: true}' trước)". Thiếu một bảng là dừng, chưa đổi bảng nào.
4. **Pha công bố** (`:23-29`), từng bảng theo thứ tự:
   ```sql
   create schema if not exists iceberg."mart_x";
   create or replace table iceberg."mart_x"."bang" as select * from iceberg."audit_mart_x"."bang";
   select count(*) from iceberg."mart_x"."bang";   -- log "PUBLISH ... : N dòng"
   ```
5. `CREATE OR REPLACE TABLE` của Iceberg là **một commit**: người đọc thấy bản cũ hoặc bản mới; snapshot cũ còn trong retention (rollback bằng `rollback_to_snapshot`, `co-che-nap-va-cong-bo-du-lieu.md` mục 4).

Tính nguyên tử: **theo từng bảng, không theo cả danh sách** (chú thích `:6`). Nếu bảng thứ 2 lỗi giữa chừng: bảng 1 đã là bản mới, bảng 2 trở đi còn bản cũ (trạng thái lai). Task đỏ, sau 30 giây thử lại chạy lại macro từ đầu; chỉ là `create or replace ... as select *` từ audit nên chạy lại an toàn và hội tụ. Hết thử lại vẫn lỗi thì mart lai cho đến khi chạy lại tay.

Log mẫu: `PUBLISH "iceberg"."audit_mart_tien_do_bieu"."so_lieu_da_duyet" -> iceberg."mart_tien_do_bieu"."so_lieu_da_duyet": 1267318 dòng`.

Lưu ý: `publish_marts` **không** kiểm tra audit có "mới" không, chỉ kiểm tra tồn tại. Gọi tay khi audit là bản của lần chạy cũ sẽ công bố dữ liệu cũ/hỏng. Trong DAG an toàn vì chỉ chạy sau `ghi_va_kiem_tra` đạt. CTAS tạo bảng đích mới nên thuộc tính/ghi chú đặt riêng trên bảng đích cũ có được giữ không: chưa xác minh (mục 15).

### 6.5 Trạng thái, idempotency, theo dõi

| Câu hỏi | Trả lời |
|---|---|
| Chạy lại cả DAG? | An toàn: dựng lại audit rồi thay mart |
| Chạy lại chỉ `cong_bo_mart`? | An toàn **nếu** `ghi_va_kiem_tra` của đúng lần đó đã đạt |
| Chạy lại chỉ `ghi_va_kiem_tra`? | An toàn, mart không đổi cho đến khi publish |
| Ai cảnh báo? | `alert_on_failure` (log + webhook nếu cấu hình) |
| Kiểm kết quả | `select count(*) from iceberg.mart_x.bang` so với bản audit; `gov.run_log` theo `node_id`; `select * from iceberg.mart_x."bang$snapshots" order by committed_at desc` |

---

## 7. Test mart đối chiếu dwh

- 23 test singular trong `dbt/tests/mart/`: 18 file `assert_mart_*_khop_nguon` (và `assert_mart_phan_anh_khop_dwh`) so số dòng/tổng với bảng nguồn, 5 file `assert_mart_*_khoa_ket_hop_duy_nhat`. Thêm test chung khai ở `_schema_<lĩnh vực>.yml` (`unique`, `not_null`, `accepted_values`). Mỗi test có `tags: [dq_<dimension>]` và `meta.dimension/description`.
- Mẫu (`tests/mart/assert_mart_phan_anh_khop_dwh.sql:3-6`): đếm dòng `ref('mart_dieu_hanh__phan_anh')` và `ref('fct_phan_anh')`; trả dòng khi `m.n <> d.n or m.n = 0`. Trong `ghi_va_kiem_tra` (wap) `ref` mart trỏ **bản audit**, nên kiểm đúng bản sắp công bố trước khi thay bản cũ.
- Phân bổ 104 test có mart làm cha (DagBag): `mart_chat_luong_du_lieu` 25, `mart_dieu_hanh` 20, `mart_tien_do_bieu` 19, `mart_chi_tieu` 13, `mart_moi_truong` 12, `mart_hoat_dong` 11, `mart_tai_san_cong` 4. Trong đó **14** test chạm cả model core và mart (đối chiếu mart với dwh) bị loại khỏi core bằng `foreign_tests` và chạy ở DAG mart. Tổng test toàn dự án: 146.
- **Lỗi đã biết (đã sửa trong mã)**: trước khi có `foreign_tests`/`mart_tests`, test này chạy trong core hoặc nhóm dq khi bảng mart còn **bản cũ** của hôm trước, nên kết quả không phản ánh bản mới. Hiện core loại (`dags/lakehouse_core.py:33`), nhóm dq loại (`dags/lakehouse_mart.py:36`), chỉ `ghi_va_kiem_tra` chạy. **Dạng còn lại**: chạy tay `dbt test` mà không đặt `--vars '{wap: true}'` thì test so mart **đang phục vụ** với dwh mới, có thể fail oan khi dwh vừa đổi mà mart chưa publish.
- `mart_chat_luong_du_lieu__do_phu_bang_phang` tính từ `dim_bieu` (có `group by kho`) nên test đối chiếu theo tổ hợp, không so dòng 1-1.

---

## 8. Danh sách mart theo DAG

Tổng **18** bảng mart trong 7 DAG (ngoài ra 3 bảng `mart_dia_ban` do luồng crawl). Phần lớn là `select *` từ dwh/dq (sao chép nguyên; đánh đổi dung lượng lấy quyền Trino đơn giản, `dbt_project.yml:48-49`).

| DAG | Bảng mart | Nguồn | Mô tả |
|---|---|---|---|
| `mart_chat_luong_du_lieu` (+6 dq) | `acl_mo_coi` | `dq_acl_mo_coi` | ACL trỏ biểu không tồn tại (có `user_name`) |
| | `han_nop_mo_coi` | `dq_han_nop_mo_coi` | Hạn nộp trỏ biểu không tồn tại |
| | `sheet_da_duyet_thieu_so_lieu` | `dq_sheet_da_duyet_thieu_so_lieu` | Tờ khai duyệt thiếu số liệu phẳng |
| | `ket_qua_tong_hop` | `dq_ket_qua_tong_hop` | 1 dòng/kiểm tra DQ |
| | `do_phu_bang_phang` | `dim_bieu` | Tổng biểu, số biểu có bảng phẳng, `pct` theo kho |
| `mart_tien_do_bieu` | `danh_sach_bieu` | `dim_bieu` | Danh sách biểu và tình trạng bảng phẳng |
| | `so_lieu_da_duyet` | `fct_so_lieu_da_duyet` | Số liệu dạng dài (1.267.318 dòng) |
| | `trang_thai_bieu` | `fct_trang_thai_bieu` | Tiến độ nhập/trình/duyệt |
| `mart_chi_tieu` | `skhcn` | `fct_chi_tieu_skhcn` | Chỉ tiêu Sở KHCN |
| | `tinh_uy` | `fct_chi_tieu_tinh_uy` | Chỉ tiêu Tỉnh ủy |
| `mart_dieu_hanh` | `de_an_xhcn` | `fct_tien_do_de_an_xhcn` | Tiến độ Đề án XHCN |
| | `nhiem_vu` | `fct_nhiem_vu` | Nhiệm vụ điều hành |
| | `phan_anh` | `fct_phan_anh` | Phản ánh hiện trường |
| `mart_hoat_dong` | `hoat_dong_ngay` | `fct_hoat_dong_nguoi_dung` | Hoạt động theo ngày × hành động |
| | `nguoi_dung_theo_nhom` | `dim_nguoi_dung` | Đếm người dùng theo nhóm quyền (không định danh) |
| `mart_moi_truong` | `gia_tri_moi_nhat` | `fct_iot_measurements` | Giá trị mới nhất mỗi (trạm, chỉ số), giờ VN, `so_phut_tu_lan_do` |
| | `theo_gio` | `fct_iot_measurements` | TB/nhỏ nhất/lớn nhất/số lần đo theo giờ |
| `mart_tai_san_cong` | `tai_san` | `fct_tai_san_cong` | Tài sản công |

Giá trị phụ thuộc "bây giờ" (`so_phut_tu_lan_do`, `qua_han`) chỉ cập nhật khi pipeline đêm chạy.

---

## 9. DAG `iceberg_maintenance`

Mã: `dags/iceberg_maintenance.py`. Cron `MAINTENANCE_CRON` (mặc định `30 3 * * *`, múi giờ `Asia/Ho_Chi_Minh` qua `START`, `dags/ioc_lakehouse_common.py:18-19`), `max_active_runs=1`, `catchup=False`. Hai task nối `iceberg_maintenance >> gov_compact` (`:37`), cùng pool `dbt_heavy`.

### 9.1 Task `iceberg_maintenance` (macro `iceberg_maintenance`)

Nguồn `dbt/macros/governance/iceberg-maintenance.sql:9-26`; gọi với `{"retention": ICEBERG_RETENTION}`.

1. Liệt kê bảng (`information_schema.tables`, `table_type='BASE TABLE'`) thuộc schema `raw, silver, dwh, dq, gov` hoặc `mart_%` hoặc `audit_%` (`:11-13`). Đo 21/12/2026: **207 bảng** (log "Bảo trì Iceberg xong: 207 bảng, retention 7d").
2. Mỗi bảng chạy tuần tự 3 câu lệnh (`:17-19`):
   ```sql
   alter table iceberg."s"."t" execute optimize;
   alter table ... execute expire_snapshots(retention_threshold => '7d');
   alter table ... execute remove_orphan_files(retention_threshold => '7d');
   ```
   - `optimize`: gom file nhỏ thành file lớn (nhiều lần nạp nhỏ, CDC, Kafka Connect).
   - `expire_snapshots`: xóa snapshot cũ hơn ngưỡng; giữ lịch sử time travel/rollback 7 ngày (ngưỡng tối thiểu của Trino theo chú thích macro).
   - `remove_orphan_files`: xóa file trên S3 không còn snapshot nào tham chiếu và cũ hơn ngưỡng.
3. Không bắt lỗi từng bảng: một câu lệnh lỗi thì macro lỗi, task thử lại từ đầu; biến `ns.err` khai báo nhưng không dùng (`:15`). Không có nhánh `dryrun`; `mart_dia_ban` cũng được bảo trì vì khớp `mart_%`.
4. Chú thích macro ghi "lên lịch bằng Dagster (pha 07)" (`:7`) là **cũ**: lịch nằm ở DAG Airflow này.

Chạy tay: `docker exec -w /opt/dbt ioc-airflow /opt/venv/bin/dbt run-operation iceberg_maintenance --args '{retention: 7d}'`. Idempotent. Thực tế lần 21/12: 02:43:48 → 02:49:27 UTC (~5,6 phút).

Vì sao cần: mọi model là `CREATE OR REPLACE TABLE` hằng đêm nên mỗi bảng thêm 1 snapshot và file cũ mỗi đêm; không dọn thì S3 phình và truy vấn chậm dần. `audit_*` cũng bị thay mỗi đêm nên nằm trong danh sách.

### 9.2 Cách theo dõi

- `select count(*) from iceberg.mart_x."bang$snapshots"`; `"$files"` để xem số file nhỏ.
- Log task: dòng cuối "Bảo trì Iceberg xong: N bảng".

### 9.3 Task `gov_compact` (dựng lại bảng nhật ký)

Nguồn `dbt/macros/governance/gov-compact.sql:9-30`; gọi với `{"snapshots_over": GOV_COMPACT_SNAPSHOTS}` (mặc định 300).

- **Vì sao**: mỗi lần ghi (mỗi task dbt, mỗi post-hook đối chiếu) tạo 1 snapshot, và mỗi commit sao chép lại cả tệp metadata chứa mọi snapshot nên dung lượng tăng theo bình phương (đo 03-07/12/2026: `run_log` + `recon_result` = 8,8 GB cho ~5.700 dòng, ghi trong chú thích macro). `expire_snapshots` bị chặn bởi min-retention 7 ngày nên không đủ.
- **Điều kiện**: với mỗi bảng trong `['run_log','recon_result','ingest_log']` đếm `gov."<bảng>$snapshots"`; chỉ làm khi **> 300**, ngược lại log "N snapshot, chưa cần gọn".
- **Các bước (mỗi bảng)**:
  1. `drop table if exists gov.<t>_moi`
  2. `create table gov.<t>_moi as select * from gov.<t>` (CTAS, 1 snapshot)
  3. So `count(*)` hai bảng. Bằng nhau và > 0: `drop table gov.<t>` rồi `alter table gov.<t>_moi rename to <t>` (log "N snapshot -> 1, giữ M dòng"). Lệch: `drop table if exists <t>_moi`, log "số dòng lệch, bỏ qua", bảng gốc nguyên vẹn.
- **Log thật**: attempt 2 của run cũ: `gov.recon_result: 495 snapshot -> 1, giữ 2770 dòng`; lần 02:49 ngày 21/12: `run_log` 91 snapshot, `recon_result` 1, `ingest_log` 1: chưa cần gọn.
- **Cảnh báo cứng trong mã**: "CHỈ chạy khi KHÔNG có pipeline dbt nào đang ghi" (`:26`), nhưng DAG **không có khóa** chống chạy chồng với raw/core/mart (chỉ chung pool 2 slot). Giữa `drop` và `rename` mà một task dbt khác chạy `gov_setup` (`create table if not exists run_log`) sẽ tạo bảng rỗng và `rename` lỗi. Điều này **đã xảy ra** (mục 13.1 #1).
- Bảng `ingest_log` do loader tạo (không nằm trong `gov_setup`); chưa kiểm cách tạo (mục 15).

---

## 10. Kiểm phủ DAG

`scripts/tools/check-dag-coverage.py` (80 dòng). Chạy: `docker exec -i ioc-airflow python - < scripts/tools/check-dag-coverage.py`; mã thoát 1 nếu có thiếu/trùng.

Cách làm:
1. Đọc manifest qua `groups.nodes()`; `models` = model/seed/snapshot, `tests` = test (`:22-26`).
2. Dựng `DagBag("/opt/airflow/dags")`, lấy DAG có tag `lakehouse` tên core / `ingest_raw_*` / `mart_*`; lỗi import DAG tính là lỗi (`:35-38`).
3. Với mỗi task có thuộc tính `select`: phân giải token thành node (tên hoặc fqn); task loại "Test" chỉ đánh dấu **tested**, task build/run/seed đánh dấu **built**; task Build/Test còn đánh dấu mọi test có cha là node đó (mô phỏng chọn eager), trừ test nằm trong `exclude` (`:45-65`).
4. Mỗi model/seed phải thuộc đúng 1 DAG, mỗi test cũng đúng 1 DAG; in số task, model, test từng DAG; báo "test nhiều tầng" và số model raw chưa dùng; kết quả `ĐẠT`/`KHÔNG ĐẠT`.

Điểm mạnh: bắt lỗi "test chạy hai lần hoặc không chạy" khi đổi `exclude`/`select`. Giới hạn: mô phỏng chọn eager chứ không chạy dbt thật; chưa chạy lại hôm nay (mục 15). Sau khi thêm/sửa model phải `dbt parse` trong container để manifest cập nhật rồi mới chạy script (dùng `flock /tmp/ioc-demo-dbt.lock` để tránh hai dbt chạy cùng lúc, `luong-lakehouse-daily.md` mục 5).

---

## 11. Superset đọc mart

- Quyền ở Trino (`infra/trino/etc/rules.json`): user `bi` có catalog `iceberg` và `system` **read-only** (`:18-20`); schema chỉ `(mart_.*|information_schema)` (`:32-35`), bảng `SELECT` trên cùng mẫu (`:88-95`). Mẫu regex khớp toàn chuỗi nên **`audit_mart_*` không khớp** và `bi` không thấy; cũng không thấy `raw/silver/dwh/dq/gov`.
- Mart là bảng chứ không view vì view definer của Trino cần chủ view (`dbt`) có `GRANT_SELECT` trên dwh mà `rules.json` không cấp (`dbt_project.yml:48-49`).
- WAP bảo vệ BI: Superset chỉ trỏ `mart_*`; audit fail thì BI vẫn thấy bản hôm trước. Hệ quả: dashboard không báo lỗi mà hiển thị số **cũ**; cần xem trạng thái DAG `mart_*` để biết dữ liệu có tươi không.
- Dựng và kiểm dashboard: `scripts/bi/provision-superset.py`, `verify-superset.py` (`tong-quan-cac-pipeline.md` mục 9). Chuỗi kết nối Superset→Trino lưu trong metadata Superset, không nằm trong `infra/superset/*`; user thực tế Superset dùng: chưa xác minh (mục 15).

---

## 12. Chạy tay, chạy lại khi lỗi

Tiền đề: máy 10 GB, **không** chạy hai dbt cùng lúc (script dùng `flock /tmp/ioc-demo-dbt.lock`). Dbt trong container: `docker exec -w /opt/dbt ioc-airflow /opt/venv/bin/dbt <lệnh>` (profile `/opt/dbt/profiles.yml`).

| Muốn | Lệnh |
|---|---|
| Chạy lại core nguyên DAG | `docker exec ioc-airflow airflow dags trigger core_silver_dwh` (không cần đủ Asset; `cong_bo_core` phát Asset nên mọi mart chạy theo) |
| Chạy lại một mart | `docker exec ioc-airflow airflow dags trigger mart_tien_do_bieu` |
| Chạy lại task lỗi | UI Airflow: Clear task (kèm hạ lưu), hoặc `airflow tasks clear <dag> -t '<regex>' -d` |
| Core: một model | `dbt run --select stg_report_sheet` rồi `dbt test --select stg_report_sheet` |
| Mart tay đúng quy trình WAP | `dbt build --select mart_dieu_hanh__phan_anh --vars '{wap: true}'` rồi (chỉ khi đạt) `dbt run-operation publish_marts --args '{models: [mart_dieu_hanh__phan_anh]}'` |
| Dry run khi sửa code | `scripts/tools/dbt-dry-run.sh [model...]` (ghi `dryrun_<schema>`, tự dọn bằng macro `drop_dryrun_schemas`, `dbt/macros/drop-dryrun-schemas.sql:2-9`) |
| Rollback mart | `alter table iceberg.mart_x.bang execute rollback_to_snapshot(<id>)` (`co-che-nap-va-cong-bo-du-lieu.md` mục 4) |
| Bảo trì tay | `dbt run-operation iceberg_maintenance --args '{retention: 7d}'`; `dbt run-operation gov_compact --args '{snapshots_over: 300}'` (chỉ khi không có dbt khác đang chạy) |
| Kiểm phủ DAG | `docker exec -i ioc-airflow python - < scripts/tools/check-dag-coverage.py` |

Chạy lại theo vị trí lỗi:

| Chỗ lỗi | Việc cần làm |
|---|---|
| `kiem_tra_doi_chieu` đỏ | Xem `gov.recon_result` dòng `status <> 'OK'`; nạp lại bảng raw lệch; clear task |
| `core.<m>.run` đỏ | Đọc log task (SQL, contract, Trino); sửa; clear task đó và các task con |
| `core.<m>.test` đỏ | Dữ liệu nguồn bẩn hoặc logic sai; không đặt `warn` để lách. Bảng `<m>` đã bị ghi đè |
| `kiem_tra_pii` đỏ | Có cột trong sổ PII xuất hiện; bỏ cột ở model/raw |
| `ghi_va_kiem_tra` đỏ | Mart cũ vẫn phục vụ; sửa nguyên nhân, trigger lại DAG |
| `cong_bo_mart` đỏ giữa chừng | Mart có thể lai cũ/mới; chạy lại task (idempotent) tới khi xanh |
| `iceberg_maintenance` đỏ | Xem log bảng gây lỗi; chạy lại; kiểm `gov` có bảng `*_moi` thừa (mục 13) |

---

## 13. Lỗi đã biết và chỗ mã khác doc cũ

### 13.1 Lỗi / sự cố quan sát được

1. **`gov_compact` va chạm `gov_setup`, lịch sử `gov.run_log` nằm lạc ở bảng phụ (đang tồn tại).** Run `iceberg_maintenance` scheduled 17/12 (chạy bù, bắt đầu 01:55 UTC ngày 21/12): attempt 1 của `gov_compact` lỗi `TABLE_ALREADY_EXISTS: Target table 'iceberg.gov.run_log' already exists` lúc 02:32:22 UTC. Lúc đó pipeline đêm đang chạy; nhiều khả năng một task dbt gọi `gov_setup` tạo lại `run_log` rỗng giữa `drop` và `rename` (suy luận từ lỗi và thời điểm, chưa tái hiện). Hệ quả đo hôm nay: `gov.run_log_moi` còn tồn tại với **13.087 dòng** (1 snapshot lúc 02:32:14), còn `gov.run_log` mới có **1.430 dòng**. Attempt 2 chạy lại nhưng thấy `run_log` chỉ 76 snapshot nên không dọn `_moi`. Khuyến nghị (chưa làm, cần người quyết định): kiểm nội dung `run_log_moi`, gộp `insert into gov.run_log select * from gov.run_log_moi` rồi `drop table gov.run_log_moi`; sửa macro/DAG để không chạy chồng pipeline (hoặc đổi `gov_setup` không chen vào lúc compact).
2. **Test đối chiếu mart-dwh chạy khi mart còn bản cũ**: đã sửa bằng `foreign_tests` (core) và `mart_tests` (dq); chi tiết mục 7.
3. **`iceberg_maintenance` chạy trễ/bù**: run scheduled 17/12 chỉ bắt đầu 21/12 01:55 UTC; run scheduled 20/12 20:30 UTC bắt đầu 02:43 UTC, tức sau khi máy bật lại và chạy xen với pipeline đêm. `catchup=False` chỉ chạy bù một lần, nhưng không đảm bảo tránh chồng với core/mart (nguyên nhân lỗi 1).
4. **`dq.so_lieu_phang_trung_o` không có người đọc**: dựng mỗi đêm, 0 dòng lỗi, không vào `ket_qua_tong_hop` và không có mart.

### 13.2 Chỗ mã khác doc cũ

| Doc cũ | Doc nói | Mã/hệ thống thực |
|---|---|---|
| `luong-lakehouse-daily.md` (mục 1, 2, 3, 5) | Core chờ "đủ 12 Asset", "12 DAG ingest_raw" | 13 DAG `ingest_raw_*` (thêm `ingest_raw_cdc_ioc`), core chờ 13 Asset (`dags/lakehouse_core.py:21`, `airflow assets list`); `tong-quan` mục 10 đã ghi 13 |
| `luong-lakehouse-daily.md` mục 2 | `ingest_raw_public` (30 model) | Manifest hiện tại 26 (4 bảng `report_*` kho stc chuyển sang CDC, nằm ở nhóm `cdc_ioc` có 4 model) |
| `05b` mục 9 #27 và dòng 175 | "Không có test YAML cho dq và mart" | Mart có test (`_schema_<lĩnh vực>.yml`, `tests/mart/`; 104 test chạm mart); dq vẫn không có test |
| `05b` dòng 172, 297 | Test PII không quét schema audit | `assert_no_pii_columns.sql:5` đã quét `audit_mart_%`; vẫn không quét `dq`, `gov` |
| `05b` mục 9 #28 | "Không model nào tham chiếu `cdc_state`" | `union_engines` đọc `raw_cdc_state_ioc_public__*` cho kho stc khi `cdc_enabled` (`union-engines-and-ext.sql:7`) |
| `iceberg-maintenance.sql:7` | "Lên lịch hằng đêm bằng Dagster (pha 07)" | Lịch là DAG Airflow `iceberg_maintenance` |
| `co-che-nap-va-cong-bo-du-lieu.md` mục 2 | Ví dụ `dbt run` rồi `dbt test` tách | DAG dùng một lệnh `dbt build` (model và test theo thứ tự phụ thuộc, bỏ qua con của model lỗi) |
| `luong-lakehouse-daily.md` mục 3 | `mart: dq.*` "severity warn/error" | Nhóm dq không có test; chỉ có task `*_run` |

---

## 14. Điểm cần lưu ý và rủi ro

1. **Không có WAP ở silver/dwh/dq**: test fail thì bảng đã bị ghi đè; mart được bảo vệ (giữ bản cũ) nhưng ai đọc trực tiếp dwh thấy dữ liệu lỗi. Giảm thiểu: test `AFTER_EACH` chặn model con, `kiem_tra_pii` và `cong_bo_core`.
2. **Mart lai cũ/mới** nếu `cong_bo_mart` lỗi giữa chừng (nguyên tử theo bảng). Báo lỗi chỉ qua log/UI vì webhook chưa cấu hình.
3. **Dashboard lặng lẽ hiển thị số cũ** khi mart giữ bản cũ; chưa có cảnh báo "quá giờ mà core/mart chưa chạy" (cũng nêu trong `luong-lakehouse-daily.md` mục 6).
4. **`iceberg_maintenance` có thể chạy chồng pipeline** (không sensor/khóa): `gov_compact` đã làm lạc lịch sử `run_log` (13.1 #1). Rủi ro tăng khi máy tắt rồi chạy bù.
5. **Pool 2 slot dùng chung**: 13 DAG raw + core + 7 mart + maintenance + `kiem_tra_nguon` xếp hàng; thời lượng cả đêm phụ thuộc pool, không chỉ độ nặng từng task. Mỗi task Cosmos còn gánh chi phí khởi động dbt + 2 hook ghi `gov`.
6. **`kiem_tra_pii` chỉ theo tên cột** và không quét `dq`, `gov`; `mart_chat_luong_du_lieu.acl_mo_coi` đưa `user_name` ra user `bi` (`05b` #14, chưa xử lý).
7. **Thêm kiểm tra DQ phải sửa SQL** (`dq_ket_qua_tong_hop.sql:3-8` khai cứng danh sách và `muc_do`).
8. **Giá trị phụ thuộc thời điểm chạy** (`qua_han`, `so_phut_tu_lan_do`) chỉ đúng lúc DAG chạy.
9. **Mart nhân đôi dữ liệu dwh** (`select *`): `so_lieu_da_duyet` 1,27 triệu dòng được ghi 2 lần (audit + mart) mỗi đêm, cộng snapshot cũ chờ `expire_snapshots`.
10. **`mart_moi_truong` dựa vào `config(schema=...)` trong từng file model** (không có trong `dbt_project.yml`): model mới thêm vào thư mục này mà quên cấu hình thì schema suy ra từ mặc định (`target.schema`, hiện `raw`), không đúng quy ước `mart_*` (suy luận từ `generate-schema-name.sql:6`, chưa thử).
11. **Chọn test eager**: nếu ai đổi sang `--indirect-selection cautious`, các test đối chiếu mart-dwh bị bỏ qua âm thầm (cảnh báo trong `co-che-nap-va-cong-bo-du-lieu.md`).

---

## 15. Chưa xác minh

- Điều kiện chính xác để core tự chạy lại sau khi chỉ **một** nhóm raw được chạy lại (ngữ nghĩa "cập nhật kể từ lần chạy trước" của Asset trong Airflow 3.x): chưa thử; doc cũ nói cần trigger tay.
- `check-dag-coverage.py` chưa chạy lại hôm nay; các số `146 test`, `164 model/seed`, `36` core, `18` mart lấy bằng cách đếm manifest/DagBag.
- Chuỗi kết nối Superset→Trino (user, schema) lưu trong metadata Superset, chưa đọc; chỉ xác nhận phía Trino qua `rules.json`.
- `CREATE OR REPLACE TABLE ... AS SELECT *` ở `publish_marts` giữ hay không giữ comment cột/thuộc tính bảng của bản đích cũ: chưa thử.
- Giá trị `iceberg.expire-snapshots.min-retention` và `iceberg.remove-orphan-files.min-retention` thực tế của Trino: doc cũ nói 7 ngày; chưa đọc cấu hình catalog.
- Tổng thời gian một đêm đầy đủ (13 raw + core + 7 mart): chỉ có số từng chặng ngày 21/12 (chạy chồng việc khác) và số cũ 03/12 (~54 phút) trong `luong-lakehouse-daily.md`; không đo lại.
- Nguyên nhân chính xác `iceberg_maintenance` chạy trễ (máy tắt, pool bận hay scheduler dừng): chưa điều tra.
- `gov.run_log_moi` có trùng/khác `gov.run_log` hay không, và có nên gộp: chưa so khớp nội dung.
- Cách tạo bảng `gov.ingest_log` (không nằm trong `gov_setup`): chưa đọc loader.
