# Ghi chú chạy thử full luồng UAT (Windows + Docker Desktop/WSL2)

Ngày chạy: 2026-12-17. Dữ liệu: `ioc_laocai-20261216-1230.dump` (SFTP backup, chỉ đọc).

## 1. Kết quả chạy thử

| Hạng mục | Kết quả |
|---|---|
| 12 DAG `ingest_raw_*` + `ingest_raw_cdc_ioc` | Thành công 13/13 |
| `core_silver_dwh` | Thành công (tự chạy theo Asset) |
| Mart: chat_luong_du_lieu, chi_tieu, dieu_hanh, hoat_dong, tai_san_cong, tien_do_bieu | Thành công |
| `mart_moi_truong` | **Lỗi** — thiếu dữ liệu IoT (cần `IOT_PARTNER_KEY`) |
| `mart_dia_ban` | **Chưa dựng** — thiếu `silver.stg_analytics_*` (cần dữ liệu crawl) |
| Superset | 18 dataset lỗi HTTP 500 và dashboard `ioc-d8` lỗi do `mart_dia_ban` |
| Đối chiếu `gov.recon_result` | Lần chạy dump 15: 105/105 OK. Lần dump 16: **chưa tự đọc số liệu**, chỉ biết các DAG raw đều thành công |
| OpenMetadata, IoT, camera | Chưa dựng |

Kết luận: luồng lõi (nguồn → raw → silver → dwh → mart) chạy được. Chưa chạy được là các phần cần dữ liệu ngoài (IoT, crawl).

## 2. Dump mới (16/12) so với dump cũ (15/12)

- Chỉ **thêm**, không xóa/đổi kiểu: +756 cột, +49 bảng, 0 bảng/cột mất.
- Schema mới: `stcct` (15 bảng), `kho-ioc` (13 bảng, tài sản công/cầu đường/SKHCN…). Thêm bảng ở `ioc_sdttgbc_bieu` (18), `nq57` (3).
- 125/1.521 bảng cũ đổi số dòng. Một số bảng **giảm** dòng (`phuonglaocai.report_cell` −282, `phuonglaocai.report_row` −111, `ioc_stc_bieu.ns_07_2` −172) nghĩa là có xóa/sửa dữ liệu, không chỉ thêm.
- `ioc_xatranyen_bieu.tram_quan_trac_so` tăng từ 1.330 lên 21.497 dòng.
- 49 bảng mới **chưa vào Lakehouse**: `dwh_reader` chưa được cấp quyền các schema này. Cần quyết định cấp quyền, nhất là `kho-ioc` (có thể chứa cột nhạy cảm, tên schema có dấu gạch ngang nên cần trích dẫn).
- Cách so sánh chỉ đếm cột và số dòng, không so nội dung từng dòng.

## 3. Cần lưu ý khi dựng/nạp dump

1. **CRLF:** Windows/Git đổi file sang CRLF làm hỏng script `.sh`. Dùng `.gitattributes` (ép LF) và `git config core.autocrlf false`.
2. **Role thiếu khi `pg_restore`:** tạo 2 role NOLOGIN `tinh_uy_doc_stc`, `tinh_uy_chuyen` trước, và role từ `vai-tro.sql`. Nếu không sẽ có 360 lỗi.
3. **Sau khi nạp:** chạy `scripts/ops/post_restore_sanitize.sql` (tắt SSO, xóa datasource cấu hình), rồi `infra/postgres/create-source-reader.sql` để cấp quyền `dwh_reader`. Khi chạy qua Git Bash, đặt `MSYS_NO_PATHCONV=1` cho lệnh `docker exec ... -f /đường/dẫn`, và **bỏ biến này** khi chạy `setup-cdc-ioc-laocai.sh` (nó làm `curl -o /dev/null` lỗi).
4. **Dòng `infinity`:** 2 dòng `ioc_dieu_hanh.nhiem_vu` có `han_hoan_thanh='infinity'` làm `ingest_raw_ioc_dieu_hanh` lỗi "exceeds MAX_INT for type date". Sửa cục bộ thành `9999-12-31` (id `01a218dd-6e3b-73a9-bbc8-332870ae8c4f`, `01a21c00-6ad9-7204-8fb0-a1f37a0b1122`). **Mỗi lần nạp dump mới phải sửa lại.** Nên báo bên nguồn sửa dữ liệu gốc.
5. **Đổi DB sang bản mới (cách đã làm):** tắt CDC (xóa connector, `pg_drop_replication_slot('dbz_ioc_cdc')`), ngắt kết nối, `ALTER DATABASE ioc_laocai RENAME TO ioc_laocai_d15`, đổi DB mới thành `ioc_laocai`, cấp lại quyền `dwh_reader`, bật lại CDC. DB cũ giữ lại để quay về.
6. **CDC sau khi tạo lại slot:** connector `cdc-ioc-source` báo FAILED vì offset cũ trỏ vào LSN không còn. Sửa: `PUT /connectors/cdc-ioc-source/stop`, `DELETE .../offsets`, `PUT .../resume`.
7. **Trước chạy lần đầu:** tạo bucket S3 `lakehouse` (`weed shell: s3.bucket.create -name lakehouse`) rồi `dbt run-operation gov_setup`; nạp mẫu demo (`load_files.py --source demo`); tạo bảng rỗng `iceberg.raw.iot__stations_raw` nếu chưa có IoT.
8. **`.env`:** Docker nạp cả comment cuối dòng vào giá trị biến — bỏ comment cuối dòng (đặc biệt `ALERT_WEBHOOK_URL`, `OM_ADMIN_PASSWORD`). Script `scripts/setup/bootstrap-windows.ps1` làm việc này (chưa chạy thử trọn vẹn).
9. **Secret Trino:** thư mục `infra/trino/secrets` phải `chown 1000:1000`, nếu không Trino crash-loop "Permission denied".

