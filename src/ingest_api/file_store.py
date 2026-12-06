"""Hợp đồng, vùng chờ đủ bộ (staging), cách ly, chuyển vào inbox và nhật ký JSONL."""
import hashlib
import json
import os
import re
import shutil
import threading
import time

from token_store import DATA, now

ROOT = os.path.join(DATA, "ingest")
LOG = os.path.join(ROOT, "access.log.jsonl")
ALLOWED_EXT = (".csv", ".xlsx")
KEEP_ARCHIVES = 5
_lock = threading.Lock()      # staging + chuyển bộ: tuần tự (lưu lượng nhỏ)
_log_lock = threading.Lock()


def contract_files(source: str) -> list:
    """Danh sách tên file của hợp đồng. Image không có PyYAML: đọc các dòng `    file: <tên>` (thụt 4 cách)."""
    try:
        with open(os.path.join(DATA, "contracts", f"{source}.yml"), encoding="utf-8") as f:
            text = f.read()
    except FileNotFoundError:
        return []
    return re.findall(r"""^ {4}file:[ \t]*["']?([^"'#\r\n]+?)["']?[ \t]*(?:#.*)?$""", text, re.M)


def safe_name(name: str) -> bool:
    return (0 < len(name) <= 150 and not name.startswith(".") and not re.search(r'[/\\:\x00-\x1f]', name)
            and name == os.path.basename(name))


def sha256_of(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def staging_dir(source: str) -> str:
    return os.path.join(ROOT, "staging", source)


def staged(source: str) -> dict:
    d = staging_dir(source)
    if not os.path.isdir(d):
        return {}
    return {n: sha256_of(os.path.join(d, n)) for n in sorted(os.listdir(d))}


def quarantine(source: str, name: str, tmp: str) -> str:
    d = os.path.join(ROOT, "quarantine", source)
    os.makedirs(d, exist_ok=True)
    dest = os.path.join(d, f"{time.strftime('%Y%m%d-%H%M%S')}-{time.time_ns() % 10**6:06d}-{name}")
    os.replace(tmp, dest)
    return os.path.relpath(dest, DATA)


def _promote(source: str):
    """Đổi cả thư mục: inbox cũ -> archive, staging đủ bộ -> inbox (rename cùng ổ đĩa, không có file dở dang)."""
    inbox = os.path.join(DATA, "inbox", source)
    archive = os.path.join(ROOT, "archive", source)
    os.makedirs(archive, exist_ok=True)
    os.makedirs(os.path.dirname(inbox), exist_ok=True)
    old = os.path.join(archive, f"{time.strftime('%Y%m%d-%H%M%S')}-{time.time_ns() % 10**6:06d}")
    had_old = os.path.isdir(inbox)
    if had_old:
        os.rename(inbox, old)
    try:
        for name in os.listdir(staging_dir(source)):   # mtime mới để sensor Airflow chắc chắn thấy thay đổi
            os.utime(os.path.join(staging_dir(source), name))
        os.rename(staging_dir(source), inbox)
    except OSError:
        if had_old:
            os.rename(old, inbox)
        raise
    for stale in sorted(os.listdir(archive))[:-KEEP_ARCHIVES]:
        shutil.rmtree(os.path.join(archive, stale), ignore_errors=True)


def accept(source: str, name: str, tmp: str, required: list):
    """Đưa file hợp lệ vào staging; đủ bộ thì chuyển vào inbox. Trả (đủ_bộ, file_còn_thiếu)."""
    with _lock:
        os.makedirs(staging_dir(source), exist_ok=True)
        os.replace(tmp, os.path.join(staging_dir(source), name))
        missing = [n for n in required if not os.path.isfile(os.path.join(staging_dir(source), n))]
        if not missing:
            for extra in set(os.listdir(staging_dir(source))) - set(required):   # hợp đồng đã bỏ file
                quarantine(source, extra, os.path.join(staging_dir(source), extra))
            _promote(source)
        return not missing, missing


def log(**entry):
    os.makedirs(ROOT, exist_ok=True)
    with _log_lock, open(LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps({"time": now(), **entry}, ensure_ascii=False) + "\n")


def history(source: str, limit: int = 100) -> list:
    if not os.path.exists(LOG):
        return []
    with open(LOG, encoding="utf-8") as f:
        rows = [json.loads(line) for line in f if line.strip()]
    return [r for r in rows if r.get("source") == source][-limit:]
