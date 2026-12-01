# Hướng Dẫn Khôi Phục Dữ Liệu IOC Lào Cai Trên UAT

Tài liệu hướng dẫn triển khai gói dữ liệu IOC Lào Cai xuất ngày 26/11/2026 vào môi trường UAT.

---

## 1. Thành phần gói dữ liệu (`backups/ioc-uat-20261126/`)

| Tên tệp | Mô tả |
| :--- | :--- |
| `ioc_laocai.dump` | Dump CSDL PostgreSQL (`pg_dump -Fc`) toàn bộ schema `ioc_laocai` |
| `vai-tro.sql` | Các vai trò (roles) trong PostgreSQL (không kèm mật khẩu) |
| `tep.tgz` | Volume tệp đính kèm (`ioc-api-tep`, mount tại `/var/lib/ioc/tep`, owner `0:0`) |
| `khoa-giai-ma.tgz` | Volume khóa Data Protection (`ioc-api-keys`, mount tại `/app/keys`, owner `1654:1654`) |
| `so-dong.tsv` | Số dòng đối chiếu các bảng chính (908 bảng) |
| `SHA256SUMS` | Mã băm kiểm tra tính toàn vẹn của gói sao lưu |

> [!CAUTION]
> **DỮ LIỆU NHẠY CẢM**: Gói chứa tài khoản, số điện thoại, CCCD mã hóa và khóa giải mã cấu hình. Cần bảo mật tuyệt đối, không commit lên public git và xóa bản sao tạm sau khi hoàn thành khôi phục trên UAT.

---

## 2. Kiểm tra tính toàn vẹn trước khi nạp

Chạy script kiểm tra SHA256:
```bash
./scripts/tools/check_checksums.sh
# Hoặc thủ công:
cd backups/ioc-uat-20261126 && sha256sum -c SHA256SUMS
```

---

## 3. Quy trình nạp dữ liệu vào PostgreSQL UAT (PostgreSQL 18+)

> [!IMPORTANT]
> Dừng các dịch vụ `ioc-laocai-api` và `ioc-laocai-web` trước khi nạp dữ liệu.

### Bước 1: Tạo vai trò người dùng (Roles)
```bash
psql -h <PG_HOST> -U postgres -d postgres -f backups/ioc-uat-20261126/vai-tro.sql
```
*(Nếu gặp thông báo `role "postgres" already exists`, có thể an tâm bỏ qua).*

### Bước 2: Đặt mật khẩu khớp chuỗi kết nối UAT
```sql
ALTER ROLE ioc_app WITH PASSWORD '<mat_khau_moi>';
ALTER ROLE ioc_migrate WITH PASSWORD '<mat_khau_moi>';
ALTER ROLE ioc_kho_ro WITH PASSWORD '<mat_khau_moi>';
```

### Bước 3: Khôi phục CSDL
```bash
pg_restore -h <PG_HOST> -U postgres -d postgres --clean --if-exists --create backups/ioc-uat-20261126/ioc_laocai.dump
```

*Nếu chạy trên Kubernetes / k3s (như máy 18):*
```bash
k3s kubectl -n ioc exec -i ioc-laocai-postgres-0 -- psql -U postgres -d postgres < backups/ioc-uat-20261126/vai-tro.sql
k3s kubectl -n ioc exec -i ioc-laocai-postgres-0 -- pg_restore -U postgres -d postgres --clean --if-exists --create < backups/ioc-uat-20261126/ioc_laocai.dump
```

### Bước 4: Giải nén kho tệp & khóa giải mã vào Volume
```bash
# Giải nén kho tệp đính kèm (giữ đúng owner 0:0):
tar -xzpf backups/ioc-uat-20261126/tep.tgz --numeric-owner -C <thu_muc_volume_ioc-api-tep>

# Giải nén khóa giải mã Data Protection (giữ đúng owner 1654:1654):
tar -xzpf backups/ioc-uat-20261126/khoa-giai-ma.tgz --numeric-owner -C <thu_muc_volume_ioc-api-keys>
```

---

## 4. Các bước cấu hình an toàn (Tránh UAT ghi/đồng bộ sang Production)

1. **Biến môi trường API**:
   - Đặt `OrgSync__Enabled=false`.
   - Tuyệt đối không sao chép biến môi trường `OrgSync__*` của môi trường thật.
2. **Khóa liên kết ngoài trong CSDL**:
   Chạy script khử liên kết:
   ```bash
   psql -h <PG_HOST> -U postgres -d ioc_laocai -f scripts/ops/post_restore_sanitize.sql
   ```
   Hoặc chạy trực tiếp trong Postgres:
   ```sql
   UPDATE public.platform_setting SET value = 'false' WHERE key LIKE 'sso%.enabled';
   ```
   Kiểm tra và xóa các dòng trỏ về môi trường thật trong `public.report_datasource` và `public.report_form_target`.

3. **Khởi động dịch vụ**:
   Bật lại `ioc-laocai-api` và `ioc-laocai-web`.
