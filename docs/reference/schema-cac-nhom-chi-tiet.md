# Các nhóm schema ngoài `public` — Tài liệu chi tiết (DB `ioc_laocai`)

> Nguồn: truy vấn trực tiếp container `ioc-laocai-pg18` (PostgreSQL 18, cổng 5433) ngày 30/11/2026, kèm `COMMENT ON` của chính CSDL.
> Đọc trước: [schema-public-chi-tiet.md](schema-public-chi-tiet.md). Tổng quan 18 schema: [database_architecture.md](database_architecture.md).
> Số dòng là ước lượng `pg_class.reltuples`; bảng chưa `ANALYZE` hiển thị `0` hoặc `-1`.

---

## 1. Bản đồ 17 schema — chia thành 5 nhóm

| Nhóm | Schema | Bản chất |
|---|---|---|
| **N1. Động cơ báo cáo theo kho** (bản sao cấu trúc `public.report_*`) | `phuonglaocai`, `xatranyen`, `khcnbc`, `snnmt`, `syt` | Dữ liệu **làm việc** (nhập → trình → duyệt) của từng đơn vị |
| **N2. Kho biểu phẳng đã duyệt (cho BI)** | `ioc_stc_bieu`, `ioc_phuonglaocai_bieu`, `ioc_xatranyen_bieu`, `ioc_khcnbc_bieu`, `ioc_snnmt_bieu`, `ioc_ttcntt_bieu`, `ioc_syt_bieu` | Mỗi biểu = 1 bảng phẳng, **chỉ số đã duyệt**, BI chỉ đọc |
| **N3. Bộ chỉ tiêu có hệ thống riêng** | `tinh_uy`, `skhcn` | Mô hình "chỉ tiêu × kỳ" thay vì "biểu × ô" |
| **N4. Ứng dụng chuyên đề** | `ioc_dean_xhcn`, `ioc_dieu_hanh`, `bao_cao_tm` | Đề án XHCN, điều hành nhiệm vụ/phản ánh, báo cáo thuyết minh |
| *(tham chiếu)* **N0. Lõi** | `public` | Xem tài liệu riêng |

### 1.1. Số liệu tổng hợp

| Schema | Nhóm | Bảng | Dung lượng | ~Dòng | FK |
|---|---|---:|---:|---:|---:|
| `ioc_stc_bieu` | N2 | 159 (+1 view, 3 hàm) | **259 MB** | ~893K | 0 |
| `ioc_phuonglaocai_bieu` | N2 | 236 | 8,9 MB | ~8,7K | 0 |
| `ioc_xatranyen_bieu` | N2 | 95 | 3,7 MB | ~3,6K | 0 |
| `ioc_khcnbc_bieu` | N2 | 88 | 3,2 MB | ~1,5K | 0 |
| `ioc_snnmt_bieu` | N2 | 41 (+1 view, 1 hàm) | 1,8 MB | ~1,8K | 0 |
| `ioc_ttcntt_bieu` | N2 | 32 | 0,9 MB | ~0,6K | 0 |
| `ioc_syt_bieu` | N2 | 5 | 160 KB | ~100 | 0 |
| `phuonglaocai` | N1 | 12 | 11 MB | ~56K | 5 |
| `xatranyen` | N1 | 9 | 5,4 MB | ~23K | 5 |
| `khcnbc` | N1 | 8 | 2,0 MB | ~5,5K | 5 |
| `snnmt` | N1 | 8 | 1,5 MB | ~6K | 5 |
| `syt` | N1 | 8 | 0,5 MB | ~0,7K | 5 |
| `tinh_uy` | N3 | 31 | 13 MB | ~20K | **40** |
| `skhcn` | N3 | 14 | 1,3 MB | ~1,9K | 8 |
| `ioc_dean_xhcn` | N4 | 16 | 1,2 MB | ~1,3K | 0 |
| `ioc_dieu_hanh` | N4 | 8 | 0,9 MB | ~1,1K | 1 |
| `bao_cao_tm` | N4 | 6 | 144 KB | 0 | 5 |

---

