# Hướng dẫn Data Warehouse & Pipeline dbt (raw → silver → gold)

> Triển khai ngày 30/11/2026. Mã nguồn: `legacy/dbt_postgres/`, hạ tầng: `docker-compose.yml`, `scripts/dwh/`.
> Đọc kèm: [schema-public-chi-tiet.md](../reference/schema-public-chi-tiet.md), [schema-cac-nhom-chi-tiet.md](../reference/schema-cac-nhom-chi-tiet.md).

## 1. Kiến trúc

```
ioc-laocai-pg18 (nguồn, UAT restore, cổng 5433)
   │  role dwh_reader: CHỈ ĐỌC, cấp quyền theo bảng/cột (chặn cột nhạy cảm)
   ▼  postgres_fdw (foreign tables trong schema src_*)
ioc-dwh-pg  (Postgres 18, DB ioc_dwh, 127.0.0.1:5434, volume ioc_dwh_pg_data, mem 1 GB)
   raw ──dbt──► silver ──dbt──► gold ──► BI (role bi_reader, chỉ SELECT gold)
dbt-runner (container ioc-dbt:local, dbt-core 1.10.23 + dbt-postgres 1.10.2)
Metabase (container ioc-metabase, 127.0.0.1:3000, profile `bi`) ── đọc gold bằng bi_reader;
   metadata (dashboard, câu hỏi, user) lưu ở DB `metabase` trong dwh-postgres
```

**Vì sao Postgres (không phải Dremio/DuckDB):** dữ liệu nhỏ (~1 GB), cùng dialect với nguồn (`jsonb`, `to_jsonb`
dùng được để unpivot biểu phẳng), có RBAC thật cho BI, ~0,5 GB RAM (máy còn ~4 GB), đủ adapter và gói test dbt.

| Tầng | Số model | Vai trò |
|---|---:|---|
| raw | 104 | Bản sao vật lý, thêm `_loaded_at`, **bỏ cột nhạy cảm**. Tên: `raw_<schema nguồn>__<bảng>` |
| silver | 14 | `stg_*`: hợp nhất 6 kho (`kho`: stc, phuonglaocai, xatranyen, khcnbc, snnmt, syt), khóa `<kho>:<uuid>` |
| gold | 18 | `dim_*`, `fct_*`, `dq_*` |

## 2. Vận hành

```bash
set -a; . ./.env; set +a                         # DWH_PASSWORD, DWH_BI_PASSWORD, DWH_SRC_READER_PASSWORD
docker compose up -d dwh-postgres                # hạ tầng (không tạo lại container nguồn)
docker exec -i ioc-laocai-pg18 psql -U postgres -d ioc_laocai \
  -v pw="$DWH_SRC_READER_PASSWORD" -f - < infra/postgres/create-source-reader.sql   # 1 lần

dbt() { docker compose --profile tools run --rm -T dbt "$@"; }
dbt deps
dbt run-operation import_foreign_schemas        # mỗi khi nguồn đổi cấu trúc / thêm bảng
dbt build                                        # raw ~3 phút, silver+gold <1 phút
dbt build --select gold                          # chỉ chạy gold (+ test)
```

Kết nối BI: `localhost:5434`, DB `ioc_dwh`, user `bi_reader` (chỉ thấy schema `gold`).

**Khi restore lại dump nguồn mới:** chạy lại `import_foreign_schemas` rồi `dbt build` (raw là bản sao,
nên cần làm mới). Chưa có incremental (xem §6).

## 2b. Xem mart bằng Metabase

