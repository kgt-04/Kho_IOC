#!/usr/bin/env python3
"""Sinh TỪ ĐIỂN DỮ LIỆU của lakehouse từ artifact dbt. Chỉ ĐỌC file; không gọi Trino, không chạy dbt.

  /opt/venv/bin/python gen-tu-dien-du-lieu.py [--out DIR] [--target DIR] [--om-desc FILE] [--pii FILE] [--loader DIR]

Nguồn:
  manifest.json  danh sách model/nguồn/test, mô tả bảng/cột khai báo trong yml, quan hệ cha (depends_on)
  catalog.json   cột + kiểu thật (do `dbt docs generate`; cũ hơn manifest thì chỉ phủ phần đã sinh)
  catalog-descriptions.yaml (infra/openmetadata) mô tả cột/bảng tiếng Việt dùng chung với OpenMetadata
  pii_register.csv + SENSITIVE/APPROVED của giam_sat_san_pham.py  cờ dữ liệu cá nhân
Kết quả (ghi đè, thư mục --out, mặc định docs/tu-dien-du-lieu): tong-quan.md, raw.md, silver.md, dwh.md, mart.md, dq.md,
tu-dien-du-lieu.xlsx (sheet Tổng quan, Bảng, Cột, Độ phủ mô tả). Không đụng README.md của thư mục.
Chạy lại sau mỗi lần đổi model/mô tả (và sau `dbt docs generate` nếu muốn có đủ cột mới).
"""
import argparse
import csv
import importlib.util
import json
import re
import sys
from collections import Counter, defaultdict
from datetime import datetime
from pathlib import Path

import yaml

_P = Path(__file__).resolve().parents
ROOT = _P[2] if len(_P) > 2 else Path("/nonexistent")   # chạy lẻ trong container: dùng --out/--target hoặc đường dẫn /opt/...
LAYERS = ("raw", "silver", "dwh", "mart", "dq")
LAYER_VI = {"raw": "Raw (nạp nguyên bản từ nguồn)", "silver": "Silver (làm sạch, chuẩn hóa)", "dwh": "DWH (dim/fct dùng chung)",
            "mart": "Mart (sản phẩm cho dashboard)", "dq": "DQ (phép kiểm tra chất lượng)"}


def first_existing(*paths):
    for p in paths:
        if p and Path(p).exists():
            return Path(p)
    return None


def layer_of(schema):
    if schema.startswith("mart_") or schema == "mart":
        return "mart"
    return schema if schema in LAYERS else schema


def load_json(p):
    return json.loads(Path(p).read_text(encoding="utf-8"))


def load_pii_tools(loader_dir):
    """Lấy SENSITIVE/APPROVED từ giam_sat_san_pham.py để từ điển và giám sát dùng chung một định nghĩa."""
    f = first_existing(loader_dir and Path(loader_dir) / "giam_sat_san_pham.py", ROOT / "src/data_loader/giam_sat_san_pham.py",
                       "/opt/loader/giam_sat_san_pham.py")
    if not f:
        print("CẢNH BÁO: không thấy giam_sat_san_pham.py, bỏ qua cờ nghi cá nhân theo tên cột", file=sys.stderr)
        return re.compile(r"(?!x)x"), {}
    sys.path.insert(0, str(f.parent))
    spec = importlib.util.spec_from_file_location("giam_sat_san_pham", f)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)   # nạp lakehouse_writer lười, không cần thư viện trino
    return mod.SENSITIVE, mod.APPROVED


def short(text, n):
    text = " ".join(str(text or "").split())
    return text if len(text) <= n else text[: n - 1] + "…"


