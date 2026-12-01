"""Vai trò chỉ-xem cho người dùng nghiệp vụ Superset + user viewer. Dùng bởi provision-superset.py.

Vai trò `IOC Viewer` = quyền của `Gamma` bỏ mọi quyền ghi/xuất/SQL Lab, cộng quyền xem đúng các dataset do script tạo.
Dashboard gán vai trò này (DASHBOARD_RBAC) nên người dùng chỉ thấy 7 dashboard của IOC.
"""
import os
import urllib.parse

ROLE = "IOC Viewer"
# Quyền ghi "trạng thái giao diện" mà dashboard cần để lọc/xem (không đổi chart/dashboard/dataset)
KEEP_WRITE = {"DashboardFilterStateRestApi", "ExploreFormDataRestApi", "ExplorePermalinkRestApi",
              "DashboardPermalinkRestApi", "KV", "Log"}
DROP_PERMS = {"can_write", "can_share", "can_export", "can_csv", "can_sqllab", "can_execute_sql_query",
              "can_export_csv", "can_copy_dash", "can_save_dash", "can_import_", "can_add", "can_edit", "can_delete",
              "can_invalidate", "can_set_embedded", "can_warm_up_cache", "can_recent_activity", "can_userinfo"}
DROP_VIEWS = {"SQL Lab", "SQLLab", "Query", "SavedQuery", "TabStateView", "SqlLab", "Upload a CSV", "Upload a Columnar file",
              "Upload Excel", "Import Dashboards", "Security", "List Users", "List Roles", "User Registrations", "Action Log"}
KEEP_MENU = {"Dashboards", "Home"}


def _all_pvms(api):
    out, page = [], 0
    while True:
        r = api("GET", "/api/v1/security/permissions-resources/", query=f"(page:{page},page_size:500)")
        out += r["result"]
        if len(out) >= r.get("count", 0) or not r["result"]:
            return out
        page += 1


def ensure_viewer(api, find, dataset_perms):
    """Tạo/cập nhật role + user viewer, gán role cho dashboard ioc-d*. Cần SUPERSET_VIEWER_PASSWORD."""
    pvms = _all_pvms(api)
    key = lambda p: (p["permission"]["name"], p["view_menu"]["name"])  # noqa: E731
    roles = api("GET", "/api/v1/security/roles/search/", query="(page_size:100)")["result"]
    gamma_perm_ids = set(next(r for r in roles if r["name"] == "Gamma").get("permission_ids", []))
    wanted = []
    for p in pvms:
        pn, vn = key(p)
        if p["id"] not in gamma_perm_ids:
            continue
        if vn in DROP_VIEWS or (any(pn.startswith(d) for d in DROP_PERMS) and vn not in KEEP_WRITE):
            continue
        if pn == "menu_access" and vn not in KEEP_MENU:
            continue
        wanted.append(p["id"])
    ds_names = set(dataset_perms)
    wanted += [p["id"] for p in pvms if p["permission"]["name"] == "datasource_access" and p["view_menu"]["name"] in ds_names]
    ex = next((r for r in roles if r["name"] == ROLE), None)
    rid = ex["id"] if ex else api("POST", "/api/v1/security/roles/", {"name": ROLE})["id"]
    api("POST", f"/api/v1/security/roles/{rid}/permissions", {"permission_view_menu_ids": sorted(set(wanted))})
    print(f"Vai trò '{ROLE}' (id={rid}): {len(set(wanted))} quyền, {len(ds_names)} dataset")
    for d in find("dashboard", "slug", "ioc-d", "sw"):
        api("PUT", f"/api/v1/dashboard/{d['id']}", {"roles": [rid]})
    pw = os.environ.get("SUPERSET_VIEWER_PASSWORD")
    user = os.environ.get("SUPERSET_VIEWER_USER", "viewer")
    if not pw:
        print("Bỏ qua tạo user viewer (thiếu SUPERSET_VIEWER_PASSWORD)")
        return
    users = api("GET", "/api/v1/security/users/", query=f"(filters:!((col:username,opr:eq,value:{urllib.parse.quote(user)})))")
    body = {"username": user, "first_name": "IOC", "last_name": "Viewer", "email": f"{user}@ioc-dwh.example.com",
            "password": pw, "active": True, "roles": [rid]}
    if users and users.get("result"):
        api("PUT", f"/api/v1/security/users/{users['result'][0]['id']}", body)
    else:
        api("POST", "/api/v1/security/users/", body)
    print(f"User '{user}' đã gán vai trò '{ROLE}'")
