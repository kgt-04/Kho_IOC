# DBT (Data Build Tool) Module

Thư mục chứa các mô hình chuyển đổi dữ liệu DBT phục vụ IOC Lao Cai UAT.

## Cấu trúc đề xuất
```
dbt/
├── dbt_project.yml
├── profiles.yml.example
├── models/
│   ├── staging/        # Làm sạch và chuẩn hóa nguồn raw & bảng nghiệp vụ
│   ├── intermediate/   # Kết hợp nhiều nguồn dữ liệu (nhập liệu + CSDL lõi)
│   └── marts/          # Bảng Fact và Dimension phục vụ Dashboard
├── tests/              # Bộ kiểm thử Data Quality
└── macros/             # Các hàm tái sử dụng
```
