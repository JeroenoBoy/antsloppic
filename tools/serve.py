#!/usr/bin/env python3
"""Serve a built Antsloppic site the way a production static host would.

    python3 tools/serve.py [dir] [port]      (defaults: dist 8000)

On top of Python's static file server it applies the 301 rules in <dir>/_redirects
(/index -> /, old .html URLs -> clean URLs), redirects folders to their trailing
slash, and answers missing paths with <dir>/404.html and status 404. Standard
library only. Reads the directory fresh on every request, so rebuilds show up
without a restart.
"""
import functools
import http.server
import os
import sys
import urllib.parse

root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "dist")
port = int(sys.argv[2]) if len(sys.argv) > 2 else 8000


def redirects():
    rules = {}
    try:
        with open(os.path.join(root, "_redirects"), encoding="utf-8") as f:
            for line in f:
                parts = line.split()
                if len(parts) >= 2 and not parts[0].startswith("#"):
                    rules[parts[0]] = (parts[1], int(parts[2]) if len(parts) > 2 else 301)
    except FileNotFoundError:
        pass
    return rules


class Handler(http.server.SimpleHTTPRequestHandler):
    def send_head(self):
        url = urllib.parse.urlsplit(self.path)
        rule = redirects().get(url.path)
        if rule:
            target, status = rule
            self.send_response(status)
            self.send_header("Location", target + (f"?{url.query}" if url.query else ""))
            self.send_header("Content-Length", "0")
            self.end_headers()
            return None
        fs = self.translate_path(self.path)
        if os.path.isdir(fs) and not os.path.exists(os.path.join(fs, "index.html")):
            fs = None  # no directory listings
        if fs is None or not os.path.exists(fs):
            return self.not_found()
        return super().send_head()

    def not_found(self):
        page = os.path.join(root, "404.html")
        if not os.path.exists(page):
            self.send_error(404)
            return None
        f = open(page, "rb")
        size = os.fstat(f.fileno()).st_size
        self.send_response(404)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(size))
        self.end_headers()
        return f

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")  # development: always fresh
        super().end_headers()

    def log_message(self, fmt, *args):
        pass


if __name__ == "__main__":
    handler = functools.partial(Handler, directory=root)
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as httpd:
        print(f"Serving {root} on http://localhost:{port}/", flush=True)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            pass
