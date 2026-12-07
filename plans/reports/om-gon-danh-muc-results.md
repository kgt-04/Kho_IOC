# OpenMetadata: gọn danh mục, bản đồ nghiệp vụ, làm giàu (07/12/2026)

Đo bằng API (OM 2.1.1). Không đụng dữ liệu thật; chỉ metadata trong OM.

## Số đo trước / sau
| Chỉ số | Trước | Sau |
|---|---|---|
| Tổng bảng trong OM | 1.091 (187 lakehouse + 904 nguồn) | 347 (187 + 160) |
| Bảng nguồn Postgres | 904 | 160 (95 cạnh nguồn->raw, 72 bảng biểu gồm mẫu/_bieu/_cot, còn lại public/tinh_uy...) |
| Bảng có test / "Not Covered" | 19 / 1.072 | 19 / 328 |
| /search?q=phan_anh (3 lần, tốt nhất-xấu nhất) | 0,58-0,80 s (lần đầu lạnh 1,5-3,4 s) | 0,39-0,63 s |
| /search q=* | 0,20-0,86 s | 0,02-0,63 s |
| /lineage mart độ sâu 3 | 0,01-0,32 s | 0,01-0,09 s |
Lag giao diện chủ yếu do số bảng (search index 1.091 -> 347); API vốn đã nhanh nên chênh lệch đo được nhỏ, chưa đo trên trình duyệt.

## Đạt
1. Gọn danh mục: `om-trim-catalog.py` (mới) xóa cứng 744 bảng nguồn thừa khỏi OM (danh sách: `plans/reports/om-gon-danh-muc-da-xoa.txt`), ghi bộ lọc FQN vào `infra/openmetadata/ingest-postgres.yaml`. Đã chạy `om-ingest.sh postgres` thật: 160 bảng giữ nguyên, không nạp lại bảng thừa (Errors 0). Không có schema audit_* trong OM (không cần xóa). 66 bảng raw chưa dùng: giữ, nhãn `ChuaDungOTangSau` đủ 66, không thuộc domain/Data Product nào.
2. Tầng 1: `om-build-data-products.py` + `infra/openmetadata/data-products.yaml`: 9 Data Product (7 lĩnh vực + `du_lieu_nguon_da_nap` + `kho_chuan_dung_chung`), thêm Domain thứ 8 `nen_tang_du_lieu`. Lineage Data Product View: nguồn -> kho chung -> 7 sản phẩm (8 cạnh); Domain View: `nen_tang_du_lieu` -> 7 lĩnh vực (7 cạnh). Mỗi sản phẩm lĩnh vực chứa mart + dashboard + chart + dataset Superset.
3. Tầng 2: `om-enrich-catalog.py` + `catalog-descriptions.yaml`: mô tả 61 bảng (63 bảng silver/dwh/dq/gov/mart, 2 đã có), 90 mô tả cột (18 mart), Glossary 23 thuật ngữ gắn 37 lượt vào bảng, Team `Đội dữ liệu` làm owner tạm cho 63 bảng + 9 Data Product + 8 Domain, `PII.Sensitive` cho 7 bảng theo sổ pii_register. Chạy lần 2: 0 thay đổi (idempotent); không đè mô tả có sẵn.
4. Tầng DAG (ĐÃ HỦY theo yêu cầu chủ dự án): gắn pipeline lên cạnh làm lineage DAG thành hình quạt. Đo trước (độ sâu 3): `core_silver_dwh` 256 nút/405 cạnh, `ingest_raw_public` 79 nút/88 cạnh. Đã gỡ pipeline khỏi mọi cạnh (om-add-lineage 95+51+21 cạnh cập nhật, gateway, 102 cạnh dbt ghi lại qua `om-refresh-lineage-edges.py`; sqlQuery/lineage cột/source không đổi). Sau: cả 30 pipeline 0 nút lineage. Tên DAG nay nằm trong mô tả bảng, Data Product, mô tả cạnh nguồn->raw và mô tả pipeline entity (bảng chữ các bảng DAG sinh ra; 20 pipeline).
5. Đồng bộ: `om-add-lineage.py` sửa mô tả cạnh biểu phẳng cho khớp catalog gọn (raw có nguồn phía trước 116/116); chạy lẻ om-add-lineage, om-sync-gateway, om-assign-domains OK. `om-sync-all.sh` thêm 4 bước (build-data-products, enrich-catalog, tidy-services, refresh-lineage-edges). Doc `docs/guides/dung-openmetadata-de-theo-doi.md` cập nhật.

## Chưa làm / chưa kiểm chứng
- Chưa mở giao diện trình duyệt; kiểm chứng bằng API (`getPlatformLineage` view domain/dataProduct).
- Rà service: `om-tidy-services.py` đặt tên Việt, mô tả, owner tạm cho 10 service, domain nền tảng cho 8 service (trừ ioc-trino, ioc-superset vì con sẽ thừa kế domain và nuốt bảng raw chưa dùng/dashboard); 57 dataset Superset đổi tên hiển thị theo tiêu đề chart (chart/dashboard đã có tên Việt). Lineage >15 nút ở độ sâu 1: còn 5 dashboard Superset (16-24 nút: chart + dataset + mart), chưa giảm; ở độ sâu 3 có 42 thực thể >15 (chuỗi silver/dwh). Cần quyết định có cắt lineage chart/dataset trong Superset hay không.
- Không chạy `om-sync-all.sh`, không chạy `om-ingest.sh dbt`/`trino` lại: chưa xác nhận ingest dbt có ghi đè pipeline trên cạnh (thứ tự trong sync-all đã đặt label SAU dbt, nên kỳ vọng an toàn).
- OM 2.1.1 không có inputPorts/outputPorts: đầu vào/đầu ra ghi trong mô tả, quan hệ dùng `consumesFrom`.
- Domain View lineage dùng chỉ mục cạnh cũ: sau khi đổi domain phải ghi lại cạnh (script label làm việc này).
- `om-trim-catalog.py` chưa đưa vào sync-all (có thao tác xóa).
- Số 53 vs 63 bảng: làm đủ 63 (cả dq, gov, ext_demo). 9 topic chưa vào chỉ mục tìm kiếm theo Data Product (218/227 tài sản thấy).
- Owner chưa có người thật; cột nhạy cảm theo sổ PII không có trong raw OM (0 cột gắn nhãn), chỉ gắn mức bảng.

## Câu hỏi mở
- Chấp nhận Domain thứ 8 `nen_tang_du_lieu` (ngoài 7 Domain ban đầu)? Cần nó để có "nguồn -> kho -> lĩnh vực".
- Ai là owner thật cho từng lĩnh vực?
- Cron 06:00 có tự chạy om-sync-all (gồm 3 bước mới) chưa? Chưa chạy lần nào.
