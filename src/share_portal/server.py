#!/usr/bin/env python3
"""Cổng chia sẻ dữ liệu IOC: đăng nhập, xem danh sách file, tải file (có Range/tiếp tục tải), và NHẬT KÝ VÀO/RA chống sửa.
Chỉ dùng thư viện chuẩn. Thư mục chia sẻ gắn CHỈ ĐỌC; app không có chức năng tải lên.

Chạy server : python server.py                      (biến môi trường ở đầu file; xem docs/guides/cong-chia-se-du-lieu.md)
Quản lý user : python server.py adduser TEN [--admin] [--team DOI] [--allow thu_muc1,thu_muc2 | --allow '*']
               python server.py passwd TEN | disable TEN | enable TEN | list
Kiểm nhật ký : python server.py verify-log           (kiểm chuỗi băm, báo dòng nào bị sửa/xóa giữa chừng)

Nhật ký: STATE_DIR/audit-YYYY-MM-DD.jsonl, mỗi dòng là một JSON có trường "prev" = SHA-256 của dòng liền trước (kể cả sang ngày mới).
Sửa hoặc xóa một dòng ở giữa làm đứt chuỗi và `verify-log` chỉ ra chỗ đứt. Muốn chống cả việc cắt bỏ phần cuối thì sao chép nhật ký
sang nơi khác định kỳ (xem tài liệu).
"""
import argparse
import base64
import fcntl
import hashlib
import hmac
import html
import json
import os
import re
import secrets
import sys
import threading
import time
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, quote, unquote, urlsplit

SHARE = Path(os.getenv("SHARE_DIR", "/share"))
STATE = Path(os.getenv("STATE_DIR", "/state"))
PORT = int(os.getenv("PORT", "8100"))
TRUST_PROXY = os.getenv("PORTAL_TRUST_PROXY") == "1"      # chỉ bật khi sau reverse proxy/tunnel; khi đó tin header IP của proxy
SECURE_COOKIE = os.getenv("PORTAL_SECURE_COOKIE") == "1"  # bật khi truy cập qua HTTPS
SESSION_MIN = int(os.getenv("PORTAL_SESSION_MIN", "480"))
MAX_FAILS = int(os.getenv("PORTAL_MAX_FAILS", "5"))       # số lần sai (theo IP hoặc theo tên) trước khi khóa
LOCK_MIN = int(os.getenv("PORTAL_LOCK_MIN", "15"))
MAX_DL = int(os.getenv("PORTAL_MAX_DOWNLOADS", "4"))      # tải đồng thời tối đa, để không làm nghẽn máy chủ
TZ = timezone(timedelta(hours=7))
PBKDF2_ITER = 200_000
CHUNK = 1 << 20
USERS_FILE = STATE / "users.json"
ZERO = "0" * 64


def now():
    return datetime.now(TZ)


def iso():
    return now().isoformat(timespec="milliseconds")


# ---------- mật khẩu và người dùng ----------
def hash_pw(pw, salt=None, it=PBKDF2_ITER):
    salt = salt or secrets.token_bytes(16)
    dk = hashlib.pbkdf2_hmac("sha256", pw.encode(), salt, it)
    return f"pbkdf2${it}${base64.b64encode(salt).decode()}${base64.b64encode(dk).decode()}"


def check_pw(pw, stored):
    try:
        _, it, salt, dk = stored.split("$")
        calc = hashlib.pbkdf2_hmac("sha256", pw.encode(), base64.b64decode(salt), int(it))
        return hmac.compare_digest(calc, base64.b64decode(dk))
    except Exception:  # noqa: BLE001
        return False


DUMMY_HASH = hash_pw("khong-ai-dung-mat-khau-nay")   # so khớp giả khi tên không tồn tại, để thời gian phản hồi không lộ tên có thật


def load_users():
    try:
        return json.loads(USERS_FILE.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return {}


def save_users(users):
    STATE.mkdir(parents=True, exist_ok=True)
    tmp = USERS_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(users, ensure_ascii=False, indent=2), encoding="utf-8")
    os.chmod(tmp, 0o600)
    os.replace(tmp, USERS_FILE)