def build(target, om_desc_file, pii_file, loader_dir, raw_extra=None):
    manifest = load_json(target / "manifest.json")
    cat_file = target / "catalog.json"
    catalog = load_json(cat_file) if cat_file.exists() else {"nodes": {}, "sources": {}}
    om = yaml.safe_load(Path(om_desc_file).read_text(encoding="utf-8")) if om_desc_file else {}
    om_tables, om_cols = om.get("tables", {}) or {}, om.get("columns", {}) or {}
    sensitive, approved = load_pii_tools(loader_dir)
    pii_rows = list(csv.DictReader(open(pii_file, encoding="utf-8-sig"))) if pii_file else []

    nodes, sources = manifest["nodes"], manifest["sources"]
    raw_extra = raw_extra or {}   # cột thật của raw (Trino) + mô tả từ chú thích DB nguồn: xuat-cot-raw-tu-dien.py

    def fqn_of(uid):
        n = nodes.get(uid) or sources.get(uid)
        if not n:
            return uid.split(".")[-1]
        if uid.startswith("source."):
            return f"nguồn:{n['schema']}.{n.get('identifier') or n['name']}"
        if uid.startswith("seed."):
            return f"seed:{n['name']}"
        return f"{n['schema']}.{n.get('alias') or n['name']}"

    # test gắn vào cột/bảng
    col_tests, tbl_tests = defaultdict(list), defaultdict(list)
    for t in nodes.values():
        if t["resource_type"] != "test":
            continue
        meta, att = t.get("test_metadata"), t.get("attached_node")
        if meta and att and t.get("column_name"):
            kw, name = meta.get("kwargs", {}), meta["name"]
            if name == "relationships":
                label = f"relationships→{str(kw.get('to', '')).replace('ref(', '').strip(chr(39) + chr(34) + ')(')}.{kw.get('field', '')}"
            elif name == "accepted_values":
                label = "accepted_values[" + short(",".join(map(str, kw.get("values", []))), 70) + "]"
            else:
                label = name
            col_tests[(att, t["column_name"])].append(label)
        else:
            for dep in t["depends_on"]["nodes"]:
                if dep.startswith("model."):
                    tbl_tests[dep].append(t["name"])

    tables, columns = [], []
    for uid, n in nodes.items():
        if n["resource_type"] != "model":
            continue
        schema, alias = n["schema"], n.get("alias") or n["name"]
        layer, key = layer_of(schema), f"{schema}.{alias}"
        cnode = catalog["nodes"].get(uid, {})
        ccols = sorted(cnode.get("columns", {}).values(), key=lambda c: c.get("index", 0))
        ex = raw_extra.get(key) if layer == "raw" else None
        if ex:   # danh sách cột thật của raw đầy đủ hơn catalog.json (chỉ phủ phần đã chạy docs generate)
            ccols = [{"name": x["name"], "type": x["type"], "index": i} for i, x in enumerate(ex["cols"])]
        ex_desc = {x["name"]: x["desc"] for x in (ex["cols"] if ex else []) if x["desc"]}
        decl = n.get("columns", {}) or {}
        omc = om_cols.get(key, {}) or {}
        order = [c["name"] for c in ccols] + [c for c in decl if c not in {x["name"] for x in ccols}]
        order += [c for c in omc if c not in order]
        tdesc, tsrc = (n.get("description") or "").strip(), "dbt"
        if not tdesc:
            tdesc, tsrc = (om_tables.get(key) or "").strip(), "om"
        if not tdesc and ex and ex.get("table_desc"):
            tdesc, tsrc = ex["table_desc"], "chú thích DB nguồn"
        if not tdesc:
            tsrc = ""
        parents = [fqn_of(d) for d in n["depends_on"]["nodes"] if not d.startswith("macro.")]
        trow = {"layer": layer, "schema": schema, "table": alias, "model": n["name"], "materialized": n["config"].get("materialized", ""),
                "desc": tdesc, "desc_src": tsrc, "parents": sorted(set(parents)), "n_cols": len(order),
                "cols_from": "catalog" if ccols else ("yml" if order else "chưa biết"), "tests": len(tbl_tests.get(uid, []))
                + sum(len(col_tests.get((uid, c), [])) for c in order), "path": n.get("original_file_path", ""),
                "group": alias.split("__")[0] if layer == "raw" and "__" in alias else ""}
        crow_list = []
        for c in order:
            cc = next((x for x in ccols if x["name"] == c), None)
            d, ds = ((decl.get(c) or {}).get("description") or "").strip(), "dbt"
            if not d:
                d, ds = (omc.get(c) or "").strip(), "om"
            if not d and ex_desc.get(c):
                d, ds = ex_desc[c].strip(), "chú thích DB nguồn"
            if not d:
                ds = ""
            lc, flag = c.lower(), ""
            if sensitive.search(lc):
                reason = approved.get(lc) or approved.get(f"{schema}.{alias}.{lc}".lower())
                flag = f"ĐÃ DUYỆT: {reason}" if reason else "NGHI CÁ NHÂN"
            crow_list.append({"layer": layer, "schema": schema, "table": alias, "column": c, "type": (cc or {}).get("type", ""),
                              "desc": d, "desc_src": ds, "tests": "; ".join(col_tests.get((uid, c), [])), "pii": flag,
                              "col_from": "catalog" if cc else "yml"})
        trow["cols_desc"] = sum(1 for c in crow_list if c["desc"])
        tables.append(trow)
        columns.extend(crow_list)
    tables.sort(key=lambda t: (LAYERS.index(t["layer"]) if t["layer"] in LAYERS else 9, t["schema"], t["table"]))
    columns.sort(key=lambda c: (LAYERS.index(c["layer"]) if c["layer"] in LAYERS else 9, c["schema"], c["table"]))
    return {"tables": tables, "columns": columns, "pii_register": pii_rows, "n_sources": len(sources), "n_tests": sum(
        1 for n in nodes.values() if n["resource_type"] == "test"), "manifest_at": manifest["metadata"].get("generated_at", ""),
        "catalog_at": catalog.get("metadata", {}).get("generated_at", "")}


