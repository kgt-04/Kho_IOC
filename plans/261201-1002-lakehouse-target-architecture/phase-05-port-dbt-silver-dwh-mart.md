# Phase 05 — Chuyển silver / dwh / mart sang dbt-trino (chạy song song đối chiếu)

## Context Links
- Phase 04 · `legacy/dbt_postgres/models/{silver,gold}` · `docs/guides/external-sources-guide.md` (4 model canonical)

## Overview
- **Ưu tiên:** Cao · **Trạng thái:** Xong phần port (01/12) — còn 2 test governance FAIL chờ quyết định, xem reports/phase-05-port-results.md · **Ước lượng:** 2,5–3,5 ngày
- Chuyển ~35 model sang SQL Trino, tách gold thành `dwh` (dim/fct dùng chung) và `mart_<lĩnh_vực>` (bảng phục vụ BI); `dq_*` sang namespace `dq`.

## Key Insights
- Phần phải viết lại: `::kiểu` → `CAST`, regex `~` → `regexp_like`, `md5(...)::uuid` → `to_hex(md5(to_utf8(...)))`, `extract(epoch …)` → `date_diff`, `to_date` → `date_parse`, CTE đệ quy (tùy kết quả spike).
- Logic nghiệp vụ, tên cột, hợp đồng canonical **giữ nguyên** → mart và dashboard không đổi ý nghĩa.

## Requirements
- 4 model canonical giữ `contract: enforced` (hoặc test kiểu cột tương đương nếu spike cho thấy không hỗ trợ).
- Mart cho từng dashboard: `mart_tien_do_bieu`, `mart_chat_luong_du_lieu`, `mart_chi_tieu`, `mart_hoat_dong`, `mart_dieu_hanh`, `mart_tai_san_cong`.
- Đối chiếu song song: mỗi bảng dwh/mart Trino so với bảng gold Postgres tương ứng (số dòng + checksum + mẫu).

## Architecture
`raw` → `silver` (stg_*, canonical, adapter ext_*) → `dwh` (dim_*, fct_*) → `mart_*` / `dq` ; mỗi mũi tên có `reconcile`.

## Related Code Files
- Tạo: `src/dbt_lakehouse/models/{silver,dwh,mart,dq}/**`, macro dialect `src/dbt_lakehouse/macros/compat/*.sql`
- Không sửa: `legacy/dbt_postgres/` (giữ làm mốc tới pha 08)

## Implementation Steps
1. Viết macro tương thích (hash, ép kiểu, khoảng thời gian) để giảm sửa lặp.
2. Chuyển silver → chạy test → đối chiếu với `silver` Postgres.
3. Chuyển dwh (dim/fct) → test → đối chiếu.
4. Tạo mart theo dashboard; chuyển dq.
5. Chạy toàn bộ test (mốc hiện tại: 75 test).

## Todo List
- [x] Macro tương thích · [x] silver + đối chiếu · [x] dwh + đối chiếu · [x] mart_* (16 bảng) · [x] dq · [ ] toàn bộ test đạt (37/39: 2 FAIL governance có nguyên nhân rõ)

## Success Criteria
- Khớp mốc: 2.107 tờ khai, 717 biểu, 1.267.318 ô số liệu (gồm `demo`), kết quả 4 kiểm tra DQ giống hệt (89 / 19 / 4 / 0).
- 100% test đạt; `gov.recon_result` đạt cho mọi bảng dwh/mart.

## Risk Assessment
- Khác biệt ngữ nghĩa ngầm (làm tròn số, so sánh chuỗi, NULL trong `||`) → đối chiếu checksum bắt được; sửa theo từng bảng.

## Security Considerations
- `mart_*` không chứa cột định danh cá nhân; access control Trino: `bi` chỉ đọc `mart_*` và view tổng hợp `gov`.

## Next Steps
- Phase 06, 07 song song; rồi phase 08.
