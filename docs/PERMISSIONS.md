# Homebrew Shelf - permissions and outreach

Homebrew Shelf never hosts games. It downloads each game from the place that already
publishes it, and shows the author, licence and source in the app and in Batocera's
game list. Even so, the people behind those sources should know about the app and
agree to it. This file holds the messages to send and a record of the answers.

## 1. Homebrew Hub maintainers (gbdev)

**Where to send it:** a new issue on <https://github.com/gbdev/homebrewhub/issues>, or
the gbdev Discord (linked from <https://gbdev.io>).

> **Subject: Homebrew Shelf - a Batocera front-end for Homebrew Hub (asking before release)**
>
> Hi! I'm Yiddifliddi. I'm building **Homebrew Shelf**, a free, open-source (MIT) app for
> [Batocera](https://batocera.org) that lets people browse Homebrew Hub on their TV with
> a controller and install games into the right ROM folder. Before releasing it I'd like
> to check that you're happy with how it uses Homebrew Hub.
>
> **How it uses the API:**
>
> - **Listings:** `/api/search?platform=…&page=…&page_elements=10`, one page at a time
>   as the user browses, with `sort=title&order=asc` for A to Z.
> - **Downloads:** files straight from `/static/<database>/entries/<slug>/<file>`, only
>   when the user chooses Install. Nothing is mirrored or rehosted.
> - **Caching:** every answer is cached on the device for 24 hours, and only one
>   request runs at a time.
> - **User-Agent:** requests are sent as `HomebrewShelf/<version>`, so you can spot
>   them.
> - **Credit:** each installed game's description in Batocera says who made it, its
>   licence (or "Not stated"), and "From Homebrew Hub (hh.gbdev.io)". The app's home
>   screen credits Homebrew Hub too.
>
> **Questions:**
>
> 1. Is this use OK with you? Is there a request rate or a time of day you'd rather we
>    stayed within?
> 2. Should apps use `hh3.gbdev.io` or another host as the stable base URL?
> 3. Would you like particular wording or a link for the credit?
>
> **A small heads-up:** `API.md` seems to be a little out of date. `/api/all` returns
> 404. Sorting works with `sort` and `order`, not `order_by` and `sort`. Files are
> served from `/static/…` rather than `/api/entry/<slug>/<file>`. I'm happy to send a
> pull request updating it.
>
> Thanks for running such a great archive!
> Yiddifliddi

## 2. Homebrew authors (curated consoles, from version 0.2)

**For:** games that are not on Homebrew Hub, such as SNES, Mega Drive, Master System
and Arduboy titles. Send it through the author's preferred contact
(itch.io page, website, Discord or email from their site).

> **Subject: Listing <GAME> in Homebrew Shelf (free Batocera app) - may I?**
>
> Hi <AUTHOR>,
>
> I'm Yiddifliddi, and I'm making **Homebrew Shelf**, a free, open-source app for
> Batocera that helps people find and install homebrew games on their TV. I'd love to
> include **<GAME>**.
>
> **What it would do:**
>
> - **Credit:** show <GAME> with your name, your description and a link to your page.
> - **Download:** only if you agree, download it directly from **your own** download
>   link when someone chooses Install. Homebrew Shelf never hosts or mirrors files.
> - **Where it goes:** the game is put in Batocera's <CONSOLE> folder, with your name
>   and a link in its description.
>
> **Your choice:**
>
> - **A.** Yes, list it and allow direct downloads from this link: <URL>
> - **B.** List it, but only send people to my page (no direct download).
> - **C.** Please don't list it.
>
> You can change your mind at any time and I'll update or remove the listing straight
> away. Thank you for making <GAME>!
>
> Yiddifliddi

## 3. Erwin Ried (Arduboy Collection, from version 0.7)

**Where to send it:** a new issue on <https://github.com/eried/ArduboyCollection/issues>,
or a message to Erwin (eried) on the Arduboy community forum
(<https://community.arduboy.com>).

> **Subject: Homebrew Shelf - a Batocera app that downloads from the Arduboy Collection (is this OK?)**
>
> Hi Erwin! I'm Yiddifliddi. I make **Homebrew Shelf**, a free, open-source (MIT) app
> for [Batocera](https://batocera.org) that lets people find and install homebrew games
> on their TV with a controller. Version 0.7 adds an Arduboy shelf, and I'd like to
> check that you're happy with how it uses your collection.
>
> **How it uses the collection:**
>
> - **Only games with an open licence:** 77 games from the collection whose licence
>   (as stated in `repo.json` or the author's repository) allows sharing. Games marked
>   "Proprietary" or "Unspecified", games that need the FX chip, and games that use
>   other companies' characters or names are left out.
> - **Downloads:** each `.hex` is downloaded from `raw.githubusercontent.com`, pinned
>   to commit `42baf168715119bb450591e0e5739665f50e8b58`, only when someone chooses
>   Install, and checked against its SHA-256 fingerprint. Nothing is mirrored or
>   rehosted. When the author publishes the file on their own GitHub project, the app
>   downloads it from there instead.
> - **Credit:** each game shows its author and licence, and "From Erwin Ried's Arduboy
>   Collection (github.com/eried/ArduboyCollection)", in the app and in Batocera's game
>   list.
> - **Removal:** anyone can ask for a game to be taken off through the app's
>   **Remove my game** form, and it comes off in the next version.
>
> **Questions:**
>
> 1. Is this use OK with you?
> 2. Would you rather apps used a different address, or pinned a different commit?
> 3. Would you like particular wording or a link for the credit?
>
> Thank you for keeping such a great archive!
> Yiddifliddi

## 4. TEAM a.r.g. (a courtesy note, from version 0.7)

**Why:** TEAM a.r.g.'s games are under the MIT licence, but their site says "the
pixel-art sometimes has a different License". Homebrew Shelf downloads 13 of their games
from their own GitHub projects and shows each game's banner, so it's polite to check.

**Where to send it:** their site <https://t-arg.github.io/>, or an issue on one of their
game projects on <https://github.com/T-arg>.

> **Subject: Homebrew Shelf lists 13 TEAM a.r.g. games - is that OK?**
>
> Hi TEAM a.r.g.! I'm Yiddifliddi, and I make **Homebrew Shelf**, a free, open-source
> app for Batocera that helps people find and install homebrew games on their TV.
> Version 0.7 adds an Arduboy shelf, with 13 of your games: Blob Attack, Dice of Fate,
> Epic Crates Of Mass Destruction, Escaper Droid, Fantasy Rampage, Mystic Balloon,
> Reverse Mermaid Hockey, Shadow Runner, Sirène, Trolly Fish, Virus LQP-79, Why Did the
> Chicken Cross the Road and Yum Yum.
>
> - **Downloads:** each game's `.hex` comes straight from your own GitHub project,
>   pinned to a commit and checked against its fingerprint, only when someone chooses
>   Install. Nothing is hosted by Homebrew Shelf.
> - **Credit:** each game shows "TEAM a.r.g.", its MIT licence and a link to your
>   project, in the app and in Batocera's game list, with the game's banner from your
>   project as its picture.
>
> Your site says the pixel art sometimes has a different licence. Are you happy for the
> games and their banners to be shown this way? If you'd rather any game, or its
> picture, wasn't listed, I'll take it off in the next version.
>
> Thank you for so many great games!
> Yiddifliddi

## 5. Asking makers whose games state no licence

**For:** free games that could be added later, but whose makers haven't stated a
licence, so they can't be shared without asking. Send the message below through the contact
in the tables (the GitHub project's issues, the itch.io page or the tic80.com page).
A game is only added once its maker has said yes in writing (an issue or reply that
can be linked in the record below), and it still has to pass the list's checks.

> **Subject: Could Homebrew Shelf list <GAME>? (free Batocera app)**
>
> Hi <MAKER>,
>
> I'm Yiddifliddi, and I make **Homebrew Shelf**, a free, open-source app for Batocera
> that helps people find and install homebrew games on their TV. I'd love to include
> **<GAME>** on its <CONSOLE> shelf.
>
> I couldn't find a licence for it, so I'm asking first. **What it would do:**
>
> - **Credit:** show <GAME> with your name, your description and a link to your page.
> - **Download:** straight from your own download link (<URL>), only when someone
>   chooses Install, and checked against a fingerprint. Homebrew Shelf never hosts or
>   mirrors files.
>
> **Your choice:**
>
> - **A.** Yes, list it and allow direct downloads from that link. (Adding a licence
>   file, such as MIT or CC BY 4.0, to the project would make this clear for everyone.)
> - **B.** List it, but only send people to my page (no direct download).
> - **C.** Please don't list it.
>
> You can change your mind at any time and I'll update or remove the listing straight
> away. Thank you for making <GAME>!
>
> Yiddifliddi

**Who to ask** (from the research for versions 0.7 to 0.9: free downloads with no
licence stated, leaving out games that use other companies' characters or names):

#### Arduboy (64)

| Game | Maker | Where | Asked | Answer |
|---|---|---|---|---|
| Arduventure | TEAM a.r.g. | https://github.com/T-arg/ID-46-Arduventure | not yet | - |
| DogFight | Press Play On Tape | https://github.com/Press-Play-On-Tape/DogFight | not yet | - |
| Flipper | Press Play On Tape | https://github.com/Press-Play-On-Tape/Flipper | not yet | - |
| Maze of Gold | Press Play On Tape | https://github.com/Press-Play-On-Tape/MazeOfGold | not yet | - |
| MicroTowers | hartmann1301 | https://github.com/hartmann1301/MicroTowers | not yet | - |
| Tic Tac Toe 3D | Press Play On Tape | https://github.com/Press-Play-On-Tape/TicTacToe3D | not yet | - |
| 101 Starships | Zoglu | http://gamebuino.com/forum/viewtopic.php?f=17&t=1231 | not yet | - |
| 2048 | Yuki | http://gadgetr.seesaa.net/article/t2048.html | not yet | - |
| Arcodia | Mike McRoberts (TheArduinoGuy) | https://community.arduboy.com/t/arcodia-a-zx-spectrum-port/2958 | not yet | - |
| Ardletics | Ignacio Viña (igvina) | https://community.arduboy.com/t/ardletics-athletics-for-arduboy/2377 | not yet | - |
| Ardu Turf Masters | Fernando Jerez (ferjerez) | https://github.com/ArduboyCollection/Ardu-Turf-Masters | not yet | - |
| ArduBall | 2BarrelShotgun | https://community.arduboy.com/t/arduball-a-simple-but-difficult-basketball-game/4479 | not yet | - |
| Arduboy Says | Slade1972 | https://community.arduboy.com/t/arduboy-says-a-simon-clone/2900 | not yet | - |
| ArduBOYNG | Troubadixx | https://community.arduboy.com/t/arduboyng-a-simple-pong-inspired-game-by-an-arduboy-noob/2290 | not yet | - |
| ArduIndy | JacosteCode | https://github.com/ArduboyCollection/ArduIndy | not yet | - |
| Arduminer | Bergasms | http://www.bergasms.com/arduboy/Arduminer.html | not yet | - |
| Arduslide | gooberdlx | https://community.arduboy.com/t/arduslide-simple-tile-slide-game/ | not yet | - |
| Ardynia | city41 | https://community.arduboy.com/t/ardynia-a-zelda-style-adventure/6336 | not yet | - |
| ARtillery | bergasms | http://www.bergasms.com/arduboy/Artillery.html | not yet | - |
| Atomic Puzzle Pack | atomic-salamander | https://github.com/ArduboyCollection/puzzle_pack | not yet | - |
| Biddy Watering | MyNamesQi | https://github.com/MyNamesQi/biddy_watering_demo.git | not yet | - |
| BigBlackBox | STUDIOCRAFTapps | http://gamebuino.com/forum/viewtopic.php?f=17&t=3555 | not yet | - |
| BiriBiriBeat | shiyouganai | https://community.arduboy.com/t/biribiribeat-a-miniature-rhythm-game-for-arduboy/8560 | not yet | - |
| Cascade Path | arduboychris | https://community.arduboy.com/t/cascade-path-wagon-train/1258 | not yet | - |
| Chicken Launcher | crait | http://www.crait.net/arduboy/ | not yet | - |
| CowBro | GERD (Trevor Ancona) | https://community.arduboy.com/t/cowbro-a-fast-paced-action-game/2450 | not yet | - |
| Crabator | Aurelien Rodot | http://gamebuino.com/forum/viewtopic.php?f=17&t=958 | not yet | - |
| Deep Dish Nine | fentonc | https://community.arduboy.com/t/deep-dish-nine-a-game-of-pizza-delivery-and-orbital-mechanics/3801 | not yet | - |
| Epic Mini Games! | MicroGames | http://gamebuino.com/forum/viewtopic.php?f=13&t=3783 | not yet | - |
| Fanboat | fanboat (Ritchie) | http://fanboat.co/2016/05/20/arduboy/ | not yet | - |
| IDOUDO | Rednuht, Comstedt, FManga | https://community.arduboy.com/t/sega-homebrew/4528 | not yet | - |
| Kooky Kookies | shdwwzrd | https://community.arduboy.com/t/kooky-kookies-neo-retro-game/4565 | not yet | - |
| MayQ | cobinee | http://blog.livedoor.jp/cobinee/archives/1930726.html | not yet | - |
| MicroCheckers | Jezzamon | https://community.arduboy.com/t/microcheckers-multiplayer-checkers/1763 | not yet | - |
| MicroTank | hartmann1301 | https://community.arduboy.com/t/microtank-a-shooter-game/7085 | not yet | - |
| Ninja Fuzzgrawth | Hundstrasse | https://hundstrasse.com/arduboy-games/ninja-fuzzgrawth/ | not yet | - |
| Nomis | ccaroon | https://community.arduboy.com/t/nomis-a-simple-memory-game-similar-to-simon-tm/1959 | not yet | - |
| Not Just a Hat Rack | Hundstrasse | https://hundstrasse.com/not-just-a-hat-rack/ | not yet | - |
| NumberMind | Yoshi | https://community.arduboy.com/t/numbermind-a-master-mind-type-game-with-numbers/1516 | not yet | - |
| Oh, You're Gunna Die | pixelplatforms | https://community.arduboy.com/t/o-y-g-d-kinda-like-bomberman-i-guess/2462 | not yet | - |
| Omega Horizon | shdwwzrd | http://neoretro.games/#game_3 | not yet | - |
| Petit of the dead | cobinee | http://blog.livedoor.jp/cobinee/archives/1908280.html | not yet | - |
| Rayne the Rogue | shdwwzrd | http://neoretro.games/#game_1 | not yet | - |
| RoboDodge | Gaveno (Gavin Atkin) | https://github.com/ArduboyCollection/RoboDodge-Arduboy | not yet | - |
| Roo Run | crait | https://community.arduboy.com/t/roo-run-a-kangaroo-escape-story/3561/4 | not yet | - |
| SanSan | Chamekan (chame) | http://vxo.jp/arduboy/sansan/sansan.zip | not yet | - |
| SFZ | cobinee | http://blog.livedoor.jp/cobinee/archives/1910024.html | not yet | - |
| Shattered Lands | Justin Davis | https://community.arduboy.com/t/shattered-lands-a-multi-part-rpg-saga-for-arduboy/8400 | not yet | - |
| SkateArdDie! | pixelplatforms | https://github.com/ArduboyCollection/SkateArdDie | not yet | - |
| Snake | Stu, Comstedt, FManga | https://community.arduboy.com/t/sega-homebrew/4528 | not yet | - |
| snELk | WojciechKo (Wojciech Korzeniowski) | https://github.com/ArduboyCollection/arduboy/tree/master/snELk | not yet | - |
| Space Knife | streetalchemist | https://community.arduboy.com/t/space-knife-first-arduboy-game-by-streetalchemist/1821 | not yet | - |
| Starduino | Stephane Hockenhull | https://rv6502.ca/post/2019/01/02/starduino-for-arduboy-3d-gaming-inside-28kb/ | not yet | - |
| Starduino Turbo | Stephane Hockenhull | https://rv6502.ca/post/2019/07/09/starduino-turbo-for-arduboy-faster-3d-gaming-inside-28kb/ | not yet | - |
| Sudoku-NBP | neilsunw | https://community.arduboy.com/t/sudoku-nbp-arduboy-game/1713 | not yet | - |
| Super Soldiers | David Inwood | https://community.arduboy.com/t/my-first-arduboy-game-super-soldiers/4855 | not yet | - |
| Tackle Box | Matt | https://community.arduboy.com/t/tackle-box-a-fishing-adventure/6777 | not yet | - |
| Train Dodge | crait | http://www.crait.net/arduboy/ | not yet | - |
| Ufo-Race | rodot | http://gamebuino.com/forum/viewtopic.php?f=17&t=972 | not yet | - |
| Umeroose | cobinee | http://blog.livedoor.jp/cobinee/archives/1908486.html | not yet | - |
| Unicorn Dash | Kirill Korolkov | https://community.arduboy.com/t/unicorn-dash-a-simple-endless-runner/5121 | not yet | - |
| Zoo | Yuki | http://gadgetr.seesaa.net/article/zoo.html | not yet | - |
| Zoo at Midnight | Hundstrasse | https://hundstrasse.com/arduboy-games/zoo-at-midnight/ | not yet | - |
| ZooEscape | FerJerez | https://github.com/ArduboyCollection/ZooEscape | not yet | - |

#### Nintendo 64 (44)

| Game | Maker | Where | Asked | Answer |
|---|---|---|---|---|
| Voidblade | anacierdem | https://github.com/anacierdem/n64brew-jam | not yet | - |
| Summer's Story | anacierdem, DC.all | https://github.com/anacierdem/summers_story | not yet | - |
| Mission Lost Control | Team Ultrarare (lambertjamesd, jtn191, SapphireTactics, whatswithandy) | https://github.com/lambertjamesd/n64brew20201 | not yet | - |
| Featherlight | YoshiMaster96, lepidotós | https://github.com/Yoshimaster96/N64BrewGameJam2021 | not yet | - |
| Power Struggle | Wiseguy, InTheBeef, SausageSage | https://github.com/TheShaders/PowerStruggle | not yet | - |
| zzgunner | Ryzee119 | https://github.com/Ryzee119/zzgunner | not yet | - |
| Castle64 | manfried | https://github.com/manfriedn64/castlen64 | not yet | - |
| Juicin64 | kivan117 | https://github.com/kivan117/juicin64 | not yet | - |
| Slime Heist | YoshiMaster96, Raphaël | https://github.com/Yoshimaster96/N64BrewGameJam2022 | not yet | - |
| Fanger's Lightmare | pepsiman, Brozilla, Gary Jones III, Erockbrox | https://github.com/adamcate/nightlight-vampire | not yet | - |
| Super Snooper Spookers | CardboardBox | https://github.com/0xB0C5/spook64 | not yet | - |
| Console Clash | tfmoe__ | https://github.com/marian-m12l/n64brew-gamejam-6 | not yet | - |
| Moonfish | ася, themoonmademehigh | https://github.com/hadahlia/moonfish | not yet | - |
| Mysterious Barricades | visualculture | https://github.com/genecro/MysteriousBarricades | not yet | - |
| someone2639's Ultimate Gadget Game of Martial Arts | someone2639 | https://github.com/farisawan-2000/n64gamejam-2025 | not yet | - |
| Wrench Wrangle | Fazana | https://github.com/FazanaJ/jam25 | not yet | - |
| Untitled Racing Game | lepidotós, chr0nomaton, hashalon, TurtleBox | https://github.com/oschijns/n64brew-gamejam-2025 | not yet | - |
| Robo Renovations | Gary Jones III, N64 Squid (Catch 64) | https://gitlab.com/n64squid/GameJam2025 | not yet | - |
| Shiba Inu Match 64 | einhov | https://github.com/einhov/shibamatch | not yet | - |
| Driving Strikers 64 | SpookyIluha (port of LD2K's Driving Strikers) | https://github.com/SpookyIluha/Driving-Strikers-64 | not yet | - |
| Kraken64 | Furl | https://furl.itch.io/kraken64 | not yet | - |
| Alien Sun | 9_nova | https://9nova.itch.io/aliensun | not yet | - |
| Tool Time 64 (tt64) | tree, FadedParadigm, hbw | https://project-simulacrum.itch.io/tt64 | not yet | - |
| N64 Giallo: Crystal Dreams on Death's Wing | bop0880 (team_disposable) | https://team-disposable.itch.io/n64-giallo-crystal-dreams-on-deaths-wing | not yet | - |
| Office Horror | kepuligames | https://kepuligames.itch.io/office-horror | not yet | - |
| SailAway64 | Kunstbanause | https://kunstbanause.itch.io/sailaway64 | not yet | - |
| myrtle mosh (n64) | tboddy | https://tboddy.itch.io/myrtle-mosh | not yet | - |
| ELAH (n64) | tboddy | https://tboddy.itch.io/elah | not yet | - |
| SIEMON 64 | Jake (jakes1403) | https://jakes1403.itch.io/siemon-64 | not yet | - |
| Nemeshit | keefbaker | https://keefbaker.itch.io/nemeshit | not yet | - |
| Big Burger | Allie | https://github.com/allie/bigburger; | not yet | - |
| Just Add Water | joeldipops | https://github.com/joeldipops/just-add-water; | not yet | - |
| The Swoop 64 | Zest, Catonator, arookas, Miluaces | https://github.com/zestydevy/birdjam; | not yet | - |
| Thornmarked | Vanadium/depp, Wallmasterr | https://github.com/depp/thornmarked; | not yet | - |
| Bird Kart | Zest, Squiddy, Miluaces | https://github.com/zestydevy/jam2; | not yet | - |
| Spirit Harvest | WadeMalone, bryc, Cobra! | https://github.com/N64brew-Game-Jam-2022/Spirit-Harvest | not yet | - |
| Tiny Nightmare | zoncabe, jaltekruse, Swagneto, Mr. Glitch | https://cellar.n64brew.dev/ | not yet | - |
| Brew Volley | tfmoe__ | https://github.com/marian-m12l/n64brew-gamejam-4; | not yet | - |
| Sand City | wadetyhon, cryb | https://github.com/Wade-Tyhon/Sand-City; | not yet | - |
| Box Fix Box with Box | Razz | https://github.com/Razz64/N64GameJam2025-BoxFixBoxWithBox | not yet | - |
| Bunbrush in Operation Friendship Repair | Happy-Ferret, Sloan, jorquera | https://github.com/mark-temporary/Bunbrush; | not yet | - |
| Icefishing | Zest, Ghumdraup, moxy, Cobra!, blamerobots | https://cellar.n64brew.dev/ | not yet | - |
| The Big Fix | Shootfast | https://github.com/Shootfast/the_big_fix; | not yet | - |
| Poolrooms | Byterset | https://cellar.n64brew.dev/ | not yet | - |

#### TIC-80 (20)

| Game | Maker | Where | Asked | Answer |
|---|---|---|---|---|
| FPS80 | Bruno Oliveira | https://tic80.com/play?cart=237 | not yet | - |
| Stele | Zus | https://tic80.com/play?cart=483 | not yet | - |
| Balmung | petet | https://tic80.com/play?cart=636 | not yet | - |
| Supernova | Sintel | https://tic80.com/play?cart=645 | not yet | - |
| Turns of War | msx80 | https://tic80.com/play?cart=833 | not yet | - |
| Cauliflower Power | lrq64 | https://tic80.com/play?cart=566 | not yet | - |
| Bare Bones | trelemar | https://tic80.com/play?cart=139 | not yet | - |
| WCQ No.6 | mieki256 | https://tic80.com/play?cart=683 | not yet | - |
| Witchem up | tinchetsu | https://tic80.com/play?cart=121 | not yet | - |
| Runic Moon | pke1029 et al. | https://tic80.com/play?cart=2733 | not yet | - |
| A spell of snow | pke1029 et al. | https://tic80.com/play?cart=3691 | not yet | - |
| Todor | andraaspar | https://tic80.com/play?cart=972 | not yet | - |
| Snek | NayaSapphire | https://tic80.com/play?cart=3476 | not yet | - |
| Nanostack | parlortricks | https://tic80.com/play?cart=2821 | not yet | - |
| Little Factory | Sava | https://tic80.com/play?cart=4498 | not yet | - |
| The Moon Pool | Daniel Griffin (BeastNuts) | https://tic80.com/play?cart=2557 | not yet | - |
| Lost Dog | psydshobob (BurlapRobot) | https://tic80.com/play?cart=1644 | not yet | - |
| Floppy Bird | Popolon | https://tic80.com/play?cart=1684 | not yet | - |
| TIM&MIT | HomineLudens | https://tic80.com/play?cart=140 | not yet | - |
| Flock Block | trelemar | https://tic80.com/play?cart=3 | not yet | - |

## 6. TIC-80 makers on tic80.com (a courtesy note, from version 0.8)

**Why:** eight TIC-80 games download from their makers' own uploads on tic80.com, not
from a GitHub project. Each maker states a licence that allows sharing (in their own
project or on the game's page), so no permission is needed, but they didn't publish
the game on GitHub, so it's polite to tell them.

**Where to send it:** the contact in the table below.

> **Subject: Homebrew Shelf lists <GAME> from your tic80.com upload - is that OK?**
>
> Hi <MAKER>! I'm Yiddifliddi, and I make **Homebrew Shelf**, a free, open-source (MIT)
> app for [Batocera](https://batocera.org) that helps people find and install homebrew
> games on their TV with a controller. Version 0.8 adds a TIC-80 shelf, with <GAME>.
>
> - **Download:** the cartridge comes straight from your own upload on tic80.com
>   (<PAGE>), only when someone chooses Install, and is checked against its SHA-256
>   fingerprint. Homebrew Shelf never hosts or mirrors it.
> - **Licence:** I've listed it as <LICENCE>, as you state at <WHERE>.
> - **Credit:** it shows your name, the licence and a link to your tic80.com page, in
>   the app and in Batocera's game list, with the cover saved in your cartridge as its
>   picture.
>
> If you'd rather it wasn't listed, or would like its credit or description changed,
> tell me and I'll change it in the next version. Thank you for making <GAME>!
>
> Yiddifliddi

| Game | Maker | Licence (where it's stated) | Where to send it |
|---|---|---|---|
| Comets, MainFighter, Raycast Racer, Tanks (one message) | Nalquas | GPL-3.0 (their GitHub projects, such as github.com/nalquas/comets) | an issue on https://github.com/nalquas/comets |
| Grow Quickly | congusbongus | MIT (github.com/cxong/GrowQuickly) | an issue on https://github.com/cxong/GrowQuickly |
| Sam Hill | Tech3599, Wizbird, dinkst | GPL-3.0 code, CC BY-SA 4.0 art and sound (the game's itch.io page) | the game's itch.io page, or https://tic80.com/play?cart=3397 |
| Shadow Over the Twelve Lands | Bruno Oliveira | Apache-2.0 (github.com/btco/so12l) | an issue on https://github.com/btco/so12l |
| Ultimate Tic-tac-toe: New Rules! | Skeptim | GPL-3.0 code, CC BY-SA 4.0 art and sound (the game's itch.io page) | the game's itch.io page, or https://tic80.com/play?cart=2452 |

## 7. Record of answers

| Who | Asked | Answer | Notes |
|---|---|---|---|
| Homebrew Hub (gbdev) | not yet | - | Message 1 |
| undisbeliever (Memory Game, SNES) | not yet | - | Message 2. MIT; downloads from the author's v1.02 release |
| raphnet (Super Sudoku, SNES) | not yet | - | Message 2. MIT; downloads from the author's repository |
| atamurad (2048, Mega Drive) | not yet | - | Message 2. MIT; downloads from the author's repository |
| SpectatorEx (Gnome Runner, Mega Drive) | not yet | - | Message 2. GPL-3.0; downloads from the author's 1.0.1 release |
| Nightwolf-47 (KleleAtoms MD, Mega Drive) | not yet | - | Message 2. MIT; downloads from the author's v1.2.1 release |
| GoodPraxis (Lunch Break, Mega Drive) | not yet | - | Message 2. GPL-3.0; downloads from the author's v1.0 release |
| huguesjohnson (Retail Clerk '89, Mega Drive) | not yet | - | Message 2. MIT + CC BY-SA 4.0; downloads from the author's v1.0.1 release |
| haroldo-ok (Dragon Blaster, Master System) | not yet | - | Message 2. MIT + CC BY-SA 3.0; downloads from the author's v1.1 release |
| grz0zrg (2048, Master System) | not yet | - | Message 2. BSD-3-Clause; downloads from the author's repository |
| Yiddifliddi (Rush of Power, Ports) | not needed | - | The author of Homebrew Shelf. Free to play, source code GPL-3.0; downloads from the author's repository |
| Erwin Ried (Arduboy Collection) | not yet | - | Message 3. 77 Arduboy games download from the collection, pinned to commit 42baf168 |
| TEAM a.r.g. (13 Arduboy games) | not yet | - | Message 4. MIT code; asks about the pixel art and banners |
| Other Arduboy authors (100 games on their own projects) | not yet | - | Message 2, as a courtesy. Each game's licence allows sharing; listed in docs/ARDUBOY.md |
| Nalquas (Comets, MainFighter, Raycast Racer, Tanks; TIC-80) | not yet | - | Message 6. GPL-3.0; download from their tic80.com uploads |
| congusbongus (Grow Quickly, TIC-80) | not yet | - | Message 6. MIT; downloads from their tic80.com upload |
| Tech3599, Wizbird, dinkst (Sam Hill, TIC-80) | not yet | - | Message 6. GPL-3.0 code, CC BY-SA 4.0 art and sound; downloads from their tic80.com upload |
| Bruno Oliveira (Shadow Over the Twelve Lands, TIC-80) | not yet | - | Message 6. Apache-2.0; downloads from their tic80.com upload |
| Skeptim (Ultimate Tic-tac-toe: New Rules!, TIC-80) | not yet | - | Message 6. GPL-3.0 code, CC BY-SA 4.0 art and sound; downloads from their tic80.com upload |
| Other TIC-80 makers (34 games on their own projects) | not yet | - | Message 2, as a courtesy. Each game's licence allows sharing; listed in docs/TIC80.md |

Developers can also ask for their game to be removed or changed at any time with the
**Remove my game** form on <https://github.com/yiddifliddo/homebrew-shelf/issues/new/choose>.
Those requests are handled first.

Every game on the GitHub list has a licence that allows it to be shared, and
Homebrew Shelf only downloads it from the author's own project or, for some Arduboy
games, from Erwin Ried's Arduboy Collection, or, for some TIC-80 games, from the
maker's own upload on tic80.com. Asking is still the
courteous thing to do: if an author chooses B or C, remove their game from
`game/data/github_games.json` in the next version.
