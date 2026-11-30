# Data Ingestion & Loader Module

Thư mục chứa mã nguồn ingest dữ liệu từ form nhập liệu người dùng và tích hợp các nguồn SQL bên ngoài.

## Nhiệm vụ
1. Cung cấp API / Worker kéo dữ liệu sau khi người dùng nhập liệu trên Web tra cứu.
2. Lưu vết vào bảng Staging / Raw data layer.
3. Kích hoạt trigger hoặc sync job để DBT pipeline xử lý.
