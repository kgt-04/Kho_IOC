# Dùng OpenMetadata để theo dõi dữ liệu

> http://127.0.0.1:8585 · tài khoản `admin@open-metadata.org` (đang dùng mật khẩu mặc định, nên đổi). Trạng thái ngày 07/12/2026: 187 bảng lakehouse + 160 bảng nguồn (đã gọn từ 904), 9 topic, 30 pipeline, 7 dashboard / 59 chart, 42 test, 8 Domain, 9 Data Product.

## 0. Bố cục 3 tầng: đọc từ trên xuống

| Tầng | Cho ai | Xem gì | Mở ở đâu |
|---|---|---|---|
| 1. Bản đồ nghiệp vụ | Người quản lý, người không làm data | Chỉ vài ô: **Dữ liệu nguồn -> Kho chuẩn hóa dùng chung -> 7 sản phẩm theo lĩnh vực** (mỗi sản phẩm có dashboard) | **Govern -> Domains / Data Products**, hoặc **Lineage** của một Data Product |
| 2. Bảng và ý nghĩa | Người dùng dữ liệu | Mô tả tiếng Việt, chủ sở hữu, thuật ngữ, nhãn dữ liệu cá nhân của từng bảng mart/dwh/silver | Trang bảng (Explore) |
| 3. Chi tiết kỹ thuật | Kỹ sư dữ liệu | Lineage bảng, cột, tên DAG Airflow trên từng cạnh, test, profiler | Tab **Lineage**, **Data Observability** của bảng |

**Cách mở lineage mức Data Product / Domain (ít ô nhất):** **Explore** -> mục **Data Products** (hoặc **Govern -> Domains**) -> mở một sản phẩm -> tab **Lineage**; hoặc vào trang **Lineage** chung, ô **Layer** chọn **Domain** hoặc **Data Product**. Sẽ thấy `nen_tang_du_lieu` nối sang 7 lĩnh vực; với Data Product: `du_lieu_nguon_da_nap -> kho_chuan_dung_chung ->` 7 sản phẩm. Muốn đi sâu thì mở từng ô rồi sang tầng 3.

Cách đọc nhanh một Data Product (ví dụ `tien_do_bieu`): **Description** ghi *đầu vào* (bảng kho cấp) và *đầu ra* (bảng mart + dashboard công bố); tab **Assets** liệt kê mart, dashboard, chart, dataset Superset. (OM 2.1.1 chưa có trường input/output port riêng nên ghi trong mô tả; quan hệ giữa sản phẩm đặt bằng `consumesFrom`.)

**Chủ sở hữu hiện là TẠM:** mọi bảng silver/dwh/dq/gov/mart, Data Product và Domain đều gán cho Team **Đội dữ liệu**, chờ chốt người phụ trách thật ở từng lĩnh vực (đổi trên giao diện, script không đè).

## 1. Dùng nó để trả lời câu hỏi gì

| Câu hỏi | Xem ở |
|---|---|
| Có những bảng nào, cột gì | **Explore** |
| Bảng này lấy từ đâu, sửa nó ảnh hưởng gì | Trang bảng → tab **Lineage** (từ nguồn đến dashboard) |
| Dashboard Superset dùng mart nào | **Dashboards** (service `ioc-superset`) |
| DAG nào, run gần nhất ra sao (ảnh chụp); DAG làm gì, chạy khi nào, đọc/ghi bảng nào | **Pipelines** (service `ioc-airflow`) → chọn DAG → phần **mô tả** (xem mục 6b) |
| Phân bố dữ liệu, tỷ lệ null, vài dòng mẫu | Bảng `mart_*`/`dwh` → **Data Observability → Profiler**, tab **Sample Data** |
| Dữ liệu có đạt kiểm tra không | **Observability → Data Quality** |
| Lĩnh vực này gồm bảng nào | **Govern → Domains / Data Products** |
| Từ này nghĩa là gì (biểu, tờ khai, kỳ báo cáo, CDC...) | **Govern → Glossary** `Thuật ngữ IOC Lào Cai` |
| Bảng nào chứa dữ liệu cá nhân | Explore → lọc **Tag** `PII.Sensitive` |
| Bảng raw nào nạp mà chưa ai dùng | Explore → lọc **Tag** `ChuaDungOTangSau` |