## 2. Luồng dữ liệu tổng thể (điểm mấu chốt)

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  subgraph NHAP["Nhập liệu & duyệt (ứng dụng)"]
    P["public.report_*  (kho Sở Tài chính 'stc')"]
    N1["phuonglaocai / xatranyen / khcnbc / snnmt / syt .report_*"]
  end
  subgraph BI["Kho biểu phẳng, chỉ số ĐÃ DUYỆT"]
    S["ioc_stc_bieu"]
    N2["ioc_phuonglaocai_bieu / ioc_xatranyen_bieu / ioc_khcnbc_bieu / ioc_snnmt_bieu / ioc_ttcntt_bieu / ioc_syt_bieu"]
  end
  P -- "duyệt → làm phẳng" --> S
  N1 -- "duyệt → làm phẳng" --> N2
  S -- "view stc_bang_json" --> J["JSON cho màn hình / BI"]
  TU["tinh_uy.tu_lien_ket_stc"] -. "lấy số đã duyệt 1 ô" .-> S
  PF["public.platform_file"] -. "tệp đính kèm (tep_id)" .-> TU
```

**Quy tắc ánh xạ (đã xác nhận qua dữ liệu & comment):**
- Kho Sở Tài chính (`stc`) **không có schema riêng**: engine nằm ở `public.report_*` (269 biểu, 148 biểu có bảng phẳng ở `ioc_stc_bieu`).
- Kho khác: `<kho>` (engine, N1) → `ioc_<kho>_bieu` (phẳng, N2). Riêng `ttcntt` chỉ có phía phẳng `ioc_ttcntt_bieu` (bảng engine của TT CNTT là `public.ttcntt_*`).
- `ioc_permission_group.report_store` và cột `kho` ở `public.report_form_acl` trỏ tới kho nào dùng schema nào.

**Phương pháp học nhanh:** với mỗi kho, đọc theo thứ tự `ioc_<kho>_bieu._bieu` (danh mục biểu) → `_cot` (nhãn cột) → bảng phẳng cụ thể → đối chiếu với `<kho>.report_form`.

---

## 3. Nhóm N2 — Kho biểu phẳng "đã duyệt" (`ioc_*_bieu`)

Comment gốc: *"mỗi biểu một bảng số ĐÃ DUYỆT (cho BI)"*. Đây là **schema nên dùng đầu tiên** cho phân tích, vì đã làm phẳng sẵn.

### 3.1. Cấu trúc chung (mọi schema `ioc_*_bieu`)

| Bảng | Vai trò | Cột |
|---|---|---|
| `_bieu` | Danh mục biểu | `bang` (tên bảng), `ma_bieu`, `ten`, `phong`, `loai_ky`, `ky_goc`, `loai_ky_cho_phep` |
| `_cot` | Danh mục cột | `bang`, `cot` (tên cột phẳng), `key_goc` (key ở `report_cell.col_key`), `nhan` (nhãn header), `kieu`, `thu_tu` |
| `_don_vi` *(chỉ stc)* | Biểu gộp nhiều đơn vị | `bang`, `don_vi`, `ma_bieu`, `ten` |
| `<mã biểu>` | **Bảng phẳng của 1 biểu** | xem dưới |

**Quy ước đặt tên:** mã biểu `VP-01-3` → bảng `vp_01_3` (chữ thường, `-`→`_`).

**Cột cố định của mọi bảng phẳng** (tiền tố hệ thống): `ky` (kỳ, vd `D2026-10-18`), `thu_tu_dong`, `loai_dong`, `cap` (cấp phân cấp dòng), `phien_ban`, `duyet_boi`, `duyet_luc`, `ngay_nhap_lieu`, `ngay_so_lieu`; sau đó là **cột nghiệp vụ** — tên sinh từ header nhiều tầng nối bằng `__`, vd:
`tong_so_co_so_nha_dat_do__nha_dat_m2__dien_tich_dat`. Tên dài bị cắt và gắn hậu tố hash (`…_9abd00`) → **luôn tra `_cot` để lấy nhãn gốc**, đừng đoán từ tên cột.

Kiểu cột: số → `numeric`, chữ → `text`; một số cột nhập tay có thể là `text` dù là số (vd `…gia_tri_nha_dong__theo_so_sach`) → cẩn thận khi `SUM`.

> Dữ liệu chỉ gồm phiên bản **đã duyệt** (`duyet_luc`, `duyet_boi`): không thấy bản nháp.

### 3.2. `ioc_stc_bieu` — Sở Tài chính (lớn nhất, 259 MB)

**148 biểu phẳng** (khớp `_bieu`) + 3 bảng `cd_*` + **5 bảng tài sản công** (`tsc_*` + `tsc_nap_log`) + 3 bảng metadata (`_bieu`, `_cot`, `_don_vi`) = 159 bảng. Phân bố biểu theo tiền tố phòng (mã trong `_bieu.phong`):

| Tiền tố | Số bảng | Phòng / mảng |
|---|---:|---|
| `thqh_` | 30 | Tổng hợp – Quy hoạch |
| `vp_` | 23 | Văn phòng Sở |
| `dt_` | 19 | Đấu thầu, thẩm định, giám sát đầu tư |
| `tc_` | 19 | Tài chính đầu tư (`tc_t_01_2`…`tc_t_06_3`: ~30K dòng) |
| `ns_` | 18 | Ngân sách (vd `ns_01_2`: dự toán TW/tỉnh giao, kịch bản, lũy kế, so sánh cùng kỳ) |
| `gcs_` | 17 | Giá & Công sản (`gcs_02_3`: nhà đất; ~31K dòng) |
| `hcsn_` / `kt_` / `dn_` | 9 / 9 / 4 | HCSN / Kinh tế / Doanh nghiệp |
| `cd_` | 3 | Hạ tầng giao thông (`cd_cau`, `cd_doan_tuyen`, `cd_tuyen_duong`) — **không thuộc `_bieu`**, xem §3.4 |

**Kho Tài sản công `tsc_*`** — dữ liệu từ Kho dữ liệu số Lào Cai (*mã `DPS_1_API_BTC_TAISANCONG_A3D7`*), **không đi qua luồng biểu**; nạp theo lô, log ở `tsc_nap_log`:

| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `tsc_tai_san` | 111.900 | Tài sản (`ma_tai_san`; nhóm cột `thong_tin_chung_*`, `gia_tri_*` nguyên giá/còn lại/hao mòn/khấu hao, `dat_nha_cong_trinh_*`…) |
| `tsc_bien_dong` | 231.559 | Biến động tài sản (`ngay_bien_dong`, `loai_bien_dong`, `so_chung_tu`, `gia_tri`) |
| `tsc_kiem_ke` | 217.470 | Kiểm kê (`ky_kiem_ke`, số lượng sổ sách / thực tế, chênh lệch, kết luận) |
| `tsc_hao_mon_khau_hao` | 205.446 | Hao mòn/khấu hao theo năm-tháng |
| `tsc_nap_log` | 19 | Lịch sử mỗi lần nạp (bảng, thời gian, số dòng, `xong`) |

Bốn bảng con nối `tsc_tai_san` bằng `parent_ma_tai_san` (**không có FK**). `_id` là khóa nạp, `nap_luc` là thời điểm nạp. Đây là ~85% dung lượng của schema và ~90% số dòng.

**Đối tượng lập trình:**
- Hàm `so_vn(x, d)` (2 overload `double precision`/`numeric`): định dạng số kiểu Việt Nam.
- Hàm `stc_bang_json_nguon()` → `(ma, ky, ngay_so_lieu, duyet_luc, cot, du_lieu)`: `UNION ALL` hàng trăm bảng phẳng, mỗi biểu×kỳ gom thành 1 dòng JSON (`cot` = mảng tên cột, `du_lieu` = mảng object với `_o`, `_loai`, `_cap` + cột). View **`stc_bang_json`** bọc hàm này.
- Tương tự `ioc_snnmt_bieu.snnmt_bang_json_nguon()` + view `snnmt_bang_json`.
> ⚠️ Hàm được **sinh tự động** và cứng danh sách bảng; thêm biểu mới phải sinh lại hàm. Truy vấn view đọc toàn bộ bảng → chậm.

### 3.3. Các kho còn lại

| Schema | Bảng biểu | Đơn vị | Ghi chú |
|---|---:|---|---|
| `ioc_phuonglaocai_bieu` | 231 | UBND phường Lào Cai | Nhiều biểu nhất; có `_bk_ty_20261125` ở phía engine (sửa tay) |
| `ioc_xatranyen_bieu` | 87 | UBND xã Trấn Yên | Phản ánh hiện trường… backend trang `/xa-tran-yen` |
| `ioc_khcnbc_bieu` | 86 | Sở KH&CN (báo cáo) | |
| `ioc_snnmt_bieu` | 39 | Sở NN&MT | Có view JSON |
| `ioc_ttcntt_bieu` | 30 | Trung tâm CNTT | `_cot` chỉ có `cột → nhãn` (đơn giản hơn) |
| `ioc_syt_bieu` | 3 (`yt_01..03`) | Sở Y tế | Quy mô nhỏ nhất; chưa có comment schema |

(Số biểu = số dòng ở `_bieu`. Tổng bảng của schema lớn hơn vì còn `_bieu`, `_cot` và các bảng **ngoài danh mục biểu** ở §3.4.)

### 3.4. Bảng nằm ngoài danh mục `_bieu` (đã đối chiếu `_bieu` với bảng thực tế)

Kiểm tra: mọi dòng của `_bieu` đều có bảng tương ứng (0 thiếu); chiều ngược lại có các bảng sau **không phải biểu**:

| Schema | Bảng | ~Dòng | Nội dung |
|---|---|---:|---|
| `ioc_stc_bieu` | `cd_cau`, `cd_doan_tuyen`, `cd_tuyen_duong` | 183 / 222 / 49 | Dữ liệu hạ tầng giao thông đường bộ, nạp cùng đợt với `tsc_*` (log `tsc_nap_log`, 29/10/2026) |
| `ioc_phuonglaocai_bieu`, `ioc_xatranyen_bieu` | `phan_anh_hien_truong` | 18 / 32 | Phản ánh hiện trường từ **Công dân số**; không lưu họ tên, SĐT người gửi; quá hạn tính lúc hỏi |
| nt. | `phan_anh_da_xoa` | 1 / – | "Bia mộ" phản ánh nguồn đã rút/xóa (chỉ khóa + phiên bản) để gói cũ đến muộn không làm phản ánh sống lại |
| nt. | `dong_bo_log` | 22 / 394 | Nhật ký **mỗi lời gọi đồng bộ phản ánh** từ `congdanso` (`thao_tac=ghi`, `ket_qua=tao_moi/cap_nhat`, `dia_chi_ip`; không lưu nội dung gói) |
| `ioc_xatranyen_bieu` | `canh_bao_quy_tac`, `canh_bao_mo` | 0 / 0 | Quy tắc cảnh báo (biểu thức trên số đã duyệt) và cảnh báo đang mở — Epic 28 |
| `ioc_xatranyen_bieu` | `nguon_ngoai_so` | 0 | Số đo ngoài (mưa, mực nước, cháy rừng) đẩy vào qua cổng tích hợp — Epic 31 |

> Các bảng này cho thấy N2 **không chỉ là "biểu đã duyệt"**: xã/phường còn nhận dữ liệu đẩy vào từ hệ ngoài (Công dân số, cảm biến). `dong_bo_log` là log đồng bộ **phản ánh**, không phải log làm phẳng biểu.

---

## 4. Nhóm N1 — Engine báo cáo theo kho

Áp dụng cho `phuonglaocai`, `xatranyen`, `khcnbc`, `snnmt`, `syt`. Comment gốc: *"report_* cùng cấu trúc với STC ở public"*. Mỗi schema có **cùng 8 bảng** như `public.report_*`:

| Bảng | Giống `public` | Ghi chú |
|---|---|---|
| `report_form` | ✔ | Định nghĩa biểu của kho |
| `report_sheet` | ✔ | Biểu × kỳ — trạng thái nhập/trình/duyệt |
| `report_row`, `report_cell` | ✔ | EAV theo ô (xem [schema-public §5](schema-public-chi-tiet.md)) |
| `report_cell_change` | ✔ | Audit từng thay đổi ô |
| `report_version` | ✔ | Snapshot phiên bản |
| `report_log` | ✔ | Log nhập từ nhật ký cũ |
| `report_static` | ✔ | Cache JSON tĩnh |

FK (5/schema): `row→sheet`, `cell→row`, `sheet→form`, `version→sheet`, `cell_change→sheet` — đúng như public.

| Schema | `report_form` | `report_sheet` | `report_cell` | `report_cell_change` | Ghi chú |
|---|---:|---:|---:|---:|---|
| `phuonglaocai` | 231 | 255 | 43.115 | 5.457 | Lớn nhất; có 4 bảng `_bk_*` (static 24–26/11, `_bk_ty_20261125`) |
| `xatranyen` | 87 | 91 | 20.233 | 206 | `_bk_report_static_20261126` |
| `khcnbc` | 86 | 86 | 4.546 | 8 | |
| `snnmt` | 39 | 39 | 4.422 | 0 | |
| `syt` | 3 | 3 | 602 | 0 | |

**Khác biệt với `public`:** không có `report_form_acl`, `report_han_nop`, `report_form_config`, `report_form_phien_ban`… — **quyền, hạn nộp, cấu hình của mọi kho đều tập trung ở `public`** (cột `kho` phân biệt). Schema kho chỉ chứa dữ liệu làm việc.

**Cách nối sang N2:** `<kho>.report_form.code` (vd `VP-01-3`) ↔ `ioc_<kho>_bieu._bieu.ma_bieu`; `report_cell.col_key` ↔ `_cot.key_goc`; chỉ phiên bản `approved_version` của sheet mới có mặt ở N2.

---

## 5. Nhóm N3 — Bộ chỉ tiêu riêng

### 5.1. `tinh_uy` — Bộ chỉ tiêu Tỉnh ủy (31 bảng, 40 FK — schema có ràng buộc chặt nhất)

Khác `report_*`: dữ liệu theo mô hình **chỉ tiêu × kỳ × đơn vị** (không phải lưới ô). Thiết kế kiểu quan hệ chuẩn, nhiều FK nội bộ, không tham chiếu `public`.

| Cụm | Bảng (~dòng) | Vai trò |
|---|---|---|
| **Danh mục** | `tu_nhom` (35) khối A–E → lĩnh vực; `tu_chi_tieu` (442, cha-con theo STT); `tu_chi_tieu_loai_ky` (1.465) loại kỳ được báo; `don_vi` (40) khối → cơ quan chủ trì → phòng; `tu_ky` (38) | Mã kỳ: `T2026-10` (tháng), `Q2026-3` (quý), `L2026-06/09` (lũy kế từ 1/1), `N2026` (năm) |
| **Giao & kế hoạch** | `tu_giao_chi_tieu` (442) chủ trì (đúng 1 đơn vị hiệu lực)/phối hợp; `tu_ke_hoach` (291) mỗi lần giao/điều chỉnh 1 dòng, `hieu_luc_tu_utc` mới nhất là hiện hành; `tu_ke_hoach_dieu_chinh`, `tu_phan_cong_lich_su` | Dòng `*_lich_su` **chỉ thêm** (append-only) |
| **Số liệu** | `tu_bao_cao` (49) báo cáo 1 đơn vị × 1 kỳ; `tu_so_lieu` (278) ô chỉ tiêu: **NHÁP** (`gia_tri_so/chu`) và **ĐÃ DUYỆT** (`*_duyet`, `chi_so_phu`); `tu_so_lieu_lich_su`; `tu_bao_cao_nhat_ky` | Màn Tỉnh ủy **chỉ đọc số đã duyệt** |
| **Văn bản chỉ đạo** | `tu_van_ban` (21), `tu_van_ban_chi_tieu` (480) | Nghị quyết/kế hoạch/đề án/Biểu 01 gắn chỉ tiêu và mục tiêu |
| **Báo cáo tổng hợp (Epic 22–23)** | `tu_mau_bao_cao` (2, HTML có thẻ `@CT_x`, `@LV_x`, `@BCT`, `@KY`), `tu_bao_cao_th` (+`_phien_ban`), `tu_de_cuong_muc` (cây), `tu_de_cuong_giao`, `tu_bai_nop` (+`_tep`, `_y_kien`) | Soạn thảo HTML theo đề cương, đơn vị nộp bài, tiếp nhận / yêu cầu bổ sung |
| **Vận hành** | `tu_don_doc`, `tu_thong_bao`(+`_nguoi_nhan`), `tu_cai_dat`, `tu_chi_tieu_chu_yeu`, `tu_minh_chung` | Đôn đốc, thông báo, cài đặt JSON, minh chứng (tệp ở `public.platform_file`) |
| **Liên kết STC** | `tu_lien_ket_stc` (9) | **Cầu nối `tinh_uy` ↔ `ioc_stc_bieu`**: chỉ tiêu lấy số đã duyệt của 1 ô biểu STC (mã biểu, khóa dòng `tong`/`goc:n`/`stt:x`, khóa cột, hệ số, loại kỳ) |
| **Xuất kho** | **`fact_data_model`** (16.796; 11 MB) | Bảng **độc lập, không FK**, phẳng hóa toàn bộ để "đẩy lên Kho": mỗi dòng = 1 chỉ tiêu × 1 kỳ, gồm `chi_tieu`, `dvt`, `ke_hoach_nam`, `gia_tri`, `chu_tri`, `linh_vuc`, `khoi`, `don_vi_cha`, `ky_ma`, `loai_ky`, `nam`, `nguoi_duyet`, `duyet_luc` + các khóa `*_id`/`*_ma`. Giá trị **chỉ từ số đã duyệt của đơn vị chủ trì** |

> ➜ Cho Data Engineering: `fact_data_model` là **nguồn sẵn sàng nhất** của toàn DB (đã star-schema hóa, có mã & khóa). Nên dùng làm fact cho dbt.

### 5.2. `skhcn` — Bộ chỉ tiêu Sở KH&CN (14 bảng, 8 FK)

Cùng triết lý "chỉ tiêu × kỳ", nhỏ hơn `tinh_uy`:

| Bảng | ~Dòng | Vai trò |
|---|---:|---|
| `chi_tieu` | 283 | Danh mục chỉ tiêu (chuẩn từ tệp `pcnvskhcn.xlsx`; xóa mềm khi tệp bỏ) |
| `nhom` | 38 | Nhóm chỉ tiêu; khối `CTCY/CDS/BCVT/KHCN/VP` |
| `phan_cong` | 568 | Người nhập/người duyệt từng chỉ tiêu, có hiệu lực (đổi người = đóng dòng cũ + thêm dòng mới) |
| `so_lieu` | 19 | Ô chỉ tiêu × kỳ: nháp (`gia_tri_*`) và đã duyệt (`*_duyet`, chỉ ghi khi duyệt) |
| `so_lieu_lich_su` | 36 | Lịch sử ô (chỉ thêm) |
| `ke_hoach` / `ke_hoach_lich_su` | 224 / 546 | Kế hoạch năm-quý: nháp & đã duyệt, trình/duyệt |
| `minh_chung` | 54 | Minh chứng đính kèm (tệp ở `platform_file`) |
| `thong_bao`, `thong_bao_nguoi_nhan` | 78 / 78 | Thông báo trong ứng dụng |
| `han_nop`, `ky_khoa`, `bieu`, `giam_sat_cai_dat` | 0 | Hạn nộp, khóa kỳ, biểu năm KTS-01, cài đặt màn giám sát (beta, mặc định tắt) — chưa có dữ liệu |

---

## 6. Nhóm N4 — Ứng dụng chuyên đề

### 6.1. `ioc_dean_xhcn` — Đề án xã, phường XHCN (Epic 33)
Comment: *"dữ liệu nghiệp vụ của ứng dụng, **KHÔNG cho BI**"*. Hai khối bảng:

| Khối | Bảng (~dòng) | Nội dung |
|---|---|---|
| **`xh_*`** — mô hình chính | `xh_tieu_chi` (60, Phụ lục 01), `xh_nhiem_vu` (100, Phụ lục 02), `xh_co_quan` (11: địa bàn **LC/TY**, cơ quan tỉnh, BCĐ), `xh_ky` (4, tháng/quý/năm + hạn nhập), `xh_ke_hoach` (374, % lũy kế tiêu chí × địa bàn), `xh_ke_hoach_lich_su` (120), `xh_bao_cao` (381, báo cáo hiện hành của tiêu chí/nhiệm vụ trong kỳ), `xh_bao_cao_lich_su` (1), `xh_moc` (219), `xh_tai_khoan` (9), `xh_don_doc` (0) | Báo cáo theo **phần** = địa bàn (tiêu chí) hoặc `LC \| TY \| TINH` (nhiệm vụ) |
| **`de_an_*`** — màn lãnh đạo | `de_an_bao_cao`, `de_an_moc`, `de_an_y_kien`, `de_an_nhat_ky`, `de_an_phan_quyen` (đều 0 dòng) | Báo cáo mới nhất, ý kiến chỉ đạo, nhật ký, phân quyền; **danh mục nhiệm vụ nằm ở file nhúng `de-an-xhcn.json`**, không ở DB |

Hai khối đồng tồn tại; phần `de_an_*` hiện trống → dữ liệu thật đang ở `xh_*`.

### 6.2. `ioc_dieu_hanh` — Điều hành dùng chung (mọi cơ quan, lọc `ma_co_quan`)
| Bảng | ~Dòng | Nội dung |
|---|---:|---|
| `nhiem_vu` | 250 | Nhiệm vụ được giao (API **IOC-01**, từ C-Gov); quá hạn/sắp đến hạn **tính lúc hỏi, không lưu** |
| `phan_anh` | 718 | Phản ánh hiện trường (API **IOC-02**, Công dân số); **không lưu họ tên, SĐT, vị trí người gửi** (BR-08) |
| `danh_muc` | 137 | Tổ dân phố (+ khu vực), lĩnh vực phản ánh, trạng thái nhiệm vụ |
| `asxh_cau_hinh` / `asxh_dong` / `asxh_tep` | 1 / 0 / 0 | **An sinh xã hội** (`asxh_dong` = **dữ liệu cá nhân công dân**, JSON nguyên bản kèm thôn/tổ) — hiện không có dữ liệu trong dump |
| `cap_xa_thiet_lap` | 0 | Thiết lập màn Quản lý nhiệm vụ cấp xã (thay `nv-cau-hinh.json`) |
| `nhiem_vu_tep` | 0 | Tệp sản phẩm đính kèm (nội dung lưu **trong DB**, ≤ 15 MB/tệp) |

### 6.3. `bao_cao_tm` — Báo cáo thuyết minh dùng chung các Sở
6 bảng, **đều trống**, 5 FK: `bctm_mau` (mẫu HTML có thẻ `CT_<khóa>.<trường>`, xóa mềm), `bctm_bao_cao` (luồng `soan → cho_duyet → da_ban_hanh`, tệp Word khi ban hành), `bctm_phien_ban`, `bctm_muc` (đề cương theo chỉ tiêu), `bctm_muc_tep` (tệp ở `platform_file`), `bctm_cai_dat` (công tắc theo Sở, từ 26/11/2026). Tính năng mới, chưa phát sinh dữ liệu.

---

## 7. Điểm khác biệt về mô hình giữa các nhóm

| Tiêu chí | `public.report_*` & N1 | N2 `ioc_*_bieu` | N3 `tinh_uy`, `skhcn` | N4 |
|---|---|---|---|---|
| Mô hình | EAV theo ô (dọc) | **Phẳng, 1 biểu = 1 bảng** (rộng) | Chỉ tiêu × kỳ × đơn vị (chuẩn hóa) | Quan hệ nghiệp vụ |
| Trạng thái | Nháp + duyệt, nhiều phiên bản | **Chỉ đã duyệt** | Nháp & duyệt song song trong 1 dòng (`gia_tri_*` / `*_duyet`) | Tùy bảng |
| Ràng buộc FK | 5 | **0** | **40 / 8** | 0–5 |
| Lịch sử | `report_version`, `cell_change` | Không | Bảng `*_lich_su` append-only | Có ở `xh_*_lich_su` |
| Phù hợp BI | Cần pivot | **Có (đọc trực tiếp)** | `fact_data_model` có | Không (`ioc_dean_xhcn` ghi rõ) |

---

## 8. Rủi ro / lưu ý cho Data Engineering

1. **Hai nguồn sự thật cho cùng một số liệu**: N1/`public` (engine) và N2 (phẳng). Số ở N2 là *snapshot đã duyệt* — có thể **trễ** so với engine nếu quy trình làm phẳng chưa chạy. Cần kiểm tra cơ chế đồng bộ (chưa thấy trigger/job trong DB: 0 trigger, chỉ có hàm xuất JSON).
2. **Tên cột phẳng sinh tự động và bị cắt + hash** → luôn join `_cot` để lấy `nhan`/`key_goc`; không hard-code tên cột trong dbt.
3. **Số lưu dạng `text`** ở một số cột nhập tay → ép kiểu có kiểm soát (`NULLIF(regexp_replace(...),'')::numeric`).
4. **Dữ liệu cá nhân**: `ioc_dieu_hanh.asxh_dong/asxh_tep` (công dân), `phan_anh` (đã bỏ định danh). Hiện rỗng trong dump nhưng pipeline **phải loại trừ** khi có dữ liệu.
5. **Tệp lưu trong DB**: `ioc_dieu_hanh.nhiem_vu_tep` (≤ 15 MB/tệp) → phình dung lượng khi dùng thật.
6. **Bảng rỗng ≠ tính năng hỏng**: `bao_cao_tm`, `de_an_*`, phần lớn `ioc_dieu_hanh` là tính năng mới/chưa có dữ liệu trong bản dump UAT.
7. **Bảng `_bk_*`** trong `phuonglaocai`, `xatranyen` là bản sao thủ công — loại khỏi pipeline (như ở `public`).
8. **Hiệu năng**: `tsc_*` (~770K dòng) chưa rõ có index theo `parent_ma_tai_san`; kiểm tra trước khi join.
9. **Cross-schema join**: dùng `kho`/mã biểu/`form_code`; không có FK nào vượt ranh giới schema → test DQ `relationships` bằng dbt.

---

## 9. Câu truy vấn hữu ích

```sql
-- Danh sách biểu của một kho phẳng (ví dụ Sở Tài chính)
select bang, ma_bieu, ten, phong, loai_ky from ioc_stc_bieu._bieu order by ma_bieu;

