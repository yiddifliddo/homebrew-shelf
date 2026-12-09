# Homebrew Shelf - development log

## v0.11.1

**Reported by Yiddifliddi:** "It only found a few thousand games out of 25000. Why is
that". It was the names number: Library had looked through all their games, but only
one-word names of 4 to 8 letters counted, and most games' names are longer.

**Agreed:** two of the three ways offered to find more names:
- **Main title:** use the part before a colon or a dash ("Metroid: Zero Mission" is
  METROID).
- **Two short words:** join two words when they make 8 letters or fewer ("Dig Dug" is
  DIGDUG), with no gap shown on the tiles.

Longer names (up to 10 letters) weren't chosen.

**How it was built (`boxedword_library.gd`):**
- `name_words()` tries the whole name (tags off), then its `main_title()` (before the
  first `:`, ` - `, ` – ` or ` — `). Each try takes one or two words, cleans each the
  way one word was cleaned before, and keeps them if they make 4 to 8 letters.
- `library_name()` leaves a name out if it, or either of its two words, has a blocked
  fingerprint.
- `CACHE_VERSION` is 2, so a list saved by 0.11.0 counts as not looked yet, and Library
  looks through the games again by itself.
- Texts: the Library screen and How to play give the two examples. How to play's line
  was shortened after the layout check found the page 5 pixels too tall.

**Tests:**
- **Unit checks:** 367 pass (6 new, in `_v0111_checks`, plus 14 new name cases).
- **Fixtures:** made-up empty files for Dig Dug, Metroid - Zero Mission (on a new gba
  folder), Mega Man - Dr. Wily's Revenge (with a game list entry) and Golden Axe (too
  long joined). The pretend folder now gives 14 names from 26 games.
- **`boxedword_check.gd` and `layout_check.gd`:** pass.

## v0.11.0

**Asked for by Yiddifliddi:** "is it possible to have library mode where we take game
names from the games people have installed on their Batocera installation / I have over
190,000 games on my install for example".

**Agreed:**
- **A separate Library game,** a local challenge: different on every Batocera, as many
  games as you like, with its own stats, and no daily one.
- **The names:** from the games on the Batocera (game list names, and ROM file names
  that aren't in a game list), with tags like (USA) and [!] taken off, one word of 4
  to 8 letters, BIOS and hidden games skipped, and the blocked fingerprints kept out.
- **Looked through once,** in the background, and remembered, so 190,000 games don't
  slow it down. Nothing is sent.
- **The clue:** after 4 guesses, the consoles you have it on ("Give the clue after 4
  guesses").

**How it was built:**
- **Looking through (`boxedword_library.gd`, new):**
  - For each console folder in the ROM folder, its `gamelist.xml` is read first (with
    Godot's XML parser), then the files not in it (up to 3 folders deep).
  - Skipped: hidden entries, anything with "bios" in its name or path, BIOS sets like
    neogeo, media folders (images, videos, manuals ...), files that are never games
    (pictures, saves, text ...), and names like README or SETUP.
  - Arcade and ScummVM folders only use their game lists, as their file names are short
    codes (sf2, mslug).
  - `untagged()` takes off (...), [...] and {...}; `clean_name()` keeps a name of one
    word, drops joiners (Pac-Man is PACMAN, Q*bert is QBERT), turns accents into plain
    letters (Pokémon is POKEMON), and keeps 4 to 8 letters.
  - It runs on a thread, says how far it's got, and can be stopped (when Homebrew Shelf
    quits). 190,000 game list entries take about 6 seconds here, and the saved list is
    about 316 KB.
- **The clue:** console names come from Homebrew Shelf's own names, then Batocera's
  `es_systems.cfg`, then the folder name in capitals. Up to three are named, with "and
  N more" for the rest, kept to one line.
- **Blocked words:** 144 more fingerprints for 4 to 8 letters were added to
  `tools/boxedword_blocked.txt`, and `make_boxedword_words.py` now copies them all into
  the app (`BLOCKED`), so a game's name can be checked against them. Only fingerprints
  are in the app and the repository.
- **The save:** `boxedword.json` gains a `library` game (its answer and consoles) and
  `library_played`, `library_won` and `library_wins_in`. A 0.10 save carries on, and a
  damaged library game is dropped.
- **The screens (`boxedword_ui.gd`):**
  - **Menu:** a seventh button, Library, with a note ("looking through your games",
    "your own games", "carry on" ...). The buttons are 4 pixels shorter so all seven fit.
  - **Library screen:** shows the looking through as it goes, then "Found N names in
    your N games", with Play and Menu; or, when there are none, says why, with Look
    again.
  - **Game:** the "N LETTERS" tag as in the retro game. The line under the title says a
    clue comes after 4 guesses, then shows it in mustard, with a tap sound as it
    appears.
  - **Options:** "Library: look through my games again", with when it last looked.
  - **How to play:** a line about Library mode.

**Tests:**
- **Unit checks:** 361 pass (26 new, in `_v0110_checks`): the blocked list in the app
  matches the tools file; names and tags; reading a game list; the made-up library in
  `tests/fixtures/library/` gives exactly 12 names from 22 games; a blocked name is
  left out; a missing folder; stopping; console names, including from an
  `es_systems.cfg`; the clue's wording, including shortening; the saved list, and a
  damaged one; Library stats; a 0.10 save carrying on.
- **`boxedword_check.gd`:** 75 pass. Library mode with no games ("No games found");
  the made-up library (12 names from 22 games); a game with no clue after 3 guesses and
  the clue after 4; a win; Next game; the Options note; looking again while 60,000 more
  made-up games are added, going back to the menu meanwhile; the list kept after a
  restart.
- **`layout_check.gd`:** the fullest Library screens fit: an eight-letter name with a
  long clue, a lost game with huge stats, looking through, found, none found, and
  Options with a long date.
- **Layout fixes:** it found the menu 25 pixels too tall with seven buttons, and the
  game screen too wide with a long clue. The buttons were made shorter, and the clue
  kept to one line.

## v0.10.1

**What happened:** 0.10.0's release build on GitHub failed (Yiddifliddi got the "All
jobs have failed" email).
- **The cause:** one unit check copies the computer's `sleep` program to stand in for
  Homebrew Shelf while it updates itself. That GitHub machine's `sleep` refused to run
  under another name: "Requested utility `HomebrewShelf` does not match executable
  name". The same check had passed on the same kind of machine that morning.
- **The fix:** agreed with Yiddifliddi, fix the test, not the app. The check now falls
  back to a copy of perl when `sleep` won't stay running.

**Why it's 0.10.1:** the fix was first pushed as 0.10.0, and nothing was built.
- The Release workflow only starts on a push that changes `VERSION`, once a day, or
  by hand, and re-running or starting it by hand isn't allowed from this session.
- Yiddifliddi asked why it now needed starting by hand when the last releases
  didn't. Every release before had changed the version number.
- Agreed: call it 0.10.1, as the version rule says for every code change, so it builds
  by itself.

0.10.1 is the first release with 0.10.0's changes; the app is the same as 0.10.0.
Screenshots retaken with 0.10.1.

## v0.10.0

**Asked for by Yiddifliddi:** "Can we expand to 6 words. Also I'd like to have a retro
game mode where they can guess the name of the retro game is that possible".

**Agreed:**
- **6 letters only:** every BoxedWord word is six letters, and the five-letter game
  goes.
- **Classic retro games:** famous 70s to 90s arcade, console and home computer games,
  names only (no logos, pictures or music).
- **One-word names:** 4 to 8 letters, any letters count as a guess, six tries.
- **Both:** a daily retro game (the same for everyone, with its own streak) and retro
  practice.

Pictures of the menu, the six-letter daily word, the daily retro game, an eight-letter
retro name, How to play, and a clip with sound (a retro practice game, GAUNTLET,
LEMONADE, LEMMINGS) were shown first, and approved ("Yes, release 0.10.0").

**How it was built:**
- **The word lists:** `tools/make_boxedword_words.py` makes six-letter lists from SCOWL
  as before: 2,406 daily words, 28 US-only and 40 UK-only practice words, and about
  20,000 guesses. Plurals and other inflected forms are left out of the answers: -s,
  -es, -ed, -ies, -ied and -ing endings, plus -er and -est when the shorter word is
  common. A short `DROP` list keeps out odd answers the rules miss. 53 six-letter
  fingerprints were added to `tools/boxedword_blocked.txt`, and its daily order still
  uses the same `SEED`.
- **The retro names:** 168 names are in `tools/boxedword_retro.txt`, each with its year
  and machine. The tool shuffles them into a fixed order into `RETRO`.
- **The rules (`boxedword.gd`):** `LETTERS` is 6. `mark()`, `hard_problem()` and
  `letter_marks()` work for any length. The retro game uses `retro_name()` (numbered
  like the daily word from 1 December, so 8 December is #8), `retro_title()`,
  `retro_game()`, `random_retro()` and `retro_guess_ok()`. `record()` takes the mode
  ("daily", "practice", "retro" or "retro_practice"), and the retro modes count in
  their own stats (`retro_played`, `retro_streak`, `retro_wins_in` ...).
- **Saved games:** a daily number is only ever counted once (`last_daily`,
  `retro_last_daily`). A 0.9 save carries on:
  - if today's five-letter daily was finished (won, or six tries), it was counted, so
    `last_daily` is set to today and the new six-letter word isn't counted again;
  - if it was only started, the new word counts;
  - five-letter guesses and practice words are dropped.
- **The screens (`boxedword_ui.gd`):**
  - **Tiles:** the box is sized for six 90-pixel tiles, and `Tiles.set_letters()`
    shrinks them to fit up to eight, centred.
  - **Retro tags and messages:** a mustard "N LETTERS" tag instead of the spelling.
    The "not enough letters" message names the length ("the name has seven").
  - **Label tape:** the letters stamped on the tape sit closer together for long
    names.
  - **Menu:** six buttons (`MENU`), with the stats moved under the tiles on the left
    so everything fits.
  - **Sound:** the celebration goes up to eight notes (G, A, C, D, E, G, A, C).

**Tests:**
- **Unit checks:** 32 new ones in `_v0100_checks`. The older BoxedWord checks now use
  six-letter words: LEVEES against BRIDLE, TEEPEE against THRICE, CENTER and FIBRES,
  and DONUTS, CATSUP, RACOON and LYCHEE as second spellings.
- **`boxedword_check.gd`:** plays the six-letter daily word, then the daily retro game
  (a short guess, a guess of any letters, the win), then retro practice.
- **`layout_check.gd`:** fills an eight-letter and a four-letter retro board.
- **Layout fixes:** it found the game screen 14 pixels too wide, the stats beside a
  finished game cut off, and How to play too tall. These were fixed with 90-pixel
  tiles, a fixed-height stats column and a wider text column.

## v0.9.2

**Reported by Yiddifliddi:** BoxedWord doesn't play the way they expect a guess-the-word
game to. Their photos showed "Daily word #0" on Monday 7 December, and a lost game
(answer MOUND) where they couldn't tell which letters were in the word but in the
wrong place, so they moved letters that were already right.

**What was wrong:** the marking itself was correct (right place, somewhere else, not in
the word, with repeated letters handled the usual way). But "somewhere else" was a
mustard tile with a thin orange ring, and on a TV that looked like the orange "right
place" tile. Nothing on the game screen said what the colours meant (only the How to
play screen did). And daily word #1 was 8 December, so a clock that said 7 December
got #0.

**Agreed:** clearer "somewhere else" tiles, a key on the game screen, and daily words
numbered from 1 December. Pictures of the new tiles (the same MOUND game) were shown
first. The letter wheel stays. Not agreed, so not done: pressing A to check a guess,
and marking any five letters.

**Then asked for by Yiddifliddi:** "Make it green if it's in the right spot", and "Add a
celebration sound when the right letter in the right spot is correct". A clip of a
practice game (POLAR, DOUGH, MOUND) recorded from the game, picture and sound, was
shown first, and approved ("Yes, release it").

**Then asked by Yiddifliddi:** "Why did donut not work as a word". SCOWL keeps DONUT
in its list of second spellings (variant 2), and the word tool only read its English,
American and British lists, so DONUT and about 200 other everyday second spellings
(SNUCK, JELLO, NOSEY ...) weren't accepted. Agreed: they count as guesses in both
spellings, never as answers. The tool reads SCOWL's variant 1 and 2 lists up to size
80 for guesses only; variant 3 (the rarest, with some crude words) is left out. The
daily words, practice words and US-only and UK-only guesses came out exactly the same,
with 205 words added to the guesses.

**How it was built:** in `boxedword_ui.gd`, "right place" is a solid green tile
(`RIGHT_TILE`, also the wheel's square) and "somewhere else" is a light tile
(`RING_TILE`) with a thick ring in the app's orange (`RING`, the same as
`UiTheme.ORANGE`), at least 4 pixels wide on a tile and 3 on the wheel. `KeyTile` draws
a small tile with `Tiles.draw_tile`, and `KEY` lists the three marks and their names;
the key sits under the date on the game screen. In `boxedword.gd`, `FIRST_DAY` is 1
December 2026, and `daily_title()` gives "Daily word #N", or just "Daily word" for a
number below 1. The saved daily game is matched by number, so after the update
today's daily word is a fresh game; the stats are kept. The celebration
(`boxedword_sound.gd`, `cheer0` to `cheer4`) is a grace note a fourth below, then a
bell note with a few high twinkles, on G, A, C, D and E rising. Each has its own
player so they ring over each other, and the row's turn-over plays the next one as
each green tile shows (halfway over).

## v0.9.1

**Asked about by Yiddifliddi:** "Did you add a preview screen to the ports list for the
app", with their photo of the Ports list showing Homebrew Shelf with a blank panel,
"HomebrewShelf" as its name and "Unknown" date and players. That photo was taken on
0.8.0, before the Ports entry (0.8.1) and its preview picture (0.8.2) existed; the
entry fills in the first time a newer version starts.

**Found while checking:** the 0.9.0 preview picture (`game/art/screenshot.png`) said
"loading ..." on every console's cartridge. The tour took its shelf shot after a fixed
4 seconds, and that run the counts from Homebrew Hub took longer. The README
screenshots were fine (taken later in the tour).

**Agreed:** a 0.9.1 with the top shelves as the preview (as in 0.8.2, now with the
counts), plus the fix for the log error after an install when Batocera's game-list
service doesn't answer (found during 0.9.0; the message showed, but the console's name
was handed to a message with no gap for it). Then, asked and agreed ("Sure"): a safety
net, so the Ports entry is sent again next start if Batocera doesn't take it.

**Checked against Batocera's own code:** EmulationStation's `/addgames/ports` (in
`HttpServerThread.cpp` and `Gamelist.cpp`) finds an existing game by its full path and
updates its name, pictures, date and players, which is what Homebrew Shelf sends
(`/userdata/roms/ports/HomebrewShelf.sh`). It answers 200 ("OK"), 201 ("Game added.
System not updated") or 204 ("No game added / updated") when it found nothing to
update. Homebrew Shelf counted any 2xx as done, so a 204 would never have been tried
again until the next version.

**How it was built:** `main.gd` gets `installed_text()`, which only names the console
in the message that has a gap for it. The installer's `_es_send()` returns
EmulationStation's answer (0 for none), and `_es_post()` (used for installing games,
unchanged) is built on it. `self_listing.gd` only records the entry as listed on 200 or
201 (`accepted()`). The tour waits until every console's count has loaded (up to 60
seconds) before the shelf shot, and fails rather than save a "loading ..." picture. The
preview was remade from the new shot with `tests/make_art.gd --shelf=`.