def coverage(d):
    by = {}
    for ly in LAYERS:
        ts = [t for t in d["tables"] if t["layer"] == ly]
        cs = [c for c in d["columns"] if c["layer"] == ly]
        by[ly] = {"tables": len(ts), "tables_desc": sum(1 for t in ts if t["desc"]), "tables_no_cols": sum(1 for t in ts if not t["n_cols"]),
                  "cols": len(cs), "cols_desc": sum(1 for c in cs if c["desc"]), "tests": sum(t["tests"] for t in ts),
                  "pii": sum(1 for c in cs if c["pii"] == "NGHI CÁ NHÂN")}
    return by


def pct(a, b):
    return f"{100 * a / b:.0f}%" if b else "—"


def worst_tables(d, limit=30):
    rows = []
    for t in d["tables"]:
        if t["layer"] in ("silver", "dwh", "mart") and t["n_cols"]:
            miss = t["n_cols"] - t["cols_desc"]
            rows.append((miss, t))
    rows.sort(key=lambda x: (-x[0], x[1]["schema"], x[1]["table"]))
    return [(m, t) for m, t in rows if m][:limit]


def md_table(head, rows):
    out = ["| " + " | ".join(head) + " |", "|" + "|".join("---" for _ in head) + "|"]
    out += ["| " + " | ".join(str(x).replace("|", "\\|") for x in r) + " |" for r in rows]
    return "\n".join(out)


def write_md(d, cov, out):
    stamp = datetime.now().astimezone().strftime("%Y-%m-%d %H:%M %Z")
    # tổng quan
    lines = ["# Từ điển dữ liệu: tổng quan", "", f"Sinh tự động {stamp} bởi `scripts/tools/gen-tu-dien-du-lieu.py`. Đừng sửa tay: sửa mô tả ở yml/`catalog-descriptions.yaml` rồi sinh lại.", "",
             f"- manifest dbt: {d['manifest_at']}; catalog dbt (cột và kiểu): {d['catalog_at'] or 'không có'}.",
             f"- {len(d['tables'])} model, {d['n_sources']} bảng nguồn khai báo, {d['n_tests']} test dbt.", "",
             "## Độ phủ mô tả theo tầng", ""]
    lines.append(md_table(["Tầng", "Bảng", "Bảng có mô tả", "Cột biết tên", "Cột có mô tả", "Bảng chưa biết cột", "Test dbt", "Cột nghi cá nhân"],
                          [(ly, c["tables"], f"{c['tables_desc']} ({pct(c['tables_desc'], c['tables'])})", c["cols"],
                            f"{c['cols_desc']} ({pct(c['cols_desc'], c['cols'])})", c["tables_no_cols"], c["tests"], c["pii"])
                           for ly, c in cov.items()]))
    lines += ["", "Raw: cột thật lấy từ Trino (`xuat-cot-raw-tu-dien.py`), mô tả lấy từ chú thích (COMMENT) của DB nguồn; không có file đó thì chỉ biết cột của bảng có trong `catalog.json`.", "",
              "## 30 bảng silver/dwh/mart thiếu mô tả cột nhiều nhất", ""]
    w = worst_tables(d)
    lines.append(md_table(["Bảng", "Cột thiếu mô tả", "Tổng cột"], [(f"{t['schema']}.{t['table']}", m, t["n_cols"]) for m, t in w]) if w else "Không còn bảng nào thiếu.")
    lines += ["", "## Cột cá nhân đã loại khỏi kho (sổ `gov/pii_register.csv`)", ""]
    lines.append(md_table(["Cột", "Bảng nguồn", "Hành động", "Lý do"], [(r["cot"], r["bang_nguon"], r["hanh_dong"], r["ly_do"]) for r in d["pii_register"]]))
    nghi = [c for c in d["columns"] if c["pii"]]
    lines += ["", "## Cột trùng mẫu dữ liệu cá nhân trong từ điển", ""]
    lines.append(md_table(["Bảng", "Cột", "Cờ"], [(f"{c['schema']}.{c['table']}", c["column"], c["pii"]) for c in nghi]) if nghi else "Không có.")
    (out / "tong-quan.md").write_text("\n".join(lines) + "\n", encoding="utf-8")

    for ly in LAYERS:
        ts = [t for t in d["tables"] if t["layer"] == ly]
        L = [f"# Từ điển dữ liệu: tầng {LAYER_VI[ly]}", "", f"{len(ts)} bảng. Sinh tự động {stamp}.", ""]
        if ly == "raw":
            L += ["Raw chỉ liệt kê cấp bảng (cột đầy đủ có ở sheet `Cột` của xlsx, với các bảng đã có trong catalog dbt).", "",
                  md_table(["Bảng", "Nhóm nguồn", "Số cột", "Mô tả", "Nguồn"],
                           [(t["table"], t["group"], t["n_cols"] or "?", short(t["desc"], 90), ", ".join(p.replace("nguồn:", "") for p in t["parents"])[:70]) for t in ts])]
        else:
            cols_by = defaultdict(list)
            for c in d["columns"]:
                if c["layer"] == ly:
                    cols_by[(c["schema"], c["table"])].append(c)
            cur_schema = None
            for t in ts:
                if t["schema"] != cur_schema:
                    cur_schema = t["schema"]
                    L += [f"## Schema `{cur_schema}`", ""]
                L += [f"### `{t['schema']}.{t['table']}`", "", t["desc"] or "_Chưa có mô tả bảng._", "",
                      f"- Model: `{t['model']}` ({t['materialized']}); file: `{t['path']}`",
                      f"- Nguồn trực tiếp: {', '.join(t['parents']) or '—'}", ""]
                cs = cols_by[(t["schema"], t["table"])]
                if cs:
                    L += [md_table(["Cột", "Kiểu", "Mô tả", "Test/khóa", "Cá nhân"],
                                   [(c["column"], c["type"] or "?", c["desc"] or "_thiếu_", c["tests"], c["pii"]) for c in cs]), ""]
                else:
                    L += ["_Chưa biết danh sách cột (chạy `dbt docs generate`)._", ""]
        (out / f"{ly}.md").write_text("\n".join(L) + "\n", encoding="utf-8")


