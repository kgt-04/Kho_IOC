# Kết quả WAP + nạp tăng dần + dry run (03/12/2026)

## Nạp raw (giây mỗi model, gồm cả đối chiếu)

| Model | Dòng | Full + checksum (như cũ) | Tăng dần lần 1 | Lần 2 | Tăng dần + checksum tuần |
|---|---|---|---|---|---|
| public__report_cell_change (append) | 124.981 | 29,1 | 10,4 (0 dòng) | 10,0 (0) | 5,6 (0) |
| public__audit_record (append) | 47.700 | 15,0 | 10,3 (0) | 9,7 (0) | 3,8 (0) |
| phuonglaocai__report_cell_change (append) | 5.457 | 10,3 | 8,9 (0) | 14,5 (0) | 3,3 (0) |
| public__report_sheet (watermark) | 1.627-1.628 | 24,9 | 10,5 (merge 1) | 10,1 (0) | 4,6 (0) |
| public__report_version (watermark) | 3.268 | 2,7 | 2,8 (0) | 9,9 (0) | 1,9 (0) |

- Số đo nhiễu (agent khác chạy song song; cột checksum tuần lại nhanh nhất). Chỉ kết luận được: lần 2 chỉ ghi phần thay đổi; thời gian lợi chưa rõ ở cỡ bảng này.
- Full: `raw_ioc_dieu_hanh__phan_anh` 718 = nguồn 718.
- Sau lần 2: số dòng tgt = src ở cả 5 bảng (recon light OK).
- Nguồn `report_sheet` đổi thật trong lúc đo (pg_stat: 2 insert, 1 delete; không phải do agent này): merge lấy dòng mới, hook xóa dòng bị xóa cứng. Checksum tuần 06:51 FAIL (1628/1627) do dòng mới chèn giữa nạp và đối chiếu; chạy lại: merge 1, OK.
- Giả lập ở raw `report_version` (xóa 1 dòng thật, thêm 1 dòng ma): một lần chạy tăng dần khôi phục đúng (3268, ma = 0).
- Snapshot Iceberg cũ còn nguyên sau full_refresh.
- `assert_recon_latest_ok`: FAIL đúng khi checksum tuần FAIL, PASS sau khi chạy lại; PASS cuối cùng cùng `assert_no_pii_columns`.

## WAP (mart_dieu_hanh__phan_anh)

| Ca | Kết quả |
|---|---|
| run + test wap, chưa publish | snapshot bảng thật không đổi |
| publish_marts | snapshot mới, 718 dòng |
| Cố ý lỗi: xóa 174 dòng ở bản audit (544) | test `assert_mart_phan_anh_khop_dwh` FAIL, không publish, bảng thật giữ 718 và snapshot cũ |
| publish model chưa có audit (kèm 1 model có) | lỗi, dừng trước khi công bố |
| user bi | đọc mart được; audit Access Denied; show schemas không thấy audit_ |
| rollback_to_snapshot | lùi và trả lại được |

Ca lỗi không sửa file nào trong repo. `infra/trino/etc/rules.json` không cần sửa.

## Dry run và demo

- `dbt-dry-run.sh raw_public__report_version mart_dieu_hanh__phan_anh`: ĐẠT, 81 giây; incremental lần 2 merge 0; schema dryrun_ đã xóa; không có dòng dryrun trong gov.
- `demo.sh a all`: 7/7 bước ĐẠT.

## Việc cho phía DAG / lưu ý
- Hằng tuần truyền `{recon_mode: full}`.
- Lineage OpenLineage/Cosmos khi chạy wap sẽ trỏ vào `audit_mart_*`, publish_marts không phát lineage: cần kiểm tra trong OpenMetadata (chưa kiểm).
- Test với wap để mặc định indirect selection.
- Thêm test mới `tests/mart/assert_mart_phan_anh_khop_dwh.sql`; chỉ mart phản ánh có test riêng, mart khác chưa có.

## Chưa thử
Cờ CLI `--full-refresh` (đã thử var `full_refresh`), mode chạy không đối số của dry run (tự dò model đổi), `iceberg_maintenance` sau khi thêm audit_, chạy toàn bộ DAG, publish nhiều mart một lượt thành công.

## Câu hỏi
- Dev IOC: sửa dòng `report_sheet`/`report_version` có luôn đổi `updated_at_utc`? `tsc_*.nap_luc` có đổi khi sửa?
- Ai đang ghi vào `ioc_laocai.public.report_sheet` khoảng 06:45-06:51 UTC?
