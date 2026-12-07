# Homebrew Shelf

**Free homebrew games for Batocera, downloaded straight from their makers.**

Version 0.2.0 · a Batocera Port (PC, x86_64) · controller-first · MIT licence · created by
Yiddifliddi

Homebrew Shelf lets you browse new games made by today's homebrew developers for classic
consoles, on your TV, with a controller. Pick a game and it is downloaded into the right
Batocera ROM folder and added to Batocera's game list, with its author, description and
screenshot.

It looks like a 1970s wood-grain games console: each console is a cartridge on a wooden
shelf, and each game's screenshot shows on a little wood-grain TV.

- **Consoles in 0.2.0:**
  - **Top shelf:** Game Boy, Game Boy Color, Game Boy Advance and NES, about 1,200 games
    (about 1,650 entries if you count demos, tools and music), from
    [Homebrew Hub](https://hh.gbdev.io), the community archive run by the gbdev
    community.
  - **Bottom shelf:** Super Nintendo, Mega Drive and Master System, 9 hand-checked games
    from their authors' own GitHub projects (see [the list](#the-github-list)).
- **Nothing is hosted by Homebrew Shelf.** Each game downloads from where its source
  publishes it.
- **Checked downloads.** Every game from the GitHub list must match the exact size and
  SHA-256 fingerprint recorded when it was checked, or it is not installed.
- **Every game belongs to its author.** The app shows who made it and its licence
  ("Not stated" when the author gave none). The same credit goes into Batocera's game
  list.
- **No BIOS files and no commercial games,** ever.

| | |
|---|---|
| ![The shelf](docs/screenshots/shelf.png) | ![A console's games](docs/screenshots/list.png) |
| ![A game's details](docs/screenshots/details.png) | ![Mega Drive games from GitHub](docs/screenshots/github.png) |
| ![Installed](docs/screenshots/installed.png) | |

## Install on Batocera

1. **Download** `HomebrewShelf-v0.2.0-batocera.zip` and unzip it. It contains
   `HomebrewShelf.sh` and the hidden folder `.data/HomebrewShelf/`.
2. **Copy both** into Batocera's `ports` folder: `\\BATOCERA\share\roms\ports\` over the
   network, or `/userdata/roms/ports/` on the machine. This is the layout Batocera's wiki
   recommends for Ports.
3. **On Batocera:** go to **Main Menu > Game Settings > Update Gamelists**, then start
   **HomebrewShelf** from **Ports**.

Batocera needs an internet connection for browsing and downloading.

## Using it

- **The shelf:** each console is a cartridge, on two shelves. The **D-pad** picks one
  and **A** opens it. Each cartridge shows how many games it has and how many you have
  installed.
- **A console's games:** 10 to a page. The game you're on shows on the TV, with its
  author, type and licence underneath.
  - **D-pad up / down:** move through the list.
  - **LB / RB:** turn the page.
  - **Y:** switch between newest first and A to Z.
  - **X:** switch between games only (the default) and everything, including demos,
    tools and music.
  - **A:** open a game.
  - **B:** back to the shelf.
- **A game:**
  - **Install:** downloads it into `/userdata/roms/<console>/`, saves a screenshot to
    `images/`, and adds it to Batocera's game list straight away.
  - **Uninstall:** removes the game again.
- **Installed games:** the green cartridge at the end of the bottom shelf. Every game Homebrew
  Shelf has installed; press A twice to remove one.
- **Quit:** Hotkey (Select) + Start.

The buttons each screen uses are always shown along the bottom.

| Console | Folder |
|---|---|
| Game Boy | `/userdata/roms/gb` |
| Game Boy Color | `/userdata/roms/gbc` (`.cgb` files are saved as `.gbc`) |
| Game Boy Advance | `/userdata/roms/gba` |
| NES | `/userdata/roms/nes` |
| Super Nintendo | `/userdata/roms/snes` |
| Mega Drive | `/userdata/roms/megadrive` |
| Master System | `/userdata/roms/mastersystem` |

Games that come in a zip file are taken out of it, so Batocera gets just the game.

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

The list is `game/data/github_games.json`. To add a game, give it the same fields as the
others, then run `python3 tools/check_github_list.py`: it downloads every file and
checks it against the list.

## Privacy and network use

- **Homebrew Hub** (`hh3.gbdev.io`): game listings are fetched a page at a time and
  cached on the device for 24 hours. Files are downloaded only when you choose Install.
  Requests identify themselves as `HomebrewShelf/<version>`.
- **GitHub** (`raw.githubusercontent.com`, and `github.com`, which sends release
  downloads on to `release-assets.githubusercontent.com`): only when you look at a
  Super Nintendo, Mega Drive or Master System game's picture, or choose Install. The
  list of these games comes with the app, so browsing them needs no internet.
- **EmulationStation's local service** (`127.0.0.1:1234`): used to add and remove
  games. It never leaves the machine.
- **Nothing else:** no accounts, no tracking, no analytics.

## Troubleshooting

- **"No internet connection":** check Batocera's network settings, then try again (A).
- **"The download didn't match the checked copy":** the file on GitHub has changed
  since the list was made, so it was not installed. A newer Homebrew Shelf will have an
  updated list.
- **A game doesn't appear in Batocera:** run **Game Settings > Update Gamelists**.
- **The app doesn't start:** Batocera writes the reason to
  `/userdata/system/logs/es_launch_stderr.log`.
- **Its own files:** settings, the cache and the list of installed games are in
  `/userdata/roms/ports/.data/HomebrewShelf/userdata/`.

## For developers

```bash
tools/build_linux.sh            # checks, export, package -> build/HomebrewShelf-v<version>-batocera.zip
python3 tools/check_github_list.py                                                                   # every GitHub-list download
godot --headless --path game --script res://tests/unit_checks.gd                                    # catalogue rules (offline)
godot --headless --path game --script res://tests/live_check.gd -- --roms=/tmp/roms --es=<mock url>  # real Homebrew Hub and GitHub
godot --path game -- --tour=/tmp/shots --roms=/tmp/roms --es=<mock url>                              # screenshot tour
```

`--roms=` and `--es=` point the app at another ROM folder and EmulationStation service.
`HBS_CA_FILE` adds trusted certificates on networks that inspect TLS. The full story of
each version is in [docs/DEVLOG.md](docs/DEVLOG.md). The messages asking Homebrew Hub and
authors for permission are in [docs/PERMISSIONS.md](docs/PERMISSIONS.md).

## Credits and licence

- **Homebrew Shelf:** © 2026 Yiddifliddi, under the MIT licence (see `LICENSE`).
- **Games and screenshots:** belong to their authors. Homebrew Shelf only fetches them
  from Homebrew Hub, or from the authors' own GitHub projects, on your behalf.
- **[Homebrew Hub](https://github.com/gbdev/homebrewhub):** run by the gbdev community.
  Its databases are [gbdev/database](https://github.com/gbdev/database),
  [gbadev-org/games](https://github.com/gbadev-org/games) and
  [nesdev-org/homebrew-db](https://github.com/nesdev-org/homebrew-db).
- **Engine:** [Godot Engine](https://godotengine.org) 4.7.1, MIT licence (see
  `licenses/`).
- **Fonts:** [Shrikhand](https://fonts.google.com/specimen/Shrikhand) by Jonny Pinhorn,
  [Righteous](https://fonts.google.com/specimen/Righteous) by Astigmatic and
  [Nunito](https://fonts.google.com/specimen/Nunito) by Vernon Adams and the Nunito
  Project Authors, all under the SIL Open Font License 1.1 (see `licenses/`).

## Changes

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
