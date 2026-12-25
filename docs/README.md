# Nền tảng dữ liệu IOC Lào Cai (UAT)

Lakehouse: Postgres nguồn → Trino → dbt → Iceberg (SeaweedFS S3) → Superset. Điều phối Airflow, quản trị OpenMetadata.
Nguồn chỉ đọc. UAT không ghi hay đồng bộ sang Production.

## Các luồng

| # | Luồng | Lịch | Đích | Tài liệu |
|---|---|---|---|---|
| 1 | Batch DB nguồn → raw | 02:00 | `iceberg.raw` | [01-batch-raw](01-batch-raw.md) |
| 2 | raw → silver → dwh → mart | tự chạy sau luồng 1 | `silver`, `dwh`, `mart_*` | [02-silver-dwh-mart](02-silver-dwh-mart.md) |
| 3 | CDC 4 bảng báo cáo | liên tục, làm mới 15 phút | `raw.cdc_*` → mart | [03-cdc](03-cdc.md) |
| 4 | Đồng bộ analytics + zip giao đối tác | 09:30, 17:30 | `raw.ext_sync__*`, `mart_dia_ban`, file zip | [04-dong-bo-analytics](04-dong-bo-analytics.md) |
| 5 | Crawl toàn bộ analytics | chạy tay | `crawl_silver` | [05-crawl-analytics](05-crawl-analytics.md) |
| 6 | File sở ngành, IoT, camera | sensor / 30 giây | `raw.ext_*`, TimescaleDB | [06-file-iot-camera](06-file-iot-camera.md) |
| 7 | Giám sát, OpenMetadata, Superset | 5 phút / chạy tay | trang tình trạng, OM, dashboard | [07-giam-sat-om-superset](07-giam-sat-om-superset.md) |
| 8 | Chất lượng dữ liệu: trùng, thiếu, lệch mã; báo lại đơn vị cung cấp | mỗi lần nạp file; DB: sau luồng 2 | gov.dq_violation, mart_chat_luong_du_lieu, data/outbox/bao-loi | [12-nguon-moi-va-chat-luong-file](12-nguon-moi-va-chat-luong-file.md), [11-kiem-tra-chat-luong-db](11-kiem-tra-chat-luong-db.md) |
| 9 | Từ điển dữ liệu (tự sinh từ dbt) | chạy tay khi đổi model | docs/tu-dien-du-lieu/ | [10-tu-dien-du-lieu](10-tu-dien-du-lieu.md) |

Việc cần làm một lần hoặc khi đổi dữ liệu: [00-trien-khai](00-trien-khai.md). Vận hành hằng ngày, sự cố, tài khoản: [08-van-hanh](08-van-hanh.md). Chia sẻ dữ liệu ra ngoài: [09-chia-se-du-lieu](09-chia-se-du-lieu.md).

## Sơ đồ

```
DB nguồn ioc_laocai ──① batch 02:00──▶ raw ──▶ silver ──▶ dwh ──▶ dq ──▶ mart_* ──▶ Superset
        │                               ▲
        └──② CDC (Debezium→Redpanda)────┘ (4 bảng report_*)
analytics.laocai.gov.vn ──④ đồng bộ 09:30/17:30──▶ raw.ext_sync__* ──▶ silver ──▶ mart_dia_ban ──▶ zip giao đối tác
analytics.laocai.gov.vn ──⑤ crawl tay──▶ raw ──▶ crawl_silver (kiểm thử độ phủ)
File sở ngành ──⑥ inbox──▶ raw.ext_<nguồn>      API trạm quan trắc ──⑥ poller──▶ TimescaleDB + raw
```

Sơ đồ ảnh: `architecture/diagrams/kien-truc-tong-quat.*` (có thể cũ). DDL nguồn: `reference/*.sql`.

## Quy ước

- Tên model raw: `raw_<schema>__<bảng>`; schema có gạch ngang (`kho-ioc`) dùng `kho_ioc` cho model và DAG, tên thật giữ trong `source`.
- Mọi bí mật nằm trong `.env`, `infra/*/secrets/` (không commit). Danh sách tài khoản: `data/tai-khoan/TAI-KHOAN-DANG-NHAP-UAT.docx` (không commit).
- Cổng: Superset 8088, Airflow 8085, Trino 8443 (https), OpenMetadata 8585, S3 admin 12535, gateway 8090 (http) / 8490 (https), cổng chia sẻ file 8100, Postgres nguồn 5433, Postgres DWH 5434.
