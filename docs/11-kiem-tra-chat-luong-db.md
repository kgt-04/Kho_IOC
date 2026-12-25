# 11. Kiểm tra chất lượng dữ liệu nguồn DB: trùng, thiếu, lệch mã

Phạm vi: dữ liệu báo cáo từ DB nguồn (`stg_report_*`, `dim_bieu`, `fct_trang_thai_bieu`, `stg_bieu_so_lieu`). Kiểm tra cho file của Sở, xã nằm ở luồng nạp file ([12](12-nguon-moi-va-chat-luong-file.md)).

```
dwh / silver ──dbt──▶ iceberg.dq.<kiem_tra> ──▶ dq_ket_qua_tong_hop ──▶ mart_chat_luong_du_lieu.* ──▶ Superset
```

Mỗi phép kiểm là một model `dq_*` (bảng nhỏ trong schema `dq`), mỗi dòng là một lỗi hoặc một nhóm lỗi. `dq_ket_qua_tong_hop` gom 1 dòng/phép kiểm: `kiem_tra`, `muc_do` (cao, trung_binh, thap), `so_dong_loi`, `tong_dong`. Các phép mới và `acl_mo_coi`, `han_nop_mo_coi`, `sheet_da_duyet_thieu_so_lieu` có mart tương ứng `mart_chat_luong_du_lieu__<kiem_tra>`; `so_lieu_phang_trung_o` và `sheet_thieu_trang_thai` chưa có mart và không nằm trong `dq_ket_qua_tong_hop` (bảng này gom 16 phép).

## Các phép kiểm mới

| Nhóm | Phép kiểm (`dq_...`) | Điều kiện báo lỗi | Mức |
|---|---|---|---|
| Trùng | `bieu_trung_ma` | `dim_bieu` có (kho, mã biểu) hoặc `form_key` lặp | cao |
| | `sheet_trung_khoa` | `stg_report_sheet` có `sheet_key` hoặc (biểu, kỳ) lặp | cao |
| | `fct_trang_thai_trung` | `fct_trang_thai_bieu` có `sheet_key` lặp (join nhân dòng) | cao |
| | `acl_trung` | cùng (kho, biểu, người dùng, quyền) cấp nhiều lần | thấp |
| Thiếu | `bieu_thieu_truong` | biểu rỗng mã biểu, tên biểu, mã phòng hoặc loại kỳ | cao |
| | `sheet_thieu_truong` | đã trình thiếu `submitted_at_utc`; đã duyệt thiếu `approved_at_utc` hoặc `approved_by`; bị trả thiếu `returned_at_utc`; kỳ ngày không đọc được | trung bình |
| | `bieu_han_nop_khong_phat_sinh` | biểu bật hạn nộp, chưa ngừng, mà chưa có tờ khai hoặc tờ khai mới nhất cũ hơn `dq_ngay_khong_phat_sinh` ngày (mặc định 60, đổi bằng `--vars`) | trung bình |
| Lệch mã | `sheet_lech_bieu` | tờ khai trỏ `form_key` không có trong `dim_bieu` | cao |
| | `ma_trang_thai_la` | trạng thái ngoài `nhap, cho_duyet, da_duyet, tra_lai, chua_phat_sinh` | cao |
| | `ma_ky_lech` | kỳ sai quy ước (`D2026-01-10` ngày, `T2026-09` tháng, `Q2026-3` quý, `N2024` năm), ngày không tồn tại, hoặc tiền tố kỳ không khớp `loai_ky` của biểu | trung bình |
| | `loai_ky_ngoai_danh_muc` | `loai_ky` của biểu ngoài `ngay, thang, quy, nam` (kể cả sai chữ hoa) | thấp |
| | `kho_ngoai_danh_muc` | `kho` ở sheet, form, hạn nộp, ACL, số liệu không thuộc `kho_bieu` + `ext_sources` (`dbt_project.yml`) | trung bình |

Phép kiểm cũ vẫn còn: `acl_mo_coi`, `han_nop_mo_coi`, `sheet_da_duyet_thieu_so_lieu`, `sheet_thieu_trang_thai`, `so_lieu_phang_trung_o`.

## Kết quả trên dữ liệu dump 22/12 (kiểm bằng truy vấn trực tiếp, trước khi build)

