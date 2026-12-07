# Homebrew Shelf - development log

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
