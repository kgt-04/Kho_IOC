# 06b. BI (Superset), sao lưu, triển khai, docker-compose: chi tiết

> Phạm vi: (C) dựng và kiểm Superset, (D) sao lưu/khôi phục, `docker-compose.yml`, script `setup`, mở các trang bằng Edge.
> Phần giám sát và OpenMetadata ở [06a](06a-giam-sat-va-openmetadata-chi-tiet.md). Tổng quan: [tong-quan-cac-pipeline.md](../tong-quan-cac-pipeline.md).
> Nguồn: đọc mã ngày 21/12/2026 và lệnh chỉ đọc trên hệ thống đang chạy. Không có mật khẩu/khóa/token trong tài liệu (chỉ tên biến).
> Viết tắt đường dẫn: `B/` = `scripts/bi/`, `O/` = `scripts/ops/`, `S/` = `scripts/setup/`, `T/` = `scripts/tools/`.

---

# PHẦN C. BI: SUPERSET

## C0. Luồng dựng

```mermaid
flowchart LR
  SPEC["legacy/metabase/metabase_dashboards.py\nDASHBOARDS: 8 dashboard, 70 card (SQL Trino trên mart_*)"] --> CH["B/superset_charts.py\nbuild_chart + layout (chỉ dựng JSON)"]
  CH --> PV["B/provision-superset.py\nREST API Superset"]
  RL["B/superset_roles.py\nIOC Viewer + user viewer"] --> PV
  PV -->|"database 'IOC Lakehouse (Trino)'\nuser bi (chỉ đọc mart_*)"| SS[("Superset :8088\nmetadata ở DB superset/ioc-dwh-pg")]
  SS -->|"Trino https:8443 (rules.json: bi chỉ SELECT mart_*)"| TR[("iceberg.mart_*")]
  VF["B/verify-superset.py"] -->|GET chart data, thử quyền viewer| SS
  SS -->|"om-ingest.sh superset"| OM[("OpenMetadata")]
```

**Phụ thuộc ẩn quan trọng:** đặc tả 8 dashboard **không nằm** trong `scripts/bi/` mà ở `legacy/metabase/metabase_dashboards.py` (251 dòng). `B/superset_charts.py:12-16` tìm file này trong `scripts/bi/` rồi trong `legacy/metabase/` và `import DASHBOARDS`. Nghĩa là thư mục "legacy" đang được dùng thật: xóa nó thì không dựng được Superset (và `om-build-metrics.py` cũng import qua đây). `legacy/metabase/provision-metabase.py` (163 dòng) chỉ còn là mã tham chiếu (Metabase đã gỡ khỏi compose ngày 01/12, ADR-003; DB `metabase` trong `ioc-dwh-pg` vẫn còn).

## C1. Superset trong compose

Dịch vụ `superset` (`docker-compose.yml:92-128`): image `ioc-superset:6.1.0` dựng từ `infra/superset/Dockerfile`, profile `bi`, `mem_limit 1536m`, cổng `127.0.0.1:${SUPERSET_PORT:-8088}`, phụ thuộc `dwh-postgres` healthy, healthcheck `curl /health` (start_period 120 s). Khởi động bằng `infra/superset/start-superset.sh`: `superset db upgrade` -> `fab create-admin` (idempotent: lỗi do đã tồn tại bị nuốt) -> `superset init` -> `gunicorn` 1 worker x 6 thread, timeout 120 s. Cấu hình `infra/superset/superset_config.py`: `ALERT_REPORTS` và `THUMBNAILS` tắt, `DASHBOARD_RBAC` bật (gán dashboard theo vai trò), không Celery/Redis; kết nối Trino kiểm cert bằng file mount `/etc/trino-ca/trino-cert.pem`.

Biến cần (không có mặc định): `SUPERSET_SECRET_KEY`, `SUPERSET_PG_PASSWORD`, `SUPERSET_ADMIN_PASSWORD` (compose báo lỗi nếu thiếu).

## C2. `provision-superset.py`: từng bước

| Mục | Chi tiết |
|---|---|
| Mục đích | Dựng toàn bộ nội dung Superset bằng REST (idempotent): kết nối DB, dataset ảo, chart, dashboard, vai trò, user viewer |
| Kích hoạt | Chạy tay. Không nằm trong cron hay DAG |
| Lệnh | `cd /home/thanh/UAT_cmc && set -a && . ./.env && set +a && python3 scripts/bi/provision-superset.py [--only N]` |
| Biến bắt buộc | `SUPERSET_ADMIN_PASSWORD`, `TRINO_BI_PASSWORD`; tùy chọn `SUPERSET_URL` (mặc định `http://127.0.0.1:8088`), `SUPERSET_ADMIN_USER` (`admin`), `SUPERSET_VIEWER_USER` (`viewer`), `SUPERSET_VIEWER_PASSWORD` (thiếu thì **bỏ qua tạo user viewer** nhưng vẫn tạo vai trò) |
| Thoát | mã 1 nếu có chart lỗi (`B/provision-superset.py:151`) |

Các bước (`main`, dòng 113-151):

1. **`login()`** (dòng 57-69): chờ `GET /health` tối đa 90 x 4 s; `POST /api/v1/security/login` (provider `db`, `refresh`), lấy `access_token`; `GET /api/v1/security/csrf_token/` -> header `X-CSRFToken`, `Referer`.
2. **`ensure_database()`** (dòng 76-83): tìm database tên `IOC Lakehouse (Trino)`; có thì `PUT` còn không `POST`. URI `trino://bi:<mật khẩu mã hóa URL>@trino:8443/iceberg`, `engine_params.connect_args = {http_scheme: https, verify: /etc/trino-ca/trino-cert.pem}`, `expose_in_sqllab: true`, `allow_dml: false`.
3. **`cleanup(only)`** (dòng 86-96): **xóa** dashboard slug bắt đầu `ioc-d` (hoặc `ioc-d<N>`), chart gắn dataset `ioc_d*`, rồi chính dataset. Tức mỗi lần chạy là **dựng lại từ đầu**: id dashboard/chart/dataset mới được cấp (xem rủi ro).
4. **Với mỗi dashboard** `di` trong `DASHBOARDS`: `POST /api/v1/dashboard/` (`slug=ioc-d<di>`, `published=true`).
5. **Với mỗi card** `ci` (dòng 99-110 và 125-142):
   - `make_dataset`: `POST /api/v1/dataset/` dataset ảo tên `ioc_d<di>_c<ci:02d>` với `sql = card["sql"]`; `PUT` mô tả = tên card; đọc cột; đánh dấu cột `date*/timestamp*` là `is_dttm`.
   - `build_chart(card, cols)` (`superset_charts.py:27-56`): ánh xạ `scalar -> big_number_total` (metric `MAX("cột đầu")`), `pie -> pie`, `bar|row -> echarts_timeseries_bar` (`row` = ngang), `line -> echarts_timeseries_line`, `table -> table` (raw, 10 dòng/trang, có tìm kiếm). Metric cho pie/bar/line là `SUM("cột metric")`; `row_limit=1000`.
   - `POST /api/v1/chart/` kèm `params`, `query_context` tối giản (`superset_charts.py:59-66`) và gắn dashboard.
   - **Kiểm ngay:** `GET /api/v1/chart/{id}/data/`; `status != success` hoặc có `error` thì `errors += 1` và in `LỖI`; thành công in số dòng. Lỗi API ở một card (`SystemExit`) cũng chỉ tính vào `errors`, không dừng cả lô.
