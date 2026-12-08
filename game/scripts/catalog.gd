extends RefCounted
## Homebrew Shelf v0.10.0 - catalogue rules, kept free of networking so they can be tested.
##
## Turns an entry into what Batocera needs: which file to download, which ROM folder
## it goes in, what to call it, and the gamelist entry EmulationStation shows.
## Entries come from Homebrew Hub (https://hh3.gbdev.io/api) or from the hand-checked
## list of games on their authors' GitHub projects (curated.gd), which uses the same
## shape plus "source": "github", "repo" and, per file, "url", "sha256" and "size".
## An Arduboy game kept in Erwin Ried's Arduboy Collection (a community archive, like
## Homebrew Hub) has "via": "arduboy-collection". A TIC-80 game downloaded from its
## maker's own upload on tic80.com has "via": "tic80.com".
## A Port (a game with its own launcher, for Batocera's Ports list) also has "port":
## {"launcher", "folder", "unpacked_size"}.

const API_BASE := "https://hh3.gbdev.io/api"
const STATIC_BASE := "https://hh3.gbdev.io/static"
const PAGE_SIZE := 10            ## the API's maximum page size

## Consoles: Homebrew Hub's, and the hand-checked list's (curated.gd).
const HUB_PLATFORMS := ["GB", "GBC", "GBA", "NES"]
const GITHUB_PLATFORMS := ["SNES", "MD", "SMS", "PORTS", "ARDUBOY", "TIC80"]
const PLATFORMS := ["GB", "GBC", "GBA", "NES", "SNES", "MD", "SMS", "PORTS", "ARDUBOY", "TIC80"]
## The shelves, top to bottom (the shelf wall scrolls when they don't all fit).
## Fan patches and Installed games stand at the end of the first two.
const SHELVES := [["GB", "GBC", "GBA", "NES"], ["SNES", "MD", "SMS", "PORTS"], ["ARDUBOY", "TIC80"]]
const NAMES := {"GB": "Game Boy", "GBC": "Game Boy Color", "GBA": "Game Boy Advance", "NES": "NES",
	"SNES": "Super Nintendo", "MD": "Mega Drive", "SMS": "Master System", "PORTS": "Ports", "ARDUBOY": "Arduboy",
	"TIC80": "TIC-80"}

## Batocera ROM folders and the extensions their emulators accept (from Batocera's
## *.core.yml / *.emulator.yml definitions).
const ACCEPTED := {
	"gb": ["gb", "zip", "7z"],
	"gbc": ["gbc", "zip", "7z"],
	"gba": ["gba", "zip", "7z"],
	"nes": ["nes", "unf", "unif", "zip", "7z"],
	"snes": ["sfc", "smc", "swc", "fig", "bsx", "zip", "7z"],
	"megadrive": ["md", "bin", "gen", "smd", "sg", "zip", "7z"],
	"mastersystem": ["sms", "bin", "zip", "7z"],
	"ports": ["sh"],
	"arduboy": ["hex", "zip", "7z"],
	"tic80": ["tic"],
}
const PLATFORM_SYSTEM := {"GB": "gb", "GBC": "gbc", "GBA": "gba", "NES": "nes",
	"SNES": "snes", "MD": "megadrive", "SMS": "mastersystem", "PORTS": "ports", "ARDUBOY": "arduboy",
	"TIC80": "tic80"}
## ROM extensions and the folder they belong in (.cgb is a Game Boy Color ROM that
## Batocera doesn't list, so it is saved as .gbc). ".bin", ".zip", ".7z", ".hex" (an
## Arduboy program) and ".tic" (a TIC-80 cartridge) go by the entry's platform.
const EXT_SYSTEM := {"gb": "gb", "gbc": "gbc", "cgb": "gbc", "gba": "gba", "nes": "nes", "unf": "nes", "unif": "nes",
	"sfc": "snes", "smc": "snes", "md": "megadrive", "gen": "megadrive", "smd": "megadrive", "sms": "mastersystem"}
const BY_PLATFORM := ["zip", "bin", "7z", "hex", "tic"]
const EXT_RENAME := {"cgb": "gbc"}


