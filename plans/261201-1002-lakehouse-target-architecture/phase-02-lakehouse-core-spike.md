# Phase 02 — Spike lõi lakehouse (CỔNG GO/NO-GO)

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D1, D2 · phase 01 · `legacy/dbt_postgres/` hiện tại

## Overview
- **Ưu tiên:** Cao · **Trạng thái:** Xong — GO (01/12), xem reports/spike-phase-02-results.md · **Ước lượng:** 1 ngày
- Dựng tối thiểu gateway (giả lập WSO2) + SeaweedFS (S3) + Trino + Iceberg (catalog JDBC) và chứng minh các điểm rủi ro kỹ thuật **trước** khi chuyển đổi thật. **Dừng lại báo kết quả** cho người dùng.

## Key Insights
- Rủi ro chưa kiểm chứng: dbt-trino có hỗ trợ `contract: enforced`? CTE đệ quy (`dim_don_vi`)? Giữ lịch sử snapshot khi dbt tạo lại bảng? Trino pass-through `system.query` để tái dùng macro unpivot Postgres?
- Trino mặc định bắt buộc HTTPS khi bật xác thực mật khẩu.

## Requirements
- Chức năng: tạo/đọc bảng Iceberg trên MinIO; Trino đọc Postgres nguồn bằng `dwh_reader`; dbt-trino chạy 1 model raw + 1 silver có contract; Metabase truy vấn được qua Trino.
- Phi chức năng: đo RAM thực tế từng container khi rảnh và khi chạy dbt.

## Architecture
```
SeaweedFS (S3) ◄── Iceberg data/metadata  ·  nguồn đi qua gateway nginx
Trino ── catalog iceberg (type=jdbc → DB iceberg_catalog trong dwh-postgres)
      └─ catalog src_ioc (connector postgresql → gateway:5432 → ioc-laocai-pg18, user dwh_reader)
dbt-trino ──► Trino ;  Metabase (driver Starburst/Trino) ──► Trino
```

## Related Code Files
- Sửa: `docker-compose.yml` (+ `gateway`, `seaweedfs`, `trino`, `dbt-trino`), `.env.example`
- Tạo: `infra/trino/etc/` (config.properties, jvm.config, catalog/iceberg.properties, catalog/src_ioc.properties, rules.json), `src/dbt_lakehouse/` (khởi đầu từ spike, thành dự án chính ở pha 04)
- Báo cáo: `plans/261201-1002-lakehouse-target-architecture/reports/spike-phase-02-results.md`

## Implementation Steps
1. Thêm gateway nginx + SeaweedFS (1 container, volume riêng, 127.0.0.1), tạo bucket `landing`, `lakehouse`, `backup`.
2. Tạo DB `iceberg_catalog` trong `dwh-postgres`; cấu hình catalog Trino `iceberg` (jdbc) + `src_ioc` (postgresql, `dwh_reader`).
3. Bật HTTPS tự ký + password file + file-based access control (user `bi` chỉ đọc `mart_*`).
4. Thử: CTAS `src_ioc.public.report_form` → `iceberg.raw.report_form`; time travel `FOR VERSION AS OF`; `ALTER TABLE … EXECUTE optimize`; `checksum()` cùng bảng ở hai catalog.
5. Thử pass-through: `TABLE(src_ioc.system.query(query => '<SQL unpivot to_jsonb>'))` cho 1 bảng biểu phẳng.
6. dbt-trino: 1 model raw + 1 model silver có `contract: enforced`; thử CTE đệ quy; thử chiến lược giữ snapshot khi chạy lại.
7. Metabase: thêm kết nối Trino, chạy lại 3 card mẫu.
8. Đo RAM; viết báo cáo + đề xuất go/no-go.

## Todo List
- [x] Gateway + SeaweedFS + bucket · [ ] Trino + 2 catalog · [ ] HTTPS + access control
- [x] CTAS / time travel / optimize / checksum · [x] pass-through unpivot
- [x] dbt-trino: contract, CTE đệ quy, giữ snapshot · [x] Metabase→Trino · [x] đo RAM + báo cáo

## Success Criteria (go)
- Bước 4–7 chạy được hoặc có cách thay thế rõ ràng; tổng RAM ≤ 9 GB khi chạy dbt; `checksum()` khớp giữa nguồn và Iceberg cho bảng thử.
- **No-go** nếu: dbt-trino không đáp ứng contract và không thay được bằng test, hoặc RAM vượt WSL → báo lại để quyết định.

## Risk Assessment
- Trino JVM tốn RAM → giới hạn heap 2 GB, `query.max-memory` nhỏ.
- Driver Metabase cho Trino không tương thích phiên bản → ghim cặp phiên bản đã thử.

## Security Considerations
- SeaweedFS/Trino chỉ bind `127.0.0.1`; khóa S3 và mật khẩu Trino trong `.env`; `dwh_reader` giữ quyền theo cột như hiện tại.

## Next Steps
- Go → phase 03. No-go → họp lại với người dùng.