## 4. Tài nguyên

- Máy 15,6 GB RAM, Docker/WSL2 mặc định ~7,5 GB. Đã tạo `~\.wslconfig` (`memory=11GB`, `swap=4GB`, 12 CPU); có hiệu lực sau khi khởi động lại máy/`wsl --shutdown`.
- Trino đã nâng: `mem_limit` 2560m, `-Xmx2G`, `query.max-memory(-per-node)` 1GB. Trước đó `raw_cdc_state_ioc_public__report_cell` hết RAM (512 MB).
- Cả luồng raw → mart mất khoảng 25 phút trên dữ liệu bản 16 (các DAG raw chạy song song).

## 5. Việc còn lại

- Quyết định cấp quyền `dwh_reader` cho `stcct`, `kho-ioc`, `nq57`, `ioc_sdttgbc_bieu` và các schema `*ct`, `*bc`, `ioc_*_bieu` còn thiếu (~530 bảng chưa phủ), rồi chạy `generate-dbt-lakehouse-raw.py`, thêm DAG/mart.
- Có `IOT_PARTNER_KEY` và dữ liệu crawl để dựng `mart_moi_truong`, `mart_dia_ban`.
- Đọc và lưu kết quả `gov.recon_result` cho lần chạy dump 16.
- Quyết định có dựng OpenMetadata (cần thêm ~4 GB RAM).
- Commit: `.gitattributes`, `scripts/setup/bootstrap-windows.ps1`, `pyproject.toml`, `uv.lock`, và 3 file chỉnh Trino/compose.
- Thu hồi (revoke) token GitHub đã dán vào chat trước đó.

## 6. Bổ sung 17/12 (chiều): crawl analytics và OpenMetadata

**Crawl analytics.laocai.gov.vn (`src/analytics_crawler`)**
- Crawler dùng `fcntl` nên **không chạy được trên Windows**. Chạy trong container: `docker run --rm -e CRAWL_TOKEN -e DATA_DIR=/w/data/crawl -v "$PWD:/w" -w /w/src/analytics_crawler python:3.12-slim sh -c "pip install -q httpx tenacity python-dotenv; python scan.py"`. `run_crawl_flow.py` còn gọi `docker exec` từ host nên cần chạy trong WSL Ubuntu (hoặc container có Docker CLI).
- Site có 11.991 CSDL / 155 nhóm. `scan.py` mất khoảng 1 giờ (~150 CSDL/phút), chạy lại thì bỏ qua CSDL đã quét.
- Token là JWT, **hết hạn sau 24 giờ** (tài khoản quản trị thật). Đặt trong `.env` (`CRAWL_TOKEN`), không dán vào chat/commit. Có `CRAWL_REFRESH_TOKEN` + `CRAWL_USERNAME` thì tự làm mới (chưa kiểm chứng với site thật).
- `run_crawl_flow.py` mặc định **xóa** silver/raw/file tải sau khi đối chiếu. Muốn giữ để mart dùng thì thêm `--keep-silver`. Dùng `--sample N` để thử.
- Model dbt crawl (1.706 model `an_*`) ghi vào schema `crawl_silver`, không phải `silver.stg_analytics_*` mà `mart_dia_ban` cần. Cần xác nhận cách nối trước khi kỳ vọng `mart_dia_ban` chạy.

