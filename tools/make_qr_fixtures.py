#!/usr/bin/env python3
"""Homebrew Shelf v0.11.0 - makes game/tests/fixtures/qr_expected.json.

    pip install qrcode opencv-python-headless numpy
    python3 tools/make_qr_fixtures.py

For a set of texts, python-qrcode (an independent QR code library) makes the code for
each error correction level and mask, and the SHA-256 of its modules (row by row, "1"
for dark) is recorded with its version. unit_checks.gd makes the same codes with the
app's own qr.gd and compares. A report address is also drawn and read back with
OpenCV's QR reader, to show a phone-style reader can scan it.
Only used to make the test file; nothing from these libraries is shipped.
"""
import hashlib
import json
import os

import cv2
import numpy as np
import qrcode
from qrcode.util import QRData, MODE_8BIT_BYTE

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "tests", "fixtures", "qr_expected.json")
LEVELS = [qrcode.constants.ERROR_CORRECT_L, qrcode.constants.ERROR_CORRECT_M,
          qrcode.constants.ERROR_CORRECT_Q, qrcode.constants.ERROR_CORRECT_H]
URL = ("https://github.com/yiddifliddo/homebrew-shelf/issues/new?template=broken-download.yml"
       "&title=Broken%20download%3A%20Example%20Game&game=Example%20Game&console=Game%20Boy"
       "&error=GitHub%20answered%20with%20error%20404.&version=0.5.0")


def make(text, ecl, mask):
    q = qrcode.QRCode(version=None, error_correction=LEVELS[ecl], border=0, mask_pattern=mask)
    q.add_data(QRData(text.encode("utf-8"), mode=MODE_8BIT_BYTE))
    q.make(fit=True)
    m = q.get_matrix()
    bits = "".join("1" if v else "0" for row in m for v in row)
    return q.version, len(m), bits


def readable(bits, n):
    m = np.array([int(b) for b in bits], dtype=np.uint8).reshape(n, n)
    s = 8
    img = np.full(((n + 8) * s, (n + 8) * s), 255, dtype=np.uint8)
    for y in range(n):
        for x in range(n):
            if m[y, x]:
                img[(y + 4) * s:(y + 5) * s, (x + 4) * s:(x + 5) * s] = 0
    return cv2.QRCodeDetector().detectAndDecode(img)[0]


def main():
    texts = ["HOMEBREW SHELF", "Café ✓ 2048", URL, "x" * 300, "".join(chr(33 + i % 90) for i in range(1000))]
    cases = []
    for i, t in enumerate(texts):
        for ecl in range(4):
            for mask in range(8):
                if (i + ecl + mask) % 3:          # a spread of combinations, not all of them
                    continue
                version, n, bits = make(t, ecl, mask)
                cases.append({"text": t, "ecl": ecl, "mask": mask, "version": version, "size": n,
                              "sha256": hashlib.sha256(bits.encode()).hexdigest()})
    version, n, bits = make(URL, 1, 0)
    assert readable(bits, n) == URL, "OpenCV couldn't read the report address"
    with open(OUT, "w") as f:
        json.dump(cases, f, indent=1, ensure_ascii=False)
    print("made %s with %d codes (versions %d to %d)" % (OUT, len(cases), min(c["version"] for c in cases),
                                                         max(c["version"] for c in cases)))


if __name__ == "__main__":
    main()
