#!/usr/bin/env python3
"""
PostgreSQL Custom Dump Explorer & Extractor (pg_dump -Fc format)
Author: Data Engineering Team
Purpose: Inspect, parse schemas, view DDLs, preview data, and export tables
         from PostgreSQL 18.6 custom format dump without requiring PostgreSQL installed.
"""

import sys
import os
import argparse
import zlib
from collections import Counter

DEFAULT_DUMP_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),  # scripts/tools/ -> gốc repo
    "backups", "ioc-uat-20261126", "ioc_laocai.dump"
)

class PgDumpReader:
    def __init__(self, dump_path=DEFAULT_DUMP_PATH):
        self.dump_path = dump_path
        if not os.path.isfile(dump_path):
            raise FileNotFoundError(f"Dump file not found: {dump_path}")
        self._f = open(dump_path, "rb")
        self._parse_header()
        self.toc_entries = []
        self.tables = {} # (schema, table) -> TocEntry
        self.table_data = {} # (schema, table) -> dumpId
        self._toc_loaded = False

    def _parse_header(self):
        f = self._f
        f.seek(0)
        self.magic = f.read(5)
        if self.magic != b"PGDMP":
            raise ValueError(f"Invalid magic bytes: {self.magic}")
        self.vmaj = f.read(1)[0]
        self.vmin = f.read(1)[0]
        self.vrev = f.read(1)[0]
        self.intSize = f.read(1)[0]
        self.offSize = f.read(1)[0]
        self.fmt = f.read(1)[0]
        self.comp_alg = f.read(1)[0]

    def _read_int(self):
        s = self._f.read(1)
        if not s:
            return None
        sign = s[0] & 1
        data = self._f.read(self.intSize)
        val = int.from_bytes(data, byteorder="little")
        return -val if sign else val

    def _read_str(self):
        l = self._read_int()
        if l is None or l < 0:
            return None
        if l == 0:
            return ""
        return self._f.read(l).decode("utf-8", errors="replace")

    def _read_offset(self):
        s = self._f.read(1)
        if not s:
            return (0, 0)
        state = s[0]
        if state != 0:
            data = self._f.read(self.offSize)
            return (state, int.from_bytes(data, byteorder="little"))
        return (state, 0)

    def load_toc(self):
        if self._toc_loaded:
            return
        f = self._f
        f.seek(5 + 1 + 1 + 1 + 1 + 1 + 1 + 1) # header size
        self.tm = [self._read_int() for _ in range(7)]
        self.dbname = self._read_str()
        self.remoteVer = self._read_str()
        self.dumpVer = self._read_str()
        self.toc_count = self._read_int()

        for _ in range(self.toc_count):
            dumpId = self._read_int()
            hadDumper = self._read_int()
            tableoid_str = self._read_str()
            oid_str = self._read_str()
            tag = self._read_str()
            desc = self._read_str()
            section = self._read_int()
            defn = self._read_str()
            dropStmt = self._read_str()
            copyStmt = self._read_str()
            namespace = self._read_str()
            tablespace = self._read_str()
            tableam = self._read_str()
            relkind = self._read_int()
            owner = self._read_str()

            while True:
                dep_str = self._read_str()
                if not dep_str:
                    break

            extra = self._read_offset()

            entry = {
                "dumpId": dumpId,
                "tag": tag,
                "desc": desc,
                "section": section,
                "defn": defn,
                "namespace": namespace or "public",
                "owner": owner,
                "extra": extra,
                "copyStmt": copyStmt,
            }
            self.toc_entries.append(entry)

            if desc == "TABLE":
                self.tables[(namespace or "public", tag)] = entry
            elif desc == "TABLE DATA":
                self.table_data[(namespace or "public", tag)] = dumpId

        self.data_start_offset = f.tell()
        self._toc_loaded = True

    def get_schemas(self):
        self.load_toc()
        schema_counter = Counter()
        for (ns, _) in self.tables.keys():
            schema_counter[ns] += 1
        return schema_counter

    def get_table_ddl(self, target_table, schema="public"):
        self.load_toc()
        key = (schema, target_table)
        if key not in self.tables:
            # try finding by table name in any schema
            candidates = [k for k in self.tables if k[1] == target_table]
            if candidates:
                key = candidates[0]
            else:
                return None
        return self.tables[key]["defn"]

    def extract_table_data(self, target_table, schema="public", limit=None):
        self.load_toc()
        key = (schema, target_table)
        if key not in self.table_data:
            candidates = [k for k in self.table_data if k[1] == target_table]
            if candidates:
                key = candidates[0]
            else:
                raise ValueError(f"Table '{target_table}' not found or has no TABLE DATA.")

        target_dump_id = self.table_data[key]
        f = self._f
        f.seek(self.data_start_offset)

        while True:
            b = f.read(1)
            if not b:
                break
            blk_type = b[0]
            if blk_type != 1: # BLK_DATA
                break
            blk_id = self._read_int()

            decomp = zlib.decompressobj(15 + 32)
            if blk_id == target_dump_id:
                # Read chunks and yield rows
                buf = ""
                rows_read = 0
                while True:
                    chunk_len = self._read_int()
                    if chunk_len is None or chunk_len <= 0:
                        break
                    raw_chunk = f.read(chunk_len)
                    data = decomp.decompress(raw_chunk).decode("utf-8", errors="replace")
                    buf += data
                    while "\n" in buf:
                        line, buf = buf.split("\n", 1)
                        if line == "\\.":
                            return
                        if line.strip():
                            yield line.split("\t")
                            rows_read += 1
                            if limit and rows_read >= limit:
                                return
                return
            else:
                # Skip chunks
                while True:
                    chunk_len = self._read_int()
                    if chunk_len is None or chunk_len <= 0:
                        break
                    f.seek(chunk_len, os.SEEK_CUR)

    def close(self):
        self._f.close()