6. **`layout(title, items)`** (`superset_charts.py:69-96`): lưới Metabase 24 cột đổi sang 12 cột Superset (`w = max(2, w//2)`), xuống hàng khi tổng >12; chiều cao scalar 26, khác `h*9`. `PUT /api/v1/dashboard/{id}` với `position_json`.
7. **`ensure_viewer`** (xem C4).
8. In `Xong. Lỗi: N`, `exit 1` nếu `N>0`.

`--only N`: chỉ xóa và dựng lại dashboard `N` (giữ id các dashboard khác); khi đó quyền xem của viewer vẫn tính trên mọi dataset `ioc_d*` (dòng 148-150).

Đầu ra thật (kiểm DB `superset` trong `ioc-dwh-pg`, 21/12): dashboard slug `ioc-d1..d7` có id 15..21, `ioc-d8` có id **23** (id 22 từng bị bỏ do dựng lại), 70 chart, 70 dataset `ioc_d%`, vai trò: Admin, Public, Alpha, Gamma, sql_lab, **IOC Viewer**.

Idempotency: chạy lại cho kết quả tương đương nhưng **đổi id** (xóa rồi tạo). Hệ quả: `infra/openmetadata/data-products.yaml` ghi cứng `ioc-superset.15..21`; chạy lại toàn bộ provision làm id trượt, `om-build-data-products.py` sẽ lỗi (xem 06a mục B8.2) cho đến khi sửa yaml. Dùng `--only N` để hạn chế.

Lỗi thường gặp:

| Dấu hiệu | Nguyên nhân | Xử lý |
|---|---|---|
| `Superset chưa sẵn sàng` | lần đầu init DB 1-3 phút | chờ rồi chạy lại |
| `HTTP 400 ... ` ở GET/DELETE | gửi `Content-Type` JSON cho request không thân (đã xử lý ở `api()`) | không cần làm gì |
| chart `LỖI ...` | mart rỗng/chưa có (chưa chạy `mart_*`), hoặc `bi` không có quyền | chạy DAG mart; kiểm `infra/trino/etc/rules.json` |
| `KeyError: SUPERSET_ADMIN_PASSWORD` | chưa nạp `.env` | `set -a; . ./.env; set +a` |

## C3. 8 dashboard, dùng mart nào

Nguồn: `legacy/metabase/metabase_dashboards.py` (liệt kê bằng chương trình đọc `DASHBOARDS`). Tên dataset: `ioc_d<N>_c<NN>`. Số chart = số card.

| N | Dashboard | Chart | Mart (bảng trong schema `mart_*`) | Dạng chart |
|---|---|---|---|---|
| 1 | Tiến độ nhập - duyệt biểu | 12 | `mart_tien_do_bieu.trang_thai_bieu` | 6 số lớn (tổng, đã duyệt, chờ duyệt, trả lại, nháp, tỷ lệ duyệt %), pie, cột theo kho, đường theo ngày, thanh giờ trung bình theo phòng, 2 bảng (chờ duyệt, trả lại) |
| 2 | Chất lượng dữ liệu (DQ) | 7 | `mart_chat_luong_du_lieu.ket_qua_tong_hop`, `.do_phu_bang_phang`, `.acl_mo_coi`, `.han_nop_mo_coi`, `.sheet_da_duyet_thieu_so_lieu` | 5 bảng, 2 thanh ngang (tỷ lệ lỗi %, độ phủ bảng phẳng) |
| 3 | Chỉ tiêu Tỉnh ủy | 8 | `mart_chi_tieu.tinh_uy` | 4 số lớn, 2 thanh ngang, cột theo kỳ, bảng top 20 |
| 4 | Hoạt động hệ thống | 8 | `mart_hoat_dong.hoat_dong_ngay`, `.nguoi_dung_theo_nhom` | 4 số lớn, 2 đường theo ngày, 2 thanh ngang |
| 5 | Điều hành & Đề án XHCN | 9 | `mart_dieu_hanh.nhiem_vu`, `.phan_anh`, `.de_an_xhcn` | 4 số lớn, pie, 2 thanh ngang, 2 cột |
| 6 | Tài sản công | 8 | `mart_tai_san_cong.tai_san` | 4 số lớn (số tài sản, nguyên giá, giá trị còn lại, số đơn vị), 2 thanh ngang, cột theo năm, bảng top 10 |
| 7 | Môi trường - trạm quan trắc | 7 | `mart_moi_truong.gia_tri_moi_nhat`, `.theo_gio` | 4 số lớn, đường PM2.5/PM10, 2 bảng |
| 8 | Địa bàn - chợ, cầu, an toàn thực phẩm | 11 | `mart_dia_ban.cho`, `.cau`, `.attp` (do `nap_crawl_analytics`, không do DAG đêm) | 6 số lớn, 3 pie, 2 bảng |

Tổng 70 chart (12+7+8+8+9+8+7+11). Mart không có chart nào: `mart_chi_tieu.skhcn`, `mart_tien_do_bieu.danh_sach_bieu`, `mart_tien_do_bieu.so_lieu_da_duyet`. Dashboard 8 chỉ có số liệu sau khi chạy `nap_crawl_analytics` (cần token crawl).

**Khác doc/mã cũ:** docstring `provision-superset.py:3` và `superset_roles.py:5` còn ghi "7 dashboard"; mã dựng 8 (số dashboard = độ dài `DASHBOARDS`). Docstring `legacy/metabase/provision-metabase.py:6` còn trỏ `scripts/bi/provision-metabase.py` (đã chuyển sang `legacy/`).

## C4. Quyền: `superset_roles.py`

`ensure_viewer(api, find, dataset_perms)` (dòng 31-67):