def can_read(user, rel):
    """File/thư mục `rel` (đường dẫn tương đối, dấu /) nằm trong phạm vi được phép của user."""
    allow = user.get("allow", [])
    if "*" in allow:
        return True
    return any(rel == a.strip("/") or rel.startswith(a.strip("/") + "/") for a in allow if a.strip("/"))


def can_see_dir(user, rel):
    """Được vào thư mục này để đi tiếp tới thư mục con được phép (thư mục tổ tiên của một phạm vi được cấp)."""
    if rel == "" or can_read(user, rel):
        return True
    return any(a.strip("/").startswith(rel + "/") for a in user.get("allow", []))


# ---------- nhật ký chuỗi băm ----------
class Audit:
    def __init__(self, directory):
        self.dir = directory

    @staticmethod
    def _last_hash(path):
        try:
            with open(path, "rb") as f:
                f.seek(0, 2)
                size = f.tell()
                f.seek(max(0, size - 65536))
                lines = [x for x in f.read().split(b"\n") if x.strip()]
        except FileNotFoundError:
            return None
        return hashlib.sha256(lines[-1]).hexdigest() if lines else None

    def log(self, event, **fields):
        self.dir.mkdir(parents=True, exist_ok=True)
        path = self.dir / f"audit-{now():%Y-%m-%d}.jsonl"
        with open(path, "ab+") as f:
            fcntl.flock(f, fcntl.LOCK_EX)   # khóa theo file: server và lệnh quản lý có thể ghi đồng thời mà không đứt chuỗi
            try:
                prev = self._last_hash(path)
                if prev is None:
                    earlier = sorted(p for p in self.dir.glob("audit-*.jsonl") if p.name < path.name)
                    prev = (self._last_hash(earlier[-1]) if earlier else None) or ZERO
                rec = {"ts": iso(), "event": event, "prev": prev, **fields}
                f.write(json.dumps(rec, ensure_ascii=False, separators=(",", ":")).encode() + b"\n")
                f.flush()
                os.fsync(f.fileno())
            finally:
                fcntl.flock(f, fcntl.LOCK_UN)

    def tail(self, limit=200, event="", user=""):
        out = []
        for p in sorted(self.dir.glob("audit-*.jsonl"), reverse=True):
            for raw in reversed(p.read_bytes().split(b"\n")):
                if not raw.strip():
                    continue
                try:
                    rec = json.loads(raw)
                except ValueError:
                    continue
                if (event and rec.get("event") != event) or (user and rec.get("user") != user):
                    continue
                out.append(rec)
                if len(out) >= limit:
                    return out
        return out

    def verify(self):
        prev, count = ZERO, 0
        for p in sorted(self.dir.glob("audit-*.jsonl")):
            for i, raw in enumerate(p.read_bytes().split(b"\n"), 1):
                if not raw.strip():
                    continue
                try:
                    rec = json.loads(raw)
                except ValueError:
                    return f"HỎNG: {p.name} dòng {i} không phải JSON"
                if rec.get("prev") != prev:
                    return f"ĐỨT CHUỖI: {p.name} dòng {i} (có bản ghi bị sửa hoặc xóa ngay trước dòng này)"
                prev = hashlib.sha256(raw).hexdigest()
                count += 1
        return f"OK: {count} bản ghi, chuỗi băm liền mạch. Băm cuối: {prev}"


AUDIT = Audit(STATE)

# ---------- phiên, khóa đăng nhập, giới hạn tải ----------
SESSIONS = {}
SESS_LOCK = threading.Lock()
FAILS = {}
DL_SEM = threading.BoundedSemaphore(MAX_DL)


def is_locked(key, limit):
    cutoff = time.time() - LOCK_MIN * 60
    with SESS_LOCK:
        FAILS[key] = [t for t in FAILS.get(key, []) if t > cutoff]
        return len(FAILS[key]) >= limit


def login_locked(ip, name):
    """Khóa theo CẶP (IP, user) ở ngưỡng chính; khóa riêng theo IP hoặc theo user chỉ ở ngưỡng cao hơn nhiều.
    Nếu khóa theo IP ở ngưỡng thấp thì một người gõ sai (hoặc kẻ cố tình) khóa cả cơ quan dùng chung một IP/NAT/proxy."""
    return (is_locked(("pair", ip, name), MAX_FAILS) or is_locked(("ip", ip), MAX_FAILS * 6)
            or is_locked(("user", name), MAX_FAILS * 4))


