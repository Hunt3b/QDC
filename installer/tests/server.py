#!/usr/bin/env python3
"""Stands in for GitHub and the engine's site: server.py <git repo> <port>.
Serves the newest round-N tag of that repository. Files in <repo>/../control say how to misbehave."""
import io
import json
import os
import re
import subprocess
import sys
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote, urlparse

REPO, PORT = sys.argv[1], int(sys.argv[2])
CONTROL = os.path.join(os.path.dirname(os.path.abspath(REPO)), "control")
seen = {}


def git(*a):
    return subprocess.run(["git", "-C", REPO] + list(a), check=True, capture_output=True).stdout


def rounds():
    return sorted(git("tag", "-l", "round-*").decode().split(), key=lambda t: int(t[6:]))


def engine():
    b = io.BytesIO()
    with zipfile.ZipFile(b, "w") as z:
        z.writestr("fteqwsv64.exe", b"MZ" + b"server" * 90000)
        z.writestr("fteqw64.exe", b"MZ" + b"engine" * 40000)
        z.writestr("readme.txt", "hello")
    return b.getvalue()


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def give(self, body, code=200, cut=None):
        self.send_response(code)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body[:cut] if cut else body)

    def do_GET(self):
        path = unquote(urlparse(self.path).path)
        mode = open(CONTROL).read().strip() if os.path.exists(CONTROL) else ""
        seen[path] = seen.get(path, 0) + 1
        with open(CONTROL + ".log", "a") as f:
            f.write(path + "\n")
        try:
            if path == "/engine.html":
                return self.give(b'<a href="http://127.0.0.1:%d/bin/fteqw-win-x86_64-2026-07-13.zip">Windows</a>' % PORT)
            if path.startswith("/bin/"):
                return self.give(engine())
            if path == "/api/releases/latest":
                if mode == "private":
                    return self.give(b'{"message":"Not Found"}', 404)
                t = rounds()[-1]
                return self.give(json.dumps({"tag_name": t, "name": "Round " + t[6:],
                                             "body": git("tag", "-l", "--format=%(contents)", t).decode()}).encode())
            m = re.match(r"/api/commits/(.+)", path)
            if m:
                return self.give(json.dumps({"sha": git("rev-parse", m[1] + "^{commit}").decode().strip()}).encode())
            m = re.match(r"/api/git/trees/(.+)", path)
            if m:
                files = []
                for row in git("ls-tree", "-r", "-l", "-z", m[1]).decode().split("\0"):
                    if row:
                        info, name = row.split("\t")
                        _, kind, sha, size = info.split()
                        files.append({"path": name, "type": kind, "sha": sha, "size": int(size)})
                return self.give(json.dumps({"tree": files, "truncated": False}).encode())
            m = re.match(r"/raw/([^/]+)/(.+)", path)
            if m:
                if mode == "refuse":
                    return self.give(b"slow down", 429)
                body = git("show", m[1] + ":" + m[2])
                if mode == "damage":
                    body = b"X" + body[1:]
                cut = len(body) // 2 if mode == "flaky" and seen[path] == 1 else None
                return self.give(body, cut=cut)
            m = re.match(r"/zip/(.+)", path)
            if m:
                return self.give(git("archive", "--format=zip", "-1", "--prefix=QDC-abc/", m[1]))
        except subprocess.CalledProcessError:
            pass
        except BrokenPipeError:     # the installer hung up on purpose
            return
        self.give(b"{}", 404)


ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
