extends RefCounted
## Homebrew Shelf v0.11.1 - BoxedWord's Library mode (since 0.11.0): the hidden name is one
## of the player's own games on this Batocera, so it is different for everyone.
##
## Where the names come from: each console folder in the ROMs folder (/userdata/roms):
## the names in its gamelist.xml (the list EmulationStation shows), and the file names of
## games that aren't in it yet. Hidden games, BIOS files, pictures, videos, manuals and
## saves are left out. Arcade folders (MAME and the like) and ScummVM name their files
## with short codes (DKONG.ZIP), so only their game lists' names are used.
## A name is used if, once tags like (USA) or [!] are taken off, it is 4 to 8 letters
## ("Tetris (USA)" is TETRIS; "Pac-Man" is PACMAN) and isn't on the blocked list (by
## fingerprint). Since 0.11.1, two short words are joined up ("Dig Dug" is DIGDUG; three
## words, like "Super Mario Land", are left out), and when the whole name doesn't fit, its
## main title before a colon or a dash is tried ("Metroid: Zero Mission" and "Metroid -
## Zero Mission" are METROID).
## The folders are read once, off the main thread, and what was found is kept in
## boxedword_library.json beside the other saves, so Library starts straight away after
## that. Options has "Look through my games again" for games added later.
## Nothing is sent anywhere: it only reads this Batocera's own folders.
## A clue after 4 guesses says which consoles the game is on.

const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")

const SHORTEST := 4
const LONGEST := 8
const CACHE_FILE := "boxedword_library.json"
const CACHE_VERSION := 2            # 2 since 0.11.1 (more names), so a 0.11.0 look is done again
const ES_SYSTEMS := "/usr/share/emulationstation/es_systems.cfg"     # Batocera's list of systems
const DEPTH := 3                      # how far into a console folder's own folders it looks
## Folders that hold pictures, videos and so on, never games.
const MEDIA_FOLDERS := ["images", "videos", "media", "manuals", "downloaded_images", "downloaded_videos",
	"downloaded_media", "snap", "snaps", "boxart", "box2dfront", "wheel", "marquees", "marquee", "thumbnails",
	"screenshots", "titles", "fanart", "music", "saves", "save", "states", "bezels", "maps", "covers"]
## File types that are never games.
const NOT_ROMS := ["xml", "txt", "nfo", "pdf", "png", "jpg", "jpeg", "gif", "bmp", "webp", "svg", "ico",
	"mp4", "mkv", "avi", "webm", "mov", "mp3", "ogg", "wav", "flac", "cfg", "ini", "conf", "json", "db",
	"dat", "srm", "sav", "state", "mcr", "log", "keys", "sha1", "md5", "sfv", "bak", "old", "tmp", "html",
	"htm", "md", "ips", "bps", "ups", "xdelta", "lnk", "url", "nvram", "auto", "cht", "p2k", "uuid", "rtc",
	"eep", "fs", "mpk", "lua", "py", "exe", "dll", "so", "dylib", "bat", "cmd", "torrent", "part"]
## Console folders whose files are named with short codes: only their game lists count.
const CODE_NAMED := ["mame", "fbneo", "neogeo", "naomi", "naomi2", "atomiswave", "cps1", "cps2", "cps3",
	"daphne", "laserdisc", "singe", "model2", "model3", "hikaru", "triforce", "chihiro", "gaelco",
	"lindbergh", "namco2x6", "namco22", "teknoparrot", "segastv", "hbmame", "arcade", "scummvm"]
## Arcade BIOS sets (files, not games).
const BIOS_SETS := ["neogeo", "pgm", "skns", "stvbios", "naomi", "naomi2", "awbios", "hod2bios", "decocass",
	"cpzn1", "cpzn2", "tps", "taitofx1", "atarisy1", "konamigx", "qsound", "megaplay", "megatech", "playch10",
	"isgsm", "segasp", "triforce", "chihiro", "hikaru", "f355bios", "airlbios", "naomigd", "ngcd"]
## Names that are never games.
const NOT_GAMES := ["readme", "manual", "bios", "setup", "install", "config", "update", "launcher", "unknown",
	"untitled", "gamelist", "license", "licence", "changelog", "sample", "default", "system", "folder"]
