#!/usr/bin/env python3
"""Homebrew Shelf v0.10.1 - makes the fan-patch test files in game/tests/fixtures/patches/.

    python3 tools/make_patch_fixtures.py [path/to/bps-diff]

Every "game" here is made-up random bytes, named "Example ...". No real game is used.
One BPS patch is made by python-bps (an independent BPS tool: pip install python-bps)
and checked by applying it with python-bps too, so the app's BPS code is tested
against someone else's. The hand-made BPS patch uses all four BPS actions, including
a copy that overlaps itself, and is also checked with python-bps. The UPS patch is made
here (UPS has no independent tool to hand). The results are recorded in expected.json.
"""
import json
import os
import random
import shutil
import subprocess
import sys
import zipfile
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "tests", "fixtures", "patches")


def num(n):
    """A BPS / UPS number."""
    out = bytearray()
    while True:
        x = n & 0x7F
        n >>= 7
        if n == 0:
            out.append(0x80 | x)
            return bytes(out)
        out.append(x)
        n -= 1


def crc(b):
    return zlib.crc32(b) & 0xFFFFFFFF


def footer(body, source, target):
    body += crc(source).to_bytes(4, "little") + crc(target).to_bytes(4, "little")
    return body + crc(body).to_bytes(4, "little")


def handmade_bps(source):
    """A BPS patch that uses SourceRead, TargetRead, SourceCopy (both directions) and an
    overlapping TargetCopy. Returns (patch, target)."""
    t = bytearray()
    body = bytearray(b"BPS1")
    meta = b"Example bug fixes, made for Homebrew Shelf's tests."
    src_rel = tgt_rel = 0

    def act(cmd, length):
        body.extend(num(((length - 1) << 2) | cmd))

    def rel(delta):
        body.extend(num((abs(delta) << 1) | (1 if delta < 0 else 0)))

    # SourceRead 1000
    act(0, 1000)
    t += source[0:1000]
    # TargetRead 16
    new = b"HOMEBREW-SHELF!!"
    act(1, len(new))
    body.extend(new)
    t += new
    # SourceCopy 2000 from 20000 (forwards)
    act(2, 2000)
    rel(20000 - src_rel)
    t += source[20000:22000]
    src_rel = 22000
    # TargetCopy 300 from 1000
    act(3, 300)
    rel(1000 - tgt_rel)
    t += t[1000:1300]
    tgt_rel = 1300
    # TargetCopy 64 from 4 bytes back: overlaps itself (repeats the last 4 bytes)
    start = len(t) - 4
    act(3, 64)
    rel(start - tgt_rel)
    for k in range(64):
        t.append(t[start + k])
    tgt_rel = start + 64
    # SourceCopy 500 from 10000 (backwards)
    act(2, 500)
    rel(10000 - src_rel)
    t += source[10000:10500]
    src_rel = 10500
    # SourceRead the rest of the original, then TargetRead 100 new bytes (a bigger game)
    rest = len(source) - len(t)
    act(0, rest)
    t += source[len(t):len(source)]
    extra = bytes(random.Random(7).randbytes(100))
    act(1, len(extra))
    body.extend(extra)
    t += extra
    head = b"BPS1" + num(len(source)) + num(len(t)) + num(len(meta)) + meta
    body = head + body[4:]
    return footer(bytearray(body), source, bytes(t)), bytes(t)


def ups(source, target):
    body = bytearray(b"UPS1") + num(len(source)) + num(len(target))
    n = max(len(source), len(target))
    s = source + bytes(n - len(source))
    t = target + bytes(n - len(target))
    i = last = 0
    while i < n:
        if s[i] == t[i]:
            i += 1
            continue
        body += num(i - last)
        while i < n and s[i] != t[i]:
            body.append(s[i] ^ t[i])
            i += 1
        body.append(0)
        i += 1
        last = i
    return footer(body, source, target)


def changed(source, seed, grow):
    r = random.Random(seed)
    t = bytearray(source)
    for _ in range(12):
        at = r.randrange(0, len(t) - 64)
        t[at:at + r.randrange(4, 64)] = r.randbytes(r.randrange(4, 64))
    return bytes(t[:len(source)] + r.randbytes(grow))


