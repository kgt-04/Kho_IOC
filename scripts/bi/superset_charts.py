"""Chuyển đặc tả card (metabase_dashboards.py: SQL Trino trên mart_*) thành chart/dataset/bố cục Superset.

Dùng bởi provision-superset.py. Không gọi mạng ở đây (chỉ dựng JSON), để dễ kiểm thử.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
# Đặc tả SQL giữ nguyên ở file Metabase cũ (sau pha 13 nằm ở legacy/metabase/), tái dùng không sao chép.
for _p in (HERE, os.path.join(HERE, "..", "..", "legacy", "metabase")):
    if os.path.exists(os.path.join(_p, "metabase_dashboards.py")):
        sys.path.insert(0, _p)
        break
from metabase_dashboards import DASHBOARDS  # noqa: E402

VIZ = {"scalar": "big_number_total", "pie": "pie", "bar": "echarts_timeseries_bar",
       "row": "echarts_timeseries_bar", "line": "echarts_timeseries_line", "table": "table", "scatter": "bubble_v2"}


def metric(agg, col, label=None):
    return {"expressionType": "SQL", "sqlExpression": f'{agg}("{col}")', "label": label or f"{agg}({col})",
            "hasCustomLabel": True, "column": None, "aggregate": None}


def build_chart(card, cols):
    """card = spec Metabase; cols = [(tên cột, kiểu)] của dataset ảo. Trả (viz_type, params, query)."""
    disp, st = card["display"], card["settings"]
    names = [c[0] for c in cols]
    base = {"adhoc_filters": [], "extra_form_data": {}, "row_limit": 1000}
    if disp == "scalar":
        m = metric("MAX", names[0], names[0])
        return VIZ[disp], {**base, "viz_type": VIZ[disp], "metric": m, "y_axis_format": "SMART_NUMBER",
                           "header_font_size": 0.5, "subheader_font_size": 0.15}, \
            {"columns": [], "metrics": [m], "orderby": []}
    if disp == "table":
        return "table", {**base, "viz_type": "table", "query_mode": "raw", "all_columns": names, "row_limit": 1000,
                         "table_timestamp_format": "smart_date", "page_length": 10, "include_search": True}, \
            {"columns": names, "metrics": [], "orderby": []}
    if disp == "scatter":
        # Bản đồ điểm không cần khóa bản đồ nền: trục ngang = kinh độ, trục dọc = vĩ độ, mỗi nhóm (loại điểm) một màu.
        ent, ser, xc, yc = st["scatter.entity"], st["scatter.series"], st["scatter.x"], st["scatter.y"]
        mx, my, ms = metric("MAX", xc, xc), metric("MAX", yc, yc), metric("COUNT", ent, "so_diem")
        return "bubble_v2", {**base, "viz_type": "bubble_v2", "entity": ent, "series": ser, "x": mx, "y": my, "size": ms,
                             "max_bubble_size": "6", "row_limit": 10000, "show_legend": True, "x_axis_title": "Kinh độ",
                             "y_axis_title": "Vĩ độ", "xAxisFormat": "SMART_NUMBER", "yAxisFormat": "SMART_NUMBER",
                             "x_axis_title_margin": 30, "y_axis_title_margin": 40, "truncateXAxis": True, "truncateYAxis": True,
                             "opacity": 0.7}, \
            {"columns": [ent, ser], "metrics": [mx, my, ms], "orderby": [], "row_limit": 10000}
    dims = st.get("graph.dimensions") or names[:1]
    met = (st.get("graph.metrics") or [names[-1]])[0]
    m = metric("SUM", met)
    if disp == "pie":
        return "pie", {**base, "viz_type": "pie", "groupby": dims, "metric": m, "sort_by_metric": True,
                       "show_legend": True, "label_type": "key_value_percent", "legend_orientation": "right"}, \
            {"columns": dims, "metrics": [m], "orderby": [[m, False]]}
    x, groupby = dims[0], dims[1:]
    is_time = any(n == x and re.match(r"(date|timestamp)", t, re.I) for n, t in cols)
    p = {**base, "viz_type": VIZ[disp], "x_axis": x, "groupby": groupby, "metrics": [m], "show_legend": bool(groupby),
         "rich_tooltip": True, "x_axis_sort_asc": True, "orientation": "horizontal" if disp == "row" else "vertical",
         "stack": "Stack" if st.get("stackable.stack_type") else None, "time_grain_sqla": "P1D" if is_time else None,
         "forceCategorical": not is_time, "show_value": disp != "line", "y_axis_title_margin": 15}
    if disp == "row":  # thanh ngang: lớn nhất ở trên
        p.update(x_axis_sort=m["label"], x_axis_sort_asc=True)
    return VIZ[disp], p, {"columns": [x] + groupby, "metrics": [m], "orderby": [[m, False]]}


def query_context(dataset_id, params, q):
    """query_context tối giản để GET /chart/{id}/data hoạt động; giao diện tự dựng lại khi mở chart."""
    return {"datasource": {"id": dataset_id, "type": "table"},
            "force": False, "queries": [{"filters": [], "extras": {"having": "", "where": ""},
                                          "applied_time_extras": {}, "row_limit": params.get("row_limit", 1000),
                                          "annotation_layers": [], "series_limit": 0, **q}],
            "form_data": {**params, "datasource": f"{dataset_id}__table"}, "result_format": "json",
            "result_type": "full"}


def layout(title, items):
    """items = [(chart_id, tên, card)] -> position_json. Lưới Metabase 24 cột đổi sang 12 cột Superset."""
    comp = {"DASHBOARD_VERSION_KEY": "v2",
            "ROOT_ID": {"type": "ROOT", "id": "ROOT_ID", "children": ["GRID_ID"]},
            "GRID_ID": {"type": "GRID", "id": "GRID_ID", "children": [], "parents": ["ROOT_ID"]},
            "HEADER_ID": {"id": "HEADER_ID", "type": "HEADER", "meta": {"text": title}}}
    rows, cur, used = [], [], 0
    for it in items:
        w = max(2, it[2]["w"] // 2)
        if used + w > 12:
            rows.append(cur)
            cur, used = [], 0
        cur.append((it, w))
        used += w
    if cur:
        rows.append(cur)
    for ri, row in enumerate(rows):
        rid = f"ROW-{ri}"
        comp["GRID_ID"]["children"].append(rid)
        comp[rid] = {"type": "ROW", "id": rid, "children": [], "parents": ["ROOT_ID", "GRID_ID"],
                     "meta": {"background": "BACKGROUND_TRANSPARENT"}}
        for (cid, name, card), w in row:
            kid = f"CHART-{cid}"
            comp[rid]["children"].append(kid)
            comp[kid] = {"type": "CHART", "id": kid, "children": [], "parents": ["ROOT_ID", "GRID_ID", rid],
                         "meta": {"width": w, "height": 26 if card["display"] == "scalar" else card["h"] * 9,
                                  "chartId": cid, "sliceName": name}}
    return json.dumps(comp)


def specs():
    """Duyệt (số dashboard, tên dashboard, số card, card) theo thứ tự đặc tả."""
    for di, d in enumerate(DASHBOARDS, 1):
        yield di, d["name"], [(ci, c) for ci, c in enumerate(d["cards"], 1)]
