# Runbook: nạp file, ingest-api và Gateway Nginx

Phần tiếp của [05-nap-file-va-gateway-chi-tiet.md](05-nap-file-va-gateway-chi-tiet.md). Các tham chiếu mục A, B, C trỏ về file đó.

## D1. File bị từ chối

Dấu hiệu: tool in `rejected`/`quarantined`, hoặc `ingest_files_<nguồn>` task `load_files` đỏ.

1. Xác định ở tầng nào:
   - Tool/cổng từ chối (mã 400/413/415/422 khi gửi): xem `reason`; chi tiết lịch sử `GET /ingest/v1/history` hoặc `data/ingest/access.log.jsonl`:
     ```bash
     grep '"source": "demo"' data/ingest/access.log.jsonl | tail -20
     ```
     - 422 `quarantined`: tên file không đúng tên trong hợp đồng (phân biệt hoa thường). Xem `ls data/ingest/quarantine/<nguồn>/`; đổi tên file đúng rồi gửi lại.
     - 422 sha256/cắt: gửi lại (tool tự thử lại).
     - 413: file > `INGEST_MAX_MB` (20).
   - Loader từ chối (cổng đã nhận): đọc lý do ở nhật ký:
     ```sql
     select logged_at, entity, file, status, message from iceberg.gov.ingest_log
     where source = '<nguồn>' and status in ('rejected','recon_fail') order by logged_at desc limit 10;
     ```
     Mẫu thông điệp: `thiếu cột bắt buộc: x (có: ...)`, `dòng 3: 'period'='abc' không phải date`, `'x' bắt buộc nhưng rỗng`.
2. Sửa file (hoặc hợp đồng nếu hợp đồng sai) rồi gửi cả bộ lại qua tool: inbox đổi -> sensor thấy trong khoảng 60 giây -> nạp lại. Hồi cứu: raw cũ vẫn nguyên với thực thể bị từ chối; thực thể hợp lệ đã được thay (A3).
3. Nếu file lỗi mà không có dòng `ingest_log` và task `load_files` fail với `UnicodeDecodeError`/`KeyError`: xem log task, kiểm mã hóa UTF-8 và tên sheet.
4. Muốn nạp lại nguyên bộ dù sha256 trùng: `load_files.py --source <nguồn> --purge` rồi để DAG nạp lại (xóa Variable `inbox_fp_<nguồn>` để sensor đạt ngay). Lưu ý `--purge` xóa luôn dữ liệu raw hiện có, dbt sẽ rỗng cho tới khi nạp lại.

## D2. Sensor kẹt

Hiểu bình thường: sensor `reschedule` tối đa 3600 giây rồi `skipped` (run ~1 giờ nhưng trạng thái `success`). Run `running` hơn 1 giờ là bất thường.

Quan sát: run `scheduled__2026-12-17T11:37:21` ở trạng thái `failed`, task `wait_inbox_change` kết thúc `failed` lúc 2026-12-21 01:55 (khoảng 4 ngày sau khi bắt đầu), `load_files`, `dbt_build_downstream` là `upstream_failed`. Tổng quan: `list-runs` đếm khoảng 191 `success`, 34 `failed`, 1 `running` (chưa kiểm hết nguyên nhân, chưa xác minh).

Quy trình:
1. `docker exec ioc-airflow airflow dags list-runs ingest_files_<nguồn>`; xem run `running` đã chạy bao lâu.
2. Xem trạng thái task: `airflow tasks states-for-dag-run <dag> "<run_id>" -o plain`.
3. Kiểm DAG không bị pause: `airflow dags details <dag>` (`is_paused`).
4. Kiểm inbox có file và dấu vân tay có đổi so với Variable:
   ```bash
   ls -l --time-style=full-iso data/inbox/<nguồn>
   docker exec ioc-airflow airflow variables get inbox_fp_<nguồn>
   ```
   Variable bằng dấu vân tay hiện tại nghĩa là sensor coi "đã xử lý"; file bị loader từ chối trước đó sẽ không tự chạy lại (sensor ghi Variable trước khi nạp). Muốn chạy lại: sửa/gửi lại file (đổi tên, kích thước hoặc mtime) hoặc `airflow variables delete inbox_fp_<nguồn>`.
5. Run kẹt thật (running quá lâu, scheduler/worker khởi động lại): đánh dấu failed/clear run để `@continuous` bắt đầu run mới. Dùng giao diện Airflow hoặc `airflow tasks clear` (chưa chạy thử; không thử trong lần viết này).
6. dbt kẹt: pool `dbt_heavy` chỉ 2 slot, xem task khác đang giữ (UI Admin -> Pools).

