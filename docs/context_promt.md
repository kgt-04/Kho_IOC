# Bối Cảnh Dự Án & Nhiệm Vụ Data Engineering (DE)

Tài liệu này lưu trữ và chuẩn hóa nội dung yêu cầu nghiệp vụ ban đầu (từ `promt.txt`).

---

## 1. Bối cảnh hệ thống (UAT & Domain Migrate)
- Team đang phát triển và triển khai các domain phục vụ nghiệp vụ IOC UAT.
- Giao diện Web:
  - Đã có các biểu mục (form), nút chức năng cho người dùng tương tác.
  - Người dùng nhập liệu (data input / entry) -> Dữ liệu được lưu trữ an toàn -> Dữ liệu tự động đẩy lên Dashboard phục vụ giám sát và báo cáo.
- Môi trường hiện tại: Chỉ được phép truy cập domain migrate tương tự tại môi trường UAT để xử lý và kiểm thử.

---

## 2. Các đầu việc trọng tâm của Data Engineer (DE)
1. **Thu thập dữ liệu (Ingestion)**:
   - Kéo và đồng bộ dữ liệu người dùng nhập liệu từ Web/API về tầng lưu trữ/hồ dữ liệu.
2. **Tích hợp đa nguồn dữ liệu (Integration)**:
   - Kết hợp nguồn dữ liệu nhập liệu với các nguồn dữ liệu có sẵn (SQL / PostgreSQL 908+ bảng nghiệp vụ IOC).
   - Thống nhất cơ chế transform và enrich dữ liệu.
3. **Xây dựng Data Pipeline với DBT & Data Quality**:
   - Sau khi tổng hợp đủ các nguồn dữ liệu, xây dựng pipeline DBT (Data Build Tool) đưa vào Data Warehouse / Data Marts.
   - Phân tích dữ liệu, tập trung thiết lập hệ thống monitor chất lượng dữ liệu (Data Quality & Alerting).

---

## 3. Kế hoạch triển khai ưu tiên
1. **Giai đoạn 1**: Dựng và cải tiến Web tra cứu API:
   - Thêm tính năng nhập liệu đẩy lên Dashboard.
   - Liên tục trao đổi, double-check và xin approval từ Lead/User trước khi chốt luồng.
2. **Giai đoạn 2**: Demo tải dữ liệu (Load/Ingest) và dựng Pipeline xử lý hoàn chỉnh (DBT + Data Quality).