## A page of a console's entries. `games_only` leaves out demos, tools and music
## (Homebrew Hub filters on its side, so every page still holds 10 games).
static func search_url(platform: String, page: int, by_title: bool, games_only: bool = false) -> String:
	var url := "%s/search?platform=%s&page=%d&page_elements=%d" % [API_BASE, platform, maxi(1, page), PAGE_SIZE]
	if games_only:
		url += "&typetag=game"
	if by_title:
		url += "&sort=title&order=asc"   # the live API uses sort/order (its API.md says order_by/sort)
	return url


static func entry_url(slug: String) -> String:
	return "%s/entry/%s.json" % [API_BASE, slug.uri_encode()]


## Homebrew Hub files are served statically: /static/<database>/entries/<slug>/<file path>.
static func file_url(entry: Dictionary, filename: String) -> String:
	var parts := PackedStringArray()
	for seg in filename.split("/", false):
		parts.append(seg.uri_encode())
	return "%s/%s/entries/%s/%s" % [STATIC_BASE, str(entry.get("basepath", "")).uri_encode(),
		str(entry.get("slug", "")).uri_encode(), "/".join(parts)]


## A Batocera ROM folder's console name, for people ("megadrive" -> "Mega Drive").
static func system_name(system: String) -> String:
	for p in PLATFORM_SYSTEM:
		if PLATFORM_SYSTEM[p] == system:
			return NAMES[p]
	return system.to_upper()


## Where to download a file from: its own pinned address (GitHub list), or Homebrew Hub.
static func file_url_for(entry: Dictionary, file: Dictionary) -> String:
	if str(file.get("url", "")) != "":
		return str(file.url)
	return file_url(entry, str(file.get("filename", "")))


static func ext_of(filename: String) -> String:
	return filename.get_extension().to_lower()


static func is_github(entry: Dictionary) -> bool:
	return str(entry.get("source", "")) == "github"


## An Arduboy game kept in Erwin Ried's Arduboy Collection, not on its author's project.
static func from_collection(entry: Dictionary) -> bool:
	return str(entry.get("via", "")) == COLLECTION_VIA

const COLLECTION_VIA := "arduboy-collection"
const COLLECTION_REPO := "eried/ArduboyCollection"


## A TIC-80 game downloaded from its maker's own upload on tic80.com, the TIC-80
## cartridge site (its address holds the file's fingerprint).
static func from_tic80_site(entry: Dictionary) -> bool:
	return str(entry.get("via", "")) == TIC80_VIA

const TIC80_VIA := "tic80.com"

## Whether a TIC-80 game's picture is the cover inside its cartridge: true unless the list
## says the cartridge carries the wrong one ("cover": false), so no picture is shown.
static func uses_cart_cover(entry: Dictionary) -> bool:
	return str(entry.get("platform", "")) == "TIC80" and entry.get("cover", true) == true
const TIC80_CART := "https://tic80.com/cart/"
## Batocera's TIC-80 opens its online cartridge browser instead of a game when the
## file is called surf.tic or console.tic, so a game is never saved under those names.
const TIC80_RESERVED := ["surf", "console"]


## A Port: a whole game with its own launcher, installed into Batocera's Ports folder.
static func is_port(entry: Dictionary) -> bool:
	return entry.get("port", null) is Dictionary


## The name of the game file itself: the member inside a zip when there is one.
static func rom_name(file: Dictionary) -> String:
	var member := str(file.get("zip_member", ""))
	return member if member != "" and member != "<null>" else str(file.get("filename", ""))


## The file to download: a ROM marked default, then one marked playable, then any
## ROM (never a source archive), and only then a default or playable zip.
static func pick_rom(entry: Dictionary) -> Dictionary:
	var files: Array = entry.get("files", [])
	if is_github(entry):                     # the list names exactly one checked file
		return files[0] if not files.is_empty() else {}
	var roms := files.filter(func(f): return EXT_SYSTEM.has(ext_of(str(f.get("filename", "")))))
	for want in ["default", "playable"]:
		for f in roms:
			if f.get(want, false):
				return f
	for f in roms:
		if str(f.get("filename", "")).to_lower().find("src") < 0:
			return f
	for want in ["default", "playable"]:
		for f in files:
			if f.get(want, false) and ext_of(str(f.get("filename", ""))) == "zip":
				return f
	return {}


