# Kế hoạch tiếp theo: gateway + tool thu thập, backup, chốt demo

Trạng thái: **đề xuất, chờ duyệt**. Lập 03/12/2026. Sơ đồ: `docs/architecture/diagrams/kien-truc-tong-quat.png`.

## Hiện thiếu so với kiến trúc
| Khối | Có | Thiếu |
|---|---|---|
| Gateway | Nginx proxy API (nhật ký); MediaMTX chạy riêng | API nhận file; khóa/quyền theo tool; thu hồi; nhật ký chung; hộp inbox; cách ly file lạ; TLS công khai |
| Tool thu thập | – | Toàn bộ |

## Các pha (làm theo thứ tự)
| Pha | Việc | Xong khi | Phụ thuộc |
|---|---|---|---|
| 0 | Nối OpenMetadata (đang chạy) | Lineage nguồn→mart xem được trên UI | – |
| 1 | Chốt bản demo: `demo_e2e` chạy lại, cập nhật sơ đồ/doc, commit | e2e xanh trên UI; có commit mốc | Pha 0 |
| 2a | **Cổng nhận file**: dịch vụ nhỏ (FastAPI) sau Nginx: token theo đơn vị, tạo/thu hồi bằng lệnh, giới hạn loại/dung lượng, sha256, ghi `inbox/<đơn vị>/<ngày>/` trên S3, nhật ký, cách ly file không khớp mẫu | Gửi bằng `curl`: đúng token nhận, sai/thu hồi bị chặn, file lạ vào cách ly | Duyệt thiết kế; RAM ~128 MB |
| 2b | **Nối vào pipeline**: Airflow thấy file mới ở inbox → nạp theo lô đủ bộ → raw → mart; kiểm mã biểu/đơn vị; file chỉ đi một đường lên mart | Gửi 1 bộ file → lên mart; bộ thiếu/sai bị chặn, có lý do | 2a |
| 2c | **Tool thu thập** (app Windows): kích hoạt bằng mã, chọn thư mục, quét/gửi, thử lại khi mất mạng, xem kết quả nhận/từ chối | Máy Windows thật gửi được vào cổng | 2a; địa chỉ máy đó gọi tới được |
| 3 | **Backup**: lịch tự chạy, thêm TimescaleDB/`.env`/chứng chỉ, bản sao ngoài máy, diễn tập khôi phục | Khôi phục thử ra container tạm, số dòng khớp | Trả lời RPO/RTO/nơi lưu |
| 4 | Chuẩn production: máy ≥32 GB, đổi mật khẩu mặc định, đóng cổng 5433, TLS thật, cảnh báo gửi ra ngoài | Checklist đạt | Hạ tầng cấp |

Demo cho leader sau pha 2b: file đi từ `curl`/tool → cổng → raw → mart, thu hồi khóa thì bị chặn.

## Rủi ro
- Máy 10 GB: thêm dịch vụ phải giới hạn RAM; có thể phải tắt bớt khi demo.
- Tool trên máy cán bộ: antivirus/quyền cài đặt, cập nhật phiên bản, lộ mã kích hoạt (phải thu hồi được).
- Chưa có file thật: mẫu và luật kiểm là giả định.

## Cần chốt
1. Production dùng WSO2 sẵn có hay cổng tự dựng? (Có WSO2 thì cổng nhận file đứng sau WSO2.)
2. App Windows có giao diện, hay chạy ngầm theo lịch?
3. Máy cán bộ gọi tới cổng qua đâu (internet, VPN, mạng nội bộ tỉnh)? Có tên miền/chứng chỉ không?
4. Có vài file thật của sở không?
5. Backup: mất tối đa bao nhiêu dữ liệu, khôi phục trong bao lâu, để ở đâu, giữ bao lâu?
