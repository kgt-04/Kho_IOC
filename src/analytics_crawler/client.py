"""HTTP client CHỈ ĐỌC. Mọi request ngoài allowlist (config.ENDPOINTS) bị từ chối.

Rule: không thêm / sửa / xóa dữ liệu. Các POST ở đây (tree, list tables,
metadata/search, data/filter) là truy vấn đọc; chỉ được gọi qua tên endpoint
đã khai báo, không cho truyền method/path tuỳ ý.
"""
import fcntl
import logging
import ssl
import threading
import time

import certifi
import httpx
from urllib.parse import quote
from tenacity import (before_sleep_log, retry, retry_if_exception_type, stop_after_attempt,
                      wait_exponential)

import config
import token_util

log = logging.getLogger("client")

# Từ khoá cấm xuất hiện trong path (chốt chặn thứ 2, phòng khi ai đó sửa config nhầm)
FORBIDDEN_PATH_WORDS = ("delete", "remove", "create", "update", "rename", "move",
                        "backup", "copy", "import", "execute", "query", "drop", "truncate")


class RetryableHTTP(Exception):
    pass


class AuthError(Exception):
    pass


def _assert_read_only():
    for name, (method, path) in config.ENDPOINTS.items():
        low = path.lower()
        if method not in ("GET", "POST"):
            raise SystemExit(f"[READ-ONLY] endpoint {name} dùng method {method} bị cấm")
        bad = [w for w in FORBIDDEN_PATH_WORDS if w in low]
        if bad:
            raise SystemExit(f"[READ-ONLY] endpoint {name} chứa từ cấm {bad}: {path}")


