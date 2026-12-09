#!/usr/bin/env python3
"""Homebrew Shelf v0.11.1 - makes BoxedWord's word lists (game/scripts/boxedword_words.gd)
from SCOWL, Kevin Atkinson's free English word lists (http://wordlist.aspell.net/), and
its retro game names from tools/boxedword_retro.txt.

Download SCOWL's release (scowl-2020.12.07.tar.gz, from the wordlist project on
SourceForge), unpack it into a folder of its own, and run:

    python3 -I tools/make_boxedword_words.py <unpacked folder>/scowl-2020.12.07

SCOWL's licence lets anyone use its lists as long as its copyright notice goes with
them: it is in licenses/SCOWL.txt and goes into every release.

What it makes (every word is six letters, a to z; five before 0.10.0):
  - answers: SCOWL's common words (sizes 10 to 35), without plurals, past tenses,
    -ing forms (MAKING), -er and -est forms (FASTER, OLDEST) and a few odd forms (see
    DROP), and never a rude or hurtful word (see BLOCKED);
  - the daily words: the answers spelt the same in US and UK English, shuffled once
    (with a fixed seed) into the order they come up, one a day;
  - the practice extras: answers spelt only the US way (CENTER) or only the UK way
    (CENTRE);
  - the guesses BoxedWord accepts: SCOWL's words up to size 80, the ones spelt the same
    both ways, then the US-only and UK-only ones. The guesses also take SCOWL's
    everyday second spellings (its variant 1 and 2 lists, up to size 80) in both
    spellings; they are never answers. Its rarest variants (variant 3) are left out.
  - the retro game names (since 0.10.0): tools/boxedword_retro.txt, one-word names of
    classic games, 4 to 8 letters, shuffled once (with the same seed) into the order
    the daily retro games come up. Any letters count as a guess in retro mode, so there
    is no guess list for them.
  - the blocked words' fingerprints (since 0.11.0): tools/boxedword_blocked.txt, for
    Library mode, which takes its names from the player's own games and leaves out any
    whose fingerprint is on the list.
"""
import hashlib
import os
import random
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "scripts", "boxedword_words.gd")
BLOCKED_FILE = os.path.join(ROOT, "tools", "boxedword_blocked.txt")
RETRO_FILE = os.path.join(ROOT, "tools", "boxedword_retro.txt")
LETTERS = 6                 # every word is this long (5 before 0.10.0)
RETRO_SHORTEST, RETRO_LONGEST = 4, 8
LEVELS = (10, 20, 35, 40, 50, 55, 60, 70, 80, 95)
ANSWER_SIZE = 35            # SCOWL's "small" list: everyday words
VARIANTS = ("variant_1", "variant_2")   # second spellings accepted as guesses (since 0.9.2)
GUESS_SIZE = 80             # up to SCOWL's "larger" list: almost any real word is accepted
SEED = 20261208             # the daily order; never change it, or the daily words change
PER_LINE = 20

