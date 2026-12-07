# Mô tả pipeline OpenMetadata: kết quả (07/12/2026)

## Đạt
- 32 pipeline (31 DAG `ioc-airflow` + `ioc-collector.thu-thap-demo`): đủ 10 mục (Làm gì, Kích hoạt/lịch, Lấy dữ liệu từ, Ghi vào, Gọi những gì, Các bước, Chờ DAG nào, Báo cho, Khi lỗi, Xem ở đâu) + khối auto.
- Mọi task (kể cả task Cosmos `raw.*`, `core.*`, `dq.*`) có mô tả 1 câu. Không còn chữ "chưa có mô tả viết tay" ở 32 pipeline.
- Độ dài mô tả: min 1035, max 2254, trung bình 1606 ký tự. Không chứa mật khẩu/token (quét giá trị `.env` + mẫu password/token).
- Idempotent: chạy `om-sync-airflow.py` + `om-sync-gateway.py` lần 2, băm toàn bộ mô tả + mô tả task không đổi.
- Giữ chữ tay: thử `merge()` (chữ trước/sau khối giữ nguyên, chỉ khối đổi; mô tả cũ không có khối thì thêm khối vào cuối).

## Thay đổi
- Mới: `infra/openmetadata/dag-descriptions.yaml` (phần viết tay: 31 DAG + collector, mẫu mô tả task theo regex, mặc định theo tiền tố `ingest_raw_`/`mart_`).
- Mới: `scripts/tools/om-pipeline-facts.py` (lịch diễn giải, Asset, bảng đọc/ghi từ manifest qua `lakehouse_dag_groups`, danh sách bước) và `om-pipeline-description.py` (ghép + merge khối). Cả hai chỉ tính, không ghi.
- Sửa: `om-sync-airflow.py` (ghi mô tả + mô tả task; bỏ dòng "Lịch:"), `om-sync-gateway.py` (mô tả collector cùng module), `om-enrich-catalog.py` (BỎ `describe_pipelines` để chỉ MỘT nơi ghi mô tả pipeline). `om-sync-all.sh` giữ nguyên vị trí hai bước (đã có), chỉ thêm ghi chú.
- Docs: mục 6b mới + sửa bảng mục 1 và mục 6 của `docs/guides/dung-openmetadata-de-theo-doi.md`.

## Lệch so với yêu cầu
- Dấu khối: OpenMetadata XÓA chú thích HTML `<!-- -->` khi lưu (khối bị lặp ở lần chạy thứ 2, đã phát hiện và sửa, mô tả đã được ghi lại sạch). Dùng `[//]: # (auto:begin)` / `[//]: # (auto:end)` (markdown, không hiện khi vẽ, sống sót qua OM).
- OM coi `<chữ>` là thẻ HTML và làm hỏng cả mô tả: mã tự đổi `<x>` thành `{x}`.
- Có 31 DAG (không phải 30): thêm `ingest_files_demo`. Tổng 32 pipeline, không phải 31.
- Mô tả task do người sửa tay được giữ (task tự sinh mang dấu `[//]: # (auto)` cuối mô tả).

## Giới hạn
- Bảng đọc/ghi của DAG dbt lấy từ manifest dbt trên máy chạy script; thiếu manifest thì bỏ phần đó.
- "Giờ VN" của cron suy từ cấu hình (docs ghi 02:00 giờ VN), không đọc múi giờ Airflow.
- Raw hiện không có task kiểm tra riêng nên bước ghi "0 task kiểm tra"; kiểm tra raw là đối chiếu ở post-hook.
- Lúc kiểm cú pháp có thể đã sinh một thư mục cache bytecode trong `scripts/tools` (git bỏ qua); chưa xóa vì hook chặn lệnh.

## Câu hỏi mở
- `ingest_raw_*` hiện ghi "Không chờ DAG nào" (chạy theo lịch 02:00): có muốn ghi rõ hơn không?
- Có muốn thêm chế độ `--check` cảnh báo khi DAG mới chưa có mô tả viết tay trong YAML?
