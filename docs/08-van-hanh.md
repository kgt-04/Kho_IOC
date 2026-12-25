# 08. Vận hành

## Một ngày của hệ thống (giờ VN)

| Giờ | Việc |
|---|---|
| 02:00 | 51 `ingest_raw_*` (2 slot dbt, tuần tự) → `core_silver_dwh` → mart |
| 03:30 | `iceberg_maintenance` |
| 00:00–05:00 | `cdc_lam_moi` không chạy |
| 05:00–23:45 | `cdc_lam_moi` mỗi 15 phút |
| **09:30, 17:30** | `dong_bo_analytics` (cần token mới của ngày) |
| mỗi 5 phút | `trang_thai_he_thong`, `cdc_slot_watchdog`, `connect_watchdog`, `iot_alerts` |
| mỗi 30 phút | `giam_sat_chat_luong`: đối chiếu mới nhất của mỗi bảng phải OK; không cột cá nhân theo tên cột; bảng CDC có đối chiếu gần đây (đỏ = có điểm không đạt, xem log `[LỖI]`) |
| Chủ nhật 04:30 | `airflow_db_clean`: xóa lịch sử chạy Airflow cũ hơn 30 ngày (`AIRFLOW_DB_KEEP_DAYS`) |
| mỗi 15 phút | đồng bộ trạng thái DAG vào OM (tác vụ Windows) |
| mỗi 30 giây | poller IoT (khi bật) |

## Việc tay hằng ngày

Dán token analytics trước 09:30 ([04](04-dong-bo-analytics.md)). Thiếu token: dữ liệu và zip giữ bản cũ.

## Sau khi máy khởi động lại

Docker Desktop chỉ lên khi có người đăng nhập Windows. Container có `restart: unless-stopped` nên tự lên. Nếu Docker kẹt: tắt tiến trình Docker Desktop, `wsl --shutdown`, mở lại. Máy tắt lúc DAG đến giờ thì lượt đó bị bỏ (riêng pipeline đêm chạy bù). Kiểm tra: `docker ps`, các cổng ở [README](README.md), CDC 2 connector `RUNNING`.

## RAM và đĩa

- `.wslconfig`: `memory=11GB`, `swap=4GB`; Docker thấy ~10,7 GB. Windows chỉ còn ~1 GB; mở thêm ứng dụng nặng có thể làm hệ thống dừng tiến trình nền.
- Trino: `mem_limit 3584m`, heap 3G, `query.max-memory 2GB` (áp dụng khi tạo lại container). OM + OpenSearch ~2,5–3 GB. Không chạy cùng lúc: crawl, `om-sync-all`, profiler.
- Pool `dbt_heavy` = 2 slot; không tăng khi RAM hẹp.
- Dọn đĩa: `docker builder prune`, xóa DB/dump cũ; ổ C cần ≥ 20% trống. Iceberg giữ snapshot 3 ngày (`ICEBERG_RETENTION`) nên đĩa giảm sau lần `iceberg_maintenance` kế tiếp, không giảm ngay.

## Tài khoản

Danh sách đầy đủ: `data/tai-khoan/TAI-KHOAN-DANG-NHAP-UAT.docx` (mật khẩu thật lấy từ `.env`, không commit, không gửi qua chat). Đổi mật khẩu trong `.env` thì file này lỗi thời, phải tạo lại. Không ghi trong file: token analytics, khóa IoT/camera, các khóa nội bộ của container.

Đăng nhập Edge hàng loạt (Superset, Trino, OM, S3 admin, Airflow, gateway): qua CDP port 9333. Airflow không nhận form điền sẵn: lấy token `POST /auth/token` rồi đặt cookie `_token`.

## Bố cục S3

`s3://lakehouse/warehouse/` có 8 thư mục (trước đây 22 schema nằm ngang hàng):

| Thư mục | Schema bên trong |
|---|---|
| `raw/`, `silver/`, `crawl_silver/`, `dwh/` | mỗi thư mục một schema cùng tên (đã là một tầng, bọc thêm chỉ làm tên lặp) |
| `mart/` | 8 schema `mart_*` |
| `quality/` | `dq`, `gov` |
| `tmp/` | `audit_mart_*` (vùng nháp ghi–kiểm–công bố) và `dbt_test__audit`; dựng lại được |

Bảng nằm ở `warehouse/<tầng>/<schema>/<bảng>-<uuid>/` (`data/`, `metadata/`). **Vị trí phải đặt lúc tạo schema** vì Trino (JDBC catalog) không đổi được vị trí schema, bảng hay tên schema. Nên mọi nơi tạo schema đều theo một quy tắc: Python dùng `src/data_loader/lakehouse_layout.py` (`create_schema_sql`), dbt dùng macro `schema-location.sql` (ghi đè `trino__create_schema`). Hai nơi phải khớp. Thêm schema mới thuộc nhóm nào thì sửa cả hai.

