# Luồng lakehouse hằng ngày: từ DB nghiệp vụ đến mart

> Cập nhật **03/12/2026** sau khi tách DAG `lakehouse_daily` (đã bỏ). Mã: `src/airflow/dags/lakehouse_*.py`, `ioc_lakehouse_common.py`, `src/dbt_lakehouse/`.
> Đọc kèm: [kiến trúc](../architecture/system-architecture.md) · [hạ tầng](../architecture/ha-tang-hien-tai.md) · chi tiết từng model: [raw, silver](data-flow/05-xu-ly-du-lieu-raw-den-mart.md), [dwh, dq, mart](data-flow/05b-xu-ly-du-lieu-dwh-dq-mart.md).

## 1. Tóm tắt

| Mục | Giá trị |
|---|---|
| Việc | Pipeline dbt raw → silver → dwh → dq → mart, chia thành 20 DAG nối bằng Airflow Asset |
| Lịch | Chỉ `ingest_raw_*` có lịch `0 2 * * *` giờ VN (biến `LAKEHOUSE_CRON`); `core_silver_dwh` và `mart_*` tự chạy khi DAG trước phát Asset |
| Task | 212 trên 20 DAG; 164 model/seed và 146 test, mỗi cái thuộc đúng một DAG (`check-dag-coverage.py`) |
| Đồng thời | Pool `dbt_heavy` 2 slot (gồm cả `kiem_tra_nguon`); mỗi DAG tối đa 1 run |
| Thử lại | 2 lần, cách 30 giây; hết lượt thì ghi log `PIPELINE LỖI` và POST `ALERT_WEBHOOK_URL` (nếu đặt) |
| Nơi tính toán | dbt (trong `ioc-airflow`) sinh SQL; **Trino** thực thi; kết quả là bảng Iceberg trên SeaweedFS |

## 2. Luồng

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  SRC["DB nghiệp vụ IOC<br/>catalog Trino src_ioc (chỉ đọc)"] --> RAW["12 DAG ingest_raw_*<br/>02:00"]
  RAW -->|"Asset lakehouse/raw/*<br/>(đủ cả 12)"| CORE["core_silver_dwh"]
  EXT["raw.ext_* · IoT (luồng riêng)"] --> CORE
  CORE -->|"Asset lakehouse/core_silver_dwh"| MART["7 DAG mart_*"]
  MART -->|"publish_marts"| BI["Superset (mart_*)"]
  RAW -.-> GOV["gov: recon_result · run_log"]
  MART -.->|"om-ingest.sh, om-assign-domains.py (chạy tay)"| OM["OpenMetadata"]