1. Lấy mọi `permissions-resources` (phân trang 500). Lấy tập quyền của vai trò **Gamma**.
2. Giữ quyền của Gamma **trừ**: view menu trong `DROP_VIEWS` (SQL Lab, Query, SavedQuery, Upload CSV/Excel/Columnar, Import Dashboards, Security, List Users/Roles, Action Log...), quyền có tiền tố trong `DROP_PERMS` (`can_write, can_share, can_export, can_csv, can_sqllab, can_execute_sql_query, can_copy_dash, can_save_dash, can_add, can_edit, can_delete...`) trừ nhóm `KEEP_WRITE` (`DashboardFilterStateRestApi, ExploreFormDataRestApi, ExplorePermalinkRestApi, DashboardPermalinkRestApi, KV, Log`: ghi trạng thái giao diện để lọc dashboard), và `menu_access` ngoài `Dashboards`, `Home`.
3. Thêm `datasource_access` cho mọi dataset `[IOC Lakehouse (Trino)].[ioc_d*]`.
4. Tạo (hoặc dùng lại) vai trò **`IOC Viewer`**; `POST /api/v1/security/roles/{id}/permissions` ghi đè tập quyền.
5. Gán vai trò cho mọi dashboard `ioc-d*` (`PUT dashboard {roles:[id]}`, nhờ `DASHBOARD_RBAC`).
6. User `viewer` (hoặc `SUPERSET_VIEWER_USER`): `POST`/`PUT /api/v1/security/users/` với mật khẩu `SUPERSET_VIEWER_PASSWORD`, email `<user>@ioc-dwh.example.com`, vai trò `IOC Viewer`. Mật khẩu được ghi lại mỗi lần chạy.

Hai lớp quyền độc lập: (a) Superset: `IOC Viewer` chỉ xem 8 dashboard; (b) Trino: user `bi` chỉ `SELECT` trên `iceberg.mart_*` và `information_schema` (`infra/trino/etc/rules.json`: `catalogs bi (iceberg|system) read-only`, `schemas bi mart_.*|information_schema`, `tables bi SELECT`). Người xem dashboard không thể đọc raw/silver kể cả khi có SQL Lab (vai trò Viewer đã bỏ SQL Lab).

Lỗi thường gặp: Superset 6.x đổi tên một số quyền `can_*` thì `DROP_PERMS` có thể không khớp (khi đó viewer có thêm quyền); `verify-superset.py` mới là bằng chứng.

## C5. `verify-superset.py`

`B/verify-superset.py` (91 dòng). Chạy: `set -a; . ./.env; set +a; python3 scripts/bi/verify-superset.py [metabase_snapshot.json]`. Bắt buộc biến `SUPERSET_ADMIN_PASSWORD` **và** `SUPERSET_VIEWER_PASSWORD` (dòng 72: `os.environ[...]`, thiếu thì `KeyError`).

1. Đăng nhập admin, liệt kê mọi chart; mỗi chart `GET /api/v1/chart/{id}/data/`: tính là đạt khi HTTP 200, `status=success`, `rowcount>0`. In `KHÔNG CÓ DỮ LIỆU` cho chart rỗng/lỗi (chart rỗng bị tính là lỗi dù đúng nghiệp vụ, ví dụ dashboard 8 khi chưa crawl).
2. Nếu truyền file snapshot Metabase (JSON): đối chiếu số liệu scalar (làm tròn 2 số) và số dòng bảng, in `KHỚP/LỆCH`. Chỉ còn ý nghĩa lịch sử (Metabase đã gỡ).
3. Đăng nhập `viewer`, kiểm 9 điều: đọc danh sách dashboard (200), xem dữ liệu chart (200), sửa chart/xóa chart/tạo dataset/sửa dashboard/chạy SQL Lab/sửa database/đọc danh sách user (cùng **403**) (dòng 74-84). In tên dashboard viewer thấy.
4. Thoát mã 1 nếu có chart lỗi, lệch hoặc check quyền sai.

Chưa xác minh: kết quả chạy `verify-superset.py` hiện tại (cần mật khẩu admin/viewer; chưa chạy trong lượt đọc này).

## C6. Cách chạy lại / sự cố

| Việc | Lệnh |
|---|---|
| Dựng lại 1 dashboard | `python3 scripts/bi/provision-superset.py --only 3` |
| Dựng lại tất cả | không `--only` (id đổi) |
| Kiểm | `python3 scripts/bi/verify-superset.py` |
| Cập nhật OM sau khi dựng lại | `bash scripts/tools/om-ingest.sh superset` rồi sửa `data-products.yaml` nếu id đổi, chạy `om-build-data-products.py`, `om-tidy-services.py` |
| Xem dashboard | `http://127.0.0.1:8088/superset/dashboard/ioc-d<N>/` |

---

# PHẦN D. SAO LƯU, KHÔI PHỤC, TRIỂN KHAI

## D1. `scripts/ops/backup-lakehouse.sh`

| Mục | Chi tiết |
|---|---|
| Mục đích | Sao lưu các DB metadata của lakehouse (đặc biệt `iceberg_catalog`) và dữ liệu S3 ra đĩa host |
| Kích hoạt | **Chạy tay. Chưa có cron/DAG** (`crontab -l` chỉ có `om-sync-all`). Đừng chạy giờ bảo trì Iceberg 03:30 |
| Lệnh | `bash scripts/ops/backup-lakehouse.sh [số-bản-giữ=7]`; đổi nơi lưu: `BACKUP_ROOT=/mnt/d/ioc-backup bash scripts/ops/backup-lakehouse.sh` |
| Biến | `BACKUP_ROOT` (mặc định `backups/lakehouse` trong repo, đã `.gitignore`), `S3_PORT` (8333), `S3_ACCESS_KEY`, `S3_SECRET_KEY` (từ `.env`); tham số 1 = số bản dump giữ lại |
| Yêu cầu | container `ioc-dwh-pg` chạy; `python3` + `boto3` trên host; (tùy chọn) `ioc-backup-db` |
| Thất bại | `set -euo pipefail`: `pg_dump` lỗi thì dừng toàn script |

Từng bước (`O/backup-lakehouse.sh`):