```bash
set -a; . ./.env; set +a
docker compose --profile bi up -d metabase          # lần đầu ~2-3 phút khởi tạo
python3 scripts/bi/provision-metabase.py            # dựng admin, kết nối DB, 6 dashboard + 2 câu hỏi tra cứu
```
- Địa chỉ: http://localhost:3000 — đăng nhập `admin@ioc-dwh.example.com`, mật khẩu = `MB_ADMIN_PASSWORD` trong `.env`.
- Collection **"IOC Lào Cai – UAT"** gồm 6 dashboard: (1) Tiến độ nhập–duyệt biểu, (2) Chất lượng dữ liệu (DQ),
  (3) Chỉ tiêu Tỉnh ủy, (4) Hoạt động hệ thống, (5) Điều hành & Đề án XHCN, (6) Tài sản công; cùng 2 câu hỏi tra cứu
  (số liệu biểu theo mã biểu + kỳ; danh sách biểu).
- Script **idempotent**: chạy lại sẽ làm mới nội dung collection (dashboard sửa tay trong collection này sẽ bị ghi đè;
  hãy nhân bản sang collection khác nếu muốn tùy biến). Định nghĩa dashboard ở `scripts/bi/metabase_dashboards.py`.
- Metabase chỉ nối DB bằng `bi_reader` (schema gold). Thêm tài khoản xem cho người dùng qua giao diện Admin.
- Ngoài ra vẫn xem được bằng DBeaver: `localhost:5434`, DB `ioc_dwh`, user `bi_reader`.

## 2c. Nguồn ngoài (CSV / Excel / DB khác)
Xem [external-sources-guide.md](../guides/external-sources-guide.md): hợp đồng dữ liệu ở biên, loader file, adapter, kiểm thử 17 kịch bản.
Hiện có bộ mẫu `data/samples/demo` (dữ liệu giả lập, kho `demo`) đang chạy xuyên suốt tới mart và dashboard.

## 3. Mart (gold)

| Model | Grain | Nội dung |
|---|---|---|
| `dim_don_vi` | đơn vị | Cây đơn vị + đường dẫn + cấp (loại xóa mềm) |
| `dim_nguoi_dung` | người dùng | Không có mật khẩu/email/SĐT/CCCD/ngày sinh; kèm đơn vị chính |
| `dim_bieu` | kho × biểu | Hợp nhất `report_form` của 6 kho; cờ `has_bang_phang` |
| `dim_ky` | kỳ | Kỳ dạng `D2026-10-18`: ngày, năm, tháng |
| `fct_trang_thai_bieu` | kho × biểu × kỳ | Tiến độ nhập/trình/duyệt, giờ từ trình đến duyệt |
| `fct_so_lieu_da_duyet` | 1 ô | Số liệu biểu phẳng đã duyệt, dạng dài, kèm nhãn cột; `ma_dong` ghép lại dòng |
| `fct_chi_tieu_tinh_uy` | chỉ tiêu × kỳ | Kế hoạch năm, giá trị đã duyệt, % đạt |
| `fct_chi_tieu_skhcn` | chỉ tiêu × kỳ | Số nhập và số đã duyệt Sở KHCN |
| `fct_nhiem_vu`, `fct_phan_anh` | nhiệm vụ / phản ánh | Cờ quá hạn, giờ xử lý |
| `fct_tien_do_de_an_xhcn` | báo cáo | `loai='nv'` nhiệm vụ, `'tc'` tiêu chí |
| `fct_tai_san_cong` | tài sản | Nguyên giá, giá trị còn lại, hao mòn (không có tên người quản lý) |
| `fct_hoat_dong_nguoi_dung` | ngày × hành động | Lọc `la_hanh_vi_giao_dien` để bỏ nhiễu `ui.*` |
| `dq_*` | – | Mart chất lượng dữ liệu, xem §4 |

## 4. Data Quality

`gold.dq_ket_qua_tong_hop` — 1 dòng / kiểm tra (`so_dong_loi`, `tong_dong`, `chay_luc`). Kết quả lần chạy đầu
(UAT 26/11/2026):

