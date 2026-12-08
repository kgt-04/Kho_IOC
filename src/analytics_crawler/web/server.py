"""UI server (stdlib, chỉ bind 127.0.0.1): python -m web.server [--port 8765]
GET  /api/dbs/<id>/tables/<t>/rows?offset&limit | /api/dbs/<id>/live-tables
GET  /api/overview | /api/jobs | /api/jobs/<id> | /api/jobs/<id>/events | /api/dbs | /api/dbs/<id>
POST /api/jobs (bắt đầu crawl) | /api/jobs/<id>/stop   — cần header X-Requested-With: crawler-ui"""
import argparse
import json
import re
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse

import token_util
from jobs_store import JobsDb, parse_json
from purge import purge_db
from web import api, job_launcher

STATIC = Path(__file__).parent / "static"
TYPES = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
         ".css": "text/css; charset=utf-8"}
JOBS = JobsDb()
ID = r"([\w.-]+)"


def _job_view(j):
    j["params"] = parse_json(j["params"], {})
    j["counts"] = parse_json(j["counts"], {})
    j["current"] = parse_json(j["current"], [])
    return j


def _int(qs, k, d):
    try:
        return int(qs.get(k, [d])[0])
    except ValueError:
        return d


class Handler(BaseHTTPRequestHandler):
    server_version = "CrawlerUI"

    def log_message(self, *a):
        pass

    def _send(self, code, obj, ctype="application/json; charset=utf-8"):
        data = obj if isinstance(obj, bytes) else json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(data)

    def _guard(self, post):
        host = (self.headers.get("Host") or "").split(":")[0]
        if host not in ("127.0.0.1", "localhost"):  # chống DNS rebinding
            self._send(403, {"error": "Host không hợp lệ"}); return False
        if post and self.headers.get("X-Requested-With") != "crawler-ui":
            self._send(403, {"error": "Thiếu header X-Requested-With"}); return False
        return True

    def _dispatch(self, post):
        if not self._guard(post):
            return
        u = urlparse(self.path)
        path, qs = unquote(u.path), parse_qs(u.query)
        try:
            if not path.startswith("/api/"):
                return self._static(path)
            body = {}
            if post:
                n = int(self.headers.get("Content-Length") or 0)
                body = json.loads(self.rfile.read(min(n, 10_000)) or b"{}")
            self._send(200, self._route(post, path, qs, body))
        except api.ApiError as e:
            self._send(e.code, {"error": e.msg})
        except LookupError as e:
            self._send(404, {"error": str(e)})
        except RuntimeError as e:
            self._send(409, {"error": str(e)})
        except (ValueError, KeyError) as e:
            self._send(400, {"error": f"Yêu cầu không hợp lệ: {e}"})
        except Exception as e:  # noqa: BLE001
            self._send(500, {"error": f"{type(e).__name__}: {e}"})

    def _route(self, post, path, qs, body):
        m = lambda pat: re.fullmatch(pat, path)  # noqa: E731
        if post and path == "/api/jobs":
            return {"job_id": job_launcher.launch(JOBS, body)}
        if post and path == "/api/token":
            return api.set_credentials(body)
        if post and (r := m(rf"/api/dbs/{ID}/purge")):
            return {"freed_bytes": purge_db(r[1], bool(body.get("rows_only")))}
        if post and (r := m(rf"/api/jobs/{ID}/stop")):
            job_launcher.stop(JOBS, r[1]); return {"ok": True}
        if post:
            raise LookupError("Không có endpoint")
        if path == "/api/token":
            return api.token_info()
        if path == "/api/overview":
            api.index_summaries(JOBS)
            return {**api.overview(JOBS), "server_time": time.time(),
                    "running": [_job_view(j) for j in job_launcher.refresh(JOBS, JOBS.jobs(20))
                                if j["status"] in job_launcher.ACTIVE]}
        if path == "/api/jobs":
            return {"items": [_job_view(j) for j in job_launcher.refresh(JOBS, JOBS.jobs(60))],
                    "server_time": time.time()}
        if r := m(rf"/api/jobs/{ID}"):
            j = JOBS.job(r[1])
            if not j:
                raise LookupError("Không có job")
            job_launcher.refresh(JOBS, [j])
            return {**_job_view(j), "server_time": time.time()}
        if r := m(rf"/api/jobs/{ID}/events"):
            return {"items": JOBS.events(job_id=r[1], after=_int(qs, "after", 0),
                                         min_level=qs.get("level", ["INFO"])[0],
                                         db_id=qs.get("db", [None])[0], q=qs.get("q", [None])[0],
                                         limit=min(_int(qs, "limit", 500), 2000))}
        if path == "/api/dbs":
            return api.db_list(JOBS, qs.get("q", [""])[0], qs.get("status", [""])[0],
                               _int(qs, "limit", 50), _int(qs, "offset", 0))
        if r := m(rf"/api/dbs/{ID}"):
            return api.db_detail(JOBS, r[1])
        if r := m(rf"/api/dbs/{ID}/tables/(.+)/rows"):
            return api.table_rows(r[1], r[2], _int(qs, "offset", 0), _int(qs, "limit", 50))
        if r := m(rf"/api/dbs/{ID}/live-tables"):
            return api.live_tables(r[1])
        raise LookupError("Không có endpoint")

    def _static(self, path):
        name = "index.html" if path in ("/", "") else path.removeprefix("/static/")
        f = (STATIC / name).resolve()
        if STATIC not in f.parents or not f.is_file() or f.suffix not in TYPES:
            return self._send(404, {"error": "not found"})
        self._send(200, f.read_bytes(), TYPES[f.suffix])

    def do_GET(self):
        self._dispatch(False)

    def do_POST(self):
        self._dispatch(True)


def _indexer():
    while True:
        try:
            api.index_summaries(JOBS)
        except Exception:  # noqa: BLE001
            pass
        time.sleep(30)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8765)
    port = ap.parse_args().port
    threading.Thread(target=_indexer, daemon=True).start()
    print(f"UI: http://127.0.0.1:{port}")
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()


if __name__ == "__main__":
    main()
