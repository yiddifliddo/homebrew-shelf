#!/usr/bin/env python3
"""Homebrew Shelf v0.11.1 - turns the hand-checked Arduboy games into the app's list.

    python3 tools/make_arduboy_list.py

Reads tools/arduboy_games.json (the hand-checked choice: each game's licence allows
sharing, it runs without the Arduboy FX chip, and its file is pinned to an exact
commit, on its author's GitHub project or in Erwin Ried's Arduboy Collection).
For each game it downloads the file from that pinned address and checks that it is a
real Arduboy program (an Intel HEX file whose checksums add up, with no bootloader
in it), then writes the game into game/data/github_games.json with its size and
SHA-256 fingerprint, replacing the Arduboy games already there. A game that comes as
an .arduboy package (a zip) is opened and its .hex is named and fingerprinted too;
a package made for the Arduboy FX chip is refused.
Each screenshot address must answer with a picture. Nothing is kept: downloads stay
in memory. Exits with 1 if any game fails, and writes nothing. It also writes
docs/ARDUBOY.md, the table of every Arduboy game, its author, licence and source.
"""
import hashlib
import io
import json
import os
import re
import ssl
import sys
import urllib.parse
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHOICE = os.path.join(ROOT, "tools", "arduboy_games.json")
LIST = os.path.join(ROOT, "game", "data", "github_games.json")
TABLE = os.path.join(ROOT, "docs", "ARDUBOY.md")
UA = "HomebrewShelf-list-maker"
MAX_BYTES = 1024 * 1024            # an Arduboy .hex is under 100 KB
APP_END = 0x7400                   # programs end where a 3 KB bootloader (Cathy3K) starts; a file
                                   # that includes a bootloader reaches the end of memory (0x8000)


def _context():
    ca = os.environ.get("HBS_CA_FILE")
    return ssl.create_default_context(cafile=ca) if ca else ssl.create_default_context()


def fetch(url, method="GET"):
    req = urllib.request.Request(url, method=method, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60, context=_context()) as r:
        if method == "HEAD":
            return r.headers.get("Content-Type", "")
        data = r.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise ValueError("bigger than %d bytes" % MAX_BYTES)
    return data


def hex_problem(data):
    """Why this isn't a usable Arduboy program, or "" if it is."""
    try:
        text = data.decode("ascii")
    except UnicodeDecodeError:
        return "not a text HEX file"
    top, base, ended, records = 0, 0, False, 0
    for n, line in enumerate(text.splitlines(), 1):
        line = line.strip()
        if not line:
            continue
        if ended:
            return "data after the end record (line %d)" % n
        if not re.fullmatch(r":[0-9A-Fa-f]{10,}", line) or len(line) % 2 == 0:
            return "line %d isn't an Intel HEX record" % n
        b = bytes.fromhex(line[1:])
        count, addr, kind = b[0], (b[1] << 8) | b[2], b[3]
        if len(b) != count + 5 or sum(b) & 0xFF:
            return "line %d has a wrong length or checksum" % n
        records += 1
        if kind == 0:
            top = max(top, base + addr + count)
        elif kind == 1:
            ended = True
        elif kind == 2:
            base = ((b[4] << 8) | b[5]) << 4
        elif kind == 4:
            base = ((b[4] << 8) | b[5]) << 16
    if not ended or records < 2:
        return "no end record"
    if top > APP_END:
        return "it reaches 0x%X: it includes a bootloader, or is too big for an Arduboy" % top
    return ""


def slug_of(title, taken):
    s = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-") or "game"
    slug, n = "gh-ardu-" + s, 2
    while slug in taken:
        slug, n = "gh-ardu-%s-%d" % (s, n), n + 1
    taken.add(slug)
    return slug


