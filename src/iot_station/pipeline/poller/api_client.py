"""Client API đối tác: retry + backoff, xử lý 429/5xx/lỗi mạng, phân trang."""
import logging
import threading
import time
from typing import Any, Iterator
from urllib.parse import quote

import httpx

import config

log = logging.getLogger("poller.api")


class AuthError(Exception):
    """401/403: key sai hoặc bị thu hồi. Không retry."""


class NotFound(Exception):
    """404: trạm không tồn tại."""


def _retry_after(value: str | None) -> int:
    """Retry-After dạng số giây; dạng HTTP-date hoặc rác -> 5 giây."""
    try:
        return max(1, min(int(value), 60))
    except (TypeError, ValueError):
        return 5


class _RateLimiter:
    """Giới hạn tổng số request/giây giữa các luồng (bảo vệ key khỏi bị khóa)."""

    def __init__(self, rps: float) -> None:
        self._gap, self._next, self._lock = 1.0 / rps, 0.0, threading.Lock()

    def wait(self) -> None:
        with self._lock:
            now = time.monotonic()
            slot = max(now, self._next)
            self._next = slot + self._gap
        if slot > now:
            time.sleep(slot - now)


class PartnerApi:
    def __init__(self) -> None:
        self._limiter = _RateLimiter(config.MAX_RPS)
        self._client = httpx.Client(
            base_url=config.API_BASE_URL, timeout=config.HTTP_TIMEOUT_SEC,
            headers={"X-Partner-Key": config.PARTNER_KEY, "Accept": "application/json"},
        )

    def close(self) -> None:
        self._client.close()

    def _get(self, path: str, params: dict | None = None) -> Any:
        last: Exception | None = None
        for attempt in range(1, config.MAX_RETRIES + 1):
            self._limiter.wait()
            try:
                r = self._client.get(path, params=params)
            except httpx.HTTPError as e:  # DNS, timeout, TLS, reset...
                last = e
                log.warning("GET %s lỗi mạng (%s) lần %d", path, type(e).__name__, attempt)
            else:
                if r.status_code == 200:
                    return r.json()
                if r.status_code in (401, 403):
                    raise AuthError(f"HTTP {r.status_code} khi gọi {path}")
                if r.status_code == 404:
                    raise NotFound(path)
                if r.status_code == 429:
                    wait = _retry_after(r.headers.get("Retry-After"))
                    log.warning("429 rate limit, chờ %ds", wait)
                    time.sleep(wait)
                    last = RuntimeError("HTTP 429")
                    continue
                last = RuntimeError(f"HTTP {r.status_code}")
                log.warning("GET %s -> HTTP %d lần %d", path, r.status_code, attempt)
            time.sleep(min(2 ** attempt, 20))  # backoff 2s, 4s, 8s...
        raise RuntimeError(f"GET {path} thất bại sau {config.MAX_RETRIES} lần: {last}")

    def iter_stations(self) -> Iterator[dict]:
        """Duyệt toàn bộ /stations qua phân trang (page bắt đầu từ 0)."""
        page = 0
        while True:
            data = self._get("/stations", {"page": page, "size": config.PAGE_SIZE})
            items = data.get("items") or []
            yield from items
            page += 1
            if not items or page * data.get("size", config.PAGE_SIZE) >= data.get("total", 0):
                return

    def get_station(self, code: str) -> dict:
        return self._get(f"/stations/{quote(code, safe='')}")
