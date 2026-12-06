# Kết nối camera RTSP — hiện trạng, bằng chứng lỗi, checklist double-check

> Cập nhật 02/12/2026 10:50 (giờ VN). **KẾT LUẬN: camera tốt; mạng CMC (IP 101.99.12.144) bị chặn/can thiệp. Từ mạng 4G (IP 27.68.86.14) cả 6 camera kéo được.**
> (Bản gốc 10:36 bên dưới vẫn đúng cho trường hợp chạy từ mạng CMC.) Mục đích: cùng người hỗ trợ phía camera kiểm tra lại từng bước.
> **Không chứa mật khẩu.** Mật khẩu chỉ nằm trong `.env` (gitignored).

## 1. Hệ thống đang làm gì

Xem hình trực tiếp 6 camera Lào Cai (Kim Tân 1–4 = `kt1..kt4`, Cốc Lếu 1–2 = `cl1, cl2`) trên trang HTML IoT (`:8800`). Chỉ XEM, không ghi hình, không đổi cấu hình camera.

```
Camera --RTSP/TCP--> MediaMTX (kéo khi có người xem) --HLS :8888--> Trình duyệt (hls.js)
                       (máy chủ của mình, IP công cộng 101.99.12.144)
```

- Trình duyệt không phát được RTSP → MediaMTX kéo RTSP rồi phát lại HLS.
- Mỗi camera tối đa **1 kết nối** (`sourceOnDemand`: chỉ kéo khi có người xem, ngắt sau 20 s không ai xem).
- Giao vận RTSP: **TCP** (không dùng UDP).
- Luồng đã từng kéo được: H.265, 2560x1440, 25 fps, ~1,5–1,9 Mbps (kt1 có thêm âm thanh G.711).

## 2. Danh sách camera mục tiêu

| Tên | Địa chỉ (DDNS : cổng) | IP phân giải hôm nay | Từng kéo được? |
|---|---|---|---|
| kt1 | `cmckimtanlaocai.cameraddns.net:1555` | 171.228.220.204 | Có (02:44 02/12) |
| kt2 | cùng host, cổng 1556 | 171.228.220.204 | Có (trước đó) |
| kt3 | cùng host, cổng 1558 | 171.228.220.204 | Chưa |
| kt4 | cùng host, cổng 1559 | 171.228.220.204 | Chưa |
| cl1 | `cmccllaocai.cameraddns.net:8558` | 171.228.207.232 | Chưa |
| cl2 | host riêng, cổng 8558 | 171.228.203.143 | Chưa |
| ty1–ty3 (Trấn Yên) | CHƯA có IP/tên miền | — | — |

Đường dẫn luồng RTSP (phần sau `host:cổng`): **hiện chưa có**, đang dùng `/` (mặc định). Cần người quản trị cung cấp.

## 3. Lỗi gặp phải (bằng chứng)

Chạy lúc 10:18–10:21 và 10:35, 02/12/2026, từ IP công cộng **101.99.12.144** (AS45903 CMC Telecom):

| Bước | Kết quả cả 6 camera |
|---|---|
| DNS | Thành công |
| TCP connect tới cổng RTSP | **Thành công** (0,1–0,5 s) |
| RTSP `OPTIONS` (không cần mật khẩu) | **Không có phản hồi** sau 12–60 s |
| `DESCRIBE` có xác thực | Không tới được bước này |
| MediaMTX | `[RTSP source] request timed out` → HLS HTTP 500 |

Số đo mức gói tin (agent chẩn đoán, `ss -tin`):
- Nhận SYN-ACK, nhưng **dữ liệu mình gửi bị retransmit và gần như không được ACK** (kể cả gói 58 byte).
- Gửi thử một gói dạng HTTP lên cổng RTSP thì **nhận RST** từ phía kia → có thiết bị phía camera/mạng can thiệp theo nội dung hoặc theo phiên (tường lửa, anti-flood, NVR giới hạn phiên).
- Cổng khác trên cùng IP (1, 1557, 1560, 554, 80, 9999) **timeout (bị lọc)** → cổng RTSP đang mở thật.
- ICMP ping thông (RTT 37–82 ms).
- Giống hệt khi chạy từ host WSL, container bridge và `--network host`.
- 12 lần dò tuần tự (1 kết nối/lần, cách 60 s, 10:16–10:30): **không camera nào hồi phục**.

Diễn biến: 02:44 kt1 kéo được bình thường → sau đó mình thử kéo song song 6 luồng + MediaMTX tự thử lại nhiều lần → từ đó cả 6 camera im lặng.

