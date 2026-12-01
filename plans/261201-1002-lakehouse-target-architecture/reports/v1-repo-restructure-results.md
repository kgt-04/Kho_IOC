# Kết quả cấu trúc lại repo cho v1 (01/12/2026)

Phạm vi: chỉ đổi vị trí file + cập nhật tham chiếu. Không sửa logic nghiệp vụ, không commit/tag, không xóa dữ liệu/volume.
Tracked: `git mv` (đã vào index dưới dạng rename, chưa commit). Chưa theo dõi/ignored: `mv`.

## 1. Ánh xạ đường dẫn cũ → mới

| Cũ | Mới | Cách |
|---|---|---|
| scripts/dwh/init-dwh.sh | infra/postgres/init-dwh.sh | git mv |
| scripts/dwh/create-source-reader.sql | infra/postgres/create-source-reader.sql | git mv |
| scripts/lakehouse/iceberg-jdbc-catalog-schema.sql | infra/postgres/iceberg-jdbc-catalog-schema.sql | mv |
| scripts/lakehouse/generate-trino-secrets.py | scripts/setup/ | git mv |
| scripts/dwh/provision-metabase.py, metabase_dashboards.py | scripts/bi/ | git mv |
| scripts/dwh/test-external-source.sh | scripts/tests/ | git mv |
| scripts/lakehouse/test-cdc.sh, iot-recon-timescale-kafka-iceberg.py | scripts/tests/ | mv |
| scripts/dwh/generate-dbt-raw-layer.py, generate-sample-files.py | scripts/tools/ | git mv |
| scripts/dump_explorer.py, check_checksums.sh | scripts/tools/ | git mv |
| scripts/lakehouse/generate-dbt-lakehouse-raw.py, cdc-change-generator.py, cdc-sandbox-seed-from-source.sh | scripts/tools/ | mv |
| scripts/lakehouse/decommission-legacy-dwh.sh | scripts/ops/ | mv |
| scripts/restore_uat_db.sh, restore_docker_db.sh, post_restore_sanitize.sql | scripts/ops/ | git mv |
| src/cam_306/ | src/iot_station/ (nội dung giữ nguyên) | git mv (thư mục) |
| src/dbt/ | legacy/dbt_postgres/ | git mv (thư mục) |
| docs/system-architecture.md | docs/architecture/ | mv (md bị .gitignore) |
| docs/diagrams/ | docs/architecture/diagrams/ | git mv |
| docs/naming-conventions-lakehouse.md, external-sources-guide.md | docs/guides/ | mv |
| docs/runbook_uat_restore.md | docs/guides/ | git mv |
| docs/schema-public-chi-tiet.md, schema-cac-nhom-chi-tiet.md | docs/reference/ | mv |
| docs/database_architecture.md, docs/ref_*.sql | docs/reference/ | git mv |
| docs/context_promt.md, original_prompt.txt, de_roadmap.md | docs/archive/ | git mv |
| docs/dwh-pipeline-guide.md | docs/archive/ | mv |
| promt.txt (gốc) | docs/archive/promt.txt | git mv |
| docs/explore.txt (rỗng) | xóa | git rm |

Điều chỉnh so với cấu trúc đích (lý do):
- **Gateway mount `./infra/gateway` → `/etc/nginx`** (không phải `/etc/nginx/conf.d`): nginx.conf có khối `stream {}` (TCP 5432/5442)
  nên phải là file cấu hình chính, không nhét được vào conf.d (nằm trong `http {}`). Mount cả `/etc/nginx` → `nginx -t` và
  `nginx -s reload` chạy không cần cờ `-c`. Cấu hình không dùng `mime.types` nên không thiếu gì; entrypoint image bỏ qua conf.d.
- **`create-source-reader.sql` sang infra/postgres**: không còn nằm trong mount `./scripts:/scripts` của container nguồn →
  hướng dẫn đổi sang `psql ... -f - < infra/postgres/create-source-reader.sql` (stdin). Không phải tạo lại container nguồn.
- Mount `./scripts:/scripts:ro` của `ioc-laocai-pg18` giữ nguyên; `restore_docker_db.sh` dùng `/scripts/ops/post_restore_sanitize.sql`.
- `generate-dbt-raw-layer.py` (danh sách bảng nguồn – nguồn sự thật cho generator lakehouse) để ở scripts/tools, ghi ra `legacy/dbt_postgres`.
- `docs/guides/external-sources-guide.md`: đường dẫn adapter/sources trỏ sang `src/dbt_lakehouse/models/...` (file thật hiện ở đó) thay vì dự án cũ.

## 2. Sửa tham chiếu