| Kiểm tra | Lỗi / Tổng | Ý nghĩa |
|---|---:|---|
| `han_nop_mo_coi` | 89 / 243 (36,6%) | Quy tắc hạn nộp có `ma_bieu` không tồn tại ở kho tương ứng |
| `acl_mo_coi` | 19 / 782 (2,4%) | Phân quyền trỏ tới biểu không tồn tại |
| `sheet_da_duyet_thieu_so_lieu` | 4 / 2101 | Tờ khai đã duyệt nhưng biểu `THQH-04-*` chưa có bảng phẳng |
| `sheet_thieu_trang_thai` | 0 / 2101 | Tờ khai tạo qua API mà không có trạng thái |

Test dbt: `unique`/`not_null` khóa, `relationships` fct→dim, `accepted_values` trạng thái, và
`tests/assert-raw-khong-chua-cot-nhay-cam.sql` (thất bại nếu bất kỳ tầng nào chứa cột nhạy cảm).

Đối soát đã kiểm: 12/12 bảng raw khớp số dòng nguồn; `fct_trang_thai_bieu` = 2.101 = tổng tờ khai 6 kho;
`fct_so_lieu_da_duyet` không nhân dòng sau join nhãn cột.

## 5. Bảo mật (quan trọng)
- `dwh_reader` ở nguồn: `default_transaction_read_only`, chỉ SELECT; **không có quyền** `platform_setting`,
  `report_datasource`, `asxh_*` (dữ liệu cá nhân công dân), `nhiem_vu_tep`, cột `PasswordHash`, `cccd_protected`,
  email/SĐT, `refresh_hash`, `id_token_enc`, `report_version.snapshot`.
- Lớp 2: `select_except` ở raw + test chặn cột nhạy cảm. Thêm cột loại trừ ở `scripts/tools/generate-dbt-raw-layer.py`
  **và** `infra/postgres/create-source-reader.sql` (hai nơi, cần khớp).
- `.env` đã gitignore, mật khẩu sinh bằng `openssl rand -hex 16`. Không đặt `POSTGRES_*` trong `.env`
  (sẽ làm container nguồn bị tạo lại).
- Cổng DWH chỉ bind `127.0.0.1`. Cổng nguồn 5433 hiện vẫn mở mọi interface (do compose gốc) — nên thu hẹp.

## 6. Hạn chế đã biết / việc tiếp theo
1. **Chưa incremental:** raw làm mới toàn bộ (~3 phút). Ứng viên: `report_cell_change`, `audit_record` (theo `*_utc`).
2. **Biểu phẳng dạng dài:** `fct_so_lieu_da_duyet` ~1,27 triệu dòng; có thể thêm mart pivot theo từng biểu quan trọng.
3. **`fct_nop_dung_han` chưa làm:** cần diễn giải đúng `report_han_nop` (chu kỳ, thứ/ngày/tháng, giờ) — cần xác nhận
   quy tắc nghiệp vụ với đội phát triển.
4. **Chưa có `dbt source freshness`** và cảnh báo (Slack/email); chưa có orchestrator (đang chạy tay).
5. **Silver còn thiếu:** `report_row`, `report_cell`, `report_cell_change`, `report_version`, `ioc_permission_group`, `tinh_uy.*`
   (ngoài `fact_data_model`), `skhcn.ke_hoach`.
6. **dbt 1.10.23 đã hết hỗ trợ vá lỗi** (cảnh báo khi chạy). Nâng lên 1.11+ khi adapter ổn định.
7. Bảng gộp (vd `thqh_04`, 122 đơn vị/kỳ) có `thu_tu_dong = 0` cho mọi dòng → dùng `ma_dong` (hash dòng) để phân biệt.

## 7. Câu hỏi còn mở
- Quy trình làm phẳng `report_*` → `ioc_*_bieu` chạy khi nào? (ảnh hưởng độ tươi của `fct_so_lieu_da_duyet`).
- 89 quy tắc hạn nộp "mồ côi" là rác cần dọn hay mã biểu đã đổi tên?
- 4 biểu `THQH-04-*` đã duyệt nhưng chưa có bảng phẳng: lỗi làm phẳng hay biểu không thuộc diện BI?
