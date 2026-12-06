# Schema `public` — Tài liệu chi tiết (DB `ioc_laocai`)

> Nguồn: truy vấn trực tiếp container `ioc-laocai-pg18` (PostgreSQL 18, cổng 5433) ngày 30/11/2026.
> Bổ sung cho [database_architecture.md](database_architecture.md). Các schema khác sẽ có tài liệu riêng.
> Số dòng lấy từ `pg_class.reltuples` (ước lượng). Bảng chưa `ANALYZE` hiển thị `-1`; riêng các bảng đã `count(*)` thủ công thì ghi `0`.

---

## 1. Tổng quan

| Chỉ số | Giá trị |
|---|---|
| Tổng bảng | **132** |
| Bảng nghiệp vụ / hệ thống | **72** (gồm 1 bảng `__EFMigrationsHistory`) |
| Bảng sao lưu thủ công (`bk_*`, `_bk_*`, `_bak_*`) | **60** (xem §9) |
| View / function / trigger | 0 / 0 / 0 |
| Index / sequence | 152 / 6 |
| Extension | `plpgsql` |
| Khóa ngoại (FK) thật | **14** (rất ít, xem §8) |
| Tenant | 1 (`laocai`, realm Keycloak `ioc-laocai`) |
| Migration EF Core | 100 (`20261012034313_InitialPostgres` → `20261126120000_PermissionGroupSoYTePhieu`) |

**Bản chất:** `public` là CSDL của ứng dụng **ASP.NET Core + EF Core (Npgsql)**, đa tenant (cột `tenant_id`), đăng nhập qua **Keycloak** (SSO). Có 3 nhóm lớn:

1. **Nền tảng & định danh** — người dùng, tổ chức, phiên, audit, cấu hình.
2. **Động cơ biểu mẫu báo cáo (`report_*`)** — phần lõi, chiếm gần như toàn bộ dung lượng.
3. **Dashboard điều hành IOC (`ioc_*`, `dl_*`)** + dữ liệu riêng của vài đơn vị (`khcn_*`, `ttcntt_*`).

Quy ước đặt tên: tiền tố = nhóm chức năng; `*_utc` = thời điểm UTC (`timestamp` không múi giờ), một số bảng mới dùng `timestamptz`; `deleted_at_utc` = xóa mềm; cột `kho` = "kho" dữ liệu của đơn vị (`stc`, `khcnbc`, `xatranyen`…) và **tương ứng tên schema `ioc_<kho>_bieu`** — đây là chìa khóa nối sang các schema khác.

---