### Đã loại trừ phía mình
DNS · MTU/MSS (WSL có MTU 1200 nhưng gói 58 byte vẫn không được ACK) · TCP so với UDP · cấu hình MediaMTX · URL/mật khẩu (OPTIONS không cần mật khẩu) · tiến trình khác trên máy giữ phiên (stack cũ `~/camera_360` không chạy).

### Giả thuyết còn lại (cần phía camera xác nhận)
1. **IP 101.99.12.144 bị chặn tạm** (anti-flood) sau đợt kéo song song.
2. Camera/NVR **hết slot phiên RTSP** (phiên mồ côi chưa được giải phóng).
3. Thiết bị/camera **treo**, cần khởi động lại.
4. Mạng CMC đổi chính sách egress (ít khả năng).

## 3b. Kết quả đối chứng từ mạng 4G (10:46–10:49, 02/12/2026)

IP công cộng 27.68.86.14 (4G cá nhân), cùng script, cùng 6 camera:

| Camera | TCP | OPTIONS | DESCRIBE | Codec | Kết luận |
|---|---|---|---|---|---|
| kt1–kt4, cl1, cl2 | 0,05–0,6 s | 200 OK (0,05–0,3 s) | 200 OK | H265 (kt1 thêm PCMU/G.711) | **OK_KÉO_ĐƯỢC 6/6** |

- MediaMTX cũng kéo đủ 6 camera qua HLS: HTTP 200 trong 4,4–7 s, log `stream is available and online`.
- Trang `/api/cameras?probe=1` báo `online` cho 6 camera Lào Cai.
- Vậy: **camera, tài khoản, đường dẫn luồng (không cần path), cấu hình MediaMTX đều đúng**. Cùng thời điểm từ mạng CMC (IP 101.99.12.144): TCP nối được nhưng OPTIONS im lặng (mục 3).
- Kết luận: **thiết bị mạng giữa máy mình và camera (tường lửa/proxy CMC, hoặc allowlist/anti-flood của phía camera đối với IP 101.99.12.144) đang chặn RTSP**. Cần: (a) bộ phận mạng CMC mở cổng RTSP ra Internet (1555/1556/1558/1559/8558) hoặc (b) phía camera thêm IP 101.99.12.144 vào danh sách cho phép / gỡ chặn; hoặc (c) triển khai MediaMTX ở nơi có đường ra camera (VPS, mạng khác).
- Ghi chú: script bản đầu báo 401 vì gửi lại xác thực trên kết nối mới (camera gắn nonce với kết nối); đã sửa gửi cùng kết nối.

## 4. Cách chạy lại kiểm tra (cùng người hỗ trợ)

Script: `scripts/tools/test-camera-rtsp.py` (chỉ dùng thư viện chuẩn Python 3; mỗi lần 1 kết nối, tuần tự; không in mật khẩu).

```bash
cd /home/thanh/UAT_cmc
python3 scripts/tools/test-camera-rtsp.py --gap 20 --timeout 12 | tee bang-chung-camera.txt   # cả 6 camera
python3 scripts/tools/test-camera-rtsp.py --only kt1                                        # một camera
python3 scripts/tools/test-camera-rtsp.py --only kt1 --path /Streaming/Channels/101         # chỉ khi cần đường dẫn luồng (hiện KHÔNG cần)
```

Đọc kết quả (cột `=>`):

| Kết luận | Nghĩa | Việc kế tiếp |
|---|---|---|
| `DNS_LỖI` | Tên miền DDNS không phân giải | Kiểm tra DDNS phía camera |
| `CỔNG_ĐÓNG/BỊ_CHẶN` | TCP không nối được | Cổng/IP bị chặn hoặc camera tắt |
| `TCP_MỞ_NHƯNG_RTSP_IM` | **Tình trạng hiện tại** | Hỏi giới hạn phiên / chặn IP / khởi động lại |
| `SAI_TÀI_KHOẢN/MẬT_KHẨU` | Camera trả 401 | Kiểm tra tài khoản, có thể bị khóa tạm |
| `SAI_ĐƯỜNG_DẪN_LUỒNG` | Camera trả 404 | Xin đường dẫn luồng đúng |
| `OK_KÉO_ĐƯỢC` | Kéo được, in codec | Bật MediaMTX |

Kiểm tra tay (không cần script), thay `<host>`/`<cổng>`:
```bash
nc -vz <host> <cổng>                         # TCP mở?
printf 'OPTIONS rtsp://<host>:<cổng>/ RTSP/1.0\r\nCSeq: 1\r\n\r\n' | nc -w 10 <host> <cổng>   # phải trả "RTSP/1.0 200 OK"
```
Hoặc mở bằng VLC: Media → Open Network Stream → `rtsp://<tài khoản>@<host>:<cổng>/<đường dẫn>` (nhập mật khẩu trong hộp thoại).

