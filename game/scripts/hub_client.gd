extends Node
## Homebrew Shelf v0.1.1 - talks to Homebrew Hub (https://hh3.gbdev.io).
##
## One request at a time, pages of 10 (the API's limit), and a 24-hour cache on
## disk so browsing is quick and the service isn't asked twice for the same page.

const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")
const CACHE_HOURS := 24.0

signal download_progress(done: int, total: int)


## A page of entries: {ok, entries, results, page_total, page_current, error}.
func search(platform: String, page: int, by_title: bool, games_only: bool = false) -> Dictionary:
	var url := Catalog.search_url(platform, page, by_title, games_only)
	var cached = _cache_get(url)
	if cached != null:
		return _page(cached)
	var r: Dictionary = await _fetch(url)
	if not r.ok:
		return {"ok": false, "error": r.error, "entries": []}
	var data = JSON.parse_string(r.body.get_string_from_utf8())
	if not (data is Dictionary) or not data.has("entries"):
		return {"ok": false, "error": "Homebrew Hub sent an unexpected answer.", "entries": []}
	_cache_put(url, data)
	return _page(data)


## How many entries each platform has: {"GB": 689, ...}. Games only by default.
func counts(games_only: bool = true) -> Dictionary:
	var out := {}
	for p in Catalog.PLATFORMS:
		var r := await search(p, 1, false, games_only)
		out[p] = int(r.get("results", 0)) if r.ok else -1
	return out


static func _page(data: Dictionary) -> Dictionary:
	return {"ok": true, "entries": data.get("entries", []), "results": int(data.get("results", 0)),
		"page_total": int(data.get("page_total", 1)), "page_current": int(data.get("page_current", 1)), "error": ""}


## Download a URL to a file (written as <path>.part, then renamed). {ok, error, bytes}.
func download(url: String, path: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var part := path + ".part"
	var req := HTTPRequest.new()
	add_child(req)
	Settings.configure_internet(req)
	req.download_file = part
	req.timeout = 120.0
	var watcher := func():
		while is_instance_valid(req) and req.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
			download_progress.emit(req.get_downloaded_bytes(), req.get_body_size())
			await get_tree().create_timer(0.1).timeout
	var err := req.request(url, ["User-Agent: " + Settings.USER_AGENT])
	if err != OK:
		req.queue_free()
		return {"ok": false, "error": "Could not start the download (%s)." % error_string(err)}
	watcher.call()
	var res: Array = await req.request_completed
	req.queue_free()
	var result: int = res[0]
	var code: int = res[1]
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": _why(result, code)}
	var size := 0
	var fa := FileAccess.open(part, FileAccess.READ)
	if fa:
		size = fa.get_length()
		fa.close()
	if size == 0:
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": "The download was empty."}
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(part, path)
	return {"ok": true, "error": "", "bytes": size}


## A cached screenshot for an entry (downloaded once), or "" if there is none.
func screenshot(entry: Dictionary) -> String:
	var name := Catalog.screenshot_name(entry)
	if name == "":
		return ""
	var path := Settings.cache_dir().path_join("img").path_join("%s.%s" % [str(entry.get("slug", "x")), Catalog.ext_of(name)])
	if FileAccess.file_exists(path):
		return path
	var r := await download(Catalog.file_url(entry, name), path)
	return path if r.ok else ""


func _fetch(url: String) -> Dictionary:
	var req := HTTPRequest.new()
	add_child(req)
	Settings.configure_internet(req)
	req.timeout = 30.0
	var err := req.request(url, ["User-Agent: " + Settings.USER_AGENT, "Accept: application/json"])
	if err != OK:
		req.queue_free()
		return {"ok": false, "error": "Could not reach Homebrew Hub (%s)." % error_string(err)}
	var res: Array = await req.request_completed
	req.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return {"ok": false, "error": _why(res[0], res[1])}
	return {"ok": true, "body": res[3]}


static func _why(result: int, code: int) -> String:
	if result == HTTPRequest.RESULT_CANT_CONNECT or result == HTTPRequest.RESULT_CANT_RESOLVE:
		return "No internet connection, or Homebrew Hub is unreachable."
	if result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return "A secure connection to Homebrew Hub could not be made."
	if result == HTTPRequest.RESULT_TIMEOUT:
		return "Homebrew Hub took too long to answer."
	if result != HTTPRequest.RESULT_SUCCESS:
		return "The connection failed (error %d)." % result
	return "Homebrew Hub answered with error %d." % code


func _cache_path(url: String) -> String:
	return Settings.cache_dir().path_join(url.md5_text() + ".json")


func _cache_get(url: String):
	var p := _cache_path(url)
	if not FileAccess.file_exists(p):
		return null
	var age := Time.get_unix_time_from_system() - FileAccess.get_modified_time(p)
	if age > CACHE_HOURS * 3600.0:
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(p))
	return data if data is Dictionary else null


func _cache_put(url: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(Settings.cache_dir())
	var f := FileAccess.open(_cache_path(url), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func clear_cache() -> void:
	var d := DirAccess.open(Settings.cache_dir())
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".json"):
			d.remove(f)
