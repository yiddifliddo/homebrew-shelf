#!/usr/bin/env python3
"""Homebrew Shelf v0.10.1 - checks the GitHub games list.

    python3 tools/check_github_list.py [game/data/github_games.json]

For every game on the list, downloads its file from the pinned address, and checks
that the size and SHA-256 fingerprint match the list, that a zip holds the named
game with its own size and fingerprint, and that the screenshot address answers.
Nothing is kept: each download goes to a temporary folder that is deleted
afterwards. Exits with 1 if anything fails, so a link that has moved or a file that
has changed is caught before a release. It also runs once a week on GitHub
(.github/workflows/check-downloads.yml), which opens a "broken link" issue when
something fails.
"""
import hashlib
import json
import os
import ssl
import sys
import tempfile
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIST = os.path.join(ROOT, "game", "data", "github_games.json")
UA = "HomebrewShelf-list-check"
MAX_BYTES = 16 * 1024 * 1024


def _context():
    ca = os.environ.get("HBS_CA_FILE")
    return ssl.create_default_context(cafile=ca) if ca else ssl.create_default_context()


def fetch(url, limit=MAX_BYTES):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60, context=_context()) as r:
        data = r.read(limit + 1)
    if len(data) > limit:
        raise ValueError("bigger than %d bytes" % limit)
    return data


def check(entry, tmp):
    f = entry["files"][0]
    data = fetch(f["url"], max(MAX_BYTES, f["size"]))     # a Port can be bigger than a ROM
    problems = []
    if len(data) != f["size"]:
        problems.append("size %d, list says %d" % (len(data), f["size"]))
    sha = hashlib.sha256(data).hexdigest()
    if sha != f["sha256"]:
        problems.append("fingerprint %s, list says %s" % (sha, f["sha256"]))
    member = f.get("zip_member") or ""
    if member and not problems:
        path = os.path.join(tmp, "file.zip")
        with open(path, "wb") as out:
            out.write(data)
        with zipfile.ZipFile(path) as z:
            if member not in z.namelist():
                problems.append("zip has no %s" % member)
            else:
                inner = z.read(member)
                if len(inner) != f.get("member_size") or hashlib.sha256(inner).hexdigest() != f.get("member_sha256"):
                    problems.append("%s in the zip doesn't match its size and fingerprint" % member)
    for shot in entry.get("screenshots", []):
        try:
            fetch(shot, 8 * 1024 * 1024)
        except Exception as e:  # a missing picture is worth knowing about
            problems.append("screenshot %s: %s" % (shot, e))
    return problems


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else LIST
    games = json.load(open(path, encoding="utf-8"))["games"]
    failed = 0
    for entry in games:
        with tempfile.TemporaryDirectory() as tmp:
            try:
                problems = check(entry, tmp)
            except Exception as e:
                problems = ["download failed: %s" % e]
        print("%s  %-6s %s" % ("ok  " if not problems else "FAIL", entry["platform"], entry["title"]))
        for p in problems:
            print("        " + p)
        failed += bool(problems)
    print("%d game(s), %d failed" % (len(games), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