**OpenMetadata (OM)**
- Repo **không có** compose của OM trước đây (chỉ có tài liệu + script `om-*` + `infra/openmetadata`). Đã thêm `docker-compose.om.yml` (OpenSearch 2.19.2 + server 2.1.1, DB `openmetadata` trong `ioc-dwh-pg`) và `scripts/setup/om-init-db.sh`.
- Dựng: `bash scripts/setup/om-init-db.sh` rồi `docker compose -f docker-compose.yml -f docker-compose.om.yml --profile om up -d`. UI: http://127.0.0.1:8585. Cần thêm ~3 GB RAM, nên chỉ dựng khi WSL đã có ≥ 11 GB.
- Các script `om-*` dùng `flock`, `python3`, `docker` trên host Linux: **chạy trong WSL Ubuntu**, không chạy trên PowerShell. Tên mạng Docker không còn cố định (`om-ingest.sh` tự lấy từ container `ioc-trino`).
- Đồng bộ toàn bộ: `bash scripts/tools/om-sync-all.sh`. Hướng dẫn xem `docs/guides/dung-openmetadata-de-theo-doi.md`.
- Để OM theo dõi được hết: nguồn Postgres (schema được `dwh_reader` cấp), Trino/Iceberg, dbt (kể cả `crawl_project`), Redpanda, S3, Airflow, Superset, gateway. Bảng crawl `an_*` và bảng schema mới (`stcct`, `kho-ioc`…) chỉ hiện trong OM sau khi đã nạp vào Lakehouse.

**Vận hành**
- Docker Desktop chỉ có 11 GB (sau `.wslconfig`): stack lõi ~5,6 GB + OM ~3 GB + Trino khi chạy mart nặng. Theo dõi `docker stats`; Trino ngưỡng 2,5 GB.
- Đã xóa DB cũ `ioc_laocai_d15` và build cache để tránh đầy đĩa. Không còn đường quay về dump 15 ngoài nạp lại từ file.

## 7. OpenMetadata đã dựng (17/12, chiều) và các lỗi đã gặp

- Server: http://127.0.0.1:8585, container `ioc-openmetadata` (tên phải đúng vì các file `infra/openmetadata/ingest-*.yaml` trỏ tới host này). Tài khoản `admin@open-metadata.org`; **mật khẩu mạnh nằm ở `OM_ADMIN_PASSWORD` trong `.env`** (đã đổi khỏi mặc định `admin`).
- **`OM_ADMIN_PASSWORD=` để rỗng trong `.env` sẽ làm các script Python đăng nhập bằng mật khẩu rỗng, rồi OM khóa tài khoản** ("Failed Login Attempts Exceeded"). Luôn đặt giá trị thật.
- Chạy đồng bộ trong **WSL Ubuntu** (cần `flock`, `python3`, `curl`): `bash scripts/tools/om-sync-all.sh --no-profiler`. Điều kiện: venv Python có `pyyaml`, `boto3`; `docker` trong WSL là shim gọi `docker.exe` của Docker Desktop. `.env` phải là LF (CRLF làm bash đọc sai giá trị).
- `om-ingest.sh` đã sửa để chạy được từ WSL + docker.exe: đổi đường dẫn `-v` sang dạng `C:/...` (`wslpath -m`), chuyển biến môi trường qua `WSLENV`, lấy tên mạng Docker từ container thật, chạy bản kê S3 trong mạng Docker (cổng 8333 của host đóng kết nối).
- Bản kê S3 cần cả bucket `lakehouse` và `backup`; tạo bucket `backup` bằng `weed shell` (`s3.bucket.create -name backup`).
- `om-build-metrics.py` giờ tự tạo nhãn `TrangThaiMetric.BanNhapChoNghiepVuDuyet` (OM mới chưa có).
- Hiện có trong OM: 359 bảng, 4 topic, 133 pipeline, 8 dashboard, 52 chart, 24 container (S3), 8 domain, 37 metric, 2 data product.
- **Còn lỗi/thiếu:**
  - `om-build-data-products.py` lỗi vì dashboard `ioc-superset.15` không tồn tại (id dashboard Superset ở môi trường này khác bản gốc) nên mới có 2/9 data product. Cần sửa `infra/openmetadata/data-products.yaml` theo id dashboard hiện tại.
  - `om-add-lineage.py` lỗi vì thiếu topic `iot.stations.raw` (chưa dựng IoT).
  - Bảng crawl `an_*` (schema `crawl_silver`) và schema nguồn mới chưa nằm trong cấu hình ingest; thêm vào `ingest-trino.yaml` sau khi nạp xong.
- RAM: WSL 11 GB (`.wslconfig`); Trino 3,5 GB, OpenSearch 1,5 GB, OM 1,5 GB. Windows chỉ còn ~1 GB trống khi chạy cùng lúc, nên tránh mở thêm ứng dụng nặng.

