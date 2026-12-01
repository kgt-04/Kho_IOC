# Kiến trúc hệ thống — IOC Lào Cai UAT Data Platform

## 0. Kiến trúc HIỆN HÀNH: lakehouse (từ 01/12/2026)

> Quyết định: [ADR-001](../adr/adr-001-lakehouse-target-architecture.md) · Kế hoạch & báo cáo từng pha:
> [plans/261201-1002-lakehouse-target-architecture](../../plans/261201-1002-lakehouse-target-architecture/plan.md) ·
> Sơ đồ đích: [target-architecture.png](../../plans/261201-1002-lakehouse-target-architecture/visuals/target-architecture.png) ·
> Quy ước: [naming-conventions-lakehouse.md](../guides/naming-conventions-lakehouse.md).
> Các mục 1–7 bên dưới mô tả **DWH Postgres cũ** — đang chạy song song làm mốc, sẽ gỡ khi được duyệt (pha 08).

```
Nguồn ── gateway nginx (giả lập WSO2, MỌI nguồn đi qua, có nhật ký)
  ├─ DB IOC (ioc_laocai) ─ Trino connector postgresql (dwh_reader, chỉ đọc theo cột) ─┐
  └─ File CSV/XLSX ─ loader (hợp đồng cột) ─ landing S3 bất biến (sha256) ─────────────┤
                                                                                      ▼
SeaweedFS (S3) + Iceberg (catalog JDBC trong dwh-postgres)  ──  dbt-trino chạy trên Trino
   raw (104 bảng + ext_*) → silver (canonical, contract) → dwh (dim/fct) → dq → mart_* (16 bảng)
   governance: gov.recon_result (đối chiếu số dòng + chữ ký + 50 mẫu mỗi bảng), gov.run_log, gov.ingest_log, sổ PII
                                                                                      ▼
Trino (HTTPS, phân quyền file: bi chỉ đọc mart_*) ──► Apache Superset (7 dashboard, 59 chart) · trang HTML IoT :8800
Airflow (Cosmos): lịch 02:00 toàn pipeline (mỗi model dbt = 1 task, test sau từng model), DAG ingest theo inbox, bảo trì Iceberg 03:30, cảnh báo webhook, DAG `iot_alerts` (cảnh báo IoT 5 phút, thay Grafana); OpenLineage → Marquez (lineage)
```

| Thành phần | Container | Cổng (127.0.0.1) | Profile |
|---|---|---|---|
| Gateway (giả lập WSO2) | ioc-gateway | – | lakehouse |
| SeaweedFS S3 | ioc-seaweedfs | 8333 | lakehouse |
| Trino 483 | ioc-trino | 8443 (HTTPS) | lakehouse |
| dbt-trino, loader | (chạy theo lệnh) | – | tools + lakehouse |
| Airflow 3.4 (Cosmos, OpenLineage) | ioc-airflow | 8085 | orchestration |
| Marquez (lineage) + web | ioc-marquez, ioc-marquez-web | 5000, 3010 | lineage |
| Apache Superset 6.1 (BI) | ioc-superset | 8088 | bi |
| Trang HTML IoT (viewer FastAPI + Leaflet + Chart.js) | ioc-iot-viewer | 8800 | iot |
| Storage S3 (SeaweedFS admin) — duyệt bucket landing/lakehouse/backup, file Parquet Iceberg, dung lượng | ioc-seaweedfs-admin | 12535 | lakehouse |

Bật toàn bộ: `set -a; . ./.env; set +a; docker compose --profile lakehouse --profile orchestration --profile bi up -d`

---

> (Phần cũ) Trạng thái ngày 01/12/2026 trước khi chuyển lakehouse (nhắc tới Metabase/DBeaver là bản cũ; nay BI = Superset, xem ADR-003). Chi tiết vận hành: [dwh-pipeline-guide.md](../archive/dwh-pipeline-guide.md),
> nguồn ngoài: [external-sources-guide.md](../guides/external-sources-guide.md), schema nguồn: [schema-public-chi-tiet.md](../reference/schema-public-chi-tiet.md)
> và [schema-cac-nhom-chi-tiet.md](../reference/schema-cac-nhom-chi-tiet.md).

> **Sơ đồ dạng ảnh** (xuất bằng Graphviz, nguồn `.dot` để sửa rồi render lại):
> - Kiến trúc tổng thể: [`diagrams/kien-truc-tong-the.png`](diagrams/kien-truc-tong-the.png) · [`.svg`](diagrams/kien-truc-tong-the.svg)
> - Luồng dữ liệu theo tầng: [`diagrams/luong-du-lieu-theo-tang.png`](diagrams/luong-du-lieu-theo-tang.png) · [`.svg`](diagrams/luong-du-lieu-theo-tang.svg)
> - Render lại: `cd docs/architecture/diagrams && dot -Tsvg <tên>.dot -o <tên>.svg && dot -Tpng -Gdpi=130 <tên>.dot -o <tên>.png`

