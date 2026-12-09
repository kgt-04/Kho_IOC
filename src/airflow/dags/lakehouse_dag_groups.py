"""Phân chia model/seed của dbt project vào các DAG lakehouse (nguồn sự thật duy nhất; không import Airflow).

ingest_raw_<schema nguồn> -> core_silver_dwh -> mart_<lĩnh vực>, nối bằng Airflow Asset.
Kiểm chứng phủ đủ: scripts/tools/check-dag-coverage.py.
"""
import json
import os
import re
from functools import lru_cache
from pathlib import Path

MANIFEST = Path(os.getenv("DBT_PROJECT_DIR", "/opt/dbt")) / "target" / "manifest.json"
CORE_DAG = "core_silver_dwh"
RAW_PREFIX = "ingest_raw_"
MART_PREFIX = "mart_"
DQ_MART_DAG = "mart_chat_luong_du_lieu"  # models/dq đi cùng mart chất lượng dữ liệu (mart duy nhất đọc dq)
# Test singular không gắn model nào / phải chạy ở thời điểm cụ thể: task riêng trong core_silver_dwh
RECON_TEST = "assert_recon_latest_ok"   # chốt chặn trước silver: mọi đối chiếu raw mới nhất phải đạt
PII_TEST = "assert_no_pii_columns"      # sau khi dựng xong silver/dwh


@lru_cache(maxsize=1)
def nodes() -> dict:
    """Node trong manifest (gồm nhánh CDC khi var cdc_enabled bật: model raw_cdc_state_* nằm trong ingest_raw_cdc_ioc)."""
    all_nodes = json.loads(MANIFEST.read_text())["nodes"]
    # nhánh `crawl` do DAG nap_crawl_analytics dựng (cần token, chạy tay): không vào core/mart đêm
    crawl = {k for k, n in all_nodes.items() if "crawl" in n.get("tags", [])}
    return {k: n for k, n in all_nodes.items() if k not in crawl and not crawl & set(n["depends_on"].get("nodes", []))}


def dag_of(node: dict) -> str | None:
    """DAG sở hữu một model/seed; None = chưa phân loại (script kiểm chứng sẽ báo lỗi)."""
    if node["resource_type"] == "seed":
        return CORE_DAG
    path = node["original_file_path"]
    name = node["name"]
    if path.startswith("models/raw/cdc/"):
        return RAW_PREFIX + "cdc_ioc"
    if path.startswith("models/raw/"):
        if name.startswith(("raw_bieu_so_lieu__", "raw_bieu_cot", "raw_bieu_danh_muc")):
            return RAW_PREFIX + "bieu_phang"
        m = re.match(r"raw_([a-z0-9_]+?)__", name)
        return RAW_PREFIX + m.group(1) if m and path.startswith("models/raw/generated/") else None
    if path.startswith(("models/silver/", "models/dwh/")):
        return CORE_DAG
    if path.startswith("models/dq/"):
        return DQ_MART_DAG
    if path.startswith("models/mart/"):
        return MART_PREFIX + path.split("/")[2]
    return None


def grouped() -> dict[str, list[dict]]:
    out: dict[str, list[dict]] = {}
    for node in nodes().values():
        if node["resource_type"] in ("model", "seed"):
            dag_id = dag_of(node)
            if dag_id:
                out.setdefault(dag_id, []).append(node)
    return {k: sorted(v, key=lambda n: n["name"]) for k, v in sorted(out.items())}


def _rank(dag_id: str) -> int:
    return 0 if dag_id.startswith(RAW_PREFIX) else 1 if dag_id == CORE_DAG else 2


def foreign_tests(dag_id: str) -> list[str]:
    """Test chạm model của DAG này nhưng thuộc DAG phía sau (vd đối chiếu mart với dwh): phải loại khỏi DAG này.

    Test có model cha ở nhiều DAG thuộc về DAG hạ lưu nhất (mart > core > raw).
    """
    all_nodes = nodes()
    out = []
    for n in all_nodes.values():
        if n["resource_type"] != "test":
            continue
        owners = {dag_of(all_nodes[p]) for p in n["depends_on"]["nodes"] if p in all_nodes} - {None}
        if dag_id in owners and any(_rank(o) > _rank(dag_id) for o in owners):
            out.append(n["name"])
    return sorted(out)


def mart_tests() -> list[str]:
    """Test có model mart làm cha: chạy ở bước ghi-và-kiểm của mart (WAP), không chạy ở nhóm dq (khi đó mart còn là bản cũ)."""
    all_nodes = nodes()
    return sorted(n["name"] for n in all_nodes.values() if n["resource_type"] == "test"
                  and any(p in all_nodes and all_nodes[p].get("original_file_path", "").startswith("models/mart/")
                          for p in n["depends_on"]["nodes"]))


def select_paths(members: list[dict]) -> list[str]:
    """Selector Cosmos theo đường dẫn file (không cần sửa dbt_project.yml để gắn tag)."""
    return [f"path:{n['original_file_path']}" for n in members]


def unused_raw_models() -> set[str]:
    """Tên model raw không model nào phía sau ref tới (chỉ để gắn nhãn, vẫn nạp bình thường)."""
    used = {dep for n in nodes().values() if n["resource_type"] == "model" for dep in n["depends_on"]["nodes"]}
    return {n["name"] for k, n in nodes().items()
            if n["resource_type"] == "model" and n["original_file_path"].startswith("models/raw/") and k not in used}