### 7b. Đã sửa các lỗi tồn đọng (17/12, 16:20)
- **Data product 9/9:** id dashboard Superset đổi theo lần dựng (15–21 trên máy chủ cũ, 1–7 khi dựng mới). `data-products.yaml` có thêm `dashboard_no` (số thứ tự đầu tên dashboard); `om-api-client.dashboard_fqn()` dò theo số này, rơi về `dashboard` nếu không có. `om-build-metrics.py` cũng dùng hàm này.
- **Lineage IoT:** `om-add-lineage.py` bỏ qua cạnh IoT (có thông báo) khi chưa có topic `iot.stations.raw`, không làm hỏng cả luồng.
- **Profiler và dữ liệu mẫu:** đã chạy (`om-ingest.sh profiler` + `om-push-sample-data.py`), 29 bảng có dữ liệu mẫu. Trino khi đó sát trần 3,5 GB: không nên chạy profiler cùng lúc với luồng crawl nặng.
- **Đồng bộ đầy đủ `om-sync-all.sh --no-profiler` kết thúc `exit=0`** (không bước nào lỗi): 354 bảng, 133 pipeline, 135 test DQ, 9 data product, 37 metric, 24 container.
- **Bảng crawl (`crawl_silver`, `an_*`):** `ingest-trino.yaml` chỉ loại `audit_*`/`dryrun_*` nên tự lấy schema mới ở lần đồng bộ kế tiếp sau khi crawl xong. Project dbt crawl chạy với `--target-path /tmp/crawl-target` nên **chưa có lineage dbt** cho `an_*`.
- **Crawler (`client.py`):** site dùng TLS cũ nên cần `OP_LEGACY_SERVER_CONNECT`; context SSL phải dùng `certifi` (kho CA của Ubuntu không có CA của site, gây `CERTIFICATE_VERIFY_FAILED`). CSDL lỗi ở lần chạy trước sẽ được chạy lại vì luồng chỉ bỏ qua CSDL đã đạt.
- **Cổng host đóng kết nối** (`12535` S3 admin, `8090` gateway) sau khi khởi động lại WSL: `docker restart ioc-gateway ioc-seaweedfs-admin` là hết. Cổng S3 `8333` của host vẫn đóng, mọi script đã chuyển sang chạy trong mạng Docker.
- **Đăng nhập Edge:** form Airflow không nhận giá trị điền sau khi khởi động lại; đặt cookie `_token` (lấy từ `POST /auth/token`) qua CDP là vào được.

### 7c. mart_dia_ban đã dựng (18/12)
- `mart_dia_ban` chỉ cần 3 bảng raw của "CSDL Mở": `CSDL Mở - Thông tin Chợ` (id `6b6a3791-398f-453c-a231-a00ffc150de0`, 321 dòng), `CSDL Mở - Cầu hầm đường bộ` (`89ed3c8b-da1f-431f-8008-217e7b7d1e77`, 183 dòng), `CSDL Mở An toàn thực phẩm` (`18634d15-f733-43bf-8996-d7ba1fbb45e6`, 5.990 dòng). Đây là luồng **khác** với `run_crawl_flow.py` (luồng đó xóa raw sau khi kiểm, vào schema `crawl_silver`).
- Cách chạy: crawl 3 CSDL vào `data/crawl` (`main.py --db <id> --with-rows --force`, trong container `python:3.12-slim` hoặc WSL), rồi kích hoạt DAG `nap_crawl_analytics` (nạp raw → dbt `tag:crawl` → `silver.stg_analytics_*` và `mart_dia_ban.{cho,cau,attp}`). Silver ATTP đã bỏ cột cá nhân.
- Sau đó chạy lại `scripts/bi/provision-superset.py` (trong container python:3.12-alpine cùng mạng Docker, truyền `SUPERSET_URL`, `SUPERSET_ADMIN_PASSWORD`, `TRINO_BI_PASSWORD`, `SUPERSET_VIEWER_PASSWORD`): dashboard 8 "Địa bàn" chạy đủ. Còn 7 lỗi dataset ở dashboard 7 "Môi trường" do chưa có IoT.
- Token crawl là JWT sống 24 giờ; luồng `run_crawl_flow.py` đầy đủ (38 lô, ~7 phút/lô) cần ~4,5 giờ nên có thể gặp hết hạn token giữa chừng (luồng tự dừng với "token hết hạn", chạy lại tiếp từ CSDL chưa đạt).

## 8. Xem "KPI/chart này được cấu thành thế nào" trên OpenMetadata (tránh đồ thị rối)