## 1. Tổng quan (logical)

```mermaid
flowchart LR
  subgraph SRC["Nguồn dữ liệu"]
    APP["Ứng dụng IOC (web)\ncán bộ nhập · trình · duyệt"]
    PG["ioc_laocai\nPostgreSQL 18 · 18 schema · 908 bảng\n(bản restore UAT, container ioc-laocai-pg18 :5433)"]
    FILES["Nguồn ngoài\nCSV / XLSX\n(data/inbox, data/samples/demo)"]
    DB2["DB khác\n(Postgres: fdw · khác: qua file)"]
  end

  subgraph ING["Ingest (chỉ đọc, có hợp đồng)"]
    FDW["postgres_fdw\nrole dwh_reader\nquyền theo bảng/cột"]
    LDR["loader (Python)\nkiểm tra hợp đồng cột\ndata/contracts/*.yml"]
  end

  subgraph DWH["Data Warehouse — ioc-dwh-pg · Postgres 18 · DB ioc_dwh :5434"]
    direction TB
    RAW["RAW · 108 bảng\nbản sao 1:1, bỏ cột nhạy cảm\n+ raw.ext_* (schema-on-read)"]
    SIL["SILVER · 20 bảng\nstg_* hợp nhất 6 kho\n4 model CANONICAL có dbt contract\n+ adapter ext_*"]
    GOLD["GOLD · 19 bảng\ndim_* · fct_* · dq_*"]
    RAW --> SIL --> GOLD
  end

  DBT["dbt-runner\ndbt-core 1.10 + dbt-postgres\nbuild · test · macro"]
  MB["Metabase :3000\n6 dashboard · 54 card\nrole bi_reader (chỉ gold)"]
  DBV["DBeaver / SQL client\nbi_reader :5434"]

  APP --> PG
  PG --> FDW --> RAW
  FILES --> LDR --> RAW
  DB2 -. "mở rộng" .-> FDW
  DBT -- "transform" --> DWH
  GOLD --> MB
  GOLD --> DBV
```

## 2. Triển khai (Docker Compose, một máy WSL2)

```mermaid
flowchart TB
  subgraph HOST["WSL2 · 10 GB RAM · 4 CPU"]
    subgraph NET["docker network: uat_cmc_default"]
      A["ioc-laocai-pg18\npostgres:18\n0.0.0.0:5433\nvolume ioc_laocai_pg18_data"]
      B["ioc-dwh-pg\npostgres:18 · mem 1 GB\n127.0.0.1:5434\nvolume ioc_dwh_pg_data\nDB: ioc_dwh + metabase"]
      C["ioc-metabase\nmetabase:v0.58.37 · mem 1.5 GB\n127.0.0.1:3000"]
      D["dbt (profile tools)\nmem 768 MB · chạy theo yêu cầu"]
      E["loader (profile tools)\nmem 256 MB · chạy theo yêu cầu"]
    end
  end
  B -- "postgres_fdw (chỉ đọc)" --> A
  D -- "dbt build" --> B
  E -- "ghi raw.ext_*" --> B
  C -- "metadata: DB metabase\ndữ liệu: schema gold" --> B
```

| Container | Image | Cổng | Vai trò | Ghi chú |
|---|---|---|---|---|
| `ioc-laocai-pg18` | postgres:18 | 5433 (mọi interface) | Nguồn | Không sửa; chỉ thêm role `dwh_reader` |
| `ioc-dwh-pg` | postgres:18 | 127.0.0.1:5434 | Warehouse | raw/silver/gold, `src_*` (foreign), DB `metabase` |
| `ioc-metabase` | metabase/metabase:v0.58.37 | 127.0.0.1:3000 | BI | Locale `en` |
| `dbt` | ioc-dbt:local | – | Transform | Profile `tools`, `docker compose run --rm dbt …` |
| `loader` | ioc-loader:local | – | Nạp file ngoài | Profile `tools` |

## 3. Luồng dữ liệu theo tầng