1. (dòng 10-13) `KEEP`, nạp `.env`, `STAMP=$(date +%Y%m%d-%H%M)`, `OUT=$ROOT/$STAMP`, tạo `$OUT` và `$ROOT/s3`.
2. (dòng 15-18) Với `iceberg_catalog airflow superset openmetadata`: `docker exec ioc-dwh-pg pg_dump -U dwh -Fc <db> > $OUT/<db>.dump`, in dung lượng. **Thứ tự cố ý: dump catalog trước, chép S3 sau**, để mọi file mà catalog nhắc tới đều có trong bản S3.
3. (dòng 22-33) **Khôi phục thử** nếu container `ioc-backup-db` đang chạy (profile `backup`): với từng DB, `DROP DATABASE IF EXISTS <db> WITH (FORCE)` rồi `CREATE DATABASE`, `pg_restore --no-owner --no-privileges < dump` (lỗi bị nuốt: `2>/dev/null || true`), rồi đối chiếu **tổng số dòng** mọi bảng schema `public` giữa `ioc-dwh-pg` và `ioc-backup-db` bằng truy vấn `xpath` + `query_to_xml` (đếm `count(*)` từng bảng, cộng lại). In `KHỚP` hoặc `LỆCH (đang ghi giữa lúc dump?)`. Không có container thì chỉ in gợi ý `docker compose --profile backup up -d backup-db`.
4. (dòng 35-55) Chép S3 tăng dần bằng `boto3` (endpoint `http://127.0.0.1:${S3_PORT}`): với bucket `lakehouse` và `backup`, `list_objects_v2` phân trang; file đích đã có **và cùng kích thước** thì bỏ qua (`kept`), ngược lại `download_file` (`new`). Object lỗi giữa chừng được liệt kê (`missing`, in tối đa 10) và **không làm script lỗi**. Không bao giờ xóa file trong bản sao khi object nguồn đã bị Iceberg dọn.
5. (dòng 58) Giữ `KEEP` thư mục `20*` mới nhất, xóa cũ hơn (`ls -1d "$ROOT"/20* | sort | head -n -KEEP | xargs -r rm -rf`). Thư mục `s3/` không bị xóa.
6. (dòng 59) In `XONG: <thư mục> (<tổng dung lượng>)`.

Đầu ra: `<BACKUP_ROOT>/<ngày-giờ>/{iceberg_catalog,airflow,superset,openmetadata}.dump` (định dạng custom `-Fc`) và `<BACKUP_ROOT>/s3/{lakehouse,backup}/...`.

Idempotent: có thể chạy lại (mỗi lần tạo thư mục dump mới; S3 chỉ chép phần mới). Khôi phục thử phá và dựng lại DB trong `ioc-backup-db` mỗi lần (không đụng DB thật).

Hiện trạng (đo 21/12): `backups/lakehouse/` có 2 bản dump đều ngày 03/12 (`20261203-1052`, `20261203-1103`, mỗi bản 2,7 MB), `s3/` 3,9 GB, và `marquez-truoc-khi-xoa.dump`. **Chưa có bản nào sau 03/12.** `ioc-backup-db` đang chạy, chứa các DB `iceberg_catalog, airflow, superset, openmetadata`.

### D1.1 Cái GÌ được và KHÔNG được sao lưu (khác mô tả "DB nguồn, catalog, cấu hình" ở doc tổng quan)

| Hạng mục | Có trong script? |
|---|---|
| `iceberg_catalog`, `airflow`, `superset`, `openmetadata` (trong `ioc-dwh-pg`) | Có |
| Bucket S3 `lakehouse`, `backup` | Có (tăng dần) |
| DB nguồn `ioc_laocai` (container `ioc-laocai-pg18`) | **Không**. Chỉ có gói dump cũ `backups/ioc-uat-20261126/` (`backups/` đã `.gitignore` một phần) |
| TimescaleDB IoT (volume `station-pipeline_pgdata`) | **Không** |
| Kafka/Redpanda (offset connector, topic) | **Không** (doc triển khai coi là đăng ký lại) |
| `.env`, `infra/trino/secrets/`, `infra/gateway/secrets/`, `data/` (inbox, `data/ingest/tokens.json`, `data/crawl/`) | **Không** |
| Các DB khác trong `ioc_dwh` (`metabase`, `dagster`, `ioc_dwh`) | **Không** |
| Cron/`crontab` của host | **Không** |

Nghĩa là "cấu hình" và "DB nguồn" **không** nằm trong script (mã khác doc tổng quan, `tong-quan-cac-pipeline.md:200`). Bản sao nằm cùng một máy/đĩa với dữ liệu gốc nên chưa chống được mất máy.

### D1.2 Khôi phục từ bản sao lưu (theo mã và `docs/architecture/ha-tang-hien-tai.md` mục 8)

1. Dựng `ioc-dwh-pg` và SeaweedFS **trống**.
2. `pg_restore -U dwh -d <db> <db>.dump` (tạo DB nếu cần; role `iceberg_catalog`, `airflow`, `superset` do `infra/postgres/init-dwh.sh` tạo lúc volume trống; **DB/role `openmetadata` không được script này tạo**, phải tạo tay).
3. Đưa `backups/lakehouse/s3/<bucket>/` về bucket cùng tên qua S3 API (giữ tên bucket `lakehouse` vì catalog lưu `s3://lakehouse/...`).
4. Giữ nguyên `AIRFLOW_FERNET_KEY` khi khôi phục DB `airflow`.
5. Phương án "bản sao nóng": trỏ catalog sang `ioc-backup-db` khi mất `ioc-dwh-pg`.

Chưa xác minh: chưa từng diễn tập khôi phục đầy đủ (doc hạ tầng và doc triển khai đều ghi vậy).

### D1.3 Lỗi thường gặp

| Dấu hiệu | Nguyên nhân | Xử lý |
|---|---|---|
| `bản sao ...: LỆCH` | dump chạy giữa lúc ghi, hoặc `pg_restore` lỗi bị nuốt | chạy lại lúc rảnh; chạy tay `pg_restore` không `2>/dev/null` để xem lỗi |
| `s3: ... không đọc được N` | object bị Iceberg dọn giữa lúc liệt kê | bình thường nếu nhỏ; chạy lại |
| `ModuleNotFoundError: boto3` | thiếu trên host | `pip install boto3` |
| Không thấy bản sao nóng | `ioc-backup-db` chưa chạy | `docker compose --profile backup up -d backup-db` (`BACKUP_DB_PASSWORD` trong `.env`) |

## D2. `restore_docker_db.sh`, `restore_uat_db.sh`, `post_restore_sanitize.sql`

Đây là khôi phục **DB nguồn ioc_laocai** từ gói UAT `backups/ioc-uat-20261126/` (khác với D1).

