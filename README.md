# Homebrew Shelf

**Free homebrew games for Batocera, downloaded straight from their makers.**

Version 0.1.0 · a Batocera Port (PC, x86_64) · controller-first · MIT licence · created by
Yiddifliddi

Homebrew Shelf lets you browse new games made by today's homebrew developers for classic
consoles, on your TV, with a controller. Pick a game and it is downloaded into the right
Batocera ROM folder and added to Batocera's game list, with its author, description and
screenshot.

- **Consoles in 0.1.0:** Game Boy, Game Boy Color, Game Boy Advance and NES, about 1,650
  games, from [Homebrew Hub](https://hh.gbdev.io), the community archive run by the
  gbdev community.
- **Nothing is hosted by Homebrew Shelf.** Each game downloads from where its source
  publishes it.
- **Every game belongs to its author.** The app shows who made it and its licence
  ("Not stated" when the author gave none). The same credit goes into Batocera's game
  list.
- **No BIOS files and no commercial games,** ever.

| | |
|---|---|
| ![The shelf](docs/screenshots/shelf.png) | ![A console's games](docs/screenshots/list.png) |
| ![A game's details](docs/screenshots/details.png) | ![Installed](docs/screenshots/installed.png) |

## Install on Batocera

1. **Download** `HomebrewShelf-v0.1.0-batocera.zip` and unzip it. It contains
   `HomebrewShelf.sh` and the hidden folder `.data/HomebrewShelf/`.
2. **Copy both** into Batocera's `ports` folder: `\\BATOCERA\share\roms\ports\` over the
   network, or `/userdata/roms/ports/` on the machine. This is the layout Batocera's wiki
   recommends for Ports.
3. **On Batocera:** go to **Main Menu > Game Settings > Update Gamelists**, then start
   **HomebrewShelf** from **Ports**.

Batocera needs an internet connection for browsing and downloading.

## Using it

- **The shelf:** pick a console. Each shows how many games it has and how many you have
  installed.
- **A console's games:** 10 to a page, with a screenshot and details of the game you're
  on.
  - **LB / RB:** turn the page.
  - **Y:** switch between newest first and A to Z.
  - **A:** open a game.
- **A game:**
  - **Install:** downloads it into `/userdata/roms/<console>/`, saves a screenshot to
    `images/`, and adds it to Batocera's game list straight away.
  - **Uninstall:** removes the game again.
- **Installed games:** every game Homebrew Shelf has installed. Press A twice to remove
  one.
- **Quit:** Hotkey (Select) + Start.

| Console | Folder |
|---|---|
| Game Boy | `/userdata/roms/gb` |
| Game Boy Color | `/userdata/roms/gbc` (`.cgb` files are saved as `.gbc`) |
| Game Boy Advance | `/userdata/roms/gba` |
| NES | `/userdata/roms/nes` |

## Privacy and network use

- **Homebrew Hub** (`hh3.gbdev.io`): game listings are fetched a page at a time and
  cached on the device for 24 hours. Files are downloaded only when you choose Install.
  Requests identify themselves as `HomebrewShelf/<version>`.
- **EmulationStation's local service** (`127.0.0.1:1234`): used to add and remove
  games. It never leaves the machine.
- **Nothing else:** no accounts, no tracking, no analytics.

## Troubleshooting

- **"No internet connection":** check Batocera's network settings, then try again (A).
- **A game doesn't appear in Batocera:** run **Game Settings > Update Gamelists**.
- **The app doesn't start:** Batocera writes the reason to
  `/userdata/system/logs/es_launch_stderr.log`.
- **Its own files:** settings, the cache and the list of installed games are in
  `/userdata/roms/ports/.data/HomebrewShelf/userdata/`.

## For developers

```bash
tools/build_linux.sh            # checks, export, package -> build/HomebrewShelf-v<version>-batocera.zip
godot --headless --path game --script res://tests/unit_checks.gd                                    # catalogue rules (offline)
godot --headless --path game --script res://tests/live_check.gd -- --roms=/tmp/roms --es=<mock url>  # real Homebrew Hub
godot --path game -- --tour=/tmp/shots --roms=/tmp/roms --es=<mock url>                              # screenshot tour
```

`--roms=` and `--es=` point the app at another ROM folder and EmulationStation service.
`HBS_CA_FILE` adds trusted certificates on networks that inspect TLS. The full story of
each version is in [docs/DEVLOG.md](docs/DEVLOG.md). The messages asking Homebrew Hub and
authors for permission are in [docs/PERMISSIONS.md](docs/PERMISSIONS.md).

## Credits and licence

- **Homebrew Shelf:** © 2026 Yiddifliddi, under the MIT licence (see `LICENSE`).
- **Games and screenshots:** belong to their authors. Homebrew Shelf only fetches them
  from Homebrew Hub on your behalf.
- **[Homebrew Hub](https://github.com/gbdev/homebrewhub):** run by the gbdev community.
  Its databases are [gbdev/database](https://github.com/gbdev/database),
  [gbadev-org/games](https://github.com/gbadev-org/games) and
  [nesdev-org/homebrew-db](https://github.com/nesdev-org/homebrew-db).
- **Engine:** [Godot Engine](https://godotengine.org) 4.7.1, MIT licence (see
  `licenses/`).

## Changes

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
