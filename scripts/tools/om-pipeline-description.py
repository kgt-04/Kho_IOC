"""Soạn mô tả pipeline OpenMetadata (module dùng chung, KHÔNG ghi gì): ghép phần tự sinh (om-pipeline-facts.py) với phần viết tay
(infra/openmetadata/dag-descriptions.yaml). Chỉ om-sync-airflow.py (ioc-airflow) và om-sync-gateway.py (ioc-collector) gọi để ghi.

Khối tự sinh nằm giữa dòng `[//]: # (auto:begin)` và `[//]: # (auto:end)`; chữ người dùng sửa tay ngoài khối được giữ nguyên.
"""
import importlib
import re
import sys
from collections import Counter
from pathlib import Path

import yaml

sys.dont_write_bytecode = True
facts = importlib.import_module("om-pipeline-facts")
CFG = yaml.safe_load((facts.ROOT / "infra" / "openmetadata" / "dag-descriptions.yaml").read_text(encoding="utf-8"))
# OpenMetadata xóa chú thích HTML khi lưu, nên dùng chú thích markdown dạng link-reference (không hiện khi vẽ)
BEGIN, END, TASK_MARK = "[//]: # (auto:begin)", "[//]: # (auto:end)", "\n\n[//]: # (auto)"
AIRFLOW, STATUS = "http://127.0.0.1:8085", "http://127.0.0.1:8090/trang-thai/"
NONE = "(chưa có mô tả viết tay)"
LEGACY = ("**Kích hoạt / lịch:**", "Lịch: ", "Tool `ioc-collector` trên máy cán bộ", "**Bảng do DAG này sinh ra")  # mô tả tự sinh đời cũ


def merge(existing: str | None, auto: str) -> str:
    """Thay đúng khối tự sinh; mô tả cũ do script đời trước ghi thì thay hẳn; chữ tay khác thì giữ và thêm khối vào cuối."""
    auto = re.sub(r"<([^<>\n]{1,40})>", r"{\1}", auto)  # OM coi <chữ> là thẻ HTML và làm hỏng cả mô tả
    block, existing = f"{BEGIN}\n\n{auto}\n\n{END}", existing or ""
    if BEGIN in existing and END in existing:
        head, rest = existing.split(BEGIN, 1)
        return head + block + rest.split(END, 1)[1]
    if not existing.strip() or any(x in existing for x in LEGACY):
        return block
    return existing.rstrip() + "\n\n" + block


def manual(dag_id: str, source: str = "dag") -> dict:
    """Phần viết tay: mặc định theo tiền tố, DAG riêng đè lên."""
    base = next((v for k, v in CFG["nhom"].items() if dag_id.startswith(k)), {}) if source == "dag" else {}
    own = CFG[source].get(dag_id, {})
    return {**base, **own, "tasks": {**base.get("tasks", {}), **own.get("tasks", {})}}


def task_text(task_id: str, cfg: dict) -> str:
    if task_id in cfg["tasks"]:
        return cfg["tasks"][task_id]
    for p in CFG["mau_task"]:
        if m := re.match(p["khop"], task_id):
            return p["mo_ta"].format(**m.groupdict())
    return NONE


def task_descriptions(dag_id: str, tasks: list[dict], source: str = "dag") -> dict:
    cfg = manual(dag_id, source)
    return {t["task_id"]: task_text(t["task_id"], cfg) + TASK_MARK for t in tasks}


def keep_task_text(old: str | None, new: str) -> str:
    """Task có mô tả do người sửa tay (không mang dấu TASK_MARK) thì giữ."""
    return old if old and TASK_MARK not in old else new


def limits(d: dict, tasks: list[dict]) -> str:
    pools = Counter(t.get("pool") for t in tasks if t.get("pool") and t["pool"] != "default_pool")
    retries = Counter(int(t["retries"]) for t in tasks if t.get("retries") is not None)
    text = f"Tối đa {d.get('max_active_runs', 1)} lần chạy cùng lúc (`max_active_runs`), {d.get('max_active_tasks', '?')} task song song."
    if pools:
        text += f" Pool: `{pools.most_common(1)[0][0]}` ({sum(pools.values())} task)."
    if retries:
        text += f" Thử lại {retries.most_common(1)[0][0]} lần."
    return text


def _section(title: str, body: str) -> str:
    return f"**{title}:** {body}" if body else ""


def build(dag_id: str, d: dict, tasks: list[dict]) -> str:
    """Mô tả tự sinh cho một DAG Airflow (d = /dags/<id>/details, tasks = /dags/<id>/tasks)."""
    cfg, f = manual(dag_id), facts.dbt_facts(dag_id)
    wait, notify = facts.waits_notifies(dag_id, d)
    tags = ", ".join(t["name"] if isinstance(t, dict) else t for t in d.get("tags") or [])
    state = "ĐANG TẠM DỪNG." if d.get("is_paused") else "Đang bật."
    lam = cfg.get("lam_gi") or (d.get("description") or "").strip() or NONE
    when = cfg.get("kich_hoat") or facts.schedule_text(d) + "."
    parts = [
        _section("Làm gì", lam),
        _section("Kích hoạt / lịch", f"{when} {state} {limits(d, tasks)}"),
        _section("Lấy dữ liệu từ", (f.get("reads", "") + " " + cfg.get("lay_tu", "")).strip() or NONE),
        _section("Ghi vào", cfg.get("ghi_vao") or f.get("writes") or NONE),
        _section("Gọi những gì", cfg.get("goi_gi") or NONE),
        "**Các bước:**\n\n" + "\n".join(f"{i}. {s}" for i, s in enumerate(facts.steps(tasks, lambda t: task_text(t, cfg)), 1)),
        _section("Chờ DAG nào", cfg.get("cho") or wait),
        _section("Báo cho", cfg.get("bao") or notify),
        _section("Khi lỗi", cfg.get("khi_loi") or NONE),
        _section("Ghi chú", cfg.get("ghi_chu")),
        f"**Xem ở đâu:** [Airflow]({AIRFLOW}/dags/{dag_id}) · [Trang tình trạng hệ thống]({STATUS}). Nhãn: {tags or '–'}.",
    ]
    return "\n\n".join(p for p in parts if p)


def build_collector(name: str, extra: str) -> str:
    """Mô tả pipeline ioc-collector.<name>; `extra` = bảng đơn vị được cấp mã (không chứa mã/token)."""
    cfg = manual(name, "collector")
    parts = [_section("Làm gì", cfg["lam_gi"]), _section("Kích hoạt / lịch", cfg["kich_hoat"]),
             _section("Lấy dữ liệu từ", cfg["lay_tu"]), _section("Ghi vào", cfg["ghi_vao"]), _section("Gọi những gì", cfg["goi_gi"]),
             "**Các bước:**\n\n" + "\n".join(f"{i}. `{t}` -> {x}" for i, (t, x) in enumerate(cfg["tasks"].items(), 1)),
             _section("Chờ DAG nào", cfg["cho"]), _section("Báo cho", cfg["bao"]), _section("Khi lỗi", cfg["khi_loi"]),
             f"**Đơn vị được cấp mã:**\n\n{extra}", f"**Xem ở đâu:** [Trang tình trạng hệ thống]({STATUS}), tab Executions của pipeline này."]
    return "\n\n".join(parts)