## Console names for Batocera's folders (the ones the shelf knows are spelt the same).
const SYSTEM_NAMES := {"3do": "3DO", "3ds": "Nintendo 3DS", "amiga500": "Amiga", "amiga1200": "Amiga 1200",
	"amigacd32": "Amiga CD32", "amstradcpc": "Amstrad CPC", "apple2": "Apple II", "arcade": "Arcade",
	"atari2600": "Atari 2600", "atari5200": "Atari 5200", "atari7800": "Atari 7800", "atari800": "Atari 800",
	"atarist": "Atari ST", "atomiswave": "Atomiswave", "c64": "C64", "c128": "C128", "vic20": "VIC-20",
	"colecovision": "ColecoVision", "daphne": "Laserdisc", "dos": "DOS", "dreamcast": "Dreamcast",
	"fbneo": "FinalBurn Neo", "fds": "Famicom Disk System", "gamecube": "GameCube", "gamegear": "Game Gear",
	"gb": "Game Boy", "gbc": "Game Boy Color", "gba": "Game Boy Advance", "gc": "GameCube",
	"intellivision": "Intellivision", "lynx": "Lynx", "mame": "MAME", "mastersystem": "Master System",
	"megacd": "Mega-CD", "megadrive": "Mega Drive", "msx1": "MSX", "msx2": "MSX2", "n64": "Nintendo 64",
	"nds": "Nintendo DS", "neogeo": "Neo Geo", "neogeocd": "Neo Geo CD", "nes": "NES",
	"ngp": "Neo Geo Pocket", "ngpc": "Neo Geo Pocket Color", "odyssey2": "Odyssey 2",
	"pcengine": "PC Engine", "pcenginecd": "PC Engine CD", "pcfx": "PC-FX", "pico8": "PICO-8",
	"pokemini": "Pokémon Mini", "ports": "Ports", "ps2": "PlayStation 2", "ps3": "PlayStation 3",
	"psp": "PSP", "psvita": "PS Vita", "psx": "PlayStation", "saturn": "Saturn", "scummvm": "ScummVM",
	"sega32x": "32X", "sg1000": "SG-1000", "snes": "Super Nintendo", "supergrafx": "SuperGrafx",
	"switch": "Switch", "tic80": "TIC-80", "arduboy": "Arduboy", "vectrex": "Vectrex",
	"virtualboy": "Virtual Boy", "wii": "Wii", "wiiu": "Wii U", "wswan": "WonderSwan",
	"wswanc": "WonderSwan Color", "x68000": "X68000", "xbox": "Xbox", "xbox360": "Xbox 360",
	"zx81": "ZX81", "zxspectrum": "ZX Spectrum", "naomi": "NAOMI", "cps1": "CPS-1", "cps2": "CPS-2",
	"cps3": "CPS-3", "model2": "Model 2", "model3": "Model 3", "segastv": "ST-V", "satellaview": "Satellaview",
	"sufami": "SuFami Turbo", "n64dd": "64DD", "gx4000": "GX4000", "channelf": "Channel F",
	"o2em": "Odyssey 2", "thomson": "Thomson", "oricatmos": "Oric", "bbc": "BBC Micro",
	"electron": "Acorn Electron", "samcoupe": "SAM Coupé", "pc88": "PC-88", "pc98": "PC-98",
	"windows": "Windows", "flash": "Flash", "openbor": "OpenBOR", "easyrpg": "EasyRPG",
	"lutro": "Lutro", "uzebox": "Uzebox", "wasm4": "WASM-4", "vircon32": "Vircon32"}
## Letters with accents, as plain ones (POKÉMON is POKEMON).
const ACCENTS := {"à": "a", "á": "a", "â": "a", "ã": "a", "ä": "a", "å": "a", "ç": "c", "è": "e", "é": "e",
	"ê": "e", "ë": "e", "ì": "i", "í": "i", "î": "i", "ï": "i", "ñ": "n", "ò": "o", "ó": "o", "ô": "o",
	"õ": "o", "ö": "o", "ø": "o", "ù": "u", "ú": "u", "û": "u", "ü": "u", "ý": "y", "ÿ": "y"}
## Marks that can sit inside one word and are taken out (Q*BERT, PAC-MAN, YOSHI!).
const JOINERS := ["-", "'", "’", ".", "*", "!", "?", "™", "®", "©", "·"]

