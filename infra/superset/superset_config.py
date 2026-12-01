"""Cấu hình Apache Superset cho IOC Lào Cai (UAT, máy 10 GB RAM).

Gọn nhẹ: KHÔNG Celery/Redis; tắt Alerts & Reports, thumbnails, telemetry. Cache = bộ nhớ tiến trình.
Mọi bí mật lấy từ biến môi trường (docker-compose), không hard-code.
"""
import os

SECRET_KEY = os.environ["SUPERSET_SECRET_KEY"]
SQLALCHEMY_DATABASE_URI = (
    f"postgresql+psycopg2://superset:{os.environ['SUPERSET_PG_PASSWORD']}"
    f"@{os.environ.get('SUPERSET_PG_HOST', 'dwh-postgres')}:5432/superset"
)

# Không có Celery -> không chạy tác vụ nền nặng.
FEATURE_FLAGS = {
    "ALERT_REPORTS": False,
    "THUMBNAILS": False,
    "DASHBOARD_RBAC": True,        # gán dashboard cho từng vai trò
    "ENABLE_TEMPLATE_PROCESSING": False,
}
THUMBNAIL_SELENIUM_USER = None
SCREENSHOT_LOCATE_WAIT = 0

CACHE_CONFIG = {"CACHE_TYPE": "SimpleCache", "CACHE_DEFAULT_TIMEOUT": 300}
DATA_CACHE_CONFIG = CACHE_CONFIG
FILTER_STATE_CACHE_CONFIG = CACHE_CONFIG
EXPLORE_FORM_DATA_CACHE_CONFIG = CACHE_CONFIG

# Giới hạn tài nguyên truy vấn
ROW_LIMIT = 5000
SQL_MAX_ROW = 10000
SUPERSET_WEBSERVER_TIMEOUT = 120
SQLLAB_TIMEOUT = 120

# Giao diện/ngôn ngữ: giữ tiếng Anh cho UI Superset; nội dung (tên dashboard/cột) là tiếng Việt
BABEL_DEFAULT_LOCALE = "en"
LANGUAGES = {"en": {"flag": "us", "name": "English"}}

# Chỉ truy cập qua localhost -> không cần Talisman; bật CSRF mặc định (script dùng token)
TALISMAN_ENABLED = False
WTF_CSRF_ENABLED = True
ENABLE_PROXY_FIX = True
SQLLAB_CTAS_NO_LIMIT = False
PREVENT_UNSAFE_DB_CONNECTIONS = True
SCARF_ANALYTICS = False
