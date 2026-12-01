# Pha 07b — Chuyển điều phối Dagster → Apache Airflow + OpenLineage (kết quả)

Ngày: 01/12/2026 · Quyết định: [ADR-002](../../../docs/adr/adr-002-orchestration-airflow-openlineage.md) · Không commit/tag.

## 1. Đã làm gì
- Dựng **Airflow 3.4.0** (LocalExecutor, `astronomer-cosmos 1.16.0`, `apache-airflow-providers-openlineage 2.21.0`) trong 1 container `ioc-airflow`
  (scheduler + dag-processor + api-server; không triggerer). Profile `orchestration`, UI `127.0.0.1:8085`.
- Dựng **Marquez 0.51.1** (API + web) profile `lineage`: `ioc-marquez` (API `127.0.0.1:5000`), `ioc-marquez-web` (UI `127.0.0.1:3010`). DB `marquez` trong `dwh-postgres`.
- 4 DAG trong `src/airflow/dags/`: `lakehouse_daily`, `iceberg_maintenance`, `ingest_files_<nguồn>` (sinh từ `data/contracts/*.yml`; hiện `ingest_files_demo`), `alert_drill` (diễn tập cảnh báo, chạy tay).
- OpenLineage: provider gửi sự kiện task; Cosmos phát sự kiện dbt (dataset vào/ra từng model) → Marquez, namespace job `ioc-lakehouse`.
- Dọn Dagster: container đã dừng + xóa, service bỏ khỏi compose, mã `git mv src/orchestration legacy/dagster`, init bỏ role/DB `dagster` (DB cũ trong `dwh-postgres` **giữ nguyên**), image `ioc-dagster:local` đã xóa.

## 2. Phiên bản ghim (kiểm PyPI/Docker Hub, tất cả phát hành ≤ 17/11/2026)
| Gói | Bản | Phát hành |
|---|---|---|
| apache-airflow (image `apache/airflow:slim-3.4.0-python3.11` + constraints chính thức `constraints-3.4.0`) | 3.4.0 | 06/11 |
| astronomer-cosmos | 1.16.0 | 03/11 |
| apache-airflow-providers-openlineage | 2.21.0 (2.21.1 ra 23/11 → quá mới, bỏ) | 01/11 |
| openlineage-integration-common / openlineage-python | 1.55.0 | 29/10 |
| venv công cụ: dbt-core / dbt-trino / trino / boto3 / openpyxl / pyyaml | 1.12.7 / 1.12.0 / 0.340.0 / 1.44.5 / 3.1.5 / 6.0.3 | – |
| Marquez, marquez-web (image) | 0.51.1 | 27/03/2025 (bản mới nhất của dự án) |
- Môi trường Airflow: 151 gói, 0 gói mới hơn 17/11. Venv công cụ (70 gói): ban đầu 8 gói gián tiếp mới hơn (vd botocore 1.44.16 ra đúng 01/12) → thêm `src/airflow/venv-constraints.txt`, kiểm lại **0 gói vượt**.
- dbt/loader nằm trong venv `/opt/venv` riêng vì boto3 1.44.5 > 1.43.117 của constraints Airflow.

## 3. Bảng kiểm chứng
| # | Kiểm chứng | Kết quả | Số liệu thật |
|---|---|---|---|
| E1 | DAG import, không DAG broken | **Đạt** | 4 DAG, `list-import-errors` = "No data found" |
| E2 | `lakehouse_daily` chạy tay → SUCCESS, test pass | **Đạt** | 182 task SUCCESS trong **21 phút 59 giây** (163 model + 18 nhóm test + 1 seed); `gov.run_log`: 163 model success, 41 test khác nhau pass (45 lượt), 0 fail. Lần chạy đầu bị bỏ vì sai cấu hình URL Execution API (đã sửa) |
| E3 | Thả file `data/inbox/demo/` (touch) → DAG ingest tự chạy | **Đạt** | Sensor thấy sau ~28 giây → `load_files` 2 giây → `dbt build ext_demo__*+` 2 phút 34 giây (≈3 phút tổng); `gov.ingest_log` có 3 dòng mới (forms/sheets/values, status `duplicate` vì cùng sha256 — đúng thiết kế khử trùng) |
| E4 | Lỗi → thử lại 2 lần → callback | **Đạt** | DAG `alert_drill` dùng sai mật khẩu Trino (401 Invalid credentials): 3 lần chạy cách ~30 giây (try 1,2,3), rồi `on_failure_callback` ghi log `PIPELINE LỖI` và **POST webhook nhận được 1 thông điệp** (receiver tạm trong container). Đã khôi phục: tạo lại container không đặt `ALERT_WEBHOOK_URL` |
| E4b | Lỗi thoáng qua thật | Ghi nhận | `ICEBERG_COMMIT_ERROR` khi 2 DAG ghi cùng mart; task `dbt_build_downstream` lần 1 lỗi, **lần 2 tự thành công** (retry hoạt động ngoài diễn tập) |
| E5 | `iceberg_maintenance` | **Đạt** | SUCCESS 1 phút 33 giây (lần đầu 5 phút 47 giây khi tranh tài nguyên với run khác) |
| E6 | Lineage | **Đạt** | Marquez: **191 job** (ns `ioc-lakehouse`), **263 dataset** (ns `trino://trino:8443`, cách đặt tên chuẩn OpenLineage cho Trino). Chuỗi đo được: `src_ioc.public.report_sheet → raw.public__report_sheet → silver.stg_report_sheet → dwh.dim_ky / fct_trang_thai_bieu / dq.* → mart_tien_do_bieu.trang_thai_bieu / mart_chat_luong_du_lieu.*` |
| E7 | BI + dbt test | **Đạt** | `provision-metabase.py`: "lỗi truy vấn: 0" (61 dòng ok); `dbt test` (dbt-trino): **PASS=44** (42 test + 2 hook), ERROR=0. Lần chạy đầu của `dbt test` lỗi vì `docker compose run` tạo lại `ioc-dwh-pg` (xem mục 5) |
| E8 | RAM | **Đạt** (xem mục 4) | – |
| – | Lịch | Ghi nhận | 02:00/03:30 giờ VN: lần bật đầu Airflow tự bù 1 run `iceberg_maintenance` (thành công) và 1 run `lakehouse_daily` (hủy tay vì trùng run thủ công). Chưa chờ tới 02:00 thật |

