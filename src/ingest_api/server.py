"""ingest-api: nhận file từ tool thu thập (chỉ stdlib). Chỉ đứng sau gateway Nginx, không mở cổng host.

POST /v1/files  (Authorization: Bearer, X-File-Name URL-encoded, X-Sha256, body nhị phân)
GET  /v1/me     GET /v1/history     GET /health
GET  /trang-thai/  (trang tình trạng hệ thống, xem status_page.py)
GET  /data/v1/<bộ dữ liệu>/...  (API dữ liệu cho bên ngoài lấy, xem data_api.py)
GET/POST /quan-tri/  (cổng quản trị gateway: đơn vị, mã, lưu lượng, hạn mức; xem admin_api.py)
"""
import hashlib
import json
import os
import tempfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote

import admin_api
import data_api
import file_store as store
import status_page
import token_store

MAX_BYTES = int(os.environ.get("INGEST_MAX_MB", "20")) * 1024 * 1024
TMP = os.path.join(store.ROOT, "tmp")
CHUNK = 1 << 16


class Handler(BaseHTTPRequestHandler):
    timeout = 60

    def log_message(self, fmt, *args):   # nhật ký truy cập nằm ở gateway + access.log.jsonl
        pass

    def reply(self, code: int, **body):
        data = json.dumps(body, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def authenticate(self):
        """Trả bản ghi mã còn hiệu lực, hoặc (mã lỗi, lý do)."""
        scheme, _, token = self.headers.get("Authorization", "").partition(" ")
        if scheme != "Bearer" or not token:
            return None, None, (401, "thiếu mã kích hoạt")
        token_id, rec = token_store.lookup(token.strip())
        if not rec:
            return None, None, (401, "mã kích hoạt không đúng")
        if rec["revoked"]:
            return token_id, rec, (403, "mã kích hoạt đã bị thu hồi")
        if rec["source"].startswith("api:"):
            return token_id, rec, (403, "mã này chỉ dùng cho API dữ liệu (/data/v1/), không dùng để gửi file")
        return token_id, rec, None

    def do_GET(self):
        if self.path == "/health":
            return self.reply(200, status="ok")
        if self.path.startswith("/data/v1/"):             # API dữ liệu cho bên ngoài (mã `api:<bộ dữ liệu>`), xem data_api.py
            return data_api.handle(self)
        if self.path.startswith("/quan-tri"):             # cổng quản trị gateway: Nginx hỏi mật khẩu + gắn khóa (xem admin_api.py)
            return admin_api.handle(self, "GET")
        if self.path.startswith("/trang-thai/"):          # trang tình trạng hệ thống: chỉ đọc, không cần mã
            return status_page.serve(self)
        token_id, rec, error = self.authenticate()
        if error:
            store.log(source=rec and rec["source"], token_id=token_id, action=self.path[:60], status="denied",
                      reason=error[1])
            return self.reply(error[0], status="denied", reason=error[1])
        source = rec["source"]
        if self.path == "/v1/me":
            return self.reply(200, source=source, unit=rec["unit"], required=store.contract_files(source),
                              staged=store.staged(source), max_bytes=MAX_BYTES)
        if self.path == "/v1/history":
            return self.reply(200, source=source, history=store.history(source))
        return self.reply(404, status="rejected", reason="không có đường dẫn này")

    def do_POST(self):
        if self.path.startswith("/quan-tri"):
            return admin_api.handle(self, "POST")
        try:
            length = int(self.headers.get("Content-Length", ""))
        except ValueError:
            return self.reply(411, status="rejected", reason="thiếu Content-Length")
        if length < 0:
            return self.reply(400, status="rejected", reason="Content-Length sai")
        token_id, rec, error = self.authenticate()
        name = unquote(self.headers.get("X-File-Name", ""))
        if not error:
            if self.path != "/v1/files":
                error = (404, "không có đường dẫn này")
            elif not store.safe_name(name):
                error = (400, "tên file không hợp lệ")
            elif not name.lower().endswith(store.ALLOWED_EXT):
                error = (415, "chỉ nhận file .csv hoặc .xlsx")
            elif length == 0:
                error = (400, "file rỗng")
            elif length > MAX_BYTES:
                error = (413, f"file vượt giới hạn {MAX_BYTES // 1048576} MB")
        meta = {"source": rec and rec["source"], "token_id": token_id, "file": name[:150], "bytes": length}
        if error:
            self.drain(length)
            store.log(**meta, status="denied" if error[0] in (401, 403) else "rejected", reason=error[1])
            return self.reply(error[0], status="rejected", reason=error[1])
        try:
            self.receive(rec["source"], name, length, meta)
        except OSError as e:
            store.log(**meta, status="error", reason=type(e).__name__)
            self.reply(500, status="error", reason="lỗi lưu file ở cổng, hãy gửi lại")

    def drain(self, length: int):
        """Đọc bỏ body trước khi trả lỗi để proxy nhận được phản hồi."""
        left = min(length, MAX_BYTES * 2)
        while left > 0:
            chunk = self.rfile.read(min(CHUNK, left))
            if not chunk:
                break
            left -= len(chunk)

    def receive(self, source: str, name: str, length: int, meta: dict):
        os.makedirs(TMP, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=TMP)
        try:
            digest, left = hashlib.sha256(), length
            with os.fdopen(fd, "wb") as f:
                while left > 0:
                    chunk = self.rfile.read(min(CHUNK, left))
                    if not chunk:
                        break
                    f.write(chunk)
                    digest.update(chunk)
                    left -= len(chunk)
            sha = digest.hexdigest()
            if left or sha != self.headers.get("X-Sha256", "").lower():
                reason = "nội dung bị cắt" if left else "sha256 không khớp nội dung"
                store.log(**meta, sha256=sha, status="rejected", reason=reason)
                return self.reply(422, status="rejected", reason=reason, retry=True)
            os.chmod(tmp, 0o644)
            required = store.contract_files(source)
            if name not in required:
                reason = f"file không có trong hợp đồng '{source}' (cần: {', '.join(required) or 'chưa có hợp đồng'})"
                where = store.quarantine(source, name, tmp)
                store.log(**meta, sha256=sha, status="quarantined", reason=reason, path=where)
                return self.reply(422, status="quarantined", reason=reason)
            complete, missing = store.accept(source, name, tmp, required)
            status = "complete" if complete else "staged"
            reason = "đủ bộ, đã chuyển vào inbox" if complete else "chờ đủ bộ, còn thiếu: " + ", ".join(missing)
            store.log(**meta, sha256=sha, status=status, reason=reason)
            self.reply(201 if complete else 202, status=status, reason=reason, missing=missing)
        finally:
            if os.path.exists(tmp):
                os.remove(tmp)


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8000"))
    print(f"ingest-api lắng nghe :{port}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