| Script | Môi trường | Các bước |
|---|---|---|
| `O/restore_docker_db.sh` (54 dòng) | container `ioc-laocai-pg18` (compose mount gói vào `/backups:ro`, `./scripts` vào `/scripts:ro`) | 1) `pg_isready` (dòng 18); 2) áp `/backups/vai-tro.sql` (lỗi bị bỏ qua); 3) `ALTER ROLE postgres, ioc_app, ioc_migrate, ioc_kho_ro` với mật khẩu `DEV_ROLE_PASSWORD` (mặc định `postgres`, **mật khẩu mặc định yếu, chỉ cho dev**); 4) `pg_restore --clean --if-exists --create /backups/ioc_laocai.dump` (lỗi chỉ cảnh báo); 5) chạy `/scripts/ops/post_restore_sanitize.sql`; in đếm bảng, `AspNetUsers`, `org_unit`, `report_form/sheet/cell` |
| `O/restore_uat_db.sh` (52 dòng) | Postgres tùy chọn qua `PG_HOST` (mặc định `localhost`), `PG_PORT` (5433), `PG_USER`, `PG_DB`; tham số 1 = thư mục gói (mặc định `backups/ioc-uat-20261126`) | 1) `sha256sum -c SHA256SUMS`; 2) áp `vai-tro.sql`; 3) `pg_restore ... --create`; 4) chạy `scripts/ops/post_restore_sanitize.sql`; 5) in nhắc: đặt mật khẩu role, giải nén `tep.tgz` (owner 0:0) và `khoa-giai-ma.tgz` (owner 1654:1654) vào volume, đặt `OrgSync__Enabled=false` |
| `O/post_restore_sanitize.sql` (18 dòng) | chạy trong 1 giao dịch | `UPDATE public.platform_setting SET value='false' WHERE key LIKE 'sso%.enabled'` (tắt SSO trỏ về prod), rồi `SELECT *` từ `report_datasource` và `report_form_target` để **người xem tay** có trỏ về prod không (script không tự xóa) |

Khác nhau cần nhớ: `restore_docker_db.sh` xác thực checksum **không** (không có bước `SHA256SUMS`), còn `restore_uat_db.sh` có; `docs/guides/runbook_uat_restore.md:27` nhắc `./scripts/tools/check_checksums.sh` (file có trong `scripts/tools/`).

`runbook_uat_restore.md` (91 dòng): gói gồm `ioc_laocai.dump`, `vai-tro.sql`, `tep.tgz`, `khoa-giai-ma.tgz`, `so-dong.tsv` (908 bảng), `SHA256SUMS`; quy trình: dừng `ioc-laocai-api/web` -> tạo role -> đặt mật khẩu -> `pg_restore` -> giải nén volume -> khử liên kết ngoài (`OrgSync__Enabled=false`, chạy `post_restore_sanitize.sql`) -> bật lại. Cảnh báo gói chứa dữ liệu nhạy cảm (tài khoản, SĐT, CCCD mã hóa, khóa giải mã), không commit.

Idempotent: `--clean --if-exists --create` làm **mất dữ liệu hiện có** của DB `ioc_laocai` trước khi nạp. Không chạy trên DB đang có dữ liệu cần giữ. Không chạy khi CDC đang bật mà không xử lý lại slot/connector (chưa xác minh hệ quả).

## D3. `decommission-legacy-dwh.sh`

`O/decommission-legacy-dwh.sh` (47 dòng), "Pha 08": gỡ DWH Postgres cũ sau khi lakehouse đã đối chiếu khớp. **Mặc định chạy thử** (in `[thử]`); thêm `--execute` mới làm thật, **không đảo ngược**.

Các bước: 0) `sha256sum -c` gói `backups/dwh-legacy-20261201/SHA256SUMS` (sai thì dừng); 1) `drop schema ... cascade` các schema `raw, silver, gold, src_*` trong `ioc_dwh` (in dung lượng trước), `drop server ioc_src`, `drop role bi_reader`; 2) (trừ khi `SKIP_TRINO=1`) xóa `infra/trino/etc/catalog/legacy_dwh.properties`, sửa `rules.json` bằng Python (gỡ `legacy_dwh|` và các luật bảng của nó) rồi `docker restart ioc-trino` (**có khởi động lại Trino**); 3) xóa kết nối Metabase "IOC DWH (gold)" qua API `:3000` (Metabase đã gỡ nên bước này sẽ lỗi nếu chạy ngày nay); 4) nhắc việc tay (bỏ service `dbt` cũ khỏi compose, biến `DWH_BI_PASSWORD`). Giữ lại DB `ioc_dwh` (chứa `metabase/airflow/iceberg_catalog/dagster`).

Hiện trạng: compose đã gỡ `dbt`, Metabase; DB `metabase`, `dagster` vẫn còn trong `ioc-dwh-pg`; `rules.json` hiện không còn catalog `legacy_dwh` (đã làm xong, hoặc làm tay; chưa xác minh) nên script chỉ còn giá trị lịch sử. `create-source-reader.sql`, `init-dwh.sh` vẫn dùng `DWH_BI_PASSWORD`, `DWH_METABASE_PASSWORD` (compose vẫn bắt buộc `DWH_BI_PASSWORD`, `DWH_METABASE_PASSWORD`: `docker-compose.yml:35,37`), nên "biến không còn dùng" ở dòng 46 của script là chưa đúng với compose hiện tại.

## D4. `docker-compose.yml`: mọi service

Tệp `docker-compose.yml` (608 dòng). Khai báo 20 service; project name mặc định `uat_cmc` (mạng `uat_cmc_default`, `om-ingest.sh` dùng tên này). Không có `depends_on` cho hầu hết giữa các profile; đã gom theo profile.

