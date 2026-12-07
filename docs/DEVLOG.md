# Homebrew Shelf - development log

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
