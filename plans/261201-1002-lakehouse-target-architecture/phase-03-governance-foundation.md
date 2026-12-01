# Phase 03 — Khung data governance (dùng chung cho mọi pha sau)

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D8 · bản vẽ: "từng bước đều phải kiểm soát, checking, đối chiếu mẫu, sample"
- Đã có: hợp đồng file (`data/contracts`), `ext_load_log`, mart `dq_*`, test chặn cột nhạy cảm

## Overview
- **Ưu tiên:** Cao · **Trạng thái:** Chờ duyệt · **Ước lượng:** 1,5–2 ngày
- Biến "governance" thành cơ chế tự động, có bảng kết quả, áp vào **mọi chặng** từ pha 04 trở đi.

## Key Insights
- Trino đọc được **cả nguồn lẫn Iceberg** → đối chiếu bằng **cùng một engine, cùng hàm** (`count`, `sum`, `checksum()`, `xxhash64`), tránh sai lệch do khác hệ.
- Đối chiếu mẫu: chọn ngẫu nhiên K khóa ở nguồn, so hash cả dòng ở đích.

## Requirements
- `gov.run_log`: mỗi lần chạy (pipeline, bước, bắt đầu/kết thúc, trạng thái, số dòng, người/hệ thống kích hoạt, `run_id`).
- `gov.recon_result`: mỗi chặng × bảng: số dòng nguồn/đích, checksum, % mẫu khớp, ngưỡng, kết quả.
- `gov.contract_registry`: hợp đồng đang hiệu lực (file, topic, model canonical) + phiên bản.
- `gov.pii_register`: cột nhạy cảm + cách xử lý (loại/che/mã hóa) → test tự động đối chiếu.
- Chính sách retention: Iceberg `expire_snapshots`, `remove_orphan_files`, `optimize`; vòng đời bucket landing.
- Lưu artefact dbt (`run_results.json`, `manifest.json`) vào `gov` để truy vết.

## Architecture
```
mỗi chặng (nguồn→raw, raw→silver, silver→dwh, dwh→mart)
   └─ macro reconcile(src, tgt, key, cols, sample_k) ─► gov.recon_result
dbt test / asset check ─► dq.* + gov.run_log ─► dashboard "Governance" (Metabase)
```

## Related Code Files
- Tạo: `src/dbt_lakehouse/macros/governance/reconcile.sql`, `.../sample_compare.sql`, `src/dbt_lakehouse/models/gov/*`, `data/governance/pii-register.yml`, `data/governance/retention-policy.yml`, `scripts/dwh/iceberg-maintenance.sql`
- Sửa: `scripts/dwh/metabase_dashboards.py` (+ dashboard Governance)

## Implementation Steps
1. Thiết kế 4 bảng `gov.*` (schema cố định, có contract).
2. Macro `reconcile`: đếm, checksum theo cột số, so mẫu K khóa; ngưỡng cấu hình; ghi kết quả; fail nếu vượt ngưỡng.
3. Hook dbt `on-run-end` ghi `gov.run_log` + tóm tắt `run_results`.
4. PII register + test: mọi cột trong register không được xuất hiện ở `silver/dwh/mart`.
5. Script bảo trì Iceberg theo retention (chạy tay ở pha này, lên lịch ở pha 07).
6. Dashboard Governance: tỉ lệ đối chiếu đạt, lần chạy lỗi, độ tươi dữ liệu.

## Todo List
- [ ] Bảng gov.* · [ ] macro reconcile + sample · [ ] hook run_log · [ ] PII register + test · [ ] script retention · [ ] dashboard

## Success Criteria
- Chạy thử trên 1 bảng: `gov.recon_result` ghi đúng; cố tình làm lệch 1 dòng → kiểm tra FAIL.
- Test PII FAIL khi cố tình đưa cột `Email` vào silver.

## Risk Assessment
- Checksum trên bảng lớn (`report_cell` 1,4 triệu dòng) tốn thời gian → checksum theo phân vùng/kỳ, đo ở pha 04.

## Security Considerations
- `gov.*` chứa tên người kích hoạt và khóa mẫu, không chứa giá trị nhạy cảm; user BI chỉ xem view tổng hợp.

## Next Steps
- Phase 04 dùng `reconcile` cho mọi bảng raw.
