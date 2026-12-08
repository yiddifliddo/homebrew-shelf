extends Node
## Homebrew Shelf v0.10.0 - finds games and downloads files.
##
## Game Boy, Game Boy Color, Game Boy Advance and NES pages come from Homebrew Hub
## (https://hh3.gbdev.io): one request at a time, pages of 10 (the API's limit), and
## a 24-hour cache on disk so the service isn't asked twice for the same page.
## Super Nintendo, Mega Drive, Master System, Ports, Arduboy and TIC-80 pages come from
## the hand-checked list of games on their authors' GitHub projects (curated.gd),
## shipped with the app. A TIC-80 game's picture is the cover inside its cartridge.

const Catalog = preload("res://scripts/catalog.gd")
const Curated = preload("res://scripts/curated.gd")
const Settings = preload("res://scripts/settings.gd")
const Tic80Cart = preload("res://scripts/tic80_cart.gd")
const CACHE_HOURS := 24.0

signal download_progress(done: int, total: int)

var _curated = null              ## the GitHub list, loaded on first use
## A download gives up when no new data arrives for this long (there is no overall
## limit, so a big file on a slow connection still finishes).
var stall_seconds := 30.0


## A page of entries: {ok, entries, results, page_total, page_current, error}.
func search(platform: String, page: int, by_title: bool, games_only: bool = false) -> Dictionary:
	if Catalog.GITHUB_PLATFORMS.has(platform):
		return Curated.page_of(curated(), platform, page, by_title, games_only)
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


## The games on the GitHub list.
func curated() -> Array:
	if _curated == null:
		_curated = Curated.load_list()
	return _curated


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


## Download a URL to a file (written as <path>.part, then renamed). {ok, error, bytes,
## report}. report is true when the download itself looks broken (the site said the
## file isn't there, or sent nothing or too much), not when the internet is down.
## max_bytes > 0 stops a download that grows past that size. It stops if no data
## arrives for stall_seconds, however long the whole download takes.
func download(url: String, path: String, max_bytes: int = 0) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var part := path + ".part"
	var req := HTTPRequest.new()
	add_child(req)
	Settings.configure_internet(req, url)
	req.download_file = part
	req.timeout = 0.0                # no overall limit: big files on slow links are fine
	if max_bytes > 0:
		req.body_size_limit = max_bytes
	var stalled := [false]
	var watcher := func():
		var last := -1
		var since := Time.get_ticks_msec()
		while is_instance_valid(req) and req.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
			var got := req.get_downloaded_bytes()
			download_progress.emit(got, req.get_body_size())
			if got != last:
				last = got
				since = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - since > int(stall_seconds * 1000.0):
				# Nothing new for too long: stop. cancel_request() doesn't finish the
				# request on its own, so finish it here as a timeout.
				stalled[0] = true
				req.cancel_request()
				req.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
				return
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
	if stalled[0]:
		DirAccess.remove_absolute(part)
		return {"ok": false, "report": false, "error": "The download from %s stopped (no data for %d seconds). Check the internet connection and try again." % [_site(url), int(stall_seconds)]}
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(part)
		var broken := (result == HTTPRequest.RESULT_SUCCESS and code >= 400) or result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED
		return {"ok": false, "error": _why(result, code, _site(url)), "report": broken}
	var size := 0
	var fa := FileAccess.open(part, FileAccess.READ)
	if fa:
		size = fa.get_length()
		fa.close()
	if size == 0:
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": "The download was empty.", "report": true}
	download_progress.emit(size, size)      # all of it (a quick download can end between updates)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(part, path)
	return {"ok": true, "error": "", "bytes": size}


## A cached screenshot for an entry (downloaded once), or "" if there is none.
func screenshot(entry: Dictionary) -> String:
	var url := Catalog.screenshot_url(entry)
	if url == "" and Catalog.uses_cart_cover(entry):
		return await cart_cover(entry)
	if url == "":
		return ""
	var path := Settings.cache_dir().path_join("img").path_join("%s.%s" % [str(entry.get("slug", "x")), Catalog.ext_of(url)])
	if FileAccess.file_exists(path):
		return path
	var r := await download(url, path)
	return path if r.ok else ""


## A TIC-80 game's picture: the cover its maker saved inside the cartridge, as a PNG
## in the cache, or "" if it has none. The cartridge (tens of KB) is downloaded once,
## must match its fingerprint, and stays in the cache.
func cart_cover(entry: Dictionary) -> String:
	var file := Catalog.pick_rom(entry)
	var sha := str(file.get("sha256", ""))
	var size := int(file.get("size", 0))
	if sha == "" or size <= 0:
		return ""
	var slug := str(entry.get("slug", "x"))
	var png := Settings.cache_dir().path_join("img").path_join(slug + ".png")
	if FileAccess.file_exists(png):
		return png
	var cart := Settings.cache_dir().path_join("carts").path_join(slug + ".tic")
	if not _matches(cart, sha, size):
		var r := await download(str(file.get("url", "")), cart, size)
		if not r.ok or not _matches(cart, sha, size):
			DirAccess.remove_absolute(cart)
			return ""
	return png if Tic80Cart.save_cover(cart, png) else ""


static func _matches(path: String, sha256: String, size: int) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	var n := f.get_length() if f else -1
	if f:
		f.close()
	return n == size and FileAccess.get_sha256(path) == sha256.to_lower()


func _fetch(url: String) -> Dictionary:
	var req := HTTPRequest.new()
	add_child(req)
	Settings.configure_internet(req, url)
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


## Who a URL belongs to, for error messages.
static func _site(url: String) -> String:
	if url.begins_with("https://tic80.com/"):
		return "tic80.com"
	return "GitHub" if url.contains("github") else "Homebrew Hub"


static func _why(result: int, code: int, site: String = "Homebrew Hub") -> String:
	if result == HTTPRequest.RESULT_CANT_CONNECT or result == HTTPRequest.RESULT_CANT_RESOLVE:
		return "No internet connection, or %s is unreachable." % site
	if result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return "A secure connection to %s could not be made." % site
	if result == HTTPRequest.RESULT_TIMEOUT:
		return "%s took too long to answer." % site
	if result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
		return "The file from %s was bigger than expected." % site
	if result != HTTPRequest.RESULT_SUCCESS:
		return "The connection failed (error %d)." % result
	return "%s answered with error %d." % [site, code]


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