def add_fail(*keys):
    with SESS_LOCK:
        for k in keys:
            FAILS.setdefault(k, []).append(time.time())


def human(n):
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if n < 1024 or unit == "TB":
            return f"{n:.0f} {unit}" if unit == "B" else f"{n:.1f} {unit}"
        n /= 1024


CSS = ("body{font:15px system-ui,sans-serif;margin:0;background:#f4f6f8;color:#1b2733}header{background:#12395b;color:#fff;padding:10px 20px;"
       "display:flex;justify-content:space-between;align-items:center}main{max-width:980px;margin:20px auto;background:#fff;padding:20px;border-radius:8px}"
       "table{border-collapse:collapse;width:100%}th,td{text-align:left;padding:7px 8px;border-bottom:1px solid #e3e8ee;font-size:14px}"
       "a{color:#0b61a4}button,input[type=submit]{background:#0b61a4;color:#fff;border:0;border-radius:5px;padding:7px 14px;cursor:pointer}"
       "input[type=text],input[type=password]{padding:8px;width:100%;box-sizing:border-box;margin:4px 0 12px}.err{color:#b00020}.mute{color:#6b7a89}"
       "code{background:#eef2f6;padding:1px 4px;border-radius:3px;word-break:break-all}")


def page(title, body, user=None, name=""):
    bar = ""
    if user:
        admin = ' · <a href="/audit" style="color:#cfe6ff">Nhật ký</a>' if user.get("role") == "admin" else ""
        bar = (f'<span>{html.escape(name)}{admin} · <form method="post" action="/logout" style="display:inline">'
               f'<button>Đăng xuất</button></form></span>')
    return (f'<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<title>{html.escape(title)}</title><style>{CSS}</style><header><b>Kho dữ liệu IOC Lào Cai</b>{bar}</header><main>{body}</main></html>').encode()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "ioc-share"
    sys_version = ""
    timeout = 120

    def log_message(self, *a):   # nhật ký truy cập nằm ở AUDIT, không in ra stderr
        pass

    # --- tiện ích ---
    def ip(self):
        if TRUST_PROXY:
            for h in ("CF-Connecting-IP", "X-Forwarded-For"):
                v = self.headers.get(h)
                if v:
                    return v.split(",")[0].strip()[:64]
        return self.client_address[0]

    def ua(self):
        return (self.headers.get("User-Agent") or "")[:160]

    def send(self, status, body=b"", ctype="text/html; charset=utf-8", headers=None):
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; base-uri 'none'")
        self.send_header("Connection", "close")
        for k, v in (headers or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.close_connection = True
        if self.command != "HEAD":
            self.wfile.write(body)

    def redirect(self, where, headers=None):
        self.send(303, b"", headers={"Location": where, **(headers or {})})

    def session(self):
        """(tên, bản ghi user) nếu cookie hợp lệ, ngược lại (None, None)."""
        cookie = self.headers.get("Cookie", "")
        m = re.search(r"(?:^|;\s*)sid=([A-Za-z0-9_\-]{20,})", cookie)
        if not m:
            return None, None
        key = hashlib.sha256(m.group(1).encode()).hexdigest()
        with SESS_LOCK:
            s = SESSIONS.get(key)
            if s and s["exp"] < time.time():
                SESSIONS.pop(key, None)
                s = None
        if not s:
            return None, None
        rec = load_users().get(s["user"])
        if not rec or rec.get("disabled"):
            return None, None
        return s["user"], rec

    def require(self):
        name, rec = self.session()
        if not rec:
            AUDIT.log("denied", reason="no_session", ip=self.ip(), path=self.path[:200], ua=self.ua())
            self.redirect("/login")
            return None, None
        return name, rec

    # --- định tuyến ---
    def do_GET(self):
        url = urlsplit(self.path)
        path, q = url.path, parse_qs(url.query)
        if path == "/health":
            return self.send(200, b"ok", "text/plain")
        if path == "/login":
            return self.send(200, self.login_form())
        if path == "/":
            return self.redirect("/files")
        if path == "/files":
            return self.files(q.get("p", [""])[0])
        if path.startswith("/download/"):
            return self.download(unquote(path[len("/download/"):]))
        if path == "/sha256":
            return self.sha256(q.get("p", [""])[0])
        if path == "/audit":
            return self.audit_view(q)
        if path == "/audit/export":
            return self.audit_export(q.get("day", [""])[0])
        self.send(404, page("Không tìm thấy", "<p>Không tìm thấy trang.</p>"))

    def do_POST(self):
        origin = self.headers.get("Origin")
        if origin and urlsplit(origin).netloc != self.headers.get("Host"):
            AUDIT.log("denied", reason="cross_origin", ip=self.ip(), path=self.path[:200], origin=origin[:120])
            return self.send(403, page("Từ chối", "<p>Yêu cầu từ nguồn khác bị từ chối.</p>"))
        if self.path == "/login":
            return self.login()
        if self.path == "/logout":
            return self.logout()
        self.send(404, page("Không tìm thấy", "<p>Không tìm thấy trang.</p>"))

    # --- đăng nhập ---
    def login_form(self, error=""):
        err = f'<p class="err">{html.escape(error)}</p>' if error else ""
        return page("Đăng nhập", f'<h2>Đăng nhập</h2>{err}<form method="post" action="/login" style="max-width:340px">'
                    '<label>Tên đăng nhập<input type="text" name="user" autocomplete="username" autofocus></label>'
                    '<label>Mật khẩu<input type="password" name="password" autocomplete="current-password"></label>'
                    '<input type="submit" value="Đăng nhập"></form>'
                    '<p class="mute">Mọi lần đăng nhập, xem danh sách và tải file đều được ghi nhật ký kèm địa chỉ IP.</p>')

    def login(self):
        try:
            n = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            n = 0
        form = parse_qs(self.rfile.read(min(n, 4096)).decode("utf-8", "replace")) if n else {}
        name = (form.get("user", [""])[0]).strip()[:64]
        pw = form.get("password", [""])[0][:256]
        ip = self.ip()
        if login_locked(ip, name.lower()):
            AUDIT.log("login_locked", user=name, ip=ip, ua=self.ua())
            time.sleep(1)
            return self.send(429, self.login_form(f"Thử sai quá nhiều lần. Chờ {LOCK_MIN} phút rồi thử lại."), headers={"Retry-After": str(LOCK_MIN * 60)})
        rec = load_users().get(name)
        good = check_pw(pw, rec["hash"] if rec else DUMMY_HASH)
        if not rec or not good or rec.get("disabled"):
            reason = "unknown_user" if not rec else "disabled" if rec.get("disabled") else "bad_password"
            add_fail(("pair", ip, name.lower()), ("ip", ip), ("user", name.lower()))
            AUDIT.log("login_fail", user=name, ip=ip, reason=reason, ua=self.ua())
            time.sleep(0.6)
            return self.send(401, self.login_form("Sai tên đăng nhập hoặc mật khẩu."))
        with SESS_LOCK:
            FAILS.pop(("pair", ip, name.lower()), None)
            FAILS.pop(("user", name.lower()), None)
        token = secrets.token_urlsafe(32)
        with SESS_LOCK:
            SESSIONS[hashlib.sha256(token.encode()).hexdigest()] = {"user": name, "exp": time.time() + SESSION_MIN * 60}
        cookie = f"sid={token}; Path=/; HttpOnly; SameSite=Strict; Max-Age={SESSION_MIN * 60}" + ("; Secure" if SECURE_COOKIE else "")
        AUDIT.log("login_ok", user=name, ip=ip, ua=self.ua(), role=rec.get("role", "user"), team=rec.get("team", ""))
        self.redirect("/files", {"Set-Cookie": cookie})

    def logout(self):
        name, _ = self.session()
        m = re.search(r"sid=([A-Za-z0-9_\-]+)", self.headers.get("Cookie", ""))
        if m:
            with SESS_LOCK:
                SESSIONS.pop(hashlib.sha256(m.group(1).encode()).hexdigest(), None)
        if name:
            AUDIT.log("logout", user=name, ip=self.ip())
        self.redirect("/login", {"Set-Cookie": "sid=; Path=/; Max-Age=0"})

    # --- file ---
    @staticmethod
    def resolve(rel):
        """(đường dẫn thật, rel chuẩn hóa) nếu nằm trong thư mục chia sẻ và không ẩn, ngược lại (None, None). Chặn .. và symlink thoát ra ngoài."""
        if "\x00" in rel or "\\" in rel:
            return None, None
        parts = [p for p in rel.split("/") if p not in ("", ".")]
        if any(p == ".." or p.startswith(".") for p in parts):
            return None, None
        root = SHARE.resolve()
        full = root.joinpath(*parts).resolve()
        try:
            clean = full.relative_to(root).as_posix()
        except ValueError:
            return None, None
        return full, ("" if clean == "." else clean)

    def files(self, rel):
        name, user = self.require()
        if not user:
            return
        full, rel = self.resolve(rel)
        if full is None or not full.is_dir() or not can_see_dir(user, rel):
            AUDIT.log("denied", user=name, ip=self.ip(), reason="list", path=rel or "?")
            return self.send(404, page("Không có", "<p>Thư mục không tồn tại hoặc bạn không có quyền.</p>", user, name))
        rows = []
        for p in sorted(full.iterdir(), key=lambda x: (not x.is_dir(), x.name.lower())):
            if p.name.startswith("."):
                continue
            child = f"{rel}/{p.name}" if rel else p.name
            try:
                real = p.resolve().relative_to(SHARE.resolve()).as_posix()
            except ValueError:
                continue
            if p.is_dir():
                if can_see_dir(user, child):
                    rows.append(f'<tr><td>📁 <a href="/files?p={quote(child)}">{html.escape(p.name)}</a></td><td></td><td></td><td></td></tr>')
            elif p.is_file() and can_read(user, real):
                st = p.stat()
                rows.append(f'<tr><td>{html.escape(p.name)}</td><td>{human(st.st_size)}</td>'
                            f'<td>{datetime.fromtimestamp(st.st_mtime, TZ):%d/%m/%Y %H:%M}</td>'
                            f'<td><a href="/download/{quote(child)}">Tải</a> · <a href="/sha256?p={quote(child)}">SHA-256</a></td></tr>')
        crumbs = ['<a href="/files">Gốc</a>'] + [f'<a href="/files?p={quote("/".join(rel.split("/")[:i + 1]))}">{html.escape(s)}</a>'
                                                  for i, s in enumerate(rel.split("/")) if s]
        table = ('<table><tr><th>Tên</th><th>Kích thước</th><th>Cập nhật</th><th></th></tr>' + "".join(rows) + "</table>") if rows \
            else '<p class="mute">Không có file nào trong phạm vi của bạn ở đây.</p>'
        AUDIT.log("list", user=name, ip=self.ip(), path=rel)
        self.send(200, page("Danh sách", f'<p>{" / ".join(crumbs)}</p>{table}', user, name))

    def sha256(self, rel):
        name, user = self.require()
        if not user:
            return
        full, rel = self.resolve(rel)
        if full is None or not full.is_file() or not can_read(user, rel):
            AUDIT.log("denied", user=name, ip=self.ip(), reason="checksum", path=rel or "?")
            return self.send(404, page("Không có", "<p>File không tồn tại hoặc bạn không có quyền.</p>", user, name))
        h = hashlib.sha256()
        with open(full, "rb") as f:
            for blk in iter(lambda: f.read(CHUNK), b""):
                h.update(blk)
        AUDIT.log("checksum", user=name, ip=self.ip(), path=rel, sha256=h.hexdigest())
        self.send(200, page("SHA-256", f'<p>{html.escape(rel)}</p><p><code>{h.hexdigest()}</code></p>'
                            f'<p class="mute">So với kết quả <code>sha256sum</code> sau khi tải để chắc file không hỏng.</p>'
                            f'<p><a href="/files?p={quote(rel.rsplit("/", 1)[0] if "/" in rel else "")}">← Quay lại</a></p>', user, name))

    def download(self, rel):
        name, user = self.require()
        if not user:
            return
        ip = self.ip()
        full, rel = self.resolve(rel)
        if full is None or not full.is_file() or not can_read(user, rel):
            AUDIT.log("denied", user=name, ip=ip, reason="download", path=rel or "?")
            return self.send(404, page("Không có", "<p>File không tồn tại hoặc bạn không có quyền.</p>", user, name))
        size = full.stat().st_size
        rng = self.headers.get("Range")
        start, end, status = 0, size - 1, 200
        if rng:
            m = re.fullmatch(r"bytes=(\d*)-(\d*)", rng.strip())
            if not m or (m.group(1) == "" and m.group(2) == ""):
                start, end = 0, size - 1
            else:
                a, b = m.groups()
                start, end = (max(0, size - int(b)), size - 1) if a == "" else (int(a), min(int(b), size - 1) if b else size - 1)
                if start > end or start >= size:
                    AUDIT.log("download_range_invalid", user=name, ip=ip, path=rel, range=rng[:60])
                    return self.send(416, b"", headers={"Content-Range": f"bytes */{size}"})
                status = 206
        if not DL_SEM.acquire(blocking=False):
            AUDIT.log("busy", user=name, ip=ip, path=rel)
            return self.send(503, page("Bận", "<p>Máy chủ đang phục vụ đủ số lượt tải đồng thời. Thử lại sau ít phút.</p>", user, name), headers={"Retry-After": "60"})
        length, sent, t0, outcome = end - start + 1, 0, time.time(), "complete"
        AUDIT.log("download_start", user=name, ip=ip, ua=self.ua(), path=rel, size=size, range=f"{start}-{end}" if status == 206 else "", team=user.get("team", ""))
        try:
            self.send_response(status)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(length))
            self.send_header("Accept-Ranges", "bytes")
            if status == 206:
                self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
            self.send_header("Content-Disposition", f"attachment; filename*=UTF-8''{quote(full.name)}")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Connection", "close")
            self.end_headers()
            with open(full, "rb") as f:
                f.seek(start)
                remaining = length
                while remaining > 0:
                    buf = f.read(min(CHUNK, remaining))
                    if not buf:
                        outcome = "short"
                        break
                    self.wfile.write(buf)
                    sent += len(buf)
                    remaining -= len(buf)
        except OSError:
            outcome = "aborted"      # người tải ngắt giữa chừng hoặc quá thời gian
        finally:
            DL_SEM.release()
            self.close_connection = True
            AUDIT.log("download_end", user=name, ip=ip, path=rel, bytes=sent, of=length, outcome=outcome, seconds=round(time.time() - t0, 1))

    # --- quản trị ---
    def admin(self):
        name, user = self.require()
        if not user:
            return None, None
        if user.get("role") != "admin":
            AUDIT.log("denied", user=name, ip=self.ip(), reason="not_admin", path=self.path[:120])
            self.send(403, page("Từ chối", "<p>Chỉ quản trị viên được xem nhật ký.</p>", user, name))
            return None, None
        return name, user

    def audit_view(self, q):
        name, user = self.admin()
        if not user:
            return
        event, who = q.get("event", [""])[0], q.get("user", [""])[0]
        recs = AUDIT.tail(300, event, who)
        rows = "".join(
            f'<tr><td>{html.escape(r["ts"][:19].replace("T", " "))}</td><td>{html.escape(r["event"])}</td><td>{html.escape(str(r.get("user", "")))}</td>'
            f'<td>{html.escape(str(r.get("ip", "")))}</td><td>{html.escape(str(r.get("path", r.get("reason", ""))))}</td>'
            f'<td>{html.escape(str(r.get("bytes", r.get("size", ""))))}</td><td>{html.escape(str(r.get("outcome", "")))}</td></tr>' for r in recs)
        days = sorted({p.name[6:16] for p in STATE.glob("audit-*.jsonl")}, reverse=True)
        exports = " · ".join(f'<a href="/audit/export?day={d}">{d}</a>' for d in days[:14])
        form = (f'<form method="get" action="/audit"><input type="text" name="user" placeholder="user" value="{html.escape(who)}" style="width:140px"> '
                f'<input type="text" name="event" placeholder="sự kiện (vd download_end)" value="{html.escape(event)}" style="width:220px"> <input type="submit" value="Lọc"></form>')
        body = (f'<h2>Nhật ký vào/ra</h2>{form}<p class="mute">Tải file nhật ký thô theo ngày: {exports}</p>'
                f'<table><tr><th>Thời gian</th><th>Sự kiện</th><th>User</th><th>IP</th><th>File/lý do</th><th>Byte</th><th>Kết quả</th></tr>{rows}</table>')
        self.send(200, page("Nhật ký", body, user, name))

    def audit_export(self, day):
        name, user = self.admin()
        if not user:
            return
        if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", day) or not (STATE / f"audit-{day}.jsonl").is_file():
            return self.send(404, page("Không có", "<p>Không có nhật ký ngày này.</p>", user, name))
        AUDIT.log("audit_export", user=name, ip=self.ip(), day=day)
        self.send(200, (STATE / f"audit-{day}.jsonl").read_bytes(), "application/x-ndjson",
                  {"Content-Disposition": f'attachment; filename="audit-{day}.jsonl"'})