## 2. Sơ đồ quan hệ cốt lõi

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
erDiagram
    platform_tenant ||--o{ AspNetUsers : tenant_id
    AspNetUsers ||--o{ AspNetUserRoles : ""
    AspNetRoles ||--o{ AspNetUserRoles : ""
    AspNetUsers ||--o{ AspNetUserLogins : "SSO Keycloak"
    AspNetUsers ||--o{ auth_session : user_id
    AspNetUsers ||--o{ user_org_unit : user_id
    org_unit ||--o{ user_org_unit : org_unit_id
    org_unit ||--o{ org_unit : parent_id
    org_position ||--o{ user_org_unit : position_id
    org_title ||--o{ user_org_unit : title_id
    report_form ||--o{ report_sheet : form_id
    report_sheet ||--o{ report_row : sheet_id
    report_row ||--o{ report_cell : row_id
    report_sheet ||--o{ report_version : sheet_id
    report_sheet ||--o{ report_cell_change : sheet_id
    report_datasource ||--o{ report_form_query : datasource_id
    report_datasource ||--o{ report_form_target : datasource_id
    report_workflow ||--o{ report_workflow_assignment : workflow_id
```

Chỉ các đường có FK thật: `AspNetUser*`, `report_form→sheet→row→cell`, `sheet→version/cell_change`, `datasource→query/target`, `workflow→assignment`. Các quan hệ còn lại (`tenant_id`, `user_id`, `org_unit_id`, `form_code`…) là **quan hệ logic do ứng dụng quản lý, không có ràng buộc DB**.

---

## 3. Nhóm A — Định danh & người dùng (ASP.NET Identity)

| Bảng | ~Dòng | Vai trò |
|---|---:|---|
| `AspNetUsers` | 833 | Tài khoản cán bộ. 824 `status=0`, 9 `status=1` (ý nghĩa enum cần xác nhận với code, nhiều khả năng 1 = vô hiệu). |
| `AspNetRoles` | 2 | Chỉ 2 vai trò hệ thống: `TenantAdmin`, `DepartmentAdmin`. Phân quyền nghiệp vụ nằm ở `ioc_permission_group` và `report_form_acl`, không nằm ở đây. |
| `AspNetUserRoles` | 2 | Gán vai trò ↔ user. |
| `AspNetUserLogins` | 195 | Liên kết đăng nhập ngoài (SSO/Keycloak). Chỉ 195/833 tài khoản có. |
| `AspNetUserClaims`, `AspNetRoleClaims`, `AspNetUserTokens` | 0 | Không dùng. |

**`AspNetUsers` — cột đáng chú ý** (ngoài cột Identity chuẩn như `UserName`, `Email`, `PasswordHash`, `SecurityStamp`…):

| Cột | Ý nghĩa |
|---|---|
| `tenant_id` | Thuộc tenant nào (→ `platform_tenant.id`, không có FK). |
| `display_name`, `title`, `gender`, `birth_date`, `avatar_url`, `cover_image_url` | Hồ sơ hiển thị. |
| `employee_id`, `external_ref` | Mã cán bộ / khóa tham chiếu hệ thống ngoài (đồng bộ danh bạ). |
| `cccd_protected`, `cccd_last4` | CCCD **mã hóa bằng ASP.NET Data Protection** (khóa trong `khoa-giai-ma.tgz`); chỉ lộ 4 số cuối. Mỗi lần xem rõ ghi audit `user.cccd.reveal`. |
| `permission_group_code` | Nhóm quyền → `ioc_permission_group.code`. |
| `must_change_password` | Bắt buộc đổi mật khẩu lần đầu. |
| `deleted_at_utc`, `deleted_by_user_id` | Xóa mềm. |
| `search_text` | Chuỗi chuẩn hóa phục vụ tìm kiếm. |

> ⚠️ `PasswordHash`, `cccd_protected` là dữ liệu nhạy cảm — **không** xuất ra ngoài khi làm DE/DQ; UAT cần chạy `post_restore_sanitize.sql`.

### Phiên đăng nhập & giám sát
| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `auth_session` | 2.855 | Phiên refresh-token: `refresh_hash`, `previous_refresh_hash` (phát hiện tái sử dụng token — audit `auth.refresh_reuse`), `expires_at_utc`, `revoked_at_utc`, `idp_sub/idp_sid`, `id_token_enc` (mã hóa), `ip_address`, `user_agent`. |
| `audit_record` | 47.700 | Nhật ký nghiệp vụ: `actor_user_id`, `action`, `target_type`, `target_id`, `result`, `detail`, `scope_store`. Xem §3.1. |
| `app_log` | 7.338 | Log ứng dụng (`level`, `source`, `message`, `exception`, `trace_id`, `properties jsonb`). |
| `access_daily` | 615 | Thống kê truy cập theo ngày: `(day, kind, key, metric) → count`. |
| `background_job_run` | 3.986 | Lịch sử chạy job nền: `job_name`, `trigger`, `started/finished`, `outcome`, `metrics jsonb`. |

### 3.1. Phân bố `audit_record.action` (top)
`ui.click` 21.935 · `ui.page` 14.116 · `auth.login` 2.719 · `data.create` 1.695 · `bieu.submit` 937 · `auth.login_denied` 916 · `bieu.approve` 911 · `bieu.edit` 824 · `auth.logout` 677 · `user.create` 603 · `data.update` 500 · `bieu.import` 425 · `user.delete` 254 · `bieu.recall` 121 …
→ ~75% là hành vi UI (`ui.*`); lọc bỏ khi phân tích nghiệp vụ. Vòng đời biểu: `bieu.edit → submit → approve | reject | recall(_request/_accept) → restore`.

---

## 4. Nhóm B — Tổ chức (`org_*`, `user_org_unit`)

| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `org_unit` | 59 | Cây đơn vị/phòng ban: `parent_id` (tự tham chiếu logic), `code`, `name`, `sort_order`, xóa mềm. |
| `org_position` | 20 | Danh mục chức vụ (`level`, `sort_order`). |
| `org_title` | 31 | Danh mục chức danh. |
| `user_org_unit` | 558 | Gán user ↔ đơn vị: `position_id`, `title_id`, `is_primary` (1 user có thể thuộc nhiều đơn vị, 1 đơn vị chính). |
| `org_unit_admin` | 0 | Quản trị viên của đơn vị (`DepartmentAdmin`); hiện trống. |

Mọi bảng đều có `tenant_id` và xóa mềm (`deleted_at_utc`) → **luôn lọc `deleted_at_utc is null`** khi truy vấn.

---

## 5. Nhóm C — Động cơ biểu mẫu báo cáo (`report_*`) — LÕI

### 5.1. Mô hình dữ liệu chính

```
report_form  (269)      mẫu biểu (định nghĩa, công thức, kỳ)
  └─ report_sheet (1.627)   1 tờ khai = 1 biểu × 1 kỳ  (UNIQUE logic: form_id + period)
       ├─ report_row (147.115)   dòng, thuộc 1 version của sheet
       │    └─ report_cell (1.436.488)  ô: (row_id, col_key) → num_value | text_value
       ├─ report_version (3.268)   snapshot nhị phân từng phiên bản
       └─ report_cell_change (124.981)  audit từng thay đổi ô
```

**`report_form`** — định nghĩa biểu
- Định danh: `code` (khóa nghiệp vụ, dùng làm `form_code` ở bảng khác), `display_code`, `name`.
- Phân loại: `dept_code/dept_name` (phòng: THQH 151 biểu, VP 23, DT 19, TCĐT 19, NS 18, GCS 17, KT 9, HCSN 9, DN 4), `group_code/group_name` (nhóm biểu, vd `THQH-04` 124 biểu).
- Kỳ: `period_type` (hiện **toàn bộ 269 biểu là `ngay`**), `base_period`, `allowed_period_types`.
- Logic: `formulas_json` (công thức/ràng buộc), `carry_json` (kế thừa số kỳ trước), `cau_hinh_json` (cấu hình cột/hiển thị), `cong_thuc_v` (phiên bản công thức).
- Trạng thái: `lock_reason/locked_at_utc/locked_by` (khóa), `ngung_at_utc` (ngừng dùng), `tu_dinh_chinh`, `hoi_khi_tong_da_duyet`, `is_free`.

**`report_sheet`** — 1 tờ khai
- `period` dạng `D2026-10-18` (D = ngày).
- Phiên bản: `current_version`, `submitted_version`, `approved_version`, `row_version` (concurrency token).
- Trạng thái `status`: `da_duyet` 1.192 · `nhap` 151 · `cho_duyet` 13 · `tra_lai` 3 · `NULL` 268 (= sheet `seed` chưa phát sinh luồng).
- Dấu vết luồng: `submitted_by/at/to`, `approved_by/at`, `returned_by/at`, `changed_by/at`, `note`.
- `source`: `api` 1.358 · `seed` 269.
- `index_order`, `index_raw_json`: thông tin thứ tự/ chỉ mục khi nhập từ hệ thống cũ (file).

**`report_row` / `report_cell`** — dữ liệu dạng **EAV theo ô**
- `report_row`: `sheet_id`, `version`, `ordinal`, `kind` (loại dòng: dữ liệu/tiêu đề/tổng…), `level` (phân cấp), `extra_json`.
- `report_cell`: `(row_id, col_key)`; giá trị số ở `num_value numeric`, chữ ở `text_value`. Đây là bảng nặng nhất (309 MB).
- ➜ Muốn có bảng phẳng phải **pivot theo `col_key`**; ánh xạ cột lấy từ `report_form.cau_hinh_json` / `report_form_phien_ban.mau_json`.

**`report_version`** — `snapshot bytea` + `snapshot_sha256`, cờ `is_live`, `in_versions_dir`, `action`, `by_user`, `ngay_so_lieu`. Dùng khôi phục/so sánh phiên bản.

**`report_cell_change`** — lịch sử thay đổi: `row_ref/row_name`, `col_key/col_label`, `old_value → new_value`, `action`, `user_name`, `version`, `at_utc`. Nguồn tốt cho Data Lineage/DQ.

### 5.2. Cấu hình biểu & vận hành

| Bảng | ~Dòng | Vai trò |
|---|---:|---|
| `report_form_phien_ban` | 18 | Phiên bản mẫu biểu theo thời gian hiệu lực (`ap_tu_ky/ap_tu_ngay` → `den_truoc_ky/den_truoc_ngay`, `mau_json`, `cong_thuc_json`). |
| `report_form_config` | 312 | Lịch sử thay đổi cấu hình biểu (`version`, `action`, `reason`, `content_json`). |
| `report_form_acl` | 782 | Phân quyền theo biểu: `quyen` = `nhap` 375 · `duyet` 357 · `xem` 50; `kho` = stc 539 · khcnbc 173 · xatranyen 70; có `cap_them`, `het_han_utc`, `ly_do`. |
| `report_han_nop` | 243 | Hạn nộp báo cáo: `chu_ky`, `thu/ngay/thang`, `gio`, `nguoi_thuc_hien`, `lanh_dao_phu_trach`, `hieu_luc_tu`. |
| `report_canh_bao_cai_dat` | 1 | Cài đặt cảnh báo trễ hạn theo kho. |
| `report_chuoi_duyet` | 3 | Chuỗi duyệt: `goc_code → keo_theo_code` (duyệt biểu gốc kéo theo biểu phụ thuộc). |
| `report_bc_flow` | 0 | Luồng báo cáo theo (kho, khoa, phòng) — chưa dùng. |
| `report_workflow`, `report_workflow_assignment` | 0 | Workflow duyệt nhiều bước (`steps_json`) — chưa dùng. |
| `report_static` | 2 | Cache JSON tĩnh (`key`, `json`). |
| `report_log` | 4.301 | Log nhập từ file nhật ký cũ (`line_hash`, `file_month`, `seq`, `raw_json`) — dấu vết migrate từ hệ thống file. |

### 5.3. Kết nối nguồn ngoài (tính năng chưa dùng — 0 dòng)
`report_datasource` (kết nối DB ngoài, `password_protected` mã hóa), `report_form_query` (SQL kéo số liệu vào biểu), `report_form_target` (ghi/xuất ngược sang bảng đích), `report_query_run`, `report_target_log` (log chạy). Có FK tới `report_datasource`.

---

## 6. Nhóm D — Dashboard điều hành (`ioc_*`, `dl_*`)

### 6.1. `ioc_*` — cổng & màn hình
| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `ioc_permission_group` | 17 | **Nhóm quyền ứng dụng**: `code`, `name`, `allow_all`, `allowed_paths/screens/edit/approve` (json), `home`, `report_store` (kho báo cáo → schema `ioc_<kho>_bieu`), `root_org_unit_id`. |
| `ioc_site` | 1 | Cổng IOC (`slug`, `enabled`, `tro_ly_bat` — bật trợ lý AI). |
| `ioc_xa` | 2 | Danh mục xã/phường (`ma_dvhc`, `route_goc`, `phan_he`). |
| `ioc_user_home_page` | 1 | Trang chủ riêng của user. |
| `ioc_site_thiet_lap` | 0 | Thiết lập ngưỡng cảnh báo giảm nghèo/BHYT/VNeID, khóa Vietmap. |
| `ioc_site_screen`, `ioc_site_don_vi`, `ioc_site_don_vi_gan` | 0 | Cấu hình màn hình/đơn vị theo site. |
| `ioc_so_lieu_trang_lien_ket`, `…_lich_su`, `ioc_so_lieu_trang_ghi_de`, `…_lich_su` | 0 | Số liệu trang & ghi đè, có lịch sử phiên bản (hiện trống). |

17 nhóm quyền: `lanh-dao-tinh`, `bi-thu`, `so-tai-chinh`, `so-nnmt`, `so-khcn`, `trung-tam-cntt`, `so-gddt`, `phuong-lao-cai`, `xa-tran-yen`, `so-tu-phap`, `cap-xa-chung`, `phong-chong-thien-tai`, `tinh-uy`, `ioc-tinh`, `vpub-tinh`, `so-y-te`, `de-an-xhcn`.

### 6.2. `dl_*` — kho chỉ tiêu (data lake nhỏ)
Mọi bảng `dl_*` có `slug`, `thuoc_tinh jsonb`, `cap_nhat_luc/boi`; `slug` phân tách theo site.

| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `dl_chi_tieu` | 68 | Danh mục chỉ tiêu: `ma`, `ten`, `don_vi_tinh`, `linh_vuc`, `nhom`, `ke_hoach`, `nguong jsonb` (ngưỡng xanh/vàng/đỏ). |
| `dl_gia_tri` | 68 | Giá trị: `(ma_chi_tieu, ma_don_vi, ky)` → `so` hoặc `chu`. |
| `dl_don_vi` | 28 | Đơn vị: `cap`, `ma_cha` (cây). |
| `dl_ban_ghi` | 2.281 | Bản ghi thực thể bất kỳ: `loai`, `ma`, `thuoc_tinh jsonb`, tọa độ `lat/lng` (dữ liệu bản đồ). |
| `dl_canh_bao` | 40 | Cảnh báo: `muc`, `linh_vuc`, `tieu_de`, `vi_tri jsonb`, `trang_thai`. |
| `dl_bo` | 18 | Metadata từng "bộ" dữ liệu: `bo`, `mock` (cờ dữ liệu giả), `nguon`, `phien_ban`. |
| `dl_phieu` | 0 | Phiếu thu thập (`du_lieu jsonb`) — trống. |

> `dl_bo.mock = true` → bộ dữ liệu giả lập. **Cần lọc khi làm DQ.**

---

## 7. Nhóm E — Nền tảng & bảng riêng đơn vị

| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `platform_tenant` | 1 | Tenant `laocai`, Keycloak realm `ioc-laocai`, `keycloak_client_id`. |
| `platform_setting` | 36 | Cấu hình key/value (`is_secret` đánh dấu bí mật — **không in giá trị**). |
| `platform_file` | 56 | Metadata tệp: `ten`, `sha256`, `duong_dan`, `chu_so_huu`, `pham_vi`, xóa mềm. Nội dung nằm ở volume `ioc-api-tep` (`tep.tgz`). |
| `platform_thong_bao` | 0 | Thông báo hệ thống. |
| `platform_module_state`, `platform_provisioning`, `provisioning_request` | 0 | Bật/tắt module, provisioning tenant. |
| `khcn_bao_cao` / `_phien_ban` / `khcn_nhat_ky` | 1 | Báo cáo KHCN dạng JSON text + phiên bản + nhật ký (sơ khai). |
| `ttcntt_bao_cao` / `_phien_ban` / `ttcntt_nhat_ky` | 1 | Tương tự cho Trung tâm CNTT. |
| `__EFMigrationsHistory` | 100 | Lịch sử migration EF Core. |

---

## 8. Nhận xét kỹ thuật cho Data Engineering

1. **Ít ràng buộc DB**: chỉ 14 FK. `tenant_id`, `user_id`, `org_unit_id`, `form_code`, `kho` đều là liên kết logic → có thể tồn tại dữ liệu mồ côi; nên có test DQ `relationships` (dbt).
2. **Hai cách định danh biểu**: `report_form.id` (uuid, dùng ở sheet) và `form_code` (varchar, dùng ở ACL/config/hạn nộp/query). Join theo `code`.
3. **`kho` ↔ schema**: `kho` / `ioc_permission_group.report_store` ánh xạ sang schema `ioc_<kho>_bieu` (vd `stc` → `ioc_stc_bieu`). Đây là cầu nối tới phần "biểu mẫu chuyên biệt" ở các schema sau.
4. **EAV**: `report_cell` là dạng dọc → cần pivot theo `col_key`; chú ý chỉ lấy `report_row.version = report_sheet.approved_version` (hoặc `current_version`) để không trộn nhiều phiên bản.
5. **Xóa mềm** (`deleted_at_utc`) ở `AspNetUsers`, `org_*`, `user_org_unit`, `platform_file`.
6. **Thời gian**: phần lớn `timestamp` không múi giờ (UTC) — chuyển `Asia/Bangkok` khi báo cáo.
7. **Thống kê planner**: nhiều bảng `reltuples = -1` → chạy `ANALYZE` trước khi dùng số ước lượng.
8. **Dữ liệu nhạy cảm**: `PasswordHash`, `cccd_protected`, `auth_session.refresh_hash/id_token_enc`, `platform_setting` (`is_secret`), `report_datasource.password_protected`.
9. **Rác backup**: 60/132 bảng là bản sao thủ công (xem §9) — loại khỏi pipeline.

---

## 9. Bảng sao lưu thủ công (60 bảng — bỏ qua khi phân tích)

Tiền tố `bk_`, `_bk_`, `_bak_` + hậu tố ngày `YYYYMMDD` + nhãn việc. Ghi lại các lần chỉnh dữ liệu trực tiếp trên production (10/2026 – 11/2026):

| Nhóm | Bảng nguồn | Ví dụ / ý nghĩa |
|---|---|---|
| Người dùng | `AspNetUsers`, `auth_session`, `AspNetUserLogins` | `_bk_aspnetusers_20261112_matkhau` (reset mật khẩu), `_20261120_doiten` (đổi tên), `_20261102_tranyen`, `_20261120_plc` (nhập danh bạ Trấn Yên / Phường Lào Cai) |
| Tổ chức | `org_unit`, `org_position`, `org_title`, `user_org_unit` | `_bk_org_unit_20261126_plc`, `_bk_user_org_unit_20261124_plc` |
| Nhóm quyền | `ioc_permission_group` | `_bk_permission_group_20261105_skhcn/cam`, `bk_ioc_permission_group_20261020_stclink` |
| Biểu mẫu | `report_form` (công thức, cấu hình) | `bk_report_form_formulas_2026….` (≈14 bản: `bat54`, `ns021`, `vp021_nhom`, `kt011`, `oda`…), `_bk_report_form_gcs03_20261113`, `_bk_report_form_ngung_20261116` |
| Hạn nộp | `report_han_nop` | 6 bản `_bk_report_han_nop_202611…`, `_bk_hannop_plc_ty_20261125` |
| Khác | `report_static`, `report_version`, `report_sheet`, `report_log` | `bk_report_static_20261022_*`, `bk_report_version_v0_20261028_nhan_cot`, `_bak_*_20261104` |

→ Có thể dùng làm **bằng chứng thay đổi dữ liệu** (before-image) nhưng không phải nguồn chuẩn.

---

## 10. Câu truy vấn hữu ích

```sql
-- Tờ khai mới nhất đã duyệt của mỗi biểu
select f.code, f.name, s.period, s.approved_version, s.approved_by, s.approved_at_utc
from report_sheet s join report_form f on f.id = s.form_id
where s.status = 'da_duyet'
order by s.approved_at_utc desc limit 50;

-- Pivot ô của 1 tờ khai (đúng phiên bản đã duyệt)
select r.ordinal, r.level, c.col_key, coalesce(c.num_value::text, c.text_value) val
from report_sheet s
join report_row  r on r.sheet_id = s.id and r.version = s.approved_version
join report_cell c on c.row_id = r.id
where s.id = '<sheet_id>' order by r.ordinal, c.col_key;

-- Người dùng đang hoạt động + đơn vị chính
select u."UserName", u.display_name, o.name unit, u.permission_group_code
from "AspNetUsers" u
left join user_org_unit uo on uo.user_id = u."Id" and uo.is_primary and uo.deleted_at_utc is null
left join org_unit o on o.id = uo.org_unit_id
where u.deleted_at_utc is null;

-- Liệt kê bảng nghiệp vụ (loại backup)
select relname from pg_class
where relnamespace = 'public'::regnamespace and relkind = 'r'
  and relname !~ '^(_?bk_|_bak_)' order by 1;
```

---

## 11. Câu hỏi còn mở (cần xác nhận với đội phát triển)
- Ý nghĩa enum `AspNetUsers.status` (0/1) và `report_row.kind`.
- Các bảng trống (`report_workflow*`, `report_form_query/target`, `ioc_so_lieu_trang_*`, `ioc_site_screen`, `dl_phieu`) là tính năng chưa bật hay dữ liệu không được xuất trong dump?
- Quy tắc nối `kho` ↔ tên schema cho các kho còn lại (`ttcntt`, `snnmt`, `syt`, `phuonglaocai`…).
- Quy ước `period` ngoài dạng `D<yyyy-mm-dd>` (tuần/tháng/quý/năm) khi có biểu không phải `ngay`.
