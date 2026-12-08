"""Tiện ích token JWT + .env (dùng chung client/UI). Không bao giờ log giá trị token."""
import base64
import json
import re
import time
from pathlib import Path

from dotenv import dotenv_values

ENV_PATH = Path(__file__).resolve().parent / ".env"
JWT_RE = re.compile(r"^[\w-]+\.[\w-]+\.[\w-]+$")
REFRESH_RE = re.compile(r"^[\w.~+/=-]{8,4000}$")
USER_RE = re.compile(r"^[\w.@-]{1,100}$")


def jwt_claims(tok: str) -> dict | None:
    try:
        p = tok.split(".")[1]
        return json.loads(base64.urlsafe_b64decode(p + "=" * (-len(p) % 4)))
    except Exception:  # noqa: BLE001
        return None


def is_expired(tok: str) -> bool:
    exp = (jwt_claims(tok) or {}).get("exp")
    return bool(exp and exp <= time.time())


def read_env_token() -> str:
    return (dotenv_values(ENV_PATH).get("CRAWL_TOKEN") or "").strip()


def read_env(key: str) -> str:
    return (dotenv_values(ENV_PATH).get(key) or "").strip()


def write_env(values: dict):
    """Ghi/thay các khoá trong .env (giữ nguyên dòng khác), nguyên tử, quyền 600."""
    lines = ENV_PATH.read_text(encoding="utf-8").splitlines() if ENV_PATH.exists() else []
    todo, out = dict(values), []
    for ln in lines:
        k = ln.split("=", 1)[0]
        out.append(f"{k}={todo.pop(k)}" if k in todo else ln)
    out += [f"{k}={v}" for k, v in todo.items()]
    tmp = ENV_PATH.with_suffix(".tmp")
    tmp.write_text("\n".join(out) + "\n", encoding="utf-8")
    tmp.chmod(0o600)
    tmp.replace(ENV_PATH)


def write_env_token(tok: str):
    if not JWT_RE.match(tok) or not jwt_claims(tok):
        raise ValueError("Token không đúng định dạng JWT")
    if is_expired(tok):
        raise ValueError("Token này đã hết hạn")
    write_env({"CRAWL_TOKEN": tok})
