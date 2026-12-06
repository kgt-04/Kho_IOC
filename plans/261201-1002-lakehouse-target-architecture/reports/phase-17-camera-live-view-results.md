# Pha 17 (10b) — Xem camera RTSP trên trang IoT: kết quả (02/12/2026)

## Trạng thái
- Phần server + UI: XONG. Phát hình thực tế: CHƯA xác nhận — từ ~02:50 cả 6 camera Lào Cai không trả lời RTSP (xem dưới).

## Đã làm
- `ioc-mediamtx` trong compose (profile `iot`; bluenviron/mediamtx:1.21.4; mem_limit 256m; 8888/8889/9997/8189udp bind 127.0.0.1). Cấu hình `infra/mediamtx/mediamtx.yml`: rtspTransport tcp, sourceOnDemand yes (start 30s, close after 20s), readTimeout 20s, `hlsAllowOrigins`/`webrtcAllowOrigins` = 127.0.0.1:8800 + localhost:8800, quyền: chỉ read cho mọi nguồn, API/metrics chỉ localhost + 172.16/12, không publish.
- Path kt1-kt4, cl1, cl2 qua biến `MTX_PATHS_<X>_SOURCE` ghép từ .env (mật khẩu không nằm trong file git). ty1-ty3: chưa tạo path (ghi chú cách bật ngay trong docker-compose.yml). `compose config --quiet` hợp lệ (mặc định + profile iot/lakehouse/cdc). Container thử đã xóa.
- Viewer: `cameras_api.py` -> `/api/cameras` (+ `?probe=1` kéo thử từng path, cache 5 s/30 s; trạng thái online/idle/offline/pending; không lộ URL). `static/cameras.json` (6 Lào Cai + 3 Trấn Yên "chờ IP"). hls.js 1.7.4 (phát hành 28/10/2026; npm sha1 khớp) ở `static/libs/hls.min.js`. Image viewer đã dựng lại (có cả bản đồ VN_VIEW của điều phối).
- DOM: `section#camera-panel` > `#cam-stage.cam-stage` (16:9, nền đen) > `video#cam-video` (object-fit contain) + `#cam-overlay`; `.cam-toolbar` (Toàn màn hình = Fullscreen API trên khung, đúp chuột cũng được; Bật/Tắt tiếng; Tải lại; Kiểm tra kết nối); `#cam-list.cam-list` gồm 9 `button.cam-item.st-<trạng thái>`. Có kiểm tra H.265 (MSE hvc1 / HLS gốc) và thông báo gợi ý Edge/Safari/luồng phụ H.264.
- HTTP 200: `/`, camera.js, app.js (có VN_VIEW), style.css, cameras.json, libs/hls.min.js; `/api/cameras` trả 9 camera (6 "idle" + 3 "pending").
- RAM: mediamtx ~18 MiB/256, viewer ~43 MiB/128; máy còn ~2 GB trống.

## Sự cố: manifest HLS trả 500 ("source ... has timed out")
- Lúc 02:44 container chính kéo được kt1 (H265+G711, log "stream is available and online"). Sau đó (sau khi tôi mở cùng lúc 6 path kiểm tra) mọi path đều "RTSP source request timed out".
- Cô lập: (1) cấu hình y hệt container thử cũ (docker run, bridge, MTX_RTSPTRANSPORTS=tcp, sourceOnDemand=no) NAY cũng timeout; (2) chạy trên bridge và trên network compose đều timeout -> không phải network compose, không phải cấu hình path; (3) socket thô gửi `OPTIONS` (không cần mật khẩu) tới cả 6 host:port: TCP nối được nhưng KHÔNG có phản hồi RTSP trong 8-25 s, kể cả sau 4 phút để yên -> URL/mật khẩu không phải nguyên nhân (chưa tới bước xác thực); (4) rtspTransport tcp đã áp dụng (API cấu hình path xác nhận).
- Kết luận: nguyên nhân gốc nằm phía camera/đường truyền (cổng mở nhưng thiết bị không trả lời RTSP đồng thời trên cả 6 camera), KHÔNG phải cấu hình compose. Nghi vấn chưa chứng minh được: camera/router giới hạn số phiên RTSP hoặc chặn tạm IP nguồn 101.99.12.144 sau đợt kéo song song 6 luồng + nhiều lần thử; hoặc cổng camera ngoài Internet tạm lỗi. Tôi đã thêm readTimeout 20s và start timeout 30s (vẫn 500 sau 30 s). Cần thử lại sau vài phút/giờ; nếu vẫn lỗi, kiểm tra camera từ mạng khác hoặc phía ISP/NVR.
- Chưa có số codec/bitrate đợt này (lần chạy 02:44: kt1 H265 2560x1440 + G711; kt2 H265 2560x1440; đã báo trước đó 25 fps, 1,5-1,9 Mbps). kt3, kt4, cl1, cl2 CHƯA từng kéo được. Chưa thử đường dẫn luồng phụ H.264 (camera không trả lời thì thử vô nghĩa).

## Hoãn
- Lưới snapshot (MediaMTX không có snapshot; cần ffmpeg + ảnh image nặng) -> dùng danh sách + 1 khu phát chính.
- Trấn Yên ty1-ty3 chờ `CAM_TRANYEN_HOST`. Nút "Kiểm tra kết nối" đã có; "idle" không chứng minh camera sống.
- WebRTC: MediaMTX vẫn phát :8889 nhưng UI mới chỉ dùng HLS.

## Bảo mật (khuyến nghị)
Camera đang mở thẳng Internet và mật khẩu từng lộ trong ảnh: đổi mật khẩu, bật IP allowlist (chỉ IP công cộng của máy chủ) hoặc VPN/NVR, đóng cổng RTSP công cộng; không thao tác trên camera ở đợt này. Không ghi hình liên tục; nếu ghi ~16-18 GB/camera/ngày.

## Câu hỏi mở
1. Camera/router có giới hạn số phiên hoặc chặn IP nguồn không? Ai quản trị để kiểm tra?
2. IP/host Trấn Yên và đường dẫn luồng phụ H.264 của từng hãng?
3. Có cần lưới snapshot (chấp nhận thêm ffmpeg) hay danh sách là đủ?
