# Thêm nguồn dữ liệu ngoài (CSV / Excel / DB khác) vào pipeline

> Bổ sung cho [dwh-pipeline-guide.md](../archive/dwh-pipeline-guide.md). Mã: `src/data_loader/`, `data/contracts/`,
> `src/dbt_lakehouse/models/silver/external/`. Kiểm thử: `scripts/tests/test-external-source.sh`.

## 1. Có cần cố định schema không? — Có, nhưng chỉ ở 2 biên

Không cần (và không nên) cố định mọi bảng. Cố định **hợp đồng ở các điểm giao**, còn bên trong để linh hoạt:

```
 nguồn ngoài ──(1) hợp đồng file──► raw (schema-on-read) ──adapter──► (2) canonical silver ──► gold ──► BI
   CSV/XLSX      data/contracts/        mọi cột là text,              stg_report_form        (không đổi)
   tên cột+kiểu  <nguon>.yml            cột thừa vẫn vào              stg_report_sheet
                 loader kiểm tra        không bao giờ vỡ              stg_bieu_so_lieu
                                                                      stg_bieu_danh_muc
                                                                      dbt contract: enforced
```

| Biên | Cố định gì | Ai ép | Khi vi phạm |
|---|---|---|---|
| **(1) Nguồn → raw** | Cột bắt buộc + kiểu (`required`), cột tùy chọn (`optional`) | Loader (`contract_validation.py`) | **Từ chối cả file**, giữ nguyên raw cũ, ghi `rejected` vào `raw.ext_load_log` kèm dòng/cột lỗi |
| **raw** | Không cố định: mọi cột `text` + `_source_file`, `_row_number`, `_loaded_at` | – | Cột thừa/đổi thứ tự không làm vỡ pipeline |
| **(2) silver canonical** | Tên cột + kiểu của 4 model canonical | `contract: enforced` của dbt | **Build thất bại** ở model đó, gold không bị ghi đè bằng dữ liệu lệch |
| **gold** | Hợp đồng của mart (khóa, quan hệ, giá trị hợp lệ) | Test dbt (`unique`, `relationships`, `accepted_values`) | Test fail, model phụ thuộc bị bỏ qua |

Ý nghĩa: nguồn có thể **thêm cột** thoải mái; **bỏ/đổi tên/đổi kiểu cột bắt buộc** thì bị chặn sớm với thông báo rõ ràng,
thay vì lặng lẽ làm sai mart.

### Kết quả kiểm thử (`scripts/tests/test-external-source.sh`: 17/17 đạt)

| Kịch bản | Kết quả thực tế |
|---|---|
| Nạp 2 CSV + 1 XLSX, build | Dữ liệu `demo` vào mọi mart; dữ liệu IOC cũ không đổi (2.101 tờ khai, 715 biểu, 1.267.282 ô). Chỉ tờ **đã duyệt** vào bảng số liệu (36/42 ô) |
| Thêm cột thừa | Vẫn nạp và build bình thường |
| Thiếu cột bắt buộc | Loader từ chối, raw cũ giữ nguyên, `ext_load_log` ghi `rejected` |
| Sai kiểu (ngày không hợp lệ) | Từ chối, nêu đúng dòng và cột |
| Trạng thái lạ (đúng kiểu, sai nghiệp vụ) | Loader nạp được; test `accepted_values` ở gold **FAIL** và `dq_ket_qua_tong_hop` bị bỏ qua |
| Adapter sai kiểu / thiếu cột / sai thứ tự cột | Hai trường hợp đầu bị chặn; sai thứ tự không làm sai dữ liệu |

**Lỗ hổng đã phát hiện và vá khi kiểm thử:** `UNION ALL` ghép theo *vị trí* cột, nên adapter xuất sai thứ tự hai cột cùng
kiểu (vd mã biểu và tên biểu) sẽ lọt qua cả Postgres lẫn dbt contract mà dữ liệu sai. Nay `union_ext` chọn cột **theo tên**
theo danh sách canonical, nên thứ tự không còn quan trọng và tên sai bị báo `column does not exist`.

**Điều contract KHÔNG làm được:** nếu adapter gán nhầm nghĩa (ánh xạ `form_name` vào `ma_bieu`) thì tên và kiểu vẫn đúng
nên không ai bắt được. Phần này chỉ phát hiện bằng test nghiệp vụ/DQ (xem mart `dq_*`) và rà soát adapter khi thêm nguồn.

## 2. Quy trình thêm một nguồn file mới (ví dụ `abc`)

1. **Thỏa thuận hợp đồng** với bên cung cấp: viết `data/contracts/abc.yml` (xem `demo.yml`): file nào, sheet nào, cột bắt buộc/kiểu.
2. **Nạp:** đặt file vào `data/inbox/abc/`, chạy
   `docker compose --profile tools run --rm loader --source abc`.
3. **Khai báo bảng raw** trong `src/dbt_lakehouse/models/raw/_sources_external.yml` (`ext_abc__<thực thể>`).
4. **Viết adapter** `src/dbt_lakehouse/models/silver/external/ext_abc__{report_form,report_sheet,bieu_danh_muc,bieu_so_lieu}.sql`:
   chỉ ánh xạ tên cột/giá trị về chuẩn canonical (sao chép từ `ext_demo__*`). Mã trạng thái chuẩn:
   `nhap | cho_duyet | da_duyet | tra_lai`. Giá trị lạ để nguyên để test `accepted_values` bắt.
5. **Bật nguồn:** thêm `abc` vào `vars.ext_sources` trong `dbt_project.yml`.
6. `dbt build --exclude path:models/raw` → dữ liệu xuất hiện ở mọi mart với `kho = 'abc'`, dashboard Metabase dùng được ngay.

Tháo một nguồn: bỏ khỏi `ext_sources`, chạy `loader --source abc --purge`, build lại.

## 3. Nguồn ngoài là DB khác
- **PostgreSQL khác:** dùng cùng cơ chế nguồn hiện tại (foreign server `postgres_fdw` + role chỉ đọc + khai báo `sources`),
  rồi viết adapter canonical như trên. Hợp đồng ở biên (1) tương đương là quyền cột + test.
- **MySQL / SQL Server / Oracle:** `postgres_fdw` không dùng được; cần export ra CSV/Parquet rồi đi đường file ở trên,
  hoặc bổ sung extension (`mysql_fdw`, `tds_fdw`). **Chưa kiểm thử** — chỉ nêu hướng.

## 4. Giới hạn đã biết
- Loader hiện **thay thế toàn bộ** bảng raw mỗi lần nạp (full refresh), chưa append/incremental.
- Canonical hiện phục vụ nhóm "biểu báo cáo": biểu, tờ khai, số liệu đã duyệt. Nguồn có mô hình khác (chỉ tiêu × kỳ,
  tài sản…) cần thêm canonical/mart mới, không ép vào 4 model trên.
- Đơn vị tổ chức, người dùng, phân quyền của nguồn ngoài **chưa** có canonical (`dim_don_vi`, `dim_nguoi_dung` chỉ từ IOC).
- Ánh xạ trạng thái và mã kỳ (`'D'||ngày`) nằm trong adapter, mỗi nguồn tự lo; `dim_ky` hiện chỉ hiểu kỳ dạng ngày.
- Bộ file `data/samples/demo` là **dữ liệu giả lập** để kiểm thử; kho `demo` sẽ hiện trong mart và dashboard
  cho tới khi gỡ (bước "Tháo một nguồn").
