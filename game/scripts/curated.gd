extends RefCounted
## Homebrew Shelf v0.11.0 - the hand-checked list of games that live on their
## authors' GitHub projects (Super Nintendo, Mega Drive, Master System, Ports,
## Arduboy and TIC-80). An Arduboy game whose author doesn't publish the file on their
## own project comes from Erwin Ried's Arduboy Collection, the community archive of
## Arduboy games on GitHub, and is marked "via": "arduboy-collection". A TIC-80 game
## can also come from its maker's own upload on tic80.com, the TIC-80 cartridge site
## ("via": "tic80.com"), when the maker gives it an open licence.
##
## The list ships with the app in data/github_games.json. Each game names one file,
## pinned to an exact commit or release, with its size and SHA-256 fingerprint, so
## the installer can refuse anything that isn't byte-for-byte the checked copy. When
## the file is a zip, the game inside it ("zip_member") has its own size and
## fingerprint ("member_size", "member_sha256"), checked after it is taken out.
## A Port is a zip laid out like Batocera's Ports folder: "port" names its launcher
## (<name>.sh), its folder (.data/<folder>/) and how big it is once unpacked.
## Nothing is hosted by Homebrew Shelf: files are downloaded from GitHub (or tic80.com).
## The Arduboy games are made from tools/arduboy_games.json by tools/make_arduboy_list.py,
## and the TIC-80 games from tools/tic80_games.json by tools/make_tic80_list.py.
##
## Entries use Homebrew Hub's shape, plus "source": "github" and "repo", so the rest
## of the app treats both sources the same way.

const Catalog = preload("res://scripts/catalog.gd")
const LIST_PATH := "res://data/github_games.json"
const PAGE_SIZE := 10
const MAX_BYTES := 16 * 1024 * 1024          # no SNES, Mega Drive or Master System game is bigger
const MAX_HEX_BYTES := 1024 * 1024           # an Arduboy program (.hex) is under 100 KB
const MAX_TIC_BYTES := 1024 * 1024           # a TIC-80 cartridge (.tic) is a few hundred KB at most
const MAX_PORT_BYTES := 512 * 1024 * 1024    # a Port's download
const MAX_PORT_UNPACKED := 2048 * 1024 * 1024  # and its files once unpacked
const FILE_HOSTS := ["https://raw.githubusercontent.com/", "https://github.com/"]


## The games in a list file, keeping only entries that pass valid().
static func load_list(path: String = LIST_PATH) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		data = data.get("games", [])
	if not (data is Array):
		return []
	var out := []
	for e in data:
		if e is Dictionary and valid(e):
			var copy: Dictionary = e.duplicate(true)
			copy["source"] = "github"
			out.append(copy)
	return out


## True if an entry is complete and its file is pinned and fingerprinted.
static func valid(e: Dictionary) -> bool:
	var slug := str(e.get("slug", ""))
	if not slug.begins_with("gh-") or str(e.get("title", "")).strip_edges() == "":
		return false
	if not Catalog.GITHUB_PLATFORMS.has(str(e.get("platform", ""))):
		return false
	var repo := str(e.get("repo", ""))
	var via := str(e.get("via", ""))
	var from_site := via == Catalog.TIC80_VIA          # only TIC-80 games come from tic80.com,
	if from_site and str(e.platform) != "TIC80":       # and they need no GitHub project
		return false
	if (repo != "" or not from_site) and (repo.count("/") != 1 or repo.begins_with("/") or repo.ends_with("/")):
		return false
	if via == Catalog.COLLECTION_VIA:                    # only Arduboy games come from the collection
		if repo != Catalog.COLLECTION_REPO or str(e.platform) != "ARDUBOY":
			return false
	elif via != "" and not from_site:
		return false
	if e.has("cover") and not (e.cover is bool and str(e.platform) == "TIC80"):   # TIC-80's cover switch
		return false
	var files: Array = e.get("files", [])
	if files.size() != 1 or not (files[0] is Dictionary):
		return false
	var f: Dictionary = files[0]
	if str(f.get("filename", "")).strip_edges() == "":
		return false
	var url := str(f.get("url", ""))
	if from_site:
		if not url.begins_with(Catalog.TIC80_CART):
			return false
	elif not FILE_HOSTS.any(func(h): return url.begins_with(h)):
		return false
	if not _is_sha256(str(f.get("sha256", ""))):
		return false
	var size := int(f.get("size", 0))
	if Catalog.is_port(e):
		return size > 0 and size <= MAX_PORT_BYTES and _valid_port(e.port, f) and _valid_screenshots(e)
	if size <= 0 or size > max_bytes(str(e.platform)):
		return false
	if Catalog.rom_name(f) != str(f.filename):          # a game inside a zip
		var member_size := int(f.get("member_size", 0))
		if not _is_sha256(str(f.get("member_sha256", ""))) or member_size <= 0 or member_size > MAX_BYTES:
			return false
	return _valid_screenshots(e) and not Catalog.target_for(e, f).is_empty()


## The biggest file a console's game may be.
static func max_bytes(platform: String) -> int:
	return {"ARDUBOY": MAX_HEX_BYTES, "TIC80": MAX_TIC_BYTES}.get(platform, MAX_BYTES)


static func _valid_screenshots(e: Dictionary) -> bool:
	for s in e.get("screenshots", []):
		if not str(s).begins_with("https://raw.githubusercontent.com/"):
			return false
	return true


## A Port: a zip with a launcher "<name>.sh" and a folder name made of safe characters.
static func _valid_port(port: Dictionary, f: Dictionary) -> bool:
	var launcher := str(port.get("launcher", ""))
	var folder := str(port.get("folder", ""))
	var unpacked := int(port.get("unpacked_size", 0))
	if Catalog.ext_of(str(f.filename)) != "zip" or Catalog.rom_name(f) != str(f.filename):
		return false
	if not launcher.ends_with(".sh") or not _safe_name(launcher.get_basename()) or not _safe_name(folder):
		return false
	return unpacked > 0 and unpacked <= MAX_PORT_UNPACKED


static func _safe_name(s: String) -> bool:
	if s == "" or s.begins_with(".") or s.begins_with("-"):
		return false
	for c in s:
		if not "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-".contains(c):
			return false
	return true


static func _is_sha256(s: String) -> bool:
	if s.length() != 64:
		return false
	for c in s:
		if not "0123456789abcdef".contains(c):
			return false
	return true


## A page of one console's games, in the same shape as a Homebrew Hub page.
## Without by_title the list keeps its own order (newest first).
static func page_of(list: Array, platform: String, page: int, by_title: bool, games_only: bool) -> Dictionary:
	var items := []
	for e in list:
		if str(e.get("platform", "")) == platform and (not games_only or str(e.get("typetag", "game")) == "game"):
			items.append(e)
	if by_title:
		items.sort_custom(func(a, b): return str(a.get("title", "")).naturalnocasecmp_to(str(b.get("title", ""))) < 0)
	var total := items.size()
	var page_total := maxi(1, ceili(total / float(PAGE_SIZE)))
	var current := clampi(page, 1, page_total)
	return {"ok": true, "entries": items.slice((current - 1) * PAGE_SIZE, current * PAGE_SIZE), "results": total,
		"page_total": page_total, "page_current": current, "error": ""}