## v0.9.0

**Asked for by Yiddifliddi:** a word game of their own, to sit with Homebrew Shelf. The
name was chosen as **BoxedWord** (an earlier choice, LetterBox, clashed with an existing
game). Then: "Make a toggle for the spelling", "Can we include it with Homebrew Shelf",
and, partway through, "Can you make letter selection inspirational from the 80s label
makers" (with a photo of an orange embossing label maker).

**Agreed before building:**
- Built in, on the shelf only (no separate Ports entry): a cartridge at the end of the
  third shelf, after the Arduboy and TIC-80, saying "Word game" and the daily streak.
- Homebrew Shelf's own wood style, and its own look throughout: wooden letter tiles in a
  wooden box, marks with a shape as well as a colour (solid orange, mustard with a ring,
  dark), its own name, words, sounds and pictures. No borrowed names, word lists, colours
  or share squares.
- US spelling to start, with a US / UK switch in Options, and hard mode (off to start).
  A change waits for the next word. The daily word comes from the date alone (offline)
  and only from words spelt the same in US and UK, so it's the same word either way.
- Words from SCOWL (notice licence, no restrictions on use), answers everyday words and
  never rude ones. Stats and settings saved and kept through updates.
- The new wording on the start-up screen, under the shelf and in the Ports list:
  "Homebrew Shelf doesn't host anyone else's games. Every game belongs to its creator /
  developer and downloads straight from where they publish it."
- Then, for the label maker: the wheel replaces the on-screen QWERTY keyboard I had
  built first; the row being typed shows as embossed label tape; Left and Right turn the
  wheel one letter, Up and Down five.

**How it was built**
- **The words:** `tools/make_boxedword_words.py` reads SCOWL 2020.12.07. Answers come from
  its commonest lists (size 35), with US-only and UK-only spellings kept apart for
  practice; plurals and past tenses are dropped by checking each word against every
  SCOWL word (a first try only looked at five-letter words, so it kept plurals like
  "cards"), and a short list of odd forms (such as "acing" and "gimme") is dropped by
  hand. Rude or hurtful words are dropped by their SHA-256 fingerprints, so the words
  themselves are never written into the project or the tests. Guesses come from sizes up
  to 80. The daily words are shuffled once with a fixed seed: 1,938 of them, so they last
  over five years before starting again.
- **Marking:** right places first, then somewhere else from the letters left over, so a
  letter is never marked more times than the word has it.
- **The label maker:** drawn in code. A cream wheel with a ridged rim and A to Z round
  it (each letter marked like the tiles), turning with a short ease; a chunky orange body
  with a squeeze lever that rises as a letter is stamped; the selected letter big in the
  hub; and a strip of red label tape coming out with the letters stamped so far, a little
  uneven like real embossed letters. Holding the D-pad turns it after a moment (0.35
  seconds, then a letter every 0.08). The stick works too, turning once each time it's
  pushed. No control has the focus while the wheel is in use, so A can't press a hidden
  button.
- **Sounds,** made in code like the floppy drive: the wheel's click, a crunchy stamp, a
  wooden tap, a knock as each tile turns over, a three-note chime for a win and a buzz
  for a word that doesn't count. The clicks play on their own player, so fast turning
  doesn't cut the other sounds off.
- **Start with Select (or the hotkey) held** is left alone, so it still quits Homebrew
  Shelf as everywhere else.

**Found while testing**
- **A bug from earlier versions:** after an install, if Batocera's game-list service
  couldn't be reached, the "Installed" message itself fails (its wording has nowhere to
  put the console's name), so the message doesn't show. Reported to Yiddifliddi rather
  than changed without asking.
- The first version of the BoxedWord check pressed A before the start-up screen was
  ready for it, so the press went to the shelf; the check now sets the notice as seen,
  as a returning player would have.

**Checked:** 284 unit checks (42 new); `tests/boxedword_check.gd` (new, 44 checks) plays
it in the real app; the layout check shows BoxedWord's screens at their fullest (huge
stats, the longest message) and they fit; the tour reaches the Arduboy past BoxedWord
and takes BoxedWord's screenshots; every other end-to-end check as before.

## v0.8.2

**Reported by Yiddifliddi** (with photos of the TV):
- "Some images for games push the screen wide": on ColorMix, **GAMES ONLY** and the
  licence line ran off the right of the TV.
- "The image on the TV made the TV stretch. Did you catch that. Stop that from happening
  every else stops too" (after I had explained the long licence).
- "There is no screen preview here", and "We need one like this" (Rush of Power's Ports
  entry, with a screenshot of the game as its preview picture). Their Ports entry for
  Homebrew Shelf was blank, with the file name and "Unknown" date and players.

