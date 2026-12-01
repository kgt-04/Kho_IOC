# CMC IOC UAT - Nền Tảng Dữ Liệu & Pipeline Kỹ Thuật (Data Engineering)

Dự án phục vụ triển khai, quản trị dữ liệu UAT, xây dựng pipeline tích hợp và kiểm soát chất lượng dữ liệu (Data Quality) cho Hệ thống IOC Lào Cai.

---

## 1. Cấu Trúc Thư Mục Chuẩn Product

```
.
├── .env.example                     # Mẫu biến môi trường cấu hình kết nối & an toàn UAT
├── .gitignore                       # Cấu hình bỏ qua tệp rác, binary dump và khóa bí mật
├── README.md                        # Tài liệu tổng quan dự án
├── backups/                         # Kho lưu trữ gói sao lưu CSDL & volume UAT
│   └── ioc-uat-20261126/            # Gói dump xuất ngày 26/11/2026
│       ├── SHA256SUMS               # Checksum kiểm tra toàn vẹn
│       ├── ioc_laocai.dump          # Dump CSDL PostgreSQL (pg_dump -Fc)
│       ├── vai-tro.sql              # Script tạo các vai trò (roles) CSDL
│       ├── tep.tgz                  # Kho tệp đính kèm (volume ioc-api-tep)
│       ├── khoa-giai-ma.tgz         # Khóa Data Protection giải mã dữ liệu
│       ├── so-dong.tsv              # Thống kê số dòng đối chiếu (908 bảng)
│       └── README.txt               # Hướng dẫn gốc từ máy xuất
├── docs/                            # Tài liệu dự án & đặc tả kỹ thuật
│   ├── database_architecture.md     # Đặc tả chi tiết kiến trúc CSDL, 18 schemas & 908 bảng
│   ├── context_promt.md             # Tổng quan bối cảnh & yêu cầu nghiệp vụ DE
│   ├── de_roadmap.md                # Lộ trình kỹ thuật dữ liệu, DBT & Data Quality
│   ├── dwh-pipeline-guide.md        # Hướng dẫn DWH raw/silver/gold (dbt + Postgres), vận hành & DQ
│   ├── external-sources-guide.md    # Thêm nguồn CSV/Excel/DB khác: hợp đồng dữ liệu, adapter, kiểm thử
│   ├── schema-public-chi-tiet.md    # Chi tiết schema public
│   ├── schema-cac-nhom-chi-tiet.md  # Chi tiết 17 schema còn lại
│   ├── runbook_uat_restore.md       # Sổ tay hướng dẫn khôi phục dữ liệu lên UAT
│   └── original_prompt.txt          # Ghi chú yêu cầu gốc
├── scripts/                         # Bộ công cụ & kịch bản tự động hóa
│   ├── dump_explorer.py             # CLI khám phá, đọc DDL, preview & trích xuất data từ dump
│   ├── check_checksums.sh           # Script kiểm tra mã băm SHA256 các file backup
│   ├── restore_uat_db.sh            # Script tự động hóa khôi phục CSDL
│   └── post_restore_sanitize.sql    # Script SQL khử liên kết production và tắt SSO
└── src/                             # Mã nguồn ứng dụng & pipeline
    ├── data_loader/                 # Module kéo & thu thập dữ liệu nhập liệu từ Web
    │   └── README.md
    └── dbt/                         # Dự án DBT biến đổi & kiểm tra chất lượng dữ liệu
        └── README.md
```

---

## 2. Bắt Đầu Nhanh (Quick Start)

### 2.1. Kiểm tra tính toàn vẹn gói sao lưu
Trước khi triển khai hoặc nạp dữ liệu vào CSDL, hãy chạy script kiểm tra SHA256:
```bash
./scripts/check_checksums.sh
```

### 2.2. Khôi phục dữ liệu lên PostgreSQL UAT (PostgreSQL 18+)
Chi tiết đầy đủ các bước thực hiện xem tại [runbook_uat_restore.md](file:///home/thanh/UAT_cmc/docs/runbook_uat_restore.md).

Chạy script tự động:
```bash
# Thiết lập biến kết nối (nếu khác localhost)
export PG_HOST="localhost"
export PG_PORT="5433"
export PG_USER="postgres"

./scripts/restore_uat_db.sh
```

---

## 3. Quy Tắc An Toàn Dữ Liệu UAT

> [!WARNING]
> Môi trường UAT tuyệt đối không được ghi hoặc đồng bộ dữ liệu sang môi trường Production (máy thật).
> - Đảm bảo cấu hình biến môi trường API: `OrgSync__Enabled=false`.
> - Luôn chạy script [post_restore_sanitize.sql](file:///home/thanh/UAT_cmc/scripts/post_restore_sanitize.sql) sau khi nạp dump để tắt SSO thật và rà soát nguồn liên kết ngoài.
> - Không commit các tệp `*.dump`, `*.tgz` hoặc khóa bí mật lên Git repository.

---

## 4. Kế Hoạch Nhiệm Vụ Data Engineering (DE)

1. **Web Tra cứu & Nhập liệu**:
   - Dựng và hoàn thiện giao diện nhập liệu từ người dùng.
   - Lưu trữ dữ liệu thô vào tầng Staging và đồng bộ tức thời lên Dashboard.
2. **Tích hợp & Pipeline DBT**:
   - Kết hợp nguồn dữ liệu nhập liệu với CSDL lõi PostgreSQL (các bảng báo cáo, biểu mẫu, đơn vị).
   - Thiết kế các mô hình `staging`, `intermediate`, `marts`.
3. **Data Quality & Monitoring**:
   - Xây dựng bộ test kiểm tra tính hợp lệ dữ liệu tự động.
   - Giám sát luồng dữ liệu định kỳ.

Chi tiết xem tại [de_roadmap.md](file:///home/thanh/UAT_cmc/docs/de_roadmap.md) và [context_promt.md](file:///home/thanh/UAT_cmc/docs/context_promt.md).