| Service (container) | Profile | Image | mem_limit | Cổng host | Phụ thuộc | Volume chính | Dòng |
|---|---|---|---|---|---|---|---|
| `postgres` (`ioc-laocai-pg18`) DB nguồn | (luôn) | postgres:18 | không đặt | `127.0.0.1:5433` | - | `pg18_data`; mount `backups/ioc-uat-20261126:/backups:ro`, `./scripts:/scripts:ro` | 2 |
| `dwh-postgres` (`ioc-dwh-pg`) catalog + metadata | (luôn) | postgres:18 | 1g | `127.0.0.1:5434` | `postgres` healthy | `dwh_pg_data`; `init-dwh.sh`, schema catalog Iceberg | 26 |
| `mediamtx` (`ioc-mediamtx`) camera | iot | bluenviron/mediamtx:1.21.4 | 256m | `127.0.0.1:8888, 8889, 9997`, udp `8189` | - | `infra/mediamtx/mediamtx.yml` | 64 |
| `superset` (`ioc-superset`) | bi | ioc-superset:6.1.0 (build) | 1536m | `127.0.0.1:8088` | `dwh-postgres` healthy | `infra/superset`, cert Trino | 92 |
| `gateway` (`ioc-gateway`) Nginx | lakehouse | nginx:1.30.6-alpine | 64m | `127.0.0.1:8090` (->8081 HTTP), `${GATEWAY_BIND:-127.0.0.1}:8490` (->8444 HTTPS) | `postgres` healthy | `./infra/gateway:/etc/nginx:ro` | 130 |
| `ingest-api` (`ioc-ingest-api`) | lakehouse | python:3.12-alpine | 128m | không (chỉ qua gateway) | - | `src/ingest_api`, `./data` | 153 |
| `seaweedfs` (`ioc-seaweedfs`) S3 | lakehouse | chrislusf/seaweedfs:4.53 | 512m | `127.0.0.1:8333` | - | `seaweedfs_data` | 177 |
| `seaweedfs-admin` | lakehouse | seaweedfs:4.53 | 128m | `127.0.0.1:12535` | `seaweedfs` healthy | `seaweedfs_admin_data` | 200 |
| `trino` (`ioc-trino`) | lakehouse | trinodb/trino:483 | 1536m | `127.0.0.1:8443` | `gateway` started, `seaweedfs` healthy, `dwh-postgres` healthy | `infra/trino/etc`, `secrets`, `trino_data` | 218 |
| `airflow` (`ioc-airflow`) | orchestration | ioc-airflow:local (build) | 1536m | `127.0.0.1:8085` | `trino` started, `dwh-postgres` healthy | `src/airflow/dags`, `src/dbt_lakehouse`, `src/data_loader`, `./data`, `airflow_logs` | 252 |
| `cdc-sandbox` (`ioc-cdc-sandbox`) | cdc | postgres:18 | 256m | không | - | `cdc_sandbox_data` | 328 |
| `redpanda` (`ioc-redpanda`) | cdc | redpandadata/redpanda:v26.2.7 | 768m | không | - | `redpanda_data` | 349 |
| `kafka-connect` (`ioc-kafka-connect`) | cdc | ioc-kafka-connect:local (build) | 1280m | `127.0.0.1:8083` | `redpanda` healthy | (volume ẩn danh) | 380 |
| `iot-db` (`ioc-iot-db`) TimescaleDB | iot | timescaledb-ha:pg16 | 512m | `127.0.0.1:5440` | - | `iot_pgdata` (external `station-pipeline_pgdata`) | 426 |
| `iot-db-policy` (`ioc-iot-db-policy`) một lần | iot | timescaledb-ha:pg16 | 128m | không | `iot-db` healthy | SQL retention + schema cảnh báo | 451 |
| `iot-poller` | iot | ioc-iot-poller:local (build) | 128m | không | `iot-db` healthy | - | 469 |
| `iot-viewer` | iot | ioc-iot-viewer:local (build) | 128m | `127.0.0.1:8800` | `iot-db` healthy | - | 490 |
| `openmetadata-search` | governance | elasticsearch:9.3.0 | 1100m | không | - | `openmetadata-search-data` | 511 |
| `openmetadata` (`ioc-openmetadata`) | governance | openmetadata/server:2.1.1 | 1280m | `127.0.0.1:8585` | `openmetadata-search`, `dwh-postgres` healthy | - | 529 |
| `backup-db` (`ioc-backup-db`) | backup | postgres:18 | 192m | `127.0.0.1:5435` | - | `backup_db_data` | 565 |

Ghi chú:

- **Profile:** `lakehouse` (gateway, ingest-api, seaweedfs, seaweedfs-admin, trino), `orchestration` (airflow), `bi` (superset), `cdc` (cdc-sandbox, redpanda, kafka-connect), `iot` (mediamtx, iot-*), `governance` (OpenMetadata + ES), `backup` (backup-db). `postgres` và `dwh-postgres` không có profile nên luôn dựng với `docker compose up`.
- **Tổng `mem_limit` các service có đặt** = 12.492 MB (~12,2 GB) **lớn hơn** RAM máy 10 GB (`MemTotal` 9.947 MB); nguồn `postgres` không đặt trần. Máy chỉ chạy được vì không service nào dùng hết trần cùng lúc (RAM trống hiện 4.143 MB). Trang tình trạng cảnh báo vàng khi RAM trống <500 MB.
- **Volume có tên cố định:** `ioc_laocai_pg18_data`, `ioc_dwh_pg_data`, `ioc_seaweedfs_data`, `ioc_seaweedfs_admin_data`, `ioc_trino_data`, `ioc_airflow_logs`, `ioc_cdc_sandbox_data`, `ioc_redpanda_data`, `ioc_openmetadata_search_data`, `ioc_backup_db_data`; riêng `iot_pgdata` là **external** tên `station-pipeline_pgdata` (phải có sẵn; máy mới `docker volume create` trước) (dòng 584-608).
- **Cổng chỉ nghe `127.0.0.1`** (sửa từ doc triển khai: mục 2 dòng 5 nói DB nguồn mở mọi giao diện; compose hiện bind `127.0.0.1:5433`, commit `f800776`). Ngoại lệ có chủ đích: HTTPS gateway nghe theo `GATEWAY_BIND`.
- **Healthcheck:** có ở mọi DB, gateway, ingest-api, seaweedfs, superset, kafka-connect, redpanda, ES; **không** có ở `airflow`, `openmetadata`, `trino`, `iot-poller`, `iot-viewer`, `mediamtx`, `seaweedfs-admin` (docker ps hiện `Up` không `healthy`). `trang_thai_he_thong`/trang web chỉ biết "Up".
- `restart: unless-stopped` mọi service, trừ `iot-db-policy` (`"no"`, chạy một lần; `Exited (0)` là bình thường).
- **Giao tiếp:** Airflow đọc Trino qua `trino:8443`, S3 qua `seaweedfs:8333`, DB IoT `iot-db`, Connect `kafka-connect:8083`; hai biến `IOT_DATABASE_URL`/`IOT_ALERTS_WRITE_URL` ghép từ biến có thể rỗng nếu thiếu profile `iot` (xem lỗi `loi.iot` ở 06a).
- `AIRFLOW__CORE__PARALLELISM=6`, `MAX_ACTIVE_TASKS_PER_DAG=2`; pool `dbt_heavy` = 2 (`entrypoint.sh:17`); `AIRFLOW__DAG_PROCESSOR__REFRESH_INTERVAL=120`.
- `openmetadata` chạy `openmetadata-ops.sh migrate` rồi start; cần role/DB `openmetadata` **trong dwh-postgres đã tồn tại** (mật khẩu `OM_PG_PASSWORD`, mặc định `change_me` nếu không đặt) vì `init-dwh.sh` không tạo (kiểm `grep -i "create database"`: chỉ `metabase, iceberg_catalog, airflow, superset`). Dịch vụ đang chạy nên DB đã được tạo tay trước đó.
- Các biến `${VAR:?Thiếu ...}` làm `docker compose` dừng ngay nếu `.env` thiếu: `DWH_PASSWORD, DWH_BI_PASSWORD, DWH_SRC_READER_PASSWORD, DWH_METABASE_PASSWORD, ICEBERG_CATALOG_PASSWORD, AIRFLOW_PG_PASSWORD, SUPERSET_PG_PASSWORD, SUPERSET_SECRET_KEY, SUPERSET_ADMIN_PASSWORD, S3_ACCESS_KEY, S3_SECRET_KEY, S3_UI_ADMIN_PASSWORD, S3_UI_VIEWER_PASSWORD, TRINO_SHARED_SECRET, AIRFLOW_FERNET_KEY, AIRFLOW_API_SECRET_KEY, AIRFLOW_JWT_SECRET, AIRFLOW_ADMIN_PASSWORD, TRINO_DBT_PASSWORD, IOT_DB_USER, IOT_DB_PASSWORD, IOT_DB_NAME, IOT_READER_PASSWORD, IOT_ALERT_WRITER_PASSWORD, IOT_PARTNER_KEY`.