**Đi theo 3 cấp, từ gọn đến chi tiết** (đừng mở Service Lineage của cả Superset: hàng trăm nút chồng lên nhau):
1. **Mô tả của chart / KPI (gọn nhất):** mở Dashboards → chọn dashboard → chart, hoặc Govern → Metrics → KPI. Cuối phần **Description** có khối **"Cấu thành (tự sinh)"**: dataset Superset → bảng mart → dwh → silver → raw → bảng nguồn Postgres → DAG nạp, mỗi tầng nêu 3 bảng đầu và "+N bảng khác", tên bảng bấm được. Khối do `scripts/tools/om-kpi-summary.py` sinh (63 chart, 28 KPI trùng tên chart); không sửa tay.
2. **Tab Lineage của MỘT chart hoặc một bảng mart:** bắt đầu ở độ sâu 1–2, mở rộng từng tầng bằng mũi tên trên ô. Luôn đi **ngược từ mart lên**, đừng mở lineage cả kho (OM trả tối đa 3 tầng mỗi lần).
3. **Lineage mức cột:** trong tab Lineage bật **Column Level Lineage**, bấm một cột để thấy nó sinh từ cột nào của tầng dưới. `scripts/tools/om-column-lineage.py` bổ sung lineage cột từ SQL biên dịch của dbt (dùng `sqlglot`): lần chạy đầu thêm 1.099 cặp cột trên 90 cạnh bảng→bảng (trước đó chỉ 42/345 cạnh có cột). Bảng `raw` không có lineage cột đến bảng nguồn Postgres vì model raw nạp qua Trino (`src_ioc`), không phải SQL dbt bảng→bảng.
- Mức Domain / Data Product (9 sản phẩm) cho bản đồ nghiệp vụ ít ô nhất: Govern → Domains / Data Products → tab Lineage.
- Hai script mới nằm trong `om-sync-all.sh` (sau `om-link-task-nodes.py`); cần `dbt compile` hoặc `dbt docs generate` để manifest có SQL biên dịch (`om-ingest.sh dbt` đã làm). Chạy tay: `python3 scripts/tools/om-column-lineage.py [--only <model>] [--dry-run]`.
- **Đã xử lý thêm (lần 2):**
  - **Lineage cột nguồn Postgres → raw:** `om-column-lineage.py` nay đọc cả bảng Postgres nguồn (catalog `src_ioc`) nên nối được cột nguồn → raw. Tổng 2.636 cặp cột (trước 1.099). Độ phủ cạnh có cột: silver 48/48, dwh 23/23, mart 19/19, raw 109/174. Lỗi từng gặp: tên cột lá của sqlglot có dấu nháy kép (`"id"`), phải bỏ nháy mới khớp tên cột OM.
  - **Lineage crawl:** `scripts/tools/om-crawl-lineage.py` nối `raw.ext_analytics__<csdl>_<id8>__<bảng>` → `crawl_silver.an_<bảng>` theo đúng quy tắc của macro `crawl_union` (khớp cột theo tên, suy từ tên nên không phải biên dịch 1.707 model, tránh tải Trino). Đã nằm trong `om-sync-all.sh`.
  - **KPI:** KPI không trùng tên chart lấy bảng mart nêu trong mô tả để dựng khối cấu thành (32/37 KPI có khối).
  - **Trạng thái gần thời gian thực:** `scripts/tools/om-sync-live.sh` chỉ cập nhật trạng thái run DAG, gateway và CDC, mất khoảng 10–15 giây. **Không gồm kết quả dbt test:** `om-ingest.sh dbt` tự chạy `dbt docs generate` rồi `dbt test` (khoảng 100 giây, tải Trino, đè manifest và `run_results.json`), nên kết quả kiểm tra chất lượng trong OM chỉ mới theo mỗi lần `om-sync-all.sh`. Đặt lịch bằng `scripts/setup/om-live-task.ps1` (mặc định 15 phút/lần, gỡ bằng `-Remove`); chưa đặt lịch, cần bạn đồng ý.
- **Hạn chế còn lại (không khắc phục được ở tầng OM):**
  - **`raw.bieu_so_lieu__*`:** model đọc Postgres bằng truy vấn pass-through `system.query` bung nhiều bảng, nên chỉ có lineage mức bảng. Cột `cdc_*`/`ext_*` (file, demo, CDC) cũng chỉ ở mức bảng.
  - **Crawl:** luồng crawl xóa bảng raw sau khi đối chiếu (chỉ giữ silver với `--keep-silver`), nên 125/131 bảng `crawl_silver` không có raw trong OM để nối. Muốn có lineage đầy đủ thì chạy `run_crawl_flow.py` với `--keep-raw` (tốn thêm dung lượng S3).
  - **5 KPI IoT** (`mart_moi_truong`) chưa có khối cấu thành cho tới khi dựng IoT (cần `IOT_PARTNER_KEY`).
  - Chart → cột dataset Superset chỉ theo tên cột trùng nhau. Camera chưa dựng.
