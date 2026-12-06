#!/usr/bin/env python3
"""Cảnh báo khi test chất lượng lỗi, hiện NGAY TRONG OpenMetadata (chuông thông báo + Activity Feed của admin),
kèm webhook ngoài nếu .env có ALERT_WEBHOOK_URL. Đồng thời gắn Tier để lọc độ phủ test theo mức quan trọng:
mart_* = Tier1, dwh = Tier2, silver = Tier3 (bảng nguồn và raw không phân hạng). Idempotent.

  set -a; . ./.env; set +a; python3 scripts/tools/om-setup-alerts.py
"""
import importlib
import os
import sys

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")

NAME = "ioc-test-loi-webhook"


def alert():
    url = os.getenv("ALERT_WEBHOOK_URL", "").strip()
    destinations = [{"category": "Admins", "type": "ActivityFeed", "config": {}}]
    if url:
        destinations.append({"category": "External", "type": "Webhook", "config": {"endpoint": url}})
    om.call("PUT", "/events/subscriptions", {
        "name": NAME, "displayName": "Test chất lượng lỗi", "alertType": "Observability",
        "resources": ["testCase"], "enabled": True,
        "description": "Báo trong OpenMetadata khi test chuyển sang Failed/Aborted; thêm webhook nếu .env có ALERT_WEBHOOK_URL.",
        "input": {"filters": [], "actions": [{"name": "GetTestCaseStatusUpdates", "effect": "include",
                  "arguments": [{"name": "testResultList", "input": ["Failed", "Aborted"]}]}]},
        "destinations": destinations})
    got = om.call("GET", f"/events/subscriptions/name/{NAME}")
    print(f"Cảnh báo {NAME}: enabled={got['enabled']}, nơi nhận={[d['type'] for d in got['destinations']]}")


def tiers():
    done = {"Tier1": 0, "Tier2": 0, "Tier3": 0}
    after = ""
    while True:
        page = om.call("GET", f"/tables?service=ioc-trino&limit=200&fields=tags{after}")
        for t in page["data"]:
            schema = t["fullyQualifiedName"].split(".")[2]
            tier = "Tier1" if schema.startswith("mart_") else {"dwh": "Tier2", "silver": "Tier3"}.get(schema)
            if not tier:
                continue
            done[tier] += 1
            if any(x["tagFQN"].startswith("Tier.") for x in t.get("tags", [])):
                continue
            tag = {"tagFQN": f"Tier.{tier}", "source": "Classification", "labelType": "Manual", "state": "Confirmed"}
            om.call("PATCH", f"/tables/{t['id']}", [{"op": "add", "path": "/tags/-", "value": tag}],
                    content_type="application/json-patch+json")
        if not page["paging"].get("after"):
            break
        after = "&after=" + page["paging"]["after"]
    print("Phân hạng:", done)


if __name__ == "__main__":
    alert()
    tiers()
