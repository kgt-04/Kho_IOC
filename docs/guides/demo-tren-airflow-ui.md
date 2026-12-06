# Demo bằng cách bấm trên Airflow UI

> Lời thoại đầy đủ và câu hỏi thường gặp: [kịch bản demo](demo-4-luong-kich-ban.md). Tài liệu này chỉ nói cách thao tác trên giao diện.

## 1. Chuẩn bị (một lần)

1. `bash scripts/demo/setup-airflow-connections.sh` (tạo connection `cdc_ioc_demo` cho luồng C; trước đó một lần `bash scripts/tools/setup-cdc-ioc-laocai.sh`).
2. `bash scripts/demo/demo.sh check`.
3. Mở http://127.0.0.1:8085, đăng nhập (tài khoản `AIRFLOW_ADMIN_*` trong `.env`).
4. Vào **Dags**, lọc tag **demo**: thấy `demo_a_db_batch`, `demo_b_file`, `demo_c_cdc`, `demo_d_iot`, `demo_e2e`.

## 2. Chạy cả 4 luồng bằng một nút

1. Mở `demo_e2e` → nút **Trigger** → **Trigger** (không cần điền gì).
2. Tab **Grid** hoặc **Graph**: 4 task A → B → C → D lần lượt chuyển xanh.
3. Bấm một task → nút **Triggered DAG** để sang chi tiết luồng đó.
4. `ket_qua_chung` xanh = cả 4 luồng đạt.

## 3. Chạy từng luồng, từng bước

| Muốn | Thao tác |
|---|---|
| Cả một luồng | Mở DAG → **Trigger** → để `chi_buoc = tat_ca` |
| Chỉ một bước | **Trigger** → chọn `chi_buoc = 1` (rồi lần sau `2`, `3`…). Các bước khác hiện **Skipped** (màu hồng), là bình thường |
| Xem lời thoại | Bấm task → tab **Docs** (hoặc Details) |
| Xem bằng chứng | Bấm task → tab **Logs**; tìm các dòng `==` (bảng kết quả) và `ĐẠT:` |
| Chạy lại bước lỗi | Bấm task → **Clear** |

Khi demo từng bước, chạy đúng thứ tự số vì bước sau dùng kết quả bước trước.

## 4. Các bước của từng DAG

| DAG | Các bước |
|---|---|
| `demo_a_db_batch` | 1 xem nguồn · 2 nạp raw · 3 silver · 4 dwh · 5 mart · 6 kiểm thử |
| `demo_b_file` | 1 xem file · 2 nạp hợp lệ · 3 từ chối file sai · 4 gửi lại trùng · 5 silver · 6 mart · 7 nhật ký |
| `demo_c_cdc` | 1 connector · 2 nhập liệu (DB `ioc_laocai`, dòng thử `demo_cdc_`) · 3 changelog · 4 dbt merge · 5 đối chiếu |
| `demo_d_iot` | 1 đường nóng · 2 cảnh báo · 3 vào Iceberg · 4 mart · 5 đối chiếu |

Khác bản dòng lệnh (`demo.sh`): luồng C và D gộp bước xem Redpanda vào bước Iceberg; không có bước mở giao diện và camera (mở tay trên trình duyệt); luồng B trên UI demo một ca file sai (thiếu cột).

## 5. Màn hình mở kèm

Superset :8088 · Trang IoT và camera :8800 · OpenMetadata :8585 (tab Lineage) · Storage :12535. Lịch chạy thật: xem lịch sử run của `ingest_raw_*` → `core_silver_dwh` → `mart_*`; **không Trigger trong buổi demo** (~54 phút, tranh RAM).

## 6. Lưu ý

- Không chạy `demo.sh` ở terminal cùng lúc với DAG demo (cùng bảng, cùng RAM).
- Luồng D: trạm đang offline thì giá trị đo không đổi, nói trước.
- Luồng C ghi dòng thử `demo_cdc_` vào `ioc_laocai`; chưa có mart hay dashboard đọc kết quả. **Không chạy khi pipeline đêm đang nạp raw.**
- Bấm Trigger khi các DAG `mart_*` đang chạy thì bước dbt phải xếp hàng chờ slot.
