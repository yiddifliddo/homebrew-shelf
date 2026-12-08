#!/usr/bin/env python3
"""Homebrew Shelf v0.10.0 - a small local web server for the download and update checks.

    python3 tools/test_server.py PORT DIR

Serves the files in DIR on http://127.0.0.1:PORT/ (only this machine can reach it).
Two extra kinds of address imitate a poor connection:

    /slow/<file>?rate=<bytes a second>   sends the file steadily but slowly
    /stall/<file>?after=<bytes>          sends that many bytes, then nothing more

Used by game/tests/download_check.gd and game/tests/update_check.gd. Never needed to
use Homebrew Shelf itself.
"""
import http.server
import os
import sys
import time
import urllib.parse

PORT = int(sys.argv[1])
ROOT = os.path.abspath(sys.argv[2])


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def do_GET(self):
        url = urllib.parse.urlparse(self.path)
        query = urllib.parse.parse_qs(url.query)
        for mode in ("slow", "stall"):
            if url.path.startswith("/%s/" % mode):
                name = os.path.basename(url.path)
                path = os.path.join(ROOT, name)
                if not os.path.isfile(path):
                    self.send_error(404)
                    return
                self._send(path, mode, query)
                return
        super().do_GET()

    def _send(self, path, mode, query):
        size = os.path.getsize(path)
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(size))
        self.end_headers()
        rate = int(query.get("rate", ["65536"])[0])
        after = int(query.get("after", ["1024"])[0])
        sent = 0
        with open(path, "rb") as f:
            try:
                while True:
                    if mode == "stall" and sent >= after:
                        while True:              # say nothing more until the other side gives up
                            time.sleep(0.5)
                    chunk = f.read(max(1, rate // 10) if mode == "slow" else min(4096, after - sent))
                    if not chunk:
                        return
                    self.wfile.write(chunk)
                    self.wfile.flush()
                    sent += len(chunk)
                    if mode == "slow":
                        time.sleep(0.1)
            except (BrokenPipeError, ConnectionResetError):
                return

    def log_message(self, *args):
        pass


http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