| Phép kiểm | Số dòng lỗi |
|---|---|
| `sheet_thieu_truong` | 14 (13 tờ đã duyệt thiếu cả `submitted_at_utc`, `approved_at_utc`, `approved_by`; 1 tờ bị trả thiếu `returned_at_utc`) |
| `bieu_han_nop_khong_phat_sinh` | 3 (đều `khong_phat_sinh_ky_moi`) |
| `ma_ky_lech` | 3 (`lech_loai_ky_voi_bieu`: biểu khai báo theo `nam`, tờ khai kỳ dạng ngày `D...`) |
| `loai_ky_ngoai_danh_muc` | 1 (`NAM` viết hoa, phải là `nam`) |
| các phép còn lại (trùng, `bieu_thieu_truong`, `sheet_lech_bieu`, `ma_trang_thai_la`, `acl_trung`) | 0 |

`kho_ngoai_danh_muc` quét cả `stg_bieu_so_lieu` (nhiều triệu ô) nên chỉ kiểm cú pháp bằng `EXPLAIN`, số dòng lỗi xem kết quả build.

## Giới hạn

- `kho_ngoai_danh_muc` đếm theo cặp (bảng, kho), không đếm từng dòng; `so_dong` là số dòng bị ảnh hưởng.
- Chưa kiểm mã phòng (`ma_phong`) với cây đơn vị `dim_don_vi`: 39 trên 54 mã phòng không khớp `ma_don_vi`, vì hai danh mục dùng quy ước mã khác nhau. Báo lỗi sẽ ngập, nên cần chuẩn hóa bảng ánh xạ trước.
- Chưa có phép kiểm trùng cho từng bảng `mart_*` (các mart là bảng tổng hợp, không có khóa nghiệp vụ chung). Fact gốc `fct_trang_thai_bieu` và `stg_bieu_so_lieu` (`dq_so_lieu_phang_trung_o`) đã có.
- `bieu_han_nop_khong_phat_sinh` dùng ngưỡng ngày cố định, không tính chu kỳ nộp (`tuan`, `thang`...) của từng biểu. Đây là kiểm tra thô, không thay cho lịch hạn nộp.
- Kho không có người nhận tự động: báo cáo chỉ là file (xem mục dưới), chưa nối thư điện tử.

## Chạy

```
docker exec ioc-airflow sh -c 'cd /opt/dbt && /opt/venv/bin/dbt build --select +dq_ket_qua_tong_hop+ --profiles-dir /opt/dbt'
```

Chạy thường kỳ qua DAG `mart_chat_luong_du_lieu` (cùng Asset với các mart khác). Máy RAM thấp: chạy từng model bằng `dbt run --select <model>`.

## Báo lại kho (đơn vị cung cấp)

- Mart `loi_db_theo_kho` (kho, phép kiểm, loại lỗi `trung`/`thieu`/`lech_ma`, số lỗi) và `loi_db_chi_tiet` (từng bản ghi lỗi: khóa, mô tả) gom 15 phép kiểm có cột `kho`. Dashboard: thẻ ở **2. Chất lượng dữ liệu (DQ)** (định nghĩa thẻ ở `legacy/metabase/metabase_dashboards.py`, nhưng `scripts/bi/provision-superset.py` dựng chúng lên Superset; dựng lại: `provision-superset.py --only 2`).
- DAG `bao_loi_db` (06:00 giờ VN, sau luồng đêm) chạy `bao_loi_don_vi.py --db`: mỗi kho một báo cáo `data/outbox/bao-loi/db/<kho>/bao-cao-loi_db_<kho>.xlsx` (và `.csv`), chỉ giữ bản mới nhất, kho hết lỗi thì xóa báo cáo cũ. Chạy tay: `docker exec -e PYTHONPATH=/opt/loader -e DATA_DIR=/data ioc-airflow sh -c "cd /opt/loader && /opt/venv/bin/python bao_loi_don_vi.py --db"`.
- Dump 22/12: 144 bản ghi lỗi ở 6 kho (`phuonglaocai` 43, `xatranyen` 41, `stc` 34, `khcnbc` 22, `syt` 3, `demo` 1). Kho `demo` là bộ mẫu thử: tờ khai `returned` nhưng file không có cột `returned_at`.
- Báo cáo lỗi của file nguồn ngoài (hợp đồng dữ liệu): `12-nguon-moi-va-chat-luong-file.md`.