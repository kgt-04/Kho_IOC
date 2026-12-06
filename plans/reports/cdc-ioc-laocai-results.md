# CDC đọc thẳng `ioc_laocai`: kết quả chạy thật (2026-12-03)

## Kiến trúc
`ioc-laocai-pg18` (publication/slot `dbz_ioc_cdc`) -> Debezium `cdc-ioc-source` (host `postgres:5432`, không qua gateway) -> Redpanda `raw.cdc_ioc_public__*` -> sink `iceberg-sink-raw-cdc-ioc` (control topic `control-iceberg-cdc-ioc`) -> `iceberg.raw.cdc_ioc_public__*` -> dbt `tag:cdc` -> `iceberg.raw.cdc_state_ioc_public__*`.

- Role `ioc_cdc_repl` (LOGIN REPLICATION, SELECT 4 bảng). Mật khẩu dùng chung biến `CDC_REPL_PASSWORD`: container Kafka Connect chỉ có biến này, thêm biến mới phải tạo lại container.
- Role `ioc_cdc_demo` (SELECT/INSERT/UPDATE/DELETE 4 bảng, tối đa 5 kết nối), mật khẩu mới `IOC_CDC_DEMO_PASSWORD` trong `.env`. Quyền ghi KHÔNG bị DB giới hạn theo tiền tố; tiền tố `demo_cdc_` do mã demo bảo đảm.
- Đổi trên DB: `REPLICA IDENTITY FULL` cho 4 bảng `report_*` (tránh mất giá trị TOAST; WAL lớn hơn).
- Heartbeat 10 s bằng `pg_logical_emit_message` (không cần bảng phụ) để slot tiến được khi 4 bảng không đổi.
- Trino đối chiếu qua catalog `src_ioc` (vẫn qua gateway tới lần restart Trino kế tiếp).

## Snapshot ban đầu
| Bảng | Dòng |
|---|---|
| report_form | 269 |
| report_sheet | 1.627 |
| report_row | 147.115 |
| report_cell | 1.436.488 |

- `snapshot.mode=initial`, không OOM, không restart. Đọc nguồn khoảng 90 s; đủ trong Iceberg sau chưa tới 3 phút.
- Kafka Connect cao nhất đo được 1,106 GiB / 1,25 GiB (lấy mẫu 30-40 s, đỉnh thật có thể cao hơn; dư địa mỏng). Sau snapshot khoảng 660-730 MiB. RAM khả dụng máy thấp nhất đo được khoảng 1,3 GB.
- Hai connector sandbox được `stop` trước snapshot để nhường RAM.

## Demo
- `demo.sh c all`: 6/6 bước ĐẠT. Commit nguồn -> thấy trong Iceberg tối đa 5 s. dbt lần đầu (tạo 4 bảng state) 88 s, riêng report_cell 80 s; từ commit tới bảng hiện tại 137 s (gồm chờ khóa dbt).
- Đối chiếu 4/4 OK: form 270, sheet 1.628, row 147.116, cell 1.436.490 (gồm dòng demo).
- `demo.sh reset c`: ĐẠT (54 s), nguồn và cdc_state sạch dòng demo.
- DAG `demo_c_cdc`: run `cdc_ioc_135031` **success**, 5/5 task lần thử 1 (b1 16 s, b2 14 s, b3 18 s, b4 47 s, b5 39 s). Tổng 26 phút vì b4 chờ slot pool `dbt_heavy` do các DAG `ingest_raw_*` đang chạy cùng lúc. Sau đó `reset c` lại ĐẠT.

## Đã gỡ
Connector `cdc-sandbox-source`, `iceberg-sink-raw-cdc`; slot `dbz_lakehouse_cdc` trên sandbox. Không xóa bảng Iceberg/topic cũ, không dừng container. `ioc-cdc-sandbox` có thể bỏ (chủ dự án quyết).

## Bật / tắt
```
scripts/tools/setup-cdc-ioc-laocai.sh          # bật (idempotent)
scripts/demo/setup-airflow-connections.sh      # connection cdc_ioc_demo (một lần)
scripts/demo/demo.sh c all ; scripts/demo/demo.sh reset c
scripts/tools/setup-cdc-ioc-laocai.sh off      # xóa 2 connector + slot
```
- `off` CHƯA chạy thử trên hệ này (tránh phải snapshot lại).
- Bật lại sau `off`: offset cũ của connector còn trong `_connect_offsets`, Debezium có thể bỏ qua snapshot trong khi slot mới -> hụt thay đổi trong lúc tắt. Cần reset offset trước khi bật (`PUT .../stop`, `DELETE .../offsets`, rồi bật), chấp nhận snapshot lại và changelog có thêm bản ghi `r` (dbt gộp theo khóa, nhưng dòng bị xóa trong lúc tắt sẽ còn lại trong cdc_state -> phải `--full-refresh` và dọn changelog).
- Tắt hẳn ở DB (tùy chọn): drop publication, đưa REPLICA IDENTITY về DEFAULT, `wal_level=replica` (restart).

## Rủi ro slot
- Connect/Redpanda dừng -> slot giữ WAL. Trần `max_slot_wal_keep_size=2GB`; vượt trần slot thành `lost`, phải drop slot và snapshot lại.
- `connect_watchdog` chỉ canh task FAILED, KHÔNG canh độ trễ slot (chưa sửa). Kiểm tay:
  `select slot_name, active, wal_status, pg_size_pretty(safe_wal_size) from pg_replication_slots;`
- Lúc kiểm: `reserved`, active, trễ vài trăm byte.
- Restore lại DB từ backup sẽ mất slot/publication/role -> chạy lại script và reset offset.

## Tồn tại
- Dòng demo nằm trong DB nguồn cho tới khi reset: batch lakehouse chạy đúng lúc có thể nạp chúng. Chạy `reset c` sau demo (DAG không có bước reset).
- `scripts/tests/test-cdc.sh`, `cdc-change-generator.py`, `emit-static-lineage.py`, tài liệu trong `docs/`, catalog/rules `src_cdc_sandbox` vẫn trỏ sandbox cũ (ngoài phạm vi sở hữu). `test-cdc.sh` giờ lệch với model/macro mới.
- File connector sandbox giữ trong `infra/cdc/connectors/` để tham khảo.
- ĐÃ XẢY RA trong lần chạy DAG: `ingest_raw_public` nạp đúng lúc đang có dòng demo -> sau reset, `iceberg.raw.public__report_form` còn 1 biểu `demo_cdc_1796280668` (sheet 1 dòng, 2 ô; có thể đã lan xuống silver/dwh/mart nếu đã chạy tiếp, chưa kiểm). Nguồn đã sạch; model raw là table (CREATE OR REPLACE) nên lần chạy lakehouse kế tiếp sẽ thay thế. Chưa tự chạy lại phần lakehouse (ngoài phạm vi).
- Lỗi import DAG `KeyError: 'nodes'` thấy lúc 13:50 trên Airflow, không phải từ DAG C (DAG C parse và chạy được); chưa điều tra.

## Câu hỏi còn mở
- Có cần cảnh báo độ trễ slot trong `connect_watchdog` (cần connection đọc `pg_replication_slots`)?
- Bỏ `ioc-cdc-sandbox`, catalog `src_cdc_sandbox` và `test-cdc.sh`, hay chuyển test sang luồng mới?

