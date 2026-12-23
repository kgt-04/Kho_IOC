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
- Dọn đĩa: `docker builder prune`, xóa DB/dump cũ; ổ C cần ≥ 20% trống. Iceberg giữ snapshot 7 ngày nên đĩa không giảm ngay.

## Tài khoản

Danh sách đầy đủ: `data/tai-khoan/TAI-KHOAN-DANG-NHAP-UAT.docx` (mật khẩu thật lấy từ `.env`, không commit, không gửi qua chat). Đổi mật khẩu trong `.env` thì file này lỗi thời, phải tạo lại. Không ghi trong file: token analytics, khóa IoT/camera, các khóa nội bộ của container.

Đăng nhập Edge hàng loạt (Superset, Trino, OM, S3 admin, Airflow, gateway): qua CDP port 9333. Airflow không nhận form điền sẵn: lấy token `POST /auth/token` rồi đặt cookie `_token`.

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
| Mọi DAG raw lỗi ở lần đầu | chưa tạo bucket `lakehouse`/`gov_setup` | [00-trien-khai](00-trien-khai.md) bước 6 |
| Lỗi khi nạp `han_hoan_thanh` | giá trị `infinity` | đổi `9999-12-31` ở nguồn UAT |
| `UNSAFE_LEGACY_RENEGOTIATION` khi crawl | TLS cũ của site | đã cho phép trong `analytics_crawler/client.py` |
| Cổng 8090/12535 không trả lời từ host | Docker Desktop mất port-forward | `docker restart ioc-gateway ioc-seaweedfs-admin` |
| `mart_moi_truong` lỗi | chưa có dữ liệu IoT | dựng IoT theo [06](06-file-iot-camera.md), chờ vài chu kỳ rồi chạy lại |
| `core_silver_dwh` lỗi `assert_no_pii_columns` | raw `ext_sync__*` có cột cá nhân (email...) | đã lọc ở `lakeio.safe_columns`; bảng cũ tự được gỡ cột ở lần `ensure` kế tiếp, hoặc `alter table ... drop column` |
| `ingest_raw_cap_tren` lỗi `Column 'user_name' cannot be resolved` | khóa chính của bảng chứa cột bị loại | bộ sinh model bỏ khóa khi khóa chứa cột bị loại (đã sửa); sinh lại và chạy lại |
| `connect_watchdog`/`iot_alerts` lỗi `iot-db` | chưa dựng IoT | dựng IoT; `connect_watchdog` nay vẫn restart connector khi không ghi được cảnh báo |
| Poller IoT 401 dù `.env` đúng | biến môi trường shell ghi đè `.env` | bỏ biến (`Remove-Item Env:IOT_PARTNER_KEY`) rồi `up -d --force-recreate iot-poller` |

## Ghi chú còn mở

- Chưa push 3 commit cục bộ lên GitHub (repo công khai).
- OpenMetadata khai báo hai nơi (`docker-compose.om.yml` và profile `governance`); chưa chọn.
- Tên DAG demo (`demo_a_db_batch`, `demo_b_file`, `demo_c_cdc`, `demo_d_iot`, `demo_e2e`, `ingest_files_demo`, `alert_drill`) dùng để trình bày; kịch bản: `scripts/demo/demo.sh list`.
