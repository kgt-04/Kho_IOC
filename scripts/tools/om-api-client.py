"""Client REST OpenMetadata dùng chung cho các script om-*.py. Không in token/mật khẩu.

Nạp: importlib.import_module("om-api-client"). Biến tùy chọn: OM_URL, OM_ADMIN_PASSWORD.
"""
import base64
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

sys.dont_write_bytecode = True
OM = os.getenv("OM_URL", "http://127.0.0.1:8585") + "/api/v1"
_token = ""


def q(fqn: str) -> str:
    return urllib.parse.quote(fqn, safe="")


def call(method: str, path: str, body=None, content_type="application/json", missing_ok=False):
    global _token
    if not _token and path != "/users/login":
        pw = base64.b64encode(os.getenv("OM_ADMIN_PASSWORD", "admin").encode()).decode()
        _token = call("POST", "/users/login", {"email": "admin@open-metadata.org", "password": pw})["accessToken"]
    headers = {"Content-Type": content_type}
    if _token:
        headers["Authorization"] = f"Bearer {_token}"
    req = urllib.request.Request(OM + path, method=method, headers=headers,
                                 data=None if body is None else json.dumps(body).encode())
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        if e.code == 404 and missing_ok:
            return None
        raise SystemExit(f"{method} {path}: HTTP {e.code} {e.read().decode()[:400]}")


def listing(path: str) -> list[dict]:
    """Đọc hết các trang của một API danh sách."""
    out, after = [], ""
    while True:
        page = call("GET", f"{path}{'&' if '?' in path else '?'}limit=500{after}")
        out += page["data"]
        cursor = page.get("paging", {}).get("after")
        if not cursor:
            return out
        after = f"&after={q(cursor)}"