# Real words that make poor answers: odd forms, slang spellings, plurals SCOWL keeps as
# words of their own, and rare or technical words.
DROP = set("""
alibis bayous fezzes khakis rabbis papyri larvae nuclei genera maxima optima strata
laymen madmen seamen selves merest
pended relaid outdid outran redone remade feting
august french martin newton
termly tripos physic theist bootee betcha newbie ashcan sheave powwow pseudo bettor
rebind linker parser mapper rooter raster scalar planar stater bedder wedder blamer
milker passer lander loader puffer pusher signer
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


def scowl_words(folder: str, kind: str, upto: int, sized: bool = True) -> set:
    out = set()
    pattern = r"[a-z]{%d}" % LETTERS if sized else r"[a-z]+"
    for lvl in LEVELS:
        if lvl > upto:
            break
        path = os.path.join(folder, "final", "%s-words.%d" % (kind, lvl))
        if os.path.exists(path):
            for w in open(path, encoding="latin-1").read().split("\n"):
                if re.fullmatch(pattern, w):
                    out.add(w)
    return out


def inflected(w: str, every: set, common: set) -> bool:
    """A plural, a third-person -s or a past tense of another word (BOATS, BAKED,
    CITIES), checked against every word; or an -ing, -er or -est form of an everyday
    word (MAKING, FASTER, OLDEST), checked against the everyday words only, so HONEST
    and DURING stay."""
    if w.endswith("s") and not w.endswith(("ss", "us", "is")) and w[:-1] in every:
        return True
    if w.endswith("es") and w[:-2] in every:
        return True
    if w.endswith("ies") and w[:-3] + "y" in every:
        return True
    if w.endswith("ied") and w[:-3] + "y" in every:
        return True
    if w.endswith("ed") and (w[:-1] in every or w[:-2] in every or (w[-3] == w[-4] and w[:-3] in every)):
        return True
    if w.endswith("ing"):
        stem = w[:-3]
        if stem in common or stem + "e" in common or (len(stem) > 2 and stem[-1] == stem[-2] and stem[:-1] in common):
            return True
    if w.endswith("er") and w[:-2] + "est" in common:
        return True
    if w.endswith("est") and w[:-3] + "er" in common:
        return True
    return False


def chunks(words: list) -> str:
    lines = []
    for i in range(0, len(words), PER_LINE):
        lines.append('\t"%s",' % "".join(words[i:i + PER_LINE]))
    return "[\n" + "\n".join(lines) + "\n]"


def spaced(words: list) -> str:
    lines = []
    for i in range(0, len(words), PER_LINE):
        lines.append('\t"%s",' % " ".join(words[i:i + PER_LINE]))
    return "[\n" + "\n".join(lines) + "\n]"


def retro_names() -> list:
    """The retro game names, as written in boxedword_retro.txt (one a line, then # and
    a note). Every name must be RETRO_SHORTEST to RETRO_LONGEST letters, a to z, once."""
    names = []
    for line in open(RETRO_FILE, encoding="utf-8"):
        name = line.split("#")[0].strip().lower()
        if not name:
            continue
        if not re.fullmatch(r"[a-z]{%d,%d}" % (RETRO_SHORTEST, RETRO_LONGEST), name):
            sys.exit("boxedword_retro.txt: %r isn't %d to %d plain letters" % (name, RETRO_SHORTEST, RETRO_LONGEST))
        if name in names:
            sys.exit("boxedword_retro.txt: %r is listed twice" % name)
        names.append(name)
    return names


def blocked_lines(hashes: set) -> str:
    """The fingerprints, sorted, four to a line with a space between them."""
    out = sorted(hashes)
    lines = ['\t"%s",' % " ".join(out[i:i + 4]) for i in range(0, len(out), 4)]
    return "[\n" + "\n".join(lines) + "\n]"


def main() -> None:
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    folder = sys.argv[1]
    version = open(os.path.join(folder, "VERSION"), encoding="latin-1").read().strip()
    every = set()
    for kind in ("english", "american", "british"):
        every |= scowl_words(folder, kind, 95, sized=False)
    common = set()
    for kind in ("english", "american", "british"):
        common |= scowl_words(folder, kind, ANSWER_SIZE, sized=False)
    block = blocked_hashes()

    def answer_ok(w: str) -> bool:
        return w not in DROP and not inflected(w, every, common) and hashlib.sha256(w.encode()).hexdigest() not in block

    us35, uk35 = scowl_words(folder, "american", ANSWER_SIZE), scowl_words(folder, "british", ANSWER_SIZE)
    both35 = scowl_words(folder, "english", ANSWER_SIZE) | (us35 & uk35)
    if len(sys.argv) == 3 and sys.argv[2] == "--candidates":       # to read through by hand
        print("\n".join(sorted(w for w in both35 | us35 | uk35 if answer_ok(w))))
        return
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

    retro = retro_names()
    random.Random(SEED).shuffle(retro)

    text = '''extends RefCounted
## Homebrew Shelf v0.11.1 - BoxedWord's words, made by tools/make_boxedword_words.py from
## SCOWL %s (Kevin Atkinson's free English word lists; licence in licenses/SCOWL.txt),
## its retro game names, from tools/boxedword_retro.txt, and the blocked words'
## fingerprints, from tools/boxedword_blocked.txt.
## Don't edit by hand: run the tool again. Each line holds %d six-letter words, run
## together (RETRO: %d names, with a space between them).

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

## Retro game names (4 to 8 letters), in the order the daily retro games come up.
## Retro practice picks from them too.
const RETRO := %s

## SHA-256 fingerprints of rude or hurtful words (tools/boxedword_blocked.txt), so the
## words themselves aren't written out: Library mode never uses a name on this list.
const BLOCKED := %s
''' % (version, PER_LINE, PER_LINE, chunks(daily), chunks(practice_us), chunks(practice_uk),
       chunks(guess_both), chunks(guess_us), chunks(guess_uk), spaced(retro), blocked_lines(block))
    open(OUT, "w", encoding="utf-8", newline="\n").write(text)
    print("SCOWL %s: %d daily words, %d + %d practice extras (US, UK), %d + %d + %d guesses (both, US, UK); %d retro game names; %d blocked fingerprints"
          % (version, len(daily), len(practice_us), len(practice_uk), len(guess_both), len(guess_us), len(guess_uk), len(retro), len(block)))
    print("wrote " + os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
