"""Dữ kiện tự sinh cho mô tả pipeline OpenMetadata: lịch (diễn giải), quan hệ Asset, bảng đọc/ghi từ manifest dbt, danh sách bước.

Chỉ tính toán, KHÔNG gọi API ghi. Dùng bởi om-pipeline-description.py. Manifest đọc qua lakehouse_dag_groups
(nguồn sự thật duy nhất việc chia model vào DAG); thiếu manifest thì bỏ phần đọc/ghi, không lỗi.
"""
import os
import re
import sys
from collections import defaultdict
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
os.environ.setdefault("DBT_PROJECT_DIR", str(ROOT / "src" / "dbt_lakehouse"))
sys.path.insert(0, str(ROOT / "src" / "airflow" / "dags"))
try:
    import lakehouse_dag_groups as groups
    GROUPS = groups.grouped()
    UNUSED = groups.unused_raw_models()
except Exception:  # thiếu manifest hoặc module: vẫn mô tả được phần còn lại
    groups, GROUPS, UNUSED = None, {}, set()


def cron_text(cron: str) -> str:
    if m := re.fullmatch(r"\*/(\d+) \* \* \* \*", cron):
        return f"Mỗi {m[1]} phút"
    if m := re.fullmatch(r"(\d+) (\d+) \* \* \*", cron):
        return f"Hằng ngày {int(m[2]):02d}:{int(m[1]):02d} giờ VN"
    return f"Theo lịch cron `{cron}`"


def asset_dags(expr) -> list[str]:
    """Tên DAG phát các Asset trong asset_expression của Airflow."""
    names = re.findall(r"'name': 'lakehouse/([^']+)'", str(expr))
    return [("core_silver_dwh" if n == "core_silver_dwh" else "ingest_raw_" + n.removeprefix("raw/")) for n in names]


def schedule_text(d: dict) -> str:
    summary, expr = d.get("timetable_summary"), d.get("asset_expression")
    if expr:
        up = asset_dags(expr)
        who = f"DAG `{up[0]}`" if len(up) == 1 else f"đủ {len(up)} DAG `ingest_raw_*`" if up[0].startswith("ingest_raw_") else ", ".join(up)
        return f"Tự chạy khi {who} xong (Asset)"
    if summary == "@continuous":
        return "Chạy liên tục (xong vòng này tự mở vòng kế)"
    if not summary or summary in ("None", "Never"):
        return "Bấm tay (Trigger), không có lịch"
    return cron_text(summary)


def waits_notifies(dag_id: str, d: dict) -> tuple[str, str]:
    up = asset_dags(d.get("asset_expression")) if d.get("asset_expression") else []
    wait = ("Chờ " + (f"đủ {len(up)} DAG `ingest_raw_*`" if len(up) > 1 else f"`{up[0]}`") + " báo xong (Asset).") if up else "Không chờ DAG nào."
    if dag_id.startswith("ingest_raw_"):
        return wait, "`core_silver_dwh` (Asset `lakehouse/raw/" + dag_id.removeprefix("ingest_raw_") + "`)."
    if dag_id == "core_silver_dwh":
        marts = [k for k in GROUPS if k.startswith("mart_")]
        return wait, ("cả " + str(len(marts)) + " DAG `mart_*` (Asset `lakehouse/core_silver_dwh`).") if marts else "các DAG `mart_*`."
    if dag_id.startswith("mart_"):
        return wait, "không phát Asset; Superset/BI đọc bảng `mart_*` trực tiếp."
    return wait, "không phát Asset."


def _names(items, limit=14):
    items = sorted(items)
    return ", ".join(f"`{x}`" for x in items[:limit]) + (f" và {len(items) - limit} bảng khác" if len(items) > limit else "")