Trạng thái DAG trong OM chỉ là **ảnh chụp** tại lần đồng bộ cuối: đang chạy hay lỗi lúc này thì xem ở Airflow.

## 2. Tìm bảng (đừng để kết quả ra cột)

Nếu danh sách toàn tên cột (`__deleted`, `_id`) và hàng trăm trang là đang xem **cột**.
1. Bấm **Clear All**.
2. **Data Assets** → chọn **Table**.
3. Hoặc gõ tên vào ô tìm kiếm, ví dụ `phan_anh`.
4. Cây bên trái: `Databases → trino → ioc-trino → iceberg → <schema>`.

| Schema | Nên xem khi |
|---|---|
| `mart_*` | Bắt đầu từ đây: dữ liệu người dùng nhìn thấy |
| `dwh` | Dim và fact |
| `silver` | Dữ liệu đã làm sạch |
| `raw` | Bản sao nguồn (còn vài bảng `cdc_public__*` của sandbox cũ, bỏ qua; bảng CDC mới là `cdc_ioc_*`) |
| `dq`, `gov` | Lỗi dữ liệu, đối chiếu, nhật ký |

Ngoài Trino còn các service: `ioc-laocai-nguon` (Postgres nguồn, chỉ **160 bảng** có đường đi vào raw; 744 bảng thừa đã xóa khỏi danh mục, xem `plans/reports/om-gon-danh-muc-da-xoa.txt`), `ioc-redpanda` (topic), `ioc-seaweedfs` (kho S3), `ioc-api-tram-quan-trac` (API trạm), `ioc-file-ngoai` (file), `ioc-airflow`, `ioc-superset`.

## 3. Đi một vòng với bảng phản ánh (5 phút, dùng để demo)

Mở: http://127.0.0.1:8585/table/ioc-trino.iceberg.mart_dieu_hanh.phan_anh

| # | Tab | Xem gì |
|---|---|---|
| 1 | **Columns** | Tên, kiểu, mô tả cột (nhiều cột chưa có mô tả) |
| 2 | **Lineage** | `ioc_laocai.ioc_dieu_hanh.phan_anh (nguồn) → raw.ioc_dieu_hanh__phan_anh → silver.stg_dieu_hanh_phan_anh → dwh.fct_phan_anh → mart → dataset/chart/dashboard Superset`. Đặt độ sâu 3; từ mart chỉ tới `raw`, mở rộng thêm ở ô `raw` để thấy nguồn; bấm cạnh nguồn → raw để thấy DAG nạp |
| 3 | **Data Observability** | Test và profile của bảng. Muốn thấy test `unique`, `not_null` thì mở `dwh.fct_phan_anh` |
| 4 | **Sample Data** | Tối đa 20 dòng; cột nhạy cảm đã bị loại |

Xem lineage **từ một mart** đi ngược lên. Đừng mở lineage cả kho.

## 4. Theo dõi chất lượng

**Observability → Data Quality → Test Cases**: lọc trạng thái **Failed** để thấy cái hỏng. Bấm một test để xem nó kiểm cột nào, bảng nào, lần chạy gần nhất.

**Cảnh báo hiện ngay trong OpenMetadata** (subscription `ioc-test-loi-webhook`, đang bật):
- **Observability → Incident Manager:** mỗi test lỗi tạo một sự cố (New → Ack → Assigned → Resolved). Đã diễn tập ngày 03/12.
- Thông báo cho admin (chuông, Activity Feed): đã cấu hình, **chưa nhìn thấy tận mắt** trong lần diễn tập.
- Thêm kênh ngoài: điền `ALERT_WEBHOOK_URL` trong `.env` rồi `python3 scripts/tools/om-setup-alerts.py`.

