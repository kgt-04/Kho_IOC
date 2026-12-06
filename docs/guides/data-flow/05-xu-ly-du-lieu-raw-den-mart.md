# 05 — Xử lý dữ liệu từ raw đến mart (phần 1: tổng quan, raw, silver)

> Kiểm chứng: đọc trực tiếp SQL, macro, YAML trong `src/dbt_lakehouse/` ngày 03/12/2026. Không chạy dbt, không truy vấn DB. Số dòng lấy từ tài liệu đã đo (ghi rõ ngày) — không đo lại.
> Phần 2: [05b — dwh, dq, mart, macro, test, bảng tra nhanh, bất thường](05b-xu-ly-du-lieu-dwh-dq-mart.md).
> Không lặp nội dung đã có: cơ chế di chuyển 01, bốn luồng vào 02, Airflow/governance/Superset 03, mô hình dim/fact data-model. Mục lục: data-flow-guide.

## Mục lục
1. [Tổng quan](#1-tổng-quan)
2. [Tầng raw](#2-tầng-raw)
3. [Tầng silver](#3-tầng-silver)

---

## 1. Tổng quan

### 1.1 Sơ đồ luồng SQL

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  PG[("Postgres IOC<br/>qua Trino src_ioc")] -->|"select_except (95 bảng)"| RAWG["raw_*__* generated"]
  PG -->|"TABLE(system.query) unpivot (7 kho)"| RAWB["raw_bieu_so_lieu__*"]
  FILE[("File demo<br/>raw.ext_demo__*")] --> ADP["ext_demo__* adapter"]
  KAFKA[("Kafka sink<br/>raw.iot__stations_raw")] --> SIOT["stg_iot_measurements"]
  CDCL[("raw.cdc_public__*<br/>changelog")] -->|"merge, tắt mặc định"| RCDC["raw_cdc_state_*"]
  RAWG --> STG["silver stg_* (13)"]
  RAWB --> CAN["silver canonical (4)"]
  RAWG --> CAN
  ADP --> CAN
  ADP --> STG
  CAN --> DWH["dwh dim_* / fct_* (14)"]
  STG --> DWH
  SIOT --> DWH
  DWH --> DQ["dq_* (6)"]
  CAN --> DQ
  DWH --> MART["mart_* (18, 7 schema)"]
  DQ --> MART
```

Ghi chú: `raw_cdc_state_*` chưa có model nào phía sau tham chiếu (grep `cdc_state` trong silver/dwh/dq/mart: không có kết quả).

### 1.2 Schema, materialization, thứ tự chạy

| Tầng | Schema Iceberg | Số model | Materialization | Cấu hình |
|---|---|---|---|---|
| raw | `raw` | 108 file (104 bật; 4 CDC `cdc_state` tắt) | `table`, `on_table_exists: replace`; CDC `incremental` + `merge` | `dbt_project.yml:33-35`; `models/raw/cdc/*.sql:2-5` |
| silver | `silver` | 21 | `table` | `dbt_project.yml:38-39` |
| dwh | `dwh` | 14 | `table` | `dbt_project.yml:40-41` |
| dq | `dq` | 6 | `table` | `dbt_project.yml:42-43` |
| mart | `mart_<lĩnh vực>` (7 schema) | 18 | `table` (ép bắt buộc) | `dbt_project.yml:46-59` |
| gov | `gov` | 4 bảng nhật ký | `recon_result`, `run_log` tạo bởi macro `on-run-start`; `ingest_log` do loader tạo; `pii_register` là dbt seed | `macros/governance/gov-setup.sql:2-15`; `seeds/gov/pii_register.csv` |

- Không dùng `view`: `dbt_project.yml:44-45` ghi lý do — view của Trino cần chủ view có quyền SELECT trên bảng dwh, hiện chưa cấp.
- Tên schema lấy đúng khai báo, không ghép tiền tố: `macros/generate-schema-name.sql:2-3`.
- Thứ tự chạy do `ref()` quyết định (DAG suy ra từ phụ thuộc): raw → silver → dwh/dq → mart. Cosmos đọc `manifest` và tạo mỗi model một task, test chạy ngay sau model (`TestBehavior.AFTER_EACH`, `src/airflow/dags/lakehouse_daily.py:18`). Test đỏ chặn model phía sau. Chi tiết DAG và pool: 03 mục 2.
- Hook toàn dự án: `on-run-start` gọi macro `gov_setup`, `on-run-end` gọi macro `log_run_results` (`dbt_project.yml:21-24`) — mọi lần chạy đều ghi `gov.run_log`.

---

## 2. Tầng raw

### 2.1 Sinh ra thế nào

| Bước | Thành phần | Nơi |
|---|---|---|
| Sinh 102 model | `scripts/tools/generate-dbt-lakehouse-raw.py` xóa `models/raw/generated/*.sql` rồi sinh lại | `generate-dbt-lakehouse-raw.py:36-38` |
| Danh sách bảng và cột loại trừ | import từ `scripts/tools/generate-dbt-raw-layer.py` (một nguồn sự thật) | `generate-dbt-lakehouse-raw.py:4, 17-20` |
| Khóa chính để đối chiếu | đọc từ Postgres nguồn qua `docker exec` | `generate-dbt-lakehouse-raw.py:29-32` |
| Mẫu một model | 2 dòng: `config(alias, post_hook=reconcile(...))` + `select_except(source(...), [cột loại])` | `generate-dbt-lakehouse-raw.py:51-53` |
| Khai báo nguồn | `models/raw/generated/_sources.yml` (nhóm `src_ioc__<schema>`) | `generate-dbt-lakehouse-raw.py:40-45, 65` |

Ví dụ thật: `models/raw/generated/raw_public__report_sheet.sql:1-2` (không loại cột nào) và `raw_public__aspnetusers.sql:2` (loại 10 cột).

Phân bố 102 model theo nguồn (đếm file):

| Nhóm | Số | Tên schema nguồn |
|---|---|---|
| `public` (Sở Tài chính, engine `stc`) | 30 | `src_ioc.public` |
| `tinh_uy` | 13 | `src_ioc.tinh_uy` |
| `ioc_stc_bieu` | 7 | biểu phẳng `ioc_stc_bieu` (bảng không phải biểu) |
| `ioc_dean_xhcn` | 7 | Đề án XHCN |
| `skhcn` | 5 | Sở KHCN |
| `ioc_dieu_hanh` | 3 | điều hành |
| 5 kho `report_*` | 6 mỗi kho (`khcnbc`, `phuonglaocai`, `snnmt`, `syt`, `xatranyen`) | `src_ioc.<kho>` |
| `bieu_so_lieu` (unpivot) | 7 | `raw_bieu_so_lieu__<kho>` — xem 2.3 |

Đặt tên: bảng Iceberg là `raw.<schema>__<bảng>` (ví dụ `raw.public__report_sheet`), alias trong `config()`.

### 2.2 Quy tắc chung của raw

| Quy tắc | Cách thực hiện | Nơi |
|---|---|---|
| 1:1 với nguồn | `select` mọi cột lấy từ `adapter.get_columns_in_relation`, trừ danh sách loại trừ | `macros/select-except.sql:3-20` |
| Cột JSON → chuỗi | `json_format(...)` vì Iceberg không có kiểu JSON | `select-except.sql:15` |
| Cột kỹ thuật | `current_timestamp as _loaded_at`, `'{{ invocation_id }}' as _run_id`, `'snapshot' as _op` | `select-except.sql:17-19` |
| Bỏ cột nhạy cảm | danh sách cứng trong bước sinh; sổ `seeds/gov/pii_register.csv` (19 dòng) là tài liệu đối chiếu | bảng dưới |
| Đối chiếu mỗi bảng | `post_hook = reconcile(...)` trên **102/102** model generated | `macros/governance/reconcile.sql:10-50` |
| Làm mới toàn bộ | `table` + `replace` mỗi lần chạy (lịch sử do snapshot Iceberg giữ) | `dbt_project.yml:33-35`; 02 |

Cột loại trừ thật (phần lớn khớp với `pii_register`; chỗ lệch ghi ở mục 9):

| Bảng nguồn | Cột bị loại | File |
|---|---|---|
| `public.aspnetusers` | `passwordhash, securitystamp, concurrencystamp, cccd_protected, phonenumber, email, normalizedemail, avatar_url, cover_image_url, search_text` | `raw_public__aspnetusers.sql:2` |
| `public.auth_session` | `refresh_hash, previous_refresh_hash, id_token_enc, idp_sub, idp_sid, user_agent, ip_address` | `raw_public__auth_session.sql:2` |
| `report_version` của 6 engine (public, khcnbc, phuonglaocai, snnmt, xatranyen, syt) | `snapshot` (bản chụp nhị phân) | `raw_public__report_version.sql:2`, `raw_syt__report_version.sql:2` |
| `public.aspnetroles` | `concurrencystamp` (**không có trong sổ PII**, xem mục 9) | `raw_public__aspnetroles.sql:2` |
| `ioc_stc_bieu.tsc_tai_san` | `thong_tin_chung_nguoi_quan_ly` | `raw_ioc_stc_bieu__tsc_tai_san.sql:2` |

Lưu ý: `aspnetusers` vẫn giữ `username, display_name, gioi_tinh, employee_id, external_ref` (silver đọc tiếp, xem 3.4).

### 2.3 Biểu phẳng: unpivot sang dạng dài (`raw_bieu_so_lieu__<kho>`)

Đầu vào: schema nguồn `src_ioc.ioc_<kho>_bieu`, mỗi bảng là một biểu (1 dòng = 1 dòng biểu, mỗi chỉ tiêu một cột). Đầu ra: 1 dòng = 1 ô.

Macro `bieu_passthrough_from(kho)` (`macros/bieu-so-lieu-passthrough.sql`) sinh một câu SQL **chạy trên Postgres** qua pass-through `TABLE(src_ioc.system.query(...))` (dòng 26), để không kéo JSON về Trino:

| Dòng | Việc làm |
|---|---|
| 10 | Lấy danh sách bảng biểu động: `select bang from src_ioc.ioc_<kho>_bieu."_bieu"`. Bảng mới ở nguồn tự vào raw ở lần chạy sau |
| 11 | Cột hệ thống không unpivot: `ky, thu_tu_dong, loai_dong, cap, phien_ban, duyet_boi, duyet_luc, ngay_nhap_lieu, ngay_so_lieu` (cứng) |
| 14 | `md5(s.j::text)` làm `ma_dong` (khóa dòng, cùng công thức với DWH Postgres cũ — comment dòng 3-4) |
| 19 | `gia_tri_so` chỉ khi JSON là số, `numeric(38,10)` |
| 21-22 | `jsonb_each(to_jsonb(row) - sys_cols)` rồi bỏ giá trị `null` |

Model `raw_bieu_so_lieu__stc.sql:3`: `select *, current_timestamp as _loaded_at, '<run_id>' as _run_id, 'snapshot' as _op from {{ bieu_passthrough_from('stc') }}`. Post-hook đối chiếu với nhãn `pg passthrough ioc_stc_bieu` (dòng 1).

Cột đầu ra: `kho, bang, ky, ma_dong, thu_tu_dong, loai_dong, cap, phien_ban, duyet_boi, duyet_luc, ngay_nhap_lieu, ngay_so_lieu, cot, gia_tri_chu, gia_tri_so` + 3 cột kỹ thuật.

Hai model danh mục đi kèm (không có post-hook đối chiếu):

| Model | Nguồn | Nội dung | Nơi |
|---|---|---|---|
| `raw_bieu_danh_muc` (alias `bieu__danh_muc`) | `ioc_<kho>_bieu._bieu` của 7 kho (`var kho_bieu`) | `kho, bang, ma_bieu, ten, phong, loai_ky` + `ky_goc`, `loai_ky_cho_phep` (NULL nếu kho không có cột) | `raw_bieu_danh_muc.sql:3-11` |
| `raw_bieu_cot` (alias `bieu__cot`) | `ioc_<kho>_bieu._cot` | `kho, bang, cot, key_goc, nhan, kieu, thu_tu` | `raw_bieu_cot.sql:3-13` |

Hạn chế: cột thiếu ở một kho được thay bằng `NULL` mà không cảnh báo (`raw_bieu_danh_muc.sql:5-8`, `raw_bieu_cot.sql:5-9`). `ttcntt` có bảng phẳng nhưng không có `report_*` (`dbt_project.yml:14-16`).

### 2.4 Bảng `ext_*` (nguồn file, do loader tạo)

- Bảng `raw.ext_demo__forms`, `ext_demo__sheets`, `ext_demo__values` do `src/data_loader/lakehouse_writer.py:52-53` tạo bằng `create or replace table`. Mọi cột nghiệp vụ là `varchar` (schema-on-read). Thêm cột kỹ thuật `_source_file, _sha256, _row_number, _loaded_at, _run_id, _op`.
- Khai báo nguồn dbt: `models/raw/_sources_external.yml:9-11`. dbt **không** sinh các bảng này và không có post-hook đối chiếu trong dbt; đối chiếu `landing→raw` do loader làm (xem 03 mục 3.1).
- Hợp đồng nguồn `data/contracts/demo.yml:9-18`: `forms` 5 cột bắt buộc; `sheets` 3 bắt buộc + 4 tùy chọn; `values` 5 bắt buộc + 2 tùy chọn. Cột thừa được phép (vào raw, bị bỏ ở silver).

### 2.5 CDC: `raw.cdc_public__*` → `raw_cdc_state_public__*`

Hai lớp:

| Lớp | Bảng | Đặc điểm | Nơi |
|---|---|---|---|
| Changelog (sink ghi) | `raw.cdc_public__report_{form,sheet,row,cell}` | append-only, 1 dòng = 1 sự kiện Debezium; cột `_op, _lsn, _ts_ms, _source_ts_ms, __deleted, _kafka_*` | `models/raw/cdc/_sources_cdc.yml:4-16` |
| Trạng thái hiện tại (dbt) | `raw.cdc_state_public__{form,sheet,row,cell}` | `incremental` + `merge` theo `id`; **tắt mặc định** | `raw_cdc_state_public__report_sheet.sql:2-5` |

Bật: `dbt run -s tag:cdc --vars '{cdc_enabled: true}'` (dòng 1 của model). Cờ `enabled=var('cdc_enabled', false)` nằm ở dòng 4.

Macro `cdc_current_state(table)` (`macros/cdc-current-state-from-changelog.sql:15-47`):

```sql
-- macros/cdc-current-state-from-changelog.sql:25-31 (rút gọn)
with ev as (
    select *,
           row_number() over (partition by id order by _lsn desc, _kafka_offset desc) as _rn
    from {{ changelog }}
    {%- if is_incremental() %}
    where _ts_ms >= (select coalesce(to_unixtime(max(_loaded_at)) * 1000, 0) from {{ this }})
    {%- endif %}
)
```

| Dòng | Logic |
|---|---|
| 27 | Sự kiện cuối của mỗi khóa theo `_lsn` (rồi `_kafka_offset` khi hòa). Sự kiện lặp sau restart bị gộp |
| 30 | Chế độ incremental chỉ đọc sự kiện có `_ts_ms` từ mốc lớn nhất đã nạp |
| 36-40 | Sự kiện `delete` (REPLICA IDENTITY DEFAULT) chỉ mang khóa: các cột khác để `NULL` |
| 42 | `_op = 'r'` đổi thành `'snapshot'` |
| 43 | `_loaded_at` suy từ `_ts_ms` (ms → timestamp) |
| 61-77 (`cdc_decode_column`) | Giải mã kiểu Debezium về đúng kiểu Trino: timestamp(0-3) theo ms, timestamp(4-6) theo µs, `date` là số ngày từ 1970-01-01, `json` qua `json_parse`, ZonedTimestamp qua `from_iso8601_timestamp` |

Post-hook `delete from {{ this }} where _op = 'd'` (dòng 5 của model) xóa các khóa có sự kiện cuối là delete. Nguồn mặc định là catalog `src_cdc_sandbox` (`cdc-current-state-from-changelog.sql:17`, biến `cdc_source_catalog`). Hiện CDC chỉ chạy trên sandbox 4 bảng (02).

### 2.6 IoT: `raw.iot__stations_raw`

Không do dbt sinh. Kafka Connect sink ghi mỗi lần poller lấy chi tiết trạm thành 1 dòng (append-only). Cột: `station_code, fetched_at` (ISO-8601 UTC), `source, payload` (JSON gốc), `_kafka_topic, _kafka_partition, _kafka_offset, _kafka_timestamp` (`models/raw/iot/_sources_iot.yml:8-13`). dbt chỉ khai nguồn; phần parse nằm ở silver (3.4).

---

## 3. Tầng silver

### 3.1 Danh mục 21 model

| Nhóm | Model | Số |
|---|---|---|
| Canonical (có hợp đồng, xem 3.3) | `stg_report_form`, `stg_report_sheet`, `stg_bieu_danh_muc`, `stg_bieu_so_lieu` | 4 |
| Staging nội bộ | `stg_org_unit`, `stg_user_org_unit`, `stg_nguoi_dung`, `stg_audit_record`, `stg_report_form_acl`, `stg_report_han_nop`, `stg_tinh_uy_chi_tieu`, `stg_skhcn_so_lieu`, `stg_dieu_hanh_nhiem_vu`, `stg_dieu_hanh_phan_anh`, `stg_de_an_xhcn_bao_cao`, `stg_tai_san_cong`, `stg_iot_measurements` | 13 |
| Adapter nguồn ngoài (`ext/`) | `ext_demo__report_form`, `ext_demo__report_sheet`, `ext_demo__bieu_danh_muc`, `ext_demo__bieu_so_lieu` | 4 |

Quy ước: tên `stg_` cho staging, `ext_<nguồn>__<thực thể>` cho adapter. Tên và quy tắc đầy đủ: naming-conventions-lakehouse.

### 3.2 Hợp nhất 6 kho và khóa ghép

| Cơ chế | Định nghĩa | Nơi |
|---|---|---|
| `union_engines(table, cols)` | `UNION ALL` của `raw_<engine>__<table>` cho 6 engine (`var kho_engines`). Engine `public` đổi thành `kho = 'stc'`. Cột chọn **theo tên** | `macros/union-engines-and-ext.sql:3-9`, `dbt_project.yml:16` |
| `union_ext(entity, cols)` | `UNION ALL` của `ext_<nguồn>__<thực thể>` theo `var ext_sources` (hiện `[demo]`) | `union-engines-and-ext.sql:13-18`, `dbt_project.yml:18` |
| Khóa ghép | `form_key = kho || ':' || id`, `sheet_key = kho || ':' || id`, `form_key` của tờ khai = `kho || ':' || form_id` | `stg_report_form.sql:10`, `stg_report_sheet.sql:10-11` |
| Biểu phẳng | Không đi qua `union_engines`: vòng lặp tường minh trên `var kho_bieu` (7 kho, có `ttcntt`) | `stg_bieu_so_lieu.sql:5-10` |

Hệ quả: `ttcntt` có số liệu phẳng nhưng không có biểu hay tờ khai trong `stg_report_form` và `stg_report_sheet`.

### 3.3 Bốn model canonical (hợp đồng)

Các model này có `contract: {enforced: true}` (`models/silver/_schema.yml`). dbt từ chối khi tên hoặc kiểu cột lệch. Đây là cổng duy nhất để nguồn mới vào dwh.

| Canonical | Grain | Khóa và kiểm tra | Cột (kiểu) | Dòng đo (02/12) |
|---|---|---|---|---|
| `stg_report_form` | 1 biểu / kho | `form_key` unique, not_null (`_schema.yml:9-11`) | `form_key, kho, form_id uuid, ma_bieu, ma_hien_thi, ten_bieu, ma_phong, ten_phong, ma_nhom, ten_nhom, don_vi_tinh, loai_bieu, loai_ky, ky_goc, is_free bool, sort_order int, da_khoa bool, da_ngung bool, ten_bang_phang, created_at_utc ts(6), updated_at_utc ts(6)` (`_schema.yml:6-51`) | 717 |
| `stg_report_sheet` | 1 tờ khai (biểu × kỳ) | `sheet_key` unique; `form_key` not_null + relationships tới `stg_report_form` (`_schema.yml:55-63`) | `sheet_key, form_key, kho, sheet_id uuid, form_id uuid, ky, ngay_ky date, trang_thai, current_version, submitted_version, approved_version int, submitted_at_utc, submitted_by, submitted_to, approved_at_utc, approved_by, returned_at_utc, returned_by, changed_at_utc, changed_by, nguon_tao, created_at_utc, updated_at_utc` (`_schema.yml:52-105`) | 2 107 |
| `stg_bieu_danh_muc` | 1 (kho, bảng) | không có test (`_schema.yml:106-122`) | `kho, ten_bang, ma_bieu, ten_bieu, ma_phong, loai_ky, ky_goc` | 626 |
| `stg_bieu_so_lieu` | 1 ô (kho, bảng, kỳ, dòng, cột) | không có test (`_schema.yml:123-157`) | `kho, bang, ky, ma_dong, thu_tu_dong int, loai_dong, cap int, phien_ban int, duyet_boi, duyet_luc ts(6), ngay_nhap_lieu date, ngay_so_lieu date, cot, gia_tri_chu, gia_tri_so decimal(38,10), nhan_cot` | 1 267 318 |

Số dòng đo ngày 02/12 (`docs/guides/data-model/03-silver-stg-va-canonical.md`). Trạng thái chuẩn `nhap | cho_duyet | da_duyet | tra_lai | chua_phat_sinh` ghi ở comment `stg_report_sheet.sql:2`, nhưng chỉ `fct_trang_thai_bieu` kiểm tra `accepted_values` (xem 05b).

### 3.4 Từng model staging

| Model | Đầu vào (raw) | Biến đổi chính (dòng) | Khóa / test | Ghi chú |
|---|---|---|---|---|
| `stg_report_form` | `union_engines('report_form')` + `union_ext` | đổi tên (`code → ma_bieu`, `dept_* → ma_phong/ten_phong`); `da_khoa = locked_at_utc is not null` (L26); `da_ngung = ngung_at_utc is not null` (L27); `ten_bang_phang = lower(replace(code,'-','_'))` (L29, ví dụ `VP-01-3 → vp_01_3`) | `form_key` (3.3) | Quy ước tên bảng phẳng nằm ở đây; dwh nối nhờ cột này |
| `stg_report_sheet` | `union_engines('report_sheet')` + `union_ext` | `ky = period` (L15), giữ dạng `D2026-11-26`; `ngay_ky = date(substr(period,2))` khi khớp regex (L16-17); `trang_thai = coalesce(status,'chua_phat_sinh')` (L18); `nguon_tao = source` (L24) | `sheet_key`, `form_key` (3.3) | `chua_phat_sinh` = tờ khai không có trạng thái gốc |
| `stg_bieu_danh_muc` | `raw_bieu_danh_muc` + `union_ext` | đổi tên `bang → ten_bang`, `ten → ten_bieu`, `phong → ma_phong` (L4) | (kho, ten_bang) | Không unique trong dbt |
| `stg_bieu_so_lieu` | 7 × `raw_bieu_so_lieu__<kho>` + `union_ext` | `nhan_cot = NULL` cho nguồn nội bộ (L7); nhãn cột được lấy ở dwh từ `raw_bieu_cot` | (kho, bang, ky, ma_dong, cot) — không test | Comment L2 gọi là "ĐÃ DUYỆT" nhưng nhánh nội bộ không lọc gì (xem 05b mục 9) |
| `stg_org_unit` | `raw_public__org_unit` | đổi tên `name → ten_don_vi`, `code → ma_don_vi`; `da_xoa = deleted_at_utc is not null` (L2) | `org_unit_id` unique, not_null | 59 dòng (02/12) |
| `stg_user_org_unit` | `raw_public__user_org_unit` ⟕ `org_position` ⟕ `org_title` | join chức vụ, chức danh (L4-5); `da_xoa` (L2) | `user_id`, `org_unit_id` relationships, `severity: warn` (`_schema.yml:166-177`) | 558 dòng |
| `stg_nguoi_dung` | `raw_public__aspnetusers` | đổi tên `username → user_name`, `title → chuc_danh_hien_thi`, `status → trang_thai_code`; `da_xoa` (L14) | `user_id` unique, not_null | Đã bỏ mật khẩu, email, SĐT, CCCD ở raw. Vẫn giữ `gioi_tinh`, `ma_can_bo`, `external_ref` (xem 05b mục 9) |
| `stg_audit_record` | `raw_public__audit_record` | bỏ `detail` (comment L1, không chọn); `nhom_hanh_dong = split_part(action,'.',1)` (L4); `la_hanh_vi_giao_dien = action like 'ui.%'` (L5); `ngay = cast(created_at_utc as date)` (L8, ngày UTC) | `audit_id` unique, not_null | 47 700 dòng |
| `stg_report_form_acl` | `raw_public__report_form_acl` | đổi tên `id → acl_id`, `form_code → ma_bieu` (L1) | không test | Đầu vào của `dq_acl_mo_coi` |
| `stg_report_han_nop` | `raw_public__report_han_nop` | đổi tên `id → han_nop_id`, `bat → dang_bat` (L1-2) | không test | Đầu vào của `dq_han_nop_mo_coi` |
| `stg_tinh_uy_chi_tieu` | `raw_tinh_uy__fact_data_model` | đổi tên cột (`chi_tieu → ten_chi_tieu`, `chu_tri → don_vi_chu_tri`, `ky_so_lieu → ten_ky`, L2-6) | không test | Nguồn đã phẳng; 16 796 dòng |
| `stg_skhcn_so_lieu` | `raw_skhcn__so_lieu` ⟕ `raw_skhcn__chi_tieu` | join theo `chi_tieu_id` (L7-8); `chi_tieu_da_xoa = c.xoa_luc_utc is not null` (L6); `so_duyet = gia_tri_so_duyet` **không lọc theo trạng thái** (L4) | không test | Comment L1 nói "số duyệt chỉ có khi da_duyet" — xem 05b mục 9 |
| `stg_dieu_hanh_nhiem_vu` | `raw_ioc_dieu_hanh__nhiem_vu` | đổi tên, chọn cột (L1-2) | không test | 250 dòng |
| `stg_dieu_hanh_phan_anh` | `raw_ioc_dieu_hanh__phan_anh` | đổi tên, chọn cột (L2-3); comment L1: nguồn đã bỏ họ tên, SĐT, vị trí | không test | 718 dòng |
| `stg_de_an_xhcn_bao_cao` | `raw_ioc_dean_xhcn__xh_bao_cao` | đổi tên `duyet → trang_thai_duyet` (L2); `loai` = `tc` hoặc `nv` (comment L1) | không test | 381 dòng |
| `stg_tai_san_cong` | `raw_ioc_stc_bieu__tsc_tai_san` | rút tên cột dài `thong_tin_chung_*`, `gia_tri_*`, `dat_nha_cong_trinh_*` thành tên ngắn (L2-19) | không test | Không có cột người quản lý (đã loại ở raw); 111 900 dòng |
| `stg_iot_measurements` | `iot.iot__stations_raw` | xem bảng 3.5 | `ma_tram, ma_chi_so, thoi_diem_do` not_null (`_schema_iot.yml:5-13`) | 7 dòng (02/12, 1 trạm) |

Dòng đo của `stg_skhcn_so_lieu`: 19 dòng (02/12); `stg_audit_record` đo ở 47 700 dòng.

### 3.5 IoT: tách JSON, khử trùng

`models/silver/iot/stg_iot_measurements.sql` (60 dòng). Luồng:

| Bước | Dòng | Việc làm |
|---|---|---|
| Parse bản ghi | 5-12 | `json_parse(payload)` (L9), `from_iso8601_timestamp(fetched_at)` (L6), bỏ `payload is null` (L11) |
| Một dòng / chỉ số | 23 | `cross join unnest(cast(json_extract(j,'$.parameters') as array(json)))` |
| Trích trường | 28-44 | `station.*` (code có `coalesce` với `station_code`, L28); `parameters[]`: `code, name, group, unit, value` (`try_cast` double), `measured_at` qua `try(from_iso8601_timestamp)` (L40-41) |
| Khử trùng | 50-51 | `row_number() over (partition by ma_tram, ma_chi_so, thoi_diem_do order by thoi_diem_lay desc, _kafka_offset desc)` |
| Lọc | 53, 60 | bỏ thiếu `ma_chi_so` hoặc `thoi_diem_do`; giữ `rn = 1` |

Hạt: (trạm, chỉ số, thời điểm đo). Poller gửi lặp mỗi chu kỳ nên một số đo có nhiều bản ghi; giữ bản lấy mới nhất.

### 3.6 Adapter nguồn ngoài `ext_demo__*`

Nguyên tắc (comment đầu file): adapter chỉ **ánh xạ về canonical, không nghiệp vụ**. Các phép biến đổi duy nhất là đổi tên, quy đổi mã và tạo khóa.

| Adapter | Đầu vào | Biến đổi | Nơi |
|---|---|---|---|
| `ext_demo__bieu_danh_muc` | `ext_demo__forms` | `ten_bang = lower(replace(form_code,'-','_'))`; `loai_ky`: day→ngay, week→tuan, month→thang, quarter→quy, year→nam | `ext/ext_demo__bieu_danh_muc.sql:2-6` |
| `ext_demo__report_form` | `ext_demo__forms` | `form_id = md5_uuid('demo|'||form_code)` (L5); `form_key = 'demo:'||uuid` (L3); `loai_bieu = 'file'` (L14); `sort_order = _row_number` (L19); `ten_bang_phang` (L22); loại kỳ như trên (L15-16) | `ext/ext_demo__report_form.sql` |
| `ext_demo__report_sheet` | `ext_demo__sheets` | `sheet_key`, `form_key`, `sheet_id`, `form_id` từ `md5_uuid` (L3-7); `ky = 'D'||period` (L8); trạng thái: draft→nhap, submitted→cho_duyet, approved→da_duyet, returned→tra_lai (L11-13); các cột version, trả lại, đổi = NULL (L14-16, L22-25) | `ext/ext_demo__report_sheet.sql` |
| `ext_demo__bieu_so_lieu` | `ext_demo__values` ⋈ `ext_demo__sheets` | **chỉ tờ khai `approved`** (L21-22); `ky = 'D'||period` (L6); `ma_dong = md5_hex(form|period|row_no)` (L7); `gia_tri_so` chỉ khi khớp regex số (L18); `nhan_cot = column_label` (L19); bỏ ô rỗng (L23) | `ext/ext_demo__bieu_so_lieu.sql` |

Các biểu thức `md5_uuid` và `md5_hex` (`union-engines-and-ext.sql:21-28`) mô phỏng `md5(x)::uuid` và `md5(x)` của Postgres để khóa ngoài trùng với khóa đã tạo ở bản DWH cũ.

Hệ quả: tờ khai từ file có `trang_thai = tra_lai` khi nguồn ghi `returned` (L11-13), nhưng `returned_at_utc`, `returned_by`, `changed_*` luôn `NULL` (L22-25).

---

## Tiếp theo

Phần dwh, dq, mart, macro và test, bảng tra nhanh, bất thường và câu hỏi mở: [05b](05b-xu-ly-du-lieu-dwh-dq-mart.md).