**Why**
- **The wide screen:** it wasn't the pictures. ColorMix, CountNumbers, MathSplit, ShapeSum
  and Stringer (TIC-80, all by 0xDCODE) share a long licence line ("MIT (code); coin art
  and sounds CC-BY-NC-SA (from Rekenspelletje by ...)"), and it was the only line under
  the TV that couldn't wrap. A line that can't wrap makes its whole column as wide as
  the text: 904 pixels where there is room for 800 under the TV, and 1066 where there is
  room for 852 on the details screen. That pushed every screen 104 pixels past the
  edge. Every other game fitted.
- **The stretched TV:** a picture can't make the TV bigger by itself (the TV's picture
  is set to ignore its own size and keep its shape, centred). But the TV under the
  games list takes the width of its column, and the long licence had widened that
  column by 104 pixels, so the TV was 904 wide instead of 800, and the picture,
  keeping its shape, sat in it with wider black bars at the sides. So the picture did
  look stretched, and it was the same fault. Pictures of odd sizes had never been
  tested, though, and the columns of words could still stretch a screen if some future
  line didn't wrap, so both are now covered.
- **Found while testing it:** on a game's details screen, a long description could make
  the page taller than the TV and push Install and Back partly or fully off the bottom
  (19 games, measured with Batocera's own folder names: Augury, GBAtris, Star Honor and
  others). This was already in earlier versions.
- **The blank Ports entry:** their photos of the shelf still showed 0.8.0 at the bottom
  right, and the Ports entry is only added from 0.8.1 (published the night before), so
  the likely answer was to update with **Y**. The
  entry also left the date and players unset, so they would have said "Unknown" anyway.

**Agreed before building:** wrap long lines (keeping the full credit); cut a long
description short so the buttons always show; put a safety net on every screen so
nothing (words or pictures) can ever stretch it again; fill in the date and players; and make
the Ports preview picture a real screen of the app, the shelf (chosen from the shelf, a
game on the TV, or the start-up screen), with the wood-grain cover as the box art.

**Built**
- **`main.gd`:** the licence line (under the TV and on the details screen) and the BIOS
  line on the details screen wrap. On the details screen, a long description is cut
  short at a word, ending " ...", just enough for the page to fit (`_fit_detail`, run
  each frame on that screen, measuring how far past the bottom it goes and how many
  lines that is).
- **`main.gd`, the safety net:** the words beside every TV (games list, details,
  updates, fan patches, installed games) sit in a frame (`_guarded`: a ScrollContainer
  that never shows scroll bars), and a frame doesn't take the size of what's in it. So
  a column keeps the width and height the screen gives it, and anything that still
  doesn't fit is cut off at its edge instead of pushing the screen. `_fit_detail` now
  measures the details against their frame.
- **`self_listing.gd`, `settings.gd`:** the Ports entry's preview picture is the shelf
  (`art/screenshot.png`), the wood-grain cover is its box art (`<thumbnail>`, saved as
  `HomebrewShelf-thumb.png`), and it gives `<releasedate>` (from the new `RELEASE_DATE`
  next to `VERSION`) and `<players>1</players>`. A missing box art also makes it list
  itself again.
- **`tests/make_art.gd`:** `--shelf=` makes `art/screenshot.png` (1280 x 720) from the
  screenshot tour's `01_shelf.png`, so the preview is the app's own shelf.
- **`tests/layout_check.gd` (new):** shows every game on the GitHub list, the Homebrew
  Hub games in a cache folder, and two made-up games (the longest real title, developer
  and licence with the most tags and a very long description, then the same lengths
  with no spaces) in the games list and on the details screen of the real app, and
  checks that no screen is wider than 1920 or taller than 1080, that no real game's
  words are cut off in their frames, and that the games list's TV is the same size for
  every game. Then it puts pictures of six sizes and shapes (4000 x 3000, 64 x 2000,
  3000 x 40, 1 x 1, 160 x 144, 1920 x 1080) on the games list's TV and a game's TV and
  checks neither the TVs nor the screens change size. Run without a display it
  only measures widths: heights came out differently headless, so it runs with
  `xvfb-run`. Before the fix it found exactly the five games (games list 2024 pixels
  wide, details 2134).

**Checked**
- **Unit checks:** pass (242 checks, 11 new): the licence line wraps in both places and
  the BIOS line wraps; the words beside every TV sit in a frame that can't stretch the
  screen; a long description is cut at a word with " ..." and a short one is left
  alone; the preview picture is 1280 x 720, solid, and is the app's own shelf (its
  wood-grain header); the release date is a real date; the Ports entry gives the date
  and 1 player; the preview is the shelf and the cover is the box art.
- **`layout_check.gd` (new), with a display:** passes (8 checks) over 314 games (242 on
  the GitHub list, 70 from Homebrew Hub, 2 made up): every game fits across the screen
  and nothing runs off the bottom, in the games list and on the details screen; no real
  game's words are cut off; the longest description (MannBarSchwein) is cut short and
  the Install button shows; the games list's TV is 800 x 460 for every game; pictures
  of 4000 x 3000, 64 x 2000, 3000 x 40, 1 x 1, 160 x 144 and 1920 x 1080 on both TVs
  change neither the TVs nor the screens; ColorMix's licence wraps onto a second line.
  Before the safety net, the made-up games made the games list 1130 and 1101 pixels
  tall; now their extra words are cut off at the frame's edge and the screens stay
  1920 x 1080. Pictures of ColorMix, the longest description and the made-up game were
  looked at.
- **`self_list_check.gd`:** passes (13 checks): all three pictures saved, and the entry
  sent with the box art, date and players.
- **`download_check.gd`, `update_check.gd`, `port_check.gd`, `patch_check.gd`,
  `intro_check.gd`, `live_check.gd`:** pass (4, 12, 18, 24, 8 and 35 checks).
- **Tour:** 46 screenshots retaken with 0.8.2; the fan patches, installed games and
  updates screens look as before. On its first start from the made-up Ports folder it
  listed itself and saved `HomebrewShelf-image.png`, `-thumb.png` and `-marquee.png`.
  The Ports preview picture was made from this tour's shelf (it shows v0.8.2).
- **The log line** Batocera keeps (`es_launch_stdout.log`) now says "Ports list:
  Homebrew Shelf added with its preview picture, box art and logo".

## v0.8.1

**Reported by Yiddifliddi:** "There is no cover art for Homebrew Shelf inside the ports
or a loading screen before the app opens."

**Why:** Homebrew Shelf adds every game it installs to Batocera's game lists, but it
never listed itself: the package has no pictures, and Batocera's Ports list only knew
it as a file name. And Godot's start-up picture was switched off, so the screen stayed
blank while the program loaded.

**Agreed before building:** both fixes, with pictures drawn by the app in its own
wood-grain style (no outside pictures).

**Built**
- **The pictures (`tests/make_art.gd`, `game/art/`):** a developer tool that draws three
  pictures with the app's own code (its wood-grain, logo, colours and TV-screen lines):
  - `splash.png` (1920 x 1080): the frame the start-up screen settles on, the logo on a
    wood-grain band with the sunset stripes, and "Loading ...".
  - `cover.png` (1280 x 720): the logo on wood-grain, "Free homebrew games, downloaded
    straight from their makers.", five cartridges on a wooden shelf, and "Every game
    belongs to its maker."
  - `marquee.png`: the logo alone on a clear background, trimmed to fit (the first try
    cut off the edge of its outline; it now has room around it).
- **The start-up picture (`project.godot`):** Godot's boot picture is switched on with
  `splash.png`, kept in proportion, on the app's dark background, so the logo shows
  from the moment the window opens until the start-up screen begins.
- **Listing itself in Ports (`self_listing.gd`, `main.gd`):** when Homebrew Shelf runs
  from Batocera's Ports folder (its launcher next to `.data/HomebrewShelf/`), it saves
  its cover and logo as `ports/images/HomebrewShelf-image.png` and
  `HomebrewShelf-marquee.png`, and sends its entry (name, description, developer,
  genre, cover, logo, and the version) to EmulationStation's `/addgames/ports`, the same
  way it adds a game. It records the version it listed itself with, so it does this
  once per version, and again if a picture has gone. If EmulationStation doesn't answer,
  nothing is recorded and it tries again next time. Batocera's own code
  (`HttpServerThread.cpp`, `Gamelist.cpp`) was read to check that an entry already in
  the list is updated, not added twice: it finds the game by its path and replaces its
  details.

**Checked**
- **Unit checks:** pass (231 checks, 21 new): the start-up picture is switched on and
  solid; the cover is 1280 x 720 and the logo has a clear background with nothing cut
  off; the entry is a gamelist EmulationStation can read, with the launcher, name,
  cover, logo, version and credit, no links and no stray names, and a folder name with
  `&` in it is written safely; it only lists itself from a Ports folder with its
  launcher; it lists itself when never listed, after an update, when a picture is
  missing, and when the record is damaged, and not otherwise.
- **`self_list_check.gd` (new):** passes (12 checks) in a made-up Ports folder: not from
  Ports, it saves and sends nothing; when EmulationStation doesn't answer, nothing is
  recorded; the first start sends one entry to `/addgames/ports` and saves both
  pictures; the next start sends nothing; a deleted logo is put back and the entry sent
  again; the stand-in for EmulationStation's service accepted it.
- **`download_check.gd`, `update_check.gd`, `port_check.gd`, `patch_check.gd`,
  `intro_check.gd`:** pass (4, 12, 18, 24 and 8 checks).
- **`live_check.gd`:** the first run had one failure: Chunky Tanks' cartridge (for its
  picture) didn't come through from GitHub that time. Its address answered normally
  straight after, and the second run passed (35 checks).
- **Tour:** 46 screenshots retaken with 0.8.1. On its first start from the made-up Ports
  folder it printed "Ports list: Homebrew Shelf added with its cover and logo", saved
  both pictures in `ports/images/`, and the stand-in received its entry.
- **The package:** the zip matches its `.sha256`; the program has no test scripts and no
  stray names, and carries the three pictures. A recording of the packaged program
  starting shows the start-up picture (the logo on wood-grain, "Loading ...") as soon
  as the window opens, then the start-up screen. On the test machine it shows for about
  a third of a second; on slower machines it stays up for as long as loading takes.

## v0.8.0

**Requested by Yiddifliddi:** the next console from the plan, TIC-80, after 0.7.0
was "in and working" on Yiddifliddi's Batocera.

