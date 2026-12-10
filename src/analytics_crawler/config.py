"""Cấu hình. Endpoint lấy từ recon trên analytics.laocai.gov.vn (data-hub-app)."""
import os
from pathlib import Path

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

BASE_URL = os.getenv("BASE_URL", "https://analytics.laocai.gov.vn").rstrip("/")
# Token JWT (TTL ~8h). Lấy từ trình duyệt: localStorage -> C_USER_DATA -> token
TOKEN = os.getenv("CRAWL_TOKEN", "")
# Tự làm mới token (đọc từ web app: GET {REFRESH_PATH} + header X-Refresh-Token -> userInfo.token/refreshToken).
# Cần CRAWL_REFRESH_TOKEN + CRAWL_USERNAME (localStorage: refreshToken, C_USER_DATA.userName).
REFRESH_TOKEN = os.getenv("CRAWL_REFRESH_TOKEN", "")
USERNAME = os.getenv("CRAWL_USERNAME", "")
REFRESH_PATH = os.getenv("REFRESH_PATH", "/api/user-app/auth/authenticate/{user}/refresh-token")
REFRESH_MARGIN_SEC = int(os.getenv("REFRESH_MARGIN_SEC", "600"))  # làm mới khi token còn < 10 phút

CONCURRENCY = int(os.getenv("CONCURRENCY", "2"))
DELAY_SEC = float(os.getenv("DELAY_SEC", "0.3"))
TIMEOUT_SEC = float(os.getenv("TIMEOUT_SEC", "60"))
MAX_RETRIES = int(os.getenv("MAX_RETRIES", "4"))
PAGE_SIZE = int(os.getenv("PAGE_SIZE", "500"))

DATA_DIR = Path(os.getenv("DATA_DIR", "data"))
DB_PATH = DATA_DIR / "crawl.sqlite"
RAW_DIR = DATA_DIR / "raw"

# Lưu dòng dữ liệu: full = rows.jsonl | gzip = rows.jsonl.gz | none = chỉ đếm/đối chiếu, không ghi file
STORAGE_MODE = os.getenv("STORAGE_MODE", "full").lower()
SAMPLE_ROWS = int(os.getenv("SAMPLE_ROWS", "0"))      # >0: chỉ lấy tối đa N dòng mỗi bảng (lấy mẫu); 0 = lấy hết
ROWS_DIR = Path(os.getenv("ROWS_DIR") or RAW_DIR)      # có thể trỏ sang ổ khác
MIN_FREE_GB = float(os.getenv("MIN_FREE_GB", "5"))      # dưới mức này job tự dừng
MAX_DATA_GB = float(os.getenv("MAX_DATA_GB", "0"))      # 0 = không giới hạn
TOKEN_WAIT_SEC = int(os.getenv("TOKEN_WAIT_SEC", "43200"))  # chờ token mới tối đa (mặc định 12h)

API = "/api/data-hub-app/api/v1"

# {name: (method, path)}
ENDPOINTS = {
    # Cả cây phân vùng trong 1 call (~6MB, 11.988 CSDL). Body {}.
    "tree":         ("POST", API + "/database/partition-group/tree/order"),
    "db_info":      ("GET",  API + "/database/{db_id}/info"),
    "db_summary":   ("GET",  API + "/database/{db_id}/tables/summary"),
    "tables":       ("POST", API + "/database/{db_id}/tables/list-internal-tables"),
    "table_schema": ("POST", API + "/database/{db_id}/tables/{table}/metadata/search"),
    "table_rows":   ("POST", API + "/database/{db_id}/tables/{table}/data/filter"),
}
