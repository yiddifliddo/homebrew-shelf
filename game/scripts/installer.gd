extends Node
## Homebrew Shelf v0.11.1 - installs and removes games.
##
## Install: pick the ROM, download it into <roms>/<system>/, download a screenshot
## into <roms>/<system>/images/ (a TIC-80 game's picture is the cover inside its
## cartridge, saved there as a PNG), and tell EmulationStation through its local
## service (/addgames/<system>), the way Batocera's own tools add games. Every
## install is recorded in installed.json so it can be removed cleanly.
## Games from the GitHub list are downloaded to a temporary file first and only
## installed if its size and SHA-256 fingerprint match the checked copy; when the
## file is a zip, just the game is taken out of it.
## A Port (a whole game with its own launcher) is unpacked into <roms>/ports/: only
## its launcher, its .data/<folder>/ and its own images and manual, never anything
## else. Every file is recorded, so uninstalling removes exactly those files and
## leaves anything the game made itself (settings and saves) where it is.
## A fan patch makes a patched copy of a game you already own (scripts/patcher.gd),
## beside it in its ROM folder under its own name. Removing it removes only that copy.
## locations() says where an install's files are and how big they are, for the
## Installed games screen; a game whose file has been deleted or moved since shows
## there as missing, and removing it just tidies up its record.
## precheck() says why a game can't be installed before anything is downloaded.

const Catalog = preload("res://scripts/catalog.gd")
const Curated = preload("res://scripts/curated.gd")
const Settings = preload("res://scripts/settings.gd")
const Patcher = preload("res://scripts/patcher.gd")
const Tic80Cart = preload("res://scripts/tic80_cart.gd")

signal progress(text: String, fraction: float)
signal transfer(done: int, total: int)        ## bytes of the game's download so far

var hub: Node = null                 ## hub_client.gd
var _installed := {}


func _ready() -> void:
	_load()


func is_installed(slug: String) -> bool:
	return _installed.has(slug) and FileAccess.file_exists(str(_installed[slug].get("rom", "")))


func installed() -> Dictionary:
	return _installed


## True if a game is recorded but its main file (game, launcher or patched copy) is gone.
func is_missing(slug: String) -> bool:
	return _installed.has(slug) and not FileAccess.file_exists(str(_installed[slug].get("rom", "")))


## Where an install's files are, for the Installed games screen:
## [{what, path, size (bytes; -1 if gone), files (how many are there), removes (bool:
## removed with the game)}]. A Port's game folder and artwork are counted together.
static func locations(e: Dictionary) -> Array:
	var out := []
	var rom := str(e.get("rom", ""))
	var port_dir := str(e.get("port_dir", ""))
	if port_dir != "":
		out.append(_location("Launcher", rom, [rom]))
		var inside := []
		var art := []
		for p in e.get("files", []):
			if str(p) != rom:
				(inside if str(p).begins_with(port_dir + "/") else art).append(str(p))
		out.append(_location("Game folder", port_dir, inside))
		if not art.is_empty():
			out.append(_location("Artwork", str(art[0]).get_base_dir(), art))
	elif str(e.get("source", "")) == "patch":
		out.append(_location("Patched copy", rom, [rom]))
		out.append(_location("Made from your game", str(e.get("base", "")), [str(e.get("base", ""))], false))
		out.append(_location("Patch", str(e.get("patch", "")), [str(e.get("patch", ""))], false))
	else:
		out.append(_location("Game file", rom, [rom]))
		if str(e.get("image", "")) != "":
			out.append(_location("Screenshot", str(e.image), [str(e.image)]))
	return out


static func _location(what: String, path: String, files: Array, removes: bool = true) -> Dictionary:
	var size := 0
	var found := 0
	for p in files:
		var f := FileAccess.open(str(p), FileAccess.READ) if FileAccess.file_exists(str(p)) else null
		if f:
			size += f.get_length()
			found += 1
	return {"what": what, "path": path, "size": size if found > 0 or files.is_empty() else -1,
		"files": found, "removes": removes}


## A size for people: "512 bytes", "64 KB", "3.4 MB", "1.2 GB".
static func size_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d byte%s" % [bytes, "" if bytes == 1 else "s"]
	if bytes < 1024 * 1024:
		return "%d KB" % roundi(bytes / 1024.0)
	if bytes < 1024 * 1024 * 1024:
		var mb := bytes / 1048576.0
		return ("%.1f MB" % mb) if mb < 10.0 else ("%d MB" % roundi(mb))
	return "%.1f GB" % (bytes / 1073741824.0)


