#!/usr/bin/env python3
"""Sinh bản kê (manifest) để OpenMetadata đưa THƯ MỤC S3 vào danh mục: mỗi schema Iceberg trong s3://lakehouse/warehouse là một
container, mỗi bucket khác (backup) liệt kê thư mục cấp 1. Chạy tự động trong om-ingest.sh s3. Chỉ ĐỌC S3.

  set -a; . ./.env; set +a; python3 scripts/tools/om-s3-manifest.py
"""
import json
import os
from pathlib import Path

import boto3

OUT = Path(__file__).resolve().parents[2] / "infra" / "openmetadata" / "s3-manifest.json"

def main():
    s3 = boto3.client("s3", endpoint_url=os.getenv("S3_ENDPOINT", "http://127.0.0.1:8333"),
                      aws_access_key_id=os.environ["S3_ACCESS_KEY"], aws_secret_access_key=os.environ["S3_SECRET_KEY"],
                      region_name="us-east-1")
    entries = []
    for bucket, prefix in (("lakehouse", "warehouse/"), ("backup", "")):
        pages = s3.get_paginator("list_objects_v2").paginate(Bucket=bucket, Prefix=prefix, Delimiter="/")
        for page in pages:
            for p in page.get("CommonPrefixes", []):
                path = p["Prefix"].rstrip("/")
                entries.append({"containerName": bucket, "dataPath": path, "unstructuredData": True})
    OUT.write_text(json.dumps({"entries": entries}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Manifest: {len(entries)} thư mục")


if __name__ == "__main__":
    main()