**Agreed before building:**
- **Start building TIC-80** as 0.8.0 (N64 follows as 0.9.0, after testing on
  Yiddifliddi's Batocera).
- **Both sources:** the makers' own GitHub projects, and the makers' own uploads on
  tic80.com when they state a licence that allows sharing, with a courtesy note to
  those makers in docs/PERMISSIONS.md.
- **Leave out games that need a mouse or keyboard,** so every game plays with a
  controller from the sofa.

**Built**
- **TIC-80 (`catalog.gd`, `curated.gd`):** a new console, `TIC80`, on the third shelf
  beside the Arduboy, installing `.tic` cartridges into `/userdata/roms/tic80` (Batocera
  only lists `.tic` there, and needs no BIOS). A `.tic` file goes by its game's console,
  like a `.hex`, so one listed under any other console is refused. Entries marked
  `"via": "tic80.com"` must be TIC-80 games whose file is a tic80.com cartridge address
  (`https://tic80.com/cart/<fingerprint>/<name>.tic`, which can't change); they need no
  GitHub project and credit the maker's upload on the details screen, in Batocera's game
  list, in Installed games and in a broken download's report. TIC-80 files may be up to
  1 MB.
- **Never `surf.tic` or `console.tic`:** TIC-80 opens its cartridge browser for files
  with those names, so a game that would be saved as one gets " (game)" added.
- **Covers from inside the cartridge (`tic80_cart.gd`, new):** a TIC-80 cartridge is a
  row of blocks; the cover is either a 240 x 136 screen of 4-bit colours drawn with the
  cartridge's palette (TIC-80's Sweetie 16, or DB16 for cartridges older than 0.80, when
  it saved none), or a GIF picture in older cartridges. Homebrew Shelf reads both itself,
  with its own GIF decoder (interlaced pictures too); nothing in the cartridge is run.
  The list shows it (`hub_client.gd` downloads the cartridge once into the cache,
  checked against its fingerprint) and the installer saves it as the game's picture for
  Batocera (`images/<name>-image.png`).
- **TIC-80 saves blocks without their trailing zero bytes:** the first run over the 42
  real cartridges found three covers (Suqut, Grow Quickly, Ultimate Tic-tac-toe) that
  weren't shown, because their screens were shorter than 16,320 bytes. TIC-80 fills a
  short block with zeros when it loads one, so now Homebrew Shelf does too (screen and
  palette), and a test cartridge saved that way was added.
- **CountNumbers' cover:** its cartridge carries MathSplit's cover (byte for byte the
  same; both are by the same maker), so it would have shown the wrong picture. The list
  marks it `"cover": false`, and it shows no picture instead. Only TIC-80 games may have
  that switch, and it must be true or false.
- **The games (`tools/tic80_games.json`, `tools/make_tic80_list.py`, new):** 42 games, 34
  from their makers' GitHub projects (each pinned to a commit) and 8 from their makers'
  own uploads on tic80.com. The tool downloads each cartridge and reads it: its program
  (joining code banks, highest bank first, as TIC-80 does, and unpacking compressed
  code), its language and which buttons, keys and mouse it reads. It refuses a cartridge
  that isn't Lua, reads the mouse or keyboard (unless checked by hand and noted in
  `controller_checked`), never reads the controller, or loads its program from other
  files. It writes the list with sizes and SHA-256 fingerprints, plus `docs/TIC80.md`.
  If any game fails, it writes nothing.
