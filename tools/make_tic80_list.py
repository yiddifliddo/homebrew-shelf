#!/usr/bin/env python3
"""Homebrew Shelf v0.11.1 - turns the hand-checked TIC-80 games into the app's list.

    python3 tools/make_tic80_list.py

Reads tools/tic80_games.json (the hand-checked choice: each game's licence allows
sharing, it is written in Lua, it plays with a controller, and its file is pinned:
to an exact commit on its maker's GitHub project, or to the maker's own upload on
tic80.com, whose address holds the file's fingerprint). For each game it downloads
the file from that address and checks that it is a real TIC-80 cartridge (.tic):
its blocks add up to the whole file, it has code, the code is Lua (the only language
Batocera's TIC-80 has), and it doesn't need a mouse or keyboard. Then it writes the
game into game/data/github_games.json with its size and SHA-256 fingerprint,
replacing the TIC-80 games already there. Nothing is kept: downloads stay in memory,
and no cartridge is ever run. Exits with 1 if any game fails, and writes nothing.
It also writes docs/TIC80.md, the table of every TIC-80 game, its maker, licence
and source.
"""
import hashlib
import json
import os
import re
import ssl
import sys
import urllib.parse
import urllib.request
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHOICE = os.path.join(ROOT, "tools", "tic80_games.json")
LIST = os.path.join(ROOT, "game", "data", "github_games.json")
TABLE = os.path.join(ROOT, "docs", "TIC80.md")
UA = "HomebrewShelf-list-maker"
MAX_BYTES = 1024 * 1024            # a .tic cartridge is at most a few hundred KB
TIC80_CART = "https://tic80.com/cart/"
NAMES_THAT_START_SURF = ("surf.tic", "console.tic")   # these start TIC-80's online browser

# TIC-80 cartridge blocks ("chunks"): a 4-byte header (type in the low 5 bits and bank
# in the top 3 bits of the first byte, then a 16-bit little-endian size), then the data.
CODE, COVER_GIF, PALETTE, CODE_ZIP, DEFAULT, SCREEN, BINARY, LANG = 5, 3, 12, 16, 17, 18, 19, 20
KNOWN = {1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20}
BANK = 64 * 1024


def _context():
    ca = os.environ.get("HBS_CA_FILE")
    return ssl.create_default_context(cafile=ca) if ca else ssl.create_default_context()


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60, context=_context()) as r:
        data = r.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise ValueError("bigger than %d bytes" % MAX_BYTES)
    return data


def chunks(data):
    """The cartridge's blocks as (type, bank, bytes); ValueError if they don't add up."""
    out, i = [], 0
    while i < len(data):
        if i + 4 > len(data):
            raise ValueError("the file ends inside a block header")
        kind, bank = data[i] & 0x1F, data[i] >> 5
        size = data[i + 1] | (data[i + 2] << 8)
        if size == 0 and kind in (CODE, BINARY):
            size = BANK                                    # a full 64 KB bank is stored as size 0
        if kind not in KNOWN:
            raise ValueError("unknown block type %d at byte %d" % (kind, i))
        if i + 4 + size > len(data):
            raise ValueError("a block runs past the end of the file")
        out.append((kind, bank, data[i + 4:i + 4 + size]))
        i += 4 + size
    return out


def code_of(blocks):
    """The cartridge's program text (a long program fills banks from the highest down)."""
    parts = sorted(((b, d) for k, b, d in blocks if k == CODE), reverse=True)
    if parts:
        return b"".join(d for _, d in parts).decode("utf-8", "replace")
    for k, _, d in blocks:
        if k == CODE_ZIP:                                  # old carts: zlib-packed code
            for skip in (0, 2):
                try:
                    return zlib.decompress(d[skip:]).decode("utf-8", "replace")
                except zlib.error:
                    pass
            raise ValueError("its packed code can't be unpacked")
    return ""


def header(code, tag):
    """A '-- tag: value' line from the program's header comment."""
    m = re.search(r"^\s*(?:--|//|;;|#)\s*%s\s*:\s*(.+?)\s*$" % tag, code[:4000], re.M | re.I)
    return m.group(1).strip() if m else ""


def language(blocks, code):
    for k, _, d in blocks:
        if k == LANG:
            return d.decode("ascii", "replace").strip("\0 ").lower() or "lua"
        if k == BINARY:
            return "wasm"
    return (header(code, "script") or "lua").split()[0].lower()


def calls(code, name):
    """How many times the program calls a TIC-80 function (comments left out)."""
    text = re.sub(r"--\[(=*)\[.*?\]\1\]", "", code, flags=re.S)
    text = re.sub(r"--[^\n]*", "", text)
    return len(re.findall(r"(?<![\w.:])%s\s*\(" % name, text))


def cover_kind(blocks):
    kinds = {k for k, b, _ in blocks if b == 0}
    return "screen" if SCREEN in kinds else ("gif" if COVER_GIF in kinds else "")