class ApiClient:
    def __init__(self, token: str | None = None):
        _assert_read_only()
        if not (token or config.TOKEN):
            raise SystemExit("Thiếu CRAWL_TOKEN trong .env (xem README)")
        self._set_token(token or config.TOKEN)
        self._last_refresh_try = -1e9
        # Máy chủ analytics dùng TLS cũ (renegotiation không an toàn): OpenSSL 3 mặc định từ chối -> bật cờ legacy, CHỈ cho client này.
        ctx = ssl.create_default_context(cafile=certifi.where())   # cùng bộ CA với httpx mặc định (không dùng kho CA của hệ điều hành)
        ctx.options |= getattr(ssl, "OP_LEGACY_SERVER_CONNECT", 0x4)
        self._http = httpx.Client(base_url=config.BASE_URL, timeout=config.TIMEOUT_SEC, verify=ctx)
        self._lock = threading.Lock()
        self._auth_lock = threading.Lock()
        self._last_call = 0.0
        self.on_auth_wait = lambda waiting: None   # hook: UI/job đổi trạng thái waiting_token
        self.should_stop = lambda: False            # hook: job yêu cầu dừng khi đang chờ

    def _set_token(self, tok: str):
        self._token = tok
        self._exp = (token_util.jwt_claims(tok) or {}).get("exp")

    def close(self):
        self._http.close()

    def _headers(self):
        return {"Authorization": f"Bearer {self._token}", "Content-Type": "application/json"}

    def _throttle(self):
        with self._lock:
            wait = config.DELAY_SEC - (time.monotonic() - self._last_call)
            if wait > 0:
                time.sleep(wait)
            self._last_call = time.monotonic()

    @retry(retry=retry_if_exception_type((RetryableHTTP, httpx.TransportError)),
           stop=stop_after_attempt(config.MAX_RETRIES),
           wait=wait_exponential(multiplier=1, max=20), reraise=True,
           before_sleep=before_sleep_log(log, logging.WARNING))
    def call(self, name: str, path_args: dict | None = None, body: dict | None = None):
        if name not in config.ENDPOINTS:
            raise PermissionError(f"Endpoint '{name}' không nằm trong allowlist chỉ-đọc")
        method, path = config.ENDPOINTS[name]
        path = path.format(**(path_args or {}))
        self._throttle()
        self._maybe_refresh()
        used = self._token
        t0 = time.monotonic()
        r = self._http.request(method, path, headers=self._headers(),
                               json=body if method == "POST" else None)
        log.debug("%s %s -> %s (%d ms)", method, path, r.status_code,
                  int((time.monotonic() - t0) * 1000))
        if r.status_code == 401:
            self._wait_new_token(used)  # chờ token mới trong .env hoặc raise AuthError
            raise RetryableHTTP("401: đã đổi token, thử lại")
        if r.status_code == 429 or r.status_code >= 500:
            ra = r.headers.get("Retry-After")
            if ra and ra.isdigit():
                time.sleep(int(ra))
            raise RetryableHTTP(str(r.status_code))
        r.raise_for_status()
        return r.json()

    def _maybe_refresh(self):
        """Chủ động làm mới khi token còn < REFRESH_MARGIN_SEC (nếu đã cấu hình refresh)."""
        if not self._exp or self._exp - time.time() > config.REFRESH_MARGIN_SEC:
            return
        with self._auth_lock:
            if self._exp - time.time() > config.REFRESH_MARGIN_SEC:
                return
            if time.monotonic() - self._last_refresh_try < 60:   # lỗi thì đừng gọi dồn dập
                return
            self._last_refresh_try = time.monotonic()
            self._refresh_via_api()

    def _refresh_via_api(self) -> bool:
        """Đổi refresh token lấy token mới. Refresh token XOAY VÒNG nên ghi .env ngay, và dùng
        khoá file để job + UI không làm mới đồng thời."""
        rt = token_util.read_env("CRAWL_REFRESH_TOKEN") or config.REFRESH_TOKEN
        user = token_util.read_env("CRAWL_USERNAME") or config.USERNAME
        if not rt or not user:
            return False
        with open(token_util.ENV_PATH.with_suffix(".lock"), "w") as lk:
            fcntl.flock(lk, fcntl.LOCK_EX)
            cur = token_util.read_env_token()   # tiến trình khác vừa làm mới rồi? thì dùng luôn
            if cur and cur != self._token and not token_util.is_expired(cur):
                self._set_token(cur)
                return True
            rt = token_util.read_env("CRAWL_REFRESH_TOKEN") or rt
            try:
                r = self._http.get(config.REFRESH_PATH.format(user=quote(user, safe="")),
                                   headers={"X-Refresh-Token": rt, "Content-Type": "application/json",
                                            "Authorization": f"Bearer {self._token}"})
                info = (r.json().get("userInfo") or {}) if r.status_code == 200 else {}
            except (httpx.HTTPError, ValueError) as e:
                log.warning("Làm mới token lỗi: %s", type(e).__name__, extra={"step": "auth"})
                return False
            tok = info.get("token")
            if not tok or token_util.is_expired(tok):
                log.warning("Làm mới token thất bại (HTTP %s) — refresh token có thể đã hết hạn/bị thu hồi",
                            r.status_code, extra={"step": "auth"})
                return False
            vals = {"CRAWL_TOKEN": tok}
            if info.get("refreshToken"):
                vals["CRAWL_REFRESH_TOKEN"] = info["refreshToken"]
            token_util.write_env(vals)
            self._set_token(tok)
            log.info("Đã tự làm mới token, hạn mới còn %d phút", int((self._exp - time.time()) / 60),
                     extra={"step": "auth"})
            return True

    def _wait_new_token(self, used: str):
        """401: tạm dừng, đọc lại .env mỗi 30s tới khi có token MỚI (khác, chưa hết hạn)."""
        with self._auth_lock:
            if self._token != used:   # luồng khác đã nhận token mới rồi
                return
            if self._refresh_via_api():   # ưu tiên tự làm mới; không được mới chờ người dán token
                return
            log.error("401: token hết hạn — tạm dừng, chờ token mới trong .env (kiểm tra mỗi 30s, "
                      "tối đa %ds)", config.TOKEN_WAIT_SEC, extra={"step": "auth"})
            self.on_auth_wait(True)
            waited = 0
            while waited < config.TOKEN_WAIT_SEC and not self.should_stop():
                new = token_util.read_env_token()
                if new and new != used and not token_util.is_expired(new):
                    self._token = new
                    self.on_auth_wait(False)
                    log.info("Đã nhận token mới — tiếp tục crawl", extra={"step": "auth"})
                    return
                time.sleep(30)
                waited += 30
            self.on_auth_wait(False)
            raise AuthError("401: token hết hạn và không có token mới. Cập nhật CRAWL_TOKEN rồi chạy lại.")

    def paged(self, name: str, path_args: dict | None = None, body: dict | None = None):
        """Duyệt hết các trang (pageNumber bắt đầu từ 0). Yield từng phần tử trong 'content'."""
        page = 0
        while True:
            b = dict(body or {})
            b["pageable"] = {**b.get("pageable", {}), "pageNumber": page, "pageSize": config.PAGE_SIZE}
            data = self.call(name, path_args, b)
            yield from data.get("content", [])
            if data.get("last", True) or not data.get("content"):
                break
            page += 1
