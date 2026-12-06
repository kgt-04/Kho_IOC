# 05b — Xử lý dữ liệu từ raw đến mart (phần 2: dwh, dq, mart, macro/test, bảng tra nhanh, bất thường)

> Phần 1 (tổng quan, raw, silver): [05-xu-ly-du-lieu-raw-den-mart.md](05-xu-ly-du-lieu-raw-den-mart.md). Mục lục: data-flow-guide.
> Kiểm chứng: đọc SQL, macro, YAML trong `src/dbt_lakehouse/` ngày 03/12/2026; không chạy dbt, không truy vấn DB. Số dòng lấy từ doc đã đo 02/12 (data-model/03, data-model/04).
> Mô hình dim/fact chi tiết (cột, ví dụ dòng thật, lịch sử): data-model/README. Tài liệu này chỉ mô tả **phép biến đổi SQL**, không lặp lại từng cột.

## Mục lục
4. [dwh — dim và fact](#4-dwh--dim-và-fact)
5. [dq — kiểm tra chất lượng](#5-dq--kiểm-tra-chất-lượng)
6. [mart — tầng phục vụ BI](#6-mart--tầng-phục-vụ-bi)
7. [Macro và test dùng chung](#7-macro-và-test-dùng-chung)
8. [Bảng tra nhanh](#8-bảng-tra-nhanh)
9. [Bất thường và nợ kỹ thuật](#9-bất-thường-và-nợ-kỹ-thuật)
10. [Câu hỏi mở](#10-câu-hỏi-mở)

---

## 4. dwh — dim và fact

14 model, đều `table`, schema `dwh`. Không có SCD2: mỗi lần chạy dựng lại trạng thái hiện tại từ silver. Lịch sử nằm ở snapshot Iceberg (giữ 7 ngày, xem data-model/00).

### 4.1 Grain, khóa, nguồn

| Model | Grain | Khóa | Nguồn | Phép tính chính |
|---|---|---|---|---|
| `dim_bieu` | 1 biểu | `form_key` | `stg_report_form` ⟕ `stg_bieu_danh_muc` | `has_bang_phang` (dòng 4, join dòng 6) |
| `dim_don_vi` | 1 đơn vị | `org_unit_id` | `stg_org_unit` | cây đệ quy: `cap`, `duong_dan` (2-12) |
| `dim_ky` | 1 kỳ | `ky` | `stg_report_sheet` ∪ `stg_bieu_so_lieu` | `ngay`, `nam`, `thang` từ regex (8-11) |
| `dim_nguoi_dung` | 1 người | `user_id` | `stg_nguoi_dung` ⟕ `stg_user_org_unit` (`is_primary`) ⟕ `dim_don_vi` | đơn vị chính (7) |
| `fct_trang_thai_bieu` | 1 tờ khai | `sheet_key` | `stg_report_sheet` ⟕ `dim_bieu` | cờ trạng thái, giờ trình → duyệt (8-11) |
| `fct_so_lieu_da_duyet` | 1 ô | không khai báo | `stg_bieu_so_lieu` ⟕ `stg_bieu_danh_muc` ⟕ `raw_bieu_cot` | nhãn cột, tên biểu (9-10) |
| `fct_chi_tieu_tinh_uy` | 1 chỉ tiêu × kỳ | `fact_id` | `stg_tinh_uy_chi_tieu` | `ty_le_dat_ke_hoach_pct` (4-5) |
| `fct_chi_tieu_skhcn` | 1 ô chỉ tiêu × kỳ | không khai báo | `stg_skhcn_so_lieu` | lọc chỉ tiêu đã xóa (5) |
| `fct_hoat_dong_nguoi_dung` | ngày × hành động × kết quả × kho × nhóm × cờ UI | group by 6 cột | `stg_audit_record` | `so_luot`, `so_nguoi_dung` (3) |
| `fct_iot_measurements` | 1 số đo | (`ma_tram`, `ma_chi_so`, `thoi_diem_do`) | `stg_iot_measurements` | `gio` UTC, `ngay` VN (7-8) |
| `fct_nhiem_vu` | 1 nhiệm vụ | `nhiem_vu_id` | `stg_dieu_hanh_nhiem_vu` | `qua_han`, `hoan_thanh_tre` (4-5) |
| `fct_phan_anh` | 1 phản ánh | `phan_anh_id` | `stg_dieu_hanh_phan_anh` | `gio_xu_ly`, `xu_ly_tre` (4-5) |
| `fct_tien_do_de_an_xhcn` | 1 báo cáo đề án | không khai báo | `stg_de_an_xhcn_bao_cao` ⟕ `raw_ioc_dean_xhcn__xh_nhiem_vu` / `xh_tieu_chi` | tên nhiệm vụ hoặc tiêu chí (5-6) |
| `fct_tai_san_cong` | 1 tài sản | `ma_tai_san` | `stg_tai_san_cong` | `select *` (1 dòng) |

Chi tiết từng model dim/fact nằm trong data-model/01-dim và 02-fact. Dòng số `(n)` là dòng trong file SQL.

### 4.2 Logic then chốt

**a) Cây đơn vị (`dim_don_vi.sql:2-12`)**, đệ quy từ gốc. Chỉ lấy đơn vị chưa xóa:

```sql
with recursive cay (org_unit_id, ten_don_vi, ma_don_vi, parent_id, sort_order, cap, duong_dan) as (
    select org_unit_id, ten_don_vi, ma_don_vi, parent_id, sort_order, 1, cast(ten_don_vi as varchar)
    from {{ ref('stg_org_unit') }}
    where parent_id is null and not da_xoa
  union all
    select c.org_unit_id, c.ten_don_vi, c.ma_don_vi, c.parent_id, c.sort_order, p.cap + 1,
           p.duong_dan || ' > ' || c.ten_don_vi
    from {{ ref('stg_org_unit') }} c
    join cay p on c.parent_id = p.org_unit_id
    where not c.da_xoa
)
```

Đơn vị có cha đã xóa hoặc không tồn tại bị loại âm thầm (xem mục 9).

**b) Cờ trạng thái tờ khai (`fct_trang_thai_bieu.sql:8-11`)**: `gio_tu_trinh_den_duyet = hours_between(submitted_at_utc, approved_at_utc)` (giờ thập phân, qua macro `hours_between`); `da_duyet`, `bi_tra_lai`, `cho_duyet` là so sánh bằng với `trang_thai`. Các trạng thái khác (`nhap`, `chua_phat_sinh`) đều có cờ `false`.

**c) Nhãn cột số liệu (`fct_so_lieu_da_duyet.sql:9-10`)**: `coalesce(c.nhan, l.nhan_cot)`, nhãn ưu tiên từ `raw_bieu_cot` (nhãn header của kho), nhãn từ file chỉ khi không có. Join `(kho, bang, cot)` không khai báo unique.

**d) Số đo IoT (`fct_iot_measurements.sql:7-8`)**: `gio = date_trunc('hour', thoi_diem_do at time zone 'UTC')` khớp `time_bucket` của TimescaleDB khi đối chiếu; `ngay = cast(thoi_diem_do at time zone 'Asia/Ho_Chi_Minh' as date)` cho báo cáo theo ngày VN.

**e) Số phút chờ** và **quá hạn** tính theo `current_timestamp` / `current_date` **lúc dbt chạy** (`fct_nhiem_vu.sql:4`, xem mục 9).

**f) Phân loại người dùng (`dim_nguoi_dung.sql:7`)**: chỉ nối đơn vị có `is_primary` và chưa xóa. Mỗi người có tối đa một đơn vị chính giả định; trùng sẽ làm nhân dòng và bị test unique `user_id` bắt.

### 4.3 Test dbt của dwh (`dwh/_schema.yml`)

| Model | Test |
|---|---|
| `dim_don_vi` | `org_unit_id` unique, not_null |
| `dim_nguoi_dung` | `user_id` unique, not_null |
| `dim_bieu` | `form_key` unique, not_null |
| `dim_ky` | `ky` unique, not_null |
| `fct_trang_thai_bieu` | `sheet_key` unique, not_null; `form_key` not_null + relationships tới `dim_bieu`; `trang_thai` accepted_values `[nhap, cho_duyet, da_duyet, tra_lai, chua_phat_sinh]` |
| `fct_chi_tieu_tinh_uy` | `fact_id` unique, not_null |
| `fct_tai_san_cong` | `ma_tai_san` unique, not_null |
| `fct_nhiem_vu` | `nhiem_vu_id` unique, not_null |
| `fct_phan_anh` | `phan_anh_id` unique, not_null |
| `fct_iot_measurements` (file `silver/iot/_schema_iot.yml`) | `ma_tram`, `gio` not_null |

Không có test: `fct_so_lieu_da_duyet`, `fct_chi_tieu_skhcn`, `fct_hoat_dong_nguoi_dung`, `fct_tien_do_de_an_xhcn`.

---

## 5. dq — kiểm tra chất lượng

6 model, `table`, schema `dq`. Không có file YAML test cho dq. Mỗi model dq là một truy vấn phát hiện dòng lỗi; số dòng lỗi là kết quả.

| Model | Kiểm tra | Điều kiện bắt lỗi | Nguồn | Mức (`dq_ket_qua_tong_hop`) |
|---|---|---|---|---|
| `dq_acl_mo_coi` | ACL trỏ tới biểu không có ở kho tương ứng | `left join dim_bieu on (kho, ma_bieu)` rồi `where form_key is null` (5-6) | `stg_report_form_acl` | cao |
| `dq_han_nop_mo_coi` | Hạn nộp trỏ tới biểu không có | như trên (5-6) | `stg_report_han_nop` | trung bình |
| `dq_sheet_da_duyet_thieu_so_lieu` | Tờ khai đã duyệt nhưng không có số liệu phẳng của kỳ đó | `stg_report_sheet` `trang_thai='da_duyet'` ⋈ `dim_bieu`; `left join` distinct `(kho, bang, ky)` của `stg_bieu_so_lieu`; lọc `p.bang is null` (3-13) | `stg_report_sheet`, `dim_bieu`, `stg_bieu_so_lieu` | cao |
| `dq_sheet_thieu_trang_thai` | Tờ khai không có trạng thái gốc, không phải dữ liệu seed | `trang_thai = 'chua_phat_sinh' and nguon_tao <> 'seed'` (5) | `stg_report_sheet` | thấp |
| `dq_so_lieu_phang_trung_o` | Ô bị trùng dòng giống hệt trong bảng phẳng | `group by (kho, bang, ky, ma_dong, cot) having count(*) > 1` (3-6) | `stg_bieu_so_lieu` | không có trong tổng hợp |

**Tổng hợp `dq_ket_qua_tong_hop`** (`dq_ket_qua_tong_hop.sql:3-15`): danh sách 4 kiểm tra được khai báo cứng trong Jinja (dòng 3-8), mỗi kiểm tra một `select` gắn `kiem_tra`, `muc_do` (cũng cứng), `so_dong_loi = count(model dq)`, `tong_dong = count(bảng gốc)`, `chay_luc = current_timestamp`, nối bằng `union all`. Bảng gốc: `stg_report_form_acl`, `stg_report_han_nop`, `fct_trang_thai_bieu`, `stg_report_sheet`. `dq_so_lieu_phang_trung_o` không thuộc danh sách này.

---

## 6. mart — tầng phục vụ BI

18 model, `table`, 7 schema (`dbt_project.yml:46-59`). User `bi` chỉ đọc `mart_*`. Đa số mart là `select * from <dwh hoặc dq>`; ba nhóm có phép tính: `do_phu_bang_phang`, `nguoi_dung_theo_nhom`, `gia_tri_moi_nhat` và `theo_gio`.

| Mart (schema.bảng) | File SQL | Nguồn | Logic | Grain | Câu hỏi trả lời | Dashboard Superset |
|---|---|---|---|---|---|---|
| `mart_tien_do_bieu.trang_thai_bieu` | `mart/tien_do_bieu/…__trang_thai_bieu.sql` | `fct_trang_thai_bieu` | `select *` | 1 tờ khai | Bao nhiêu tờ khai đã duyệt, chờ duyệt, trả lại? | D1 (12 chart) |
| `mart_tien_do_bieu.so_lieu_da_duyet` | `…__so_lieu_da_duyet.sql` | `fct_so_lieu_da_duyet` | `select *` | 1 ô | Giá trị ô X của biểu B kỳ K | chưa có chart; card tra cứu legacy |
| `mart_tien_do_bieu.danh_sach_bieu` | `…__danh_sach_bieu.sql` | `dim_bieu` | `select *` | 1 biểu | Biểu nào đã có bảng phẳng? | card tra cứu legacy |
| `mart_chat_luong_du_lieu.do_phu_bang_phang` | `…__do_phu_bang_phang.sql` | `dim_bieu` | `group by kho`: `count`, `count_if(has_bang_phang)`, `pct` làm tròn 1 số (3-6) | 1 kho | Độ phủ bảng phẳng theo kho | D2 |
| `mart_chat_luong_du_lieu.ket_qua_tong_hop` | `…__ket_qua_tong_hop.sql` | `dq_ket_qua_tong_hop` | `select *` | 1 kiểm tra | Có lỗi nào, bao nhiêu? | D2 |
| `mart_chat_luong_du_lieu.acl_mo_coi` | `…__acl_mo_coi.sql` | `dq_acl_mo_coi` | `select *` | 1 ACL | ACL mồ côi | D2 |
| `mart_chat_luong_du_lieu.han_nop_mo_coi` | `…__han_nop_mo_coi.sql` | `dq_han_nop_mo_coi` | `select *` | 1 quy tắc | Hạn nộp mồ côi | D2 |
| `mart_chat_luong_du_lieu.sheet_da_duyet_thieu_so_lieu` | `…__sheet_da_duyet_thieu_so_lieu.sql` | `dq_sheet_da_duyet_thieu_so_lieu` | `select *` | 1 tờ khai | Tờ khai duyệt thiếu số liệu | D2 |
| `mart_chi_tieu.tinh_uy` | `mart/chi_tieu/…__tinh_uy.sql` | `fct_chi_tieu_tinh_uy` | `select *` | 1 chỉ tiêu × kỳ | Tỷ lệ đạt kế hoạch (`ty_le_dat_ke_hoach_pct`, NULL nếu thiếu kế hoạch) | D3 (8 chart) |
| `mart_chi_tieu.skhcn` | `…__skhcn.sql` | `fct_chi_tieu_skhcn` | `select *` | 1 ô | Số nhập và số duyệt Sở KHCN | chưa có chart |
| `mart_hoat_dong.hoat_dong_ngay` | `mart/hoat_dong/…__hoat_dong_ngay.sql` | `fct_hoat_dong_nguoi_dung` | `select *` | ngày × hành động | Số lượt đăng nhập theo ngày | D4 (6 chart) |
| `mart_hoat_dong.nguoi_dung_theo_nhom` | `…__nguoi_dung_theo_nhom.sql` | `dim_nguoi_dung` | `coalesce(ma_nhom_quyen,'Chưa gán')`, `da_xoa`, `count(*)` | nhóm × đã xóa | Số người theo nhóm quyền | D4 (2 chart) |
| `mart_dieu_hanh.nhiem_vu` | `mart/dieu_hanh/…__nhiem_vu.sql` | `fct_nhiem_vu` | `select *` | 1 nhiệm vụ | Nhiệm vụ quá hạn | D5 (3 chart) |
| `mart_dieu_hanh.phan_anh` | `…__phan_anh.sql` | `fct_phan_anh` | `select *` | 1 phản ánh | Thời gian xử lý theo lĩnh vực | D5 (4 chart) |
| `mart_dieu_hanh.de_an_xhcn` | `…__de_an_xhcn.sql` | `fct_tien_do_de_an_xhcn` | `select *` | 1 báo cáo | Tiến độ đề án theo kỳ | D5 (2 chart) |
| `mart_tai_san_cong.tai_san` | `mart/tai_san_cong/…__tai_san.sql` | `fct_tai_san_cong` | `select *` | 1 tài sản | Nguyên giá theo đơn vị | D6 (8 chart) |
| `mart_moi_truong.gia_tri_moi_nhat` | `mart/moi_truong/…__gia_tri_moi_nhat.sql` | `fct_iot_measurements` | `row_number() over (partition by ma_tram, ma_chi_so order by thoi_diem_do desc) = 1` (5, 13-14); `thoi_diem_do_vn`; `so_phut_tu_lan_do` (12) | 1 (trạm, chỉ số) | Giá trị mới nhất mỗi chỉ số | D7 (4 chart) |
| `mart_moi_truong.theo_gio` | `…__theo_gio.sql` | `fct_iot_measurements` | `group by (ma_tram, ma_chi_so, gio)`: `avg, min, max, count` (3-16) | 1 (trạm, chỉ số, giờ) | Xu hướng theo giờ | D7 (4 chart) |

Ghi chú:
- Cột Dashboard lấy từ `legacy/metabase/metabase_dashboards.py` (tên D1-D7 ở dòng 26, 60, 88, 113, 137, 163, 187). Số trong ngoặc là **số lần mart được tham chiếu trong spec**, không phải số chart Superset đã triển khai (số chart triển khai ở 03 mục 4). `scripts/bi/superset_charts.py:13-16` dựng chart Superset từ file này, nên đường dẫn `legacy/` vẫn là phụ thuộc thật.
- `mart_moi_truong.*` đặt schema ngay trong `config(schema=...)` (dòng 1 của hai file) vì `dbt_project.yml` không có mục `moi_truong` (xem mục 9).
- Mart có `select *` sao chép nguyên dữ liệu dwh/dq sang bảng mới, ví dụ `mart_tien_do_bieu.so_lieu_da_duyet` ≈ 1,27 triệu dòng (đo 02/12) và `mart_tai_san_cong.tai_san` ≈ 111 900 dòng. Đánh đổi của việc bắt buộc `table` (`dbt_project.yml:44-45`).

---

## 7. Macro và test dùng chung

### 7.1 Macro → nơi dùng

| Macro (file:dòng) | Dùng ở | Vai trò |
|---|---|---|
| `union_engines` (`union-engines-and-ext.sql:3`) | `stg_report_form`, `stg_report_sheet` | hợp nhất 6 engine, thêm cột `kho` |
| `union_ext` (`:13`) | `stg_report_form`, `stg_report_sheet`, `stg_bieu_so_lieu`, `stg_bieu_danh_muc` | nạp adapter nguồn ngoài |
| `md5_uuid` (`:21`) | `ext_demo__report_form`, `ext_demo__report_sheet` | khóa uuid giống `md5(x)::uuid` của Postgres |
| `md5_hex` (`:26`) | `ext_demo__bieu_so_lieu` | `ma_dong` giống `md5(x)` |
| `hours_between` (`:31`) | `fct_trang_thai_bieu`, `fct_phan_anh` | số giờ thập phân giữ phần lẻ |
| `select_except` (`select-except.sql:3`) | 95 model raw sinh tự động | 1:1 trừ cột PII, thêm `_loaded_at, _run_id, _op` |
| `bieu_passthrough_from` (`bieu-so-lieu-passthrough.sql:7`) | 7 model `raw_bieu_so_lieu__<kho>` | unpivot trên Postgres |
| `reconcile` (`governance/reconcile.sql:10`) | post-hook của 102 model raw sinh tự động | đối chiếu số dòng, chữ ký, mẫu khóa |
| `recon_adhoc` (`:73`) | gọi từ `cdc_recon_all` và chạy tay | đối chiếu độc lập |
| `cdc_current_state` (`cdc-current-state-from-changelog.sql:15`) | 4 model `raw_cdc_state_public__*` | trạng thái hiện tại từ changelog |
| `cdc_decode_column` (`:61`) | trong `cdc_current_state` | giải mã kiểu Debezium |
| `cdc_recon_all` (`:51`) | chạy tay | đối chiếu CDC |
| `gov_setup`, `log_run_results` (`governance/gov-setup.sql:2, 18`) | `on-run-start`, `on-run-end` (`dbt_project.yml:21-24`) | tạo bảng `gov`, ghi `run_log` |
| `iceberg_maintenance` (`governance/iceberg-maintenance.sql:9`) | `run-operation` từ DAG `iceberg_maintenance` | optimize, expire, remove orphan |
| `parallel_recon` (`governance/parallel-recon.sql:7`) | chạy tay | đối chiếu với catalog `legacy_dwh` (xem mục 9) |
| `generate_schema_name` (`generate-schema-name.sql:2`) | mọi model | dùng nguyên tên schema khai báo |
| `gov_col_expr`, `gov_table_sig`, `gov_row_sig` (`reconcile.sql:53-69`) | nội bộ `reconcile` | chuẩn hóa cột, băm |

### 7.2 Test

| Loại | Số | Vị trí | Nội dung |
|---|---|---|---|
| Generic (YAML) | 40 | `silver/_schema.yml` (14), `dwh/_schema.yml` (21), `silver/iot/_schema_iot.yml` (5) | unique, not_null, relationships, accepted_values |
| Singular (`tests/gov`) | 2 | `tests/gov/assert_no_pii_columns.sql`, `tests/gov/assert_recon_latest_ok.sql` | xem dưới |
| **Tổng** | **42** | | khớp con số 42 ở 03 mục 1 (cộng cả 2 singular) |

- `assert_no_pii_columns.sql:1-5`: thất bại nếu một cột trong `seeds/gov/pii_register.csv` xuất hiện ở schema `raw`, `silver`, `dwh` hoặc `mart_%`. **Không quét `dq` và `gov`** (dòng 5).
- `assert_recon_latest_ok.sql:6-15`: thất bại nếu lần đối chiếu **mới nhất** của bất kỳ bảng nào có `status <> 'OK'`.
- Test relationships của `stg_user_org_unit` có `severity: warn` (`silver/_schema.yml:172, 177`): không chặn pipeline.
- Không có test YAML nào cho 102 model raw, 6 model dq, 18 model mart. Kiểm soát cho raw là `reconcile` (post-hook).
- Test chạy ngay sau model (Cosmos `AFTER_EACH`), nên test đỏ chặn các model phía sau.

---

## 8. Bảng tra nhanh

Cột: bảng Iceberg → file SQL → đầu vào → materialization (tất cả `table` trừ ghi chú) → test. Đường dẫn file tính từ `src/dbt_lakehouse/models/`.

### 8.1 raw (108 file)

| Nhóm Iceberg | File | Đầu vào | Materialization | Kiểm soát |
|---|---|---|---|---|
| `raw.public__*` (30) | `raw/generated/raw_public__*.sql` | `src_ioc.public.*` qua `select_except` | `table` | `reconcile` |
| `raw.tinh_uy__*` (13) | `raw/generated/raw_tinh_uy__*.sql` | `src_ioc.tinh_uy.*` | `table` | `reconcile` |
| `raw.<kho>__report_*` (5 kho × 6) | `raw/generated/raw_<kho>__report_*.sql` | `src_ioc.<kho>.*` (`khcnbc, phuonglaocai, snnmt, syt, xatranyen`) | `table` | `reconcile` |
| `raw.ioc_dean_xhcn__*` (7), `raw.ioc_dieu_hanh__*` (3), `raw.ioc_stc_bieu__*` (7) | `raw/generated/raw_ioc_*.sql` | `src_ioc.<schema>.*` | `table` | `reconcile`; `tsc_tai_san` loại 1 cột |
| `raw.skhcn__*` (5) | `raw/generated/raw_skhcn__*.sql` | `src_ioc.skhcn.*` | `table` | `reconcile` |
| `raw.bieu_so_lieu__<kho>` (7) | `raw/generated/raw_bieu_so_lieu__<kho>.sql` | `src_ioc.ioc_<kho>_bieu` qua pass-through | `table` | `reconcile` (nhãn pg passthrough) |
| `raw.bieu__danh_muc` | `raw/raw_bieu_danh_muc.sql` | `ioc_<kho>_bieu._bieu`, 7 kho | `table` | không |
| `raw.bieu__cot` | `raw/raw_bieu_cot.sql` | `ioc_<kho>_bieu._cot`, 7 kho | `table` | không |
| `raw.cdc_state_public__{form,sheet,row,cell}` (4) | `raw/cdc/raw_cdc_state_public__*.sql` | `raw.cdc_public__*` (changelog) | `incremental`, `merge` theo `id`; tắt mặc định | không (`recon_adhoc` chạy tay) |
| `raw.ext_demo__{forms,sheets,values}` (3) | do loader tạo | file CSV/XLSX | bảng do loader | đối chiếu ở loader |
| `raw.iot__stations_raw` | do Kafka sink tạo | topic `iot.stations.raw` | append-only | khai báo nguồn, không test |
| `raw.cdc_public__*` (4) | do Kafka sink tạo | Debezium | append-only | khai báo nguồn |

### 8.2 silver (21)

| Bảng | File | Đầu vào | Test |
|---|---|---|---|
| `silver.stg_report_form` | `silver/stg_report_form.sql` | 6 engine `report_form` + `ext_demo__report_form` | contract; `form_key` unique, not_null |
| `silver.stg_report_sheet` | `silver/stg_report_sheet.sql` | 6 engine `report_sheet` + `ext_demo__report_sheet` | contract; `sheet_key` unique, not_null; `form_key` relationships |
| `silver.stg_bieu_danh_muc` | `silver/stg_bieu_danh_muc.sql` | `raw.bieu__danh_muc` + `ext_demo__bieu_danh_muc` | contract |
| `silver.stg_bieu_so_lieu` | `silver/stg_bieu_so_lieu.sql` | 7 × `raw_bieu_so_lieu__<kho>` + `ext_demo__bieu_so_lieu` | contract |
| `silver.stg_org_unit` | `silver/stg_org_unit.sql` | `raw.public__org_unit` | `org_unit_id` unique, not_null |
| `silver.stg_user_org_unit` | `silver/stg_user_org_unit.sql` | `public__user_org_unit` ⟕ `org_position` ⟕ `org_title` | relationships (warn) ×2 |
| `silver.stg_nguoi_dung` | `silver/stg_nguoi_dung.sql` | `raw.public__aspnetusers` | `user_id` unique, not_null |
| `silver.stg_audit_record` | `silver/stg_audit_record.sql` | `raw.public__audit_record` | `audit_id` unique, not_null |
| `silver.stg_report_form_acl` | `silver/stg_report_form_acl.sql` | `raw.public__report_form_acl` | không |
| `silver.stg_report_han_nop` | `silver/stg_report_han_nop.sql` | `raw.public__report_han_nop` | không |
| `silver.stg_tinh_uy_chi_tieu` | `silver/stg_tinh_uy_chi_tieu.sql` | `raw.tinh_uy__fact_data_model` | không |
| `silver.stg_skhcn_so_lieu` | `silver/stg_skhcn_so_lieu.sql` | `raw.skhcn__so_lieu` ⟕ `raw.skhcn__chi_tieu` | không |
| `silver.stg_dieu_hanh_nhiem_vu` | `silver/stg_dieu_hanh_nhiem_vu.sql` | `raw.ioc_dieu_hanh__nhiem_vu` | không |
| `silver.stg_dieu_hanh_phan_anh` | `silver/stg_dieu_hanh_phan_anh.sql` | `raw.ioc_dieu_hanh__phan_anh` | không |
| `silver.stg_de_an_xhcn_bao_cao` | `silver/stg_de_an_xhcn_bao_cao.sql` | `raw.ioc_dean_xhcn__xh_bao_cao` | không |
| `silver.stg_tai_san_cong` | `silver/stg_tai_san_cong.sql` | `raw.ioc_stc_bieu__tsc_tai_san` | không |
| `silver.stg_iot_measurements` | `silver/iot/stg_iot_measurements.sql` | source `iot.iot__stations_raw` | not_null ×3 |
| `silver.ext_demo__report_form` | `silver/external/ext_demo__report_form.sql` | `raw.ext_demo__forms` | (kế thừa contract qua `stg_report_form`) |
| `silver.ext_demo__report_sheet` | `silver/external/ext_demo__report_sheet.sql` | `raw.ext_demo__sheets` | không |
| `silver.ext_demo__bieu_danh_muc` | `silver/external/ext_demo__bieu_danh_muc.sql` | `raw.ext_demo__forms` | không |
| `silver.ext_demo__bieu_so_lieu` | `silver/external/ext_demo__bieu_so_lieu.sql` | `raw.ext_demo__values` ⋈ `raw.ext_demo__sheets` | không |

### 8.3 dwh (14), dq (6), mart (18)

| Bảng | File | Đầu vào | Test |
|---|---|---|---|
| `dwh.dim_bieu` | `dwh/dim_bieu.sql` | `stg_report_form` ⟕ `stg_bieu_danh_muc` | `form_key` unique, not_null |
| `dwh.dim_don_vi` | `dwh/dim_don_vi.sql` | `stg_org_unit` (đệ quy) | `org_unit_id` unique, not_null |
| `dwh.dim_ky` | `dwh/dim_ky.sql` | `stg_report_sheet` ∪ `stg_bieu_so_lieu` | `ky` unique, not_null |
| `dwh.dim_nguoi_dung` | `dwh/dim_nguoi_dung.sql` | `stg_nguoi_dung` ⟕ `stg_user_org_unit` ⟕ `dim_don_vi` | `user_id` unique, not_null |
| `dwh.fct_trang_thai_bieu` | `dwh/fct_trang_thai_bieu.sql` | `stg_report_sheet` ⟕ `dim_bieu` | unique, relationships, accepted_values |
| `dwh.fct_so_lieu_da_duyet` | `dwh/fct_so_lieu_da_duyet.sql` | `stg_bieu_so_lieu` ⟕ `stg_bieu_danh_muc` ⟕ `raw_bieu_cot` | không |
| `dwh.fct_chi_tieu_tinh_uy` | `dwh/fct_chi_tieu_tinh_uy.sql` | `stg_tinh_uy_chi_tieu` | `fact_id` unique, not_null |
| `dwh.fct_chi_tieu_skhcn` | `dwh/fct_chi_tieu_skhcn.sql` | `stg_skhcn_so_lieu` | không |
| `dwh.fct_hoat_dong_nguoi_dung` | `dwh/fct_hoat_dong_nguoi_dung.sql` | `stg_audit_record` | không |
| `dwh.fct_iot_measurements` | `dwh/fct_iot_measurements.sql` | `stg_iot_measurements` | `ma_tram`, `gio` not_null |
| `dwh.fct_nhiem_vu` | `dwh/fct_nhiem_vu.sql` | `stg_dieu_hanh_nhiem_vu` | unique, not_null |
| `dwh.fct_phan_anh` | `dwh/fct_phan_anh.sql` | `stg_dieu_hanh_phan_anh` | unique, not_null |
| `dwh.fct_tien_do_de_an_xhcn` | `dwh/fct_tien_do_de_an_xhcn.sql` | `stg_de_an_xhcn_bao_cao` ⟕ `raw` nv, tc | không |
| `dwh.fct_tai_san_cong` | `dwh/fct_tai_san_cong.sql` | `stg_tai_san_cong` | `ma_tai_san` unique, not_null |
| `dq.acl_mo_coi` | `dq/dq_acl_mo_coi.sql` | `stg_report_form_acl` ⟕ `dim_bieu` | không |
| `dq.han_nop_mo_coi` | `dq/dq_han_nop_mo_coi.sql` | `stg_report_han_nop` ⟕ `dim_bieu` | không |
| `dq.sheet_da_duyet_thieu_so_lieu` | `dq/dq_sheet_da_duyet_thieu_so_lieu.sql` | `stg_report_sheet` ⋈ `dim_bieu` ⟕ `stg_bieu_so_lieu` | không |
| `dq.sheet_thieu_trang_thai` | `dq/dq_sheet_thieu_trang_thai.sql` | `stg_report_sheet` | không |
| `dq.so_lieu_phang_trung_o` | `dq/dq_so_lieu_phang_trung_o.sql` | `stg_bieu_so_lieu` | không |
| `dq.ket_qua_tong_hop` | `dq/dq_ket_qua_tong_hop.sql` | 4 bảng dq + 4 bảng gốc | không |
| `mart_tien_do_bieu.trang_thai_bieu` | `mart/tien_do_bieu/mart_tien_do_bieu__trang_thai_bieu.sql` | `fct_trang_thai_bieu` | không |
| `mart_tien_do_bieu.so_lieu_da_duyet` | `mart/tien_do_bieu/…__so_lieu_da_duyet.sql` | `fct_so_lieu_da_duyet` | không |
| `mart_tien_do_bieu.danh_sach_bieu` | `mart/tien_do_bieu/…__danh_sach_bieu.sql` | `dim_bieu` | không |
| `mart_chat_luong_du_lieu.do_phu_bang_phang` | `mart/chat_luong_du_lieu/…__do_phu_bang_phang.sql` | `dim_bieu` | không |
| `mart_chat_luong_du_lieu.ket_qua_tong_hop` | `…__ket_qua_tong_hop.sql` | `dq_ket_qua_tong_hop` | không |
| `mart_chat_luong_du_lieu.acl_mo_coi` | `…__acl_mo_coi.sql` | `dq_acl_mo_coi` | không |
| `mart_chat_luong_du_lieu.han_nop_mo_coi` | `…__han_nop_mo_coi.sql` | `dq_han_nop_mo_coi` | không |
| `mart_chat_luong_du_lieu.sheet_da_duyet_thieu_so_lieu` | `…__sheet_da_duyet_thieu_so_lieu.sql` | `dq_sheet_da_duyet_thieu_so_lieu` | không |
| `mart_chi_tieu.tinh_uy` | `mart/chi_tieu/mart_chi_tieu__tinh_uy.sql` | `fct_chi_tieu_tinh_uy` | không |
| `mart_chi_tieu.skhcn` | `mart/chi_tieu/mart_chi_tieu__skhcn.sql` | `fct_chi_tieu_skhcn` | không |
| `mart_hoat_dong.hoat_dong_ngay` | `mart/hoat_dong/mart_hoat_dong__hoat_dong_ngay.sql` | `fct_hoat_dong_nguoi_dung` | không |
| `mart_hoat_dong.nguoi_dung_theo_nhom` | `mart/hoat_dong/mart_hoat_dong__nguoi_dung_theo_nhom.sql` | `dim_nguoi_dung` | không |
| `mart_dieu_hanh.nhiem_vu` | `mart/dieu_hanh/mart_dieu_hanh__nhiem_vu.sql` | `fct_nhiem_vu` | không |
| `mart_dieu_hanh.phan_anh` | `mart/dieu_hanh/mart_dieu_hanh__phan_anh.sql` | `fct_phan_anh` | không |
| `mart_dieu_hanh.de_an_xhcn` | `mart/dieu_hanh/mart_dieu_hanh__de_an_xhcn.sql` | `fct_tien_do_de_an_xhcn` | không |
| `mart_tai_san_cong.tai_san` | `mart/tai_san_cong/mart_tai_san_cong__tai_san.sql` | `fct_tai_san_cong` | không |
| `mart_moi_truong.gia_tri_moi_nhat` | `mart/moi_truong/mart_moi_truong__gia_tri_moi_nhat.sql` | `fct_iot_measurements` | không |
| `mart_moi_truong.theo_gio` | `mart/moi_truong/mart_moi_truong__theo_gio.sql` | `fct_iot_measurements` | không |

---

## 9. Bất thường và nợ kỹ thuật

Mức: **Cao** = rủi ro dữ liệu nhạy cảm hoặc số liệu sai cho người dùng; **TB** = logic lệch mô tả hoặc có thể gây sai khi dữ liệu đổi; **Thấp** = nợ vận hành, dễ sửa. Không sửa code trong lần viết này.

### 9.1 Logic và mô tả

| # | Mức | Vị trí | Vấn đề | Tác động |
|---|---|---|---|---|
| 1 | TB | `dwh/dim_bieu.sql:4`; `docs/guides/data-model/01-dim/dim-bieu.md` (dòng 50) | `has_bang_phang` chỉ kiểm tra biểu có **dòng trong danh mục biểu phẳng** (`stg_bieu_danh_muc`). Tài liệu ghi "có số liệu phẳng **đã duyệt**" — SQL không xét dữ liệu duyệt | Mart `do_phu_bang_phang` và cờ D2 đo "có khai báo bảng", không đo "có số liệu" |
| 2 | TB | `silver/stg_skhcn_so_lieu.sql:1, 4` | Comment nói "số duyệt chỉ có khi `da_duyet`", nhưng `so_duyet = gia_tri_so_duyet` không lọc trạng thái | Sai nếu nguồn lưu số duyệt từ trước khi duyệt. `fct_chi_tieu_skhcn` và `mart_chi_tieu.skhcn` kế thừa |
| 3 | TB | `silver/stg_bieu_so_lieu.sql:2`; `raw/generated/raw_bieu_so_lieu__*.sql` | Comment gọi là "ĐÃ DUYỆT", nhưng nhánh nội bộ (7 kho) lấy **mọi** ô không null, không lọc `duyet_luc`, `phien_ban`. Nhánh ext chỉ lấy tờ `approved` (`ext_demo__bieu_so_lieu.sql:21-22`) | "Đã duyệt" phụ thuộc hoàn toàn vào ứng dụng nguồn, chưa kiểm chứng trong SQL |
| 4 | TB | `mart/moi_truong/…__gia_tri_moi_nhat.sql:12`; `dwh/fct_nhiem_vu.sql:4` | `so_phut_tu_lan_do` và `qua_han` dùng `current_timestamp`/`current_date` **lúc dbt build** (02:00) | BI hiển thị "phút" và "quá hạn" đứng yên suốt ngày; khác với cảnh báo IoT thời gian thực |
| 5 | TB | `dwh/fct_so_lieu_da_duyet.sql:9-10`; `dwh/fct_tien_do_de_an_xhcn.sql:5-6`; `silver/external/ext_demo__bieu_so_lieu.sql:21-22` | Join không khai báo unique (danh mục theo `(kho,bang)`, `raw_bieu_cot` theo `(kho,bang,cot)`, `xh_nhiem_vu` theo `ma`, `sheets` theo `(form_code, period)`) | Nếu khóa trùng, dòng bị nhân lên mà không có test nào báo (fct_so_lieu không có test unique) |
| 6 | TB | `dwh/dim_bieu.sql:6` (kéo theo `dim_bieu`) | `stg_bieu_danh_muc` không có test unique `(kho, ten_bang)`; trùng sẽ nhân `dim_bieu` và chỉ bị phát hiện qua `form_key` unique | Rủi ro ẩn khi thêm nguồn ngoài |
| 7 | Thấp | `dwh/dim_don_vi.sql:2-12` | Đệ quy không có chống vòng; đơn vị có cha đã xóa hoặc không tồn tại bị loại âm thầm (không có DQ) | Đơn vị "mất" khỏi cây và khỏi `dim_nguoi_dung.don_vi_chinh` |
| 8 | Thấp | `dq/dq_sheet_da_duyet_thieu_so_lieu.sql:11`; `dq/dq_sheet_thieu_trang_thai.sql:5` | `join dim_bieu` là inner: tờ khai không có `form_key` không vào DQ. `nguon_tao <> 'seed'` loại âm thầm khi `nguon_tao` NULL | Lỗi bị bỏ qua mà không có dòng cảnh báo |
| 9 | Thấp | `silver/iot/stg_iot_measurements.sql:6` | `from_iso8601_timestamp(fetched_at)` không có `try()`, khác dòng 40-41 | Một bản ghi `fetched_at` sai định dạng làm hỏng cả lần chạy |
| 10 | Thấp | `silver/external/ext_demo__report_form.sql:23-24`; `ext_demo__report_sheet.sql:27-28` | `created_at_utc`, `updated_at_utc` lấy `_loaded_at` (thời điểm nạp), không phải thời điểm trong nguồn | Đọc nhầm là thời điểm tạo/sửa biểu |
| 11 | Thấp | `silver/external/ext_demo__bieu_so_lieu.sql:18` | Số có dấu phẩy, khoảng trắng, dấu phân cách nghìn → `gia_tri_so = NULL` âm thầm | Số liệu chỉ còn ở `gia_tri_chu` |
| 12 | Thấp | `dwh/dim_ky.sql:8` | Regex chỉ nhận kỳ dạng ngày; kỳ tuần/tháng/quý có `ngay = NULL` | Chỉ ảnh hưởng nếu nguồn có kỳ khác ngày |

### 9.2 Bảo mật và PII

| # | Mức | Vị trí | Vấn đề | Tác động |
|---|---|---|---|---|
| 13 | Cao (cần xác nhận) | `tests/gov/assert_no_pii_columns.sql:5` | Test PII **không quét schema `dq` và `gov`** | Cột PII tạo ở dq không bị phát hiện |
| 14 | TB (cần xác nhận) | `dq/dq_acl_mo_coi.sql:3` → `mart_chat_luong_du_lieu.acl_mo_coi` | Mart đưa `user_name` của ACL cho user `bi` | Định danh người dùng ra BI, dù `user_name` không nằm trong sổ PII |
| 15 | TB (cần xác nhận) | `dwh/fct_trang_thai_bieu.sql:6`; `dwh/fct_chi_tieu_tinh_uy.sql:6` → mart tương ứng | `submitted_by`, `approved_by`, `returned_by`, `nguoi_duyet` vào mart | Có thể là tên hoặc mã người duyệt; cần xác nhận định dạng |
| 16 | TB (cần xác nhận) | `silver/stg_nguoi_dung.sql:3-10`; `dwh/dim_nguoi_dung.sql:3` | Giữ `display_name`, `ma_can_bo`, `external_ref`, `gioi_tinh` (silver). `dim_nguoi_dung` không chọn `gioi_tinh` nhưng vẫn giữ `user_name`, `display_name`, `ma_can_bo` | Dữ liệu cá nhân nằm trong dwh; cần xác nhận có cần thiết (YAGNI) |
| 17 | Thấp | `raw/generated/raw_public__aspnetroles.sql:2`; `seeds/gov/pii_register.csv` | Generator loại `aspnetroles.concurrencystamp` nhưng sổ PII không có dòng này | Sổ PII không khớp với danh sách loại trừ thật |
| 18 | Thấp | `raw/raw_bieu_cot.sql`, `raw/raw_bieu_danh_muc.sql` | Hai model này không có post-hook `reconcile` | Không đối chiếu được chặng nguồn → raw |

### 9.3 Vận hành và nợ kỹ thuật

| # | Mức | Vị trí | Vấn đề | Tác động |
|---|---|---|---|---|
| 19 | TB | `macros/cdc-current-state-from-changelog.sql:30` + `raw/cdc/raw_cdc_state_public__report_sheet.sql:5` | Mốc đọc incremental lấy `max(_loaded_at)` từ **bảng đích**, mà post-hook đã xóa các khóa `_op='d'`. Khi sự kiện cuối là delete, mốc lùi | Kết quả vẫn đúng (`row_number` chọn bản mới nhất) nhưng đọc thừa |
| 20 | TB | `macros/governance/reconcile.sql:26-50` (102 model raw) | Mỗi lần chạy đếm và băm toàn bộ bảng nguồn lẫn đích; nhánh `bieu_so_lieu` có tới ~1,27 triệu ô (đo 02/12) | Chi phí CPU/RAM mỗi lần chạy trên máy 10 GB. Pool `dbt_heavy` (doc 03) chỉ giới hạn số task song song, không giảm chi phí này |
| 21 | TB | `mart/**` (`select *`), `dbt_project.yml:44-47` | Mart nhân đôi dữ liệu dwh/dq vì bắt buộc `table` | Tốn đĩa và thời gian dựng; đổi lại được tương thích quyền Trino |
| 22 | Thấp | `mart/moi_truong/…__gia_tri_moi_nhat.sql:1`, `…__theo_gio.sql:1`; `dbt_project.yml:46-59` | Schema mart_moi_truong đặt trong `config()`, `dbt_project.yml` thiếu mục `moi_truong` | Dễ sai khi thêm mart mới |
| 23 | Thấp | `macros/governance/parallel-recon.sql:10-33` | Đối chiếu phụ thuộc catalog `legacy_dwh` | Cần kế hoạch gỡ khi bỏ DWH cũ |
| 24 | Thấp | `dq/dq_ket_qua_tong_hop.sql:3-8` | Danh sách kiểm tra và `muc_do` khai báo cứng trong SQL. `dq_so_lieu_phang_trung_o` không nằm trong danh sách và không có mart | Thêm kiểm tra phải sửa SQL; ô trùng không hiện trên dashboard D2 |
| 25 | Thấp | `macros/bieu-so-lieu-passthrough.sql:10-11` | Danh sách bảng biểu lấy động từ nguồn lúc chạy; danh sách cột hệ thống cứng | Bảng mới ở nguồn tự vào raw nhưng không được đăng ký hay kiểm tra |
| 26 | Thấp | `raw/generated/*.sql` (95 model) | Danh sách cột loại trừ nằm trong `scripts/tools/generate-dbt-raw-layer.py`, không trong dbt | Đổi PII phải sửa script rồi sinh lại, không chỉ sửa SQL |
| 27 | Thấp | `dbt_project.yml` và các `_schema.yml` | Không có test YAML cho dq (6), mart (18) và raw (102 model generated). Các khóa join ở mục 9 #5-#6 không có test unique | Lỗi dữ liệu chỉ phát hiện khi người dùng đọc dashboard |

### 9.4 Mô hình chết và tham chiếu

| # | Mức | Vị trí | Vấn đề | Tác động |
|---|---|---|---|---|
| 28 | Thấp | `raw/cdc/raw_cdc_state_public__*.sql` (4) | Không có model silver/dwh/dq/mart nào tham chiếu `cdc_state` | Phần CDC chỉ phục vụ kiểm chứng, chưa đi vào mart |
| 29 | Thấp | `raw/generated/*.sql` | Có 66 model raw không được tầng sau tham chiếu tĩnh (85 trừ 19 tham chiếu động qua `union_engines` và vòng lặp biểu phẳng) | Chiếm chỗ và thời gian làm mới mỗi lần chạy. Cần xác nhận là dự phòng có chủ đích |

Danh sách 66 model không có tham chiếu tĩnh (gom theo nhóm): `raw.public__*` gồm `access_daily, aspnetroles, aspnetuserroles, auth_session, background_job_run, dl_*` (5), `ioc_permission_group, ioc_site, ioc_xa, platform_tenant, report_cell, report_cell_change, report_chuoi_duyet, report_form_phien_ban, report_row, report_version`; `raw.<5 kho>__report_cell, report_cell_change, report_row, report_version` (20); `raw.snnmt`/`syt`/`xatranyen`/`khcnbc`/`phuonglaocai` như trên; `raw.skhcn__ke_hoach, nhom, phan_cong`; `raw.tinh_uy__*` (12 bảng ngoại trừ `fact_data_model`); `raw.ioc_dean_xhcn__xh_co_quan, xh_ke_hoach, xh_ky, xh_moc`; `raw.ioc_dieu_hanh__danh_muc`; `raw.ioc_stc_bieu__cd_cau, cd_doan_tuyen, cd_tuyen_duong, tsc_bien_dong, tsc_hao_mon_khau_hao, tsc_kiem_ke`.

Đếm 19 model được tham chiếu động: 7 `raw_bieu_so_lieu__*` (qua `ref('raw_bieu_so_lieu__' ~ kho)`) và 12 `raw_<engine>__report_form|report_sheet` (qua `union_engines`). Cách kiểm lại: `grep -rn "ref('raw_" src/dbt_lakehouse/models/{silver,dwh,dq,mart}` cộng `union-engines-and-ext.sql` và `stg_bieu_so_lieu.sql`.

---

## 10. Câu hỏi mở

1. Cột `submitted_by`, `approved_by`, `returned_by`, `nguoi_duyet`, `user_name` (ACL) chứa tên, mã đăng nhập hay ID? Có cần che trước khi vào mart cho user `bi`?
2. Có cần `gioi_tinh`, `display_name`, `ma_can_bo`, `external_ref` ở silver/dwh không (YAGNI), hay nên bỏ ở `stg_nguoi_dung`?
3. `has_bang_phang` nên đo "có khai báo bảng phẳng" (hiện tại) hay "có số liệu đã duyệt"? Nếu là cái sau, cần join thêm `stg_bieu_so_lieu`.
4. Nguồn có đảm bảo `gia_tri_so_duyet` chỉ có khi `da_duyet` không? Nếu không, `stg_skhcn_so_lieu` cần lọc theo trạng thái.
5. `stg_bieu_so_lieu` nội bộ có cần lọc theo `phien_ban` hoặc `duyet_luc` để chỉ lấy bản duyệt mới nhất không? Hiện mọi phiên bản đều được giữ nếu nguồn có nhiều dòng cho cùng khóa (dq `so_lieu_phang_trung_o` chỉ bắt dòng giống hệt).
6. `so_phut_tu_lan_do` và `qua_han` nên tính lúc truy vấn (view, bị cấm ở `dbt_project.yml:44-45`) hay chấp nhận theo lần dựng? Ghi rõ thời điểm trên dashboard?
7. Có thêm test unique cho các khóa join chưa khai báo (mục 9, #5, #6) và cho `fct_so_lieu_da_duyet`?
8. Đơn vị bị mồ côi trong `dim_don_vi` có cần DQ riêng không?
9. `created_at_utc` của biểu và tờ khai từ file có nên là `NULL` thay vì thời điểm nạp?
10. Khi nào bỏ `parallel_recon` và catalog `legacy_dwh`? Khi nào tắt hoặc dọn 66 raw không dùng?
11. Đường dẫn `legacy/metabase/` còn cần cho Superset không, hay nên chuyển spec dashboard sang `scripts/bi/`?
12. Mốc watermark CDC (mục 9, #19) có nên lấy từ bảng changelog thay vì bảng đích không?

---

## Phạm vi kiểm chứng và hạn chế

- Đọc trực tiếp: 167 model SQL, 7 file YAML nguồn/test, 9 macro, 2 test singular trong `src/dbt_lakehouse/`; `dbt_project.yml`, `seeds/gov/pii_register.csv`, `data/contracts/demo.yml`, `scripts/tools/generate-dbt-lakehouse-raw.py`, `src/airflow/dags/lakehouse_daily.py`, `scripts/bi/superset_charts.py`, `legacy/metabase/metabase_dashboards.py`.
- Số dòng và số chart lấy từ doc đã đo (02/12 và 01/12), không đo lại trong lần viết này.
- Số lượng test 40 generic và 2 singular đếm từ file YAML/SQL, không từ manifest dbt.
- Chưa xác nhận được: kiểu thật của các cột người dùng (mục 10, câu 1); cách Superset dựng chart có trùng với spec cũ không (đã đọc spec, không đọc bản đã triển khai).