## D3. Chứng chỉ hết hạn / thêm tên máy

1. Kiểm hạn:
   ```bash
   openssl x509 -enddate -subject -noout -in infra/gateway/secrets/server.crt
   openssl x509 -ext subjectAltName -noout -in infra/gateway/secrets/server.crt
   ```
   Hiện tại `server.crt` hết hạn 2029-03-15, `ca.crt` 2036-12-08.
2. Cấp lại cert máy chủ (CA giữ nguyên nên máy đơn vị không phải cài lại): chạy lại script với ĐỦ tên/IP cần thiết (script cấp lại cert từ đầu, không nhớ SAN cũ):
   ```bash
   bash scripts/setup/generate-gateway-certs.sh ioc.laocai.local 10.1.2.3
   docker compose --profile lakehouse up -d --no-deps gateway     # hoặc nginx -t && nginx -s reload
   bash scripts/tests/test-gateway.sh
   ```
3. Mật khẩu `ioc` giữ nguyên (đọc lại từ `.env`), `htpasswd` được ghi lại.
4. CA hết hạn hoặc lộ `ca.key`: xóa `ca.key`, `ca.crt` rồi chạy lại script, sau đó phát lại `ca.crt` mới cho mọi đơn vị. Không bao giờ gửi `ca.key` hoặc `server.key`.
5. Triệu chứng hết hạn: tool báo `không gửi được tới cổng: certificate has expired`/`SSLError`; HTTP 8090 vẫn chạy.
6. Nếu `enable-https.conf` còn nhưng `server.crt`/`server.key` mất: `nginx -t` lỗi và gateway không khởi động lại được; chạy lại script.

## D4. Đổi hạn mức

1. Sửa `infra/gateway/nginx.conf:56-60` (tốc độ `rate=`, kích thước `zone=...:5m`, `limit_conn`) hoặc `infra/gateway/public-routes.conf` (`burst=` ở `limit_req`) hoặc `snippets/server-common.conf:7` (`limit_conn conn_ip 40`).
2. Áp dụng:
   ```bash
   docker exec ioc-gateway sh -c 'nginx -t && nginx -s reload'
   ```
3. Lưu ý (kiến thức Nginx, chưa thử ở đây): đổi KÍCH THƯỚC của một vùng nhớ chia sẻ đã tồn tại có thể làm reload lỗi; khi đó khởi động lại container gateway (`docker compose --profile lakehouse up -d --no-deps gateway`) trong lúc không ai đang truyền file.
4. Tăng giới hạn file: phải đổi cả `INGEST_MAX_MB` (ingest-api, biến `.env`) lẫn `client_max_body_size 25m` ở `public-routes.conf:8` (giá trị nginx phải lớn hơn).
5. Kiểm lại: `bash scripts/tests/test-gateway.sh` (ca 23, 24). Máy host thấy cùng một IP (C4) nên khi tăng tải thử từ máy chủ hãy tính chung.

## D5. Xem log gateway

```bash
docker logs --since 1h ioc-gateway | grep '"status":4'               # yêu cầu bị từ chối (4xx)
docker logs --since 1h ioc-gateway | grep '"status":429'             # bị hạn mức
docker logs --since 1h ioc-gateway | grep '"status":50'              # lỗi phía sau
docker logs --since 10m ioc-gateway | grep '"path":"/ingest/v1/files"'
docker logs --since 10m ioc-gateway | grep '"type":"tcp"'            # kết nối DB qua stream
docker logs ioc-gateway | grep '<request_id>'                        # truy một yêu cầu theo X-Request-ID
docker exec ioc-gateway wget -qO- http://127.0.0.1:8080/nginx-status # số kết nối
```
Đối chiếu một yêu cầu với ingest-api: lấy `request_id`/thời gian từ log gateway, tìm sự kiện cùng thời điểm trong `data/ingest/access.log.jsonl` (hai nơi dùng định dạng thời gian khác nhau: gateway UTC `+00:00`, ingest-api giờ VN `+07:00`).

Mã thường gặp: 401 (thiếu/sai mã; HTTPS chưa nhập mật khẩu), 403 (mã thu hồi; hoặc IP ngoài dải ở `/iot-partner/`, stream), 405, 413, 429 (xem D4), 502 (ingest-api hoặc mediamtx chưa chạy: `docker ps`, `docker logs ioc-ingest-api`).

## D6. Cấp mã mới / thu hồi nhanh
Xem B3. Thu hồi có hiệu lực ngay (ingest-api đọc `tokens.json` mỗi request). Kiểm: gọi `GET /ingest/v1/me` bằng mã đã thu hồi phải 403.