## Which Batocera folder a file goes in, and the extension to save it with.
## {} if Batocera can't run it.
static func target_for(entry: Dictionary, file: Dictionary) -> Dictionary:
	if is_port(entry):
		return {"system": "ports", "ext": "sh"} if ext_of(str(file.get("filename", ""))) == "zip" else {}
	var ext := ext_of(rom_name(file))
	var system := ""
	if EXT_SYSTEM.has(ext):
		system = EXT_SYSTEM[ext]
	elif BY_PLATFORM.has(ext):
		system = PLATFORM_SYSTEM.get(str(entry.get("platform", "")), "")
	if system == "" or not ACCEPTED.has(system):
		return {}
	var save_ext: String = EXT_RENAME.get(ext, ext)
	if not (ACCEPTED[system] as Array).has(save_ext):
		return {}
	return {"system": system, "ext": save_ext}


## The name a game's file is saved under (without its extension): its title, made
## safe, and never one of the names that start TIC-80's cartridge browser.
static func rom_base(entry: Dictionary, system: String) -> String:
	var base := safe_name(str(entry.get("title", "")), str(entry.get("slug", "game")))
	if system == "tic80" and TIC80_RESERVED.has(base.to_lower()):
		base += " (game)"
	return base


## A file name that is safe on any file system and readable in Batocera's list.
static func safe_name(title: String, fallback: String) -> String:
	var s := title
	for ch in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", "\n", "\r", "\t"]:
		s = s.replace(ch, " ")
	while s.find("  ") >= 0:
		s = s.replace("  ", " ")
	s = s.strip_edges().trim_suffix(".")
	if s.length() > 80:
		s = s.substr(0, 80).strip_edges()
	return s if s != "" else fallback


## The author(s): Homebrew Hub stores a name, an object or a list of people.
static func developer_text(entry: Dictionary) -> String:
	var d = entry.get("developer", "")
	var names := PackedStringArray()
	var items: Array = d if d is Array else [d]
	for it in items:
		if it is Dictionary:
			if str(it.get("name", "")) != "":
				names.append(str(it.name))
		elif str(it) != "":
			names.append(str(it))
	return ", ".join(names) if not names.is_empty() else "Unknown author"


static func licence_text(entry: Dictionary) -> String:
	var l := str(entry.get("license", "")).strip_edges()
	return l if l != "" and l != "<null>" else "Not stated"


static func tags_text(entry: Dictionary) -> String:
	var tags := PackedStringArray()
	for t in entry.get("tags", []):
		tags.append(str(t).capitalize())
	return ", ".join(tags)


## EmulationStation's release date format, from "2025-12-25" or just "2026".
static func es_date(date: String) -> String:
	var parts := date.strip_edges().split("-")
	if parts.is_empty() or parts[0].length() != 4 or not parts[0].is_valid_int():
		return ""
	var m := parts[1] if parts.size() > 1 and parts[1].is_valid_int() else "01"
	var d := parts[2].substr(0, 2) if parts.size() > 2 and parts[2].substr(0, 2).is_valid_int() else "01"
	return "%s%s%sT000000" % [parts[0], m.pad_zeros(2), d.pad_zeros(2)]


static func xml_escape(s: String) -> String:
	return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&apos;")


## Where a game comes from, for its credit in Batocera's list.
static func source_credit(entry: Dictionary) -> String:
	if from_collection(entry):
		return "From Erwin Ried's Arduboy Collection (github.com/%s)." % COLLECTION_REPO
	if from_tic80_site(entry):
		return "From its maker's own upload on tic80.com (%s)." % str(entry.get("website", "tic80.com")).trim_prefix("https://")
	if is_github(entry):
		return "From the author's GitHub project (github.com/%s)." % str(entry.get("repo", ""))
	return "From Homebrew Hub (hh.gbdev.io)."


## Where a game comes from, for the details screen.
static func source_line(entry: Dictionary) -> String:
	if from_collection(entry):
		return "Downloaded from Erwin Ried's Arduboy Collection (github.com/%s), the community archive of Arduboy games, and checked against its SHA-256 fingerprint." % COLLECTION_REPO
	if from_tic80_site(entry):
		return "Downloaded from its maker's own upload on tic80.com, the TIC-80 cartridge site, and checked against its SHA-256 fingerprint."
	if is_github(entry):
		return "Downloaded from the author's GitHub project (github.com/%s) and checked against its SHA-256 fingerprint." % str(entry.get("repo", ""))
	return "Downloaded from Homebrew Hub, from the %s database." % str(entry.get("basepath", "")).replace("database-", "").to_upper()


