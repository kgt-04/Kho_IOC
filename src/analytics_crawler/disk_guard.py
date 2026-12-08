"""Chốt chặn đĩa: dừng job trước khi đầy ổ. Kiểm tra dung lượng trống + tổng byte job đã ghi."""
import shutil
import threading

import config

_lock = threading.Lock()
_written = 0


def add_written(n: int):
    global _written
    with _lock:
        _written += n


def written() -> int:
    return _written


def problem() -> str | None:
    """Trả lý do cần dừng, hoặc None nếu ổn."""
    if config.STORAGE_MODE == "none":
        return None
    config.ROWS_DIR.mkdir(parents=True, exist_ok=True)
    free_gb = shutil.disk_usage(config.ROWS_DIR).free / 1e9
    if free_gb < config.MIN_FREE_GB:
        return f"Ổ đĩa chỉ còn {free_gb:.1f}GB trống (< MIN_FREE_GB={config.MIN_FREE_GB})"
    if config.MAX_DATA_GB and _written / 1e9 >= config.MAX_DATA_GB:
        return f"Đã ghi {_written / 1e9:.1f}GB (>= MAX_DATA_GB={config.MAX_DATA_GB})"
    return None