- docker-compose.yml: mount dwh-postgres (infra/postgres/*), gateway (thư mục), iot-db/poller/viewer/grafana (src/iot_station/...), chú thích.
- Script: `generate-dbt-raw-layer.py` (RAW_DIR → legacy/dbt_postgres), `generate-dbt-lakehouse-raw.py` (đường dẫn import generator cũ),
  `dump_explorer.py` (gốc repo thêm 1 cấp dirname), `test-cdc.sh` (GEN + seed), `restore_*.sh`, chú thích usage mọi script.
  `cd "$(dirname "$0")/../.."` và `parents[2]` vẫn đúng (độ sâu không đổi).
- `.env.example`: `DBT_PROFILES_DIR=./src/dbt_lakehouse`. (`.env` không đụng.)
- Docs: link tương đối trong architecture/, guides/, archive/, reference/; plan.md + phase-0x (không sửa reports/ lịch sử).
- `src/data_loader/landing_store.py` (docstring), `infra/trino/etc/config.properties` (chú thích), header `_sources.yml` sinh tự động.
- Grep cuối (trừ plans/*/reports, legacy/, backups/): không còn `scripts/dwh`, `scripts/lakehouse`, `src/cam_306`, `src/dbt/`,
  `docs/<file cũ>`. Còn sót có chủ ý: phase-03 nhắc `scripts/dwh/iceberg-maintenance.sql` (file dự kiến, chưa từng tồn tại);
  `src/iot_station/.gitignore` có dòng `promt.txt` (của dự án con).
- README.md gốc viết lại cho v1.

## 3. Kết quả kiểm tra (thật)

| Kiểm tra | Kết quả |
|---|---|
| `docker compose --profile lakehouse/orchestration/bi/cdc/iot/tools config --quiet` | OK |
| `generate-dbt-lakehouse-raw.py` chạy từ vị trí mới | 102 model; `diff -r` với bản trước: giống hệt |
| `bash -n` mọi .sh, `ast.parse` các .py đã di chuyển; `dump_explorer.py` tìm đúng dump mặc định | OK |
| Gateway recreate (mount thư mục) + sửa nginx.conf bằng editor → container thấy ngay → `nginx -t && nginx -s reload` | OK, không cần recreate |
| Trino đọc `src_ioc.public.org_unit` qua gateway | 59 dòng, log gateway `tcp ... status=200` |
| iot-*: `docker rmi -f ioc-iot-poller:local ioc-iot-viewer:local` → `up -d` dựng lại từ src/iot_station | db healthy, viewer 200, grafana 200, mount trỏ src/iot_station |
| Poller gọi API qua gateway | log gateway `api ... /iot-partner/stations... status=200 upstream_status=200` |
| `dbt-trino run --select path:models/mart` | Lần 1 lỗi `Cannot check and eventually update SQL schema` (xem mục 4); chạy lại: PASS=20 ERROR=0 |
| `dbt-trino test` | PASS=44 WARN=0 ERROR=0 (assert_recon_latest_ok đạt) |
| Dagster GraphQL loadStatus (cả sau reloadWorkspace) | LOADED; 6 daemon healthy |
| `python3 scripts/bi/provision-metabase.py` | "lỗi truy vấn: 0"; /api/health ok |
| `bash scripts/tests/test-external-source.sh --no-dbt` | 11 đạt, 0 thất bại |
| dwh-postgres sau recreate | mount `infra/postgres/*` đúng, healthy |

## 4. Sự cố trong lúc làm & vấn đề còn lại

1. **`docker compose run dbt-trino` đã tự tạo lại `ioc-dwh-pg`** (07:06:39, ~2 s) vì đổi mount ở dwh-postgres (phụ thuộc của trino).
   Hệ quả: (a) lệnh dbt đầu tiên lỗi ở catalog Iceberg JDBC — chạy lại đạt; (b) **task `iceberg-sink-iot-stations-raw` của
   ioc-kafka-connect FAILED** (`UncheckedSQLException: Failed to get table raw.iot__stations_raw`, 07:07:00). Hai connector còn lại RUNNING.
   Không mất dữ liệu: bản ghi còn trong topic Redpanda `iot.stations.raw`, sink đọc tiếp từ offset đã commit.
   **CẦN LÀM (đã thử nhưng bị chặn quyền):** `curl -X POST localhost:8083/connectors/iceberg-sink-iot-stations-raw/tasks/0/restart`
   (chỉ restart task qua REST, không restart container).
2. Recreate gateway làm Debezium mất kết nối replication 1 lần (07:05:50 "Producer failure"); đã tự nối lại — slot `dbz_lakehouse_cdc` active, task RUNNING.
3. Container `ioc-kafka-connect-iot-tmp` không còn trong `docker ps -a` (tôi không thao tác với nó; có thể người khác đã gỡ). ioc-kafka-connect được ai đó khởi động lại 2 lần trong phiên.
4. File rỗng `checking.txt` xuất hiện ở gốc repo lúc 14:08 (không phải do tôi tạo) — để nguyên.
5. `.env` vẫn có `DBT_PROFILES_DIR=./src/dbt` (cũ, không service nào dùng) — người dùng tự sửa nếu muốn.
6. `__pycache__/` trong scripts/bi, scripts/tools (đã .gitignore; hook chặn xóa).
7. Đổi tên được git ghi nhận dạng rename trong index (223 mục R); file .md trong docs/ bị .gitignore (`docs/**/*.md`) nên không theo dõi — xem lại quy tắc ignore trước khi commit v1.
8. Lỗi race "Cannot check and eventually update SQL schema" của Iceberg JDBC catalog chỉ xuất hiện khi dwh-postgres đang khởi động lại; nên cân nhắc retry trong Dagster.

## Câu hỏi mở
- Cho phép restart task sink IoT (mục 4.1)?
- Có bỏ dòng `docs/**/*.md` khỏi .gitignore để tài liệu v1 được commit không?
