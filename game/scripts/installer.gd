extends Node
## Homebrew Shelf v0.1.1 - installs and removes games.
##
## Install: pick the ROM, download it into <roms>/<system>/, download a screenshot
## into <roms>/<system>/images/, and tell EmulationStation through its local
## service (/addgames/<system>), the way Batocera's own tools add games. Every
## install is recorded in installed.json so it can be removed cleanly.

const Catalog = preload("res://scripts/catalog.gd")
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
	var r: Dictionary = await hub.download(Catalog.file_url(entry, str(file.filename)), rom)
	hub.download_progress.disconnect(on_bytes)
	if not r.ok:
		return {"ok": false, "error": r.error}
	# a screenshot for Batocera's list (optional)
	var image := ""
	var shot := Catalog.screenshot_name(entry)
	if shot != "":
		progress.emit("Getting the screenshot ...", 1.0)
		var img_path := folder.path_join("images").path_join("%s-image.%s" % [rom.get_file().get_basename(), Catalog.ext_of(shot)])
		var ri: Dictionary = await hub.download(Catalog.file_url(entry, shot), img_path)
		if ri.ok:
			image = img_path
	_installed[slug] = {"system": target.system, "rom": rom, "image": image, "title": str(entry.get("title", "")),
		"developer": Catalog.developer_text(entry), "installed": int(Time.get_unix_time_from_system())}
	_save()
	progress.emit("Adding it to Batocera's game list ...", 1.0)
	var reg := await _es_post("/addgames/" + target.system, Catalog.gamelist_xml(entry, rom, image))
	return {"ok": true, "error": "", "rom": rom, "registered": reg}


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