## 4. RAM (đo `docker stats`, WSL 10 GB)
| Container | `mem_limit` | Nghỉ | Đỉnh khi chạy `lakehouse_daily` |
|---|---|---|---|
| ioc-airflow | 1,5 GB | 0,84–1,0 GB | 1,22 GB |
| ioc-marquez | 512 MB | 0,24 GB | 0,23 GB |
| ioc-marquez-web | 192 MB | 0,013–0,056 GB | – |
| **Tổng điều phối + lineage** | **≈2,2 GB** | **≈1,1–1,3 GB** | **≈1,5 GB** |
Dagster cũ: 0,47–0,74 GB. `free -m` sau khi xong: tổng 9.947 MB, đã dùng 7.689, khả dụng 1.851, swap dùng 5,4 GB (Trino chạm trần 1,5 GB khi chạy dbt). Chênh so với Dagster ≈ +0,6–0,8 GB; đã nằm trong phần RAM trống nhờ gỡ Dagster. Mục tiêu "Airflow ≤ 1,5 GB" đạt; "Marquez ≤ ~700 MB" đạt (≈0,26 GB). Không cần fallback file/console.

## 5. Vấn đề đã gặp
1. Uid 1000 không có trong `/etc/passwd` của image Airflow → đặt `USER`/`HOME` trong compose.
2. Task không tới được Execution API (mặc định `localhost:8080`) → đặt `AIRFLOW__CORE__EXECUTION_API_SERVER_URL=http://localhost:8085/execution/`.
3. File DAG phải chứa chữ "airflow" và "dag" (safe mode) → `lakehouse_daily.py` thêm vào docstring.
4. Marquez dev config cứng mật khẩu `marquez` → dùng `infra/marquez/marquez.yml` lấy mật khẩu từ biến môi trường, tắt OpenSearch/GraphQL.
5. **Tác dụng phụ:** compose đổi biến môi trường của `dwh-postgres` (DAGSTER_PG_PASSWORD → AIRFLOW/MARQUEZ_PG_PASSWORD) nên `docker compose run dbt-trino` **đã tạo lại `ioc-dwh-pg`** (~vài giây gián đoạn; dữ liệu volume nguyên vẹn, tất cả container tự nối lại; scheduler Airflow chết → đã thêm vòng tự khởi động lại trong entrypoint và kiểm bằng cách kill scheduler). Nếu cần tránh, hãy báo trước khi chạy `compose run` lần đầu sau khi đổi compose.
6. `ioc-seaweedfs-admin` (không thuộc việc này) hiện dưới dạng "orphan" khi `compose up` — **không** dùng `--remove-orphans`.
7. Chạy `lakehouse_daily` chậm hơn nhiều so với `dbt build` một tiến trình (22 phút so với ~3–7 phút): mỗi task khởi động dbt riêng (~8–10 giây) và `parallelism=2`.
8. Hai DAG ghi cùng bảng đồng thời gây `ICEBERG_COMMIT_ERROR` thoáng qua; retry xử lý được, chưa thêm khóa loại trừ.

