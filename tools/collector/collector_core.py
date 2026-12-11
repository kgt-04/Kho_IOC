"""Lõi tool thu thập (chỉ stdlib): cấu hình người dùng, gọi cổng, chọn file cần gửi, thử lại khi mất mạng."""
import hashlib
import json
import os
import ssl
import time
import urllib.error
import urllib.request
from urllib.parse import quote, urlsplit

EXTENSIONS = (".csv", ".xlsx")
RETRY_WAITS = (2, 4, 8)


def config_dir() -> str:
    base = os.environ.get("APPDATA")
    return os.path.join(base, "IOCCollector") if base else os.path.expanduser("~/.ioc_collector")


def read_json(path: str) -> dict:
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (FileNotFoundError, ValueError):
        return {}


def write_json(path: str, data: dict):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    tmp = path + ".tmp"
    with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)


class GatewayError(Exception):
    pass


def call(cfg: dict, path: str, data: bytes = None, headers: dict = None):
    """Trả (mã HTTP, JSON). Lỗi mạng / 5xx: thử lại; hết lượt thì ném GatewayError."""
    url = cfg["url"].rstrip("/") + "/ingest" + path
    if urlsplit(url).scheme not in ("http", "https"):
        raise GatewayError("địa chỉ cổng phải bắt đầu bằng http:// hoặc https://")
    local = urlsplit(url).hostname in ("localhost", "127.0.0.1")
    handlers = [urllib.request.ProxyHandler({})] if local else []
    ca = cfg.get("ca") or os.environ.get("IOC_CA_FILE")
    if ca:  # cổng dùng chứng chỉ do CA riêng cấp: tin thêm CA đó (vẫn kiểm tên máy, không tắt xác thực)
        try:
            handlers.append(urllib.request.HTTPSHandler(context=ssl.create_default_context(cafile=ca)))
        except (OSError, ssl.SSLError) as e:
            raise GatewayError(f"không đọc được file chứng chỉ {ca}: {e}") from e
    opener = urllib.request.build_opener(*handlers)
    last = ""
    for wait in (*RETRY_WAITS, None):
        req = urllib.request.Request(url, data=data, headers={"Authorization": "Bearer " + cfg["token"],
                                                               **(headers or {})})
        try:
            with opener.open(req, timeout=60) as r:
                return r.status, json.load(r)
        except urllib.error.HTTPError as e:
            try:
                body = json.load(e)
            except ValueError:
                body = {"reason": f"HTTP {e.code}"}
            if e.code < 500 and not body.get("retry"):  # 429 / 5xx từ cổng mang "retry" nên được thử lại
                return e.code, body
            last = body.get("reason", f"HTTP {e.code}")
        except (OSError, ValueError) as e:
            last = str(getattr(e, "reason", e))
        if wait is not None:
            time.sleep(wait)
    raise GatewayError(f"không gửi được tới cổng: {last}")


def check(cfg: dict) -> dict:
    code, body = call(cfg, "/v1/me")
    if code != 200:
        raise GatewayError(body.get("reason", f"HTTP {code}"))
    return body


def scan(folder: str) -> dict:
    """Đọc mọi file .csv/.xlsx (bỏ file tạm của Excel) -> {tên: (sha256, nội dung)}."""
    out = {}
    for name in sorted(os.listdir(folder)):
        path = os.path.join(folder, name)
        if name.startswith(("~$", ".")) or not name.lower().endswith(EXTENSIONS) or not os.path.isfile(path):
            continue
        with open(path, "rb") as f:
            data = f.read()
        out[name] = (hashlib.sha256(data).hexdigest(), data)
    return out


def sync(cfg: dict, state_path: str) -> list:
    """Một lượt quét-gửi. Trả danh sách (file, trạng thái, lý do).

    File ngoài hợp đồng: mỗi sha256 gửi một lần. File trong hợp đồng: bỏ qua nếu cả bộ không đổi so với bộ đã
    giao; nếu có file đổi thì gửi lại các file của bộ mà cổng chưa giữ trong vùng chờ (cổng chỉ nhận đủ bộ).
    """
    me = check(cfg)
    files = scan(cfg["folder"])
    state = read_json(state_path)
    key = f"{cfg['url'].rstrip('/')}|{me['source']}"
    st = state.setdefault(key, {"delivered": {}, "refused": {}})
    in_set = {n: files[n][0] for n in me["required"] if n in files}
    changed = any(st["delivered"].get(n) != sha for n, sha in in_set.items())
    results, todo = [], []
    for name, (sha, _) in files.items():
        if st["refused"].get(name) == sha:
            continue
        if name not in in_set or (changed and me["staged"].get(name) != sha):
            todo.append(name)
    for name in todo:
        sha, data = files[name]
        code, body = call(cfg, "/v1/files", data, {"X-File-Name": quote(name), "X-Sha256": sha,
                                                    "Content-Type": "application/octet-stream"})
        status = body.get("status", "rejected")
        if code in (401, 403):
            raise GatewayError(body.get("reason", f"HTTP {code}"))
        if status == "complete":
            st["delivered"] = dict(in_set)
        elif status != "staged":
            st["refused"][name] = sha
        write_json(state_path, state)
        results.append((name, status, body.get("reason", "")))
    missing = [n for n in me["required"] if n not in files]
    if changed and missing:
        results.append(("(bộ file)", "thiếu bộ", "thư mục còn thiếu: " + ", ".join(missing)))
    return results
