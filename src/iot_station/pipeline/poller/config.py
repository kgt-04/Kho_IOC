"""Cấu hình poller từ biến môi trường. Key không bao giờ được log."""
import os


def _int(name: str, default: int) -> int:
    return int(os.environ.get(name, default))


PARTNER_KEY = os.environ.get("PARTNER_KEY", "")
API_BASE_URL = os.environ.get("API_BASE_URL", "https://iot.ccam.io.vn/v1/open").rstrip("/")
DATABASE_URL = os.environ.get("DATABASE_URL", "")
POLL_INTERVAL_SEC = _int("POLL_INTERVAL_SEC", 30)   # chu kỳ poll (giây)
WORKERS = _int("WORKERS", 8)                          # số request chi tiết song song
HTTP_TIMEOUT_SEC = _int("HTTP_TIMEOUT_SEC", 20)
PAGE_SIZE = _int("PAGE_SIZE", 200)                    # API cho tối đa 200
MAX_RETRIES = _int("MAX_RETRIES", 3)
MAX_RPS = float(os.environ.get("MAX_RPS", 10))          # tổng request/giây tối đa
AUTH_BACKOFF_SEC = _int("AUTH_BACKOFF_SEC", 300)      # chờ khi key bị từ chối (401/403)
LOG_LEVEL = os.environ.get("LOG_LEVEL", "INFO")
# Ghi kép JSON gốc vào Redpanda/Kafka (pha 10a). Rỗng = tắt (chạy độc lập như stack cũ).
KAFKA_BOOTSTRAP = os.environ.get("KAFKA_BOOTSTRAP", "")
KAFKA_TOPIC = os.environ.get("KAFKA_TOPIC", "iot.stations.raw")


def validate() -> None:
    if not PARTNER_KEY:
        raise SystemExit("Thiếu PARTNER_KEY")
    if not DATABASE_URL:
        raise SystemExit("Thiếu DATABASE_URL")