static var _tags: RegEx
static var _es_names := {}
static var _es_read := false


# --- one name ---------------------------------------------------------------------------
## A game's name without its tags: (USA), [!], {...}, with &amp; and so on read as
## the characters they stand for. "" if nothing is left.
static func untagged(raw: String) -> String:
	if _tags == null:
		_tags = RegEx.create_from_string("\\([^)]*\\)|\\[[^\\]]*\\]|\\{[^}]*\\}")
	var s := raw.xml_unescape() if raw.find("&") >= 0 else raw
	return _tags.sub(s, "", true).strip_edges()


## The name as a hidden name for Library ("tetris"), or "" if it can't be one: 4 to 8
## letters a to z once its tags, accents and joining marks are taken off, from one word
## or two ("Tetris (USA)" -> "tetris", "Pac-Man" -> "pacman", "Dig Dug" -> "digdug",
## "Doom 64" -> "", "Super Mario Land" -> ""). If the whole name can't be one, its main
## title can ("Metroid: Zero Mission" -> "metroid").
static func clean_name(raw: String) -> String:
	return "".join(name_words(raw))


## The words of the name clean_name() gives (["dig", "dug"]), or [] if it can't be one.
static func name_words(raw: String) -> PackedStringArray:
	var whole := untagged(raw)
	var words := _words_of(whole)
	if words.is_empty():
		var main := main_title(whole)
		if main != whole:
			words = _words_of(main)
	return words


## The part of a name before its subtitle: before the first colon, or a dash with a
## space each side ("Metroid - Zero Mission" -> "Metroid"). The name itself if it has none.
static func main_title(name: String) -> String:
	var cut := name.length()
	for mark in [":", " - ", " – ", " — "]:
		var at := name.find(mark)
		if at > 0 and at < cut:
			cut = at
	return name.substr(0, cut).strip_edges()


## One or two words that make 4 to 8 letters together, each cleaned: [] if not.
static func _words_of(name: String) -> PackedStringArray:
	var parts := name.replace("_", " ").replace("\t", " ").split(" ", false)
	if parts.is_empty() or parts.size() > 2:
		return PackedStringArray()
	var words := PackedStringArray()
	var letters := 0
	for part in parts:
		var w := _clean_word(part)
		if w == "":
			return PackedStringArray()
		words.append(w)
		letters += w.length()
	if letters < SHORTEST or letters > LONGEST or NOT_GAMES.has("".join(words)):
		return PackedStringArray()
	return words


## One word in a to z, with accents and joining marks taken off ("Pac-Man" -> "pacman"),
## or "" if anything else is in it (a digit, a colon ...).
static func _clean_word(word: String) -> String:
	var out := ""
	for ch in word.to_lower():
		if JOINERS.has(ch):
			continue
		var letter: String = ACCENTS.get(ch, ch)
		if letter < "a" or letter > "z":
			return ""
		out += letter
	return out


## The hidden name a game's name gives, or "" if it can't be one or is blocked: neither
## the name nor either of its words may have a blocked fingerprint.
static func library_name(raw: String, blocked: Dictionary) -> String:
	var words := name_words(raw)
	var n := "".join(words)
	if n == "" or blocked.has(n.sha256_text()):
		return ""
	if words.size() > 1:
		for w in words:
			if blocked.has(w.sha256_text()):
				return ""
	return n


static func _is_bios(name: String, path: String) -> bool:
	return name.to_lower().find("bios") >= 0 or path.to_lower().find("bios") >= 0 \
		or BIOS_SETS.has(path.get_file().get_basename().to_lower())