## 9. Đồng bộ định kỳ dữ liệu địa bàn (08:00 và 17:00, chỉ giữ bản mới nhất)

Cấu hình và cách hoạt động: [dong-bo-analytics-va-api-du-lieu.md](dong-bo-analytics-va-api-du-lieu.md). Đã chạy thử 22/12/2026:
- **Nạp nền lần đầu:** 37 CSDL, 154 bảng, 103.090 dòng, 345 lời gọi, khoảng 16 phút (lần chạy sau chỉ 37 lời gọi, 30 giây đến 2,5 phút, 0 bảng đổi). Không bảng rỗng, không dòng đánh dấu xóa.
- **Dung lượng:** vài chục MB. Trino chỉ cho dọn snapshot cũ từ 7 ngày trở lên, nên bản cũ vẫn xem lại được tối đa 7 ngày bằng time travel.
- **Token (dán tay):** sống 24 giờ. Dán ở cổng quản trị (tab Đồng bộ dữ liệu) trong khoảng 17:05 đến 17:30 thì một token phủ được cả 08:00 và 17:00 hôm sau. Hết hạn thì task `dong_bo` lỗi rõ ràng (mã thoát 3) và `silver_va_mart` bị bỏ qua, dữ liệu không mất. Hoặc điền `CRAWL_TOKEN` vào `.env` rồi chạy `powershell -ExecutionPolicy Bypass -File scripts\tools\sync-dat-token.ps1` (không in token).
- **Dashboard "Địa bàn":** `stg_analytics_cho/cau/attp` đọc `raw.ext_sync__*` (đã đối chiếu cùng số dòng và cùng cột với bản crawl tay cũ), `_loaded_at` nay là "lần đầu thấy dòng". DAG `nap_crawl_analytics` (bấm tay) không còn cần cho dashboard.
- **Cột tọa độ:** 28 bảng có (kinh_do/vi_do, toa_do_x/y, toa_do_gps): trạm BTS, địa giới (xã, thôn tổ), khu vực sạt lở, tài nguyên du lịch, danh lam thắng cảnh, xăng dầu, cầu, an toàn thực phẩm. Chưa dựng mart tọa độ hay biểu đồ bản đồ.
- **Cần biết:** bảng raw lưu đủ cột (kể cả điện thoại, email, tên chủ cơ sở); API đã bỏ cột liên hệ nhưng silver phải chọn cột rõ ràng, không dùng `select *`. Nhiều CSDL có hai bản bảng (`ct_*` và `tk_*`) cùng nội dung, chọn một khi dựng silver. Test offline: `python3 scripts/tests/test-analytics-sync-giu-ban-moi.py` (9 ca).

