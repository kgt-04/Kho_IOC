"""Client CHỈ ĐỌC (chỉ stdlib) cho analytics.laocai.gov.vn, chạy được trong container Airflow (không có httpx/tenacity).

Allowlist endpoint giống src/analytics_crawler/config.py; mọi POST ở đây là truy vấn đọc. Token do người dùng dán ở trang quản trị
gateway (tab Đồng bộ) và lưu ở DATA_DIR/sync/token.json (mode 0600, gitignore). Có refresh token thì tự làm mới (refresh token xoay vòng).
"""
import base64
import json
import os
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

BASE = os.environ.get("ANALYTICS_BASE_URL", "https://analytics.laocai.gov.vn").rstrip("/")
API = "/api/data-hub-app/api/v1"
ENDPOINTS = {
    "tree": ("POST", API + "/database/partition-group/tree/order"),
    "db_summary": ("GET", API + "/database/{db_id}/tables/summary"),
    "tables": ("POST", API + "/database/{db_id}/tables/list-internal-tables"),
    "table_rows": ("POST", API + "/database/{db_id}/tables/{table}/data/filter"),
}
REFRESH_PATH = "/api/user-app/auth/authenticate/{user}/refresh-token"
SYNC_DIR = Path(os.environ.get("DATA_DIR", "/data")) / "sync"
TOKEN_FILE = SYNC_DIR / "token.json"
DELAY, PAGE_SIZE, RETRIES, MARGIN = 0.3, 500, 4, 600


class TokenExpired(Exception):
    """Token hết hạn và không làm mới được: cần người dán token mới ở trang quản trị."""


class ApiError(Exception):
    pass


def jwt_exp(token: str):
    try:
        part = token.split(".")[1]
        return json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))).get("exp")
    except (IndexError, ValueError):
        return None


def clean_secret(v):
    """Bỏ BOM (\\ufeff), khoảng trắng, nháy khỏi token dán/chuyển qua đường ống. Một BOM đầu token làm mọi lời gọi lỗi
    UnicodeEncodeError khi ghép header Authorization (đã xảy ra khi nạp token bằng PowerShell)."""
    return v.replace("\ufeff", "").strip().strip("\"'").strip() if isinstance(v, str) else v


def load_token() -> dict:
    try:
        d = json.loads(TOKEN_FILE.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return {}
    return {k: clean_secret(v) if k in ("token", "refresh_token") else v for k, v in d.items()}


def save_token(**fields) -> dict:
    """Ghi token (0600, nguyên tử). Chỉ ghi các trường có giá trị; giữ trường cũ còn lại."""
    SYNC_DIR.mkdir(parents=True, exist_ok=True)
    fields = {k: clean_secret(v) if k in ("token", "refresh_token") else v for k, v in fields.items()}
    data = {**load_token(), **{k: v for k, v in fields.items() if v}, "saved_at": int(time.time())}
    tmp = TOKEN_FILE.with_suffix(".tmp")
    with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        json.dump(data, f)
    os.replace(tmp, TOKEN_FILE)
    return data


def token_status() -> dict:
    """Thông tin token KHÔNG chứa giá trị token (cho trang quản trị)."""
    t = load_token()
    exp = jwt_exp(t.get("token", "")) if t.get("token") else None
    return {"co_token": bool(t.get("token")), "het_han_luc": exp, "con_lai_gio": round((exp - time.time()) / 3600, 1) if exp else None,
            "co_refresh": bool(t.get("refresh_token") and t.get("username")), "luu_luc": t.get("saved_at"), "nguoi_luu": t.get("saved_by")}


class Client:
    def __init__(self):
        if not load_token().get("token"):
            raise TokenExpired("chưa có token: dán token ở trang quản trị (tab Đồng bộ)")
        self._lock, self._last = threading.Lock(), 0.0
        self.calls = 0

    def _token(self) -> str:
        t = load_token()
        exp = jwt_exp(t.get("token", ""))
        if exp and exp - time.time() < MARGIN:
            self._refresh(t)
            t = load_token()
        if (jwt_exp(t.get("token", "")) or 0) <= time.time():
            raise TokenExpired("token hết hạn: dán token mới ở trang quản trị (tab Đồng bộ)")
        return t["token"]

    def _refresh(self, t: dict) -> bool:
        if not (t.get("refresh_token") and t.get("username")):
            return False
        req = urllib.request.Request(BASE + REFRESH_PATH.format(user=urllib.parse.quote(t["username"], safe="")),
                                     headers={"X-Refresh-Token": t["refresh_token"], "Authorization": f"Bearer {t['token']}"})
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                info = json.load(r).get("userInfo") or {}
        except (urllib.error.URLError, ValueError, OSError):
            return False
        if info.get("token"):
            save_token(token=info["token"], refresh_token=info.get("refreshToken"))
            return True
        return False

    def call(self, name: str, path_args: dict | None = None, body: dict | None = None):
        method, path = ENDPOINTS[name]            # tên lạ -> KeyError: không gọi được endpoint ngoài allowlist
        path = path.format(**{k: urllib.parse.quote(str(v), safe="") for k, v in (path_args or {}).items()})
        for attempt in range(RETRIES):
            with self._lock:                       # giữ nhịp, tránh bị chặn: mỗi lời gọi cách nhau DELAY giây
                time.sleep(max(0.0, DELAY - (time.monotonic() - self._last)))
                self._last = time.monotonic()
            req = urllib.request.Request(BASE + path, method=method, headers={"Authorization": f"Bearer {self._token()}", "Content-Type": "application/json"},
                                         data=json.dumps(body if body is not None else {}).encode() if method == "POST" else None)
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    self.calls += 1
                    return json.load(r)
            except urllib.error.HTTPError as e:
                if e.code == 401:
                    if not self._refresh(load_token()):
                        raise TokenExpired("401: token bị từ chối, dán token mới ở trang quản trị") from e
                    continue
                if e.code in (429, 500, 502, 503, 504) and attempt < RETRIES - 1:
                    time.sleep(min(20, 2 ** attempt * 2))
                    continue
                raise ApiError(f"HTTP {e.code} {name}") from e
            except (urllib.error.URLError, TimeoutError, OSError) as e:
                if attempt == RETRIES - 1:
                    raise ApiError(f"{type(e).__name__} {name}") from e
                time.sleep(min(20, 2 ** attempt * 2))
        raise ApiError(f"quá số lần thử {name}")

    def paged(self, name: str, path_args=None, body=None):
        page = 0
        while True:
            data = self.call(name, path_args, {**(body or {}), "pageable": {"pageNumber": page, "pageSize": PAGE_SIZE}})
            yield from data.get("content", [])
            if data.get("last", True) or not data.get("content"):
                return
            page += 1