def survey(data):
    """What the cartridge says about itself, for choosing games by hand."""
    blocks = chunks(data)
    code = code_of(blocks)
    return {"title": header(code, "title"), "author": header(code, "author"), "desc": header(code, "desc"),
            "script": language(blocks, code), "input": header(code, "input"), "license": header(code, "license"),
            "btn": calls(code, "btn") + calls(code, "btnp"), "key": calls(code, "key") + calls(code, "keyp"),
            "mouse": calls(code, "mouse"), "cover": cover_kind(blocks), "code_bytes": len(code),
            "loads_files": calls(code, "dofile") + calls(code, "require") + calls(code, "loadfile")}


def cart_problem(data, checked_by_hand=False):
    """Why this isn't a TIC-80 cartridge Batocera can play with a controller, or "".
    A game that also reads the mouse or keyboard is only let through when someone has
    read its code and found them to be alternatives ("controller_checked")."""
    try:
        s = survey(data)
    except ValueError as e:
        return str(e)
    if s["code_bytes"] == 0:
        return "it has no program"
    if s["loads_files"]:
        return "it loads its program from other files (a maker's work copy), so it can't play on its own"
    if s["script"] != "lua":
        return "it is written in %s, and Batocera's TIC-80 only has Lua" % s["script"]
    if (s["mouse"] or s["key"]) and not checked_by_hand:
        return "it reads the mouse or keyboard (mouse %d, key %d)" % (s["mouse"], s["key"])
    if not s["btn"]:
        return "it never reads the controller"
    return ""


def slug_of(title, taken):
    s = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-") or "game"
    slug, n = "gh-tic-" + s, 2
    while slug in taken:
        slug, n = "gh-tic-%s-%d" % (s, n), n + 1
    taken.add(slug)
    return slug


def url_of(game):
    if game.get("via") == "tic80.com":
        return game["url"]
    return "https://raw.githubusercontent.com/%s/%s/%s" % (game["repo"], game["commit"],
                                                          urllib.parse.quote(game["path"]))


def make(game, taken):
    url = url_of(game)
    if game.get("via") == "tic80.com" and not url.startswith(TIC80_CART):
        raise ValueError("a tic80.com game must come from %s" % TIC80_CART)
    data = fetch(url)
    why = cart_problem(data, bool(game.get("controller_checked")))
    if why:
        raise ValueError(why)
    filename = urllib.parse.unquote(url.rsplit("/", 1)[-1])
    if filename.lower() in NAMES_THAT_START_SURF:
        filename = "game.tic"
    f = {"filename": filename, "url": url, "sha256": hashlib.sha256(data).hexdigest(), "size": len(data)}
    entry = {"slug": slug_of(game["title"], taken), "title": game["title"], "platform": "TIC80", "typetag": "game",
             "repo": game.get("repo", ""), "developer": game["author"], "license": game["license"],
             "date": game.get("date", ""), "tags": game.get("tags", []), "description": game.get("description", ""),
             "website": game["website"], "screenshots": [], "files": [f]}
    if game.get("via") == "tic80.com":
        entry["via"] = "tic80.com"
    else:
        entry["commit"] = game["commit"]
    if game.get("players"):
        entry["players"] = game["players"]
    if game.get("cover_wrong"):                          # its cartridge carries another game's cover
        entry["cover"] = False
    return entry


def main():
    choice = json.load(open(CHOICE, encoding="utf-8"))
    with open(LIST, encoding="utf-8") as fh:
        listed = json.load(fh)
    keep = [g for g in listed["games"] if g.get("platform") != "TIC80"]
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
    print("%d TIC-80 games written to %s" % (len(made), os.path.relpath(LIST, ROOT)))
    write_table(made)


def _cell(text):
    return str(text).replace("|", "/").replace("\n", " ").strip()


def write_table(made):
    """docs/TIC80.md: every TIC-80 game in the list, A to Z."""
    rows = []
    for e in sorted(made, key=lambda g: g["title"].lower()):
        where = "tic80.com" if e.get("via") == "tic80.com" else "Maker's project"
        rows.append("| [%s](%s) | %s | %s | %s |" % (_cell(e["title"]), e["website"], _cell(e["developer"]),
                                                     _cell(e["license"]), where))
    text = ("# TIC-80 games in Homebrew Shelf\n\n"
            "Made by `tools/make_tic80_list.py` from `tools/tic80_games.json`: %d games. Each one is\n"
            "shared under its own licence and belongs to its maker. Its file is pinned to an exact commit\n"
            "on the maker's GitHub project, or to the maker's own upload on [tic80.com](https://tic80.com),\n"
            "and must match its SHA-256 fingerprint. Only games written in Lua that play with a controller\n"
            "are included, because Batocera's TIC-80 only has Lua.\n\n"
            "| Game | Maker | Licence | From |\n|---|---|---|---|\n" % len(made)) + "\n".join(rows) + "\n"
    with open(TABLE, "w", encoding="utf-8") as fh:
        fh.write(text)
    print("table written to %s" % os.path.relpath(TABLE, ROOT))


if __name__ == "__main__":
    main()
