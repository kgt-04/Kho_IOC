# Phase 06 — File (batch dir) → landing bất biến → raw Iceberg

## Context Links
- `src/data_loader/` · `data/contracts/` · `scripts/tests/test-external-source.sh` · `docs/guides/external-sources-guide.md`

## Overview
- **Ưu tiên:** Trung bình · **Trạng thái:** Chờ duyệt · **Ước lượng:** 1–1,5 ngày
- Loader giữ kiểm tra hợp đồng; thêm bước lưu **file gốc bất biến** lên MinIO (đáp ứng "lưu trữ được hết dữ liệu") rồi mới nạp vào raw Iceberg.

## Key Insights
- Bản vẽ lưu ý "nhiều file" → bố cục phân vùng theo ngày + khử trùng theo `sha256` + gom file nhỏ bằng Iceberg `optimize`.
- File bị từ chối vẫn lưu vào `landing/_rejected/` để truy vết (governance).

## Requirements
- Đường dẫn: `landing/<nguồn>/<thực_thể>/ingest_date=YYYY-MM-DD/<sha256>_<tên>`; file trùng `sha256` → bỏ qua, ghi log.
- Nạp raw qua Trino (thư viện `trino` Python) vào `iceberg.raw.ext_<nguồn>__<thực_thể>`.
- Đối chiếu số dòng file ↔ raw ghi vào `gov.recon_result`; nhật ký vào `gov.run_log`.

## Architecture
`inbox/` → loader (hợp đồng) → MinIO `landing/` (bất biến) → Trino INSERT → `raw.ext_*` → adapter `ext_*` → canonical

## Related Code Files
- Sửa: `src/data_loader/load_files.py` (thêm upload MinIO + ghi Trino), Dockerfile (thêm `trino`, `minio`/`boto3`)
- Sửa: `scripts/tests/test-external-source.sh` (trỏ sang Trino/Iceberg)

## Implementation Steps
1. Thêm upload landing + khử trùng sha256 + thư mục `_rejected`.
2. Đổi đích ghi raw sang Iceberg qua Trino; giữ schema-on-read (mọi cột varchar).
3. Ghi `gov.run_log`, `gov.recon_result`.
4. Chạy lại 17 kịch bản + 2 kịch bản mới: nạp trùng file; 500 file nhỏ rồi `optimize`.

## Todo List
- [ ] Upload landing · [ ] ghi Iceberg · [ ] log + recon · [ ] 19 kịch bản đạt

## Success Criteria
- 19/19 kịch bản đạt; file gốc tải lại được từ MinIO đúng `sha256`; số file dữ liệu Iceberg giảm sau `optimize`.

## Risk Assessment
- Ghi Trino từng dòng chậm với file lớn → ghi theo lô (`executemany`/batch INSERT) hoặc ghi Parquet rồi `register`.

## Security Considerations
- Bucket `landing` chỉ loader ghi; không ai xóa được (policy chỉ thêm); file nhạy cảm cân nhắc mã hóa phía server (SSE).

## Next Steps
- Phase 07 lên lịch loader bằng sensor.
