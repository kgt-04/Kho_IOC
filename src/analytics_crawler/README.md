# Crawler analytics.laocai.gov.vn (CHỈ ĐỌC)

Rule: không thêm/sửa/xóa dữ liệu. Client chỉ gọi các endpoint đọc trong `config.ENDPOINTS`.

## Chạy
    pip install -r requirements.txt
    cp .env.example .env     # điền CRAWL_TOKEN (xem hướng dẫn trong file)
    python main.py --db <id|tên> --with-rows     # lấy 1 CSDL (thêm --force để crawl lại)
    python main.py --with-rows                   # toàn bộ (resume tự động)
    python validate.py                           # báo cáo data/report.csv

Token hết hạn sau ~8h: lấy token mới, chạy lại, tool tiếp tục từ checkpoint.
Output: data/crawl.sqlite (metadata + checkpoint), data/raw/db/<id>/... (JSON/JSONL).

Mỗi CSDL có `data/raw/db/<id>/summary.json`: status = OK | EMPTY (0 bảng) | EMPTY_TABLES (0 dòng) | MISMATCH | PARTIAL.

## UI (log, jobs, trạng thái)
    python -m web.server            # mở http://127.0.0.1:8765  (chỉ bind localhost)
- Tổng quan: số liệu, phân bố trạng thái, hạn token, nút crawl toàn bộ (resume).
- Jobs: tiến độ, tốc độ, ETA, CSDL đang xử lý, log từng bước (start/info/tables/schema/rows/result) có lọc.
- CSDL: tìm theo tên/id, xem bảng, xem thử 20 dòng, nút crawl 1 CSDL.
Dữ liệu job/log: `data/jobs.sqlite`; stderr từng job: `logs/<job_id>.log`. CLI cũng tự ghi job (xem được trên UI).
Token (JWT) hết ~8h: job dừng với `auth_error`; cập nhật CRAWL_TOKEN trong .env rồi chạy lại.

## Lưu trữ & dọn dữ liệu
- `--store full|gzip|none` (hoặc `STORAGE_MODE` trong .env; UI có ô chọn). `none` = stream dòng để đếm và đối chiếu
  với giao diện nhưng không ghi file → không tốn đĩa. `ROWS_DIR` đưa dòng dữ liệu sang ổ khác.
- Chốt chặn: job tự dừng khi ổ trống < `MIN_FREE_GB` hoặc ghi >= `MAX_DATA_GB`.
- Xoá: `python purge.py --yes` (tất cả) | `--db ID` | `--rows-only` (chỉ file dòng). UI: nút trong trang CSDL.
- Xem dữ liệu CSDL trên UI: theo trang (tối đa 200 dòng/lần, ô dài bị cắt 300 ký tự). Có file thì đọc file,
  không thì lấy trực tiếp từ site (chỉ đọc, không ghi đĩa; dùng được cả khi CSDL chưa crawl).

## Token hết hạn khi chạy dài
Gặp 401, job chuyển `waiting_token` (tạm dừng, không mất tiến độ) và đọc lại .env mỗi 30s. Dán token mới bằng
nút "Đổi token" trên UI (hoặc sửa .env) → job tự chạy tiếp. 

## Tự làm mới token (chạy dài không cần người)
Cấu hình `CRAWL_REFRESH_TOKEN` + `CRAWL_USERNAME` (hoặc nút "Tự động token" trên UI). Tool gọi
`GET /api/user-app/auth/authenticate/{user}/refresh-token` (header `X-Refresh-Token`, theo code web app) khi token còn
< 10 phút hoặc gặp 401; refresh token xoay vòng nên được ghi lại vào .env ngay, có khoá file giữa các tiến trình.
Lỗi refresh -> quay về chế độ `waiting_token` (chờ dán token tay). Chưa kiểm chứng với site thật.