## Games installed from the shelf for a console (patched copies aren't counted here).
func count_for(system: String) -> int:
	return _installed.values().filter(func(e): return e.get("system", "") == system and e.get("source", "") != "patch").size()


## How many patched copies have been made.
func patch_count() -> int:
	return _installed.values().filter(func(e): return e.get("source", "") == "patch").size()


## Make the patched copy for a "ready" patch from Patcher.scan(). {ok, error, rom, registered}
## The patching runs off the main thread, so the screen keeps moving.
func install_patch(info: Dictionary) -> Dictionary:
	var slug := str(info.get("id", ""))
	if slug == "" or str(info.get("kind", "")) != "ready":
		return {"ok": false, "error": "This patch can't be used."}
	if is_installed(slug):
		return {"ok": false, "error": "The patched copy has already been made."}
	progress.emit("Patching your copy of the game ...", 0.4)
	var t := Thread.new()
	t.start(Patcher.make.bind(info))
	while t.is_alive():
		await get_tree().process_frame
	var r: Dictionary = t.wait_to_finish()
	if not r.ok:
		return r
	var rom := str(r.rom)
	var system := str(info.base.system)
	progress.emit("Adding it to Batocera ...", 0.9)
	var reg := await _es_post("/addgames/" + system, Patcher.gamelist_xml(info, rom))
	_installed[slug] = {"system": system, "rom": rom, "title": rom.get_file().get_basename(),
		"developer": "Fan patch", "source": "patch", "patch": str(info.path),
		"base": str(info.base.path), "installed": Time.get_datetime_string_from_system()}
	_save()
	return {"ok": true, "error": "", "rom": rom, "registered": reg}


## Where an installed game came from, for Installed games: "homebrew-hub", "github",
## "arduboy-collection" or "tic80.com".
static func source_of(entry: Dictionary) -> String:
	if Catalog.from_collection(entry):
		return "arduboy-collection"
	if Catalog.from_tic80_site(entry):
		return "tic80.com"
	return "github" if Catalog.is_github(entry) else "homebrew-hub"


## Why this game can't be installed right now, or "" if it can. Checked before
## anything is downloaded (and before the loading screen starts): no game file,
## no emulator, the folder can't be opened, not enough space, or a Port that is
## already in the Ports folder but wasn't installed by Homebrew Shelf.
func precheck(entry: Dictionary) -> String:
	var slug := str(entry.get("slug", ""))
	var file := Catalog.pick_rom(entry)
	if file.is_empty():
		return "This entry has no game file Batocera can run."
	var target := Catalog.target_for(entry, file)
	if target.is_empty():
		return "Batocera has no emulator for this file type."
	if Catalog.is_port(entry):
		var port: Dictionary = entry.port
		var ports := Settings.roms_root().path_join("ports")
		DirAccess.make_dir_recursive_absolute(ports)
		var pdir := DirAccess.open(ports)
		if pdir == null:
			return "The Ports folder %s can't be opened." % ports
		var need := int(file.get("size", 0)) + int(port.get("unpacked_size", 0)) + 64 * 1024 * 1024
		if pdir.get_space_left() < need:
			return "There isn't enough free space: %d MB is needed." % (need / 1048576)
		var launcher := str(port.get("launcher", ""))
		if FileAccess.file_exists(ports.path_join(launcher)) and not is_installed(slug):
			return ("%s is already in your Ports folder, put there another way, so it's left alone. "
				+ "To let Homebrew Shelf install and update it, delete %s from Ports and press Install again. "
				+ "Its saves are kept.") % [str(entry.get("title", "")), launcher]
		return ""
	var folder := Settings.roms_root().path_join(target.system)
	DirAccess.make_dir_recursive_absolute(folder)
	var dir := DirAccess.open(folder)
	if dir == null:
		return "The ROM folder %s can't be opened." % folder
	if dir.get_space_left() < 64 * 1024 * 1024:
		return "There is less than 64 MB of free space."
	return ""


