# 03. CDC bốn bảng báo cáo

Bảng `report_form`, `report_sheet`, `report_row`, `report_cell` (schema `public`, kho `stc`) đổi liên tục nên không nạp batch (`cdc_enabled: true`); đọc từng thay đổi để dashboard cập nhật trong ~15 phút.

```
Postgres nguồn ──Debezium──▶ Redpanda raw.cdc_ioc_public__report_* ──Kafka Connect (Iceberg sink)──▶ changelog Iceberg
   slot dbz_ioc_cdc                                                          dbt: cdc_state (trạng thái mới nhất mỗi dòng)
                                                                                     ▼
                                                                       silver ▶ dwh ▶ dq ▶ mart (phần dùng 4 bảng này)
```

| Thành phần | Vai trò |
|---|---|
| Connector `cdc-ioc-source` | Debezium đọc WAL (`wal_level=logical`), nối thẳng `postgres:5432`, không qua gateway; publication/slot `dbz_ioc_cdc` |
| Connector `iceberg-sink-raw-cdc-ioc` | ghi từng sự kiện (`c`/`u`/`d`) vào `iceberg.raw.cdc_ioc_public__*` (append-only) |
| Model `raw_cdc_state_ioc_*` | incremental merge, post-hook xóa dòng `_op='d'` → bảng `cdc_state_ioc_public__*` |
| DAG `ingest_raw_cdc_ioc` | 02:00; nạp nhóm CDC, không có `kiem_tra_nguon` |
| DAG `cdc_lam_moi` | `*/15 5-23 * * *`: `cdc_state_va_dwh` → `dq` → `ghi_va_kiem_tra` → `cong_bo_mart`, và `doi_chieu_cdc` (số dòng nguồn so `cdc_state`, lệch quá 50 thì lỗi). 00:00–05:00 không chạy để nhường pipeline đêm |
| DAG `cdc_slot_watchdog` | 5 phút: cảnh báo khi slot giữ quá `CDC_SLOT_WARN_MB` (500 MB) WAL hoặc không active |
| DAG `connect_watchdog` | 5 phút: task connector FAILED thì tự restart (tối đa 3 lần liên tiếp) |

Slot giữ WAL cho Debezium, trần `max_slot_wal_keep_size = 2 GB`; vượt thì slot bị hủy và phải snapshot lại. CDC dừng thì dashboard đứng ở số liệu cũ (không sai).

## Bật, tắt, reset

```
scripts/tools/setup-cdc-ioc-laocai.sh        # bật (tạo publication, slot, 2 connector)
scripts/tools/setup-cdc-ioc-laocai.sh off    # xóa connector và slot
# connector source FAILED sau khi đổi DB: stop -> DELETE offsets -> resume (xem 00-trien-khai)
```
Trạng thái: `scripts/tools/xem-cdc.sh`; `curl kafka-connect:8083/connectors?expand=status`.

## Giả lập và đối chiếu

`scripts/demo/demo.sh c all` (chạy trong WSL; role ghi `ioc_cdc_demo` chỉ ghi biểu mã `demo_cdc_*`). 6 bước: kiểm connector → nhập liệu (insert/update/delete) → sự kiện trên Redpanda → changelog Iceberg → `dbt run -s tag:cdc --vars '{cdc_enabled: true}'` → `cdc_recon_all`. Đạt khi 4/4 `RECON OK` (so số dòng và checksum). Hoàn tác: `demo.sh reset c` (changelog append-only vẫn giữ lịch sử).

Đối chiếu riêng: `docker exec ioc-airflow sh -c 'cd /opt/dbt && dbt run-operation cdc_recon_all --profiles-dir /opt/dbt'`.

Sau khi đổi dump: bảng `cdc_state_*` còn dòng của dump cũ, `cdc_recon_all` FAIL. Cách dọn ở [00-trien-khai](00-trien-khai.md) bước 7.