- Chuyển schema đã có: `di_chuyen_schema.py --plan|--apply <schema>...` (trong container airflow). Mỗi schema đi qua schema tạm `<schema>__mig`, đối chiếu số dòng từng bảng trước khi xóa bản cũ, giữ nguyên DDL (cột, phân vùng). Cần tạm dừng DAG ghi/đọc schema đó. Schema nháp (`audit_*`, `dbt_test__audit`) dùng `--rong` (tạo lại rỗng, dbt dựng lại ở lần chạy tới).
- Sau khi chuyển, Trino xóa file dữ liệu nhưng để lại vỏ thư mục rỗng: `bash scripts/ops/s3-don-thu-muc-rong.sh [--apply]` chỉ xóa thư mục 0 byte mà catalog không dùng; thư mục có dữ liệu chỉ được báo cáo.
- Sao lưu S3 trước khi chuyển (`backup-lakehouse.sh`, khoảng 26 phút cho 6 GB).
## Sao lưu

`scripts/ops/backup-lakehouse.sh` (profile `backup`): dump 4 DB (`iceberg_catalog`, `airflow`, `superset`, `openmetadata`) và bản sao S3 sang `BACKUP_ROOT`; khôi phục thử vào `ioc-backup-db`. **Không** gồm DB nguồn `ioc_laocai`, TimescaleDB, `.env`, secrets, `data/`. Chưa có lịch tự động. Không chạy lúc 03:30.

## Sự cố đã gặp

