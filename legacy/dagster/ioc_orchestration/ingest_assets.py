"""Asset nạp file nguồn ngoài: sinh TỰ ĐỘNG từ hợp đồng data/contracts/<nguồn>.yml.

Mỗi thực thể trong hợp đồng -> asset key ["raw_ext", "ext_<nguồn>__<thực_thể>"], trùng key với source dbt
`raw_ext` nên lineage nối liền: file -> raw -> silver -> dwh -> mart.
"""
import os
import sys
from pathlib import Path

import yaml
from dagster import AssetSpec, Failure, MaterializeResult, multi_asset

DATA_DIR = Path(os.getenv("DATA_DIR", "/data"))
sys.path.insert(0, os.getenv("LOADER_DIR", "/opt/loader"))  # tái dùng mã loader (src/data_loader), không nhân bản


def contracts() -> dict:
    return {p.stem: yaml.safe_load(p.read_text(encoding="utf-8")) for p in sorted((DATA_DIR / "contracts").glob("*.yml"))}


def inbox_dir(source: str) -> Path:
    return DATA_DIR / "inbox" / source


def build_ingest_asset(source: str, contract: dict):
    specs = [AssetSpec(["raw_ext", f"ext_{source}__{e}"], group_name="ingest_files",
                       description=f"File '{s['file']}' của nguồn {source} (hợp đồng data/contracts/{source}.yml)")
             for e, s in contract["entities"].items()]

    @multi_asset(name=f"ingest_{source}_files", specs=specs, can_subset=False)
    def _ingest(context):
        import load_files  # noqa: E402  (import muộn: module nằm ở LOADER_DIR)
        directory = os.getenv(f"INBOX_{source.upper()}", str(inbox_dir(source)))
        context.log.info(f"Nạp nguồn {source} từ {directory}")
        if not load_files.load_source(source, directory):
            raise Failure(description=f"Nguồn {source}: có file bị từ chối hoặc đối chiếu FAIL — xem iceberg.gov.ingest_log")
        for spec in specs:
            yield MaterializeResult(asset_key=spec.key)

    return _ingest


INGEST_ASSETS = {src: build_ingest_asset(src, c) for src, c in contracts().items()}