Cảnh báo chỉ nổ khi kết quả test **mới được nạp** (đồng bộ 06:00 hoặc chạy tay), không phải ngay lúc pipeline chạy.

## 4b. Độ phủ test: vì sao "Not Covered" hơn một nghìn

Số đo 03/12: 1.091 bảng, 19 có test. **Sau khi gọn danh mục (07/12): 347 bảng, vẫn 19 có test**, nên thẻ Not Covered giảm từ 1.072 xuống 328 và các bảng còn lại đều là bảng có ý nghĩa (bảng nguồn có đường vào raw, raw, silver...). Bảng nguồn/raw còn lại không đặt mục tiêu test.

| Nhóm | Bảng | Có test | Cách quản |
|---|---|---|---|
| Nguồn: biểu phẳng `ioc_*_bieu` | 658 (nay 72: bảng mẫu mỗi kho + `_bieu`, `_cot`) | 0 | Không viết test |
| Nguồn: các schema khác | 246 (nay 88) | 0 | Kiểm ở bước `kiem_tra_nguon` và đối chiếu, không test từng bảng |
| `raw` | 124 | 0 | Bảo đảm bằng đối chiếu nguồn ↔ raw (`gov.recon_result`), không hiện trong thẻ này |
| `silver` | 21 | 7 | Tier3: bổ sung khóa chính cho bảng quan trọng |
| `dwh` | 14 | 10 | Tier2: phủ đủ 14 |
| `mart_*` | 18 | 1 | **Tier1: ưu tiên số một**, người dùng nhìn thấy |
| `dq`, `gov` | 10 | 1 | Bảng kết quả kiểm tra |

**Xem độ phủ đúng:** Data Quality → Summary → lọc **Tier** = `Tier1` (mart), `Tier2` (dwh), `Tier3` (silver). Mục tiêu: Tier1 và Tier2 phủ 100%, không đặt mục tiêu cho nguồn và raw.

## 4c. Theo dõi gateway và tool thu thập

| Muốn xem | Mở |
|---|---|
| Đơn vị nào được cấp mã, còn hiệu lực không; lịch sử nhận file đạt/bị chặn | http://127.0.0.1:8585/pipeline/ioc-collector.thu-thap-demo (Description và tab **Executions**) |
| Gateway có những cổng nào | **Explore → APIs → ioc-gateway** (3 cổng nhận file, `iot-partner`, `video`) |
| Đường đi của file | http://127.0.0.1:8585/table/ioc-trino.iceberg.raw.ext_demo__values → **Lineage**: `values.xlsx → cổng ingest → raw` |
| Đường đi của API trạm | bảng `raw.iot__stations_raw` → Lineage: `API đối tác → gateway → topic → raw` |

OpenMetadata **chỉ theo dõi**: cấp và thu hồi mã vẫn bằng `scripts/tools/ingest-token.py`. Số liệu là của lần đồng bộ cuối (06:00 hoặc `set -a; . ./.env; set +a; python3 scripts/tools/om-sync-gateway.py`). Lịch sử giữ 50 sự kiện gần nhất mỗi nguồn. Video không có lineage vì không vào kho.

## 4d. Kho S3 (SeaweedFS)

Service `ioc-seaweedfs` (**Explore → Containers**): 2 bucket (`lakehouse`, `backup`) và 19 thư mục cấp schema trong `lakehouse/warehouse` (`raw`, `silver`, `dwh`, `dq`, `gov`, 7 `mart_*`, 7 `audit_mart_*`).

- Chỉ ở mức **thư mục**, không có từng file Parquet và chưa có dung lượng, số object. Chi tiết từng bảng xem ở service `ioc-trino`.
- Chưa có lineage giữa bảng Trino và thư mục S3 chứa nó.
- Bản kê thư mục sinh tự động bằng `scripts/tools/om-s3-manifest.py`; chạy riêng: `bash scripts/tools/om-ingest.sh s3`. Đã nằm trong `om-sync-all.sh`.
- Bucket `backup` hiện **trống**; các bản sao nằm ở `backups/lakehouse/` trên đĩa máy chủ, không phải trong S3.