-- Nhãn cột của một biểu (để biết cột phẳng nghĩa là gì)
select thu_tu, cot, key_goc, nhan, kieu from ioc_stc_bieu._cot where bang = 'ns_01_2' order by thu_tu;

-- Số đã duyệt mới nhất theo kỳ của một biểu
select ky, count(*) dong, max(duyet_luc) duyet_luc, max(ngay_so_lieu) ngay_so_lieu
from ioc_stc_bieu.ns_01_2 group by ky order by ky desc;

-- Đếm biểu phẳng ở mỗi schema ioc_*_bieu
select n.nspname, count(*) filter (where c.relname !~ '^_') bieu
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where c.relkind = 'r' and n.nspname like 'ioc\_%\_bieu' group by 1 order by 2 desc;

-- Chỉ tiêu Tỉnh ủy đã duyệt (fact đã làm phẳng)
select ky_ma, khoi, linh_vuc, stt, chi_tieu, dvt, ke_hoach_nam, gia_tri, chu_tri, duyet_luc
from tinh_uy.fact_data_model order by ky_ma desc, stt limit 100;

-- Engine kho: biểu đã duyệt theo trạng thái (đổi schema phuonglaocai / xatranyen / ...)
select f.code, f.name, s.period, s.status, s.approved_version
from phuonglaocai.report_sheet s join phuonglaocai.report_form f on f.id = s.form_id
order by s.updated_at_utc desc limit 50;
```

---

## 10. Câu hỏi còn mở (cần xác nhận với đội phát triển)
- Cơ chế **làm phẳng** từ `report_*` sang `ioc_*_bieu`: job nền (`public.background_job_run`?), thao tác thủ công hay script ngoài? Chạy lúc nào, có xóa-nạp lại không? (DB không có trigger; `dong_bo_log` chỉ ghi log đồng bộ phản ánh, không phải làm phẳng biểu.)
- Bảng phẳng của `ioc_stc_bieu` (148) ít hơn số biểu ở `public.report_form` (269): 121 biểu còn lại chưa có dữ liệu đã duyệt hay bị loại?
- Nguồn nạp `tsc_*` (Kho dữ liệu số Lào Cai) chạy định kỳ ra sao; `tsc_nap_log` cho thấy lần nạp cuối 29/10/2026.
- `ioc_syt_bieu` và `public.report_*` cho `syt`: quan hệ với `syt.*` (3 biểu) ra sao, vì Sở Y tế còn có nhóm quyền `so-y-te`.
- Vì sao `de_an_*` trống trong khi `xh_*` có dữ liệu (ứng dụng đã chuyển sang mô hình nào)?
- Các schema nhỏ `ttcntt` (không có engine riêng, chỉ có `public.ttcntt_*` và `ioc_ttcntt_bieu`) — xác nhận thiết kế.

*Các suy luận (ánh xạ kho↔schema cho `stc`/`ttcntt`, "N2 là snapshot đã duyệt có thể trễ") dựa trên comment và dữ liệu, chưa đối chiếu với mã nguồn ứng dụng.*