## {ok, error, rom, registered}
func install(entry: Dictionary) -> Dictionary:
	var slug := str(entry.get("slug", ""))
	var why := precheck(entry)
	if why != "":
		return {"ok": false, "error": why}
	var file := Catalog.pick_rom(entry)
	var target := Catalog.target_for(entry, file)
	if Catalog.is_port(entry):
		return await _install_port(entry, file)
	var folder := Settings.roms_root().path_join(target.system)
	var base := Catalog.rom_base(entry, target.system)       # never surf.tic or console.tic
	var rom := folder.path_join("%s.%s" % [base, target.ext])
	if FileAccess.file_exists(rom) and not is_installed(slug):
		rom = folder.path_join("%s (%s).%s" % [base, slug, target.ext])     # someone else's file
	progress.emit("Downloading %s ..." % str(entry.get("title", "")), 0.0)
	var on_bytes := func(done: int, total: int):
		progress.emit("Downloading %s ..." % str(entry.get("title", "")), float(done) / total if total > 0 else 0.0)
		transfer.emit(done, total)
	hub.download_progress.connect(on_bytes)
	var r: Dictionary
	if Catalog.is_github(entry):
		r = await _fetch_checked(file, rom)
	else:
		r = await hub.download(Catalog.file_url_for(entry, file), rom)
	hub.download_progress.disconnect(on_bytes)
	if not r.ok:
		return {"ok": false, "error": r.error, "report": r.get("report", false)}
	# a screenshot for Batocera's list (optional)
	var image := ""
	var shot := Catalog.screenshot_url(entry)
	if shot != "":
		progress.emit("Getting the screenshot ...", 1.0)
		var img_path := folder.path_join("images").path_join("%s-image.%s" % [rom.get_file().get_basename(), Catalog.ext_of(shot)])
		var ri: Dictionary = await hub.download(shot, img_path)
		if ri.ok:
			image = img_path
	elif target.system == "tic80" and Catalog.uses_cart_cover(entry):   # the cover inside the cartridge
		var cover := folder.path_join("images").path_join("%s-image.png" % rom.get_file().get_basename())
		if Tic80Cart.save_cover(rom, cover):
			image = cover
	_installed[slug] = {"system": target.system, "rom": rom, "image": image, "title": str(entry.get("title", "")),
		"developer": Catalog.developer_text(entry), "source": source_of(entry),
		"installed": int(Time.get_unix_time_from_system())}
	_save()
	progress.emit("Adding it to Batocera's game list ...", 1.0)
	var reg := await _es_post("/addgames/" + target.system, Catalog.gamelist_xml(entry, rom, image))
	return {"ok": true, "error": "", "rom": rom, "registered": reg}


## A Port: download the zip, check it, unpack its own files into the Ports folder,
## and add it to Batocera's Ports list with its own artwork. {ok, error, rom, registered}
func _install_port(entry: Dictionary, file: Dictionary) -> Dictionary:
	var slug := str(entry.get("slug", ""))
	var title := str(entry.get("title", ""))
	var port: Dictionary = entry.port
	var folder := Settings.roms_root().path_join("ports")
	var launcher := folder.path_join(str(port.launcher))      # precheck() made sure it's ours, or not there
	progress.emit("Downloading %s ..." % title, 0.0)
	var on_bytes := func(done: int, total: int):
		progress.emit("Downloading %s ..." % title, float(done) / total if total > 0 else 0.0)
		transfer.emit(done, total)
	hub.download_progress.connect(on_bytes)
	var tmp := Settings.cache_dir().path_join("download").path_join(str(file.get("url", "port.zip")).get_file())
	var r: Dictionary = await hub.download(str(file.get("url", "")), tmp, int(file.get("size", 0)))
	hub.download_progress.disconnect(on_bytes)
	if not r.ok:
		return {"ok": false, "error": r.error, "report": r.get("report", false)}
	if not verify(tmp, str(file.get("sha256", "")), int(file.get("size", 0))):
		DirAccess.remove_absolute(tmp)
		return {"ok": false, "error": "The download didn't match the checked copy of this game, so it was not installed.", "report": true}
	progress.emit("Unpacking %s ..." % title, 1.0)
	await get_tree().process_frame
	var x := extract_port(tmp, port, folder)
	DirAccess.remove_absolute(tmp)
	if not x.ok:
		return {"ok": false, "error": x.error, "report": true}
	var art := port_artwork(x.files, port, folder)
	_installed[slug] = {"system": "ports", "rom": launcher, "image": "", "files": x.files,
		"port_dir": folder.path_join(".data").path_join(str(port.folder)), "title": title,
		"developer": Catalog.developer_text(entry), "source": "github", "installed": int(Time.get_unix_time_from_system())}
	_save()
	progress.emit("Adding it to Batocera's Ports list ...", 1.0)
	var reg := await _es_post("/addgames/ports", Catalog.gamelist_xml(entry, launcher, art.image, art))
	return {"ok": true, "error": "", "rom": launcher, "registered": reg}