## 4e. Chiều chất lượng, chứng nhận, KPI, trang tình trạng

**Chiều chất lượng (Dimension):** connector dbt không đọc `meta.dimension`, nên `om-assign-dq-dimensions.py` (chạy sau ingest dbt) gán chiều ở mức định nghĩa test: `not_null` Completeness, `unique` Uniqueness, `accepted_values` Validity, `relationships` Integrity, test đối chiếu mart theo `meta.dimension` trong file `.sql` (Consistency/Uniqueness), `assert_no_pii_columns` Validity. Kết quả 145 test: Completeness 78, Uniqueness 32, Consistency 18, Validity 13, Integrity 4, không còn "No Dimension". Xem: **Data Quality -> Summary** (Dimensions). Chưa dùng Accuracy và SQL.

**Chứng nhận (Certification):** `om-certify-tables.py` (cuối `om-sync-all`) đọc kết quả test trong OM. Bảng mart/dwh/silver có test mà **toàn bộ test Success** được gắn: mart có test đối chiếu mức bảng = **Gold**, mart khác và dwh = **Silver**, silver = **Bronze**. Có test Failed/Aborted/chưa chạy thì gỡ chứng nhận. OM tự hết hạn sau 30 ngày; chạy lại sẽ gia hạn. Hiện: Gold 17, Silver 10, Bronze 7; `mart_tai_san_cong.tai_san` không có chứng nhận vì test `ten_tai_san` không rỗng đang lỗi (đúng thực tế dữ liệu).

**Metrics = từ điển KPI, KHÔNG phải kiểm tra dữ liệu:** mục **Govern -> Metrics** (hoặc Explore). Có 31 KPI **BẢN NHÁP** tự sinh từ chart Superset (26 chart "số lớn" + 5 chart đo riêng) bằng `om-build-metrics.py`: tên theo tiêu đề chart, mô tả ý nghĩa/đơn vị/bảng mart/công thức rút từ SQL, công thức SQL, Domain, chủ sở hữu tạm `Đội dữ liệu`, nhãn **Bản nháp - chờ nghiệp vụ duyệt**. Chưa có liên kết trực tiếp tới bảng/chart (OM 2.1.1 không có trường này); tên bảng và chart nằm trong mô tả. Nghiệp vụ chỉnh trên giao diện (script chỉ điền chỗ trống, không đè) hoặc ghi vào `infra/openmetadata/metrics-overrides.yaml` (tên, mô tả, công thức, chủ sở hữu; mục khai ở đây luôn được áp lại). Duyệt xong thì gỡ nhãn Bản nháp. Số đo đúng/sai của KPI vẫn do test dbt và dashboard bảo đảm.

**Insights (Data Insights app):** đã bật, chạy 03:00 hằng ngày, 2 lần gần nhất thành công. **Có số liệu**: độ phủ mô tả tài sản 51,0% (07/12; ngày 05/12 ghi 0 do lần chạy lỗi/trống), độ phủ chủ sở hữu 23,7% (07/12, trước đó 0; mới tăng sau khi gán owner `Đội dữ liệu`, chưa phản ánh hết 2 lượt gán). Đọc: **Insights** -> mục *Data Assets* (tỷ lệ có mô tả, có owner theo loại tài sản); số chỉ cập nhật sau lần chạy 03:00 kế tiếp, không tức thời. Tỷ lệ thấp phần lớn do bảng nguồn/raw không có mô tả (không đặt mục tiêu).

**Trang tình trạng hệ thống** cho người không vào OM/Airflow: http://127.0.0.1:8090/trang-thai/ (xem `trang-tinh-trang-he-thong.md`).

## 5. Theo lĩnh vực

