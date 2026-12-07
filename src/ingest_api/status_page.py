"""Phục vụ trang tình trạng hệ thống tại /trang-thai/ (chỉ đọc, chỉ stdlib).

File tĩnh nằm ở status_page/ (danh sách trắng, không đọc đường dẫn tùy ý). Dữ liệu là 2 file JSON do DAG Airflow
`trang_thai_he_thong` và scripts/tools/om-export-host-status.py ghi vào DATA_DIR/status/. Không có mật khẩu/token trong đó.
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
STATIC = {"": ("index.html", "text/html"), "index.html": ("index.html", "text/html"),
          "style.css": ("style.css", "text/css"), "app.js": ("app.js", "application/javascript"),
          "render.js": ("render.js", "application/javascript")}
DATA = {"trang-thai.json": "trang_thai.json", "may-chu.json": "may-chu.json"}
STATUS_DIR = os.path.join(os.environ.get("DATA_DIR", "/data"), "status")


def serve(h) -> None:
    """h = BaseHTTPRequestHandler đang xử lý GET /trang-thai/..."""
    name = h.path.split("?", 1)[0].removeprefix("/trang-thai").lstrip("/")
    if name in STATIC:
        fname, ctype = STATIC[name]
        path = os.path.join(HERE, "status_page", fname)
    elif name in DATA:
        fname, ctype = DATA[name], "application/json"
        path = os.path.join(STATUS_DIR, fname)
    else:
        return h.reply(404, status="rejected", reason="không có trang này")
    try:
        with open(path, "rb") as f:
            body = f.read()
    except OSError:
        body, ctype = b"{}", "application/json"       # chưa có dữ liệu: trang tự báo "chưa có số liệu"
    h.send_response(200)
    h.send_header("Content-Type", f"{ctype}; charset=utf-8")
    h.send_header("Content-Length", str(len(body)))
    h.send_header("Cache-Control", "no-store")
    h.end_headers()
    h.wfile.write(body)