## 5. Checklist double-check cùng người hỗ trợ

Phía camera/NVR/router (người quản trị trả lời):
- [ ] Thiết bị là camera trực tiếp hay NVR/DVR? Hãng/model? Cổng 1555/1556/1558/1559 là các kênh của cùng một đầu ghi?
- [ ] Đường dẫn luồng RTSP chính và phụ của từng camera (ví dụ `/Streaming/Channels/101`, `/cam/realmonitor?channel=1&subtype=0`).
- [ ] Số phiên RTSP đồng thời tối đa; hiện có app/người/VMS nào đang giữ phiên?
- [ ] Có danh sách IP cho phép hoặc tự chặn IP (anti-flood)? IP `101.99.12.144` có đang bị chặn? Nếu cần, thêm vào danh sách cho phép.
- [ ] Khởi động lại/kiểm tra tình trạng camera và đầu ghi (nhận TCP nhưng không đáp RTSP).
- [ ] Chuẩn nén: H.265 hay H.264? Có luồng phụ H.264 độ phân giải thấp để xem trên web?
- [ ] Tài khoản được cấp có quyền xem trực tiếp (RTSP)? Nên có tài khoản chỉ-đọc riêng.
- [ ] DDNS/IP tĩnh: tần suất đổi IP, cách báo khi đổi.
- [ ] Trấn Yên (ty1–ty3): IP/tên miền cố định, cổng, đường dẫn luồng.

Phía mình (người triển khai):
- [ ] Chạy script từ **mạng khác** (hotspot điện thoại) để phân biệt chặn IP nguồn với camera treo.
- [ ] Sau khi camera trả lời lại: kiểm tra TUẦN TỰ từng camera bằng script, rồi mới bật `ioc-mediamtx`.
- [ ] Không kéo song song 6 luồng khi khởi động; chấp nhận timeout dài (30 s).

## 6. Sau khi camera trả lời lại

```bash
docker compose --profile iot up -d mediamtx        # bật MediaMTX
curl -sL -o /dev/null -w '%{http_code}\n' http://localhost:8888/kt1/index.m3u8   # mong 200
```
Mở trang `http://localhost:8800` (Ctrl+F5) → mục Camera → chọn camera; nút "Kiểm tra kết nối" gọi `/api/cameras?probe=1`.
Nếu camera chỉ có H.265 mà trình duyệt không phát được: dùng luồng phụ H.264 hoặc Chrome/Edge bản có hỗ trợ HEVC.

## 7. Vị trí code liên quan

| Việc | File |
|---|---|
| Kiểm tra từng camera | `scripts/tools/test-camera-rtsp.py` |
| Cấu hình MediaMTX (TCP, on-demand, timeout) | `infra/mediamtx/mediamtx.yml` |
| Khai báo camera (từ `.env`) | `docker-compose.yml`, service `mediamtx` |
| Biến địa chỉ/tài khoản | `.env` (`CAM_*`, không vào git) |
| API + giao diện | `src/iot_station/pipeline/viewer/{cameras_api.py,static/camera.js,static/cameras.json}` |
| Kiến trúc/ADR | `docs/adr/adr-003-superset-html-iot-no-grafana.md` (mục 10b) · `plans/261201-1002-lakehouse-target-architecture/reports/phase-17-camera-live-view-results.md` |

## 8. Bảo mật

- Camera mở thẳng Internet, mật khẩu đã từng hiện trong ảnh chụp màn hình và một lần trong log phiên làm việc → **đổi mật khẩu** khi phía camera xử lý xong, dùng tài khoản chỉ-đọc.
- Khuyến nghị: danh sách IP cho phép (chỉ IP công cộng máy chủ) hoặc VPN/NVR; đóng cổng RTSP công khai.
- Không dán mật khẩu vào tin nhắn/email/ticket; gửi qua kênh riêng khi cần.

## Câu hỏi chưa giải quyết
1. Camera hồi phục sau bao lâu nếu là khóa tạm? (chưa thấy mốc mở khóa sau >14 phút)
2. Phía Lào Cai có allowlist/anti-flood theo IP nguồn không, ai quản trị?
3. Đường dẫn luồng phụ H.264 của từng hãng/model?
4. Có cần lưới ảnh chụp nhanh (snapshot) trên trang không? (cần thêm ffmpeg)