```mermaid
flowchart LR
  subgraph S1["Nguồn nội bộ IOC"]
    P1["public.report_*\n(kho stc)"]
    P2["5 schema engine\nphuonglaocai · xatranyen\nkhcnbc · snnmt · syt"]
    P3["7 schema ioc_*_bieu\nbiểu phẳng đã duyệt\n~600 bảng"]
    P4["tinh_uy · skhcn\nioc_dean_xhcn · ioc_dieu_hanh\ntsc_* tài sản công"]
  end
  subgraph S2["Nguồn ngoài"]
    X1["forms.csv · sheets.csv\nvalues.xlsx (demo)"]
  end

  subgraph RAW["raw"]
    R1["raw_<schema>__<bảng>\n102 bảng"]
    R2["raw_bieu_so_lieu__<kho>\nunpivot → dạng dài\n+ ma_dong"]
    R3["raw.ext_demo__*\n+ ext_load_log"]
  end
  subgraph SIL["silver"]
    C1["CANONICAL (contract enforced)\nstg_report_form · stg_report_sheet\nstg_bieu_danh_muc · stg_bieu_so_lieu"]
    C2["stg_nguoi_dung · stg_org_unit\nstg_audit_record · stg_tinh_uy_chi_tieu\nstg_skhcn_so_lieu · stg_tai_san_cong …"]
    C3["ext_demo__* adapter"]
  end
  subgraph GOLD["gold"]
    G1["dim_bieu · dim_don_vi\ndim_nguoi_dung · dim_ky"]
    G2["fct_trang_thai_bieu\nfct_so_lieu_da_duyet\nfct_chi_tieu_tinh_uy / skhcn\nfct_nhiem_vu · fct_phan_anh\nfct_tien_do_de_an_xhcn\nfct_tai_san_cong\nfct_hoat_dong_nguoi_dung"]
    G3["dq_acl_mo_coi · dq_han_nop_mo_coi\ndq_sheet_* · dq_so_lieu_phang_trung_o\ndq_ket_qua_tong_hop"]
  end

  P1 & P2 & P4 --> R1
  P3 --> R2
  X1 -- "loader + hợp đồng" --> R3
  R1 --> C1 & C2
  R2 --> C1
  R3 --> C3 --> C1
  C1 & C2 --> G1 & G2 & G3
```

## 4. Bảo mật theo lớp

```mermaid
flowchart LR
  A["Nguồn ioc_laocai"] -- "L1: dwh_reader chỉ SELECT\ncấp quyền cột, chặn PasswordHash,\nCCCD, token, snapshot, asxh_*" --> B["foreign tables src_*"]
  B -- "L2: select_except ở raw\nloại cột nhạy cảm" --> C["raw"]
  C -- "L3: test dbt\nassert-raw-khong-chua-cot-nhay-cam" --> D["silver / gold"]
  D -- "L4: bi_reader chỉ gold\nraw/silver bị REVOKE" --> E["Metabase · DBeaver"]
```

| Thành phần | Tài khoản | Quyền |
|---|---|---|
| Nguồn | `dwh_reader` | SELECT theo bảng/cột, `default_transaction_read_only` |
| DWH | `dwh` | Chủ DB, dbt và loader dùng |
| DWH | `bi_reader` | Chỉ SELECT schema `gold` |
| DWH | `metabase` | Chỉ DB metadata `metabase` |
| Mật khẩu | `.env` | Gitignore; sinh bằng `openssl rand -hex 16` |

## 5. Các điểm chặn chất lượng (quality gates)

| Tầng | Cơ chế | Hành vi khi lỗi |
|---|---|---|
| Nguồn ngoài → raw | Hợp đồng file (`data/contracts/*.yml`) | Từ chối cả file, giữ raw cũ, ghi `ext_load_log` |
| raw → silver | Adapter chọn cột theo tên; `contract: enforced` trên 4 model canonical | Build thất bại ở model đó |
| silver → gold | Test `unique`, `not_null`, `relationships`, `accepted_values` | Test fail, model phụ thuộc bị bỏ qua |
| Giám sát | Mart `dq_*` + dashboard "Chất lượng dữ liệu" | Hiển thị số dòng lỗi theo kiểm tra |

## 6. Vận hành & thành phần chưa có

| Đã có | Chưa có |
|---|---|
| Chạy tay: `dbt build`, `loader`, `provision-metabase.py` | (đã có Airflow từ 01/12/2026; còn thiếu: HA, auth thật thay SimpleAuthManager) |
| Full refresh raw (~3 phút) | Incremental, CDC |
| Test DQ trong dbt, dashboard DQ | `dbt source freshness`, cảnh báo Slack/email |
| 1 máy, 1 môi trường | Backup DWH, CI/CD, môi trường staging/prod tách biệt |
| Nguồn ngoài dạng file (đã kiểm thử 17 kịch bản) | DB ngoài không phải Postgres (chưa thử) |

## 7. Cấu trúc thư mục liên quan

```
UAT_cmc/
├── docker-compose.yml          # 5 service: postgres, dwh-postgres, dbt, loader, metabase
├── .env                        # mật khẩu (gitignore)
├── backups/ioc-uat-20261126/   # dump nguồn
├── data/                       # contracts/ · samples/demo/ · inbox/ (nguồn ngoài thật)
├── scripts/dwh/                # init-dwh.sh · create-source-reader.sql · generate-dbt-raw-layer.py
│                               # provision-metabase.py · metabase_dashboards.py · test-external-source.sh
├── legacy/dbt_postgres/                    # models/{raw,silver,gold} · macros/ · tests/
├── src/data_loader/            # load_files.py · contract_validation.py
└── docs/                       # tài liệu
```