def write_xlsx(d, cov, out):
    from openpyxl import Workbook
    from openpyxl.styles import Font, PatternFill
    from openpyxl.utils import get_column_letter
    wb = Workbook()

    def sheet(title, head, rows, widths, first=False):
        ws = wb.active if first else wb.create_sheet()
        ws.title = title
        ws.append(head)
        for r in rows:
            ws.append(list(r))
        for i, w in enumerate(widths, 1):
            ws.column_dimensions[get_column_letter(i)].width = w
        for c in ws[1]:
            c.font, c.fill = Font(bold=True, color="FFFFFF"), PatternFill("solid", fgColor="305496")
        ws.freeze_panes = "A2"
        if rows:
            ws.auto_filter.ref = ws.dimensions
        return ws

    ov = [("Sinh lúc", datetime.now().astimezone().strftime("%Y-%m-%d %H:%M %Z")), ("manifest dbt", d["manifest_at"]), ("catalog dbt", d["catalog_at"] or "không có"),
          ("Số model", len(d["tables"])), ("Số bảng nguồn khai báo", d["n_sources"]), ("Số test dbt", d["n_tests"]), ("", "")]
    ov += [(f"Tầng {ly}", f"{c['tables']} bảng; mô tả bảng {pct(c['tables_desc'], c['tables'])}; {c['cols']} cột biết, mô tả cột {pct(c['cols_desc'], c['cols'])}")
           for ly, c in cov.items()]
    ov += [("", ""), ("Cột cá nhân đã loại (sổ PII)", len(d["pii_register"]))]
    sheet("Tổng quan", ["Mục", "Giá trị"], ov, [34, 100], first=True)
    sheet("Bảng", ["Tầng", "Schema", "Bảng", "Model", "Materialized", "Mô tả", "Nguồn mô tả", "Nguồn trực tiếp", "Số cột", "Cột có mô tả", "Cột lấy từ", "Test", "Nhóm nguồn (raw)", "File"],
          [(t["layer"], t["schema"], t["table"], t["model"], t["materialized"], t["desc"], t["desc_src"], ", ".join(t["parents"]), t["n_cols"], t["cols_desc"],
            t["cols_from"], t["tests"], t["group"], t["path"]) for t in d["tables"]], [8, 22, 38, 38, 12, 60, 10, 50, 8, 10, 10, 6, 18, 50])
    sheet("Cột", ["Tầng", "Schema", "Bảng", "Cột", "Kiểu", "Mô tả", "Nguồn mô tả", "Test/khóa dbt", "Cờ cá nhân", "Tên cột lấy từ"],
          [(c["layer"], c["schema"], c["table"], c["column"], c["type"], c["desc"], c["desc_src"], c["tests"], c["pii"], c["col_from"]) for c in d["columns"]],
          [8, 22, 38, 34, 16, 60, 10, 40, 30, 12])
    cov_rows = [(ly, c["tables"], c["tables_desc"], pct(c["tables_desc"], c["tables"]), c["cols"], c["cols_desc"], pct(c["cols_desc"], c["cols"]),
                 c["tables_no_cols"], c["tests"], c["pii"]) for ly, c in cov.items()]
    ws = sheet("Độ phủ mô tả", ["Tầng", "Bảng", "Bảng có mô tả", "% bảng", "Cột biết tên", "Cột có mô tả", "% cột", "Bảng chưa biết cột", "Test dbt", "Cột nghi cá nhân"],
               cov_rows, [10, 8, 14, 8, 12, 14, 8, 18, 10, 16])
    ws.append([])
    ws.append(["30 bảng silver/dwh/mart thiếu mô tả cột nhiều nhất"])
    ws.append(["Bảng", "Cột thiếu mô tả", "Tổng cột"])
    for m, t in worst_tables(d):
        ws.append([f"{t['schema']}.{t['table']}", m, t["n_cols"]])
    sheet("Sổ PII", ["Cột", "Bảng nguồn", "Hành động", "Lý do"], [(r["cot"], r["bang_nguon"], r["hanh_dong"], r["ly_do"]) for r in d["pii_register"]], [24, 30, 12, 50])
    wb.save(out / "tu-dien-du-lieu.xlsx")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--target"), ap.add_argument("--om-desc"), ap.add_argument("--pii"), ap.add_argument("--loader"), ap.add_argument("--out"), ap.add_argument("--raw-extra")
    a = ap.parse_args()
    target = first_existing(a.target and Path(a.target) / "manifest.json", ROOT / "src/dbt_lakehouse/target/manifest.json", "/opt/dbt/target/manifest.json")
    if not target:
        sys.exit("Không thấy manifest.json (đặt --target hoặc chạy `dbt parse`)")
    target = target.parent
    om_desc = first_existing(a.om_desc, ROOT / "infra/openmetadata/catalog-descriptions.yaml", "/tmp/catalog-descriptions.yaml")
    pii = first_existing(a.pii, ROOT / "src/dbt_lakehouse/seeds/gov/pii_register.csv", "/opt/dbt/seeds/gov/pii_register.csv")
    out = Path(a.out) if a.out else ROOT / "docs/tu-dien-du-lieu"
    out.mkdir(parents=True, exist_ok=True)
    if not om_desc:
        print("CẢNH BÁO: không thấy catalog-descriptions.yaml, mô tả cột chỉ lấy từ yml dbt", file=sys.stderr)
    raw_extra = first_existing(a.raw_extra, "/tmp/raw-extra.json")
    d = build(target, om_desc, pii, a.loader, json.load(open(raw_extra, encoding="utf-8")) if raw_extra else None)
    if not raw_extra:
        print("Ghi chú: không có raw-extra.json, cột raw chỉ phủ phần đã có trong catalog.json (xem docs/10)", file=sys.stderr)
    cov = coverage(d)
    write_md(d, cov, out)
    write_xlsx(d, cov, out)
    print(f"Từ điển dữ liệu -> {out}  ({len(d['tables'])} bảng, {len(d['columns'])} cột)")
    print(f"{'Tầng':<7}{'Bảng':>6}{'Bảng có mô tả':>16}{'Cột biết':>10}{'Cột có mô tả':>16}{'Chưa biết cột':>15}")
    for ly, c in cov.items():
        print(f"{ly:<7}{c['tables']:>6}{c['tables_desc']:>10} ({pct(c['tables_desc'], c['tables']):>4}){c['cols']:>10}{c['cols_desc']:>10} ({pct(c['cols_desc'], c['cols']):>4}){c['tables_no_cols']:>15}")
    print("30 bảng silver/dwh/mart thiếu mô tả cột nhiều nhất:")
    for m, t in worst_tables(d):
        print(f"  {t['schema']}.{t['table']}: thiếu {m}/{t['n_cols']}")
    print("Cột nghi cá nhân:", sum(c["pii"] == "NGHI CÁ NHÂN" for c in d["columns"]))


if __name__ == "__main__":
    main()
