extends Node
## Homebrew Shelf v0.2.0 - installs and removes games.
##
## Install: pick the ROM, download it into <roms>/<system>/, download a screenshot
## into <roms>/<system>/images/, and tell EmulationStation through its local
## service (/addgames/<system>), the way Batocera's own tools add games. Every
## install is recorded in installed.json so it can be removed cleanly.
## Games from the GitHub list are downloaded to a temporary file first and only
## installed if its size and SHA-256 fingerprint match the checked copy; when the
## file is a zip, just the game is taken out of it.

const Catalog = preload("res://scripts/catalog.gd")
const Curated = preload("res://scripts/curated.gd")
const Settings = preload("res://scripts/settings.gd")

signal progress(text: String, fraction: float)

var hub: Node = null                 ## hub_client.gd
var _installed := {}


func _ready() -> void:
	_load()


func is_installed(slug: String) -> bool:
	return _installed.has(slug) and FileAccess.file_exists(str(_installed[slug].get("rom", "")))


func installed() -> Dictionary:
	return _installed


func count_for(system: String) -> int:
	return _installed.values().filter(func(e): return e.get("system", "") == system).size()


## {ok, error, rom, registered}
func install(entry: Dictionary) -> Dictionary:
	var slug := str(entry.get("slug", ""))
	var file := Catalog.pick_rom(entry)
	if file.is_empty():
		return {"ok": false, "error": "This entry has no game file Batocera can run."}
	var target := Catalog.target_for(entry, file)
	if target.is_empty():
		return {"ok": false, "error": "Batocera has no emulator for this file type."}
	var folder := Settings.roms_root().path_join(target.system)
	DirAccess.make_dir_recursive_absolute(folder)
	var dir := DirAccess.open(folder)
	if dir == null:
		return {"ok": false, "error": "The ROM folder %s can't be opened." % folder}
	if dir.get_space_left() < 64 * 1024 * 1024:
		return {"ok": false, "error": "There is less than 64 MB of free space."}
	var base := Catalog.safe_name(str(entry.get("title", "")), slug)
	var rom := folder.path_join("%s.%s" % [base, target.ext])
	if FileAccess.file_exists(rom) and not is_installed(slug):
		rom = folder.path_join("%s (%s).%s" % [base, slug, target.ext])     # someone else's file
	progress.emit("Downloading %s ..." % str(entry.get("title", "")), 0.0)
	var on_bytes := func(done: int, total: int):
		progress.emit("Downloading %s ..." % str(entry.get("title", "")), float(done) / total if total > 0 else 0.0)
	hub.download_progress.connect(on_bytes)
	var r: Dictionary
	if Catalog.is_github(entry):
		r = await _fetch_checked(file, rom)
	else:
		r = await hub.download(Catalog.file_url_for(entry, file), rom)
	hub.download_progress.disconnect(on_bytes)
	if not r.ok:
		return {"ok": false, "error": r.error}
	# a screenshot for Batocera's list (optional)
	var image := ""
	var shot := Catalog.screenshot_url(entry)
	if shot != "":
		progress.emit("Getting the screenshot ...", 1.0)
		var img_path := folder.path_join("images").path_join("%s-image.%s" % [rom.get_file().get_basename(), Catalog.ext_of(shot)])
		var ri: Dictionary = await hub.download(shot, img_path)
		if ri.ok:
			image = img_path
	_installed[slug] = {"system": target.system, "rom": rom, "image": image, "title": str(entry.get("title", "")),
		"developer": Catalog.developer_text(entry), "source": "github" if Catalog.is_github(entry) else "homebrew-hub",
		"installed": int(Time.get_unix_time_from_system())}
	_save()
	progress.emit("Adding it to Batocera's game list ...", 1.0)
	var reg := await _es_post("/addgames/" + target.system, Catalog.gamelist_xml(entry, rom, image))
	return {"ok": true, "error": "", "rom": rom, "registered": reg}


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
		return {"ok": false, "error": "The download didn't match the checked copy of this game, so it was not installed."}
	var err := ""
	var member := Catalog.rom_name(file)
	if member != str(file.get("filename", "")):
		err = extract_member(tmp, member, rom)
		if err == "" and not verify(rom, str(file.get("member_sha256", "")), int(file.get("member_size", 0))):
			DirAccess.remove_absolute(rom)
			err = "The game in the zip file didn't match the checked copy, so it was not installed."
	else:
		if FileAccess.file_exists(rom):
			DirAccess.remove_absolute(rom)
		if DirAccess.copy_absolute(tmp, rom) != OK:
			err = "The game file couldn't be written to the ROM folder."
	DirAccess.remove_absolute(tmp)
	return {"ok": err == "", "error": err}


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
	for p in [rom, str(e.get("image", ""))]:
		if p != "" and FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_installed.erase(slug)
	_save()
	return {"ok": true, "error": ""}


## POST to EmulationStation's local service. True if it accepted.
func _es_post(path: String, xml: String) -> bool:
	var req := HTTPRequest.new()
	add_child(req)
	req.timeout = 8.0
	var err := req.request(Settings.es_url() + path,
		["Content-type: application/x-www-form-urlencoded", "Accept: text/plain"], HTTPClient.METHOD_POST, xml)
	if err != OK:
		req.queue_free()
		return false
	var res: Array = await req.request_completed
	req.queue_free()
	return res[0] == HTTPRequest.RESULT_SUCCESS and int(res[1]) >= 200 and int(res[1]) < 300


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
