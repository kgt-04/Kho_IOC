# OM theo dõi: chiều chất lượng, chứng nhận, KPI nháp, trang tình trạng (07/12/2026)

## Số đo (API OM / HTTP)
| Mục | Kết quả |
|---|---|
| 1. Chiều chất lượng | ĐẠT. 145 test: Completeness 78, Uniqueness 32, Consistency 18, Validity 13, Integrity 4, No Dimension 0 (đọc qua dataQualityReport theo `dataQualityDimensionName`). Gán ở mức TestDefinition (OM không cho theo từng test case); 23 test đối chiếu singular có định nghĩa riêng nên đúng chiều theo meta. Idempotent (lần 2: 0 đổi) |
| 2. Certification | ĐẠT. Gold 17, Silver 10, Bronze 7, 153 bảng không có (không test hoặc ngoài phạm vi). `mart_tai_san_cong.tai_san` KHÔNG chứng nhận do test `not_null ten_tai_san` đang Failed (dbt: warn). Lần 2: 0 đổi. Chứng nhận hết hạn 30 ngày (cài đặt OM) |
| 3. Metrics nháp | ĐẠT. 31 KPI (26 scalar + 5 chart đo riêng), đủ domain/owner/nhãn nháp. Idempotent; sửa tay mô tả không bị đè (đã thử). Mô tả sinh theo luật từ SQL nên văn phong máy, cần nghiệp vụ sửa. Chưa liên kết thực thể (không có trường); chart bar/line/pie/table coi là cách chia nhỏ, không tạo KPI |
| 4. Trang tình trạng | ĐẠT. DAG `trang_thai_he_thong` (5 phút, 0 lỗi import, chạy thật trong scheduler OK, ~5 s/lần), trang http://127.0.0.1:8090/trang-thai/ (200, JSON đọc được, chụp màn hình headless kiểm màu). Chỉ restart `ioc-ingest-api` và `nginx -s reload` gateway (không tạo lại; lúc đó không có DAG pipeline chạy). Không dựng image |
| 5. Insights | Có số liệu: mô tả 51,0%, owner 23,7% (07/12). App chạy 03:00 |

## Phát hiện thêm
- Task Airflow 3 chặn đọc DB metadata (`airflow-db-not-allowed`): DAG dùng REST API với tài khoản admin trong env của container, không ghi ra JSON.
- dbt "warn" = OM "Failed": hai nơi lệch số (1 test).
- `ingest_files_demo` (liên tục) có 1 lần chạy lỗi 04:20 UTC, tự chạy lại; trang hiện vàng. Chưa tìm nguyên nhân (ngoài phạm vi).
- `ioc-iot-db-policy` thoát mã 2 (job một lần, restart=no, lỗi do iot-db chưa sẵn sàng lúc khởi động); trang hiện vàng.

## Đã sửa/thêm
`om-assign-dq-dimensions.py`, `om-certify-tables.py`, `om-build-metrics.py` + `metrics-overrides.yaml`, `om-export-host-status.py`; `om-sync-all.sh` (+4 bước); `src/ingest_api/{status_page.py,status_page/,server.py}`; `infra/gateway/public-routes.conf`; DAG `trang_thai_he_thong*.py`; 2 doc + README.

## Chưa làm / hạn chế
- Chưa chạy `om-sync-all.sh` trọn bộ (không cần; các script chạy lẻ). Chưa kiểm sau lần ingest dbt kế tiếp rằng chiều chất lượng còn nguyên (script đặt sau bước dbt để tự phục hồi).
- Chưa đặt cron 5 phút cho `om-export-host-status.py`; không có thì khối hạ tầng cũ.
- Độ trễ CDC/slot chưa đo. Chưa mở UI OM bằng trình duyệt (kiểm bằng API).
- `data/status/` chưa trong `.gitignore` (không thuộc file được sửa).

## Câu hỏi mở
- Đặt cron 5 phút cho exporter host? (đề xuất dòng cron trong doc)
- Thêm `data/status/` vào `.gitignore`?
- Ai duyệt 31 KPI nháp; quy tắc Gold/Silver/Bronze có chấp nhận không?
- Nguyên nhân `ingest_files_demo` lỗi 04:20?
