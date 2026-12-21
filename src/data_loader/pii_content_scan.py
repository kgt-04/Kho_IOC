"""Quét NỘI DUNG ô để tìm cột chứa dữ liệu cá nhân (số điện thoại, CCCD/CMND, email) mà tên cột không lộ ra.

Chỉ đếm và trả danh sách cột nghi ngờ, KHÔNG giữ giá trị. Cột chỉ bị "nghi ngờ", người rà quyết định thêm vào `pii_tokens`
(crawl_project/dbt_project.yml). Chỉ dùng stdlib để chạy được trong container nạp lẫn ở máy chủ.
"""
import re
from collections import defaultdict

PHONE = re.compile(r"(?<!\d)(?:\+?84|0)[35789](?:[\s.]?\d){8}(?!\d)")   # di động VN, có thể viết cách quãng
ID_NUMBER = re.compile(r"\d{12}")                                       # CCCD 12 số (cả ô là số); CMND 9 số báo nhầm với toạ độ, mã -> chỉ lọc theo tên cột
EMAIL = re.compile(r"[\w.+-]+@[\w-]+\.[\w.-]+")
JUNK = re.compile(r"[\s.\-]")


def kinds(text: str) -> list[str]:
    """Các loại dữ liệu cá nhân mà một giá trị có vẻ là."""
    found = []
    if PHONE.search(text):
        found.append("dien_thoai")
    if ID_NUMBER.fullmatch(JUNK.sub("", text)):
        found.append("cccd_cmnd")
    if EMAIL.search(text):
        found.append("email")
    return found


class ColumnScan:
    def __init__(self, min_hits: int = 5, min_share: float = 0.3):
        self.min_hits, self.min_share = min_hits, min_share
        self.seen = defaultdict(int)
        self.hits = defaultdict(lambda: defaultdict(int))

    def add(self, column: str, value) -> None:
        text = "" if value is None else str(value).strip()
        if not text:
            return
        self.seen[column] += 1
        for kind in kinds(text):
            self.hits[column][kind] += 1

    def suspects(self) -> dict:
        """{cột: {"kind", "hits", "seen"}} cho cột có đủ nhiều ô khớp (mặc định từ 30% và từ 5 ô)."""
        out = {}
        for column, by_kind in self.hits.items():
            kind, n = max(by_kind.items(), key=lambda kv: kv[1])
            if n >= self.min_hits and n / self.seen[column] >= self.min_share:
                out[column] = {"kind": kind, "hits": n, "seen": self.seen[column]}
        return out
