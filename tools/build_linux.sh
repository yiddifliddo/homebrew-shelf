#!/bin/bash
# Homebrew Shelf v0.11.0 - build the Linux / Batocera package.
#
#   tools/build_linux.sh
#
# Produces build/HomebrewShelf-v<version>-batocera.zip (and its .sha256) containing:
#   HomebrewShelf.sh                              (Batocera Ports launcher)
#   .data/HomebrewShelf/HomebrewShelf.x86_64      (the app)
#   .data/HomebrewShelf/README.md, LICENSE and licenses/
#
# Needs Godot 4.7.1 and its Linux export template. If GODOT is not set, the
# script fetches both with tools/fetch_godot.py (about 100 MB download).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "${ROOT}/VERSION")"
OUT="${ROOT}/build/HomebrewShelf"
APPDIR="${OUT}/.data/HomebrewShelf"

if [ -z "${GODOT:-}" ]; then
  GODOT="$(python3 "${ROOT}/tools/fetch_godot.py" | sed -n 's/^GODOT=//p')"
fi
echo "Using Godot: ${GODOT}"

echo "1/4 Importing project"
"${GODOT}" --headless --path "${ROOT}/game" --import >/dev/null 2>&1 || true

echo "2/4 Running checks"
"${GODOT}" --headless --path "${ROOT}/game" --script res://tests/unit_checks.gd

echo "3/4 Exporting"
rm -rf "${OUT}"
mkdir -p "${APPDIR}"
"${GODOT}" --headless --path "${ROOT}/game" --export-release "Linux" "${APPDIR}/HomebrewShelf.x86_64"

echo "4/4 Packaging"
cp "${ROOT}/batocera/HomebrewShelf.sh" "${OUT}/HomebrewShelf.sh"
chmod +x "${OUT}/HomebrewShelf.sh" "${APPDIR}/HomebrewShelf.x86_64"
cp "${ROOT}/README.md" "${ROOT}/LICENSE" "${APPDIR}/"
cp -r "${ROOT}/licenses" "${APPDIR}/licenses"
ZIP="${ROOT}/build/HomebrewShelf-v${VERSION}-batocera.zip"
rm -f "${ZIP}"
(cd "${OUT}" && zip -qr -9 "${ZIP}" HomebrewShelf.sh .data)
(cd "$(dirname "${ZIP}")" && sha256sum "$(basename "${ZIP}")" > "$(basename "${ZIP}").sha256")
echo "Done: ${ZIP}"
