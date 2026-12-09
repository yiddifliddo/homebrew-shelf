# Homebrew Shelf

**Free homebrew games for Batocera, downloaded straight from their makers.**

> **Disclaimer:** Homebrew Shelf doesn't host anyone else's games. Every game belongs to
> its creator / developer and downloads straight from where they publish it: Homebrew
> Hub, the developer's own GitHub project, Erwin Ried's Arduboy Collection (for some
> Arduboy games), or the maker's own upload on tic80.com (for some TIC-80 games). The
> only game that comes with Homebrew Shelf is BoxedWord, a word game made for it.
> Homebrew Shelf never provides BIOS files or commercial games.

Version 0.11.1 · a Batocera Port (PC, x86_64) · controller-first · MIT licence · created by
Yiddifliddi

Homebrew Shelf lets you browse new games made by today's homebrew developers for classic
consoles, on your TV, with a controller. Pick a game and it is downloaded into the right
Batocera ROM folder and added to Batocera's game list, with its author, description and
screenshot.

It looks like a 1970s wood-grain games console: each console is a cartridge on a wooden
shelf, and each game's screenshot shows on a little wood-grain TV.

- **Consoles in 0.11.1,** on a wall of shelves that scrolls when they don't all fit:
  - **Top shelf:** Game Boy, Game Boy Color, Game Boy Advance and NES, about 1,200 games
    (about 1,650 entries if you count demos, tools and music), from
    [Homebrew Hub](https://hh.gbdev.io), the community archive run by the gbdev
    community.
  - **Second shelf:** Super Nintendo, Mega Drive, Master System and Ports, 10
    hand-checked games from their authors' own GitHub projects (see
    [the list](#the-github-list)).
  - **Third shelf:** Arduboy, the credit-card-sized games console, 190 hand-checked
    games from their authors' GitHub projects or from
    [Erwin Ried's Arduboy Collection](https://github.com/eried/ArduboyCollection), the
    community archive of Arduboy games (see [Arduboy games](#arduboy-games)). Beside it,
    TIC-80, the fantasy console, with 42 hand-checked games from their makers' GitHub
    projects or their makers' own uploads on [tic80.com](https://tic80.com) (see
    [TIC-80 games](#tic-80-games)). At the end, **BoxedWord** (below).
- **BoxedWord, a word game built in:** guess the hidden six-letter word in six tries,
  spelling each guess on an 80s label maker: turn its letter wheel and stamp the
  letters onto label tape. A new daily word every day (the same for everyone, and no
  internet needed), practice words as often as you like, US or UK spelling, hard mode
  and stats. A **Retro game** mode: guess the name of a classic 70s to 90s game, with
  a new one every day. And a **Library** mode: guess the names of the games on your
  own Batocera, with a clue after 4 guesses saying which consoles you have it on. See
  [BoxedWord](#boxedword).
- **Ports:** whole PC games that run natively on Batocera, installed into its Ports
  folder the way Batocera's wiki lays them out. The first is **Rush of Power**, a Cold
  War strategy game.
- **BIOS status:** each console's list shows whether its games need a BIOS and, on
  Batocera, whether yours is there, using Batocera's own BIOS check.
- **Fan patches:** put BPS or UPS patches (fan translations, fixes, improvements) for
  games you already own in Batocera's `patches` folder, and Homebrew Shelf makes a
  separate patched copy. Your original is never changed. See
  [Fan patches](#fan-patches).
- **A loading screen and a floppy drive:** while a game downloads, the TV shows an
  80s home computer loading screen with its progress, and a floppy drive whirs and
  clicks. **X** on the shelf turns the sound off or on.
- **Where every install went:** Installed games shows each game's files, where they
  are and how big, and marks a game whose file has gone as **MISSING**, so removing it
  is one press of A, twice.
- **Updates itself from GitHub:** once a day Homebrew Shelf looks on its
  [Releases page](https://github.com/yiddifliddo/homebrew-shelf/releases) for a newer
  version. When there is one, the shelf says so; press **Y**, see what's new, and choose
  **Update now**. Your settings and games are kept. See
  [Updating Homebrew Shelf](#updating-homebrew-shelf).
- **Report a broken download:** when a download is broken, the TV shows a QR code.
  Scan it with your phone to open a report that's already filled in. Every download on
  the GitHub list is also checked once a week. See
  [Report a broken download](#report-a-broken-download).
- **Homebrew Shelf doesn't host anyone else's games.** Each game downloads from where
  its source publishes it.
- **Checked downloads.** Every game from the GitHub list must match the exact size and
  SHA-256 fingerprint recorded when it was checked, or it is not installed.
- **Every game belongs to its author.** The app shows who made it and its licence
  ("Not stated" when the author gave none). The same credit goes into Batocera's game
  list.
- **No BIOS files and no commercial games,** ever. The BIOS status only reads what you
  already have.

| | |
|---|---|
| ![The shelf](docs/screenshots/shelf.png) | ![A console's games](docs/screenshots/list.png) |
| ![A game's details](docs/screenshots/details.png) | ![A game loading on the TV](docs/screenshots/loading.png) |
| ![A broken download, with a QR code to report it](docs/screenshots/report.png) | ![Mega Drive games from GitHub](docs/screenshots/github.png) |
| ![Installed games: where a game's files are](docs/screenshots/installed.png) | ![Installed games: a game whose file has gone](docs/screenshots/missing.png) |
| ![Fan patches: a patch ready to make](docs/screenshots/patches-ready.png) | ![Fan patches: a patched copy made](docs/screenshots/patches.png) |
| ![Updates: a newer version is ready](docs/screenshots/update.png) | ![Updates: the new version downloading on the TV](docs/screenshots/updating.png) |
| ![A Port already put in Ports another way](docs/screenshots/already-there.png) | ![The start-up screen](docs/screenshots/startup.png) |
| ![The shelf wall scrolled down to the Arduboy and TIC-80](docs/screenshots/shelf-wall.png) | ![An Arduboy game from the Arduboy Collection](docs/screenshots/arduboy.png) |
| ![TIC-80 games, with the cover from inside the cartridge](docs/screenshots/tic80-list.png) | ![A TIC-80 game from its maker's upload on tic80.com](docs/screenshots/tic80.png) |
| ![BoxedWord: stamping a word with the label maker](docs/screenshots/boxedword.png) | ![BoxedWord: the daily word solved, with the stats](docs/screenshots/boxedword-won.png) |
| ![BoxedWord's menu](docs/screenshots/boxedword-menu.png) | ![BoxedWord: the daily retro game solved](docs/screenshots/boxedword-retro.png) |
| ![BoxedWord: Library mode, after looking through the games](docs/screenshots/boxedword-library.png) | ![BoxedWord: a Library game, with the clue after 4 guesses](docs/screenshots/boxedword-library-clue.png) |
| ![BoxedWord: How to play](docs/screenshots/boxedword-help.png) | ![Homebrew Shelf's preview picture in Batocera's Ports list: its shelf](game/art/screenshot.png) |
| ![Homebrew Shelf's box art in Batocera's Ports list](game/art/cover.png) | ![The start-up picture, shown while Homebrew Shelf loads](game/art/splash.png) |

## Install on Batocera

1. **Download** `HomebrewShelf-v0.11.1-batocera.zip` (or the newest version) from the
   [Releases page](https://github.com/yiddifliddo/homebrew-shelf/releases/latest) and
   unzip it. It contains `HomebrewShelf.sh` and the hidden folder `.data/HomebrewShelf/`.
2. **Copy both** into Batocera's `ports` folder: `\\BATOCERA\share\roms\ports\` over the
   network, or `/userdata/roms/ports/` on the machine. This is the layout Batocera's wiki
   recommends for Ports.
3. **On Batocera:** go to **Main Menu > Game Settings > Update Gamelists**, then start
   **HomebrewShelf** from **Ports**.

The first time it starts from Ports (from 0.8.1 on), Homebrew Shelf adds its own entry
to Batocera's Ports list, the same way it adds a game, and it shows when you go back to
Ports: a picture of its shelf as the preview, its wood-grain cover as the box art, its
logo, its description, the date of the version and 1 player (from 0.8.2). The pictures
are saved in `ports/images/` as `HomebrewShelf-image.png`, `HomebrewShelf-thumb.png` and
`HomebrewShelf-marquee.png`. It does this again after each update, so the description
shows the new version, and if a picture has been deleted. If Batocera doesn't answer,
or answers without taking the entry, it tries again the next time it starts (from
0.9.1; before, an entry Batocera didn't take wasn't tried again until the next
version). If the entry still has no
picture, check the version at the bottom right of the shelf (0.8.0 and earlier don't do
this) and update with **Y**.

Batocera needs an internet connection for browsing and downloading.

You only do this once: from 0.6.0 on, Homebrew Shelf updates itself (below).

## Updating Homebrew Shelf

Every new version is published on the
[Releases page](https://github.com/yiddifliddo/homebrew-shelf/releases), and Homebrew
Shelf can install it for you:

- **It looks once a day:** when it starts (at most once a day) it asks GitHub for the
  newest version number. If there's a newer one, the line at the top of the shelf turns
  orange and says so, and the hint at the bottom shows **Y Update ready!**.
- **Press Y on the shelf** to open **Updates**: your version, the new one, and what's
  new. **Check now** / **Check again** looks straight away.
- **Update now** (nothing happens until you choose it): the new version downloads with
  the loading screen on the TV, and is only used if it matches its SHA-256 fingerprint
  (the `.sha256` file on the Releases page).
- **Only Homebrew Shelf's own files are replaced:** `HomebrewShelf.sh` and the files in
  `.data/HomebrewShelf/`. Your settings, the list of installed games (in
  `.data/HomebrewShelf/userdata/`) and every game are kept. Each new file is written
  beside the old one and only swapped in once all of them are ready, so a failed update
  changes nothing.
- **Restart** opens the new version straight away, without going back to Batocera.
- **By hand, if you prefer:** download the zip from the Releases page and copy it over
  the old one, as when installing. Your settings are kept that way too.

## Using it

- **Start-up:** while Homebrew Shelf loads, its logo shows on wood-grain, so the screen
  is never blank. Then an old TV switches on, the logo drops in, and the disclaimer shows. It
  takes about 2.5 seconds, and any button skips it. The very first time, it waits for
  **A**, so the disclaimer is read once.
- **The shelf:** each console is a cartridge, on a wall of shelves. The **D-pad** picks
  one and **A** opens it. When the shelves don't all fit on the screen, the wall scrolls
  as you move up and down, and the top line says **More shelves below** (or above). Each cartridge shows how many games it has and how many you have
  installed. **X** turns the floppy drive sound off or on (the hint at the bottom
  shows which); it is on at first, and remembered. **Y** opens
  [Updates](#updating-homebrew-shelf).
- **A console's games:** 10 to a page. The game you're on shows on the TV, with its
  author, type and licence underneath. The heading shows how many games there are and
  the console's BIOS status.
  - **D-pad up / down:** move through the list.
  - **LB / RB:** turn the page.
  - **Y:** switch between newest first and A to Z.
  - **X:** switch between games only (the default) and everything, including demos,
    tools and music.
  - **A:** open a game.
  - **B:** back to the shelf.
- **A game:**
  - **Install:** downloads it into `/userdata/roms/<console>/`, saves a screenshot to
    `images/`, and adds it to Batocera's game list straight away. While it downloads,
    the TV shows the loading screen (below), and the progress bar and messages sit
    under the TV.
  - **When it can't be installed** (not enough space, or a Port already put in Ports
    another way), it says why under the TV before anything downloads, and the game's
    picture stays on the TV.
  - **Uninstall:** removes the game again. For a Port, its own saves and settings are
    kept.
- **Fan patches:** the plum cartridge at the end of the top shelf. See
  [Fan patches](#fan-patches).
- **Installed games:** the green cartridge at the end of the second shelf. Every game Homebrew
  Shelf has installed, and every patched copy it has made, with how much space they use
  in all. Pick one to see:
  - **its files:** the game file and screenshot, a Port's launcher, game folder and
    artwork, or a patched copy, each with where it is and how big;
  - **for a patched copy:** your own game it was made from, and the patch, marked
    **kept** (removing the copy never touches them);
  - **where to find it from a PC:** such as `\\BATOCERA\share\roms\gbc`;
  - **MISSING:** a red tag when the game's file isn't there any more (deleted or moved
    outside Homebrew Shelf). The list says how many are missing.

  Press **A** twice to remove one. A missing game is just tidied off the list, and
  whatever was left of it (such as its screenshot) is removed.
- **BoxedWord:** the oak cartridge at the end of the third shelf, a word game. Its
  label shows your daily streak. See [BoxedWord](#boxedword).
- **Quit:** Hotkey (Select) + Start.

The buttons each screen uses are always shown along the bottom.

### The loading screen

While a game downloads, the little TV turns into an 80s home computer loading a game:
stripes flicker round the border, and a blue screen in blocky letters says
`LOAD "<game>"`, `SEARCHING FOR`, `FOUND`, and `LOADING` with a percentage and a bar,
then `READY.` A floppy drive plays along: the motor whirring, the head clicking across
the disk, and a clunk as it stops.

- **It follows the real download.** It never shows more than has really arrived, and
  waits at 90% when the site doesn't say how big the file is.
- **Slow connections are fine.** A download can take as long as it needs; it only gives
  up when nothing at all has arrived for 30 seconds.
- **At least 1.5 seconds,** so even a tiny game gets its moment. A big game takes as
  long as it takes.
- **The sound and the letters were made for Homebrew Shelf:** the sound is made in code
  when the app starts (no recording is used), and the letters are its own 5 x 7 dot
  font.
- **No sound:** press **X** on the shelf.

| Console | Folder |
|---|---|
| Game Boy | `/userdata/roms/gb` |
| Game Boy Color | `/userdata/roms/gbc` (`.cgb` files are saved as `.gbc`) |
| Game Boy Advance | `/userdata/roms/gba` |
| NES | `/userdata/roms/nes` |
| Super Nintendo | `/userdata/roms/snes` |
| Mega Drive | `/userdata/roms/megadrive` |
| Master System | `/userdata/roms/mastersystem` |
| Ports | `/userdata/roms/ports` (the launcher `<Name>.sh`, and the game in `.data/<Name>/`) |
| Arduboy | `/userdata/roms/arduboy` (a `.hex` file) |
| TIC-80 | `/userdata/roms/tic80` (a `.tic` cartridge) |

Games that come in a zip file are taken out of it, so Batocera gets just the game.

### Ports

A Port is a whole game, not a ROM, so it is installed differently:

- **The package** is one zip laid out like Batocera's Ports folder: the launcher
  `<Name>.sh`, the game in `.data/<Name>/`, and optionally its artwork in
  `images/<Name>-*` and its manual in `manuals/<Name>-*`.
- **Checked before unpacking:** the zip must match its size and SHA-256 fingerprint,
  and every file in it must stay inside those folders. Anything else and nothing is
  unpacked.
- **Your copy is safe:** if a Port with the same launcher is already there and
  Homebrew Shelf didn't install it, it is left alone, and the message under the TV says
  how to let Homebrew Shelf take it over (see
  [Troubleshooting](#troubleshooting)).
- **Artwork:** the Port's own image, marquee, thumbnail and manual go into Batocera's
  game list.
- **Uninstalling** removes exactly the files that were unpacked. Saves and settings the
  game made for itself stay where they are.

### BIOS status

Batocera has its own BIOS check (**Main Menu > Game Settings > Missing BIOS**, the
`batocera-systems` script). Homebrew Shelf runs it once in the background and shows
the answer for each console:

| Shown | Meaning |
|---|---|
| No BIOS needed | This console's games run without one (all but the Game Boy Advance, and every Port). |
| BIOS found | The BIOS is in `/userdata/bios` and Batocera knows its version. |
| Optional BIOS not found (games still run) | Game Boy Advance: the emulator runs without it. |
| BIOS is there, but not a version Batocera knows | A file with the right name but a different fingerprint. |

Homebrew Shelf never downloads, moves or changes a BIOS file. Off Batocera the check is
skipped and only "No BIOS needed" is shown.

## Fan patches

Fan translations, bug fixes and improvements are usually shared as patch files: only the
changes, not the game. Homebrew Shelf applies them to games you already own.

1. **Put the patch files** in the `patches` folder: `\\BATOCERA\share\patches\` over the
   network, or `/userdata/patches/` on the machine. Homebrew Shelf makes the folder, with
   a short `README.txt`, the first time you open Fan patches. Subfolders are fine.
2. **Keep your game** in its usual ROM folder, as a file or inside a zip.
3. **Open Fan patches**, the plum cartridge at the end of the top shelf. Each patch shows
   what it can do:

| Shown | Meaning |
|---|---|
| READY | Your game was found. **A** makes the patched copy. |
| MADE | The patched copy is there. Press **A** twice to remove it; your original stays. |
| NO GAME | The game it's for isn't in your ROM folders. The screen shows the size and CRC32 fingerprint it needs, so you can find the right version of the game. |
| DAMAGED | The patch file is broken: its own fingerprint doesn't match. |
| NOT SUPPORTED | An IPS patch, another format, or an MSU-1 music patch. |

**Y** looks through the folders again, for example after you add a patch.

How your games are kept safe:

- **Only BPS and UPS patches.** They record exactly which game they're for (its size and
  CRC32 fingerprint) and what the result must be. IPS patches record neither, so they
  can't be checked and aren't used. Most patches are also offered as BPS.
- **Your game is found by its fingerprint**, not its name. Homebrew Shelf looks in the
  Game Boy, Game Boy Color, Game Boy Advance, NES, Super Nintendo, Mega Drive and Master
  System folders, inside zip files too, and recognises Super Nintendo games that still
  have an old 512-byte copier header.
- **Checked before and after.** Your game must match the patch exactly, and the result
  must match the fingerprint the patch records. Otherwise nothing is saved.
- **Your original is never changed.** The patched copy is a separate file in the same
  console's folder, named after your game and the patch, such as
  `Example Quest [Translation].sfc`. Batocera gives it its own saves.
- **Nothing is overwritten.** If a file with the copy's name is already there, it is left
  alone.
- **No music patches.** MSU-1 patches need extra audio files, so they aren't supported.
- **Up to 64 MB** for a game and for a patch.
- **Nothing is downloaded.** Homebrew Shelf doesn't host or download games or patches. A
  patch belongs to its author, and the game to its creator / developer.

A patched copy is added to Batocera's game list straight away, with "Fan patch" as its
developer, and shows in **Installed games**. The Fan patches cartridge counts the
patches in the folder and the copies made; they aren't counted as a console's installed
games.

## BoxedWord

BoxedWord is a word game made by Yiddifliddi for Homebrew Shelf, and it comes with it
(nothing is downloaded). Its cartridge is at the end of the third shelf, after the
Arduboy and TIC-80, and shows your daily streak. Its menu has **Daily word**,
**Practice**, **Retro game**, **Retro practice**, **Library**, **Options** and **How to
play**, with your stats under the tiles beside them; **B** goes back to the shelf.

**How to play:** guess the hidden six-letter word in six tries. Spell a real word and
press **Start** to check it. Each letter's tile then turns over to show its mark, which
has a shape as well as a colour, so the marks can be told apart without colour:

- **a solid green tile:** the letter is in the word, in that place, and it plays a
  little celebration as it turns green (a note higher for each green in the row);
- **a light tile with a thick orange ring:** the letter is in the word, somewhere else;
- **a dark tile:** the letter isn't in the word.

A key to the three ("Right place · Wrong place · Not in the word") is under the date
on the game screen, while you play and after.

A letter can be in the word more than once. If you use it more times than the word has
it, only as many are marked as the word has, right places first (LEVEES against a word
with one E marks one E), and the rest are dark.

**The label maker:** letters are chosen the way an 80s embossing label maker does it.
Turn its cream letter wheel until the letter you want is under the pointer (it also
shows big in the middle of the wheel), then stamp it: it comes out as a raised white
letter on red label tape, both in the row you're on and on the strip of tape coming out
of the label maker. The wheel's letters are marked like the tiles (a solid green
square, a thick orange ring, or faded), so you can see which letters are left.
A squeeze lever moves as you stamp, and the wheel clicks as it turns.

| Button | What it does |
|---|---|
| **D-pad Left / Right** | turn the wheel one letter (hold to keep turning) |
| **D-pad Up / Down** | turn it five letters |
| **A** | stamp the letter at the pointer |
| **B** | take the last letter off |
| **Start** | enter the word |
| **Select** | back to BoxedWord's menu (your game is kept) |

A USB keyboard works too: type the letters (the wheel turns to each one), **Enter**
enters the word, **Backspace** deletes and **Esc** goes to the menu. A word that doesn't
count (too short, not in the word list, the other spelling, or one hard mode doesn't
allow) shakes and says why, and doesn't use up a try. When a game is over, the label
maker makes way for your stats, with **Practice** (or **Next word**, **Retro practice**
or **Next game**) and **Menu**.

- **Daily word:** one a day, numbered from #1 on 1 December 2026 (8 December is #8).
  If your Batocera's clock is set to a date before that, it's just called "Daily
  word", with no number. It comes from the
  date alone, so it needs no internet, and everyone gets the same word on the same day.
  Solve it on days in a row to build a streak; a day missed, or a daily word not
  solved, starts it again.
- **Practice:** as many words as you like, picked at random.
- **Retro game:** guess the name of a classic arcade, console or home computer game
  from the 70s to the 90s: one word of 4 to 8 letters, like PONG, TETRIS or LEMMINGS.
  The tiles show how many letters the name has (a tag says too), and they get smaller to
  fit a long name. Any letters count as a guess, as there's no word list of names, and
  each letter is marked the same way as a word's. One a day, numbered like the daily
  word (8 December is retro game #8) and the same for everyone, with its own streak.
  There are 168 names, from 1972 to 1999, in `tools/boxedword_retro.txt`. Only the
  names are used: no logos, pictures or music.
- **Retro practice:** as many retro game names as you like, picked at random.
- **Library:** guess the names of the games on your own Batocera, as many as you like.
  It plays like the retro game: a name of 4 to 8 letters, and any letters count.
  After 4 guesses a clue shows which consoles you have it on ("Clue: you have it on
  Game Boy, NES and PlayStation"). It's a game of your own, so it's different on every
  Batocera, and it has its own stats; there's no daily one.
  - **Where the names come from:** each console's game list (`gamelist.xml`) in
    `/userdata/roms`, and the names of ROM files that aren't in a game list. Tags like
    `(USA)` and `[!]` are taken off, and a name counts when it makes 4 to 8 letters:
    - one word: TETRIS, LEMMINGS;
    - two short words, joined up: Dig Dug is DIGDUG, Mega Man is MEGAMAN (there's no gap
      on the tiles);
    - or, for a long name, its main title, before a colon or a dash: Metroid: Zero
      Mission is METROID, Pokémon - Red Version is POKEMON.

    Three words or more (SUPER MARIO LAND), or joins longer than 8 letters (GOLDENAXE),
    are left out. BIOS files, hidden games, pictures, videos and manuals are skipped,
    and so are the file names of arcade and ScummVM games, which are short codes. Rude
    or hurtful words are kept out by the same fingerprints as the words (for two words,
    neither may be one).
  - **Looked through once:** the first time you choose Library, it looks through your
    games in the background (with tens of thousands of games it takes a little while;
    **B** goes back to the menu meanwhile) and says how many names it found. It
    remembers them in `boxedword_library.json`, in Homebrew Shelf's own folder. After
    adding or removing games, choose **Library: look through my games again** in
    Options. It only reads your folders; nothing is sent anywhere.
  - If none of your games has a name that makes 4 to 8 letters, it says so, with
    **Look again**.
- **Options:**
  - **Spelling: US or UK** (US at first; **Left / Right** or **A** switches it). It
    decides which spellings count as words (CENTER and FIBERS in US, CENTRE and FIBRES
    in UK) and which words practice can give you. The daily word is always one that's
    spelt the same both ways, so it's the same word whichever you choose. Retro game
    names are the same either way.
  - **Hard mode** (off at first): every letter you've found has to be used in your next
    guesses, a solid green one in the same place and a ringed one somewhere.
  - A change starts with your next word: a game you've already started keeps the
    spelling and hard mode it began with, and is tagged with them.
  - **Library: look through my games again:** looks through your games afresh, and
    says when it last looked and what it found.
  - **Sound** follows Homebrew Shelf's: **X** on the shelf turns it off or on.
- **Stats:** daily words played and won, your streak and best streak, practice words
  played and won, and how many tries your wins took, on the menu and when a game ends.
  Retro games have stats of their own, the same way, and so do Library games (played,
  won and how many tries).
- **Saved:** your games, settings and stats are saved after every guess, in Homebrew
  Shelf's own folder (`boxedword.json`, next to `settings.cfg`), so they're kept when you
  quit and when Homebrew Shelf updates itself. A damaged save never stops the game: it
  just starts afresh.
- **The words** come from [SCOWL](http://wordlist.aspell.net/) (Spell Checker Oriented
  Word Lists) by Kevin Atkinson, version 2020.12.07 (licence in `licenses/SCOWL.txt`).
  Answers are everyday words from its commonest lists, never plurals, past tenses or
  odd forms, and never rude or hurtful words: those are kept out by their fingerprints
  in `tools/boxedword_blocked.txt`, so they aren't written out anywhere. There are 2,406
  six-letter daily words (then they start again), and about 20,000 words count as
  guesses, including everyday second spellings like DONUTS, CATSUP and RACOON (in US and
  UK spelling; they're never the answer).

## The GitHub list

These games are on their authors' GitHub projects, not on Homebrew Hub. Each one was
checked by hand:

- **Original work.** No ports or copies of commercial games, and no commercial
  characters, logos or music.
- **A licence that allows sharing.**
- **A finished game.** Not an early test or a tech demo.
- **One pinned file.** The download address points at a fixed commit or release, and
  the list records its size and SHA-256 fingerprint. A game inside a zip has its own
  fingerprint too.
- **Ports:** must run on Batocera's PC version with nothing else to download, and must
  not need any commercial game's data.

| Console | Game | Author | Licence |
|---|---|---|---|
| Super Nintendo | [Memory Game](https://github.com/undisbeliever/memory-game) | The UnDisbeliever (Marcus Rowe) | MIT |
| Super Nintendo | [Super Sudoku](https://github.com/raphnet/super_sudoku) | Raphael Assenat (raphnet) | MIT |
| Mega Drive | [2048](https://github.com/atamurad/sega-2048) | Atamurad Hezretkuliyev | MIT |
| Mega Drive | [Gnome Runner](https://github.com/SpectatorEx/Gnome-Runner) | SpectatorEx | GPL-3.0 |
| Mega Drive | [KleleAtoms MD](https://github.com/Nightwolf-47/KleleAtoms-MD) | Nightwolf-47 | MIT |
| Mega Drive | [Lunch Break](https://github.com/GoodPraxis/lunch-break) | Good Praxis | GPL-3.0 |
| Mega Drive | [Retail Clerk '89](https://github.com/huguesjohnson/RetailClerk89) | Hugues Johnson | MIT (code), CC BY-SA 4.0 (story and art) |
| Master System | [Dragon Blaster](https://github.com/haroldo-ok/dragon-blaster) | Haroldo de Oliveira Pinheiro | MIT (code), CC BY-SA 3.0 (boss art) |
| Master System | [2048](https://github.com/grz0zrg/2048-SMS) | Julien Verneuil (Grz-) | BSD-3-Clause |
| Ports | [Rush of Power](https://github.com/yiddifliddo/rush-of-power) | Yiddifliddi | Free to play (source code GPL-3.0) |

The list is `game/data/github_games.json`. To add a game, give it the same fields as the
others, then run `python3 tools/check_github_list.py`: it downloads every file and
checks it against the list.

### Arduboy games

The Arduboy is a credit-card-sized games console, and Batocera plays its games with
the Arduous emulator. Its 190 games are on the same list, checked the same way, plus:

- **Where they come from:** the author's own GitHub project when the author publishes
  the game file there, and otherwise
  [Erwin Ried's Arduboy Collection](https://github.com/eried/ArduboyCollection), the
  community archive of Arduboy games (like Homebrew Hub for the Game Boy). The game's
  details say which, and so does Batocera's game list.
- **A licence that allows sharing,** stated by the author. Games in the collection
  with no licence stated aren't included.
- **A real Arduboy program:** each file is checked to be an Intel HEX file whose
  checksums add up, with no bootloader in it.
- **No Arduboy FX games:** the FX is a memory chip added to newer Arduboys, and
  Batocera's emulator doesn't have one, so games that need it aren't included.
- **No other companies' characters or game names,** as for every game on the list.

Every game, its author, licence and source are in [docs/ARDUBOY.md](docs/ARDUBOY.md).
The choice is `tools/arduboy_games.json`, and `python3 tools/make_arduboy_list.py`
downloads each file, checks it, and writes it into the list with its size and
fingerprint (and writes `docs/ARDUBOY.md`).

### TIC-80 games

TIC-80 is a fantasy console: a made-up games machine with a 240 x 136 screen and 16
colours, for which people make small games as cartridges (`.tic` files). Batocera plays
them with its TIC-80 emulator, with no BIOS needed. Its 42 games are on the same list,
checked the same way, plus:

- **Where they come from:** the maker's own GitHub project, pinned to an exact commit,
  or the maker's own upload on [tic80.com](https://tic80.com), TIC-80's cartridge site,
  when the maker states a licence that allows sharing it (on the game's page, in the
  cartridge or in their own project). A tic80.com download address includes the
  cartridge's fingerprint, so the file can't change. The game's details say which
  source, and so does Batocera's game list.
- **Written in Lua:** TIC-80 games can be written in several languages, but Batocera's
  TIC-80 only runs Lua, so games in other languages aren't included.
- **Plays with a controller:** games that need a mouse or keyboard aren't included. A
  few games that use the keyboard only as an extra (to type an optional code, say) were
  checked by hand and are.
- **Plays on its own:** a maker's work copy that loads its program from other files
  isn't included.
- **The cover is inside the cartridge:** a TIC-80 cartridge carries the picture its
  maker saved with it, and that is the game's picture on the details screen and in
  Batocera's game list. Homebrew Shelf reads the picture itself; nothing in the
  cartridge is run. 25 of the 42 games have one; the rest show no picture (and so does
  CountNumbers, whose cartridge carries MathSplit's cover by mistake).
- **Never saved as `surf.tic` or `console.tic`:** TIC-80 treats those names specially
  (they open its cartridge browser), so a game with such a name gets another.
- **No other companies' characters or game names,** as for every game on the list.

Every game, its maker, licence and source are in [docs/TIC80.md](docs/TIC80.md). The
choice is `tools/tic80_games.json`, and `python3 tools/make_tic80_list.py` downloads each
cartridge, checks it, and writes it into the list with its size and fingerprint (and
writes `docs/TIC80.md`).

## Report a broken download

When a download is broken, the TV shows `?LOAD ERROR`, then a **QR code**, and the
message under the game says what went wrong.

- **When it is shown:** the site answered with an error (such as 404, not found), the
  download was empty or bigger than it should be, a GitHub-list game didn't match its
  fingerprint, or a Port's package was damaged. It isn't shown when the problem is at
  your end, such as no internet connection or a full disk.
- **Scan it with your phone:** it opens the **Broken download** form on
  [this project's Issues page](https://github.com/yiddifliddo/homebrew-shelf/issues/new/choose),
  already filled in with the game, its console, the error and your Homebrew Shelf
  version. Check it and submit it (you need a GitHub account). It is labelled
  **broken link**.
- **Homebrew Shelf sends nothing.** The QR code is only a picture on the screen. A
  report exists only if you submit the form yourself.
- **No phone?** Go to `github.com/yiddifliddo/homebrew-shelf/issues` and choose
  **Broken download**.
- **What happens next:** a game on the GitHub list gets a new link, or comes off the
  list, in the next version. A Homebrew Hub game's problem is passed on to Homebrew Hub.
- **Checked every week:** every download on the GitHub list is downloaded and checked
  against its size and fingerprint once a week, on GitHub
  (`.github/workflows/check-downloads.yml`). If one fails, an issue labelled
  **broken link** is opened (or the open one is updated), often before anyone hits it.

## Request a game, or remove yours

Requests go through the forms on
[this project's Issues page](https://github.com/yiddifliddo/homebrew-shelf/issues/new/choose):

- **Add a game:** for a Super Nintendo, Mega Drive, Master System, Ports, Arduboy or
  TIC-80 game on GitHub (or, for TIC-80, on tic80.com). Every request is labelled **needs review**, and **nothing is added until it
  has been checked:**
  1. **The rules above:** original work, a licence that allows sharing, finished, and
     no BIOS or commercial game data needed.
  2. **The download:** one fixed file (a release, a file at a fixed commit, or a
     tic80.com cartridge address, which includes its fingerprint). Its size
     and SHA-256 fingerprint are recorded, and `tools/check_github_list.py` checks it.
  3. **It runs on Batocera.**
  4. **Approved by Yiddifliddi.** Approved games arrive with the next version, and the
     request is closed saying which one. A game that isn't added is closed with the
     reason.
- **Remove my game:** for developers. It's labelled **removal request** and handled
  first: the game comes off the list in the next version. That includes an Arduboy
  game that downloads from Erwin Ried's Arduboy Collection, and a TIC-80 game that
  downloads from its maker's upload on tic80.com (the upload itself stays as it is).
- **Game Boy, Game Boy Color, Game Boy Advance and NES games** come from Homebrew Hub.
  Add them to Homebrew Hub's databases (linked on the Issues page) and they appear in
  Homebrew Shelf by themselves.

## Privacy and network use

- **Homebrew Hub** (`hh3.gbdev.io`): game listings are fetched a page at a time and
  cached on the device for 24 hours. Files are downloaded only when you choose Install.
  Requests identify themselves as `HomebrewShelf/<version>`.
- **GitHub** (`raw.githubusercontent.com`, and `github.com`, which sends release
  downloads on to `release-assets.githubusercontent.com`): only when you look at a
  Super Nintendo, Mega Drive, Master System, Ports, Arduboy or TIC-80 game's picture,
  or choose Install. The list of these games comes with the app, so browsing them needs no
  internet. Arduboy games and pictures from Erwin Ried's Arduboy Collection come from
  `raw.githubusercontent.com` too.
- **tic80.com** (`tic80.com`): only when you look at a TIC-80 game from tic80.com, or
  choose Install. A TIC-80 game's picture is inside its cartridge, so looking at one
  downloads the cartridge (tens of KB, from tic80.com or GitHub) once; it is checked
  against its fingerprint, kept in the cache, and never run.
- **EmulationStation's local service** (`127.0.0.1:1234`): used to add and remove
  games, and to add Homebrew Shelf's own entry to the Ports list. It never leaves the
  machine.
- **Batocera's BIOS check** (`batocera-systems`): runs on the machine and only reads
  `/userdata/bios`. Nothing about it is sent anywhere.
- **Fan patches:** only reads the patches folder and your ROM folders on the machine,
  and writes the patched copy. Nothing is downloaded or sent.
- **BoxedWord's Library mode:** only reads the game lists and ROM folders on the
  machine (and Batocera's console names in `es_systems.cfg`), and keeps the names it
  found in Homebrew Shelf's own folder. Nothing is downloaded or sent.
- **Broken download reports:** the QR code is only shown on the screen; nothing is
  sent. If you scan it, your phone opens the form on GitHub, and nothing is reported
  unless you submit it.
- **Sound:** made by the app itself; nothing is downloaded for it.
- **Updates** (`api.github.com`, then `github.com` for the download): once a day, when
  it starts, Homebrew Shelf asks GitHub for its newest release's version number (or
  straight away when you choose Check now). Nothing about you or your games is sent;
  it is the same request a web browser makes to open the Releases page. The new version
  is only downloaded when you choose Update now.
- **Nothing else:** no accounts, no tracking, no analytics.

## Troubleshooting

- **"No internet connection":** check Batocera's network settings, then try again (A).
- **"The download from … stopped (no data for 30 seconds)":** the connection dropped
  part-way. Nothing was installed; press Install again when the connection is back.
- **"The download didn't match the checked copy":** the file on GitHub has changed
  since the list was made, so it was not installed. A newer Homebrew Shelf will have an
  updated list.
- **A game doesn't appear in Batocera:** run **Game Settings > Update Gamelists**.
- **An Arduboy game I know isn't on the shelf:** it may need the Arduboy FX chip,
  which Batocera's emulator doesn't have, or its author hasn't stated a licence that
  allows sharing it. You can ask for it with the **Add a game** form.
- **A TIC-80 game I know isn't on the shelf:** it may be written in a language other
  than Lua (Batocera's TIC-80 only runs Lua), need a mouse or keyboard, or its maker
  hasn't stated a licence that allows sharing it. You can ask for it with the **Add a
  game** form.
- **A TIC-80 game shows no picture:** its maker didn't save a cover in the cartridge.
- **An Arduboy game won't start:** check that Batocera's Arduboy system uses the
  Arduous emulator (its default).
- **A game says MISSING in Installed games:** its file was deleted or moved outside
  Homebrew Shelf. Press A twice to tidy it off the list, then install it again if you
  want it back.
- **No floppy drive sound:** press **X** on the shelf (the hint shows `Sound: on`), and
  check Batocera's volume.
- **The QR code won't scan:** move your phone closer to the TV so the code fills most
  of the camera, or go to `github.com/yiddifliddo/homebrew-shelf/issues` and choose
  **Broken download**.
- **"… is already in your Ports folder, put there another way":** you installed that
  Port yourself (for example Rush of Power, copied into Ports by hand), so Homebrew
  Shelf leaves it alone. To let Homebrew Shelf install and update it, delete just its
  launcher from the Ports folder (such as `\\BATOCERA\share\roms\ports\RushOfPower.sh`),
  then press Install again. Its saves and settings, in its own folder under `.data`,
  are kept.
- **Updates says it can only update itself from the Ports folder:** Homebrew Shelf was
  started from somewhere else. Download the new version from the Releases page instead.
- **"Couldn't reach GitHub to look for updates":** check the internet connection, then
  choose Check again. Everything else works without it.
- **No BIOS status shown:** Batocera's check is still running, or this isn't Batocera.
- **A patch says NO GAME:** patches are made for one exact version of a game. Check
  the patch's notes for which version (region, revision) it needs, and compare the size
  and CRC32 fingerprint shown. Then press Y to look again.
- **A patch says NOT SUPPORTED:** for an IPS patch, look for a BPS version of it.
- **"… is already in the … folder":** a file with the patched copy's name is already
  there, so it was left alone. Rename or remove it first.
- **The app doesn't start:** Batocera writes the reason to
  `/userdata/system/logs/es_launch_stderr.log`.
- **Its own files:** settings (including the sound), the cache and the list of installed games are in
  `/userdata/roms/ports/.data/HomebrewShelf/userdata/`.

## For developers

```bash
tools/build_linux.sh            # checks, export, package -> build/HomebrewShelf-v<version>-batocera.zip
python3 tools/check_github_list.py                                                                   # every GitHub-list download
python3 tools/make_arduboy_list.py                                                                   # remake the Arduboy games from tools/arduboy_games.json
python3 tools/make_tic80_list.py                                                                     # remake the TIC-80 games from tools/tic80_games.json
python3 -I tools/make_boxedword_words.py <scowl-2020.12.07 folder>                                  # remake BoxedWord's words from SCOWL
godot --headless --path game --script res://tests/unit_checks.gd                                    # catalogue rules (offline)
godot --headless --path game --script res://tests/live_check.gd -- --roms=/tmp/roms --es=<mock url>  # real Homebrew Hub, GitHub and tic80.com
godot --headless --path game --script res://tests/port_check.gd -- --roms=/tmp/roms --es=<mock url> --port-url=<url>  # a Port, end to end
godot --headless --path game --script res://tests/intro_check.gd -- --roms=/tmp/roms --es=http://127.0.0.1:9  # the start-up screen
xvfb-run godot --path game --script res://tests/boxedword_check.gd -- --today=2026-12-08 --roms=/tmp/empty-roms --es=http://127.0.0.1:9 [--shots=<folder>]  # BoxedWord, end to end
godot --headless --path game --script res://tests/patch_check.gd -- --roms=/tmp/roms --patches=/tmp/patches --es=<mock url>  # fan patches, end to end
godot --headless --path game --script res://tests/download_check.gd -- --server=<test server> --dir=<its folder> [--long]  # slow and stopped downloads
godot --headless --path game --script res://tests/update_check.gd -- --server=<test server> --dir=<its folder> --app-dir=/tmp/ports/.data/HomebrewShelf --update-url=<test server>/latest.json  # updating itself, end to end
godot --headless --path game --script res://tests/self_list_check.gd -- --app-dir=/tmp/ports/.data/HomebrewShelf --es=<mock url>  # its own entry in the Ports list, end to end
xvfb-run godot --path game --script res://tests/layout_check.gd -- --roms=/userdata/roms --es=http://127.0.0.1:9 [--hub-cache=<folder>] [--shots=<folder>]  # every game fits on the screen
python3 tools/test_server.py <port> <folder>                                                        # local server for those two (and the tour)
python3 tools/release_notes.py <version>                                                            # a release's notes, from Changes below
godot --path game -- --tour=/tmp/shots --roms=/tmp/roms --patches=/tmp/patches --es=<mock url> --first-launch --today=2026-12-08 --broken-url=<url> --release-dir=<folder> --release-url=<test server> --update-url=<test server>/latest.json --app-dir=/tmp/ports/.data/HomebrewShelf  # screenshot tour
python3 tools/make_patch_fixtures.py [path/to/bps-diff]                                             # remake the fan patch test files
python3 tools/make_qr_fixtures.py                                                                   # remake the QR code test file
python3 tools/make_tic80_fixtures.py                                                                # remake the TIC-80 cover test cartridges
xvfb-run godot --path game --script res://tests/make_art.gd -- --shelf=<tour>/01_shelf.png        # remake the start-up picture and the Ports pictures
```

`--roms=` and `--es=` point the app at another ROM folder and EmulationStation service.
`--today=YYYY-MM-DD` sets the date BoxedWord uses, so its daily word is known (for the
checks and the tour). `--es-systems=<file>` reads the console names for BoxedWord's
Library clue from another `es_systems.cfg`. `boxedword_check.gd` needs `--roms=` to be
an empty folder: it plays Library mode with no games, then copies in the made-up games
in `game/tests/fixtures/library/` (empty files and small game lists, no real games) and
adds 60,000 more made-up ones to look through.
`--bios-check=<script>` runs another script in place of `batocera-systems`.
`--port-url=` fetches a Port's package from another address, which must still match
the list's fingerprint. `port_check.gd` skips its "no internet" check when
`HTTPS_PROXY` is set, because a proxy answers for an unreachable address itself. `--first-launch` shows the start-up screen as on the very first
launch. `--patches=` uses another fan patches folder. `--mute` turns the sound off
for that run. `--broken-url=` (tour only) fetches the Port from an address that answers
"not found", to show the broken download screen. `--update-url=` asks another address
for the newest release instead of GitHub's API, and `--app-dir=` says where Homebrew
Shelf is installed, so updating can be tried on a made-up Ports folder; `HBS_CAN_RESTART=1`
(set by the launcher) shows Restart. Addresses on the machine itself (`127.0.0.1`,
`localhost`) never go through a proxy.

**Releases are published by GitHub itself.** Change `VERSION` (and add the version's
section under [Changes](#changes)) and push to `main`: `.github/workflows/release.yml`
fetches Godot, builds the package with `tools/build_linux.sh` (which runs the unit
checks first), checks the zip, and publishes Release `v<version>` with the zip, its
`.sha256` and the notes from Changes. That's where Updates finds it. It runs when
`VERSION` changes, once a day by itself (03:23 UTC), and by hand from **Actions >
Release > Run workflow**. A version that already has a Release is skipped, so the daily
run publishes a new version within a day even when a push didn't start the workflow,
and changes nothing on other days. GitHub pauses daily runs in a repository with no
activity for 60 days; **Actions > Release > Enable workflow** turns it back on.

The fan patch test files in `game/tests/fixtures/patches/` are made-up "Example" bytes,
not real games. For the tour, copy its `roms/` into the ROM folder and its `patches/`
into the patches folder. `make_patch_fixtures.py` uses
[python-bps](https://pypi.org/project/python-bps/) (`pip install python-bps`) to make one
test patch and to check two of them, so the app's BPS code is tested against an
independent tool. It is only used to make the test files; nothing from it is shipped.
`make_qr_fixtures.py` does the same for QR codes: it uses
[qrcode](https://pypi.org/project/qrcode/) (`pip install qrcode opencv-python-headless
numpy`) to make 53 codes, versions 1 to 36, which the app's own QR code maker must match
module for module, and reads a report address back with OpenCV's QR reader.
`make_tic80_fixtures.py` uses [Pillow](https://pypi.org/project/pillow/) (`pip install
pillow`) to make nine small test cartridges (made-up pictures, no real games) and to
read their covers, so the app's own TIC-80 cover reader, GIF pictures included, is
tested against an independent image library. Nothing from it is shipped.
The start-up picture and the Ports box art and logo (`game/art/`) are drawn by the app's
own code, with the same wood-grain, logo and colours as the app, and the Ports preview
picture is the app's own shelf (the screenshot tour's `01_shelf.png`, made 1280 x 720);
no outside pictures are used. `tests/make_art.gd` remakes them (`--shelf=` gives it the
tour's shelf picture; retake it with each version, as the shelf shows the version). It
needs a display (or `xvfb-run`), because it draws them the way the app draws its
screens, and then run `godot --headless --path game --import` so Godot picks up the new
pictures. `RELEASE_DATE` in `game/scripts/settings.gd` is the date shown in the Ports
list; change it with `VERSION`.
BoxedWord's words (`game/scripts/boxedword_words.gd`) are made by
`tools/make_boxedword_words.py` from SCOWL 2020.12.07 (download it from
[wordlist.aspell.net](http://wordlist.aspell.net/) and give it the unpacked folder). It
picks the answers, puts the daily words in a fixed shuffled order (its `SEED` must never
change, or everyone's daily word would change), and leaves out every word whose
fingerprint is in `tools/boxedword_blocked.txt` (the file says how to add one). The
retro game names are in `tools/boxedword_retro.txt` (one a line, with its year and
machine after a #); the tool puts them in a fixed shuffled order too. It also copies the
blocked fingerprints into the app (`BLOCKED`), so Library mode can leave those words out
of your games' names. Library mode's looking through is in
`game/scripts/boxedword_library.gd`.
The weekly download check (`.github/workflows/check-downloads.yml`) can also be run by
hand from the **Actions** tab.
`HBS_CA_FILE` adds trusted certificates on networks that inspect TLS. The full story of
each version is in [docs/DEVLOG.md](docs/DEVLOG.md). The messages asking Homebrew Hub and
authors for permission are in [docs/PERMISSIONS.md](docs/PERMISSIONS.md).

## Credits and licence

- **Homebrew Shelf:** © 2026 Yiddifliddi, under the MIT licence (see `LICENSE`).
- **Games and screenshots:** belong to their creators / developers. Homebrew Shelf
  doesn't host them: it only fetches them from Homebrew Hub, from the developers' own
  GitHub projects, from Erwin Ried's Arduboy Collection, or from the makers' own
  uploads on tic80.com, on your behalf.
- **[Arduboy Collection](https://github.com/eried/ArduboyCollection):** kept by Erwin
  Ried and the Arduboy community. Each game in it is under its own licence and belongs
  to its author. Arduboy is a trademark of its owner; Homebrew Shelf isn't connected
  with it.
- **[TIC-80](https://tic80.com):** the fantasy console by Vadim Grigoruk (nesbox) and
  its contributors. Each cartridge belongs to its maker. To draw the covers of older
  cartridges, Homebrew Shelf knows TIC-80's two standard palettes, Sweetie 16 by
  GrafxKid and DB16 by DawnBringer. Homebrew Shelf isn't connected with TIC-80 or
  tic80.com.
- **[Homebrew Hub](https://github.com/gbdev/homebrewhub):** run by the gbdev community.
  Its databases are [gbdev/database](https://github.com/gbdev/database),
  [gbadev-org/games](https://github.com/gbadev-org/games) and
  [nesdev-org/homebrew-db](https://github.com/nesdev-org/homebrew-db).
- **Fan patches:** belong to their authors. The BPS and UPS patch formats were
  designed by Near (byuu). Homebrew Shelf's own code applies them; no patching program
  is run.
- **BoxedWord:** made by Yiddifliddi for Homebrew Shelf (MIT licence), with its look,
  label maker and sounds made in its own code. Its words come from
  [SCOWL](http://wordlist.aspell.net/) by Kevin Atkinson (version 2020.12.07),
  copyright 2000-2018 by Kevin Atkinson, with thanks to Alan Beale; used under its
  licence, which is in `licenses/SCOWL.txt` and comes with every copy of Homebrew Shelf.
  The retro game mode uses only the names of classic games, as words to guess; the
  names belong to their owners, who have nothing to do with BoxedWord. Library mode
  uses the names of the games on your own Batocera, read from your own folders; they
  belong to their owners too.
- **Loading screen, floppy drive sound, dot font and QR code maker:** made for Homebrew
  Shelf, in its own code (MIT licence). QR Code is a registered trademark of DENSO WAVE
  INCORPORATED.
- **Engine:** [Godot Engine](https://godotengine.org) 4.7.1, MIT licence (see
  `licenses/`).
- **Fonts:** [Shrikhand](https://fonts.google.com/specimen/Shrikhand) by Jonny Pinhorn,
  [Righteous](https://fonts.google.com/specimen/Righteous) by Astigmatic and
  [Nunito](https://fonts.google.com/specimen/Nunito) by Vernon Adams and the Nunito
  Project Authors, all under the SIL Open Font License 1.1 (see `licenses/`).

## Changes

### 0.11.1

- **Library finds more names in your games.** Before, only one-word names counted, so
  a big collection gave only a few thousand. Now:
  - **two short words are joined up:** Dig Dug is DIGDUG, Mega Man is MEGAMAN (4 to 8
    letters in all);
  - **a long name's main title counts:** the part before a colon or a dash, so Metroid:
    Zero Mission is METROID and Pokémon - Red Version is POKEMON.
- **Your games are looked through again by themselves** the first time you open Library
  after updating, to find the new names. Your Library stats are kept.
- Rude or hurtful words are still kept out: a two-word name is left out if either word
  is on the blocked list.
- The Library screen and How to play say how names are made.
- **For developers:** `name_words()`, `main_title()` and `library_name()` in
  `boxedword_library.gd`; its saved list is version 2. Four more made-up games in
  `game/tests/fixtures/library/` (still empty files), 6 more unit checks, and
  `boxedword_check.gd` expects the new names.
- Screenshots retaken with 0.11.1.

### 0.11.0

- **BoxedWord has a Library mode:** guess the names of the games on your own Batocera.
  One word of 4 to 8 letters, any letters count, six tries, as many games as you like,
  with its own stats. After 4 guesses a clue says which consoles you have it on.
- **Where the names come from:** your consoles' game lists and ROM file names in
  `/userdata/roms`, with tags like `(USA)` and `[!]` taken off. BIOS files, hidden
  games, media folders, and arcade and ScummVM file names (short codes) are skipped,
  and rude or hurtful words are kept out by their fingerprints (144 more, for names of
  4 to 8 letters).
- **Looked through once, in the background:** it copes with very big collections (about
  190,000 games), shows how far it's got, and remembers what it found in
  `boxedword_library.json`. **Options** has **Library: look through my games again**
  for after you add games. It only reads your folders; nothing is sent.
- **BoxedWord's menu** has the Library button, with Library's stats under the tiles,
  and **How to play** explains it.
- **For developers:** `game/scripts/boxedword_library.gd` (new) looks through the
  folders. The blocked fingerprints are now in the app (`BLOCKED` in
  `boxedword_words.gd`). 26 more unit checks (names and tags, game lists, the made-up
  library, blocked names, stopping, console names, the clue, the saved list, Library
  stats and saves). `tests/boxedword_check.gd` plays Library mode with no games, with a
  made-up library, and while looking through 60,000 more; `tests/layout_check.gd`
  checks the fullest Library screens fit. `game/tests/fixtures/library/` holds the
  made-up games.
- Screenshots retaken with 0.11.0, with two new ones of Library mode.

### 0.10.1

- **BoxedWord's words have six letters, and there's a new Retro game mode:** guess
  the name of a classic 70s to 90s game, one word of 4 to 8 letters, with a daily one
  (its own streak) and Retro practice. These are 0.10.0's changes, listed in full
  below. 0.10.0's release build stopped on a test, so 0.10.1 is the first release
  with them.
- **For developers:** the self-update unit check's stand-in for the running program
  falls back to a copy of perl where the computer's sleep won't run under another name
  (some of GitHub's Ubuntu 26.04 build machines), which is what stopped 0.10.0's build.
  The app itself is the same as 0.10.0.
- Screenshots retaken with 0.10.1.

### 0.10.0

- **BoxedWord's words have six letters.** Every daily word, practice word and guess is
  now six letters long (it was five). The tiles are a little smaller so six fit in the
  box. There are 2,406 daily words, and about 20,000 words count as guesses.
- **A Retro game mode:** guess the name of a classic 70s to 90s game, one word of 4 to 8
  letters (PONG, TETRIS, LEMMINGS ...), in six tries. Any letters count as a guess, and
  the tiles shrink to fit a long name. There's a daily retro game, the same for
  everyone, with its own streak and stats, and **Retro practice** for as many as you
  like. 168 names, from 1972 to 1999. Names only: no logos, pictures or music.
- **The celebration goes up to eight notes,** for a long retro name all in green.
- **BoxedWord's menu** has the two new buttons, and the stats are now under the tiles
  on the left, so everything fits.
- **How to play** explains the six-letter words and the retro game.
- **Your BoxedWord save carries on:** your stats and streak are kept. Today's daily word
  is a new six-letter one after you update. If you'd already finished today's
  five-letter word, it was counted, so the new one isn't counted again; if you'd only
  started it, the new one counts. A five-letter practice word is swapped for a new
  six-letter one.
- **For developers:** `tools/boxedword_retro.txt` (new) holds the retro game names, and
  `tools/make_boxedword_words.py` makes six-letter lists and the retro list (53 more
  six-letter fingerprints in `tools/boxedword_blocked.txt`). 32 more unit checks (the
  retro names, their daily order, any-letter guesses, marking names of every length,
  the retro streak, nothing counted twice, a 0.9 save carrying on, the tiles shrinking
  to fit). `tests/boxedword_check.gd` plays a retro game and retro practice, and
  `tests/layout_check.gd` checks eight- and four-letter retro boards fit. The tour
  takes the retro game's screenshots.
- Screenshots retaken with 0.10.0.

### 0.9.2

- **BoxedWord's "right place" tiles are green.** A letter in the right place is now a
  solid green tile (it was orange), and green on the letter wheel too.
- **A celebration for every letter in the right place:** as each tile turns green it
  plays a bright "ta-DA" with a sparkle, a note higher for each green in the row, so
  five greens build up to the win. It follows Homebrew Shelf's sound setting.
- **BoxedWord's "wrong place" tiles are easier to tell apart.** A letter that's in the
  word but somewhere else is now a light tile with a thick orange ring round the
  letter. Before, it was a mustard tile with a thin ring, which on a TV looked too like
  the orange "right place" tile. The letter wheel marks those letters the same way.
- **A key on BoxedWord's game screen**, always on show under the date: Right place,
  Wrong place, Not in the word, each next to its tile.
- **DONUT counts as a word now**, and so do about 200 other everyday second spellings
  (SNUCK, JELLO, NOSEY, AUNTY ...). The word lists come from SCOWL, which keeps those in
  separate lists of second spellings, and BoxedWord hadn't read them, so it said
  "DONUT isn't in the word list". They count as guesses in US and UK spelling, but are
  never the answer, so the daily words are the same as before. SCOWL's rarest spellings
  are still left out.
- **Daily words are numbered from 1 December 2026**, so 8 December is #8. Before, #1
  was 8 December, so a Batocera whose clock said 7 December showed "Daily word #0". A
  date before 1 December now just says "Daily word", with no number. Because the
  numbers moved, today's daily word is a new one after you update, even if you
  already played it on 0.9.0 or 0.9.1; your games played and won are kept.
- **For developers:** 13 more unit checks (the numbering from 1 December, the title
  with no number, the new tile colours, the key, the celebration sounds and the second
  spellings). `tools/make_boxedword_words.py` now also reads SCOWL's variant 1 and 2
  lists (up to size 80) for guesses. `tests/boxedword_check.gd` checks
  the key is on the game screen.
- Screenshots retaken with 0.9.2.

### 0.9.1

- **The Ports preview picture shows the game counts again.** In 0.9.0, Homebrew
  Shelf's preview picture in Batocera's Ports list (a picture of its shelf) said
  "loading ..." on every console's cartridge, because the picture was taken before the
  counts had come from Homebrew Hub. It's retaken with the counts showing. As with
  every new version, Homebrew Shelf puts the new picture in the Ports list the first
  time 0.9.1 starts.
- **No error in the log after an install** when Batocera's game-list service doesn't
  answer. The message ("Installed. Batocera will list it after Game Settings > Update
  Gamelists.") always showed, but it was handed the console's name with no gap to put
  it in, so an error was written to the log as well.
- **A safety net for the Ports entry.** If Batocera answers but doesn't take Homebrew
  Shelf's entry (its "No game added / updated"), Homebrew Shelf sends it again the next
  time it starts. Before, that answer counted as done, so the picture, name, date and
  players weren't tried again until the next version. (If Batocera doesn't answer at
  all, it already tried again next start.)
- **For developers:** the screenshot tour now waits until every console's count has
  loaded before it takes the shelf picture the Ports preview is made from (instead of
  a fixed 4 seconds), and stops with "TOUR FAILED" if any still says "loading ..."
  after 60 seconds. `tests/self_list_check.gd` checks the "No game added / updated"
  answer is tried again. 6 more unit checks.
- Screenshots retaken with 0.9.1.

### 0.9.0

- **BoxedWord, a word game built into Homebrew Shelf.** Guess the hidden five-letter
  word in six tries. Its oak cartridge is at the end of the third shelf, after the
  Arduboy and TIC-80, and shows your daily streak. See [BoxedWord](#boxedword).
  - **An 80s label maker for typing:** turn the cream letter wheel with the D-pad
    (Left and Right one letter, hold to keep turning; Up and Down five), and press A
    to stamp the letter at the pointer. It comes out as raised white letters on red
    label tape, in the row you're on and on a strip of tape coming out of the label
    maker. The wheel clicks, the stamp crunches, and the wheel's letters are marked
    like the tiles. B deletes, Start enters the word, Select goes to the menu (the
    game is kept). A USB keyboard works too.
  - **Marks with a shape as well as a colour:** a solid orange tile for the right
    place, a mustard tile with a ring for somewhere else, a dark tile for not in the
    word. Repeated letters are marked only as many times as the word has them.
  - **Daily word:** the same for everyone on the same day, worked out from the date, so
    it needs no internet; #1 is 8 December 2026. Streaks for days in a row.
  - **Practice:** as many words as you like.
  - **Options:** US or UK spelling (US at first), and hard mode. A change waits for
    your next word; the daily word is always spelt the same both ways. Sound follows
    Homebrew Shelf's X setting.
  - **Stats:** played, won, streak, best streak and how many tries your wins took.
    Everything is saved after every guess and kept through updates.
  - **Words from SCOWL** by Kevin Atkinson (licence in `licenses/SCOWL.txt`): 1,938
    everyday daily words, about 11,000 words to guess with, and never a rude or
    hurtful answer.
- **New wording,** on the start-up screen, under the shelf and in the Ports list:
  "Homebrew Shelf doesn't host anyone else's games. Every game belongs to its creator /
  developer and downloads straight from where they publish it." The Ports list
  description now says that BoxedWord comes with it.
- **For developers:** `tools/make_boxedword_words.py` (new) makes BoxedWord's words from
  SCOWL, leaving out the words fingerprinted in `tools/boxedword_blocked.txt`.
  `tests/boxedword_check.gd` (new) plays BoxedWord in the real app with controller and
  keyboard presses: its cartridge, turning, holding and stamping on the wheel, words
  that don't count, the spelling switch waiting for the next word, hard mode, a win,
  the stats, and everything kept after a restart (and a damaged save starting afresh).
  `tests/layout_check.gd` checks that BoxedWord's screens fit at their fullest.
  `--today=YYYY-MM-DD` sets BoxedWord's date. The tour now goes to the Arduboy past
  BoxedWord, and takes BoxedWord's screenshots. 42 more unit checks (marking, repeated
  letters, hard mode, the word lists, the daily word, spelling, streaks and saving).
- Screenshots retaken with 0.9.0.

### 0.8.2

- **No game pushes the screen wide any more.** A few TIC-80 games (ColorMix,
  CountNumbers, MathSplit, ShapeSum and Stringer) have a long licence, and its line
  couldn't wrap, so it stretched the whole screen past the edge of the TV, cutting off
  **GAMES ONLY** at the top and the licence itself. The licence line, under the TV and
  on a game's details screen, now wraps onto a second line, with the full credit kept,
  and so does the BIOS line on the details screen.
- **Install and Back always show on a game's details screen.** A long description
  could make the page taller than the screen and push the buttons off the bottom (Star
  Honor, GBAtris and Augury among others). Now a long description is cut short (ending
  "...") just enough for everything to fit. Nothing else on the page changes, and the
  full description still goes into Batocera's game list when you install the game.
- **Nothing can stretch a screen any more.** The words beside every TV (the games
  list, a game's details, updates, fan patches and installed games) now sit in a frame
  that keeps its size: if a line still doesn't fit, it is cut off at the frame's edge
  instead of pushing the screen wider or taller, so the TV, the buttons and the hints
  always stay where they belong. A game's picture can't stretch its TV either: big,
  tiny, very tall or very wide, it is scaled to fit inside the TV's screen.
- **Homebrew Shelf's Ports entry looks like a game's:** its preview picture is now its
  shelf (a picture of the app itself, like a game's screenshot), its wood-grain cover is
  the box art, and it gives the date of the version and 1 player, so neither says
  "Unknown". Saved as `ports/images/HomebrewShelf-image.png`, `HomebrewShelf-thumb.png`
  and `HomebrewShelf-marquee.png`; it updates itself the first time 0.8.2 starts.
- **For developers:** `tests/layout_check.gd` (new) shows every game on the GitHub list
  (and any Homebrew Hub games saved in a cache folder), plus made-up games with long
  names, licences and descriptions, in the games list and on the details screen of the
  real app, and checks that nothing is wider than the screen or runs off the bottom,
  that no real game's words are cut off, and that the TV is the same size for every
  game. It also puts pictures of every size and shape on the TVs (4000 x 3000, 64 x
  2000, 3000 x 40, 1 x 1, 160 x 144 and 1920 x 1080) and checks the TVs and screens
  don't change size. Run it with `xvfb-run` (heights need a display); `--shots=` saves
  pictures.
  `tests/make_art.gd --shelf=` makes the Ports preview picture from the tour's shelf.
  11 more unit checks.
- Screenshots retaken with 0.8.2.

### 0.8.1

- **Homebrew Shelf has its own cover in Ports.** Until now it showed in Batocera's
  Ports list with no picture. Now, when it starts from Ports, it adds its own cover
  (its logo on wood-grain, a row of cartridges on a shelf), its logo and a description
  to the Ports list, the same way it adds a game. The pictures are saved as
  `ports/images/HomebrewShelf-image.png` and `HomebrewShelf-marquee.png`. It does this
  once per version (so the description shows the version you have), and again if a
  picture has been deleted. If EmulationStation doesn't answer, it tries again the next
  time it starts.
- **A start-up picture:** while Homebrew Shelf loads, its logo shows on wood-grain
  (the same picture the start-up screen settles on), instead of a blank screen.
- **Drawn by the app itself:** both pictures are drawn with the app's own wood-grain,
  logo and colours; no outside pictures are used, and nothing is downloaded or sent.
- **For developers:** `tests/make_art.gd` remakes the pictures in `game/art/`;
  `tests/self_list_check.gd` checks the Ports entry end to end against a stand-in for
  EmulationStation's service (not from Ports, EmulationStation not answering, the first
  start, the next start, a deleted picture). 21 more unit checks.
- Screenshots retaken with 0.8.1.

### 0.8.0

- **A new console: TIC-80, with 42 games.** TIC-80 is a fantasy console, a made-up
  games machine that people make small games for, and Batocera plays its cartridges
  with its TIC-80 emulator, with no BIOS needed. Its cartridge stands beside the
  Arduboy on the third shelf. Games install into `/userdata/roms/tic80` as `.tic` files,
  with their picture and credit in Batocera's game list, like every other console.
- **Where they come from:** the maker's own GitHub project, or the maker's own upload on
  [tic80.com](https://tic80.com), TIC-80's cartridge site, when the maker states a
  licence that allows sharing it. The details screen and Batocera's game list say
  which, and so do Installed games and a broken download's report.
- **Covers from inside the cartridge:** a TIC-80 cartridge carries the picture its
  maker saved with it, and Homebrew Shelf reads it (a screen of colours, or a GIF
  picture in older cartridges) for the details screen and Batocera's game list. Nothing
  in the cartridge is run. 25 of the 42 games have one.
- **Checked like the rest of the list:** every game has a licence that allows sharing,
  every file is pinned (to an exact commit, or to a tic80.com address that includes its
  fingerprint) and must match its size and SHA-256 fingerprint. Every game is written in
  Lua (the only language Batocera's TIC-80 runs), plays with a controller, and plays on
  its own. Games that need a mouse or keyboard aren't included, nor are games that use
  other companies' characters or game names. Every game is listed in
  [docs/TIC80.md](docs/TIC80.md).
- **Never `surf.tic` or `console.tic`:** TIC-80 opens its cartridge browser for files
  with those names, so a game is never saved under them.
- **Request forms:** **Add a game** has TIC-80 as a console (from GitHub or tic80.com),
  and **Remove my game** covers games from tic80.com.
- **For developers:** `tools/make_tic80_list.py` makes the TIC-80 games from the
  hand-checked choice in `tools/tic80_games.json` (it downloads and checks each
  cartridge, and writes `docs/TIC80.md`). `tools/make_tic80_fixtures.py` makes nine
  test cartridges whose covers the app must read the same as Pillow does. 30 more unit
  checks; the live check installs a TIC-80 game from tic80.com with its cover; the
  screenshot tour visits the TIC-80 shelf and installs a TIC-80 game.
- Screenshots retaken with 0.8.0, and two new ones: TIC-80 games with a cover, and a
  TIC-80 game from tic80.com.

### 0.7.0

- **A new console: Arduboy, with 190 games.** The Arduboy is a credit-card-sized games
  console, and Batocera plays its games with the Arduous emulator. Its cartridge is on a
  new third shelf. Games install into `/userdata/roms/arduboy` as `.hex` files, with
  their picture and credit in Batocera's game list, like every other console.
- **Where they come from:** the author's own GitHub project, or, when the author
  doesn't publish the file there,
  [Erwin Ried's Arduboy Collection](https://github.com/eried/ArduboyCollection), the
  community archive of Arduboy games. The details screen and Batocera's game list say
  which, and so do Installed games and a broken download's report.
- **Checked like the rest of the list:** every game has a licence that allows sharing,
  every file is pinned to an exact commit and must match its size and SHA-256
  fingerprint, and each one was checked to be a real Arduboy program. Games that need
  the Arduboy FX chip aren't included (Batocera's emulator doesn't have one), nor are
  games that use other companies' characters or game names. Every game is listed in
  [docs/ARDUBOY.md](docs/ARDUBOY.md).
- **A shelf wall that scrolls.** The shelves now stand on a wall that scrolls up and
  down as you move between them, so there's room for more consoles. The top line says
  **More shelves below** (or above) when some are out of sight. The D-pad goes to the
  nearest cartridge on the shelf above or below.
- **Request forms:** **Add a game** has Arduboy as a console, and **Remove my game**
  covers games from the Arduboy Collection.
- **For developers:** `tools/make_arduboy_list.py` makes the Arduboy games from the
  hand-checked choice in `tools/arduboy_games.json` (it downloads and checks each file,
  and writes `docs/ARDUBOY.md`). 15 more unit checks, and the screenshot tour now visits
  the Arduboy shelf and installs an Arduboy game.
- Screenshots retaken with 0.7.0, and two new ones: the shelf wall scrolled down, and
  an Arduboy game.

### 0.6.1

- **No changes to the app itself.** Updating to it is safe and keeps your settings and
  games.
- **New versions now reach the Releases page by themselves.** GitHub runs the release
  build once a day as well as when the version changes, so a new version appears on the
  Releases page (and in **Updates**) within a day, with nobody having to start it.
  On days with no new version it changes nothing.
- **Tests:** the screenshot tour's made-up newer version is now always one newer than
  the app's own version. It was fixed at 0.6.1, so from 0.6.1 on the tour's Updates
  screen would have said "newest version" instead of showing an update.
- Screenshots retaken with 0.6.1.

### 0.6.0

- **Homebrew Shelf updates itself from GitHub.** Once a day it asks its Releases page
  for the newest version; when there's a newer one, the shelf says so and **Y** opens
  **Updates** with what's new. **Update now** downloads it with the loading screen on
  the TV, checks it against its SHA-256 fingerprint, swaps in only Homebrew Shelf's own
  files (settings and games are kept), and **Restart** opens the new version straight
  away. The launcher now starts Homebrew Shelf again after a Restart.
- **Every version is published on the Releases page,** with the Batocera zip and its
  `.sha256`, built and published by GitHub itself (`.github/workflows/release.yml`).
  0.6.0 is the first.
- **Slow connections are fine.** A download used to give up after 2 minutes in all, so a
  big Port on a slow connection failed with "took too long". Now there's no overall
  limit; it only stops when nothing has arrived for 30 seconds, and says so.
- **A Port you put in Ports yourself** (such as a hand-installed Rush of Power) is
  spotted before anything downloads: the TV keeps the game's picture instead of
  `?LOAD ERROR`, and the message says to delete its launcher (such as `RushOfPower.sh`)
  to let Homebrew Shelf install and update it, keeping its saves.
- **Messages sit under the TV,** in bigger letters, with the download bar, so the
  Install and Back buttons always fit on the screen. A very long message gets smaller
  letters rather than running off the screen. (The TV on a game's page is a little
  shorter to make room.) The same checks before downloading (space, folder, no game
  file) now all happen before the loading screen starts.
- **A download's progress always ends at 100%,** even for a file quick enough to finish
  between updates.
- **Tests:** `download_check.gd` (a slow download finishes, a stopped one gives up),
  `update_check.gd` (updating itself, end to end, including the launcher's Restart), and
  new unit checks (version numbers, GitHub's answer, swapping in files while the
  program runs, refusing a package with anything outside Homebrew Shelf's own folder).
  `tools/test_server.py` serves them locally. `live_check.gd` now picks ROM games
  only for its "installed file is the checked copy" check: Rush of Power, a Port, had
  become the first game on the list from `raw.githubusercontent.com`, and a Port installs
  a launcher and a folder rather than one file (Ports have their own check,
  `port_check.gd`).
- Screenshots retaken with 0.6.0, with new ones of Updates and of a Port put in Ports
  another way.

### 0.5.1

- **Tests only; the app itself is unchanged.** `port_check.gd`'s "no internet" check
  (no report offered when the site can't be reached) now skips itself when a proxy is
  in use (`HTTPS_PROXY`). Behind a proxy, the proxy answers for the unreachable test
  address with an error of its own, so the check failed there for the wrong reason.
  Without a proxy it runs as before, and passes.
- **Rush of Power is live:** its repository is now public at
  [github.com/yiddifliddo/rush-of-power](https://github.com/yiddifliddo/rush-of-power),
  so it downloads and installs from the Ports cartridge. All 10 downloads on the GitHub
  list pass `tools/check_github_list.py`, so the weekly check passes too.
- Screenshots retaken with 0.5.1.

### 0.5.0

- **A loading screen on the TV** while a game downloads, in the style of an 80s home
  computer: flickering border stripes, and a blue screen with `LOAD "<game>"`,
  `SEARCHING FOR`, `FOUND`, `LOADING` with a percentage and a bar, then `READY.`
  (`scripts/loading_screen.gd`, with its own dot font, `scripts/pixel_font.gd`).
  - It follows the real download, never shows more than has arrived, and waits at 90%
    when the size isn't known.
  - It lasts at least 1.5 seconds, so small games show it too.
  - A failed download shows `?LOAD ERROR`.
- **A floppy drive sound** while it loads: the drive starting, the motor whirring and
  the head clicking for as long as the download takes, then a clunk as it stops. It is
  made in code when the app starts (`scripts/floppy_sound.gd`; no recording is used).
  It is on at first; **X** on the shelf turns it off or on, the hint shows which, and
  the choice is remembered. `--mute` turns it off for one run.
- **Installed games shows where everything went:**
  - **Each game's files:** the game file and screenshot, a Port's launcher, game folder
    (its files counted together) and artwork, or a patched copy with your own game and
    the patch marked **kept**. Each has its full path and size.
  - **How much space** all the installs use, and the path from a PC on your network.
  - **MISSING:** a red tag on a game whose file has been deleted or moved since. Removing
    it tidies it off the list and removes whatever was left of it.
  - **After removing,** it says how much space was freed, and stays where you were in
    the list.
- **Report a broken download:**
  - **A QR code on the TV** when a download is broken: an error from the site (such as
    404), an empty or oversized download, a fingerprint that doesn't match, or a
    damaged Port package. Not for problems at your end, such as no internet.
  - **It opens the new Broken download form** (`.github/ISSUE_TEMPLATE/broken-download.yml`)
    on your phone, filled in with the game, its console, the error and the version.
    The QR code is only a picture: Homebrew Shelf sends nothing.
  - **The QR code maker is Homebrew Shelf's own** (`scripts/qr.gd`): byte mode, all
    four error correction levels, versions 1 to 40, and the best of the eight masks.
  - **A weekly check** (`.github/workflows/check-downloads.yml`) downloads everything
    on the GitHub list every Monday and opens (or updates) a **broken link** issue if
    anything fails. It can also be run by hand from the Actions tab.
- **Fixed:** `tools/check_github_list.py` refused any download over 16 MB, so it could
  never pass Rush of Power (29.8 MB). It now allows each file the size on the list.
- **Changed:** the network path on the empty Fan patches screen now comes from a shared
  helper (`Settings.share_path`), also used by Installed games.
- **Tests:**
  - `unit_checks.gd`: 137 checks (26 new). QR codes match 53 codes made by an
    independent library module for module (versions 1 to 36, all levels and masks); the
    report address and its form's boxes; the dot font's wrapping and reversed bar; the
    loading screen's pace (a tiny game takes 1.5 s, it never runs ahead of the download,
    and waits at 90% with no size); the drive sound (the same every time, loop points,
    never clipping, the loop joining without a click); install locations and sizes; and
    the network path.
  - `port_check.gd`: a fingerprint mismatch and a "not found" download offer the report;
    being offline doesn't.
  - `tour.gd`: the sound hint, the loading screen, a broken download's QR code, and
    Installed games with a missing game.
  - `tools/make_qr_fixtures.py` (new) makes the QR test file.

### 0.4.0

- **Fan patches**, a new plum cartridge at the end of the top shelf. Put BPS or UPS
  patches for games you already own in `/userdata/patches` (`\\BATOCERA\share\patches`)
  and Homebrew Shelf makes a separate patched copy. See [Fan patches](#fan-patches).
  - **BPS and UPS** are applied by Homebrew Shelf's own code (`scripts/patcher.gd`); no
    patching program is run. Every read is checked against the game's and the patch's
    length.
  - **Your game is found by its size and CRC32 fingerprint**, in seven consoles'
    folders, inside zips, and with or without a Super Nintendo copier header.
  - **Checked before and after:** the game must match the patch, and the result must
    match the fingerprint the patch records. The copy is written to a temporary file,
    checked again, then given its name.
  - **Your original is never changed.** The copy has its own name (such as
    `Example Quest [Translation].sfc`) and its own saves, and never overwrites a file
    that's already there.
  - **Added to Batocera's game list** straight away, with "Fan patch" as the developer
    and the disclaimer in the description. It can be removed from Fan patches or
    Installed games.
  - **Not used:** IPS patches (they can't be checked) and MSU-1 music patches.
  - **Safe if a patch changes:** a patch that changed after it was looked at isn't used.
  - **The cartridge** shows how many patches are in the folder and how many copies were
    made. Patched copies aren't counted as a console's installed games.
- **Tests:**
  - `unit_checks.gd`: 111 checks. New ones cover the CRC32 check value; applying every
    test patch (a BPS made by python-bps, a hand-made BPS using all four BPS actions
    including a copy that overlaps itself, a UPS); finding games in zips and with a
    copier header; the copy's name; refusing the wrong game, a patch that reaches past
    the end of the game, a damaged patch, IPS and MSU-1; and the screen's labels.
  - `patch_check.gd` (new): end to end with the installer. Four copies are made, match
    their fingerprints and are added to Batocera's list; the originals are unchanged;
    a copy isn't made twice; removing one leaves the original; a file already there is
    left alone; a patch changed since it was checked isn't used.
  - `tour.gd`: now visits Fan patches and makes a copy.
  - `tools/make_patch_fixtures.py` (new) makes the test files. Every test "game" is
    made-up bytes named "Example ..."; no real game is used.

### 0.3.1

- **A start-up screen.** An old TV switches on (a white line opens into the picture),
  the sunset stripes slide in, the logo drops onto a wood-grain panel, and the version
  and disclaimer appear. It takes about 2.5 seconds and any button skips it. On the
  very first launch it waits for **A**; after that it moves on by itself. Hotkey + Start
  still quits while it shows.
- **The disclaimer, everywhere it matters:** "Homebrew Shelf doesn't host any games.
  Every game belongs to its creator / developer."
  - **Start-up screen:** the full disclaimer.
  - **Shelf:** along the bottom, brighter than before.
  - **Each game's details screen:** "Homebrew Shelf doesn't host this game. It belongs
    to *developer*."
  - **Batocera's game list:** each installed game's description ends "Not hosted by
    Homebrew Shelf. This game belongs to *developer*."
  - **This README** (at the top) and **the request forms**.
- **Request forms** on the Issues page: **Add a game** (labelled *needs review*;
  nothing is added until it is checked) and **Remove my game** (labelled *removal
  request*, handled first). Blank issues are off, and Homebrew Hub's consoles link to
  Homebrew Hub's own databases. See [Request a game](#request-a-game-or-remove-yours).
- **Rush of Power** now points at its renamed repository, `yiddifliddo/rush-of-power`.
- **Details screen:** long descriptions are cut at a word (at about 420 characters), so
  the credit and disclaimer always fit. Batocera's game list still gets the whole
  description.
- **Test data:** one Game Boy Color entry in the saved Homebrew Hub answer was swapped
  for another real one (*Potion Panic* by DevEd).
- **Tests:**
  - `unit_checks.gd`: 86 checks. New ones cover the disclaimer on the details screen,
    in Batocera's game list and on the start-up screen, "its creator / developer" when
    no developer is named, and remembering that the notice was accepted.
  - `intro_check.gd` (new): with the real app, the first launch waits for A (the D-pad
    and B don't skip it, and nothing moves behind it), A is remembered, later launches
    move on by themselves, and any button skips it.
  - `tour.gd`: starts from a first launch and photographs the TV switching on and the
    disclaimer.

### 0.3.0

- **Ports: whole PC games, not just ROMs.** A new **Ports** cartridge on the bottom
  shelf installs games into Batocera's Ports folder (see [Ports](#ports)).
  - **Checked:** the package must match its size and SHA-256 fingerprint, and every
    file in it must belong in the Ports folder, before anything is unpacked.
  - **Ready to play:** the launcher and the game's program are made runnable, and the
    game's own image, marquee, thumbnail and manual go into Batocera's game list.
  - **Careful:** a Port installed some other way is never overwritten, and uninstalling
    keeps the game's own saves and settings.
- **Rush of Power on the GitHub list.** A Cold War strategy game by Yiddifliddi, the
  first Port (Ports, version 0.3.4, pinned to its commit).
- **BIOS status.** Each console's list and each game's details show whether a BIOS is
  needed and, on Batocera, whether yours is there, using Batocera's own BIOS check (see
  [BIOS status](#bios-status)).
- **Fix:** a cartridge with one game said "1 games"; it now says "1 game".
- **Tests:**
  - `unit_checks.gd`: 80 checks. New ones cover:
    - Port list rules (unsafe names, a missing launcher, a package that isn't a zip,
      too big unpacked);
    - unpacking: files outside the Ports folders, `..` and absolute paths are refused,
      programs are made runnable, artwork is found, and saves survive uninstalling;
    - reading Batocera's BIOS report, and what each console shows;
    - Rush of Power on the shipped list.
  - `port_check.gd` (new): installs Rush of Power's real 30 MB package end to end,
    checks it was registered and runnable, removes it keeping a save, refuses to
    overwrite a hand-installed copy, and refuses a package with the wrong fingerprint.
  - `tour.gd`: visits the Ports cartridge, its list and Rush of Power's details.

### 0.2.0

- **Three more consoles: Super Nintendo, Mega Drive and Master System.** Their games
  come from [the GitHub list](#the-github-list): 9 games, from 9 authors' own GitHub
  projects.
  - **Hand-checked:** 33 GitHub projects were checked, and the 9 that are original,
    finished and openly licensed made the list. Games left out included remakes that
    reuse another game's name or graphics, early tests, and projects with no licence.
  - **Shipped with the app** in `game/data/github_games.json`, so browsing these
    consoles is instant and works offline.
- **Checked downloads.** Each GitHub-list file is saved to a temporary place first,
  then checked for size and SHA-256 fingerprint. Only a match goes into the ROM folder.
  A game inside a zip is taken out and checked against its own fingerprint.
- **Two shelves.** Homebrew Hub's consoles are on the top shelf; the GitHub consoles
  and "Installed games" are on the bottom one. The D-pad moves between them like a grid.
- **Credits:** a GitHub game's details screen and its Batocera description name the
  author's project. The installed list shows console names ("Mega Drive", not
  "MEGADRIVE").
- **Errors** name the site that failed, Homebrew Hub or GitHub.
- **New tool:** `tools/check_github_list.py` downloads every game on the list and checks
  it, to catch moved links before a release.
- **Tests:**
  - `unit_checks.gd`: 54 checks. New ones cover:
    - the list rules (10 bad entries refused), paging and A-to-Z sorting;
    - the folders for `.sfc`, `.md` and `.bin`;
    - checking fingerprints, and taking a game out of a zip;
    - checking the shipped list itself.
  - `live_check.gd`: installs and removes Super Sudoku (a committed file) and Dragon
    Blaster (from a zipped release), and checks that a download with the wrong
    fingerprint is refused, leaving nothing behind.
  - `tour.gd`: visits the Mega Drive cartridge and installs KleleAtoms MD from its
    GitHub release.

### 0.1.1

- **A new look: a 1970s wood-grain games console.**
  - **Case:** a walnut wood-grain header with the "Homebrew Shelf" logo in cream over
    sunset stripes (mustard, orange, rust and brown), and a plate naming the screen
    you're on.
  - **Shelf:** the consoles are cartridges on a wooden shelf. The one you're on lifts
    up and glows orange. "Installed games" is the green cartridge at the end.
  - **TV:** game screenshots show on a little wood-grain TV with knobs. It reads
    "TUNING IN ..." while a picture loads and "NO PICTURE" when there isn't one.
  - **Controls:** chunky switch-style buttons light up orange when chosen, the download
    bar fills with the sunset stripes, and the buttons each screen uses are always shown
    along the bottom.
  - **Finish:** faint TV scanlines and darker corners.
- **Games only:** lists now show games only, leaving out demos, tools and music. **X**
  switches to everything and back. Homebrew Hub does the filtering, so every page still
  holds 10 games. The shelf counts games: Game Boy 689, Game Boy Color 249, Game Boy
  Advance 242 and NES 24.
- **Fonts:** Shrikhand (logo), Righteous (headings and buttons) and Nunito (text), with
  their licences in `licenses/` and in the package.
- **Fixes:** "1 games" now reads "1 game", and long folder paths wrap instead of running
  off the screen.
- **Tests:**
  - `unit_checks.gd`: 24 checks, including the games-only address.
  - `live_check.gd`: also checks the games-only counts and pages, and now installs a
    game rather than a tool.
  - `tour.gd`: moves along the shelf with D-pad left / right and photographs the
    "Everything" view.

### 0.1.0 (first version)

- **The app:** a Godot 4.7.1 Batocera Port with four controller screens:
  - the shelf, with live game counts per console;
  - a console's games, 10 to a page with a screenshot preview, sorted newest first or
    A to Z;
  - a game's details: author, date, tags, licence, description, website, and
    Install / Uninstall with a progress bar;
  - installed games, with removal.
- **Homebrew Hub client:** pages of 10, a 24-hour cache, one request at a time, a
  `HomebrewShelf/<version>` User-Agent, and the system's HTTPS proxy when there is one.
- **Installer:**
  - **Picking the file:** it chooses the ROM, never a source archive or a manual, and
    maps it to the right Batocera folder (`.cgb` is saved as `.gbc`).
  - **Space:** it checks there are at least 64 MB free.
  - **Downloading:** each download is saved first as `.part`, and the finished file
    replaces it.
  - **Artwork and game list:** it saves a screenshot to `images/` and registers the
    game through EmulationStation's local service (`/addgames`, `/removegames`).
  - **Records:** installs are kept in `installed.json`, for clean uninstalling.
- **Batocera launcher:** `HomebrewShelf.sh`, with the app in `.data/HomebrewShelf/`.
- **Tests:**
  - `unit_checks.gd`: 23 checks on real Homebrew Hub answers.
  - `live_check.gd`: installs and removes a real NES game.
  - `tour.gd`: screenshots of every screen.
- **Docs:** this README, `docs/DEVLOG.md`, and `docs/PERMISSIONS.md` with draft
  messages.
