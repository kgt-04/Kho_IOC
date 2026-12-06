"""Kho mã kích hoạt: data/ingest/tokens.json chỉ lưu BĂM sha256 (mã ngẫu nhiên 256 bit), không lưu mã gốc."""
import hashlib
import hmac
import json
import os
import secrets
from datetime import datetime, timezone

DATA = os.environ.get("DATA_DIR", "/data")
TOKENS = os.path.join(DATA, "ingest", "tokens.json")


def now() -> str:
    return datetime.now(timezone.utc).astimezone().isoformat(timespec="seconds")


def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def load() -> dict:
    try:
        with open(TOKENS, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return {}


def save(data: dict):
    os.makedirs(os.path.dirname(TOKENS), exist_ok=True)
    tmp = TOKENS + ".tmp"
    with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.replace(tmp, TOKENS)


def create(source: str, unit: str):
    data = load()
    token_id, token = secrets.token_hex(4), "ioc_" + secrets.token_urlsafe(32)
    data[token_id] = {"hash": _hash(token), "source": source, "unit": unit, "created": now(), "revoked": None}
    save(data)
    return token_id, token


def revoke(token_id: str) -> bool:
    data = load()
    if token_id not in data:
        return False
    data[token_id]["revoked"] = data[token_id]["revoked"] or now()
    save(data)
    return True


def lookup(token: str):
    """Trả (id, bản ghi) khớp băm, kể cả mã đã thu hồi; (None, None) nếu không có."""
    digest = _hash(token)
    for token_id, rec in load().items():
        if hmac.compare_digest(rec["hash"], digest):
            return token_id, rec
    return None, None