```

Đường nét đứt tới OpenMetadata **chưa tự động**.

| DAG | Nội dung (số model/seed) |
|---|---|
| `ingest_raw_public` (30) | schema `public` (Sở Tài chính + hệ thống dùng chung) |
| `ingest_raw_{khcnbc,phuonglaocai,snnmt,syt,xatranyen}` (6 mỗi DAG) | engine báo cáo từng đơn vị |
| `ingest_raw_{tinh_uy (13), skhcn (5), ioc_dieu_hanh (3), ioc_dean_xhcn (7), ioc_stc_bieu (7)}` | schema chuyên đề |
| `ingest_raw_bieu_phang` (9) | unpivot biểu phẳng 7 kho + `bieu__cot`, `bieu__danh_muc` |
| `core_silver_dwh` (36) | seed `pii_register`, silver, adapter `ext_*`, dim, fact |
| `mart_chat_luong_du_lieu` (11) | 6 model `dq_*` + 5 mart |
| `mart_{chi_tieu (2), dieu_hanh (3), hoat_dong (2), moi_truong (2), tai_san_cong (1), tien_do_bieu (3)}` | mart theo lĩnh vực |

Thêm schema nguồn mới trong `models/raw/generated/` hoặc thư mục `models/mart/<lĩnh vực>` mới thì DAG tương ứng tự sinh (mart mới cần thêm tên Domain trong `om-assign-domains.py`). Model CDC (tag `cdc`, tắt mặc định) không thuộc các DAG này.

## 3. Từng chặng

| DAG / bước | Xử lý | Kiểm soát | Khi lỗi |
|---|---|---|---|
| raw: `kiem_tra_nguon` | Mọi bảng nguồn của nhóm phải thấy được; số dòng bảng chính không tụt quá 20% (`SOURCE_MAX_DROP_PCT`) so với `gov.recon_result` mới nhất; biểu phẳng so danh mục `_bieu`/`_cot` từng kho với raw đang có | Chỉ đọc nguồn | Không nạp nhóm đó. Giảm có chủ đích: trigger với `cho_phep_tut_so_dong=true` |
| raw: `raw.*` | Nạp từ `src_ioc` (cách nạp từng model xem trong dbt), bỏ cột nhạy cảm | Post-hook `reconcile` → `gov.recon_result` | Task đỏ; nhóm khác vẫn chạy |
| raw: `cong_bo_raw` | Phát Asset `lakehouse/raw/<nhóm>` | Chỉ chạy khi cả nhóm đạt | Core **chờ**: chưa đủ 12 Asset thì chưa chạy |
| core: `kiem_tra_doi_chieu` | `assert_recon_latest_ok` | Đối chiếu mới nhất của mọi bảng phải đạt | Chặn silver |
| core: `core.*` | seed, silver, dim, fact (Cosmos, test ngay sau từng model; test `relationships` chạy sau khi đủ model cha) | contract, `unique`, `not_null`, `relationships` | Model phía sau bị chặn |
| core: `kiem_tra_pii`, `cong_bo_core` | `assert_no_pii_columns`, phát Asset | Cột trong sổ PII không được xuất hiện | Không phát Asset, mart không chạy |
| mart: `dq.*` (chỉ chất lượng dữ liệu) | Dựng `dq_*`, ghi thẳng | severity warn/error | warn không chặn |
| mart: `ghi_va_kiem_tra` | `dbt build --vars '{wap: true}'`: ghi vào `audit_<schema>` và test (gồm test từng bảng mart: khóa, not_null, giá trị hợp lệ, `assert_mart_*_khop_*`) | test | Bảng `mart_*` giữ bản cũ |
| mart: `cong_bo_mart` | `dbt run-operation publish_marts`: chép audit sang `mart_*` | Chỉ khi bước trước đạt | Nguyên tử theo từng bảng, không cho cả nhóm |

Hạn chế của test trong core: silver/dwh/dq vẫn ghi thẳng, test chạy sau khi ghi. Chỉ tầng mart có Write–Audit–Publish.

**Nhãn model raw chưa dùng:** 66 model raw không model nào phía sau `ref` vẫn được nạp; nhận biết qua tag DAG `co_model_chua_dung` + danh sách trong Docs của DAG, và tag `SuDungDuLieu.ChuaDungOTangSau` trong OpenMetadata.

## 4. Thời gian thực tế

Chuỗi chạy thật chiều 03/12/2026 (giờ VN), máy dev 10 GB đang có việc khác chạy song song:

| Chặng | Kết quả | Thời gian |
|---|---|---|
| 12 DAG `ingest_raw_*` (song song, chung pool 2 slot) | 12/12 success | 13:44 → 14:16, ~32 phút; riêng `ingest_raw_public` chạy một mình ~7 phút |
| `core_silver_dwh` | 60/60 task success ở lần chạy 14:50 | ~14 phút |
| 7 DAG `mart_*` (tự chạy theo Asset) | 7/7 success, đã publish | ~8 phút |

Cộng ba chặng ~54 phút, chưa tính hai lần core lỗi trong buổi chạy thử. Không so trực tiếp được với DAG cũ (~41 phút ngày 03/12 sáng) vì điều kiện máy và cách nạp raw đã đổi. Task chậm nhất: `raw_bieu_so_lieu__stc` ~506 s, sau đó `fct_so_lieu_da_duyet` ~63 s.

Hai lần core lỗi: (1) một tờ khai thử `source='demo_cdc'`, `status='draft'` có ở nguồn lúc nạp raw bị `accepted_values` chặn đúng; (2) test `relationships` chạy ngay sau `dim_bieu` so với `fct_trang_thai_bieu` cũ còn dòng thử đó nên không tự thoát được. Đã sửa: test nhiều model trong core chạy sau khi mọi model cha dựng xong (`should_detach_multiple_parents_tests`).

## 5. Vận hành

| Việc | Cách |
|---|---|
| Xem | Airflow http://127.0.0.1:8085, lọc tag `lakehouse`; tab Assets để xem chuỗi phụ thuộc |
| Chạy tay cả chuỗi | Trigger đủ 12 DAG raw: `for d in public khcnbc phuonglaocai snnmt syt xatranyen tinh_uy skhcn ioc_dieu_hanh ioc_dean_xhcn ioc_stc_bieu bieu_phang; do docker exec ioc-airflow airflow dags trigger ingest_raw_$d; done` |
| Chạy lại một phần | Trigger riêng `ingest_raw_<nhóm>` (core chỉ tự chạy khi đủ 12 Asset mới), `core_silver_dwh` (phát tiếp cho mọi mart) hoặc một `mart_<lĩnh vực>` |
| Kiểm chứng phủ đủ | `docker exec -i ioc-airflow python - < scripts/tools/check-dag-coverage.py` |
| Sửa/thêm model | Sửa trong `src/dbt_lakehouse/`, rồi `dbt parse` trong container (qua `flock /tmp/ioc-demo-dbt.lock`) để Cosmos thấy manifest mới; chạy lại kiểm chứng |
| Domain, nhãn OpenMetadata | `bash scripts/tools/om-ingest.sh trino`, `... dbt`, rồi `python3 scripts/tools/om-assign-domains.py` |
| Xem lineage | OpenMetadata http://127.0.0.1:8585: mở Domain, chọn **một mart**, xem lineage với độ sâu giới hạn |
| Kiểm tra đối chiếu | `select status, count(*) from iceberg.gov.recon_result group by 1` |

Lỗi thường gặp: Trino sát giới hạn RAM (1,5 GB) khi chạy song song; catalog Iceberg lỗi thoáng qua (tự thử lại); một nguồn hỏng thì chỉ DAG raw đó đỏ nhưng core và mart đứng chờ.

## 6. Hạn chế đã biết

- Tải lên DB nguồn khi nạp raw và đối chiếu (nhất là unpivot biểu phẳng chạy trên DB nguồn) cần theo dõi khi nguồn là production.
- Một nhóm raw lỗi thì core và mọi mart đứng chờ; chạy lại riêng một nhóm không đủ để core tự chạy (cần trigger tay). Chưa có cảnh báo "quá giờ mà core chưa chạy".
- Kiểm tra nguồn chỉ xét số dòng bảng chính, chưa xét độ tươi; biểu phẳng chỉ xét danh mục, không xét số dòng từng biểu.
- Giá trị phụ thuộc "thời điểm hiện tại" (quá hạn, số phút từ lần đo) chỉ cập nhật khi DAG chạy.
- Đẩy kết quả sang OpenMetadata chưa tự động; cảnh báo webhook chưa cấu hình.
- Danh sách nợ kỹ thuật đầy đủ: mục 9 của [05b](data-flow/05b-xu-ly-du-lieu-dwh-dq-mart.md).

## 7. Câu hỏi rà soát và trả lời (03/12/2026)

> Phần "Đề xuất" là nội dung lúc rà soát; trạng thái triển khai ghi riêng dưới từng câu. Tên `lakehouse_daily` trong mục này là DAG cũ.

### 7.1 Luồng production có dry run không? Hiện lỗi thì xử lý thế nào?

**Hiện tại:** không có dry run. Khi task lỗi: thử lại 2 lần (cách 30 giây) → hết lượt thì ghi log, POST webhook (**chưa cấu hình**) → model phía sau bị chặn. Không tự rollback. Vì `on_table_exists: replace` và test chạy **sau** khi ghi, một mart lỗi test vẫn đã hiện cho người xem. Iceberg có snapshot nên có thể quay lại bản trước bằng tay (**chưa thử, chưa có script**).

**Cách làm phổ biến ở production:** thường không dry run trước mỗi lần chạy đêm, mà chặn lỗi ở ba chỗ:

| Chặn ở | Làm gì | Đề xuất cho ta |
|---|---|---|
| Khi sửa code (CI) | `dbt parse/compile`, chạy thử model đã đổi trên schema riêng | Nên làm; đây chính là "dry run" |
| Trước khi chạy | Kiểm tra nguồn: truy cập được, độ tươi, số dòng không tụt bất thường | Nên làm, thêm 1 task đầu DAG |
| Trước khi công bố | Write–Audit–Publish: ghi vào schema tạm, test đạt mới đổi sang bảng thật | Làm trước cho tầng mart |

**Trạng thái 03/12/2026 (đã làm):** task `kiem_tra_nguon` ở đầu mỗi DAG raw (truy cập được, số dòng không tụt; chưa kiểm độ tươi) và Write–Audit–Publish cho tầng mart (xem mục 3). Dry run: có `scripts/tools/dbt-dry-run.sh` (chạy tay, ghi schema `dryrun_*`); chưa gắn vào CI.

### 7.2 182 task quá lớn, lineage không đọc được

**Hiện tại:** chưa chia. Một DAG, Cosmos trải phẳng mọi model.

**Đề xuất** chia theo tầng và lĩnh vực, nối bằng Airflow Asset (DAG sau tự chạy khi dữ liệu DAG trước xong):

| DAG | Nội dung | Lợi |
|---|---|---|
| `ingest_raw_<nhóm nguồn>` | raw theo engine/hệ thống | Một nguồn hỏng không chặn nguồn khác |
| `core_silver_dwh` | silver, dim, fact dùng chung | Phần lõi, ít đổi |
| `mart_<lĩnh vực>` (khoảng 7) | mart + dq của một lĩnh vực | Mỗi lĩnh vực một chủ, chạy lại độc lập |

Với lineage: gán Domain theo lĩnh vực trong OpenMetadata, xem lineage **từ một mart** với độ sâu giới hạn thay vì cả kho, và ngừng nạp 66 bảng raw không model nào dùng (xem 05b mục 9).

**Trạng thái 03/12/2026 (đã làm):** đã chia 20 DAG đúng như bảng trên (12 raw, 1 core, 7 mart), bỏ `lakehouse_daily`; Domain theo lĩnh vực đã gán trong OpenMetadata. 66 bảng raw chưa dùng mới **gắn nhãn**, vẫn nạp.

### 7.3 Sơ đồ chỉ dùng đường thẳng
Đã đổi các sơ đồ mermaid trong `docs/` sang đường thẳng gấp khúc vuông góc.

### 7.4 Dựng lên là tự chạy? Có chạy 24/7 theo lịch không?

**Có, nếu máy đang bật.** Container đặt `restart: unless-stopped`, DAG đang bật nên Airflow tự chạy theo lịch:

| Chạy | Việc |
|---|---|
| Liên tục | poller IoT, CDC (Debezium + sink), `ingest_files_demo` |
| Mỗi 5 phút | `iot_alerts`, `connect_watchdog` |
| Hằng đêm | `ingest_raw_*` 02:00 (kéo theo `core_silver_dwh`, `mart_*` qua Asset), `iceberg_maintenance` 03:30 |
| Chỉ bấm tay | `demo_*` |

Tắt máy thì không chạy gì; khi bật lại, `catchup=False` nên chỉ chạy bù **một** lần gần nhất (đã thấy: lịch 02:00 chạy lúc ~09:03). Máy phát triển **không phải 24/7**. Production cần máy chủ riêng, Docker tự khởi động, giám sát, cảnh báo thật, backup có lịch.

### 7.5 Lúc nào cũng kéo full nguồn là không ổn

**Đúng.** Hiện raw kéo toàn bộ mỗi đêm và reconcile đọc toàn bảng. Đo sơ bộ ở 10 schema nguồn (246 bảng, dò theo tên cột): khoảng 22 bảng có cột thời điểm cập nhật, 50 bảng chỉ có cột thời điểm tạo, còn lại không có. `report_cell` (~1,44 triệu dòng, lớn nhất) **không có cột thời gian**.

**Đề xuất** phân loại bảng, mỗi loại một cách nạp:

| Loại bảng | Cách nạp | Ghi chú |
|---|---|---|
| Lớn, hay đổi (`report_cell/row/sheet/form`) | **CDC** (đã chạy trên sandbox) | Bắt được cả xóa; cần `wal_level=logical`, user replication, canh slot |
| Có cột cập nhật | Incremental theo watermark + merge | Không thấy dòng bị xóa → đối soát khóa định kỳ |
| Chỉ ghi thêm (log, audit) | Append theo thời điểm tạo | |
| Nhỏ (danh mục) | Giữ full refresh | Rẻ, đơn giản, không đáng phức tạp hóa |
| Biểu phẳng (~600 bảng), không có mốc | CDC, hoặc theo mốc của bảng cha | Cần dev IOC xác nhận ứng dụng có cập nhật mốc cha |

Đối chiếu: hằng ngày chỉ đếm dòng và mốc lớn nhất; checksum toàn bảng chạy hằng tuần.

**Cần hỏi dev IOC:** bảng nào có xóa cứng; sửa ô có cập nhật `report_sheet.updated_at_utc` không; có được bật logical replication trên DB thật không.

**Trạng thái 03/12/2026 (đã làm một phần):** 2 bảng nạp theo mốc cập nhật, 3 bảng chỉ ghi thêm, còn lại vẫn full; đối chiếu nhẹ hằng ngày, checksum đầy đủ theo biến `recon_mode: full`. CDC đã chạy trên `ioc_laocai` (4 bảng `report_*`). Xem [cơ chế nạp và công bố](co-che-nap-va-cong-bo-du-lieu.md).