**Govern → Domains**: 7 lĩnh vực `tien_do_bieu`, `dieu_hanh`, `chi_tieu`, `hoat_dong`, `moi_truong`, `tai_san_cong`, `chat_luong_du_lieu` + Domain **`nen_tang_du_lieu`** (phần dùng chung: nguồn, raw đang dùng, silver, dwh). Mỗi lĩnh vực có 1 Data Product gồm bảng mart, dashboard, chart, dataset Superset. 66 bảng raw chưa model nào dùng **không** thuộc domain/sản phẩm nào, chỉ có nhãn `ChuaDungOTangSau`. Dựng bằng `om-assign-domains.py` rồi `om-build-data-products.py` (cấu hình `infra/openmetadata/data-products.yaml`). Nút **All Domains** trên đầu trang lọc toàn bộ giao diện theo một domain.

## 6. Làm giàu thông tin

Tự động: `python3 scripts/tools/om-enrich-catalog.py` đọc `infra/openmetadata/catalog-descriptions.yaml` (mô tả 63 bảng kho, mô tả cột của 18 mart, Glossary, Team `Đội dữ liệu` làm owner tạm) và nhãn `PII.Sensitive` theo sổ `gov.pii_register` (7 bảng: nguồn người dùng/phiên/tài sản và các bảng silver/dwh dẫn xuất). **Chỉ ghi vào chỗ đang trống**: mô tả/chủ sở hữu đã sửa tay trên giao diện được giữ nguyên; sửa file yaml xong muốn đè thì thêm `--force` (đè mô tả, không đè owner). Tên DAG: ghi vào **mô tả** bảng (dòng `DAG Airflow phụ trách`) và mô tả Data Product (mô tả pipeline do `om-sync-airflow.py` ghi, mục 6b). **Không gắn pipeline lên cạnh lineage** vì mỗi DAG thành nút trung tâm 77-256 nút, không đọc được. `om-tidy-services.py` đặt tên hiển thị tiếng Việt, mô tả, owner tạm cho 10 service và tên dataset Superset.

Làm tay trên UI, trang bảng: bút chì cạnh **Description** để viết mô tả; **Owners** gán người chịu trách nhiệm; **Tier** đánh mức quan trọng; **Tags / Glossary Terms** gắn nhãn, thuật ngữ. Lưu ý: ingestion dbt ghi đè mô tả nếu model dbt đã có mô tả.

## 6b. Đọc mô tả pipeline (không dùng lineage)

Mở http://127.0.0.1:8585 → **Pipelines** → chọn DAG (service `ioc-airflow`, 31 DAG; `ioc-collector` 1 pipeline) → đọc **phần mô tả ngay đầu trang**, rồi sang tab **Tasks** (mỗi task có 1 câu giải thích). Tab **Executions** là các lần chạy gần nhất.

Mô tả có các mục cố định: **Làm gì** · **Kích hoạt / lịch** (diễn giải: "Hằng ngày 02:00 giờ VN", "Mỗi 5 phút", "Tự chạy khi ... xong (Asset)", "Chạy liên tục", "Bấm tay"; kèm số lần chạy cùng lúc, pool, số lần thử lại) · **Lấy dữ liệu từ** · **Ghi vào** · **Gọi những gì** · **Các bước** · **Chờ DAG nào** / **Báo cho** · **Khi lỗi** · **Xem ở đâu** (link Airflow và trang tình trạng). DAG `ingest_raw_*` liệt kê rõ bảng nguồn đã dùng và bảng chưa model nào dùng (tag `co_model_chua_dung`). DAG `demo_*` ghi rõ là demo, bấm tay, ghi dữ liệu thử vào đâu và có dọn không.

Cách sinh: `scripts/tools/om-sync-airflow.py` (và `om-sync-gateway.py` cho `ioc-collector`) là nơi DUY NHẤT ghi mô tả pipeline. Phần viết tay (làm gì, gọi gì, khi lỗi, mô tả task) ở `infra/openmetadata/dag-descriptions.yaml`; lịch, task, tag, bật/tắt lấy từ API Airflow; bảng đọc/ghi lấy từ manifest dbt. DAG mới chưa có trong YAML vẫn được mô tả tự động (ghi "chưa có mô tả viết tay"). Chỉ khối giữa hai dòng ẩn `[//]: # (auto:begin)` và `[//]: # (auto:end)` bị thay mỗi lần đồng bộ; chữ bạn gõ thêm ngoài khối được giữ; mô tả task do bạn sửa tay cũng được giữ. Muốn sửa nội dung tự sinh thì sửa YAML (đừng sửa trong khối trên giao diện, sẽ bị ghi đè).

