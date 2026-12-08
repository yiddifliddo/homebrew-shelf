#!/usr/bin/env python3
"""Homebrew Shelf v0.10.1 - makes the test cartridges for the TIC-80 cover reader.

    pip install pillow
    python3 tools/make_tic80_fixtures.py

Writes small made-up TIC-80 cartridges into game/tests/fixtures/tic80/ (no real
games): covers kept as a screen of colours with and without a palette (and one saved
the way TIC-80 saves blocks, without their trailing zero bytes), covers kept as GIF
pictures (plain, interlaced, and a busy one that fills GIF's code table), a
cartridge with no cover and a damaged one. expected.json records the SHA-256 of each
cover's RGB pixels as Pillow (an independent image library) reads them; unit_checks.gd
reads the same cartridges with the app's tic80_cart.gd and compares.
Only used to make the test files; nothing from Pillow is shipped.
"""
import hashlib
import io
import json
import os
import random

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "tests", "fixtures", "tic80")
W, H = 240, 136
CODE, COVER_GIF, PALETTE, DEFAULT, SCREEN = 5, 3, 12, 17, 18
SWEETIE16 = ["1a1c2c", "5d275d", "b13e53", "ef7d57", "ffcd75", "a7f070", "38b764", "257179",
             "29366f", "3b5dc9", "41a6f6", "73eff7", "f4f4f4", "94b0c2", "566c86", "333c57"]
DB16 = ["140c1c", "442434", "30346d", "4e4a4e", "854c30", "346524", "d04648", "757161",
        "597dce", "d27d2c", "8595a1", "6daa2c", "d2aa99", "6dc2ca", "dad45e", "deeed6"]
PROGRAM = b"-- title: test cartridge\n-- script: lua\nfunction TIC() cls(0) if btn(4) then end end\n"


def block(kind, data, bank=0):
    return bytes([kind | (bank << 5), len(data) & 0xFF, len(data) >> 8, 0]) + data


def pattern(x, y):
    return (x // 15 + y // 17 + (x * y) % 3) % 16


def low(x, y):
    """The pattern with its bottom rows in colour 0, so the screen ends in zero bytes."""
    return pattern(x, y) if y < 100 else 0


def screen_bytes(pick=pattern):
    out = bytearray(W * H // 2)
    for i in range(W * H):
        c = pick(i % W, i // W)
        out[i >> 1] |= c << ((i & 1) * 4)
    return bytes(out)


def rgb_of(palette_hex, pick=pattern):
    img = Image.new("RGB", (W, H))
    img.putdata([tuple(bytes.fromhex(palette_hex[pick(x, y)])) for y in range(H) for x in range(W)])
    return img


def gif_of(busy, interlace):
    img = Image.new("P", (W, H))
    rnd = random.Random(80)
    img.putdata([rnd.randrange(16) if busy else pattern(x, y) for y in range(H) for x in range(W)])
    img.putpalette(sum((list(bytes.fromhex(h)) for h in SWEETIE16), []))
    buf = io.BytesIO()
    img.save(buf, "GIF", interlace=interlace)
    return buf.getvalue()


def digest(img):
    return hashlib.sha256(img.convert("RGB").tobytes()).hexdigest() if img else None


def main():
    os.makedirs(OUT, exist_ok=True)
    mine = ["%02x%02x%02x" % (i * 16, 255 - i * 16, (i * 37) % 256) for i in range(16)]
    pal = b"".join(bytes.fromhex(h) for h in mine) + bytes(48)
    carts, expected = {}, {}
    carts["screen.tic"] = block(PALETTE, pal) + block(SCREEN, screen_bytes()) + block(CODE, PROGRAM)
    expected["screen.tic"] = digest(rgb_of(mine))
    carts["screen_default.tic"] = block(DEFAULT, b"") + block(SCREEN, screen_bytes()) + block(CODE, PROGRAM)
    expected["screen_default.tic"] = digest(rgb_of(SWEETIE16))
    carts["screen_old.tic"] = block(SCREEN, screen_bytes()) + block(CODE, PROGRAM)
    expected["screen_old.tic"] = digest(rgb_of(DB16))
    dark = mine[:15] + ["000000"]                        # its last colour is black
    short_pal = b"".join(bytes.fromhex(h) for h in dark).rstrip(b"\0")
    short_screen = screen_bytes(low).rstrip(b"\0")
    assert len(short_pal) < 48 and len(short_screen) < W * H // 2
    carts["screen_trimmed.tic"] = block(PALETTE, short_pal) + block(SCREEN, short_screen) + block(CODE, PROGRAM)
    expected["screen_trimmed.tic"] = digest(rgb_of(dark, low))
    for name, busy, interlace in [("gif.tic", False, False), ("gif_interlaced.tic", False, True),
                                  ("gif_busy.tic", True, False)]:
        g = gif_of(busy, interlace)
        carts[name] = block(CODE, PROGRAM) + block(COVER_GIF, g)
        expected[name] = digest(Image.open(io.BytesIO(g)))
    carts["nocover.tic"] = block(CODE, PROGRAM)
    expected["nocover.tic"] = None
    good = block(PALETTE, pal) + block(SCREEN, screen_bytes())
    carts["broken.tic"] = good[:-100]                    # the screen block runs past the end
    expected["broken.tic"] = None
    for name, data in carts.items():
        with open(os.path.join(OUT, name), "wb") as fh:
            fh.write(data)
    with open(os.path.join(OUT, "expected.json"), "w", encoding="utf-8") as fh:
        json.dump(expected, fh, indent=1, sort_keys=True)
        fh.write("\n")
    print("%d test cartridges written to %s" % (len(carts), os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
