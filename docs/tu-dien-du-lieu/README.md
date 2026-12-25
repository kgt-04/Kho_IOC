# Từ điển dữ liệu (sinh tự động)

Thư mục này do `scripts/tools/gen-tu-dien-du-lieu.py` ghi đè mỗi lần chạy. **Đừng sửa tay các file bên dưới**: sửa mô tả ở nguồn rồi sinh lại (xem `docs/10-tu-dien-du-lieu.md`).

| File | Nội dung |
|---|---|
| `tong-quan.md` | độ phủ mô tả theo tầng, 30 bảng thiếu mô tả nhất, sổ cột cá nhân đã loại |
| `raw.md` | tầng raw, chỉ cấp bảng (nhóm nguồn, số cột, mô tả, nguồn) |
| `silver.md`, `dwh.md`, `mart.md`, `dq.md` | từng bảng: mô tả, nguồn trực tiếp, cột (kiểu, mô tả, test, cờ cá nhân) |
| `tu-dien-du-lieu.xlsx` | cùng nội dung ở dạng lọc được: sheet `Tổng quan`, `Bảng`, `Cột`, `Độ phủ mô tả`, `Sổ PII` |

Cách đọc nhanh: tìm bảng ở sheet `Bảng` (cột "Nguồn trực tiếp" cho biết bảng cha), rồi lọc sheet `Cột` theo schema và bảng. Ô "Mô tả" trống là chưa có mô tả.