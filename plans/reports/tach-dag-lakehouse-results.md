# Tách DAG `lakehouse_daily`: kết quả (03/12/2026)

## Đã làm
- Bỏ `lakehouse_daily.py` (xóa, không wrapper). Thay bằng 20 DAG: 12 `ingest_raw_*` (lịch 02:00 VN) -> `core_silver_dwh` -> 7 `mart_*`, nối bằng Airflow Asset.
- Mã mới `src/airflow/dags/`: `lakehouse_dag_groups.py` (phân nhóm từ manifest), `lakehouse_assets.py`, `lakehouse_ingest_raw.py`, `lakehouse_source_check.py`, `lakehouse_core.py`, `lakehouse_mart.py`. Sửa `ioc_lakehouse_common.py`.
- `kiem_tra_nguon`: bảng nguồn thấy được; số dòng bảng chính không tụt quá 20% so với `gov.recon_result` (biểu phẳng: so danh mục từng kho với raw). Tham số `cho_phep_tut_so_dong`.
- Mart: `ghi_va_kiem_tra` (`dbt build --vars wap`) -> `cong_bo_mart` (`publish_marts`).
- 66 model raw chưa dùng: tag DAG `co_model_chua_dung` + Docs DAG + tag OM `SuDungDuLieu.ChuaDungOTangSau`. Không tắt.
- `scripts/tools/om-assign-domains.py` (chạy thật 2 lần, idempotent): 7 Domain, 24 bảng; 66/66 bảng gắn nhãn.
- `scripts/tools/check-dag-coverage.py`.
- Yêu cầu bổ sung (bỏ Marquez): xóa `lineage_registry.py`, gỡ khỏi doc luồng. File khác thuộc phạm vi tôi không có nhắc Marquez.
- Viết lại mục 1-5 doc luồng; mục 7 giữ nguyên, thêm trạng thái 7.1/7.2, sửa dòng lịch 7.4; chỉnh mục 6.

## Kiểm chứng
- Phủ đủ: 164/164 model/seed, 43/43 test thuộc đúng một DAG; 208 task. KẾT QUẢ ĐẠT. Model CDC (tag `cdc`) loại có chủ đích.
- DagBag không lỗi import (script phủ đủ có kiểm).
- Chuỗi thật: 12/12 raw success (13:44-14:16 VN), core tự chạy theo Asset; core success 60/60 (14:50-15:05, trigger tay); 7/7 mart tự chạy theo Asset, success, publish (15:05-15:13). `assert_mart_phan_anh_khop_dwh` PASS.
- Kiểm tra nguồn chặn đúng khi thiếu bảng và khi ép ngưỡng (`SOURCE_MAX_DROP_PCT=-100`), chạy script trực tiếp.

## Sự cố trong buổi chạy
1. Core lần 1 đỏ: dòng thử `demo_cdc` (`status='draft'`) có ở nguồn lúc nạp raw; `accepted_values` chặn đúng. Kiểm tra lại nguồn thì dòng đã hết; chạy lại `ingest_raw_public`.
2. Core lần 2 đỏ: test `relationships` sau `dim_bieu` so với `fct_trang_thai_bieu` cũ (còn dòng thử), tự khóa. Sửa: `should_detach_multiple_parents_tests=True`.
3. Test mới của agent khác `assert_mart_phan_anh_khop_dwh` chạm cả core và mart: loại khỏi core (`foreign_tests`), chạy ở `mart_dieu_hanh`.

## Chưa làm / lưu ý
- Chưa thử trên Airflow trường hợp test mart lỗi -> không publish (dựa vào phụ thuộc `all_success`).
- Chưa chạy lại `om-ingest.sh`.
- Core chờ đủ 12 Asset; chạy lại riêng một raw cần trigger core tay. Chưa cảnh báo khi core không chạy.
- Task chạy trong lúc Marquez đã không phân giải được: OpenLineage retry trong log mỗi task, có thể làm chậm; hết khi agent chính gỡ cấu hình OpenLineage.
- Còn nhắc `lakehouse_daily` ngoài phạm vi: `README.md` (dòng 43, 149), comment `demo_flows_common.py:64`.
- `lakehouse_daily`, `lineage_registry` còn bản ghi stale trong metadata DB (không chạy).

## Câu hỏi chưa chốt
- Ngưỡng tụt 20% có phù hợp?
- Có muốn core chạy khi một nguồn lỗi (dùng bản raw cũ) thay vì chờ?
