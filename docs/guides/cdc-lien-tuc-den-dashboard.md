# CDC liên tục đến dashboard

Từ 07/12/2026, 4 bảng `report_form`, `report_sheet`, `report_row`, `report_cell` của kho stc (schema `public` trong DB nguồn `ioc_laocai`) đi theo CDC, không nạp batch Airflow nữa.

## Đường đi

```
DB nguồn ioc_laocai ──Debezium (slot dbz_ioc_cdc)──> Redpanda (topic raw.cdc_ioc_public__*)
  ──Iceberg sink──> changelog iceberg.raw.cdc_ioc_public__*   (chỉ thêm, mỗi sự kiện 1 dòng)
  ──dbt (merge)──> iceberg.raw.cdc_state_ioc_public__*        (trạng thái mới nhất, đã xử lý xóa)
  ──> silver (stg_report_form, stg_report_sheet) ──> dwh ──> mart_tien_do_bieu, mart_chat_luong_du_lieu
```

Chỉ `report_form` và `report_sheet` có model phía sau. `report_row`, `report_cell` dừng ở `cdc_state` (chưa model nào dùng, chờ bên nghiệp vụ xác nhận chỉ tiêu cần số liệu từng ô).

## Hai nhịp làm mới

| DAG | Lịch (giờ VN) | Làm gì |
|---|---|---|
| `ingest_raw_cdc_ioc` | 02:00, cùng các DAG nạp raw | dựng 4 bảng `cdc_state`; `core_silver_dwh` chờ nó như các nhóm nạp khác |
| `cdc_lam_moi` | mỗi 15 phút, 05:00–23:45 | chỉ dựng phần đi sau của `report_form`/`report_sheet`: cdc_state → silver → dwh → dq → mart (Write–Audit–Publish). Mất khoảng 1–2 phút/lần; độ trễ dashboard tối đa ~17 phút |

Ban đêm `cdc_lam_moi` không chạy để nhường pipeline đêm.

## Canh giữ

| DAG | Chu kỳ | Báo khi |
|---|---|---|
| `connect_watchdog` | 5 phút | task Kafka Connect FAILED (tự restart tối đa 3 lần) |
| `cdc_slot_watchdog` | 5 phút | slot không active, hoặc WAL giữ > 500 MB (`CDC_SLOT_WARN_MB`; trần cứng 2 GB `max_slot_wal_keep_size`, vượt thì slot bị huỷ và phải snapshot lại) |

Mỗi lần `cdc_lam_moi` còn chạy task `doi_chieu_cdc`: so số dòng nguồn với `cdc_state` của cả 4 bảng (script `cdc_recon_counts.py`), lỗi nếu lệch quá `CDC_RECON_TOLERANCE` (mặc định 50 dòng, vì nguồn vẫn đổi trong lúc so). Task này không chặn công bố mart, chỉ báo.

Đã thử sự cố (08/12/2026): tạm dừng connector Debezium (`PUT /connectors/cdc-ioc-source/pause`), ghi 10 thao tác vào nguồn, bật lại (`resume`). Slot bắt kịp trong vài giây, không mất sự kiện, phiên bản từng sheet ở nguồn và changelog khớp. Chưa thử dừng hẳn container Kafka Connect hay Redpanda.

Trên OpenMetadata: dịch vụ `ioc-kafka-connect` (2 connector kèm trạng thái, độ trễ slot) và lineage một đường thẳng cho từng bảng; cập nhật bởi `scripts/tools/om-sync-cdc.py` (cron 06:00).

## Cấu hình và quay về batch

- `dbt_project.yml`: `cdc_enabled: true`, `cdc_tables: [...]`. Đặt `cdc_enabled: false` thì 4 model `raw_public__report_*` bật lại và silver đọc batch như trước.
- Macro `union_engines` (`macros/union-engines-and-ext.sql`) chọn `raw_cdc_state_ioc_public__<bảng>` cho kho `public` khi bảng nằm trong `cdc_tables`.
- Test có model mart làm cha (so mart với dwh/dq) **không chạy ở bước dq/core** của `cdc_lam_moi` và `mart_chat_luong_du_lieu` (khi đó mart còn bản cũ), chỉ chạy ở bước ghi-và-kiểm của mart.

## Thử với dữ liệu giả lập

`scripts/tools/gia-lap-cdc.sh` giả lập cán bộ thao tác (tạo biểu, sửa ô, đổi trạng thái hợp lệ) trên DB nguồn bằng role `ioc_cdc_demo`. Mọi sheet giả có `source='gia_lap_cdc'`; chỉ sửa/xóa trên chính chúng.

```
scripts/tools/gia-lap-cdc.sh run [giây] [số thao tác]   # mặc định 5-10 giây giờ hành chính, 60 giây ngoài giờ; tự nghỉ 02:00-05:00
scripts/tools/gia-lap-cdc.sh status | once | clean
```

**Phải `clean` trước 02:00** nếu không pipeline đêm đưa dữ liệu giả vào dashboard chính thức. Sau `clean`, `cdc_lam_moi` đưa dashboard về số thật trong 15 phút.