| Hiện tượng | Nguyên nhân | Xử lý |
|---|---|---|
| Trino khởi động lại, task dbt `TOO_MANY_REQUESTS`/`OutOfMemoryError` | RAM Trino, nhiều luồng nặng cùng lúc | không chạy hai luồng nặng; tăng `mem_limit` |
| Container thoát mã 137 | hết RAM hoặc đĩa C đầy | giải phóng đĩa, bật lại container |
| `kiem_tra_nguon` báo "không thấy bảng nguồn" cho schema có gạch ngang | tên schema suy từ id nguồn | `source_spec` phải lấy `schema` thật từ manifest (đã sửa) |
| `core_silver_dwh` không chạy | còn nhóm `ingest_raw_*` chưa xong/lỗi | chạy lại nhóm đó |
| `cdc_recon_all` FAIL sau đổi dump | `cdc_state_*` còn dòng dump cũ | [00-trien-khai](00-trien-khai.md) bước 7 |
| Debezium source `FAILED` sau đổi DB | offset/LSN cũ | stop → DELETE offsets → resume |
| `demo.sh c` bước 3 "chưa đủ 5 sự kiện" | WSL nuốt đầu ra khi `timeout` kill `docker exec` | đọc topic bằng `-o -200 -n 200` (đã sửa) |
| Schema mới tạo nằm ngoài tầng (thư mục `warehouse/<schema>/` thay vì `mart/`, `quality/`, `tmp/`) | tạo schema bằng `create schema` thường | dùng `create_schema_sql()` hoặc macro `schema-location.sql`; chuyển bằng `di_chuyen_schema.py` |
| Mọi DAG raw lỗi ở lần đầu | chưa tạo bucket `lakehouse`/`gov_setup` | [00-trien-khai](00-trien-khai.md) bước 6 |
| Lỗi khi nạp `han_hoan_thanh` | giá trị `infinity` | đổi `9999-12-31` ở nguồn UAT |
| `UNSAFE_LEGACY_RENEGOTIATION` khi crawl | TLS cũ của site | đã cho phép trong `analytics_crawler/client.py` |
| Cổng 8090/12535 không trả lời từ host | Docker Desktop mất port-forward | `docker restart ioc-gateway ioc-seaweedfs-admin` |
| `mart_moi_truong` lỗi | chưa có dữ liệu IoT | dựng IoT theo [06](06-file-iot-camera.md), chờ vài chu kỳ rồi chạy lại |
| Script `.sh` báo `$'\r': command not found` hoặc Airflow trả 401 khi chạy `om-sync-all.sh` | `.env` có xuống dòng kiểu Windows (CRLF) nên mật khẩu dính `\r` | chuẩn hóa `.env` về LF (nên lưu bằng trình soạn thảo giữ LF, hoặc ghi bằng `WriteAllText` với chuỗi đã bỏ `\r`) |
| OM không có lineage cho bảng raw mới | bộ lọc nạp Postgres (`ingest-postgres.yaml`) chỉ giữ bảng nguồn đã có cạnh | chạy `om-gen-postgres-filter.py --apply` rồi `om-sync-all.sh --no-profiler` |
| `core_silver_dwh` lỗi `assert_no_pii_columns` | raw `ext_sync__*` có cột cá nhân (email...) | đã lọc ở `lakeio.safe_columns`; bảng cũ tự được gỡ cột ở lần `ensure` kế tiếp, hoặc `alter table ... drop column` |
| `ingest_raw_cap_tren` lỗi `Column 'user_name' cannot be resolved` | khóa chính của bảng chứa cột bị loại | bộ sinh model bỏ khóa khi khóa chứa cột bị loại (đã sửa); sinh lại và chạy lại |
| `connect_watchdog`/`iot_alerts` lỗi `iot-db` | chưa dựng IoT | dựng IoT; `connect_watchdog` nay vẫn restart connector khi không ghi được cảnh báo |
| Poller IoT 401 dù `.env` đúng | biến môi trường shell ghi đè `.env` | bỏ biến (`Remove-Item Env:IOT_PARTNER_KEY`) rồi `up -d --force-recreate iot-poller` |
| `giam_sat_chat_luong` đỏ ở phép `cot_ca_nhan` | cột khớp mẫu nhạy cảm ở raw/silver/dwh/mart (mẫu `SENSITIVE` trong `src/data_loader/giam_sat_san_pham.py`) | bảng thật chứa dữ liệu cá nhân: xóa/gỡ cột. Cột lành tính trùng mẫu: thêm vào `APPROVED` kèm lý do. Test mẫu: `scripts/tests/test-giam-sat-san-pham.py` |
| Bảng `raw.ext_analytics__*` còn sau luồng crawl (có `ho_va_ten` người có công) | lần crawl bị ngắt trước bước `drop_raw` | `python3 run_crawl_flow.py --verify` rồi `--purge` (xóa cả `crawl_silver`); không model dbt nào đọc chúng |
| Cảnh báo đĩa trong `data/status/may-chu.json` khóa `dia` | ổ C: hoặc đĩa ảo WSL dưới 15% / 20 GB | dọn `docker system prune`, file dump cũ, DB tạm |
| Task Airflow treo giữ slot pool `dbt_heavy` | không có giới hạn thời gian | `DEFAULT_ARGS.execution_timeout` = 2 giờ (task raw dài nhất đo được 364 giây) |
| `demo.sh d` bước 1 FAIL dù poller gọi 200 | gateway ghi log JSON `"status":200`, kiểm tra cũ tìm `status=200` | đã sửa `flows/d-iot.sh` |
| Script Python gọi `docker exec -e TRINO_PASSWORD` từ WSL lỗi `NullPointerException` (Trino CLI) | WSL không chuyển biến môi trường sang `docker.exe` | `export WSLENV="${WSLENV:+$WSLENV:}TRINO_PASSWORD"` trước khi chạy |
| `demo.sh d` bước 7 báo "DB nóng và mart lệch" vài giá trị | poller nạp liên tục (30 giây/lần), mart trễ một chu kỳ sink so với DB nóng | không phải lỗi luồng; phép đối chiếu số dòng (`iot-recon-...py`) vẫn `[OK]`; chạy lại ngay sau `dbt run` để so |
| `giam_sat_chat_luong` đỏ ở `cdc_do_tuoi` dù CDC chạy | phép kiểm đo tuổi bản đối chiếu `raw_cdc`, chỉ `cdc_recon_all` chạy tay mới ghi | đã đổi thành kiểm connector Kafka Connect `RUNNING` |
| DAG `airflow_db_clean` lỗi `Could not parse SQLAlchemy URL` | Airflow 3 không cho task đọc DB metadata | thay bằng tác vụ Windows `IOC-Airflow-DB-Clean` (Chủ nhật 04:30, `scripts/tools/airflow-db-clean.ps1`) |
| `core_silver_dwh` đỏ ở test `accepted_values` của `fct_trang_thai_bieu.trang_thai` (giá trị `draft`) | dòng thử CDC còn sót trong DB nguồn UAT (`source = demo_cdc`) | xóa dòng thử; `cdc_lam_moi` rồi `core_silver_dwh` chạy lại |
| Raw `ext_demo__*` mang dữ liệu thử sau khi nạp `demo_loi` hoặc `demo_tu_choi` | thử nghiệm kiểm tra chất lượng ghi đè raw (nạp snapshot) | nạp lại `--dir /data/samples/demo` (xem `12-nguon-moi-va-chat-luong-file.md`) |

## Ghi chú còn mở

- Chưa push 3 commit cục bộ lên GitHub (repo công khai).
- OpenMetadata khai báo hai nơi (`docker-compose.om.yml` và profile `governance`); chưa chọn.
- Tên DAG demo (`demo_a_db_batch`, `demo_b_file`, `demo_c_cdc`, `demo_d_iot`, `demo_e2e`, `ingest_files_demo`, `alert_drill`) dùng để trình bày; kịch bản: `scripts/demo/demo.sh list`.