def make(game, taken):
    url = "https://raw.githubusercontent.com/%s/%s/%s" % (game["repo"], game["commit"], urllib.parse.quote(game["path"]))
    data = fetch(url)
    f = {"filename": game["path"].rsplit("/", 1)[-1], "url": url,
         "sha256": hashlib.sha256(data).hexdigest(), "size": len(data)}
    program = data
    if "zip_member" in game:
        with zipfile.ZipFile(io.BytesIO(data)) as z:
            info = json.loads(z.read("info.json")) if "info.json" in z.namelist() else {}
            for b in info.get("binaries", []):
                if b.get("flashdata") or "FX" in str(b.get("device", "")):
                    raise ValueError("it needs the Arduboy FX chip, which Batocera's emulator doesn't have")
            hexes = [n for n in z.namelist() if n.lower().endswith(".hex") and "bootloader" not in n.lower()]
            if len(hexes) != 1:
                raise ValueError("the package should hold one .hex, it holds %s" % hexes)
            program = z.read(hexes[0])
        f.update({"zip_member": hexes[0], "member_sha256": hashlib.sha256(program).hexdigest(), "member_size": len(program)})
    why = hex_problem(program)
    if why:
        raise ValueError(why)
    shots = []
    for s in game.get("screenshots", []):
        if fetch(s, "HEAD").startswith("image/"):
            shots.append(s)
        else:
            print("  (no picture at %s)" % s)
    entry = {"slug": slug_of(game["title"], taken), "title": game["title"], "platform": "ARDUBOY", "typetag": "game",
             "repo": game["repo"], "developer": game["author"], "license": game["license"],
             "date": game.get("date", ""), "tags": game.get("tags", []), "description": game.get("description", ""),
             "website": game.get("website", ""), "commit": game["commit"], "screenshots": shots, "files": [f]}
    if game["via"] == "collection":
        entry["via"] = "arduboy-collection"
    return entry


def main():
    choice = json.load(open(CHOICE, encoding="utf-8"))
    with open(LIST, encoding="utf-8") as fh:
        listed = json.load(fh)
    keep = [g for g in listed["games"] if g.get("platform") != "ARDUBOY"]
    taken = {g["slug"] for g in keep}
    made, failed = [], []
    for game in choice["games"]:
        try:
            made.append(make(game, taken))
            print("ok    %s" % game["title"])
        except Exception as e:                       # noqa: BLE001 - report every game
            failed.append(game["title"])
            print("FAIL  %s: %s" % (game["title"], e))
    if failed:
        print("%d game(s) failed, so the list was not changed: %s" % (len(failed), ", ".join(failed)))
        sys.exit(1)
    listed["games"] = keep + made
    with open(LIST, "w", encoding="utf-8") as fh:
        json.dump(listed, fh, indent=1, ensure_ascii=False)
        fh.write("\n")
    print("%d Arduboy games written to %s" % (len(made), os.path.relpath(LIST, ROOT)))
    write_table(made)


def _cell(text):
    return str(text).replace("|", "/").replace("\n", " ").strip()


def write_table(made):
    """docs/ARDUBOY.md: every Arduboy game in the list, A to Z."""
    rows = []
    for e in sorted(made, key=lambda g: g["title"].lower()):
        where = "Arduboy Collection" if e.get("via") == "arduboy-collection" else "Author's project"
        rows.append("| [%s](%s) | %s | %s | %s |" % (_cell(e["title"]), e["website"], _cell(e["developer"]),
                                                     _cell(e["license"]), where))
    text = ("# Arduboy games in Homebrew Shelf\n\n"
            "Made by `tools/make_arduboy_list.py` from `tools/arduboy_games.json`: %d games. Each one is\n"
            "shared under its own licence and belongs to its author. Its file is pinned to an exact commit,\n"
            "on the author's GitHub project or in\n"
            "[Erwin Ried's Arduboy Collection](https://github.com/eried/ArduboyCollection), and must match\n"
            "its SHA-256 fingerprint. Games that need the Arduboy FX chip aren't included, because\n"
            "Batocera's Arduboy emulator doesn't have one.\n\n"
            "| Game | Author | Licence | From |\n|---|---|---|---|\n" % len(made)) + "\n".join(rows) + "\n"
    with open(TABLE, "w", encoding="utf-8") as fh:
        fh.write(text)
    print("table written to %s" % os.path.relpath(TABLE, ROOT))


if __name__ == "__main__":
    main()