## Which files of a Port's zip to install, or why not. A Port may only bring its
## launcher, files under .data/<folder>/, and images/<folder>-* and manuals/<folder>-*.
## {ok, error, files}
static func port_plan(members: PackedStringArray, port: Dictionary) -> Dictionary:
	var launcher := str(port.get("launcher", ""))
	var folder := str(port.get("folder", ""))
	var files := []
	for m in members:
		if m.ends_with("/"):
			continue                                  # folders are made as needed
		var parts := m.split("/")
		if m.begins_with("/") or m.contains("\\") or m.contains(":") or parts.has("..") or parts.has(".") or parts.has(""):
			return {"ok": false, "error": "The package has an unsafe file name (%s), so it was not installed." % m, "files": []}
		var own := m == launcher or m.begins_with(".data/%s/" % folder) \
			or (parts.size() == 2 and parts[0] in ["images", "manuals"] and parts[1].begins_with(folder + "-"))
		if not own:
			return {"ok": false, "error": "The package has a file outside its own folders (%s), so it was not installed." % m, "files": []}
		files.append(m)
	if not files.has(launcher):
		return {"ok": false, "error": "The package has no launcher (%s), so it was not installed." % launcher, "files": []}
	return {"ok": true, "error": "", "files": files}


## Unpack a Port's own files into the Ports folder. Launchers and programs are made
## runnable. On any problem, whatever was written is removed again. {ok, error, files}
static func extract_port(zip_path: String, port: Dictionary, ports_dir: String) -> Dictionary:
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		return {"ok": false, "error": "The downloaded package couldn't be opened.", "files": []}
	var plan := port_plan(z.get_files(), port)
	if not plan.ok:
		z.close()
		return plan
	var written := []
	var total := 0
	var err := ""
	for m in plan.files:
		var data := z.read_file(m)
		total += data.size()
		if total > Curated.MAX_PORT_UNPACKED:
			err = "The package is bigger than expected, so it was not installed."
			break
		var out := ports_dir.path_join(m)
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var f := FileAccess.open(out, FileAccess.WRITE)
		if f == null:
			err = "A file couldn't be written to the Ports folder (%s)." % m
			break
		f.store_buffer(data)
		f.close()
		written.append(out)
		if m.ends_with(".sh") or m.ends_with(".x86_64"):
			FileAccess.set_unix_permissions(out, 0x1ED)        # rwxr-xr-x
	z.close()
	if err != "":
		for p in written:
			DirAccess.remove_absolute(p)
		remove_empty_dirs(ports_dir.path_join(".data").path_join(str(port.get("folder", ""))))
		return {"ok": false, "error": err, "files": []}
	return {"ok": true, "error": "", "files": written}


## A Port's own artwork for Batocera's list: images/<folder>-image, -marquee and
## -thumb, and its manual.
static func port_artwork(files: Array, port: Dictionary, ports_dir: String) -> Dictionary:
	var art := {"image": "", "marquee": "", "thumbnail": "", "manual": ""}
	var folder := str(port.get("folder", ""))
	for p in files:
		var rel := str(p).trim_prefix(ports_dir + "/")
		var base := rel.get_file().get_basename()
		if rel.begins_with("images/"):
			if base == folder + "-image":
				art.image = p
			elif base == folder + "-marquee":
				art.marquee = p
			elif base == folder + "-thumb" or base == folder + "-thumbnail":
				art.thumbnail = p
		elif rel.begins_with("manuals/") and art.manual == "":
			art.manual = p
	return art


