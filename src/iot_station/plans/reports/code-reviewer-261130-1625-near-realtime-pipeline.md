# Review pipeline near-realtime (poller/db/viewer/compose/grafana)

SQL injection: không có (mọi truy vấn tham số hóa). Key không bị log. .env nằm trong .gitignore (root), perm 600.

## HIGH
1. viewer/static/app.js:116,126-127,137,139 - XSS lưu trữ. name/code/connection_status/param_name/unit/param_code từ API đối tác chèn thẳng vào innerHTML, `data-code="${s.code}"`, và bindTooltip (Leaflet render HTML). Kịch bản: tên trạm `<img src=x onerror=...>` -> chạy JS trên mọi người xem. Sửa: hàm esc() hoặc tạo DOM bằng textContent/createElement; tooltip dùng DOM node.
2. db/init.sql:145-151 + viewer/app.py:41 - v_latest_measurements = DISTINCT ON quét TOÀN BỘ hypertable measurements (PG16 không có skip-scan). /api/stations gọi mỗi 15s/client; /api/stations/{code} cũng gọi lại toàn bộ. Sau vài tháng: hàng chục triệu dòng -> vài giây/lần, DB quá tải. Sửa: bảng latest_measurements upsert trong repository (hoặc LATERAL theo (station,param) kèm giới hạn thời gian).
3. docker-compose.yml:10-12,52-59 + grafana/provisioning/datasources/postgres.yml - Grafana và viewer dùng DB_USER = POSTGRES_USER (superuser). Anonymous Viewer gọi được /api/ds/query với SQL tùy ý -> đọc mọi thứ; superuser có thể COPY ... TO PROGRAM (RCE trong container db). Cổng chỉ 127.0.0.1 nên giảm rủi ro, nhưng đặt sau reverse proxy là lộ. Sửa: role read-only (SELECT) cho Grafana + viewer, role ghi riêng cho poller; cân nhắc tắt anonymous.
4. db/init.sql:114-129 - không retention/compression. raw_responses lưu full JSON mỗi lần có số đo mới, mãi mãi (vd 100 trạm x 144 lần/ngày x ~5KB ≈ 70MB/ngày ≈ 25GB/năm); measurements/station_status cũng không nén. Sửa: add_retention_policy('raw_responses','30 days'), compression policy cho measurements (segmentby station_code,param_code) sau 7-14 ngày.

## MEDIUM
5. poller/normalize.py:38 + repository.py:31 - value không validate. Chuỗi "N/A"/object -> lỗi cast float8[] -> TOÀN BỘ trạm bị bỏ mỗi chu kỳ (mất mọi chỉ số, chỉ thấy trong last_error). NaN/Infinity (json.loads của Python chấp nhận) lưu được vào DB; sau đó FastAPI JSONResponse (allow_nan=False) lỗi -> /api/stations 500 cho TẤT CẢ trạm. Sửa: ép float + math.isfinite, sai thì None, bỏ qua riêng từng chỉ số; parse_ts bọc try/except từng dòng.
6. poller/main.py:51-75 - không có timeout cả chu kỳ. psycopg.connect không có connect_timeout/statement_timeout: DB treo -> vòng lặp treo mãi, heartbeat không cập nhật (chỉ viewer báo poller cũ). Sửa: connect_timeout=10, `options=-c statement_timeout=15000`, watchdog.
7. main.py:18-31 - N+1 request: mỗi 30s gọi chi tiết TẤT CẢ trạm, 8 luồng, không rate limit tổng. Chu kỳ > 30s thì lặp liên tục (wait tối thiểu 1s); 429 chỉ ngủ trong luồng lẻ, luồng khác vẫn dập. Nguy cơ bị khóa key. Sửa: bỏ qua trạm không đổi (nếu list có latest_measured_at), giới hạn tốc độ chung, giãn nhịp toàn cục khi 429.
8. api_client.py:47 - Retry-After dạng HTTP-date -> int() ValueError, thoát khỏi vòng retry (nếu ở page /stations -> cả chu kỳ hỏng). Sửa: try/except, fallback 5s.
9. main.py:25-26,59 - AuthError (key bị thu hồi): vẫn retry mỗi 30s mãi; các future còn lại của pool.map vẫn chạy 8 luồng đập 401. Sửa: backoff dài (5-10 phút), hủy future.
10. repository.py:32 ON CONFLICT DO NOTHING - đối tác hiệu chỉnh giá trị cùng measured_at thì không bao giờ được cập nhật. Cân nhắc DO UPDATE WHERE value IS DISTINCT FROM EXCLUDED.value (raw_responses khi đó cũng cần ghi).
11. api_client.py:69 - f"/stations/{code}" với code từ API không encode: code chứa `/`, `..`, `?` đổi đường dẫn gọi. Sửa: urllib.parse.quote(code, safe="").
12. db/init.sql:162 + app.py:58 - cagg start_offset 3 ngày: số đo đến muộn >3 ngày (thiết bị offline backfill) không bao giờ vào measurements_hourly -> biểu đồ >72h thiếu. end_offset 1 giờ + materialized_only (TSDB>=2.13) -> giờ hiện tại không có trong biểu đồ >72h (chấp nhận được). Sửa: start_offset lớn hơn / refresh thủ công khi backfill.
13. compose: init.sql chỉ chạy lần đầu (volume pgdata), không có migration; đổi DB_PASSWORD trong .env sau đó không đổi mật khẩu trong DB -> poller/viewer/grafana lỗi auth. DB_PASSWORD chứa @ : / # làm hỏng DATABASE_URL (docker-compose.yml:31,43) - cần URL-encode hoặc dùng biến PG* riêng.

## LOW
14. app.py:30 /api/health công khai trả last_error (có thể chứa chi tiết lỗi nội bộ); app.js:102 gán vào title. Rút gọn.
15. app.py:16-19 mỗi request mở kết nối mới, không pool, không statement_timeout.
16. app.js:143-152 race: đổi trạm/khoảng giờ nhanh, response cũ về sau ghi đè biểu đồ (thiếu token/abort). Marker của trạm biến mất khỏi API không bị xóa.
17. index.html:7,40-41 - Leaflet/Chart.js từ CDN không SRI: rủi ro supply chain. Thêm integrity hoặc tự host.
18. docker-compose.yml:7 image `timescaledb-ha:pg16` không pin phiên bản (pull lại có thể nâng extension ngoài ý muốn); dashboards.yml allowUiUpdates:true nhưng mount :ro (lưu sẽ lỗi); viewer/poller không có healthcheck.
19. main.py:56 - 1 trạm 404 làm ok=False cả chu kỳ -> badge cảnh báo vĩnh viễn. Phân loại lỗi.
20. DB_PASSWORD/PARTNER_KEY hiện qua `docker inspect`/env container (Grafana nhận cả DB_PASSWORD); chấp nhận nếu máy một người dùng, hoặc dùng docker secrets.

## Câu hỏi chưa rõ
- Số trạm thực tế và tần suất cập nhật của đối tác (quyết định #2, #4, #7)? List /stations có kèm latest_measured_at để bỏ qua trạm không đổi không?
- Giới hạn rate-limit chính thức của API đối tác?
- Viewer/Grafana có kế hoạch expose ra Internet/reverse proxy không (nâng #3, #14 lên critical)?
- Có cần ghi đè giá trị khi đối tác hiệu chỉnh (#10)?
