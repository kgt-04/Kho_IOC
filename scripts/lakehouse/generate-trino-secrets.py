#!/usr/bin/env python3
"""Sinh bí mật cho Trino (KHÔNG commit): infra/trino/secrets/
  - trino.pem       : khóa riêng + chứng chỉ tự ký (Trino HTTPS), SAN = trino, localhost, 127.0.0.1
  - trino-cert.pem  : chỉ chứng chỉ (cho client: dbt, Metabase, DBeaver kiểm tra TLS)
  - password.db     : user admin / dbt / bi, mật khẩu bcrypt (cost 10) lấy từ .env

Chạy:  set -a; . ./.env; set +a; python3 scripts/lakehouse/generate-trino-secrets.py [--force]
"""
import os
import subprocess
import sys
from pathlib import Path

import bcrypt

OUT = Path(__file__).resolve().parents[2] / "infra" / "trino" / "secrets"
USERS = {"admin": "TRINO_ADMIN_PASSWORD", "dbt": "TRINO_DBT_PASSWORD", "bi": "TRINO_BI_PASSWORD"}


def make_cert(force: bool) -> None:
    pem, cert = OUT / "trino.pem", OUT / "trino-cert.pem"
    if pem.exists() and not force:
        print("giữ nguyên chứng chỉ có sẵn (dùng --force để tạo lại)")
        return
    key = OUT / "trino-key.tmp"
    subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "825",
                    "-keyout", str(key), "-out", str(cert), "-subj", "/CN=trino",
                    "-addext", "subjectAltName=DNS:trino,DNS:localhost,IP:127.0.0.1"],
                   check=True, capture_output=True)
    pem.write_bytes(key.read_bytes() + cert.read_bytes())
    key.unlink()
    pem.chmod(0o600)
    cert.chmod(0o644)
    print("đã tạo trino.pem + trino-cert.pem")


def make_password_db() -> None:
    lines = []
    for user, env in USERS.items():
        pw = os.environ.get(env)
        if not pw:
            sys.exit(f"Thiếu biến {env} — nạp .env trước")
        h = bcrypt.hashpw(pw.encode(), bcrypt.gensalt(rounds=10)).decode()
        lines.append(f"{user}:{h.replace('$2b$', '$2y$', 1)}")  # Trino yêu cầu tiền tố $2y$
    db = OUT / "password.db"
    db.write_text("\n".join(lines) + "\n")
    db.chmod(0o600)
    print(f"đã tạo password.db ({', '.join(USERS)})")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    make_cert("--force" in sys.argv)
    make_password_db()
