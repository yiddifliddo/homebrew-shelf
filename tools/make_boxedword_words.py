#!/usr/bin/env python3
"""Homebrew Shelf v0.9.2 - makes BoxedWord's word lists (game/scripts/boxedword_words.gd)
from SCOWL, Kevin Atkinson's free English word lists (http://wordlist.aspell.net/).

Download SCOWL's release (scowl-2020.12.07.tar.gz, from the wordlist project on
SourceForge), unpack it into a folder of its own, and run:

    python3 -I tools/make_boxedword_words.py <unpacked folder>/scowl-2020.12.07

SCOWL's licence lets anyone use its lists as long as its copyright notice goes with
them: it is in licenses/SCOWL.txt and goes into every release.

What it makes (every word is five letters, a to z):
  - answers: SCOWL's common words (sizes 10 to 35), without plurals, past tenses and
    a few odd forms (see DROP), and never a rude or hurtful word (see BLOCKED);
  - the daily words: the answers spelt the same in US and UK English, shuffled once
    (with a fixed seed) into the order they come up, one a day;
  - the practice extras: answers spelt only the US way (COLOR) or only the UK way
    (COLOUR... and five-letter ones like FIBRE);
  - the guesses BoxedWord accepts: SCOWL's words up to size 80, the ones spelt the same
    both ways, then the US-only and UK-only ones. Since 0.9.2 the guesses also take
    SCOWL's everyday second spellings (its variant 1 and 2 lists, up to size 80: DONUT,
    SNUCK, NOSEY ...) in both spellings; they are never answers. Its rarest variants
    (variant 3) are left out.
"""
import hashlib
import os
import random
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "scripts", "boxedword_words.gd")
BLOCKED_FILE = os.path.join(ROOT, "tools", "boxedword_blocked.txt")
LEVELS = (10, 20, 35, 40, 50, 55, 60, 70, 80, 95)
ANSWER_SIZE = 35            # SCOWL's "small" list: everyday words
VARIANTS = ("variant_1", "variant_2")   # second spellings accepted as guesses (since 0.9.2)
GUESS_SIZE = 80             # up to SCOWL's "larger" list: almost any real word is accepted
SEED = 20261208             # the daily order; never change it, or the daily words change
PER_LINE = 20

# Real words that make poor answers: odd -ing and -er forms, slang spellings, plurals
# SCOWL keeps as words of their own, and rare or technical words.
DROP = set("""
acing aping awing axing cuing eking ruing suing
abler apter barer baser bluer coyer direr freer huger icier laxer lamer liker muter
odder rarer rawer rifer riper ruder sager saner shyer slier slyer sorer surer tamer
truer viler wryer
gimme gonna wanna kinda sorta dunno lemme
delis gurus kiwis menus saris taxis ivies pends cries dries flies fries pries shies
spies plies thous
dimer sizer edger halon haler infix octal genii uteri maria roman peter weest multi
unman unsay
""".split())


def blocked_hashes() -> set:
    """Fingerprints (SHA-256) of words that are never answers, so the words themselves
    aren't written out here."""
    out = set()
    for line in open(BLOCKED_FILE, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#"):
            out.add(line)
    return out


def scowl_words(folder: str, kind: str, upto: int, five: bool = True) -> set:
    out = set()
    pattern = r"[a-z]{5}" if five else r"[a-z]+"
    for lvl in LEVELS:
        if lvl > upto:
            break
        path = os.path.join(folder, "final", "%s-words.%d" % (kind, lvl))
        if os.path.exists(path):
            for w in open(path, encoding="latin-1").read().split("\n"):
                if re.fullmatch(pattern, w):
                    out.add(w)
    return out


def inflected(w: str, every: set) -> bool:
    """A plural, a third-person -s or a past tense of another word (BOATS, BAKED)."""
    if w.endswith("s") and not w.endswith(("ss", "us", "is")) and w[:-1] in every:
        return True
    if w.endswith("es") and w[:-2] in every:
        return True
    if w.endswith("ied") and w[:-3] + "y" in every:
        return True
    if w.endswith("ed") and (w[:-1] in every or w[:-2] in every or (w[-3] == w[-4] and w[:-3] in every)):
        return True
    return False


def chunks(words: list) -> str:
    lines = []
    for i in range(0, len(words), PER_LINE):
        lines.append('\t"%s",' % "".join(words[i:i + PER_LINE]))
    return "[\n" + "\n".join(lines) + "\n]"


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    folder = sys.argv[1]
    version = open(os.path.join(folder, "VERSION"), encoding="latin-1").read().strip()
    every = set()
    for kind in ("english", "american", "british"):
        every |= scowl_words(folder, kind, 95, five=False)
    block = blocked_hashes()

    def answer_ok(w: str) -> bool:
        return w not in DROP and not inflected(w, every) and hashlib.sha256(w.encode()).hexdigest() not in block

    us35, uk35 = scowl_words(folder, "american", ANSWER_SIZE), scowl_words(folder, "british", ANSWER_SIZE)
    both35 = scowl_words(folder, "english", ANSWER_SIZE) | (us35 & uk35)
    daily = sorted(w for w in both35 if answer_ok(w))
    random.Random(SEED).shuffle(daily)
    practice_us = sorted(w for w in us35 - uk35 - both35 if answer_ok(w))
    practice_uk = sorted(w for w in uk35 - us35 - both35 if answer_ok(w))

    us80, uk80 = scowl_words(folder, "american", GUESS_SIZE), scowl_words(folder, "british", GUESS_SIZE)
    second = set()
    for kind in VARIANTS:
        second |= scowl_words(folder, kind, GUESS_SIZE)
    guess_both = scowl_words(folder, "english", GUESS_SIZE) | (us80 & uk80) | set(daily)
    guess_both |= second - us80 - uk80
    guess_us = sorted((us80 | set(practice_us)) - guess_both)
    guess_uk = sorted((uk80 | set(practice_uk)) - guess_both)
    guess_both = sorted(guess_both)

    text = '''extends RefCounted
## Homebrew Shelf v0.9.2 - BoxedWord's words, made by tools/make_boxedword_words.py from
## SCOWL %s (Kevin Atkinson's free English word lists; licence in licenses/SCOWL.txt).
## Don't edit by hand: run the tool again. Each line holds %d five-letter words, run together.

## The daily words, in the order they come up (one a day, from BoxedWord's first day).
## All spelt the same in US and UK English.
const DAILY := %s

## Practice answers spelt only the US way, or only the UK way (practice also uses DAILY).
const PRACTICE_US := %s
const PRACTICE_UK := %s

## Words accepted as guesses: spelt the same both ways, then only the US or UK way.
const GUESS_BOTH := %s
const GUESS_US := %s
const GUESS_UK := %s
''' % (version, PER_LINE, chunks(daily), chunks(practice_us), chunks(practice_uk),
       chunks(guess_both), chunks(guess_us), chunks(guess_uk))
    open(OUT, "w", encoding="utf-8", newline="\n").write(text)
    print("SCOWL %s: %d daily words, %d + %d practice extras (US, UK), %d + %d + %d guesses (both, US, UK)"
          % (version, len(daily), len(practice_us), len(practice_uk), len(guess_both), len(guess_us), len(guess_uk)))
    print("wrote " + os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
