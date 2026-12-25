# 12. Nguồn file mới và kiểm tra chất lượng file

Luồng: file của Sở, xã vào hộp thư → kiểm hợp đồng và quy tắc chất lượng → raw → silver, dwh, mart → dashboard. Lỗi nào cũng được ghi lại và báo lại đúng đơn vị cung cấp.

```
data/inbox/<nguồn>/*.csv|xlsx
   └─ DAG ingest_files_<nguồn>  (@continuous, sensor đổi dấu vân tay)
        ├─ load_files.py        đọc → hợp đồng (cột, kiểu, bắt buộc) → quy tắc (trùng, thiếu, lệch mã)   [load xong thì 2 nhánh chạy song song: dbt và bao_loi_don_vi]
        │     ├ lỗi cứng/reject → từ chối file, raw giữ bản cũ
        │     ├ lỗi warn        → vẫn nạp raw.ext_<nguồn>__<thực thể>
        │     └ mọi lỗi         → iceberg.gov.dq_violation (bản của file mới nhất)
        ├─ dbt build ext_<nguồn>__*+   silver → dwh → mart
        ├─ doi_chieu_hien_thi.py  số hiển thị ở silver khớp file nguồn (mục `reconcile` của hợp đồng); lệch thì DAG đỏ
        └─ bao_loi_don_vi.py    data/outbox/bao-loi/<nguồn>/<đơn vị>/bao-cao-loi_*.xlsx|csv
```

## Thêm một nguồn mới (làm một lần mỗi Sở, xã)

1. Lấy một file mẫu thật. Sinh khung hợp đồng:
   `python scripts/tools/tao-hop-dong-nguon.py --source skhcn --provider-code SKHCN --provider-name "Sở Khoa học và Công nghệ" --entity cong_viec=<file.csv> --entity kinh_phi=<file.xlsx>#<sheet>`
   Trên máy chủ không có Python thì chạy trong container: `docker cp` script và file mẫu vào `ioc-airflow`, rồi `docker exec -e PYTHONPATH=/opt/loader ioc-airflow /opt/venv/bin/python /tmp/tao-hop-dong-nguon.py --source <nguồn> --entity <tên>=/tmp/<file> --out /data/contracts/<nguồn>.yml` (đường dẫn trong `--entity` là đường dẫn trong container; thêm `#<sheet>` sau tên file xlsx). Hoặc sao `data/contracts/_mau-hop-dong.yml.mau` thành `<nguồn>.yml` rồi sửa tay.
2. Mở `data/contracts/<nguồn>.yml`, rà các dòng ghi "ĐOÁN" và "RÀ SOÁT":

| Khóa | Ý nghĩa | Mặc định khi vi phạm |
|---|---|---|
| `file`, `sheet` | tên file phải có trong inbox (đúng từng chữ), `sheet` cho xlsx | thiếu file → **reject** (`thieu_file`) |
| `provider: {code, name}` (cấp nguồn) | đơn vị nhận báo cáo khi dòng lỗi không có cột đơn vị | |
| `required` / `optional` | cột và kiểu (`text`, `int`, `numeric`, `date`, `timestamp`) | thiếu cột, ô bắt buộc rỗng, sai kiểu → **reject** |
| `key: [cột...]` | tổ hợp cột định danh một dòng | trùng khóa → warn |
| `reference: {cột: <danh mục>}` | giá trị phải có trong `data/reference/<danh mục>.csv` (cột `ma`, `ten`) | lệch mã → warn |
| `reference: {cột: {entity: <thực thể>, column: <cột>}}` | mã phải có trong file khác cùng nguồn | lệch mã → warn |
| `reference: {cột: {list: ..., severity: reject}}` | như trên nhưng từ chối cả file | reject |
| `completeness: {cột: 0.9}` | tỷ lệ ô có giá trị tối thiểu | warn |
| `min_rows: 1` | số dòng tối thiểu | reject |
| `unit: {code: cột, name: cột}` | cột cho biết đơn vị của dòng (để báo đúng nơi) | nếu thiếu dùng `provider` |
| `severity: {trung_khoa: reject}` | ghi đè mức độ cho `trung_khoa`, `thieu_ty_le`, `it_dong`, và `lech_ma` nếu khai `reference` dạng ngắn; dạng đầy đủ dùng `severity` ngay trong khai báo | |
| `reconcile:` (cấp nguồn) | danh sách cặp `name`, `file_sql` (tính từ raw), `target_sql` (tính từ silver/mart), `tol` | lệch → `FAIL` ở `gov.recon_result` (`layer = 'file->hien_thi'`), DAG đỏ |

   So khớp mã không phân biệt hoa, thường và khoảng trắng thừa. Cột thừa ngoài hợp đồng vẫn vào raw.
3. Tạo danh mục chuẩn trong `data/reference/<tên>.csv` (cột `ma`, `ten`), ví dụ `don_vi.csv`.
4. Nối vào dbt (cần cả ba việc, thiếu một việc thì dbt lỗi toàn project):
   - Khai bảng raw `ext_<nguồn>__<thực thể>` trong `src/dbt_lakehouse/models/raw/_sources_external.yml` (mẫu: các bảng `ext_demo__*`).
   - Thêm `<nguồn>` vào biến `ext_sources` ở `src/dbt_lakehouse/dbt_project.yml`. Biến này làm `stg_*` hợp nhất dữ liệu nguồn ngoài (macro `union_ext`) và làm `dq_kho_ngoai_danh_muc` biết nguồn hợp lệ.
   - Với nguồn dạng biểu/tờ khai/số liệu (như `demo`): viết đủ 4 adapter silver `ext_<nguồn>__report_form`, `report_sheet`, `bieu_so_lieu`, `bieu_danh_muc` theo mẫu `src/dbt_lakehouse/models/silver/external/ext_demo__*.sql`. Nguồn dạng khác (ví dụ bảng công việc, kinh phí) không đi qua `stg_*`: viết adapter silver và mart riêng, và đừng thêm vào `ext_sources`. Khai mục `reconcile:` trong hợp đồng (mẫu ở `data/contracts/demo.yml`) để số liệu hiển thị luôn được đối chiếu với file nguồn.
