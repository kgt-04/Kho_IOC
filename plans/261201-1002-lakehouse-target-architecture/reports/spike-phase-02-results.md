# Báo cáo spike pha 02 — lõi lakehouse (cổng go/no-go)

- Ngày: 01/12/2026 · Máy: WSL 10 GB (giữ nguyên theo ADR A4)
- Thành phần: gateway nginx 1.30.6 (giả lập WSO2) · SeaweedFS 4.53 (S3) · Trino 483 · Iceberg (catalog JDBC trong `dwh-postgres`) · dbt-core 1.12.7 + dbt-trino 1.12.0 · Metabase v0.58.37 (driver Starburst)

## Kết luận: **GO** — đề xuất sang pha 03

## Kết quả từng điểm rủi ro

| # | Kiểm tra | Kết quả | Bằng chứng |
|---|---|---|---|
| 1 | Nguồn đi qua gateway | ĐẠT | `psql -h gateway` đọc `org_unit` = 59; nhật ký gateway ghi phiên TCP (client, upstream, bytes, thời lượng) |
| 2 | Trino đọc nguồn (`src_ioc`, role `dwh_reader`) → ghi Iceberg trên S3 | ĐẠT | CTAS `report_form` 269 dòng; `report_cell` **1.436.488 dòng trong 8 giây** |
| 3 | Đối chiếu cùng engine (count + `checksum()`) | ĐẠT | `report_form`: 3 cột khớp; `report_cell`: count + 3 cột khớp tuyệt đối (đối chiếu 4 giây) |
| 4 | Time travel Iceberg | ĐẠT | `FOR VERSION AS OF` trả 269 dòng (snapshot đầu) so với 272 hiện tại |
| 5 | Gom file nhỏ (`optimize`) | ĐẠT | 2 file → 1 file |
| 6 | Pass-through SQL Postgres (`src_ioc.system.query`) để tái dùng macro unpivot `to_jsonb` | ĐẠT | 124.125 cặp (cột, giá trị) từ `ioc_stc_bieu.ns_01_2` |
| 7 | Phân quyền Trino (file-based) | ĐẠT | `bi` đọc `mart_*`: được; đọc raw / nguồn / tạo bảng: **bị từ chối** |
| 8 | dbt-trino: kết nối HTTPS có kiểm tra chứng chỉ | ĐẠT | `dbt debug`: connection ok |
| 9 | dbt `contract: enforced` | ĐẠT | Cố tình đổi `sort_order` sang varchar → dbt chặn: "data type mismatch" |
| 10 | CTE đệ quy (`dim_don_vi`) | ĐẠT | 51 dòng = mốc Postgres, cấp sâu nhất 2 |
| 11 | Giữ lịch sử khi dbt chạy lại (`on_table_exists: replace`) | ĐẠT | 3 lần chạy → 3 snapshot |
| 12 | Metabase → Trino (user `bi`) | ĐẠT | Truy vấn mart: `completed`; đọc raw: bị từ chối |

## RAM (mục tiêu phần thêm mới ≤ 2,5 GB)

| Container | Nhàn rỗi | Đỉnh khi CTAS 1,4 triệu dòng | `mem_limit` |
|---|---|---|---|
| Trino | 1,07 GB | 1,31 GB | 1,5 GB |
| SeaweedFS | 116 MB | 311 MB | 512 MB |
| Gateway | 5 MB | 5 MB | 64 MB |
| **Tổng phần mới** | ~1,2 GB | **~1,6 GB** | |

WSL sau spike: dùng ~7,2 GB / 10 GB, còn ~2,3 GB khả dụng (gồm Metabase ~1 GB và dự án khác `station-pipeline`).
Dung lượng: `report_cell` 309 MB trên Postgres → ~31 MB Parquet ZSTD trên S3.

## Vấn đề gặp & đã xử lý

| Vấn đề | Xử lý |
|---|---|
| MinIO đã archive (04/2026), không còn image | Đổi sang SeaweedFS (ADR A1) |
| Mount lồng `secrets` trong `/etc/trino` read-only → container không khởi động | Mount riêng `/etc/trino-secrets` |
| Iceberg JDBC catalog **không tự tạo** bảng metadata → "Cannot check and eventually update SQL schema" | `scripts/lakehouse/iceberg-jdbc-catalog-schema.sql` (schema V1), gắn vào init `dwh-postgres` |
| File access control chặn hàm bảng `system.query` | Thêm mục `functions`/`procedures` trong `rules.json`, bật `security.refresh-period=30s` |
| `dbt-trino` phụ thuộc service ở profile khác | Chạy với `--profile tools --profile lakehouse` |

## Rủi ro còn mở

1. **Lỗi catalog xảy ra 1 lần** ở lần dbt chạy đầu (sau khi đã tạo bảng metadata), không để lại stack trace; thử tái hiện 3 lần (xóa schema, chạy 2 luồng) **không lặp lại**. Giảm thiểu: retry ở Dagster (pha 07); theo dõi.
2. Metabase nối Trino bằng `SSLVerification=NONE` (chứng chỉ tự ký) — chấp nhận ở dev; prod dùng chứng chỉ thật hoặc nạp cert vào truststore.
3. RAM còn ~2,3 GB: pha 07 (Dagster) và 09 (Redpanda + Connect) phải đo lại; có thể tạm tắt Metabase khi chạy CDC.
4. Image dbt-trino không có `git` → chỉ ảnh hưởng nếu dùng package dbt từ git (hiện không dùng).

## Thay đổi mã nguồn
- `docker-compose.yml`: + `gateway`, `seaweedfs`, `trino` (profile `lakehouse`), `dbt-trino` (profile `tools`); `dwh-postgres` + biến/catalog schema.
- `infra/gateway/nginx.conf`, `infra/seaweedfs/entrypoint.sh`, `infra/trino/etc/*` (config, jvm, 2 catalog, rules.json).
- `scripts/lakehouse/generate-trino-secrets.py`, `scripts/lakehouse/iceberg-jdbc-catalog-schema.sql`; `scripts/dwh/init-dwh.sh` (+ role/DB `iceberg_catalog`).
- `src/dbt_lakehouse/` (khung dự án + 4 model spike, sẽ mở rộng ở pha 04–05).
- `docs/naming-conventions-lakehouse.md`, `docs/adr/adr-001-lakehouse-target-architecture.md`; `.env.example`, `.gitignore`.

## Câu hỏi còn mở
- Đồng ý GO sang pha 03 (khung governance)?
- Lịch chạy mong muốn và kênh cảnh báo (cần cho pha 07).
