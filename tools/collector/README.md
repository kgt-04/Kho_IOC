# IOC Collector: công cụ thu thập file

Quét một thư mục, gửi file `.csv` / `.xlsx` qua gateway vào cổng nhận file. Chỉ dùng thư viện chuẩn Python (3.9 trở lên).

| File | Vai trò |
|---|---|
| `ioc_collector.py` | Điểm chạy: không tham số = giao diện, `--once` / `--check` = dòng lệnh |
| `collector_core.py` | Cấu hình, gọi cổng, chọn file cần gửi, thử lại |
| `collector_gui.py` | Giao diện tkinter |

## Chạy trên Windows

1. Cài Python từ python.org (giữ mục "tcl/tk and IDLE" để có tkinter).
2. Chép cả thư mục `tools\collector` sang máy Windows.
3. `py ioc_collector.py`
4. Nhập địa chỉ cổng `http://localhost:8090` (cổng chạy trong WSL2 trên cùng máy), mã kích hoạt, chọn thư mục, bấm **Kiểm tra kết nối** rồi **Gửi ngay**.
5. Khi cửa sổ còn mở, tool tự quét mỗi N phút (0 = tắt).

## Dòng lệnh

```bash
export IOC_TOKEN=...        # Windows PowerShell: $env:IOC_TOKEN="..."
python ioc_collector.py --check --url http://localhost:8090
python ioc_collector.py --once  --url http://localhost:8090 --folder ./thu-muc-gui
```

Mã thoát: `0` được nhận hoặc không có gì mới; `1` có file bị từ chối hoặc thiếu bộ; `2` lỗi cấu hình, mạng hoặc mã kích hoạt.

## Quy tắc gửi

- File ngoài hợp đồng: gửi một lần cho mỗi nội dung (sha256), cổng đưa vào vùng cách ly.
- File thuộc hợp đồng: cả bộ không đổi thì bỏ qua. Chỉ cần một file đổi, tool gửi lại các file của bộ (cổng chỉ chuyển vào inbox khi đủ bộ).
- File đã bị từ chối không gửi lại cho đến khi nội dung đổi.
- Mất mạng hoặc lỗi 5xx: thử lại sau 2, 4, 8 giây; vẫn lỗi thì lượt quét sau làm tiếp.

## Cấu hình, trạng thái và rủi ro

- Nơi lưu: Windows `%APPDATA%\IOCCollector\`, Linux `~/.ioc_collector/` (`config.json`, `state.json`).
- **Rủi ro:** mã kích hoạt lưu dạng chữ thường (không mã hóa) trong `config.json`. Ai đọc được hồ sơ người dùng thì gửi được file dưới danh nghĩa đơn vị. Cổng đang dùng HTTP chưa TLS. Lộ hoặc mất máy: thu hồi mã ngay (`ingest-token.py revoke <id>`) và cấp mã mới.
- Muốn gửi lại từ đầu: xóa `state.json`.

## Đóng gói .exe (làm trên Windows)

PyInstaller không đóng gói chéo, nên **không tạo được .exe trong WSL**; chưa đóng gói thử.

```powershell
py -m venv .venv
.venv\Scripts\pip install pyinstaller
.venv\Scripts\pyinstaller --onefile --windowed --name IOCCollector --hidden-import collector_gui ioc_collector.py
```

Kết quả: `dist\IOCCollector.exe`. Bản `--windowed` không in ra cửa sổ lệnh; cần `--once` thì đóng gói thêm một bản bỏ `--windowed`. File .exe chưa ký số có thể bị antivirus / SmartScreen cảnh báo.