## Remove empty folders inside path, then path itself if it is empty. Folders that
## still hold something (such as a game's saves) are kept.
static func remove_empty_dirs(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = true
	for sub in d.get_directories():
		remove_empty_dirs(path.path_join(sub))
	d = DirAccess.open(path)
	d.include_hidden = true
	if d.get_files().is_empty() and d.get_directories().is_empty():
		DirAccess.remove_absolute(path)


## Download a GitHub-list file to a temporary place, check it, then put the game in
## the ROM folder. Nothing reaches the ROM folder unless the check passes. {ok, error}
func _fetch_checked(file: Dictionary, rom: String) -> Dictionary:
	var size := int(file.get("size", 0))
	var tmp := Settings.cache_dir().path_join("download").path_join(str(file.get("url", "game")).get_file())
	var r: Dictionary = await hub.download(str(file.get("url", "")), tmp, size)
	if not r.ok:
		return r
	if not verify(tmp, str(file.get("sha256", "")), size):
		DirAccess.remove_absolute(tmp)
		return {"ok": false, "error": "The download didn't match the checked copy of this game, so it was not installed.", "report": true}
	var err := ""
	var broken := false            # the zip isn't what the list says (not a problem on this machine)
	var member := Catalog.rom_name(file)
	if member != str(file.get("filename", "")):
		err = extract_member(tmp, member, rom)
		if err == "" and not verify(rom, str(file.get("member_sha256", "")), int(file.get("member_size", 0))):
			DirAccess.remove_absolute(rom)
			err = "The game in the zip file didn't match the checked copy, so it was not installed."
		broken = err != "" and not err.contains("couldn't be written")
	else:
		if FileAccess.file_exists(rom):
			DirAccess.remove_absolute(rom)
		if DirAccess.copy_absolute(tmp, rom) != OK:
			err = "The game file couldn't be written to the ROM folder."
	DirAccess.remove_absolute(tmp)
	return {"ok": err == "", "error": err, "report": broken}


## True if the file at path is exactly this size and has this SHA-256 fingerprint.
static func verify(path: String, sha256: String, size: int) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var n := f.get_length()
	f.close()
	return n == size and FileAccess.get_sha256(path) == sha256.to_lower()


## Write one file from a zip to out_path. "" on success, otherwise why it failed.
static func extract_member(zip_path: String, member: String, out_path: String) -> String:
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		return "The downloaded zip file couldn't be opened."
	if not z.get_files().has(member):
		z.close()
		return "The game wasn't in the downloaded zip file."
	var data := z.read_file(member)
	z.close()
	if data.is_empty() or data.size() > Curated.MAX_BYTES:
		return "The game in the zip file was empty or too big."
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		return "The game file couldn't be written to the ROM folder."
	f.store_buffer(data)
	f.close()
	return ""


## {ok, error}
func uninstall(slug: String) -> Dictionary:
	if not _installed.has(slug):
		return {"ok": false, "error": "That game isn't installed by Homebrew Shelf."}
	var e: Dictionary = _installed[slug]
	var rom := str(e.get("rom", ""))
	await _es_post("/removegames/" + str(e.get("system", "")), Catalog.remove_xml(rom))
	var files: Array = e.get("files", [])
	for p in files + [rom, str(e.get("image", ""))]:
		if str(p) != "" and FileAccess.file_exists(str(p)):
			DirAccess.remove_absolute(str(p))
	if str(e.get("port_dir", "")) != "":
		remove_empty_dirs(str(e.port_dir))          # keeps the game's own saves, if any
	_installed.erase(slug)
	_save()
	return {"ok": true, "error": ""}


## POST to EmulationStation's local service. True if it accepted.
func _es_post(path: String, xml: String) -> bool:
	var code: int = await _es_send(path, xml)
	return code >= 200 and code < 300


## POST to EmulationStation's local service, and what it answered: its HTTP status
## (200 OK, 201 added, 204 "No game added / updated"), or 0 if it didn't answer.
func _es_send(path: String, xml: String) -> int:
	var req := HTTPRequest.new()
	add_child(req)
	req.timeout = 8.0
	var err := req.request(Settings.es_url() + path,
		["Content-type: application/x-www-form-urlencoded", "Accept: text/plain"], HTTPClient.METHOD_POST, xml)
	if err != OK:
		req.queue_free()
		return 0
	var res: Array = await req.request_completed
	req.queue_free()
	return int(res[1]) if res[0] == HTTPRequest.RESULT_SUCCESS else 0


func _registry_path() -> String:
	return Settings.data_dir().path_join("installed.json")


func _load() -> void:
	var p := _registry_path()
	if FileAccess.file_exists(p):
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary:
			_installed = d


func _save() -> void:
	DirAccess.make_dir_recursive_absolute(Settings.data_dir())
	var f := FileAccess.open(_registry_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_installed, "  "))