## The "Report a broken download" form on GitHub, filled in with the game, its
## console, what went wrong and the app's version, for the QR code shown when a
## download fails. Nothing is sent: the phone that scans it just opens the form.
const REPORT_FORM := "https://github.com/yiddifliddo/homebrew-shelf/issues/new"

static func report_url(entry: Dictionary, error: String, version: String) -> String:
	var title := str(entry.get("title", "")).strip_edges().left(60)
	var where := "Homebrew Hub"
	if from_collection(entry):
		where = "the Arduboy Collection"
	elif from_tic80_site(entry):
		where = "tic80.com"
	elif is_github(entry):
		where = "the GitHub list"
	var fields := [
		["template", "broken-download.yml"],
		["title", "Broken download: " + title],
		["game", "%s (%s)" % [title, str(entry.get("slug", ""))]],
		["console", "%s, from %s" % [NAMES.get(str(entry.get("platform", "")), str(entry.get("platform", ""))), where]],
		["error", error.strip_edges().left(140)],
		["version", version],
	]
	var q := PackedStringArray()
	for f in fields:
		q.append("%s=%s" % [f[0], str(f[1]).uri_encode()])
	return REPORT_FORM + "?" + "&".join(q)


## Who a game belongs to, for the disclaimer: its developer, or "its creator /
## developer" when the entry doesn't name one.
static func owner_text(entry: Dictionary) -> String:
	var d := developer_text(entry)
	return "its creator / developer" if d == "Unknown author" or d.to_lower() == "unknown" else d


## The disclaimer on a game's details screen.
static func disclaimer(entry: Dictionary) -> String:
	return "Homebrew Shelf doesn't host this game. It belongs to %s." % owner_text(entry)


## The disclaimer in Batocera's game list, under the game's description.
static func list_disclaimer(entry: Dictionary) -> String:
	return "Not hosted by Homebrew Shelf. This game belongs to %s." % owner_text(entry)


## The entry EmulationStation's local service adds to the system's game list.
## extras may name a "marquee", "thumbnail" and "manual" (a Port's own artwork).
static func gamelist_xml(entry: Dictionary, rom_path: String, image_path: String, extras: Dictionary = {}) -> String:
	var desc := str(entry.get("description", "")).strip_edges()
	var credit := "By %s. Licence: %s. %s %s" % [developer_text(entry), licence_text(entry), source_credit(entry), list_disclaimer(entry)]
	desc = (desc + "\n\n" + credit) if desc != "" else credit
	var x := "<?xml version=\"1.0\"?><gameList><game>"
	x += "<path>%s</path>" % xml_escape(rom_path)
	x += "<name>%s</name>" % xml_escape(str(entry.get("title", "")))
	x += "<desc>%s</desc>" % xml_escape(desc)
	x += "<developer>%s</developer>" % xml_escape(developer_text(entry))
	var date := es_date(str(entry.get("date", "")))
	if date != "":
		x += "<releasedate>%s</releasedate>" % date
	if tags_text(entry) != "":
		x += "<genre>%s</genre>" % xml_escape(tags_text(entry))
	if image_path != "":
		x += "<image>%s</image>" % xml_escape(image_path)
	for tag in ["marquee", "thumbnail", "manual"]:
		if str(extras.get(tag, "")) != "":
			x += "<%s>%s</%s>" % [tag, xml_escape(str(extras[tag])), tag]
	x += "</game></gameList>"
	return x


static func remove_xml(rom_path: String) -> String:
	return "<?xml version=\"1.0\"?><gameList><game><path>%s</path></game></gameList>" % xml_escape(rom_path)


## The first screenshot that Godot can show (png, jpg or webp).
static func screenshot_name(entry: Dictionary) -> String:
	for s in entry.get("screenshots", []):
		if ["png", "jpg", "jpeg", "webp"].has(ext_of(str(s))):
			return str(s)
	return ""


## Where to download that screenshot from ("" if there is none).
static func screenshot_url(entry: Dictionary) -> String:
	var name := screenshot_name(entry)
	if name == "" or name.begins_with("https://"):
		return name
	return file_url(entry, name)
