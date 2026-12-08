extends RefCounted
## Homebrew Shelf v0.11.0 - Homebrew Shelf's own entry in Batocera's Ports list.
##
## Homebrew Shelf adds every game it installs to Batocera's game lists, and adds itself
## too: when it runs from Batocera's Ports folder, it saves its pictures into
## ports/images/ (a picture of its shelf as the preview, its wood-grain cover as the
## box art, and its logo) and sends its entry (name, description, pictures, date,
## players) to EmulationStation's local service, the same way it adds a game. It does
## this once per version, and again if a picture has gone, or if EmulationStation didn't
## answer or didn't take the entry last time. The pictures come with the
## app (game/art/, made by tests/make_art.gd from the app's own drawing code and its own
## shelf); nothing is downloaded and nothing leaves the machine.

const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")
const Updater = preload("res://scripts/updater.gd")

const NAME := "Homebrew Shelf"
const DEVELOPER := "Yiddifliddi"
const ART := {"image": "res://art/screenshot.png", "thumbnail": "res://art/cover.png", "marquee": "res://art/marquee.png"}
const DESCRIPTION := "Free homebrew games for Batocera, downloaded straight from their makers. Browse new games made by today's homebrew developers for classic consoles, on a 1970s wood-grain shelf, and install them with a controller. It comes with BoxedWord, a word game made for Homebrew Shelf. Homebrew Shelf doesn't host anyone else's games: every game belongs to its creator / developer and downloads straight from where they publish it."


## The Ports folder to list Homebrew Shelf in, or "" when it isn't running from one
## (its launcher must be there, next to .data/HomebrewShelf/).
static func ports_for(app: String) -> String:
	if app == "":
		return ""
	var ports := Updater.ports_dir(app)
	return ports if FileAccess.file_exists(ports.path_join(Updater.LAUNCHER)) else ""


## Where its pictures go, named the way Batocera names a Port's pictures.
static func media(ports: String) -> Dictionary:
	var images := ports.path_join("images")
	return {"image": images.path_join("HomebrewShelf-image.png"), "thumbnail": images.path_join("HomebrewShelf-thumb.png"),
		"marquee": images.path_join("HomebrewShelf-marquee.png")}


## Its entry for EmulationStation's /addgames/ports.
static func xml(ports: String) -> String:
	var m := media(ports)
	var x := "<?xml version=\"1.0\"?><gameList><game>"
	x += "<path>%s</path>" % Catalog.xml_escape(ports.path_join(Updater.LAUNCHER))
	x += "<name>%s</name>" % NAME
	x += "<desc>%s</desc>" % Catalog.xml_escape("%s\n\nVersion %s. github.com/yiddifliddo/homebrew-shelf" % [DESCRIPTION, Settings.VERSION])
	x += "<developer>%s</developer>" % DEVELOPER
	x += "<publisher>%s</publisher>" % DEVELOPER
	x += "<genre>Homebrew games</genre>"
	x += "<image>%s</image>" % Catalog.xml_escape(m.image)
	x += "<thumbnail>%s</thumbnail>" % Catalog.xml_escape(m.thumbnail)
	x += "<marquee>%s</marquee>" % Catalog.xml_escape(m.marquee)
	x += "<releasedate>%s</releasedate>" % Catalog.es_date(Settings.RELEASE_DATE)
	x += "<players>1</players>"
	x += "</game></gameList>"
	return x


static func _record() -> String:
	return Settings.data_dir().path_join("listed.json")


## The version Homebrew Shelf last listed itself with, or "".
static func listed_version() -> String:
	if not FileAccess.file_exists(_record()):
		return ""
	var json := JSON.new()                           # a damaged record reads as never listed
	if json.parse(FileAccess.get_file_as_string(_record())) != OK or not json.data is Dictionary:
		return ""
	return str(json.data.get("version", ""))


## Whether it needs to list itself: a new version, or a picture is missing.
static func needed(ports: String) -> bool:
	if listed_version() != Settings.VERSION:
		return true
	for path in media(ports).values():
		if not FileAccess.file_exists(path):
			return true
	return false


## Save its pictures into ports/images/. False if one couldn't be saved.
static func save_art(ports: String) -> bool:
	var m := media(ports)
	DirAccess.make_dir_recursive_absolute(m.image.get_base_dir())
	for key in ART:
		var tex := load(ART[key]) as Texture2D
		var img := tex.get_image() if tex else null
		if img == null or img.save_png(m[key]) != OK:
			return false
	return true


## Whether EmulationStation took the entry, from what /addgames answered: 200 ("OK") or
## 201 ("Game added"). 204 means "No game added / updated": it didn't find the game, so
## nothing changed in the Ports list.
static func accepted(code: int) -> bool:
	return code == 200 or code == 201


## List Homebrew Shelf in the Ports list if it needs it. post(path, xml) sends to
## EmulationStation and returns its HTTP status, or 0 for no answer (the installer's
## _es_send). Only an entry it took is recorded; otherwise it tries again next start.
## {done, why}: done is true when it listed itself just now.
static func run(post: Callable) -> Dictionary:
	var ports := ports_for(Updater.app_dir())
	if ports == "":
		return {"done": false, "why": "not running from a Ports folder"}
	if not needed(ports):
		return {"done": false, "why": "already listed for this version"}
	if not save_art(ports):
		return {"done": false, "why": "its pictures couldn't be saved in %s" % ports.path_join("images")}
	var code: int = await post.call("/addgames/ports", xml(ports))
	if code == 0:
		return {"done": false, "why": "EmulationStation's service didn't answer; it tries again next start"}
	if not accepted(code):
		return {"done": false, "why": "EmulationStation's service didn't take it (it answered %d); it tries again next start" % code}
	DirAccess.make_dir_recursive_absolute(_record().get_base_dir())
	var f := FileAccess.open(_record(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": Settings.VERSION}))
		f.close()
	return {"done": true, "why": ""}
