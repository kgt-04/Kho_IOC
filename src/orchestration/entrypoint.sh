#!/bin/sh
# Khởi động Dagster (dev: daemon + webserver trong 1 container).
# dbt parse trước để có manifest.json -> Dagster dựng asset/lineage từ dbt.
set -eu
cd /opt/dbt && dbt parse --quiet
dagster-daemon run -w /opt/orchestration/workspace.yaml &
exec dagster-webserver -h 0.0.0.0 -p 3070 -w /opt/orchestration/workspace.yaml