def dbt_facts(dag_id: str) -> dict:
    """Đọc/ghi của DAG dbt từ manifest ('' nếu DAG không phải dbt hoặc thiếu manifest)."""
    members = GROUPS.get(dag_id)
    if not members:
        return {}
    own = {n["unique_id"] for n in members}
    if dag_id.startswith("ingest_raw_"):
        bySchema, used, unused = defaultdict(set), set(), set()
        for n in members:
            srcs = [x.split(".")[2].removeprefix("src_ioc__") + "." + x.split(".")[3] for x in n["depends_on"]["nodes"] if x.startswith("source.")]
            for s in srcs or ["(đã unpivot ở nguồn)." + n["alias"]]:
                bySchema[s.split(".")[0]].add(s.split(".")[1])
                (unused if n["name"] in UNUSED else used).add(s.split(".")[1])
        reads = "Postgres `ioc_laocai`, " + "; ".join(f"schema `{k}` ({len(v)} bảng)" for k, v in sorted(bySchema.items())) + ". "
        reads += f"Đã có model tầng sau dùng ({len(used)}): {_names(used, 40) or 'không'}. "
        reads += f"Chưa model nào dùng ({len(unused)}, tag `co_model_chua_dung`, vẫn nạp): {_names(unused, 40)}." if unused else "Mọi bảng đều có model tầng sau dùng."
        return {"reads": reads, "writes": f"Iceberg schema `raw`: {len(members)} bảng dạng `raw.NHÓM__BẢNG` (vd `raw.{members[0]['alias']}`); kết quả đối chiếu số dòng ghi vào `gov.recon_result`."}
    if dag_id == "core_silver_dwh":
        kinds = defaultdict(lambda: defaultdict(int))
        for n in members:
            kinds["seed" if n["resource_type"] == "seed" else n["schema"]][n["name"].split("_")[0] + "_*"] += 1
        raw = sum(len(v) for k, v in GROUPS.items() if k.startswith("ingest_raw_"))
        return {"reads": f"{raw} bảng raw của {sum(k.startswith('ingest_raw_') for k in GROUPS)} DAG `ingest_raw_*`.",
                "writes": f"{len(members)} model/seed: " + "; ".join(f"`{k}`: " + ", ".join(f"{p} {c}" for p, c in sorted(v.items())) for k, v in sorted(kinds.items())) + " (Iceberg; seed là sổ cột cá nhân)."}
    parents = {p for n in members for p in n["depends_on"]["nodes"] if p.startswith("model.")} - own
    mart_models = [n for n in members if n["original_file_path"].startswith("models/mart/")]
    dq_models = [n for n in members if n["original_file_path"].startswith("models/dq/")]
    schema = mart_models[0]["schema"] if mart_models else "dq"
    published = _names([schema + "." + n["alias"] for n in mart_models])
    writes = f"`audit_{schema}.*` (bản nháp để kiểm), sau khi test đạt công bố thành {published} ({len(mart_models)} bảng mart)."
    if dq_models:
        writes += f" Ghi thẳng {len(dq_models)} bảng `dq.*` (tầng chất lượng)."
    return {"reads": f"{len(parents)} bảng silver/dwh: {_names(p.split('.')[-1] for p in parents)}.", "writes": writes}


def steps(tasks: list[dict], text_of) -> list[str]:
    """Danh sách bước theo thứ tự phụ thuộc; task Cosmos cùng tiền tố (raw./core./dq.) gộp thành một dòng."""
    byid = {t["task_id"]: t for t in tasks}
    indeg = {i: 0 for i in byid}
    for t in tasks:
        for d in t.get("downstream_task_ids") or []:
            if d in indeg:
                indeg[d] += 1
    ready, order = sorted(i for i, v in indeg.items() if v == 0), []
    while ready:
        i = ready.pop(0)
        order.append(i)
        for d in sorted(byid[i].get("downstream_task_ids") or []):
            if d in indeg:
                indeg[d] -= 1
                if indeg[d] == 0:
                    ready.append(d)
    out, seen = [], set()
    for i in order or sorted(byid):
        pre = re.match(r"^(raw|core|dq)\.", i)
        if pre:
            if pre[1] in seen:
                continue
            seen.add(pre[1])
            members = [x for x in byid if x.startswith(pre[1] + ".")]
            runs = sum(bool(re.search(r"[._]run$", x)) for x in members)
            out.append(f"`{pre[1]}.*` ({runs} task dựng bảng, {len(members) - runs} task kiểm tra) -> {text_of(pre[1] + '.TÊN_BẢNG.run')}" + (" Sau đó kiểm tra từng bảng." if len(members) > runs else ""))
        else:
            out.append(f"`{i}` -> {text_of(i)}")
    return out