### 9b. Mart tọa độ, ngân sách, cổng dữ liệu riêng (22/12/2026)
- **Mart mới trong `mart_dia_ban`:** `diem` (6.709 điểm WGS84: 2.833 trạm BTS, 2.529 điểm sạt lở, 1.280 tài nguyên du lịch, 46 cửa hàng xăng dầu, 21 cầu), `xang_dau`, `bts`, `sat_lo`, `du_lich`, `dan_cu`. Dashboard "8. Địa bàn" nay 25 thẻ, 0 lỗi, có "Bản đồ điểm" (bubble kinh/vĩ độ, không cần khóa bản đồ nền; chưa xem trực quan trên Edge).
- **Tọa độ nguồn rất bẩn:** BTS 1.478/2.835 dòng ghi ngược kinh/vĩ độ (tự đảo), tài nguyên du lịch, thắng cảnh, sạt lở dùng VN2000 (mét, kinh tuyến trục 104°45', đổi bằng Krüger nghịch trong SQL, bỏ qua chênh datum, sai số vài mét). **Nhưng thiếu tọa độ ngay ở nguồn:** xăng dầu chỉ 46/218 cửa hàng, cầu 21/183, địa giới 54/2.916. Điểm từng cơ sở ATTP cố ý KHÔNG đưa lên bản đồ (tên cơ sở là tên hộ kinh doanh).
- **Nguồn lặp dòng:** bảng thôn, tổ (`dgh_mo`) lặp mỗi thôn nhiều dòng (tới 7), chưa khử thì tổng dân số 3,2 triệu; sau khử 1,60 triệu. Cột diện tích của nguồn lẫn đơn vị (tổng 21.813 km², gần gấp đôi diện tích tỉnh) nên không đưa lên mart. Bảng xăng dầu `xd_mo` có 672 dòng cho 218 cửa hàng.
- **Ngân sách thu, chi theo xã** (`ngan_sach`, khoảng 200 CSDL, gộp một bảng/loại với cột `nguon_xa`): xem `dong-bo-analytics-va-api-du-lieu.md` mục 6.
- **Lỗi đã sửa:** (1) token trong `token.json` bị dính BOM khi nạp bằng PowerShell, mọi lời gọi lỗi `UnicodeEncodeError` (sẽ làm hỏng lần 17:00); nay `api.py` làm sạch khi đọc và ghi. (2) `provision-superset.py` đọc `.env` cần cắt chú thích cuối dòng `  # ...` khỏi mật khẩu, nếu không đăng nhập 401. (3) Dựng lại state từ lakehouse trên bảng gộp xóa nhầm dòng của xã khác (đã sửa, có test). (4) Bản xuất API lọt cột họ tên, CCCD (đã lọc, cần dựng lại bản xuất cũ).
- **Cổng 8491** chỉ phục vụ `/data/v1/`: xem `mo-cong-ra-ngoai.md`.

## 10. Giao dữ liệu cho đối tác bằng file zip (cách đơn giản, gửi tay)
- Sau mỗi lần đồng bộ lúc 08:00 và 17:00, DAG `dong_bo_analytics` có thêm bước `dong_goi_zip` tự đóng gói dữ liệu thành zip: mỗi bảng một file CSV (UTF-8, mở bằng Excel), kèm `README.txt`.
- **Việc của bạn chỉ là gửi file** `data\giao-doi-tac\du-lieu-ioc-lao-cai-moi-nhat.zip` (luôn cùng tên, luôn bản mới nhất). Chỉ giữ MỘT bản này, mỗi lần đóng gói ghi đè bản trước (không tích lũy).
- Chạy tay bất cứ lúc nào: `docker exec -e DATA_DIR=/data -e TZ=Asia/Ho_Chi_Minh -w /opt/loader ioc-airflow /opt/venv/bin/python -m analytics_sync.dong_goi` (mất khoảng 5 giây).
- Zip chỉ có 10 bộ địa bàn/hạ tầng/cơ sở (154 bảng, khoảng 103 nghìn dòng), bản mới nhất, đã bỏ cột liên hệ và định danh cá nhân (lọc lại một lần nữa khi đóng gói). Còn cột `dia_chi` của cơ sở công (chợ, trường, điểm du lịch, khu công nghiệp): xem lại trước khi gửi nếu đối tác ngoài cơ quan nhà nước.
- Chưa có trong zip: thu/chi ngân sách theo xã (nhóm `ngan_sach` chưa bật xuất), IoT, camera. Cổng API 8491 và tunnel đã tạm gác (mục 9b), bảo mật làm sau.
- Zip nằm trong `data\` nên không bị commit (đã gitignore). Token analytics hết hạn lúc 09:07 sáng 23/12; hết token thì lần đồng bộ lỗi và zip giữ bản cũ.


## 11. Mart ngân sách theo xã và lịch hằng ngày (23/12)
- **Dữ liệu:** thu và chi ngân sách của 99 xã, phường (16 bảng, khoảng 640 nghìn dòng) nạp vào `raw.ext_sync__thu_ns__*` và `raw.ext_sync__chi_ns__*`, mỗi bảng gom 99 xã bằng cột `nguon_xa`. Chỉ lấy bản theo xã, phường; không lấy bản cấp tỉnh (tổng hợp của các xã, 2,4 triệu dòng, có bảng quá `MAX_ROWS`; bật lại bằng `"include_toan_tinh": true` trong `watchlist.json`).
- **Model dbt:** `silver.stg_analytics_ngan_sach_thu`, `silver.stg_analytics_ngan_sach_chi`, `mart_dia_ban.thu_ngan_sach` (xã, năm, tháng, cấp ngân sách, tỷ đồng) và `mart_dia_ban.chi_ngan_sach` (xã, năm, tháng, chỉ tiêu, cấp chỉ tiêu). Thuộc `tag:crawl` nên DAG `dong_bo_analytics` tự dựng lại sau mỗi lần đồng bộ. Dashboard "8. Địa bàn" có thêm 5 thẻ ngân sách.
- **Cần lưu ý khi đọc số:**
  - Thu là các khoản kết sổ theo ngày (đồng), có khoản âm do điều chỉnh; mart cộng theo tháng.
  - Chi có cấp bậc: chỉ tiêu cấp 0 đã gồm các cấp con, đừng cộng các cấp với nhau. Tổng chi NSĐP 2026 trên dashboard (khoảng 40 nghìn tỷ cho 99 xã) lớn so với thu (khoảng 12 nghìn tỷ cấp tỉnh); chưa đối chiếu với nghiệp vụ, nên coi là số thô của nguồn cho đến khi có người kiểm.
  - Chưa có mart ngân sách trong file zip giao đối tác (nhóm `ngan_sach` đặt `export.enabled=false`).
- **Lịch:** DAG `dong_bo_analytics` chạy `30 9,17 * * *` giờ VN (09:30 và 17:30). Token hết hạn 24 giờ: dán lúc khoảng 9h sáng là phủ cả hai lần trong ngày. Hết token thì bước kéo thử lại 3 lần cách 20 phút rồi báo lỗi, zip giữ bản cũ.
- **Kiểm tra dashboard bằng mắt:** chưa làm được qua tự động hóa (mở tab mới bị trả về trang khác); xem tay ở http://127.0.0.1:8088/superset/dashboard/ioc-d8/.

## 12. Đổi sang dump mới (22/12) và mở rộng độ phủ nguồn

**Quy trình đổi DB (đã chạy thật, ~10 phút, không tính nạp lại luồng):**
1. `sftp ... get` bản dump mới nhất (chỉ `ls`/`get`, SFTP chỉ đọc); `pg_restore --no-owner -j4` vào DB tạm `ioc_laocai_dNN` trong `ioc-laocai-pg18`.
2. So cột/số dòng với DB đang chạy (bản 22/12 so với 16/12: cột mới 480, không xóa/đổi kiểu cột nào; 22 bảng mới; 202 bảng đổi số dòng, 3 bảng giảm).
3. Tắt CDC (`setup-cdc-ioc-laocai.sh off`), đổi tên DB (`ioc_laocai` -> `_d16`, DB tạm -> `ioc_laocai`), chạy `post_restore_sanitize.sql`, sửa `infinity` ở `ioc_dieu_hanh.nhiem_vu.han_hoan_thanh` (2 dòng -> `9999-12-31`), cấp quyền `dwh_reader`, bật lại CDC và reset offset Debezium (connector source `FAILED` nếu không reset).
4. **Sau đổi DB, bảng trạng thái CDC còn dòng của DB cũ** (snapshot mới chỉ phát sự kiện `r`, không có `d` cho dòng đã bị xóa ở bản mới): đối chiếu `cdc_recon_all` báo FAIL (report_row +251, report_cell +3.506). Cách xử lý đã dùng: `delete from iceberg.raw.cdc_state_ioc_public__<bảng> where id not in (select id from src_ioc.public.<bảng>)` rồi chạy lại đối chiếu -> 4/4 RECON OK. Trino không nhận bí danh trong `DELETE`.

**Mở rộng độ phủ (cover hết) - cách làm:**
- `scripts/tools/discover-extra-raw.py` quét DB nguồn (chỉ đọc), sinh `scripts/tools/lakehouse-extra-raw.json` + `infra/postgres/grant-extra-schemas.sql` (cấp `SELECT` theo cột cho `dwh_reader`).
- `generate-dbt-lakehouse-raw.py` tự đọc json này, sinh `raw_<schema>__<bảng>.sql` + `_sources.yml` (594 model raw), DAG `ingest_raw_<schema>` tự sinh theo manifest (51 DAG). Chạy lại khi có dump mới: discover -> áp SQL quyền -> generate -> `dbt parse` -> `check-dag-coverage.py`.
- **Cố ý KHÔNG nạp** (có lý do trong `bo_qua` của json): bảng sao lưu `_bk_*`/`bak_*`/tmp; bảng ASP.NET + tài khoản; phiên đăng nhập/token; tệp đính kèm (`*_tep`, `minh_chung`, `platform_file`); nhật ký (`*_log`, `*nhat_ky`); cấu hình hệ thống/nguồn dữ liệu/tài khoản; `asxh_*` (an sinh xã hội, dữ liệu cá nhân công dân). Cột cá nhân/bí mật/nhị phân bị loại theo tên cột (CCCD, điện thoại, email, họ tên, mật khẩu, token, địa chỉ nhà...). Hiện: 48 schema, 478 bảng, 136 bảng có cột bị loại, 14 kho biểu phẳng mới, 182 bảng bỏ qua.
- **Schema có dấu gạch ngang (`kho-ioc`):** model/DAG dùng tên `kho_ioc`; `schema:` trong source giữ tên thật. DAG `ingest_raw_*` phải lấy tên schema THẬT từ manifest (`lakehouse_ingest_raw.source_spec`), nếu không bước `kiem_tra_nguon` báo "không thấy bảng nguồn".
- **Pool `dbt_heavy` chỉ 2 slot** (RAM): 51 DAG ingest chạy tuần tự, mất vài giờ lần đầu.

**Giả lập CDC (luồng C):** `scripts/demo/demo.sh c all` (WSL). Bước 3 từng "KHÔNG" vì đọc topic bằng `-o @thời_điểm:end` + `timeout` làm WSL nuốt đầu ra; đã đổi sang `-o -200 -n 200` (tự thoát). Dọn dòng demo: `demo.sh reset c`.