# --- looking through the folders --------------------------------------------------------
## Everything found in the ROMs folder root: {version, root, scanned (Unix time), games
## (how many games there are), names: {name: [console folders it's in]}}.
## blocked: {fingerprint: true} for names never to use. progress (if valid) is called
## (deferred, so this can run on another thread) after each console folder with
## (folders done, all folders, games so far, the folder just done). stop: [true] stops it
## after the folder it's on (the app is closing); what it returns then has stopped: true.
static func scan(root: String, blocked: Dictionary, progress: Callable = Callable(), stop: Array = []) -> Dictionary:
	var names := {}
	var games := 0
	var folders := Array(DirAccess.get_directories_at(root)) if DirAccess.dir_exists_absolute(root) else []
	folders = folders.filter(func(f): return not str(f).begins_with("."))
	folders.sort()
	var done := 0
	for system in folders:
		if not stop.is_empty() and stop[0]:
			return {"stopped": true}
		var found := scan_system(root.path_join(system), system, blocked)
		games += int(found.games)
		for n in found.names:
			if not names.has(n):
				names[n] = []
			(names[n] as Array).append(system)
		done += 1
		if progress.is_valid():
			progress.call_deferred(done, folders.size(), games, system)
	return {"version": CACHE_VERSION, "root": root, "scanned": int(Time.get_unix_time_from_system()),
		"games": games, "names": names}


## One console folder: {games: how many games it has, names: {name: true}}. Each game
## is counted once, however many files it has (a CD game's .cue and .bin).
static func scan_system(dir: String, system: String, blocked: Dictionary) -> Dictionary:
	var seen := {}               # the files the game list has, hidden ones too
	var full := {}               # every game's name without tags, to count each once
	var names := {}
	var list := dir.path_join("gamelist.xml")
	if FileAccess.file_exists(list):
		for g in read_gamelist(list):
			var rel := _relative(str(g.path), dir)
			seen[rel] = true
			if bool(g.hidden) or _is_bios(str(g.name), rel):
				continue
			_add(str(g.name) if str(g.name) != "" else rel.get_file().get_basename(), full, names, blocked)
	if not CODE_NAMED.has(system):
		_walk(dir, "", 0, seen, full, names, blocked)
	return {"games": full.size(), "names": names}


static func _add(raw: String, full: Dictionary, names: Dictionary, blocked: Dictionary) -> void:
	var whole := untagged(raw).to_lower()
	if whole == "":
		return
	full[whole] = true
	var n := library_name(raw, blocked)
	if n != "":
		names[n] = true


## The game files in a console folder (and its own folders, a few deep) that its game
## list doesn't have. A folder with an extension (DOOM.PC, a PlayStation 3 game) is one
## game.
static func _walk(dir: String, rel: String, depth: int, seen: Dictionary, full: Dictionary, names: Dictionary, blocked: Dictionary) -> void:
	var d := DirAccess.open(dir.path_join(rel) if rel != "" else dir)
	if d == null:
		return
	for f in d.get_files():
		if f.begins_with(".") or f.begins_with("_"):
			continue
		var path := rel.path_join(f) if rel != "" else f
		var ext := f.get_extension().to_lower()
		if seen.has(path) or ext == "" or NOT_ROMS.has(ext) or _is_bios(f, path):
			continue
		_add(f.get_basename(), full, names, blocked)
	for sub in d.get_directories():
		if sub.begins_with(".") or sub.begins_with("_") or MEDIA_FOLDERS.has(sub.to_lower()):
			continue
		var path := rel.path_join(sub) if rel != "" else sub
		var ext := sub.get_extension()
		if ext != "" and ext.length() <= 8 and ext.is_valid_identifier():     # DOOM.PC: a game
			if not seen.has(path) and not _is_bios(sub, path):
				_add(sub.get_basename(), full, names, blocked)
		elif depth < DEPTH:
			_walk(dir, path, depth + 1, seen, full, names, blocked)


## A game list path ("./Tetris (USA).gb", or the whole path) as a path inside its folder.
static func _relative(path: String, dir: String) -> String:
	var p := path.strip_edges()
	if p.begins_with("./"):
		p = p.substr(2)
	elif p.begins_with(dir + "/"):
		p = p.substr(dir.length() + 1)
	return p.trim_suffix("/")


