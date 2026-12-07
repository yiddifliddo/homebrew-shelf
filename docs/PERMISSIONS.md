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

**For:** games that are not on Homebrew Hub, such as SNES, Mega Drive, Master System,
PC Engine, Amiga and Dreamcast titles. Send it through the author's preferred contact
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

## 3. Record of answers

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

Developers can also ask for their game to be removed or changed at any time with the
**Remove my game** form on <https://github.com/yiddifliddo/homebrew-shelf/issues/new/choose>.
Those requests are handled first.

Every game on the GitHub list has a licence that allows it to be shared, and
Homebrew Shelf only downloads it from the author's own project. Asking is still the
courteous thing to do: if an author chooses B or C, remove their game from
`game/data/github_games.json` in the next version.
