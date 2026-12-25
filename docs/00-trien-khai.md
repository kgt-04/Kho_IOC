# 00. Triển khai và đổi dữ liệu nguồn

## Dựng stack trên máy mới (Windows + Docker Desktop/WSL2)

```powershell
git clone https://github.com/kgt-04/Kho_IOC; cd Kho_IOC
powershell -ExecutionPolicy Bypass -File scripts\setup\bootstrap-windows.ps1
```

Script: ép LF cho file `.sh/.py/.sql/.yml` (`.gitattributes`), tạo `.env` với mật khẩu ngẫu nhiên, sinh secret Trino và gateway trong container, cấp `.wslconfig` (`memory=11GB`, `swap=4GB`) nếu chưa có, rồi bật các profile `lakehouse`, `orchestration`, `bi`, `cdc`. Sau khi sửa `.wslconfig` phải `wsl --shutdown`.

Profile khác: `governance` (OpenMetadata + Elasticsearch), `iot`, `share` (cổng chia sẻ file), `backup`.
OpenMetadata bản OpenSearch: `docker-compose.om.yml` (trùng tên container `ioc-openmetadata` với profile `governance`, không chạy cùng lúc), khởi tạo DB: `scripts/setup/om-init-db.sh`.

Yêu cầu: Docker Desktop cấp ≥ 10,5 GB RAM. Máy 16 GB chỉ còn ~1 GB cho Windows khi chạy đủ stack.

## Không nằm trong git, phải mang theo

| Thứ | Ghi chú |
|---|---|
| File dump `ioc_laocai-*.dump` | lấy từ SFTP (`ls`/`get`, tài khoản chỉ đọc) |
| `IOT_PARTNER_KEY`, `CAM_*` trong `.env` | thiếu thì `mart_moi_truong` và camera không có dữ liệu |
| Token analytics | mục 4, dán tay hằng ngày |

## Nạp dump lần đầu

1. Tạo 2 role NOLOGIN `tinh_uy_doc_stc`, `tinh_uy_chuyen` trước `pg_restore` (nếu không có ~360 lỗi).
2. `pg_restore --no-owner -j4` vào DB của `ioc-laocai-pg18`.
3. Chạy `scripts/ops/post_restore_sanitize.sql`.
4. Sửa `infinity` ở `ioc_dieu_hanh.nhiem_vu.han_hoan_thanh` → `9999-12-31` (Iceberg không nhận).
5. Tạo user chỉ đọc: `infra/postgres/create-source-reader.sql -v pw=<DWH_SRC_READER_PASSWORD>`; cấp quyền schema mở rộng: `infra/postgres/grant-extra-schemas.sql`.
6. Tạo bucket S3 `lakehouse`, chạy `dbt run-operation gov_setup` (thiếu bước này mọi DAG raw lỗi). `gov_setup` và dbt tự tạo schema `gov`, `dq`, `mart_*`, `audit_*` đúng tầng S3 (macro `schema-location.sql`); xem [08](08-van-hanh.md) mục "Bố cục S3".
7. Bật CDC: `scripts/tools/setup-cdc-ioc-laocai.sh` (cần `wal_level=logical`).
8. `scripts/bi/provision-superset.py`; nạp mẫu demo bằng `load_files.py --source demo`.

## Đổi sang dump mới (đã chạy thật với bản 22/12)

1. SFTP `get` bản mới nhất. `pg_restore` vào DB tạm `ioc_laocai_dNN`.
2. So cột và số dòng giữa DB tạm và DB đang chạy (`information_schema.columns`, `pg_stat_user_tables`). Chỉ có cột/bảng thêm thì an toàn; cột xóa hoặc đổi kiểu thì dừng và xem lại model.
3. `setup-cdc-ioc-laocai.sh off` (xóa connector và slot).
4. Đổi tên: `ioc_laocai` → `ioc_laocai_dOLD`, DB tạm → `ioc_laocai` (đặt `allow_connections false` và ngắt phiên trước khi đổi tên).
5. Lặp bước 3–5 mục trên (sanitize, `infinity`, quyền).
6. Bật lại CDC; connector source sẽ `FAILED` vì offset cũ: `PUT /connectors/cdc-ioc-source/stop`, `DELETE .../offsets`, `PUT .../resume`.
7. **Dọn bảng trạng thái CDC:** snapshot mới không phát sự kiện xóa cho dòng đã mất ở dump mới, nên `cdc_state_*` còn dòng thừa và `cdc_recon_all` báo FAIL. Xóa dòng thừa:
   `delete from iceberg.raw.cdc_state_ioc_public__<bảng> where id not in (select id from src_ioc.public.<bảng>)` (Trino không nhận bí danh trong DELETE), rồi chạy lại `dbt run-operation cdc_recon_all` → 4/4 `RECON OK`.
8. Mở độ phủ cho schema/bảng mới (mục dưới), rồi kích hoạt DAG `ingest_raw_*`.
9. Đạt thì xóa DB cũ và file dump cũ.

## Mở rộng độ phủ nguồn

Chạy lại mỗi khi có dump mới:

```
python3 scripts/tools/discover-extra-raw.py          # quét nguồn (chỉ đọc) -> lakehouse-extra-raw.json + grant-extra-schemas.sql
docker exec -i ioc-laocai-pg18 psql -U postgres -d ioc_laocai -v ON_ERROR_STOP=1 -f - < infra/postgres/grant-extra-schemas.sql
python3 scripts/tools/generate-dbt-lakehouse-raw.py  # sinh models/raw/generated/*.sql + _sources.yml
dbt parse; docker exec -i ioc-airflow python - < scripts/tools/check-dag-coverage.py
```

`discover-extra-raw.py` **không lấy**:
- bảng sao lưu (`_bk_*`, `bak_*`, tmp), bảng ASP.NET và tài khoản, phiên đăng nhập/token;
- tệp đính kèm (`*_tep`, `minh_chung`, `platform_file`), nhật ký (`*_log`, `*nhat_ky`), cấu hình hệ thống/nguồn dữ liệu, `asxh_*` (an sinh xã hội, dữ liệu cá nhân công dân);
- cột cá nhân/bí mật/nhị phân theo tên (CCCD, điện thoại, email, họ tên, mật khẩu, token, địa chỉ nhà, ...).

Lý do từng bảng bỏ nằm ở khóa `bo_qua` của `scripts/tools/lakehouse-extra-raw.json`. Hiện: 48 schema mở rộng, 478 bảng, 136 bảng bị loại cột, 14 kho biểu phẳng, 182 bảng bỏ qua.