## The games in a gamelist.xml: [{path, name, hidden}]. Folders' entries are left out.
static func read_gamelist(path: String) -> Array:
	var out := []
	var x := XMLParser.new()
	if x.open(path) != OK:
		return out
	var cur = null
	var field := ""
	while x.read() == OK:
		match x.get_node_type():
			XMLParser.NODE_ELEMENT:
				var tag := x.get_node_name()
				field = ""
				if tag == "game":
					cur = null if x.is_empty() else {"path": "", "name": "", "hidden": false}
				elif cur != null and tag in ["path", "name", "hidden"]:
					field = "" if x.is_empty() else tag
				elif (cur != null or tag == "folder") and not x.is_empty():
					x.skip_section()                 # a description, a picture ... or a folder
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if cur != null and field != "":
					var t := x.get_node_data()
					if field == "hidden":
						cur.hidden = t.strip_edges().to_lower() == "true"
					else:
						cur[field] = str(cur[field]) + t
			XMLParser.NODE_ELEMENT_END:
				if x.get_node_name() == "game" and cur != null:
					cur.name = str(cur.name).strip_edges()
					out.append(cur)
					cur = null
				field = ""
	return out


# --- what was found ---------------------------------------------------------------------
static func cache_path() -> String:
	return Settings.data_dir().path_join(CACHE_FILE)


## What the last look found, or {} if there hasn't been one (or the file is damaged).
static func load_cache() -> Dictionary:
	if not FileAccess.file_exists(cache_path()):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(cache_path())) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	if int(d.get("version", 0)) != CACHE_VERSION or not d.get("names") is Dictionary:
		return {}
	d.games = int(d.get("games", 0))
	d.scanned = int(d.get("scanned", 0))
	return d


static func save_cache(lib: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(Settings.data_dir())
	var f := FileAccess.open(cache_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(lib))
		f.close()


## A name to guess, never the one just played (unless it's the only one).
static func pick(names: PackedStringArray, rng: RandomNumberGenerator, avoid: String = "") -> String:
	if names.is_empty():
		return ""
	var n := names[rng.randi_range(0, names.size() - 1)]
	if n == avoid and names.size() > 1:
		n = names[(names.find(n) + 1) % names.size()]
	return n


# --- consoles ---------------------------------------------------------------------------
## A console folder's name for people: "gba" -> "Game Boy Advance". Unknown folders take
## the name Batocera's own systems list gives them, or else the folder's name.
static func console_name(system: String) -> String:
	var s := system.to_lower()
	if SYSTEM_NAMES.has(s):
		return SYSTEM_NAMES[s]
	var named := Catalog.system_name(s)
	if named != s.to_upper():
		return named
	if not _es_read:
		_es_read = true
		var path := Settings.arg("es-systems")
		_es_names = es_system_names(path if path != "" else ES_SYSTEMS)
	return str(_es_names.get(s, system.to_upper()))


## {folder: full name} from an es_systems.cfg like Batocera's (--es-systems=<file> sets
## which one console_name reads, for tests).
static func es_system_names(path: String) -> Dictionary:
	var out := {}
	var x := XMLParser.new()
	if not FileAccess.file_exists(path) or x.open(path) != OK:
		return out
	var name := ""
	var full := ""
	var field := ""
	while x.read() == OK:
		match x.get_node_type():
			XMLParser.NODE_ELEMENT:
				field = x.get_node_name() if not x.is_empty() else ""
				if field == "system":
					name = ""
					full = ""
			XMLParser.NODE_TEXT:
				if field == "name":
					name = x.get_node_data().strip_edges()
				elif field == "fullname":
					full = x.get_node_data().strip_edges()
			XMLParser.NODE_ELEMENT_END:
				if x.get_node_name() == "system" and name != "" and full != "":
					out[name.to_lower()] = full
				field = ""
	return out


## The clue: which consoles you have the game on. "You have it on Game Boy and NES."
## It names up to three, and fewer if their names are long ("... and 2 more"), so it
## stays one line on the game screen (at most longest letters).
static func clue(systems: Array, longest: int = 62) -> String:
	var names := []
	for s in systems:
		var n := console_name(str(s))
		if not names.has(n):
			names.append(n)
	if names.is_empty():
		return "You have it in your games."
	var text := ""
	for shown in range(mini(3, names.size()), 0, -1):
		var more := names.size() - shown
		if more == 0:
			text = "You have it on %s." % (names[0] if shown == 1 else
				"%s and %s" % [", ".join(names.slice(0, shown - 1)), names[shown - 1]])
		else:
			text = "You have it on %s and %d more." % [", ".join(names.slice(0, shown)), more]
		if text.length() <= longest:
			break
	return text


## 190000 -> "190,000"
static func grouped(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out