def cmd_schemas(args, reader):
    schemas = reader.get_schemas()
    print(f"{'Schema Name':<30} {'Table Count':<12}")
    print("-" * 45)
    for s, cnt in schemas.most_common():
        print(f"{s:<30} {cnt:<12}")
    print("-" * 45)
    print(f"Total Schemas: {len(schemas)} | Total Tables: {sum(schemas.values())}")


def cmd_tables(args, reader):
    reader.load_toc()
    target_schema = args.schema
    tbls = []
    for (ns, name), entry in reader.tables.items():
        if target_schema and ns != target_schema:
            continue
        has_data = "Yes" if (ns, name) in reader.table_data else "No"
        tbls.append((ns, name, entry["owner"], has_data))

    tbls.sort(key=lambda x: (x[0], x[1]))
    print(f"{'Schema':<25} {'Table Name':<40} {'Owner':<15} {'Data Block':<10}")
    print("-" * 95)
    for ns, name, owner, has_data in tbls:
        print(f"{ns:<25} {name:<40} {owner or 'None':<15} {has_data:<10}")
    print("-" * 95)
    print(f"Showing {len(tbls)} tables" + (f" for schema '{target_schema}'" if target_schema else ""))


def cmd_schema(args, reader):
    ddl = reader.get_table_ddl(args.table, args.schema or "public")
    if not ddl:
        print(f"Error: Table '{args.table}' not found.", file=sys.stderr)
        sys.exit(1)
    print(ddl)


def cmd_preview(args, reader):
    schema = args.schema or "public"
    ddl = reader.get_table_ddl(args.table, schema)
    if not ddl:
        print(f"Error: Table '{args.table}' not found.", file=sys.stderr)
        sys.exit(1)

    print(f"=== Previewing '{schema}.{args.table}' (limit {args.limit}) ===")
    rows = list(reader.extract_table_data(args.table, schema, limit=args.limit))
    if not rows:
        print("(Table contains 0 rows or is empty)")
        return

    # Print TSV / tabular preview
    for idx, r in enumerate(rows, 1):
        # truncate fields for clean display
        disp = [c[:40] + ("..." if len(c) > 40 else "") for c in r]
        print(f"Row {idx:02d}: " + " | ".join(disp))


def cmd_export(args, reader):
    import csv
    schema = args.schema or "public"
    out_path = args.out
    print(f"Exporting '{schema}.{args.table}' to '{out_path}'...")
    count = 0
    with open(out_path, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        for row in reader.extract_table_data(args.table, schema):
            writer.writerow(row)
            count += 1
    print(f"Exported {count} rows successfully to '{out_path}'.")


def main():
    parser = argparse.ArgumentParser(description="PostgreSQL Custom Dump Explorer & Extractor")
    parser.add_argument("--dump", default=DEFAULT_DUMP_PATH, help="Path to .dump file")
    subparsers = parser.add_subparsers(dest="command", required=True)

    # Subcommand: schemas
    subparsers.add_parser("schemas", help="List all schemas and table counts")

    # Subcommand: tables
    p_tables = subparsers.add_parser("tables", help="List tables")
    p_tables.add_argument("--schema", help="Filter by schema name")

    # Subcommand: schema
    p_schema = subparsers.add_parser("schema", help="Show DDL CREATE TABLE for a table")
    p_schema.add_argument("table", help="Table name")
    p_schema.add_argument("--schema", help="Schema name (defaults to public)")

    # Subcommand: preview
    p_preview = subparsers.add_parser("preview", help="Preview data rows from a table")
    p_preview.add_argument("table", help="Table name")
    p_preview.add_argument("--schema", help="Schema name (defaults to public)")
    p_preview.add_argument("--limit", type=int, default=5, help="Number of rows to preview")

    # Subcommand: export
    p_export = subparsers.add_parser("export", help="Export a table's data to CSV")
    p_export.add_argument("table", help="Table name")
    p_export.add_argument("--schema", help="Schema name (defaults to public)")
    p_export.add_argument("--out", required=True, help="Output CSV path")

    args = parser.parse_args()
    reader = PgDumpReader(args.dump)
    try:
        if args.command == "schemas":
            cmd_schemas(args, reader)
        elif args.command == "tables":
            cmd_tables(args, reader)
        elif args.command == "schema":
            cmd_schema(args, reader)
        elif args.command == "preview":
            cmd_preview(args, reader)
        elif args.command == "export":
            cmd_export(args, reader)
    finally:
        reader.close()


if __name__ == "__main__":
    main()
