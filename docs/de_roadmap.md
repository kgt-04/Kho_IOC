# Lộ Trình Kỹ Thuật Dữ Liệu (Data Engineering Roadmap)

Tài liệu này định hình kiến trúc và kế hoạch triển khai tầng dữ liệu, pipeline ETL/ELT và kiểm soát chất lượng dữ liệu (Data Quality) cho dự án IOC UAT.

---

> **Cập nhật 30/11/2026:** kiến trúc thực tế đã triển khai là PostgreSQL warehouse + dbt (raw → silver → gold),
> xem [dwh-pipeline-guide.md](dwh-pipeline-guide.md). Phần dưới là lộ trình gốc, giữ để đối chiếu.

| Pha | Trạng thái |
|---|---|
| Pha 1 — Ingest | **Xong** (dbt đọc nguồn qua `postgres_fdw`, role chỉ đọc; 104 model raw, đối soát 12/12 bảng) |
| Pha 2 — dbt silver/gold | **Xong bản đầu** (14 silver, 18 gold). Còn: `fct_nop_dung_han`, silver cho `report_cell`/`report_row`, incremental |
| Pha 3 — Data Quality | **Bản đầu** (4 kiểm tra DQ + test khóa/quan hệ). Còn: freshness, cảnh báo, orchestration |

---

## 1. Kiến trúc tổng thể (Architecture)

```
[Người dùng Web / API Tra cứu]
          │ (Nhập liệu / Input Data)
          ▼
┌────────────────────────────────┐
│  Raw Data / Staging Area       │
│  - Staging Tables / Ingestion  │
└───────────────┬────────────────┘
                │
                ├────────────────────────┐
                ▼                        ▼
┌────────────────────────────────┐ ┌────────────────────────────────┐
│  IOC Lao Cai Database (SQL)   │ │  External SQL Data Sources     │
│  (908 tables / Business data)  │ │  (De An XHCN, etc.)            │
└───────────────┬────────────────┘ └───────────────┬────────────────┘
                │                                  │
                └─────────────────┬────────────────┘
                                  ▼
                    ┌───────────────────────────┐
                    │  DBT Transformations      │
                    │  - Staging (stg_*)        │
                    │  - Intermediate (int_*)   │
                    │  - Marts (fct_*, dim_*)   │
                    │  - Data Quality Tests     │
                    └─────────────┬─────────────┘
                                  ▼
                    ┌───────────────────────────┐
                    │  Analytics Warehouse &    │
                    │  Executive Dashboards     │
                    └───────────────────────────┘
```

---

## 2. Kế hoạch triển khai chi tiết

### Pha 1: Tích hợp Web Tra cứu API & Thu nhận nhập liệu
- Thiết lập module nhận dữ liệu từ form / button giao diện Web UAT.
- Thiết kế bảng Staging lưu trữ dữ liệu thô (raw input tracking: timestamp, user_id, raw_payload, status).
- Triển khai endpoint API đồng bộ với backend IOC.

### Pha 2: Dựng Pipeline DBT (Data Build Tool)
- **Tầng Staging**: Làm sạch, chuẩn hóa kiểu dữ liệu, đổi tên cột chuẩn convention.
- **Tầng Intermediate**: Kết hợp dữ liệu nhập liệu với các bảng nghiệp vụ (`public.report_form`, `public.report_sheet`, `public.report_cell`, `public.org_unit`, v.v.).
- **Tầng Data Marts**: Cung cấp các view/table tối ưu cho Dashboard tra cứu và phân tích.

### Pha 3: Giám sát Chất lượng Dữ liệu (Data Quality & Monitoring)
- Xây dựng bộ test tự động với dbt-expectations hoặc dbt tests cơ bản:
  - Kiểm tra `not_null`, `unique`, `accepted_values`.
  - Kiểm tra tính toàn vẹn tham chiếu khóa ngoại (`relationships`).
  - Giám sát độ trễ dữ liệu (freshness test).
- Thiết lập cơ chế cảnh báo khi phát hiện dữ liệu bất thường.