5. Đặt file vào `data/inbox/<nguồn>/`, tên đúng như `file:` trong hợp đồng. DAG `ingest_files_<nguồn>` tự xuất hiện sau khi Airflow nạp lại (khoảng 1 phút). Chạy tay không cần chờ:
   `docker exec -e PYTHONPATH=/opt/loader -e DATA_DIR=/data ioc-airflow sh -c "cd /opt/loader && /opt/venv/bin/python load_files.py --source <nguồn> --dir /data/inbox/<nguồn>"`

## Đọc kết quả

| Muốn xem | Ở đâu |
|---|---|
| File đã nạp, bị từ chối hay trùng | `iceberg.gov.ingest_log` (`status`: loaded, rejected, duplicate, recon_fail) |
| Từng dòng lỗi | `iceberg.gov.dq_violation`, hoặc mart `mart_chat_luong_du_lieu.loi_file_chi_tiet` |
| Lỗi gom theo đơn vị | mart `loi_file_theo_don_vi`; dashboard **2. Chất lượng dữ liệu (DQ)** (4 thẻ "File nguồn ngoài") |
| Số dòng file khớp raw | `iceberg.gov.recon_result` (`layer = 'file->raw'`) |
| Số hiển thị khớp file nguồn | `iceberg.gov.recon_result` (`layer = 'file->hien_thi'`); chạy tay: `python doi_chieu_hien_thi.py --source <nguồn>` |
| Báo cáo gửi đơn vị | `data/outbox/bao-loi/<nguồn>/<mã đơn vị>/bao-cao-loi_<nguồn>_<mã đơn vị>.xlsx` (và `.csv`); tổng hợp `_tong-hop_<nguồn>.xlsx` |

`gov.dq_violation` chỉ giữ lỗi của file mới nhất mỗi (nguồn, thực thể); báo cáo cũ bị ghi đè, đơn vị hết lỗi thì báo cáo bị xóa. Giá trị ở cột cá nhân (họ tên, điện thoại, email...) được che `***`.

## Gửi báo cáo cho đơn vị

Báo cáo là file, chưa nối thư điện tử. Lấy file trong `data/outbox/bao-loi/<nguồn>/<đơn vị>/` gửi đơn vị đó (cùng cách gửi tay file zip ở `09-chia-se-du-lieu.md`). File xlsx có sheet "Tóm tắt" (tổng lỗi, theo loại, cách sửa) và "Chi tiết" (tệp, dòng, cột, giá trị, mô tả, cách sửa). Chạy lại báo cáo: `... python bao_loi_don_vi.py --source <nguồn>`.

## Kiểm thử luồng không cần dữ liệu thật

Bộ file mẫu trong `data/samples/`: `demo` (sạch, 0 lỗi), `demo_loi` (trùng khóa, mã đơn vị và mã biểu lạ, trạng thái lạ, thiếu tỷ lệ), `demo_tu_choi` (thiếu cột, sai kiểu ngày, ô bắt buộc rỗng).

```
docker cp scripts/tests/test-quality-rules.py ioc-airflow:/tmp/
docker exec -e PYTHONPATH=/opt/loader -e DATA=/data -e DATA_DIR=/data ioc-airflow /opt/venv/bin/python /tmp/test-quality-rules.py     # không cần Trino
```

Chạy thật qua Trino: nạp `--dir /data/samples/demo_loi`, rồi `bao_loi_don_vi.py --source demo`, xem `data/outbox/bao-loi/demo/`. **Sau khi thử phải nạp lại bộ sạch** (`--dir /data/samples/demo`) để raw `ext_demo__*` trở về dữ liệu thật của nguồn `demo`; lần nạp sạch xóa lỗi cũ trong `gov.dq_violation`; chạy thêm `bao_loi_don_vi.py` để xóa báo cáo cũ (DAG tự làm sau mỗi lần nạp).

## Sự cố thường gặp

| Dấu hiệu | Nguyên nhân | Xử lý |
|---|---|---|
| `TỪ CHỐI ... thiếu cột bắt buộc` | file đổi tên cột | báo đơn vị sửa; hoặc sửa hợp đồng nếu đổi là chính thức |
| `không thấy danh mục chuẩn .../x.csv` | khai `reference` nhưng chưa tạo danh mục | tạo `data/reference/x.csv` (cột `ma`) |
| Báo lệch mã hàng loạt | danh mục thiếu mã mới | bổ sung danh mục, nạp lại file (mã mới thành hợp lệ, không cần đơn vị sửa) |
| `BỎ QUA ... sha256 trùng` | file không đổi | bình thường; lỗi vẫn được tính lại theo hợp đồng hiện tại |
| Không có DAG `ingest_files_<nguồn>` | tên file hợp đồng sai hoặc YAML lỗi | `airflow dags list-import-errors`; tên DAG lấy từ tên file hợp đồng |
