# Cơ chế nạp raw và công bố mart

## 1. Phân loại bảng raw

Cấu hình: `scripts/tools/lakehouse-raw-load-modes.json` (kèm lý do từng bảng). Sửa xong chạy `python3 scripts/tools/generate-dbt-lakehouse-raw.py`; generator dừng nếu nguồn không còn khóa chính 1 cột hoặc cột mốc `NOT NULL`.

| Loại | Bảng hiện tại | Mỗi lần chạy |
|---|---|---|
| `incremental_watermark` | `public.report_sheet`, `public.report_version` | Merge các khóa có cặp (khóa, mốc) khác đích (mới, sửa, chèn lùi ngày); xóa khóa không còn ở nguồn |
| `append` | `public.audit_record`, `public.report_cell_change`, `phuonglaocai.report_cell_change` | Thêm dòng có mốc >= max đích trừ `append_lookback_days` (3) và chưa có khóa |
| `full` (mặc định) | còn lại | `CREATE OR REPLACE` cả bảng |

`report_form`, `report_sheet`, `report_row`, `report_cell` của kho stc (schema `public`) **không nạp batch nữa** (từ 07/12/2026): đọc từ CDC, xem `docs/guides/cdc-lien-tuc-den-dashboard.md`. `ioc_stc_bieu.tsc_*`, `tinh_uy.fact_data_model` giữ full vì chưa chứng minh được mốc đổi khi sửa dòng.

Giới hạn:
- Watermark: sửa dòng mà **không đổi mốc** thì không được nạp; chỉ checksum toàn bảng phát hiện.
- Append: không xử lý sửa, xóa, hoặc dòng chèn lùi quá 3 ngày; đối chiếu nhẹ báo lệch số dòng, khi đó nạp lại toàn bộ.
- Nguồn thay đổi giữa lúc nạp và lúc đối chiếu có thể gây `FAIL` giả; chạy lại model đó.

| Việc | Lệnh dbt |
|---|---|
| Hằng ngày (đối chiếu nhẹ: số dòng + max mốc) | `run` |
| Hằng tuần (checksum toàn bảng + so mẫu) | `run --vars '{recon_mode: full}'` |
| Nạp lại toàn bộ | `run --select <model> --vars '{full_refresh: true, recon_mode: full}'` (hoặc `--full-refresh`) |

`assert_recon_latest_ok` xét riêng kết quả nhẹ và toàn bảng: `FAIL` của lần checksum toàn bảng còn nguyên đến khi một lần `recon_mode: full` sau đó đạt.

## 2. Write–Audit–Publish cho mart

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  D[dwh] -->|run, wap| A[audit_mart_*]
  A -->|test, wap| T{đạt?}
  T -->|có| P[publish_marts] --> M[mart_* cho bi]
  T -->|không| K[giữ nguyên mart_*]
```

```bash
dbt run  --select <mart> --vars '{wap: true}'
dbt test --select <mart> --vars '{wap: true}'
dbt run-operation publish_marts --args '{models: [<mart>]}'   # chỉ khi test đạt
```

- Không có `wap`: ghi thẳng `mart_*` như cũ.
- User `bi` không đọc và không thấy `audit_*` (rules.json chỉ cấp `mart_.*`, không phải sửa).
- Mỗi bảng được thay bằng một commit `CREATE OR REPLACE`; danh sách nhiều bảng **không** nguyên tử chung.
- `publish_marts` không tự kiểm tra kết quả test; người gọi (DAG) phải bảo đảm. Bảng audit được giữ lại sau publish, nên chỉ publish sau khi `run` của chính lần đó thành công.
- Không dùng `--indirect-selection cautious` khi test: test so mart với dwh sẽ bị bỏ qua.

### Test của mart (bước Audit)

Cả 18 bảng mart đều có test, khai báo ở `models/mart/<lĩnh vực>/_schema_<lĩnh vực>.yml` (test chung) và `tests/mart/` (test singular), chạy trong `ghi_va_kiem_tra` trên bản `audit_*` trước khi công bố:

| Loại | Test | Dimension (meta) |
|---|---|---|
| Khóa | `unique` cột khóa; khóa kết hợp (hoat_dong_ngay, nguoi_dung_theo_nhom, theo_gio, gia_tri_moi_nhat, so_lieu_da_duyet) dùng test singular `*_khoa_ket_hop_duy_nhat` | uniqueness |
| Bắt buộc | `not_null` cho cột luôn có giá trị | completeness |
| Giá trị | `accepted_values` cho cột trạng thái/phân loại | validity |
| Đối chiếu | `assert_mart_*_khop_nguon`: số dòng (hoặc tổng/số tổ hợp với mart tổng hợp) khớp bảng dwh/dq nguồn và không rỗng | consistency |

Mỗi test có `meta.dimension`, `meta.description` và tag `dq_<dimension>`. Test lỗi do dữ liệu bẩn không được sửa cho qua mà đặt `severity: warn` (hiện: `not_null` của `mart_tai_san_cong__tai_san.ten_tai_san`, 12 dòng thiếu tên). Kết quả chạy trên bản đang công bố: `plans/reports/test-mart-results.md`.

OpenMetadata 2.1.1 (connector dbt) chỉ đọc `description` (hoặc `meta.description`) của test; `meta.dimension` và tag của test không được đọc, nên thẻ Data Quality không tự phân loại Dimension từ dbt. Dimension phải gán ở mức TestDefinition trong OpenMetadata (một định nghĩa dùng chung cho mọi test cùng loại: `unique`, `not_null`, `accepted_values`, test singular theo tên).

## 3. Dry run khi sửa code

```bash
scripts/tools/dbt-dry-run.sh                      # model đã đổi so với HEAD
scripts/tools/dbt-dry-run.sh raw_public__report_version mart_dieu_hanh__phan_anh
```

Parse, compile, chạy model trên `dryrun_<schema>` (model incremental chạy 2 lần), test, rồi xóa schema `dryrun_*`. Model không chọn đọc từ bảng thật (`--defer`). Không ghi `gov.recon_result`/`gov.run_log`. Đổi macro thì phải chỉ định model. Không chạy hai dry run song song (dùng chung tiền tố).

## 4. Rollback mart bằng snapshot Iceberg

Đã thử trên `mart_dieu_hanh.phan_anh` (lùi một snapshot rồi trả lại, user `admin`):

```sql
select snapshot_id, committed_at from iceberg.mart_dieu_hanh."phan_anh$snapshots" order by committed_at desc;
select count(*) from iceberg.mart_dieu_hanh.phan_anh for version as of <snapshot_id>;  -- xem trước
alter table iceberg.mart_dieu_hanh.phan_anh execute rollback_to_snapshot(<snapshot_id>);
```

Snapshot chỉ còn trong thời hạn retention của `iceberg_maintenance` (7 ngày). Rollback sau khi đổi cấu trúc cột: **chưa thử**. Chưa có script rollback tự động.