## 6c. Từ một bảng, biết DAG nào sinh ra nó

Xem DAG: **Explore → Pipelines** (service `ioc-airflow`: 31 DAG thật; `ioc-collector`: 1). Từ bảng đi ngược về DAG theo 4 cách, không cần lineage rối:

| Cách | Làm gì |
|---|---|
| Dòng đầu **mô tả** bảng | "Sinh bởi: <DAG> · <lịch> · tác vụ <task>", bấm tên DAG để mở pipeline (khối giữa hai dòng ẩn `[//]: # (auto:begin dag)` và `[//]: # (auto:end dag)`; chữ bạn viết ngoài khối được giữ) |
| Tag `DAG.<tên dag>` | **Explore → Tables**, bộ lọc **Tag** chọn `DAG.core_silver_dwh` (hoặc `DAG.mart_dieu_hanh`, `DAG.ingest_raw_public`...) ra mọi bảng của DAG đó (164 bảng có DAG) |
| Tab **Custom Properties** của bảng | `sinh_boi_dag`, `lich_chay` (tiếng Việt), `tac_vu` (tên task) |
| Tab **Lineage** | Trên mỗi cạnh vào bảng có một biểu tượng nhỏ giữa cạnh = nút **tác vụ riêng của bảng đích** (service `Tác vụ Airflow (từng bảng)`, tag `TacVu`, 97 nút: mọi bảng silver/dwh/dq/mart và 38 bảng raw đang được dùng). Bấm vào để đọc DAG, lịch, đọc từ, ghi vào, gọi gì, rồi sang pipeline DAG thật |

Nút tác vụ KHÔNG có hình quạt: mỗi nút chỉ giữ các cạnh vào đúng một bảng, nằm ở service riêng nên danh sách 31 DAG ở `ioc-airflow` không lẫn. Bảng raw chưa model nào dùng (66) không có nút. Các trang lineage vốn đã rộng (vd `silver.stg_bieu_so_lieu`, `dwh.dim_ky`) là do nhiều bảng nguồn thật, không phải do nút tác vụ. Gỡ hẳn nút tác vụ: `python3 scripts/tools/om-link-task-nodes.py --remove`. Script: `om-tag-table-dag.py` (tag, thuộc tính, mô tả) và `om-link-task-nodes.py` (nút tác vụ), đều trong `om-sync-all.sh`.

## 7. Cập nhật dữ liệu

Một lệnh chạy tất cả theo thứ tự:
```bash
bash scripts/tools/om-sync-all.sh                  # đầy đủ, gồm profiler + sample (profiler riêng ~11 phút)
bash scripts/tools/om-sync-all.sh --no-profiler    # hằng ngày
```
Thứ tự: `trino` → `dbt` (chạy dbt test) → `postgres` (đã lọc 160 bảng) → `redpanda` → `s3` → `om-sync-airflow.py` → `om-sync-gateway.py` → `om-add-lineage.py` → `superset` → `om-assign-domains.py` → `om-build-data-products.py` → `om-enrich-catalog.py` → `om-tag-table-dag.py` → `om-tidy-services.py` → `om-refresh-lineage-edges.py` (ghi lại cạnh, gỡ pipeline lạ, giữ nút tác vụ, làm mới Domain View) → `om-link-task-nodes.py` (nút tác vụ từng bảng) → [`profiler` → `om-push-sample-data.py`] → `om-setup-alerts.py` -> `om-certify-tables.py` -> `om-export-host-status.py`. Thêm `om-assign-dq-dimensions.py` ngay sau ingest dbt và `om-build-metrics.py` sau `om-tidy-services.py`.