# ---------- dòng lệnh quản lý ----------
def cli(argv):
    ap = argparse.ArgumentParser(prog="server.py")
    sub = ap.add_subparsers(dest="cmd", required=True)
    a = sub.add_parser("adduser")
    a.add_argument("name")
    a.add_argument("--admin", action="store_true")
    a.add_argument("--team", default="")
    a.add_argument("--allow", default="", help="thư mục được phép, cách nhau bằng dấu phẩy; '*' là toàn bộ")
    for c in ("passwd", "disable", "enable"):
        sub.add_parser(c).add_argument("name")
    sub.add_parser("list")
    sub.add_parser("verify-log")
    args = ap.parse_args(argv)
    users = load_users()
    if args.cmd == "verify-log":
        print(AUDIT.verify())
        return 0
    if args.cmd == "list":
        for n, u in sorted(users.items()):
            print(f'{n:20} {u.get("role", "user"):6} team={u.get("team", ""):12} allow={u.get("allow")} {"(KHÓA)" if u.get("disabled") else ""}')
        return 0
    if args.cmd == "adduser":
        if args.name in users:
            print("User đã tồn tại. Dùng passwd để đổi mật khẩu.")
            return 1
        allow = [x.strip() for x in args.allow.split(",") if x.strip()]
        if args.admin:
            allow = allow or ["*"]
        if not allow:
            print("Cần --allow thư_mục1,thư_mục2 (hoặc '*' để cho toàn bộ). Mặc định KHÔNG có quyền nào.")
            return 1
        pw = secrets.token_urlsafe(12)
        users[args.name] = {"hash": hash_pw(pw), "role": "admin" if args.admin else "user", "team": args.team, "allow": allow,
                            "created": iso(), "disabled": False}
        save_users(users)
        AUDIT.log("admin_adduser", user=args.name, by="cli", role=users[args.name]["role"], allow=allow, team=args.team)
        print(f"Đã tạo {args.name}. Mật khẩu (chỉ hiện một lần): {pw}")
        return 0
    if args.name not in users:
        print("Không có user này.")
        return 1
    if args.cmd == "passwd":
        pw = secrets.token_urlsafe(12)
        users[args.name]["hash"] = hash_pw(pw)
        print(f"Mật khẩu mới của {args.name} (chỉ hiện một lần): {pw}")
    else:
        users[args.name]["disabled"] = args.cmd == "disable"
        print(f"{args.cmd} {args.name}: xong")
    save_users(users)
    AUDIT.log(f"admin_{args.cmd}", user=args.name, by="cli")
    return 0


def main():
    if len(sys.argv) > 1:
        sys.exit(cli(sys.argv[1:]))
    STATE.mkdir(parents=True, exist_ok=True)
    if not load_users():
        print("CẢNH BÁO: chưa có user nào. Tạo bằng: python server.py adduser TEN --admin", flush=True)
    AUDIT.log("server_start", port=PORT, trust_proxy=TRUST_PROXY, secure_cookie=SECURE_COOKIE, max_downloads=MAX_DL)
    srv = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    srv.daemon_threads = True
    print(f"share-portal lắng nghe :{PORT}, thư mục chia sẻ {SHARE}, trạng thái {STATE}", flush=True)
    try:
        srv.serve_forever()
    finally:
        AUDIT.log("server_stop")


if __name__ == "__main__":
    main()