- **Choosing the games:** from the research's 114 candidate cartridges, 72 were left
  out:
  - 26 are written in a language other than Lua (JavaScript 13, Fennel 8, Wren 2, Ruby,
    MoonScript and WebAssembly 1 each). Batocera's TIC-80 is built with Lua only.
  - 25 need a mouse or keyboard, including Nibiruman:2080 (it aims with the mouse) and
    Fairy Ring Pinball (whose cartridge also credits an AI model as its co-author). Four
    others read the keyboard only as an extra, and were checked by hand and kept: Plant
    Push (its own controller mode), Runner (two keys copy the dig button), Shadow Over
    the Twelve Lands (only to type an optional code) and Ultimate Tic-tac-toe: New Rules!
    (the mouse is an alternative).
  - 3 are makers' work copies that load their program from other files, so they can't
    play on their own: 8 Bit Panda, CRUD and Bucket Defender.
  - Another company's game or name: Wolf-80 (after Wolfenstein 3D), Ticoban (a play on
    Sokoban), Hex (its own title calls it a remake of another company's game), Topdown
    (its cartridge calls itself a copy of Vampire Survivors), MINIRALLY (a simulation of
    a real toy, Mini Rally).
  - Not finished, or not really a game yet: Dodge-80, Tank Defense and The Sode (tiny
    programs; The Sode calls itself a beta test), Hack the System (TIC-80's blank
    starter cartridge), Maze Game and the course project PIM (learning exercises with
    the starter's placeholder title), Blocky ("need description here") and lilizoey's
    2020 jam game (no title at all).
  - Unclear who made it: FrogHopper and Dragon Fury (credited inside to other makers
    than the project's, so whose art and licence they are is unknown; Dragon Fury also
    describes itself by other companies' games), Newton's Cannon (credited to someone
    other than the project's owner), Axayacalt's Tomb (the cartridge calls itself a port
    of another game) and Zigoto Quest (the cartridge is a different game from the one
    its page describes).
- **Descriptions** come from the makers' own words, and don't name other companies'
  games. Zorp Goes to Earth is in Portuguese, as its maker made it.
- **Forms:** Add a game offers TIC-80 (from GitHub or tic80.com, written in Lua, played
  with a controller); Remove my game covers games from tic80.com.
- **docs/PERMISSIONS.md:** a courtesy note for the makers whose games come from their
  tic80.com uploads, and their games in the record.
- **Tour:** visits the TIC-80 shelf, opens Comets (from tic80.com, with a cover) and
  installs it. With two cartridges on the third shelf, Down from Ports now lands on the
  TIC-80 (the nearest), so the tour presses Left to reach the Arduboy first.
- Version 0.8.0 everywhere; README (consoles, TIC-80 games, folders, requests, privacy,
  troubleshooting, developers, credits, Changes) and this log.

**Checked**
- **0.7.0 on Batocera:** Yiddifliddi installed 0.7.0 and reported it "in and working".
- **The v0.7.0 Release:** published by GitHub at 22:04:42 UTC (run 47929957030), about
  30 seconds after the push. Its zip matches its `.sha256`, has no test scripts in the
  program, and starts; GitHub's answer for the newest release reads as 0.7.0, which
  Updates sees as newer than 0.6.1.
- **Unit checks:** pass (210 checks, 30 new). Every one of the 42 TIC-80 games in the
  list passes the catalogue rules, and all nine test cartridges' covers match Pillow's
  reading pixel for pixel.
- **Every real cover:** all 42 cartridges were read with the app's own code: 25 have a
  cover (14 screens, 11 GIF pictures), every one 240 x 136, matching what the list tool
  found in each cartridge, and each was looked at.
- **`check_github_list.py`:** all 242 GitHub-list downloads (tic80.com included) were
  fetched and match their fingerprints (0 failed).
- **`download_check.gd`, `update_check.gd`:** pass (4 and 12 checks).
- **`port_check.gd`:** passes (18 checks).
- **`patch_check.gd`:** passes (24 checks).
- **`intro_check.gd`:** passes (8 checks).
- **`live_check.gd`:** passes against the real Homebrew Hub, GitHub and tic80.com (35
  checks, 8 new): Comets installs from tic80.com into `tic80` with its cover, Chunky
  Tanks' cover shows from its maker's project, and Downhill (no cover) shows no picture.
- **Batocera's game list:** the stand-in for Batocera received Comets with its cover
  (`/userdata/roms/tic80/images/Comets-image.png`) and a description ending "From its
  maker's own upload on tic80.com (tic80.com/play?cart=165)".
- **Tour:** 46 screenshots retaken with 0.8.0. The Arduboy installs Ardu Buggy; the
  TIC-80 installs Comets, and Installed games lists it under TIC-80.

## v0.7.0

**Requested by Yiddifliddi:** more consoles, with "as many resources as we can" so the
new ones are worth it. N64, Arduboy and TIC-80 were researched (sources, licences,
Batocera support), and the shelf needed room for them.

**Agreed before building:**
- **A shelf wall that scrolls** (chosen from the mock-ups), so more shelves fit.
- **Arduboy first** (0.7.0), then TIC-80 (0.8.0), then N64 (0.9.0, after testing a few
  games on Yiddifliddi's Batocera).
- **Arduboy games may come from Erwin Ried's Arduboy Collection** when the author
  doesn't publish the file, the way Game Boy games come from Homebrew Hub.
- **Permission messages written** for Yiddifliddi to send (docs/PERMISSIONS.md).

**Built**
- **The shelf wall (`main.gd`):** the shelves sit on a wall that scrolls (0.25 s) to
  keep the chosen cartridge's shelf in view, with **More shelves below** / **above** on
  the top line. The shelves come from `Catalog.SHELVES`; Fan patches and Installed games
  stay at the end of the first two. Up and down go to the nearest cartridge on the next
  shelf, measured by position.
- **Arduboy (`catalog.gd`, `curated.gd`):** a new console, `ARDUBOY`, installing `.hex`
  files into `/userdata/roms/arduboy`. A `.hex` only goes to the Arduboy folder. Entries
  marked `"via": "arduboy-collection"` must be Arduboy games on `eried/ArduboyCollection`;
  they credit the collection on the details screen, in Batocera's game list and in a
  broken download's report. Arduboy files may be up to 1 MB.
- **Installed games (`installer.gd`, `main.gd`):** a game from the collection is
  recorded as `"source": "arduboy-collection"`, so it says "from the Arduboy
  Collection" (the first tour showed "from the GitHub list" for it).
- **The games (`tools/arduboy_games.json`, `tools/make_arduboy_list.py`):** 190 games,
  113 from their authors' GitHub projects and 77 from the collection, each pinned to a
  commit. The tool downloads each file, checks it is a real Arduboy program (Intel HEX
  checksums, an end record, nothing past 0x7400 where the bootloader starts), refuses
  `.arduboy` packages made for the FX chip, checks each picture address answers with an
  image, and writes the list with sizes and SHA-256 fingerprints, plus
  `docs/ARDUBOY.md`. If any game fails, it writes nothing.
- **Choosing the games:** from the research's 198 usable games, these were left out:
  - Bananarama (it needs the FX chip) and Arena (online play);
  - Rysk: its maker doesn't list it among their games, so it may be unfinished;
  - Jezzball, PiCross, Pocket Fighter and Games'n Goblins: their names are, or play on,
    other companies' game names;
  - Cripple Mr Onion!: a card game from another author's novels.
- **Descriptions:** 89 were rewritten from the makers' own pages and READMEs where the
  original was only download links, build notes, credits or cut off, or named other
  companies' games or systems. Where a maker gives nothing, it says "An Arduboy game by
  <maker>." rather than guess. Gosencho is listed under obono's own title, "I want 5
  quadrillion yen!". 25 games' links now go to the author's project instead of the
  collection's copy.
- **Forms:** Add a game offers Arduboy (and says FX games can't be added); Remove my
  game covers games from the collection.
- **docs/PERMISSIONS.md:** messages for Erwin Ried and TEAM a.r.g. (their pixel art can
  have a different licence), a message for makers whose games state no licence, and the
  makers to ask: 64 Arduboy, 44 N64 and 20 TIC-80 games.
- **Tour:** visits the Arduboy shelf (the wall scrolls), opens a collection game with a
  picture and installs it, then goes back up to Ports. Only the Mega Drive game is
  deleted by hand for the MISSING screenshot.
- Version 0.7.0 everywhere; README (consoles, wall, Arduboy games, folders, requests,
  privacy, troubleshooting, credits, Changes) and this log.

**Checked**
- **Unit checks:** pass (180 checks, 15 new). Every one of the 190 Arduboy games in the
  list passes the catalogue rules.
- **`check_github_list.py`:** all 200 GitHub-list downloads were fetched and match their
  fingerprints (0 failed).
- **`download_check.gd`, `update_check.gd`:** pass (4 and 12 checks).
- **`port_check.gd`:** passes (18 checks).
- **`patch_check.gd`:** passes (24 checks).
- **`intro_check.gd`:** passes (8 checks).
- **`live_check.gd`:** passes against the real Homebrew Hub and GitHub (27 checks).
- **Batocera's game list:** the stand-in for Batocera received the Arduboy game's entry,
  and its description starts "From Erwin Ried's Arduboy Collection
  (github.com/eried/ArduboyCollection)".
- **Tour:** 42 screenshots retaken with 0.7.0. The wall scrolls down to the Arduboy
  shelf; Ardu Buggy installs into `arduboy`, and Installed games says "from the Arduboy
  Collection".
- **Package:** the 0.7.0 zip matches its fingerprint, has no test scripts in the
  program, and starts and runs.

## v0.6.1

**Requested by Yiddifliddi:** the Releases page was still empty ("There aren't any
releases here") after 0.6.0 was pushed. Releases need to be updated every time.

**Why it was empty:** the Release workflow hadn't run yet when Yiddifliddi looked. The
development session isn't allowed to start a workflow by hand or to create a Release
itself (GitHub answered 403 to both), so it seemed only a click on **Run workflow**, or a
timer GitHub runs by itself, could publish it. That turned out to be wrong: the push of
0.6.0 did start the workflow, just late. GitHub's records show run 47902949341, event
`push`, created at 19:45 UTC, 12 minutes after the 0.6.0 commit (19:33 UTC). It published
v0.6.0 at 19:45 UTC.

**Agreed before building:** both. Yiddifliddi would click **Run workflow** once to
publish v0.6.0, and a once-a-day run is added so later versions publish without a click.
Adding it is a code change, so it is version 0.6.1, pushed only after v0.6.0 was on the
Releases page (so v0.6.0 got its own Release). The late push run published v0.6.0 first,
so the click wasn't needed. The daily run stays as a backup in case a push ever doesn't
start the workflow.

**Built**
- **`.github/workflows/release.yml`:** also runs once a day (03:23 UTC). It already
  skipped a version that has a Release, so on days with nothing new it stops after a few
  seconds and changes nothing.
- **`game/tests/tour.gd`:** the made-up newer release for the Updates screenshots is now
  one newer than `Settings.VERSION`. It was fixed at "0.6.1", so at 0.6.1 the tour showed
  "This is the newest version" where the update should be.
- Version 0.6.1 everywhere; README (Changes, developer notes on the daily run and
  GitHub's 60-day pause) and this log.

**Checked**
- **v0.6.0 on GitHub:** the Release workflow run started by the 0.6.0 push finished
  successfully and published Release v0.6.0. Its zip and `.sha256` were downloaded from
  GitHub:
  - the fingerprint matches;
  - it has the launcher and the program, and no settings;
  - there are no test scripts in the program;
  - the published program starts and runs.
  - GitHub's real answer for the newest release is read correctly: v0.6.0 with both
    files. 0.6.0 sees itself as up to date, and 0.6.1 counts as newer.
- **Unit checks:** pass.
- **`download_check.gd`, `update_check.gd`:** pass (4 and 12 checks).
- **`port_check.gd`:** passes (18 checks).
- **`patch_check.gd`:** passes (24 checks).
- **`intro_check.gd`:** passes.
- **`live_check.gd`:** passes against the real Homebrew Hub and GitHub (27 checks).
- **Tour:** 38 screenshots retaken with 0.6.1. Updates shows v0.6.2 ready, and the
  loading screen runs on the TV while it downloads (the floppy drive sound is started
  with it, as for a game; a screenshot can't show sound).
- **v0.6.1 on GitHub:** the 0.6.1 push started the workflow within seconds (run
  47905881744, event `push`), and it published v0.6.1 at 19:58 UTC. Its files were
  checked the same way as v0.6.0's, and GitHub's answer now gives v0.6.1 as the newest,
  newer than 0.6.0.

## v0.6.0

**Requested by Yiddifliddi:**
- Rush of Power gave `?LOAD ERROR` on their Batocera, with no message they could see.
- Homebrew Shelf should update itself from GitHub.
- GitHub should have a package to download that is updated every time.

**What was wrong with Rush of Power:**
- **Their case:** a copy installed by hand (`RushOfPower.sh`, from before Homebrew Shelf
  could install Ports) was still in the Ports folder, so the install was refused at once.
  The TV still ran `SEARCHING`, `FOUND`, `?LOAD ERROR`. The reason was shown, but in
  small red text low on the right, under the long description, with the Install button
  half behind the footer, so it was easy to miss.
- **A separate, real problem:** Godot's `HTTPRequest.timeout` limits the whole request,
  and it was 120 seconds. Rush of Power's 30 MB package, at 200 KB a second, was cut
  off at 120 s with a timeout, so on any connection below about 2 Mbit/s a big Port
  could never install.

**Agreed before building:**
- **Downloads:** no overall limit; give up only after 30 seconds with no data.
- **Checks first:** run the install checks before the loading screen starts, and explain
  how to let Homebrew Shelf take over a hand-installed Port.
- **Layout:** move the messages and the download bar under the TV, in bigger letters.
- **Self-update:**
  - all in one release, 0.6.0;
  - it looks at start, at most once a day;
  - it asks first, then offers Restart.
- **Releases:** published automatically for every version. The empty Packages box is
  hidden, since GitHub Packages is for programming packages and has no download button
  for a zip.

**Built**

- **`scripts/hub_client.gd`:** `download()` has no overall timeout (`timeout = 0`).
  - **Stall check:** its progress watcher remembers when the byte count last grew. After
    `stall_seconds` (30) with nothing new, it cancels the request and finishes it as a
    timeout. `cancel_request()` doesn't emit `request_completed` by itself, so the
    watcher emits it.
  - **The message:** "The download from GitHub stopped (no data for 30 seconds) ...",
    with `report` false, because it isn't a broken link.
  - **Finished downloads** report 100% before returning.
- **`scripts/installer.gd`:** `precheck(entry)` holds the checks that were at the top
  of `install()` and `_install_port()`: a game file, an emulator, the folder, free
  space, and a Port launcher already there that Homebrew Shelf didn't install.
  `install()` calls it first.
- **`scripts/main.gd`:**
  - **Install:** `_install_or_remove()` calls `precheck()` before starting the loading
    screen or the drive sound, so a refusal leaves the game's picture on the TV.
  - **`_tv_page()`:** builds the TV, with the bar and messages under it (28 px), and the
    information column. The game page and the new Updates page both use it.
  - **Shorter TV:** the game page's TV is 860 x 620 (was 660) to make room.
  - **Messages fit:** `_process()` refits the message when it changes, stepping down to
    26, 24, 22 or 20 px only if it would otherwise run under the footer.
- **`scripts/updater.gd` (new):**
  - **`check(force)`:** asks `api.github.com/repos/yiddifliddo/homebrew-shelf/releases/latest`
    at most once a day, remembering the answer in `cache/update.json` and the time in
    `settings.cfg` (`[update] checked`). A 404 (no releases yet) counts as up to date.
  - **`parse_release()`:** needs both `HomebrewShelf-v<version>-batocera.zip` and its
    `.sha256`.
  - **`clean_notes()`:** turns the release notes into plain text. Wrapped lines are
    joined, links become text, it stops at `---`, and it keeps whole points up to 360
    letters, then adds "(more on the Releases page)".
  - **`apply()`:** downloads the `.sha256` (at most 4 KB) and the zip (exactly its
    listed size), and checks the fingerprint.
  - **`install_zip()`:** accepts only `HomebrewShelf.sh` and `.data/HomebrewShelf/`
    files outside `userdata/`, with no unsafe names. It writes every file as `<name>.new`,
    and only when all are written renames each over the old one. Renaming replaces even
    the running program safely on Linux.
  - **`app_dir()`:** the running program's folder when it is
    `.../.data/HomebrewShelf`. In the editor it is empty, so the editor never updates
    itself.
- **Updates page:** **Y** on the shelf opens it, showing your version, the new one,
  what's new, and Update now / Check now / Check again / Restart. When an update is
  ready, the shelf's top line turns orange and the hint says **Update ready!**.
- **`batocera/HomebrewShelf.sh`:** runs the app in a loop with `HBS_CAN_RESTART=1`.
  Exit code 42 (Restart) starts it again; anything else returns to Batocera.
- **`settings.gd`:**
  - **New:** `arg()`, `update_url()` (`--update-url=`), `update_checked()` and
    `set_update_checked()`.
  - **`configure_internet(req, url)`:** never proxies `127.0.0.1` or `localhost`, which
    only the tests use.
- **`.github/workflows/release.yml` (new):**
  - **When:** on a push to `main` that changes `VERSION`, or by hand.
  - **Build:** fetches Godot (`tools/fetch_godot.py`) and runs `tools/build_linux.sh`,
    which runs the unit checks.
  - **Package check:** the `.sha256` matches; the launcher and program are there, with no
    `userdata/` and no `res://tests/` in the program.
  - **Publish:** `v<version>`, with notes from `tools/release_notes.py`. A version that
    already has a release is skipped.
- **`tools/release_notes.py` (new):** prints the README's Changes for a version, then how
  to update or install.
- **`tools/test_server.py` (new):** a local web server with `/slow/` and `/stall/`
  addresses, for the new checks and the tour.

**Checked**

- **`unit_checks.gd`:** 162 checks pass, including the new ones:
  - version numbers, GitHub's answer, the notes, and the `.sha256` file;
  - which packages are refused;
  - swapping in a new version while the old program (a copy of `/bin/sleep`) is
    running;
  - settings and other games left alone, and nothing changed by a bad package.
- **`download_check.gd`:**
  - A 400 KB download at 64 KB/s finishes.
  - A download that stops after 8 KB gives up after the (shortened) 3 s, says so, offers
    no report and leaves nothing behind.
  - With `--long`, a download taking 150 s, past the old 120-s limit, finishes.
- **`update_check.gd`:** 12 checks pass against made-up releases:
  - no release yet, the same version, and once a day;
  - a newer one found, a wrong fingerprint refused;
  - the update put in place, with settings kept and progress shown;
  - the real launcher starting the app again after code 42, and returning after a
    normal quit.
- **`port_check.gd`:** with a local copy of Rush of Power's package, the new check
  passes: a hand-installed launcher is refused before anything downloads, with the new
  message.
- **`live_check.gd`:** passes against the real Homebrew Hub and GitHub, after one test
  fix. Its "installed file is the checked copy" check took the first game on the list
  from `raw.githubusercontent.com`, which is now Rush of Power. A Port installs a
  launcher and a folder, not one file, so it now picks ROM games only. Ports have
  `port_check.gd`.
- **`intro_check.gd`** and **`patch_check.gd`:** pass.
- **Layout:**
  - **Hand-installed Rush of Power at 1920 x 1080:** the message ends above the footer
    at 28 px, and Install and Back are fully on screen.
  - **Longest notes on the Updates page:** they still leave the buttons clear.
- **Tour:** 38 screenshots retaken with 0.6.0. New: the hand-installed Port message,
  Updates (up to date, ready, downloading, done) and the shelf's update note.

## v0.5.1

**Requested by Yiddifliddi:** after the Rush of Power repository was renamed to
`rush-of-power`, its old branch deleted and the repository made public, a real install
from GitHub passed 16 of 17 checks. The one failure was the test, not the app, and
Yiddifliddi agreed to change the test.

**Why it failed:** `port_check.gd` fakes "no internet" with an address nothing listens on
(`http://127.0.0.1:9/`). With `HTTPS_PROXY` set, the app sends the request to the proxy,
which answers with its own error (405). That looks like a broken site, so the report was
offered. Without a proxy the connection simply fails, and no report is offered, as
intended. On Batocera there is normally no proxy.

**Changed**

- **`tests/port_check.gd`:** the "no internet" check is skipped, and says so, when
  `HTTPS_PROXY` or `https_proxy` is set. No app code changed.
- **Versions:** 0.5.1 in every header, `project.godot`, `settings.gd`, `VERSION` and the
  Broken download form's example.

**Checked**

- **`port_check.gd`:** behind the proxy, installing the real package from GitHub: 16
  checks pass and the offline check says it was skipped. Without a proxy, with a local
  copy of the package: all 17 pass.
- **`tools/check_github_list.py`:** 10 of 10 pass, including Rush of Power
  (29,839,594 bytes, matching the list) from `github.com/yiddifliddo/rush-of-power`,
  which is public with only its `main` branch.
- **`unit_checks.gd`:** 137 checks pass (run by the build).
- **Tour:** 32 screenshots retaken with 0.5.1.

## v0.5.0

**Requested by Yiddifliddi:** a download progress bar, an old-school home computer
loading screen in the game's picture box, a floppy disk loading sound, tracking where
each install went with simple removal, and a way for players to report broken links.

**Agreed before building:**
- the loading screen on the TV, lasting at least 1.5 seconds;
- the floppy sound, with a preview clip approved first (approved), on at first;
- Installed games showing locations, sizes and MISSING;
- broken links: an issue form, a QR code in the app, and a weekly check;
- the style of an 80s home computer only: no names, logos or start-up text from any
  real computer.

**Built**

- **`scripts/loading_screen.gd` (new):** a Control laid over the TV picture.
  - **States:** search (0.45 s of calm two-colour bands), load (random 3-18 px stripes
    of 16 colours, changing every 45 ms), done (`READY.`), error (`?LOAD ERROR`) and
    report (the QR code on white).
  - **Pace:** `shown` moves towards `min(real, pace)`, where `pace` reaches 1 at
    `MIN_TIME` (1.5 s) and `real` is the download's fraction, or 0.9 when the size is
    unknown. `finish()` waits for the screen to reach 100%, shows `READY.` for 0.4 s,
    then returns.
  - **Text:** about 24 letters a line at a whole-number scale, so it stays sharp on the
    small TV and the big one. The text image is only remade when the words change.
  - **Fixed during the preview:** the QR caption was made as a texture inside `_draw`
    and freed before the frame was drawn, so it showed as a blank box. It is now kept on
    the screen, like the loading text.
- **`scripts/pixel_font.gd` (new):** a 5 x 7 dot font drawn for Homebrew Shelf (A-Z,
  0-9 and 25 signs) in 6 x 8 cells, accents folded (É to E), unknown signs as `?`,
  word wrap, and reversed lines for the progress bar.
- **`scripts/floppy_sound.gd` (new):** the drive, made in code from a fixed seed, so
  it is the same every time (about 0.1 s at start-up, on a thread).
  - **Start (0.6 s):** a clunk, the motor spinning up, the head stepping back to track 0.
  - **Working (6 s, repeats):** the motor (low-passed noise, a 100 Hz hum and its
    harmonics, swelling five times a second as the disk turns) and head moves of 1-2,
    4-12 or 18-36 tracks. The end joins the start: the noise is cross-faded, and the hum
    and the turn finish whole cycles.
  - **Stop (0.55 s):** the motor running down in pitch, and a softer clunk. Also a
    short click for the sound toggle.
  - **Volume:** one gain for every part, so the loudest moment is 70% of full scale.
- **`scripts/qr.gd` (new):** QR codes (ISO/IEC 18004): byte mode, levels L/M/Q/H,
  versions 1-40, Reed-Solomon over GF(256), block interleaving, format and version
  bits, and the mask with the lowest penalty (all four rules).
- **`scripts/hub_client.gd`, `scripts/installer.gd`:** downloads return `report`. It
  is true when the download itself looks broken: an error code of 400 or more, a
  download over its size limit, an empty download, a fingerprint mismatch, or a Port
  package that can't be opened or is unsafe. It is false for no connection, a time-out
  or a file that can't be written. `transfer(done, total)` reports the bytes for the
  loading screen.
- **`scripts/installer.gd`:** `locations(record)` lists each install's files with size
  (-1 when gone) and whether removing the game removes them; a Port's game folder and
  artwork are each counted as one. `is_missing(slug)` and `size_text(bytes)`.
- **`scripts/catalog.gd`:** `report_url()`: the Broken download form, filled in with
  the title (up to 60 letters), the game and its id, the console and source, the error
  (up to 140 letters) and the version. A typical report is a version 12 QR code (the
  one in the preview was read back from the recorded TV picture); the longest allowed
  is about version 17.
- **`scripts/settings.gd`:** `sound_on()` / `set_sound_on()` (`[sound] on` in
  `settings.cfg`, on by default; `--mute` for one run), and `share_path()`.
- **`scripts/main.gd`:** the loading screen on both TVs, the drive sound while
  installing, the QR code 1 s after a broken download, X on the shelf for the sound
  (with a click), and the new Installed games screen (list with console or MISSING
  tags, a panel with the files, sizes, dates, source and network path, and a message
  saying how much was freed).
- **`.github/ISSUE_TEMPLATE/broken-download.yml` (new):** the form, labelled
  **broken link**, with boxes `game`, `console`, `error` and `version` (filled in from
  the QR address), and two optional questions.
- **`.github/workflows/check-downloads.yml` (new):** every Monday at 05:17 UTC (and by
  hand): runs `tools/check_github_list.py`; on failure it comments on the open
  "Weekly check: broken downloads" issue, or opens one labelled **broken link**.
- **`tools/check_github_list.py`:** fixed: every download was capped at 16 MB, so Rush
  of Power (29.8 MB) could never pass. Each file is now allowed the size on the list.
- **The "broken link" label** was added to the repository.

**Test files**

- **`tools/make_qr_fixtures.py` (new):** makes `tests/fixtures/qr_expected.json`: 53
  codes from python-qrcode (an independent library) for five texts (short, accented,
  a report address, 300 letters and 1,000 letters), across all levels and masks,
  versions 1 to 36. It also draws a report address and reads it back with OpenCV.

**Checked**

- **QR codes:** the app's codes matched python-qrcode module for module in 320 of 320
  forced-mask tests while building, and 53 of 53 in `unit_checks.gd`. A code recorded
  from the TV in the preview video scans back to the full report address.
- **`unit_checks.gd`:** 137 checks, all passing.
- **`port_check.gd`:** 17 checks, all passing, including the new report checks (a
  wrong fingerprint and a "not found" download offer a report; no connection doesn't).
- **`patch_check.gd`** and **`intro_check.gd`:** passing.
- **`tools/check_github_list.py`:** 9 of 10 pass. Rush of Power is "not found" until
  its repository is renamed to `rush-of-power` and made public. Its package passes
  when served locally.
- **Tour:** 32 screenshots, now including the sound toggle, the loading screen
  searching and loading, a broken download's QR code, and Installed games with a
  missing game removed.
- **Package:** `HomebrewShelf-v0.5.0-batocera.zip`, with all 15 scripts and no tests
  or test files. The exported app starts and runs. In the test machine there is no
  sound card, so Godot uses its silent driver; nothing else is reported.


**Requested by Yiddifliddi:** fan patches for games people already own, if Batocera
allows it and handles it well, with no music patches. Patches come from the user's own
patches folder; nothing is downloaded.

**Why it fits Batocera:** RetroArch names saves after the game's file, so a patched
copy with its own name gets its own saves, and the original is left as it was.
Batocera's share is `/userdata`, so `/userdata/patches` is `\\BATOCERA\share\patches`
over the network.

**Built**

- **`scripts/patcher.gd` (new):** reading, checking and applying patches, with no
  patching program run.
  - **BPS:** all four actions (SourceRead, TargetRead, SourceCopy, TargetCopy), relative
    offsets in both directions, and copies that overlap themselves.
  - **UPS:** XOR blocks with relative skips; the result can be longer or shorter.
  - **Checked:** the patch's own CRC32 first, then the game's size and CRC32, then the
    result's size and CRC32. Every read is bounds-checked, so a broken or hostile patch
    stops with a message instead of reading past the end.
  - **Not used:** IPS (no checksums, so it can't be checked), other formats, and MSU-1
    music patches (by name, or with `.msu` / `.pcm` files beside them).
  - **Finding your game:** searches the Game Boy, Game Boy Color, Game Boy Advance, NES,
    Super Nintendo, Mega Drive and Master System folders by size first, then CRC32.
    Zips are matched from their central directory (size and CRC32) without unpacking
    them. Super Nintendo games with a 512-byte copier header are matched without it.
  - **Making the copy:** re-reads the patch and refuses it if it changed since the scan;
    refuses to overwrite any file; writes `<name>.part`, checks its CRC32, then renames
    it. The name is `<your game> [<patch>]`, without the game's name twice, and `.smc`
    becomes `.sfc` once the header is gone.
  - **Limits:** 64 MB for a game and for a patch.
- **`scripts/installer.gd`:** `install_patch()` makes the copy on a thread, adds it to
  Batocera's game list (developer "Fan patch", description with the disclaimer) and
  records it, so the usual uninstall removes it. `patch_count()` counts them, and
  `count_for()` leaves them out of a console's installed games.
- **`scripts/main.gd`:** the Fan patches cartridge (plum, end of the top shelf) and
  screen: the patch list with READY / MADE / NO GAME / DAMAGED / NOT SUPPORTED, a preview
  of what each patch will do, A to make or (twice) remove, Y to look again, and an
  explanation when the folder is empty. The folder and its `README.txt` are made the
  first time it opens. The scan runs on a thread.
- **`scripts/settings.gd`:** `patches_dir()` (`--patches=`, else `/userdata/patches` on
  Batocera, else a folder in the app's data).
- **`scripts/ui_theme.gd`:** the plum cartridge colours.

**Test files**

- **`tools/make_patch_fixtures.py` (new):** makes `tests/fixtures/patches/`. Every
  "game" is made-up random bytes named "Example ..."; no real game is used.
  - **Example Quest - Translation.bps** is made by python-bps, an independent BPS tool,
    and checked by applying it with python-bps.
  - **Example Quest - Bug Fixes.bps** is hand-made to use all four BPS actions,
    including an overlapping copy, and is also checked with python-bps.
  - **Example Racer - Improved.ups** patches a game inside a zip.
  - **Example Puzzle - Hack.bps** patches a game with a copier header.
  - **Also:** a patch for a game that isn't there, an MSU-1 patch, a damaged patch, an
    IPS patch, a text file, and a patch with correct fingerprints whose actions reach
    past the end of the game.

**Checked**

- **`unit_checks.gd`:** 111 checks, all passing.
- **`patch_check.gd` (new):** end to end with the installer and a stand-in for
  EmulationStation. Four copies made and added; originals unchanged; no copy made
  twice; removal leaves the original; a file already there left alone; a changed patch
  refused. Passing. It sets aside the installed-games record while it runs, so earlier
  runs can't affect it.
- **`intro_check.gd`:** 8 checks, all passing.
- **Tour:** 28 screenshots, now including the Fan patches cartridge, the patch list, a
  patch ready to make, a copy made, an MSU-1 patch and a patch whose game is missing.

## v0.3.1

**Requested by Yiddifliddi:**
- a visible disclaimer that Homebrew Shelf doesn't host games, and that games belong
  to their creators / developers;
- an animated start-up screen that waits for A on the first launch only;
- request forms, with every submission checked before it is allowed;
- one saved test entry swapped for another, and the old screenshots (which showed a
  test folder's path) removed from the history;
- Rush of Power's repository renamed to `rush-of-power`.

**Built**

- **`scripts/intro.gd` (new):** the start-up screen, built in code like the rest of
  the app:
  - a white line opens across the black screen, then into the picture (an old TV
    switching on);
  - the logo drops onto a wood-grain panel with a bounce, and the four sunset stripes
    slide in under it;
  - the version and the disclaimer fade in;
  - first launch: an "A Continue" prompt pulses, and only A carries on. Otherwise it
    moves on after about 2.5 seconds, and any button skips it;
  - while it shows, it takes every button except Start, Select and Hotkey, so Batocera's
    quit combination still works and the shelf behind it never moves.
- **`scripts/settings.gd`:** `notice_seen()` and `set_notice_seen()`, kept in
  `settings.cfg` in the app's data folder; `--first-launch` shows the first-launch
  version for tests.
- **`scripts/catalog.gd`:** `owner_text()`, `disclaimer()` and `list_disclaimer()`. A
  game with no developer named "belongs to its creator / developer". Batocera's
  description now ends with the disclaimer.
- **`scripts/main.gd`:** the start-up screen; the brighter shelf disclaimer; the
  disclaimer on the details screen; descriptions cut at a word at about 420 characters,
  so the details always fit.
- **`.github/ISSUE_TEMPLATE/`:** `add-a-game.yml`, `remove-my-game.yml`, and
  `config.yml`, which turns blank issues off and links Homebrew Hub's three databases.
  The labels **needs review** and **removal request** were created on the repository.
- **`data/github_games.json`:** Rush of Power's addresses use `yiddifliddo/rush-of-power`.
  The pinned commit and fingerprint are unchanged.

**Repository history**

- **Kept:** the 0.1.0, 0.1.1, 0.2.0 and 0.3.0 commits.
- **Removed:** the screenshots from 0.1.0 to 0.2.0, which showed the path of the folder
  the test tour ran in. The 0.3.0 screenshots were taken with `/userdata/roms` and were
  kept.
- **Swapped:** in every commit, the GBHack entry in
  `tests/fixtures/search_gbc_p1.json` was replaced with Potion Panic (another real Game
  Boy Color entry from Homebrew Hub).
- **Pushed:** the result was force-pushed to `main` (it was private, with no other
  branches or pull requests).

**Checked**

- **`unit_checks.gd`:** 86 checks, all passing.
- **`intro_check.gd`:** 8 checks with the real app, all passing.
- **Tour:** 21 screenshots, starting with the TV switching on and the first-launch
  disclaimer.

**Known before release**

- **Rush of Power's repository** still has to be renamed to `rush-of-power` and made
  public. Until then, its download and picture answer "not found".

## v0.3.0

**Requested by Yiddifliddi:** a Ports download with Rush of Power on it, and a BIOS
status "if it's doable" (nice to have, not essential).

**Research behind it**

- **Batocera's Ports layout:** the wiki recommends `/userdata/roms/ports/<Name>.sh`,
  with the game in the hidden folder `.data/<Name>/`, artwork in `images/` and manuals
  in `manuals/`. EmulationStation's local service registers Ports like any other
  console (`/addgames/ports`), with `image`, `marquee`, `thumbnail` and `manual` tags.
- **Batocera's BIOS check:** `batocera-systems` (`/usr/bin/batocera-systems`) is what
  **Missing BIOS** runs. It prints `> <system>`, then `MISSING <md5> <file>` or
  `UNTESTED <md5> <file>` lines, or "No missing bios". Of the shelf's consoles, only
  the Game Boy Advance has a BIOS (`bios/gba_bios.bin`), and its emulator, mGBA, runs
  without it. Game Boy, Game Boy Color, NES, Super Nintendo, Mega Drive, Master System
  and Ports have no BIOS entries.
- **Rush of Power's package:** `releases/RushOfPower-v0.3.4-batocera.zip` in its own
  repository, at commit `1836995`: 29,839,594 bytes, 15 files, 77,528,964 bytes
  unpacked, already laid out as `RushOfPower.sh` plus `.data/RushOfPower/`, with its
  artwork and manual. Its licence allows sharing the unmodified package free of charge.

**Built**

- **`scripts/curated.gd`:** Port entries. A `port` block names the launcher
  (`<name>.sh`), the folder, and the unpacked size. Ports may be up to 512 MB to
  download and 2 GB unpacked. Names must be plain letters, digits, `.`, `_` and `-`,
  and must not start with `.` or `-`.
- **`scripts/catalog.gd`:** the `PORTS` console (`/userdata/roms/ports`, `.sh`),
  `is_port()`, and game list entries with a marquee, thumbnail and manual.
- **`scripts/installer.gd`:**
  - `_install_port()`: checks the free space (download, plus unpacked size, plus 64 MB),
    leaves alone a launcher it didn't install, then downloads to a temporary file,
    checks the size and SHA-256, unpacks, and registers the Port;
  - `port_plan()`: before anything is written, every file in the zip must be the
    launcher, under `.data/<folder>/`, or `images/<folder>-*` / `manuals/<folder>-*`.
    Absolute paths, `..`, `.`, empty parts, backslashes and colons are refused, and so
    is a zip without the launcher;
  - `extract_port()`: makes `.sh` and `.x86_64` files runnable (`0755`), and removes
    what it wrote if anything fails;
  - uninstall: removes exactly the recorded files, then any folders left empty, so the
    game's own saves and settings stay.
- **`scripts/bios.gd` (new):** reads `batocera-systems`' report, and turns it into the
  line each console shows: "No BIOS needed", "BIOS found", "Optional BIOS ... not found
  (games still run)", "BIOS ... is there, but not a version Batocera knows" or "BIOS
  missing".
- **`scripts/settings.gd`:** where the BIOS check is (`--bios-check=`, or
  `batocera-systems` in `/usr/bin` or `/usr/local/bin`).
- **`scripts/main.gd`:**
  - the Ports cartridge on the bottom shelf;
  - the BIOS check runs once, on a background thread, so the shelf never waits for it;
  - the BIOS line on each list's heading and on the details screen;
  - "1 game", not "1 games", on the cartridges.
- **`data/github_games.json`:** Rush of Power, first on the list.

**Checked**

- **`unit_checks.gd`:** 80 checks, all passing.
- **`port_check.gd`:** installed Rush of Power's real package (served locally, since
  its repository is not public yet) into a test Ports folder:
  - 15 files, all inside the Ports folder, launcher and program runnable;
  - artwork in `ports/images`, and registered with EmulationStation's service;
  - no temporary download left behind;
  - uninstalled with a test save kept;
  - a hand-installed launcher left alone;
  - a package with the wrong fingerprint refused.
- **Running it:** the unpacked Rush of Power starts and shows its title screen.
- **Tour:** 19 screenshots, including the Ports cartridge, its list and Rush of
  Power's details. The tour now uses `/userdata/roms`, so the pictures show Batocera's
  real folders.

**Known before release**

- **Rush of Power's repository is private.** Until it is public, its download and
  picture answer "not found" for everyone else, and `tools/check_github_list.py`
  reports it as failed. Nothing else depends on it.

## v0.2.0

**Requested by Yiddifliddi:** homebrew games from GitHub, with automatic downloads, for
the Super Nintendo, Mega Drive and Master System.

**Research behind it**

- **Finding games:** GitHub searches for SNES, Mega Drive and Master System homebrew
  (topics such as `pvsneslib`, `sgdk` and `devkitsms`, and "homebrew game" in
  descriptions) gave 33 projects worth a closer look.
- **Checking each one:**
  - **Licence:** a licence that allows sharing, covering the art and music too.
  - **Originality:** original work. Remakes that reuse another game's name were left
    out (a *Pong* remake, a *Scorched Earth* remake, a *River Raid* clone). So were
    projects with ripped commercial graphics or commercial logos.
  - **Finished:** a finished ROM, not an engine, test build or work in progress.
  - **Download:** each ROM was downloaded, its console header checked (SNES checksum,
    "SEGA" at 0x100, "TMR SEGA" at 0x7FF0), and its SHA-256 recorded.
- **Result:** 9 included and 24 left out. The reasons are in `README.md` (Changes) and
  in the list's notes. *sms-gridrider* looks good but has no ROM to pin yet, so it is
  worth checking again later. Its repository also bundles an emulator with BIOS files,
  so nothing may ever be fetched from its `emulicious/` folder.
- **Hosts:** committed files come from `raw.githubusercontent.com` at a fixed commit.
  Release downloads go from `github.com` to `release-assets.githubusercontent.com`.
  Release files can be replaced, so the SHA-256 check is what makes them safe to fetch.

**Built**

- **`data/github_games.json`:** the 9 games, in Homebrew Hub's entry shape plus
  `repo`, `commit`, and per file `url`, `size`, `sha256` and, for zips, `zip_member`,
  `member_size` and `member_sha256`.
- **`scripts/curated.gd` (new):**
  - loads the list and refuses incomplete entries: no `gh-` name, a host other than
    GitHub, plain http, a broken fingerprint, too big (over 16 MB), the wrong console,
    no game file, an off-site picture, or a zip game without its own fingerprint;
  - serves pages of 10, newest first or A to Z, in Homebrew Hub's page shape.
- **`scripts/catalog.gd`:**
  - the three consoles and their Batocera folders: `snes`, `megadrive` and
    `mastersystem`;
  - `.sfc` and `.smc` go to SNES, `.md`, `.gen` and `.smd` to Mega Drive, `.sms` to
    Master System, and `.bin` by the entry's console;
  - pinned file addresses, full screenshot addresses, the source credit, and console
    names for ROM folders.
- **`scripts/hub_client.gd`:**
  - GitHub consoles are answered from the list;
  - downloads can have a size limit;
  - error messages name the site, Homebrew Hub or GitHub.
- **`scripts/installer.gd`:**
  - GitHub files go to a temporary file and are checked for size and SHA-256;
  - a zipped game is taken out (`ZIPReader`) and checked against its own fingerprint;
  - only then does anything reach the ROM folder, and the temporary file is always
    deleted.
- **`scripts/main.gd`:**
  - two shelves, with smaller cartridges;
  - explicit D-pad neighbours. Godot's own choice went from Game Boy Color *down* to
    Game Boy, because the raised cartridge confused it;
  - the source line on the details screen;
  - console names in the installed list.
- **`tools/check_github_list.py` (new):** downloads every file on the list and checks
  sizes, fingerprints, zip contents and screenshots.
- **`export_presets.cfg`:** packs `data/*.json` into the app.

**Tests**

- **`unit_checks.gd`:** 54 checks pass, with a made-up list of 27 entries (17 good,
  10 refused) and a small zip.
- **`check_github_list.py`:** all 9 games download and match.
- **`live_check.gd`:** passes:
  - games per console: Game Boy 689, Game Boy Color 249, Game Boy Advance 242, NES 24,
    Super Nintendo 2, Mega Drive 5, Master System 2;
  - it installed and removed *Annalog* (NES), *Super Sudoku* (SNES, a committed file)
    and *Dragon Blaster* (Master System, out of a zipped release);
  - a download with the wrong fingerprint was refused, and nothing reached the ROM
    folder.
- **`tour.gd`:** 16 screenshots, including the Mega Drive list and an install of
  *KleleAtoms MD* from its GitHub release.

## v0.1.1

**Requested by Yiddifliddi:**

- a retro 1970s games-console look;
- menus driven by the console's controller;
- games only, without the demos, tools and music.

**Built**

- **`scripts/ui_theme.gd`, rewritten:**
  - a palette of espresso, walnut, cream, mustard, orange, rust, brown and avocado;
  - three OFL fonts: Shrikhand, Righteous and Nunito (at weight 700);
  - a wood-grain shader, drawn by the GPU, so it needs no image files;
  - a TV-finish shader with scanlines and darker corners;
  - hard-edged sunset stripes, the stacked-colour logo, chips and controller hints.
- **`scripts/main.gd`:**
  - the console's case: the wood-grain header with its plate, the stripes, and a footer
    with the controller hints and the credit;
  - the shelf as cartridges on a wooden plank, drawn in code, which lift on focus;
  - the wood-grain TV for screenshots.

  The screens' logic is unchanged.
- **Games only:**
  - Homebrew Hub's search accepts `typetag=game` (checked in `hhub/views.py`), so
    `Catalog.search_url` adds it and every page is still 10 games.
  - The shelf counts games.
  - **X** (keyboard F or X) toggles to everything and back.

**Tests**

- **`unit_checks.gd`:** 24 checks pass.
- **`live_check.gd`:** passes against the real Homebrew Hub:
  - games per console: Game Boy 689, Game Boy Color 249, Game Boy Advance 242, NES 24;
  - everything: 925, 453, 254 and 25;
  - a games-only page holds 10 games;
  - it installed and removed *Annalog* (NES).
- **`tour.gd`:** 12 screenshots on live data, driven by controller presses only.

## v0.1.0 (first version)

**Requested by Yiddifliddi:**

- an app that downloads homebrew games for Batocera into the right folders, starting
  with the consoles Homebrew Hub covers;
- a new repository, built in Godot;
- no hosting, only downloads from each game's source;
- draft messages asking for permission.

**Research behind it**

- **Homebrew Hub** (`hh3.gbdev.io`, source: `gbdev/homebrewhub`): about 1,650 entries.
  - **Counts:** Game Boy 925, Game Boy Color 453, Game Boy Advance 254, NES 25.
  - **Licences:** only about 5% of entries state a licence. That is why the app never
    rehosts files and always shows the author and the licence (or "Not stated").
  - **Where the live API differs from its `API.md`:**
    - `/api/all` returns 404;
    - sorting uses `sort=title&order=asc`;
    - pages hold at most 10 entries;
    - files are served from `/static/<basepath>/entries/<slug>/<file>`, not
      `/api/entry/<slug>/<file>`.
  - **What an entry contains:** `description`, `website`, `screenshots`, `basepath`
    and `files`. Files carry `default` and `playable` flags. The author is a string, an
    object or a list.
- **Batocera** (from its source):
  - **Folders:** ROMs go in `/userdata/roms/<system>/`.
  - **Accepted file types** (from the `*.core.yml` and `*.emulator.yml` definitions):
    - gb: gb, zip, 7z;
    - gbc: gbc, zip, 7z;
    - gba: gba, zip, 7z;
    - nes: nes, unf, unif, zip, 7z.

    `.cgb` is not accepted, so such files are saved as `.gbc`.
  - **Adding games:** EmulationStation's local service adds them with
    `POST /addgames/<system>` (a partial `gamelist.xml`) and removes them with
    `/removegames/<system>`, as Batocera's own Steam and Flatpak tools do.

**Built**

- **`scripts/catalog.gd`:** the rules, with no networking:
  - picking the ROM, the target folder and the file name;
  - the author text, licence text and EmulationStation date;
  - the `gamelist.xml` entry, with the credit line in the description.
- **`scripts/hub_client.gd`:** the Homebrew Hub client:
  - searching, with a 24-hour disk cache;
  - downloads with progress, written to `.part` first;
  - cached screenshots;
  - support for an HTTPS proxy and extra certificates (`HBS_CA_FILE`).
- **`scripts/installer.gd`:** installing and uninstalling:
  - a free-space check;
  - the ROM and its screenshot download;
  - registering and unregistering with EmulationStation;
  - recording installs in `installed.json`.
- **`scripts/main.gd`:** the four screens: shelf, list, details and installed games.
  - LB / RB page through the list;
  - Y sorts it;
  - A chooses;
  - B goes back;
  - Hotkey + Start quits.
- **Packaging:** the `batocera/HomebrewShelf.sh` launcher, and `tools/build_linux.sh`,
  which packages the app with a `.sha256` checksum.

**Tests**

- **`unit_checks.gd`:** 23 checks on saved real API answers. They cover:
  - ROM choice (not the manual, not the source);
  - `.cgb` to `.gbc`;
  - zip handling;
  - the three author formats;
  - file names, dates and licences;
  - valid gamelist XML;
  - URLs and sorting.
- **`live_check.gd`:** against the real Homebrew Hub:
  - the counts;
  - an A to Z page, then the same page from the cache;
  - installing *Annalog* (NES): a real iNES ROM, 393,232 bytes, accepted by a stand-in
    EmulationStation service;
  - uninstalling it again.
- **`tour.gd`:** screenshots of every screen, through a real install and removal.

**Not yet:** curated consoles (SNES, Mega Drive, Master System, PC Engine, Amiga,
Dreamcast) arrive from 0.2. BIOS checks, QR links and an app logo come later.