### D4.1 Lệnh dựng

```bash
docker compose up -d postgres dwh-postgres                                  # lớp nguồn + catalog
docker compose --profile lakehouse up -d                                    # gateway, ingest-api, S3, Trino
docker compose --profile lakehouse --profile orchestration up -d --no-deps airflow
docker compose --profile bi up -d --no-deps superset
docker compose --profile cdc up -d                                          # sandbox, Redpanda, Connect
docker compose --profile iot up -d
docker compose --profile governance up -d                                   # OpenMetadata + ES
docker compose --profile backup up -d backup-db
```

`--no-deps` được khuyên ở nhiều chỗ để không tạo lại `dwh-postgres` khi pipeline đang chạy (mất kết nối DB giữa chừng).

## D5. `scripts/setup`

### D5.1 `generate-gateway-certs.sh [tên/IP...]`

- Sinh vào `infra/gateway/secrets/` (không commit). Lần đầu tạo CA riêng `ca.key/ca.crt` (RSA 3072, 3650 ngày, CN `IOC Lao Cai Gateway CA`); CA chỉ tạo **một lần** (dòng 12-17).
- Mỗi lần chạy **cấp lại** chứng chỉ máy chủ (`server.key/server.crt`, RSA 2048, 825 ngày, CN `ioc-gateway`, SAN `localhost`, `127.0.0.1` + các tham số; dòng 19-28).
- Mật khẩu: đọc `GATEWAY_UI_PASSWORD` trong `.env`; chưa có thì `openssl rand -hex 12` rồi **ghi thêm vào `.env`** (dòng 31-36); tạo `htpasswd` user `ioc` (băm `apr1`), `enable-https.conf` (`include /etc/nginx/https-server.conf;`).
- Áp dụng: `docker compose --profile lakehouse up -d --no-deps gateway` (hoặc `nginx -s reload`). Máy đơn vị tin cổng bằng `ca.crt`. Idempotent (trừ việc đổi chứng chỉ máy chủ).
- Hiện đã có đủ file (tạo 11/12).

### D5.2 `generate-trino-secrets.py [--force]`

- Nạp `.env` trước (`set -a; . ./.env; set +a`). Cần thư viện `bcrypt` và `openssl`.
- `make_cert`: nếu `trino.pem` có rồi thì **giữ nguyên** (trừ `--force`); ngược lại tạo chứng chỉ tự ký RSA 2048, 825 ngày, CN `trino`, SAN `trino, localhost, 127.0.0.1`; `trino.pem` = khóa + chứng chỉ (0600), `trino-cert.pem` = chỉ chứng chỉ cho client (0644) (dòng 20-34).
- `make_password_db`: `password.db` cho 3 user `admin`, `dbt`, `bi` với mật khẩu từ `TRINO_ADMIN_PASSWORD`, `TRINO_DBT_PASSWORD`, `TRINO_BI_PASSWORD`; băm bcrypt cost 10, đổi tiền tố `$2b$` -> `$2y$` (Trino yêu cầu); thiếu biến thì `sys.exit` (dòng 37-48).
- Hệ quả: đổi `--force` làm đổi chứng chỉ, mọi client (dbt trong Airflow, Superset, OM ingest, `om-push-sample-data`) dùng file `trino-cert.pem` mount nên cần khởi động lại để nhận; đổi mật khẩu trong `.env` mà không chạy lại script thì `password.db` vẫn là mật khẩu cũ.

## D6. `mo-cac-trang-edge.sh` / `.ps1`

Mục đích: dựng đủ stack rồi mở các trang quản lý trên Edge của Windows và tự điền mật khẩu từ `.env`. Chạy từ WSL: `bash scripts/tools/mo-cac-trang-edge.sh [--no-up]`.

`.sh` (`T/mo-cac-trang-edge.sh`):
1. (dòng 8-9) Trừ khi `--no-up`: `docker compose --profile lakehouse --profile orchestration --profile bi --profile cdc --profile iot --profile governance --profile backup up -d --no-recreate` (lọc dòng "Running/Healthy/Waiting"). `--no-recreate` để không tạo lại container đang chạy.
2. (dòng 10-12) Nếu chưa có tiến trình `python3 -m web.server` thì chạy Crawler UI (`src/analytics_crawler`, cổng 8765) bằng `setsid nohup`, log `/tmp/crawler-ui.log`.
3. (dòng 15-18) Chờ tối đa 240 s mỗi URL: Superset `/health`, Airflow `/api/v2/monitor/health`, OM `:8585`, Trino `/v1/info`, Crawler `:8765` (HTTP 401 cũng coi là sẵn sàng); không sẵn sàng thì chỉ in "chưa sẵn sàng".
4. (dòng 21-38) Nạp `.env`; tính `IOC_SPKI` = băm SPKI của chứng chỉ Trino (để Edge chỉ tin đúng chứng chỉ tự ký đó); dựng `IOC_LOGINS` (JSON) với 8 trang: Superset (`admin`, sau đó vào `/dashboard/list/`), Airflow, OpenMetadata (`admin@open-metadata.org`, `OM_ADMIN_PASSWORD` hoặc `admin`), Trino UI (`admin`), SeaweedFS UI (`admin`, `S3_UI_ADMIN_PASSWORD`), Trang tình trạng (không đăng nhập), Crawler (không), IoT viewer (không).
5. (dòng 39-40) `WSLENV=IOC_LOGINS:IOC_SPKI` chuyển biến sang Windows; chạy `powershell.exe` đọc `.ps1` từ stdin (timeout 280 s).