- Có khóa `/tmp/ioc-om-sync.lock`; trước **mỗi bước** hỏi Airflow, thấy run `ingest_raw_*`, `core_*`, `mart_*`, `demo_*` đang chạy/chờ thì dừng. `ingest_files_demo` (chạy liên tục) không tính.
- Một bước lỗi không chặn bước sau; cuối cùng thoát mã 1 và liệt kê bước lỗi.
- Chạy lẻ: `bash scripts/tools/om-ingest.sh <trino|dbt|postgres|redpanda|superset|profiler>`; script `.py` cần nạp `.env` trước.
- Mỗi lần chỉ một container ingestion (giới hạn 900 MB).
- Gọn lại danh mục nguồn khi raw đổi: `python3 scripts/tools/om-trim-catalog.py` (chạy thử) rồi thêm `--apply` (xóa cứng bảng thừa **khỏi OpenMetadata**, ghi lại bộ lọc vào `ingest-postgres.yaml`). Không nằm trong `om-sync-all.sh` vì có xóa; chạy sau `om-add-lineage.py`.

**Lịch đã đặt** (03/12, `crontab -l` trên host). Pipeline đêm chạy 02:00, bảo trì 03:30:
```cron
0 6 * * 1-6 cd /home/thanh/UAT_cmc && bash scripts/tools/om-sync-all.sh --no-profiler >> /tmp/om-sync-all.log 2>&1
0 6 * * 0   cd /home/thanh/UAT_cmc && bash scripts/tools/om-sync-all.sh >> /tmp/om-sync-all.log 2>&1
```
Giờ theo máy host (+07). Trên WSL, cron chỉ chạy khi WSL đang bật.

## 8. Giới hạn còn lại

| Chưa đạt | Chi tiết |
|---|---|
| Cập nhật theo lịch | Cron 06:00 trên host; chỉ chạy khi máy bật, **chưa có lượt tự chạy nào** |
| Cảnh báo ra ngoài | Chưa có webhook; chỉ báo trong OM |
| Airflow | Không dùng connector chính thức (module bắt buộc `import airflow`; extra ghim `apache-airflow==3.3.2`, server là 3.4.0). Đồng bộ bằng script: DAG, task, 5 run gần nhất; không có log, owner, realtime. Không có lineage kiểu DAG -> bảng (cố ý, tránh hình quạt); tên DAG nằm trong mô tả. Dashboard Superset mở ra 14-24 nút (chart + dataset + mart) vì ingest Superset tự tạo, chưa giảm |
| Biểu phẳng | Catalog nguồn chỉ giữ **8 bảng đại diện** mỗi kho + `_bieu`, `_cot`; ~600 bảng biểu phẳng còn lại không có trong OpenMetadata |
| Owner | Team `Đội dữ liệu` là owner TẠM, chưa có người thật |
| Data Product | OM 2.1.1 không có input/output port; ghi đầu vào/đầu ra trong mô tả, quan hệ bằng `consumesFrom`. Domain View của lineage cần chạy `om-refresh-lineage-edges.py` sau khi đổi domain (chỉ mục cạnh cũ) |
| Giao diện | Chưa thấy tận mắt trên trình duyệt: kiểm chứng bằng API (Domain View 7 cạnh, Data Product View 8 cạnh) |
| Lineage nguồn → raw | Mức bảng, khai báo tay theo quy ước tên; chưa có lineage cột |
| IoT đường nóng | TimescaleDB/dashboard HTML chỉ ghi trong mô tả API endpoint |
| File | Thực thể khai báo tay cho 3 file thử nghiệm, không có schema cột |
| Topic | Không có schema registry nên không có schema/mẫu message |
| Profiler | Chỉ `mart_*`, `dwh` (mẫu 50.000 dòng); cột kiểu `uuid` lỗi vài chỉ số độ dài (connector gọi `length(uuid)`) |
| Sample data | Loại cột tên người, tài khoản, người gửi/duyệt, văn bản tự do (danh sách regex trong `om-push-sample-data.py`); cột mới kiểu này phải bổ sung regex. Profiler vẫn tính số liệu tổng hợp trên các cột đó |
