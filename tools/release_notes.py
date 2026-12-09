#!/usr/bin/env python3
"""Homebrew Shelf v0.11.1 - the notes for a GitHub Release, from README.md.

    python3 tools/release_notes.py 0.11.1 > notes.md

Prints that version's section of the README's "Changes", followed by how to install
or update. Used by .github/workflows/release.yml. Homebrew Shelf's Updates screen
shows the start of these notes under "What's new", so the changes come first.
"""
import os
import sys

version = sys.argv[1].strip().lstrip("v")
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
with open(os.path.join(root, "README.md"), encoding="utf-8") as f:
    lines = f.read().splitlines()

out = []
inside = False
for line in lines:
    if line.startswith("## ") and inside:
        break
    if line.startswith("### "):
        if inside:
            break
        heading = line[4:].strip()
        inside = heading == version or heading.startswith(version + " ")
        continue
    if inside:
        out.append(line)

changes = "\n".join(out).strip()
if not changes:
    sys.exit("README.md has no Changes section for %s." % version)

zip_name = "HomebrewShelf-v%s-batocera.zip" % version
print(changes)
print()
print("---")
print()
print("**Already have Homebrew Shelf 0.6.0 or later?** Press **Y** on the shelf and choose "
      "**Update now**: it downloads this release, checks it, and keeps your settings and games.")
print()
print("**New install:** download `%s` below and unzip it into Batocera's Ports folder "
      "(`\\\\BATOCERA\\share\\roms\\ports` from a PC, or `/userdata/roms/ports`), then in "
      "Batocera choose Main Menu > Game Settings > Update Gamelists. Homebrew Shelf appears "
      "under Ports. The full guide is in the README." % zip_name)
print()
print("The `.sha256` file is the zip's SHA-256 fingerprint, for checking the download.")