def main():
    bps_diff = sys.argv[1] if len(sys.argv) > 1 else shutil.which("bps-diff")
    bps_apply = os.path.join(os.path.dirname(bps_diff), "bps-apply")
    shutil.rmtree(OUT, ignore_errors=True)
    for d in ["roms/snes", "roms/megadrive", "patches", "bad"]:
        os.makedirs(os.path.join(OUT, d))
    tmp = os.path.join(OUT, "_tmp")
    os.makedirs(tmp)
    r = random.Random(1974)
    quest = r.randbytes(32768)
    racer = r.randbytes(16384)
    puzzle = r.randbytes(8192)
    missing = r.randbytes(4096)
    expected = {}

    def put(rel, data):
        with open(os.path.join(OUT, rel), "wb") as f:
            f.write(data)

    def diff(name, source, target):
        a, b, p = (os.path.join(tmp, x) for x in ("a", "b", "p"))
        put("_tmp/a", source)
        put("_tmp/b", target)
        with open(p, "wb") as patch:                                 # bps-diff writes the patch out
            subprocess.run([bps_diff, a, b], check=True, stdout=patch, stderr=subprocess.DEVNULL)
        out = os.path.join(tmp, "check")
        subprocess.run([bps_apply, a, out, p], check=True)          # python-bps checks it too
        assert open(out, "rb").read() == target
        shutil.copy(p, os.path.join(OUT, "patches", name))

    def note(name, source, target):
        expected[name] = {"source_size": len(source), "source_crc": "%08x" % crc(source),
                          "target_size": len(target), "target_crc": "%08x" % crc(target)}

    # the games you "own"
    put("roms/snes/Example Quest.sfc", quest)
    with zipfile.ZipFile(os.path.join(OUT, "roms/megadrive/Example Racer.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("Example Racer.md", racer)
    put("roms/snes/Example Puzzle.smc", bytes(512) + puzzle)   # with an old copier header

    # patches
    t = changed(quest, 1, 4096)
    diff("Example Quest - Translation.bps", quest, t)
    note("Example Quest - Translation.bps", quest, t)
    p, t = handmade_bps(quest)
    put("patches/Example Quest - Bug Fixes.bps", p)
    out = os.path.join(tmp, "check2")
    subprocess.run([bps_apply, os.path.join(OUT, "roms/snes/Example Quest.sfc"), out,
                    os.path.join(OUT, "patches/Example Quest - Bug Fixes.bps")], check=True)
    assert open(out, "rb").read() == t
    note("Example Quest - Bug Fixes.bps", quest, t)
    t = changed(racer, 2, 1024)
    put("patches/Example Racer - Improved.ups", ups(racer, t))
    note("Example Racer - Improved.ups", racer, t)
    t = changed(puzzle, 3, 0)
    diff("Example Puzzle - Hack.bps", puzzle, t)
    note("Example Puzzle - Hack.bps", puzzle, t)
    diff("Missing Game - Translation.bps", missing, changed(missing, 4, 0))
    shutil.copy(os.path.join(OUT, "patches/Example Quest - Translation.bps"),
                os.path.join(OUT, "patches/Example Quest MSU-1.bps"))
    broken = bytearray(open(os.path.join(OUT, "patches/Example Quest - Translation.bps"), "rb").read())
    broken[len(broken) // 2] ^= 0xFF
    put("patches/Example Broken Patch.bps", bytes(broken))
    put("patches/Old Patch.ips", b"PATCH" + b"\x00\x01\x00\x00\x02AB" + b"EOF")
    put("patches/readme.txt", b"Patch notes: this file is ignored.\n")

    # a patch with correct fingerprints whose actions reach past the end of the game
    body = bytearray(b"BPS1") + num(len(quest)) + num(100) + num(0)
    body += num(((50 - 1) << 2) | 2) + num((len(quest) - 10) << 1)    # SourceCopy beyond the end
    put("bad/Example Quest - Out of Range.bps", footer(body, quest, bytes(100)))

    with open(os.path.join(OUT, "expected.json"), "w") as f:
        json.dump(expected, f, indent=1, sort_keys=True)
    shutil.rmtree(tmp)
    print("made", OUT)


if __name__ == "__main__":
    main()
