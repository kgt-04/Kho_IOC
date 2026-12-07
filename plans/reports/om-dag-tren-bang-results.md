# DAG trên bảng OpenMetadata: kết quả (07/12/2026)

## Việc B: ĐẠT
Script `scripts/tools/om-tag-table-dag.py` (trong `om-sync-all.sh`, sau `om-enrich-catalog.py`).
- 164 bảng lakehouse có model dbt thuộc DAG (không phải 187: phần còn lại là gov/audit/cdc/iot... không do 20 nhóm DAG đêm sinh). 0 model thiếu bảng trong OM.
- Tag: classification `DAG` + 20 tag `DAG.<tên dag>`. Lọc thử qua tìm kiếm: `DAG.core_silver_dwh` = 36 bảng (khớp manifest).
- Custom property trên entity table: `sinh_boi_dag`, `lich_chay` (tiếng Việt), `tac_vu`. OM 2.1.1 hỗ trợ.
- Dòng đầu mô tả bảng: "Sinh bởi: [dag](link pipeline) · lịch · tác vụ `task`", trong khối tự sinh.
- Idempotent: lần 2 cập nhật 0 bảng. Chữ tay ngoài khối được giữ (khối nằm đầu mô tả, phần cũ ở dưới).
- Lệch: OM xóa chú thích HTML nên khối là `[//]: # (auto:begin dag)` ... `[//]: # (auto:end dag)`.

## Việc A: nút tác vụ riêng từng bảng (script `om-link-task-nodes.py`)
Thử trước 32 bảng (mart + dwh), rồi mở rộng 97 nút: silver, dq, mart, dwh + 38 raw đang được dùng (66 raw chưa dùng không có nút).
- Service `ioc-airflow-tac-vu` (hiển thị "Tác vụ Airflow (từng bảng)"), 97 pipeline `<dag>__<model>`, tag `TacVu`. Service `ioc-airflow` vẫn đúng 31 DAG thật, `ioc-collector` 1.
- Cạnh dbt giữ nguyên sqlQuery, lineage cột, source `DbtLineage`; chỉ thêm `pipeline` = nút bảng đích. 165 cạnh gắn; chạy lại 0 cạnh mới. `om-refresh-lineage-edges.py` và `om-add-lineage.py` đã sửa để giữ nút tác vụ (chạy kiểm: gỡ pipeline lạ = 0, nút còn nguyên).
- Hiển thị: OM vẽ pipeline trên cạnh là một biểu tượng nhỏ giữa cạnh, KHÔNG thêm ô vuông nào. Không hình quạt.

Số đo thử 32 bảng (độ sâu 3 ngược): nút tác vụ có tối đa 4 cạnh (bảng nhiều nhất 3 bảng cha + 1 ra); API lineage 0,008 đến 0,02 giây/trang.
Số đo sau mở rộng (183 bảng, độ sâu 3 cả hai chiều): API trung bình 0,014 giây/trang, không lag. Nút tác vụ có > 4 cạnh: 87/737, tối đa 10 (bảng silver/dwh có 9 bảng cha, ví dụ `stg_bieu_so_lieu`: số cạnh bằng số bảng cha thật). Trang có > 15 nút ở độ sâu 3: 35/183; nút tác vụ không làm số này tăng (nó không phải ô riêng); lớn nhất `dq.sheet_da_duyet_thieu_so_lieu` 102, `dwh.dim_ky` 83, `dwh.fct_so_lieu_da_duyet` 82, `silver.stg_bieu_so_lieu` 79, `dq.so_lieu_phang_trung_o` 69, `dwh.dim_bieu` 55.

Ảnh chụp (Chromium headless có sẵn trong cache playwright, không tải gói nào), thư mục `plans/reports/om-dag-tren-bang-images/`:
- `A-mart_dieu_hanh-phan_anh.png`: đường thẳng raw/silver -> dwh -> mart -> dashboard, gọn.
- `A-mart_tien_do_bieu-trang_thai_bieu.png`: thẳng ở phía trước; 13 ô Superset phía sau (có từ trước, không do nút tác vụ).
- `A-mart_chat_luong-ket_qua_tong_hop.png`: 6 bảng nguồn phía trước (thật), vừa đọc.
- `A-dwh-fct_phan_anh.png`: đường thẳng.
- `A-silver-stg_bieu_so_lieu-nang-nhat.png`: rộng do nhiều bảng nguồn raw/postgres thật.
- `B-custom-properties.png`, `B-service-airflow-31-dag.png`.

Quyết định: GIỮ và mở rộng, vì không thêm ô nào vào đồ thị, không lag, đường thẳng ở các bảng đơn giản. Tiêu chí "không nút > 4 cạnh" không đạt ở 87 nút (bảng có nhiều bảng cha), nhưng đó là biểu tượng trên cạnh, không phải hình quạt. Nếu chủ dự án vẫn thấy rối: `python3 scripts/tools/om-link-task-nodes.py --remove` (gỡ pipeline khỏi cạnh và xóa service), B vẫn giữ.

## Lưu ý
- Thứ tự trong `om-sync-all.sh`: `om-link-task-nodes.py` chạy SAU `om-refresh-lineage-edges.py` (ingest dbt ghi lại cạnh có thể làm mất pipeline; script gắn lại idempotent).
- Chưa kiểm bằng giao diện: bấm vào biểu tượng giữa cạnh có hiện tên nút tác vụ (API xác nhận dữ liệu đúng).
- Chưa chạy `om-sync-all.sh` trọn bộ.

## Câu hỏi mở
- Giữ nút tác vụ trên cạnh (87 nút > 4 cạnh) hay chỉ giữ tag/thuộc tính/mô tả (B)?
- Cần thêm ảnh bấm vào biểu tượng cạnh để chứng minh hiển thị tên nút không?