## 6. Phần hoãn
- Lineage **file → raw** (loader chưa phát OpenLineage): có thể thêm `outlets`/OL client trong `load_files` sau.
- Chế độ Cosmos WATCHER hoặc tăng parallelism để rút ngắn thời gian (khi có 32 GB).
- Xác thực thật (FAB/OIDC) thay SimpleAuthManager; HA; OpenMetadata (pha 11) nhận OpenLineage.
- Chưa chờ lịch 02:00/03:30 chạy tự động thật trong đêm; `alert_drill` có thể gỡ khi không cần.
- Kênh cảnh báo thật (`ALERT_WEBHOOK_URL`) vẫn để trống chờ chủ dự án chốt.

## 7. Hướng dẫn vận hành
Luôn: `cd /home/thanh/UAT_cmc && set -a && . ./.env && set +a`.
- **Bật điều phối:** `docker compose --profile lakehouse --profile orchestration up -d --no-deps airflow` → http://127.0.0.1:8085 (user `AIRFLOW_ADMIN_USER`, mật khẩu `AIRFLOW_ADMIN_PASSWORD` trong `.env`). **Tắt:** `docker compose stop airflow`. Dùng `--no-deps` để khỏi chạm các container khác.
- **Bật/tắt lineage:** `docker compose --profile lineage up -d --no-deps marquez marquez-web` / `docker compose stop marquez marquez-web`. UI http://127.0.0.1:3010 (namespace `ioc-lakehouse` cho job, dataset ở `trino://trino:8443`). API: `curl http://127.0.0.1:5000/api/v1/namespaces/ioc-lakehouse/jobs`. Marquez tắt thì Airflow vẫn chạy bình thường (sự kiện bị bỏ qua).
- **Chạy tay:** `docker exec ioc-airflow airflow dags trigger lakehouse_daily` (hoặc nút Trigger trên UI). Theo dõi trên UI, mỗi model là một task, test là task `<model>.test`.
- **Sửa/thêm model dbt:** sau khi đổi dự án dbt, chạy `docker compose restart airflow` (entrypoint chạy lại `dbt parse` để Cosmos dựng lại task).
- **Thêm nguồn file mới:** thêm `data/contracts/<nguồn>.yml` + adapter dbt `ext_<nguồn>__*` + thêm nguồn vào `ext_sources` trong `dbt_project.yml`; DAG `ingest_files_<nguồn>` tự xuất hiện sau ≤ 2 phút. Thả file vào `data/inbox/<nguồn>/`.
- **Thử cảnh báo:** `docker exec ioc-airflow airflow dags trigger alert_drill`; đặt `ALERT_WEBHOOK_URL` trong `.env` rồi `up -d --no-deps airflow` để bật webhook.
- **Đổi lịch:** biến `LAKEHOUSE_CRON`, `MAINTENANCE_CRON`, `ICEBERG_RETENTION` trong `.env`.
- **Đọc lineage:** vào UI Marquez, chọn namespace `trino://trino:8443`, mở dataset (vd `iceberg.mart_tien_do_bieu.trang_thai_bieu`) → đồ thị ngược lên silver/raw/`src_ioc`. Lưu ý job `ingest_files_*.dbt_build_downstream` gộp cả nhánh nên đồ thị chi tiết nhất nằm ở các job `lakehouse_daily.<model>.run`.

## 8. File
- **Tạo:** `src/airflow/{Dockerfile,entrypoint.sh,venv-constraints.txt}`, `src/airflow/dags/{ioc_lakehouse_common,lakehouse_daily,iceberg_maintenance,ingest_files,alert_drill}.py`, `infra/marquez/marquez.yml`, `docs/adr/adr-002-orchestration-airflow-openlineage.md`, báo cáo này.
- **Sửa:** `docker-compose.yml`, `infra/postgres/init-dwh.sh`, `.env.example`, `.env` (thêm bí mật mới, không in), `README.md`, `docs/guides/{data-flow-guide,naming-conventions-lakehouse}.md`, `docs/architecture/system-architecture.md`, `docs/architecture/diagrams/luong-du-lieu-v1.{dot,svg,png}`, `docs/adr/adr-001-…md` (D7), `scripts/ops/decommission-legacy-dwh.sh` (chú thích), plan `plan.md` + `phase-07-orchestration-dagster.md`.
- **Di chuyển:** `src/orchestration/` → `legacy/dagster/` (`git mv`).
- **DB đã tạo thủ công trong `dwh-postgres` đang chạy:** role/DB `airflow`, `marquez`.

## Câu hỏi mở
1. Kênh cảnh báo thật (`ALERT_WEBHOOK_URL`)?
2. Chấp nhận `lakehouse_daily` ~22 phút ở dev, hay muốn gom lớp raw vào 1 task (nhanh hơn, mất chi tiết task theo model)?
3. Cần lineage file → raw ngay (thêm phát OpenLineage trong loader) hay chờ OpenMetadata pha 11?