`.ps1` (`T/mo-cac-trang-edge.ps1`): mở Edge **hồ sơ riêng** `%LOCALAPPDATA%\ioc-edge` với `--remote-debugging-port=9333` và `--ignore-certificate-errors-spki-list=<IOC_SPKI>` (dòng 12); mỗi trang: tìm hoặc mở tab (`/json/new`), chờ ô mật khẩu, điền bằng JS qua WebSocket CDP `Runtime.evaluate` (bơm giá trị qua `HTMLInputElement.value` setter + sự kiện `input/change`), bấm nút submit, đợi ô mật khẩu biến mất, rồi nếu có `after` thì chuyển trang. In kết quả từng trang (`da dang nhap`, `CHUA dang nhap`, `LOI ...`).

Lưu ý bảo mật: cổng điều khiển `127.0.0.1:9333` trên Windows mở khi cửa sổ Edge còn chạy (đóng sau khi dùng); mật khẩu đi qua biến môi trường tiến trình Windows, không in, không ghi file (theo comment đầu file). Trang tình trạng mở bằng HTTP `:8090` nên không đòi mật khẩu.

Lỗi thường gặp: Edge chưa cài ở đường dẫn cố định `C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe`; một trang có form đăng nhập khác (ví dụ OM đổi giao diện) làm bước điền "khong-du-o-nhap".

## D7. `docs/guides/trien-khai-sang-may-khac.md`: đối chiếu với mã

Doc lập 03/12, ghi rõ "chưa lần nào triển khai thử trên máy sạch". Đối chiếu:

| Doc nói | Thực tế (mã/đo 21/12) |
|---|---|
| Mục 2 dòng 5: DB nguồn mở mọi giao diện, mật khẩu mặc định | Compose bind `127.0.0.1:5433` (`docker-compose.yml:12`); mật khẩu mặc định `postgres` vẫn là mặc định khi `.env` không đặt |
| Mục 2 dòng 1: volume `station-pipeline_pgdata` external | Đúng (`docker-compose.yml:586-588`) |
| Mục 2 dòng 3: init Postgres chỉ chạy khi volume trống; role/DB `openmetadata` làm tay | Đúng (`init-dwh.sh` không tạo `openmetadata`) |
| Mục 1: crontab đồng bộ OM phải đặt lại tay | Đúng; nội dung cron nằm ở 06a mục B1 |
| Mục 4 bước 3, 6, 7 (profile `lakehouse -> orchestration -> bi -> cdc -> iot -> governance`) | Đúng với tên profile trong compose |
| Mục 4 bước 2: chép riêng `backups/ioc-uat-20261126/` vì compose mount | Đúng (`docker-compose.yml:15`); thiếu thư mục thì container `ioc-laocai-pg18` vẫn khởi động nhưng thư mục `/backups` rỗng (chưa kiểm chứng) |
| Mục 4 bước 12: `bash scripts/demo/demo.sh check`, DAG `demo_e2e` | Các file có trong `scripts/demo/`, `demo_e2e` có trong Airflow |
| Mục 5: sao lưu cách B | Script chỉ lo 4 DB metadata + S3; còn phải tự `pg_dump` TimescaleDB, chép `data/` (như doc nói), và DB nguồn |
| Cron OM `0 6 * * *` (dòng 147 của doc) | Máy hiện chạy `0 6 * * 1-6` (`--no-profiler`) + `0 6 * * 0` (đủ profiler); doc triển khai ghi 1 dòng hằng ngày không profiler |

Chưa kiểm chứng các bước trên máy sạch (không thể làm trong phạm vi chỉ đọc).

## D8. Điểm cần lưu ý và rủi ro (phần BI, sao lưu, triển khai)

1. **Sao lưu chưa tự động và đã cũ 18 ngày** (lần cuối 03/12), chỉ cùng một máy, không có DB nguồn/IoT/`data/`/`.env`/secrets trong bản sao; doc tổng quan nói "DB nguồn, catalog, cấu hình" là không đúng với mã.
2. `pg_restore` trong khôi phục thử bị `2>/dev/null || true` và chỉ đếm dòng bảng `public`; "KHỚP" không chứng minh schema/constraint/extension đúng. Dump `openmetadata` khôi phục vào DB trống không chứng minh OM chạy được.
3. Bản sao S3 chỉ **thêm** không xóa: sau khi `iceberg_maintenance` xóa snapshot/file mồ côi ở nguồn, `backups/lakehouse/s3/` vẫn giữ file cũ nên phình dần (3,9 GB đã gần bằng volume ~2,7 GB gốc) và có thể chứa file mồ côi.
4. Provision Superset **xóa rồi tạo lại** nên đổi id dashboard; `data-products.yaml` gắn cứng id. Dashboard 8 ngoài bản đồ nghiệp vụ OM.
5. Đặc tả dashboard nằm trong `legacy/metabase/`: thư mục "legacy" là phụ thuộc sống.
6. `restore_docker_db.sh` đặt mật khẩu mặc định `postgres` cho 4 role; `--clean --create` xóa dữ liệu cũ.
7. `decommission-legacy-dwh.sh --execute` không đảo ngược, bước 3 gọi Metabase đã gỡ.
8. Tổng `mem_limit` (~12,2 GB) vượt RAM vật lý (~9,9 GB); không có `healthcheck` cho Airflow, OM, Trino.
9. `mo-cac-trang-edge.sh` mở cổng gỡ lỗi Edge và gom mật khẩu vào một biến môi trường; chỉ dùng trên máy dev.
10. `generate-trino-secrets.py --force` đổi chứng chỉ Trino làm mọi client cần khởi động lại.

## D9. Chưa xác minh

- Kết quả `verify-superset.py` và số chart có dữ liệu thật hiện nay (cần mật khẩu admin/viewer Superset); chỉ xác minh cấu trúc (8 dashboard, 70 chart, vai trò `IOC Viewer` tồn tại).
- Các quyền Superset thực tế của `IOC Viewer` (số quyền, có bị trùng tên `can_*` ở Superset 6.1.0 hay không).
- Khôi phục đầy đủ từ `backups/lakehouse/` (chưa diễn tập); `backups/ioc-uat-20261126/` có còn nguyên và khớp `SHA256SUMS` hay không (không chạy `sha256sum -c` trong lượt này).
- Việc `decommission-legacy-dwh.sh` đã chạy `--execute` hay chưa (chỉ suy từ hiện trạng compose/rules).
- Hành vi khi thư mục `backups/ioc-uat-20261126` không tồn tại ở máy mới (bind mount tạo thư mục rỗng hay lỗi).
- Mem thực tế từng container so với `mem_limit` (chỉ có `ioc-airflow` 1.198/1.536 MB trong `may-chu.json` cũ).
