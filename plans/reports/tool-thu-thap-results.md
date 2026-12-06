# Kết quả: tool thu thập + cổng nhận file qua gateway (03/12/2026)

## Đã làm
- `src/ingest_api/` (stdlib, `ioc-ingest-api`, mem_limit 128m, đo được ~16 MiB, không mở cổng host).
- `scripts/tools/ingest-token.py` create/list/revoke; `tokens.json` chỉ lưu băm, quyền 0600.
- Gateway: `infra/gateway/public-routes.conf` (/ingest/, /video/); server 8081 mở ra `127.0.0.1:8090`; /iot-partner/ chỉ còn ở :8080 nội bộ.
- `tools/collector/` (core + GUI + CLI + README). Doc: `docs/guides/tool-thu-thap-va-cong-nhan-file.md`.
- compose, .gitignore (`data/ingest/`), .env.example.

## Bằng chứng E2E
| Thử | Kết quả |
|---|---|
| Token sai | CLI exit 2, "mã kích hoạt không đúng" |
| Token thu hồi | 403, exit 2 |
| Thiếu bộ (2/3 file) | staged, exit 1, inbox không đổi; quét lại không gửi lại |
| File lạ `file-la.csv` | quarantined kèm lý do |
| sha sai / `../` / `.exe` | 422 / 400 / 415 |
| 21 MB / 27 MB | 413 (app) / 413 (nginx) |
| Cổng không nghe (:8099) | thử lại rồi exit 2 |
| Đủ bộ (values.xlsx sửa 100 -> 987654) | inbox đổi; DAG ingest_files_demo: load_files + dbt_build_downstream success (16:23-16:26) |
| Trino | raw ext_demo__values sha ff07dfe5…, mart so_lieu_da_duyet kho=demo: 36 dòng, tổng 993404, có 987654 |
| Gửi lại | "Không có file mới" |
| Khôi phục (gửi bản gốc qua tool) | DAG success; raw sha trùng data/samples/demo; mart 36 dòng, tổng 5850, không còn 987654; inbox cmp trùng mẫu |
| Mã trong access.log / log gateway | 0 dòng |
| Sau tạo lại ioc-gateway | poller 200, 0 lỗi; Trino liệt kê được schema/bảng src_ioc; trước đó chỉ có ingest_files_demo (sensor) đang chạy |

Test token đã thu hồi hết; file test trong archive/quarantine đã xóa; còn `data/ingest/tokens.json` (bản ghi thu hồi) và `access.log.jsonl`.

## Chưa đạt / chưa kiểm
- Video: route /video/ tới được MediaMTX (302 cookieCheck, rồi trả lỗi của MediaMTX), nhưng cả 6 camera trả 500 "timed out" ở cả :8090 lẫn :8888 trực tiếp (nguồn RTSP không phản hồi lúc thử). **Chưa xem được hình / segment qua gateway.**
- Trang IoT chưa đổi đường video (cần dựng lại image iot-viewer); hướng dẫn trong doc.
- GUI tkinter: chỉ kiểm cú pháp; WSL không có tkinter. Chưa chạy trên Windows thật. Chưa đóng gói .exe (PyInstaller không đóng gói chéo).
- Chưa có unit test tự động; chưa chạy code-reviewer. Changelog/roadmap chưa cập nhật (ngoài phạm vi file).
- Loader từ chối (sai cột/kiểu) không báo ngược về tool.
- Chưa TLS; chỉ localhost; mã lưu chữ thường trong config người dùng.

## Câu hỏi
- Máy cán bộ thật gọi cổng qua đâu (LAN/VPN/internet)? Cần TLS trước khi mở.
- Cho phép dựng lại iot-viewer để chuyển video sang /video/?
- Camera timeout: mạng/IP camera hiện tại có đổi không?
