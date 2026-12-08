extends Node
## Homebrew Shelf v0.11.0 - keeps Homebrew Shelf itself up to date from its GitHub
## Releases page (github.com/yiddifliddo/homebrew-shelf/releases).
##
## check(): at most once a day (or whenever you ask), it asks GitHub for the newest
## release's version number. Nothing about you or your games is sent: it is the same
## kind of request a web browser makes to open that page.
## apply(): only after you say yes. It downloads the release's zip and its .sha256,
## and goes ahead only if the zip's SHA-256 fingerprint matches. Only Homebrew Shelf's
## own files are replaced: HomebrewShelf.sh and the files in .data/HomebrewShelf/ that
## the new zip brings. Your settings, install records and games (userdata/, and every
## other folder) are never touched. Each new file is written beside the old one first
## and only swapped in once all of them are written, so a failed update changes nothing.
## Restart: the launcher (HomebrewShelf.sh) starts the app again when it quits with
## RESTART_CODE, so the new version opens without going back to Batocera.
##
## For tests: --update-url=<url> asks somewhere else instead of GitHub, and
## --app-dir=<dir> says where Homebrew Shelf is installed (normally the folder the
## running program is in, .../ports/.data/HomebrewShelf).

const Settings = preload("res://scripts/settings.gd")

const RELEASES_PAGE := "github.com/yiddifliddo/homebrew-shelf/releases"
const CHECK_HOURS := 24.0
const RESTART_CODE := 42
const MAX_ZIP := 300 * 1024 * 1024
const MAX_UNPACKED := 600 * 1024 * 1024
const APP := "HomebrewShelf"
const LAUNCHER := "HomebrewShelf.sh"
const PROGRAM := ".data/HomebrewShelf/HomebrewShelf.x86_64"

signal progress(text: String, fraction: float)
signal transfer(done: int, total: int)

var hub: Node = null                 ## hub_client.gd, for the downloads
## The newest release GitHub told us about: {version, notes, date, zip_url, zip_size,
## sha_url}, or {} if we don't know yet.
var latest := {}


## True if version a is newer than version b ("0.6.1" > "0.6.0"; a leading v is ignored).
static func newer(a: String, b: String) -> bool:
	var pa := a.strip_edges().trim_prefix("v").split(".")
	var pb := b.strip_edges().trim_prefix("v").split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() and pa[i].is_valid_int() else 0
		var y := int(pb[i]) if i < pb.size() and pb[i].is_valid_int() else 0
		if x != y:
			return x > y
	return false


## The parts of GitHub's answer about a release that matter here, or {} if it has no
## package for Batocera.
static func parse_release(data: Dictionary) -> Dictionary:
	var version := str(data.get("tag_name", "")).strip_edges().trim_prefix("v")
	if version == "" or not version.replace(".", "").is_valid_int():
		return {}
	var want := "%s-v%s-batocera.zip" % [APP, version]
	var zip := {}
	var sha := {}
	var assets = data.get("assets", [])
	if assets is Array:
		for a in assets:
			if not (a is Dictionary):
				continue
			if str(a.get("name", "")) == want:
				zip = a
			elif str(a.get("name", "")) == want + ".sha256":
				sha = a
	if zip.is_empty() or sha.is_empty():
		return {}
	return {"version": version, "notes": clean_notes(str(data.get("body", ""))),
		"date": str(data.get("published_at", "")).left(10),
		"zip_url": str(zip.get("browser_download_url", "")), "zip_size": int(zip.get("size", 0)),
		"sha_url": str(sha.get("browser_download_url", ""))}


## Release notes as plain text for the Updates page: no Markdown marks, lines that
## were wrapped joined up again, nothing after a "---" line (the install steps), and
## short enough to fit (whole points only, then "more on the Releases page").
static func clean_notes(body: String, max_chars: int = 360) -> String:
	var link := RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)")
	var out := []
	var joinable := false                # the line before can be carried on
	for line in body.replace("\r", "").split("\n"):
		var t := line.strip_edges()
		if t == "---":
			break
		if t == "":
			joinable = false
			continue
		var heading := t.begins_with("#")
		while t.begins_with("#"):
			t = t.substr(1)
		t = link.sub(t, "$1", true).strip_edges().replace("**", "").replace("`", "")
		var bullet := t.begins_with("- ") or t.begins_with("* ")
		if bullet:
			t = "• " + t.substr(2)
		if joinable and not bullet and not heading:
			out[out.size() - 1] += " " + t
		else:
			out.append(t)
		joinable = not heading
	var s := "\n".join(out)
	if s.length() <= max_chars:
		return s
	# too long: keep whole points while they fit, and say where the rest is
	var kept := []
	var used := 0
	for line in out:
		if used + str(line).length() > max_chars:
			break
		kept.append(line)
		used += str(line).length() + 1
	if kept.is_empty():
		var cut := s.left(max_chars)
		return cut.left(maxi(cut.rfind(" "), 1)).rstrip(" ,.;:") + " ..."
	return "\n".join(kept) + "\n(more on the Releases page)"


## True if a newer Homebrew Shelf than this one is known.
func available() -> bool:
	return not latest.is_empty() and newer(str(latest.get("version", "")), Settings.VERSION)


## Ask GitHub for the newest release. Without force, at most once a day: in between,
## the answer from last time is used. {ok, error}
func check(force: bool = false) -> Dictionary:
	if not force and Time.get_unix_time_from_system() - Settings.update_checked() < CHECK_HOURS * 3600.0:
		var saved = JSON.parse_string(FileAccess.get_file_as_string(_saved_path())) if FileAccess.file_exists(_saved_path()) else null
		if saved is Dictionary:
			latest = saved
			return {"ok": true, "error": ""}
	var req := HTTPRequest.new()
	add_child(req)
	Settings.configure_internet(req, Settings.update_url())
	req.timeout = 20.0
	var err := req.request(Settings.update_url(), ["User-Agent: " + Settings.USER_AGENT, "Accept: application/vnd.github+json"])
	if err != OK:
		req.queue_free()
		return {"ok": false, "error": "Could not ask GitHub for updates (%s)." % error_string(err)}
	var res: Array = await req.request_completed
	req.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "Couldn't reach GitHub to look for updates. Check the internet connection."}
	if res[1] == 404:
		latest = {}
		_save_answer()
		return {"ok": true, "error": ""}            # no releases yet
	if res[1] != 200:
		return {"ok": false, "error": "GitHub answered with error %d when looking for updates." % res[1]}
	var data = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	latest = parse_release(data) if data is Dictionary else {}
	_save_answer()
	return {"ok": true, "error": ""}


func _save_answer() -> void:
	DirAccess.make_dir_recursive_absolute(Settings.cache_dir())
	var f := FileAccess.open(_saved_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(latest))
		f.close()
	Settings.set_update_checked(int(Time.get_unix_time_from_system()))


static func _saved_path() -> String:
	return Settings.cache_dir().path_join("update.json")


## Where Homebrew Shelf is installed (.../ports/.data/HomebrewShelf), or "" when it
## isn't running from a Ports folder (then it can't update itself).
static func app_dir() -> String:
	var d := Settings.arg("app-dir")
	if d == "":
		if not OS.has_feature("template"):
			return ""                                # running in the editor
		d = OS.get_executable_path().get_base_dir()
	if d.get_file() != APP or d.get_base_dir().get_file() != ".data":
		return ""
	return d


## The Ports folder that holds HomebrewShelf.sh and .data/HomebrewShelf/.
static func ports_dir(app: String) -> String:
	return app.get_base_dir().get_base_dir()


## Which files of a new package to put in place, or why not. Only HomebrewShelf.sh and
## files under .data/HomebrewShelf/ (never its userdata/ folder). {ok, error, files}
static func update_plan(members: PackedStringArray) -> Dictionary:
	var files := []
	for m in members:
		if m.ends_with("/"):
			continue
		var parts := m.split("/")
		if m.begins_with("/") or m.contains("\\") or m.contains(":") or parts.has("..") or parts.has(".") or parts.has(""):
			return {"ok": false, "error": "The update has an unsafe file name (%s), so it wasn't installed." % m, "files": []}
		var own := m == LAUNCHER or (m.begins_with(".data/%s/" % APP) and not m.begins_with(".data/%s/userdata/" % APP))
		if not own:
			return {"ok": false, "error": "The update has a file outside Homebrew Shelf's own folder (%s), so it wasn't installed." % m, "files": []}
		files.append(m)
	if not files.has(LAUNCHER) or not files.has(PROGRAM):
		return {"ok": false, "error": "The update is missing Homebrew Shelf itself, so it wasn't installed.", "files": []}
	return {"ok": true, "error": "", "files": files}


## The SHA-256 fingerprint at the start of a .sha256 file, or "".
static func sha_from(text: String) -> String:
	var h := text.strip_edges().get_slice(" ", 0).to_lower()
	if h.length() != 64:
		return ""
	for ch in h:
		if not "0123456789abcdef".contains(ch):
			return ""
	return h


## Why this machine can't take the update right now, or "".
func precheck() -> String:
	if not available():
		return "There's no newer version to install."
	var app := app_dir()
	if app == "":
		return "Homebrew Shelf can only update itself when it runs from Batocera's Ports folder. Download the new version from %s instead." % RELEASES_PAGE
	var dir := DirAccess.open(app)
	if dir == null:
		return "Homebrew Shelf's folder %s can't be opened." % app
	var need := int(latest.get("zip_size", 0)) * 4 + 64 * 1024 * 1024
	if dir.get_space_left() < need:
		return "There isn't enough free space for the update: %d MB is needed." % (need / 1048576)
	return ""


## Download, check and put the new version in place. {ok, error}
func apply() -> Dictionary:
	var why := precheck()
	if why != "":
		return {"ok": false, "error": why}
	var app := app_dir()
	var ports := ports_dir(app)
	var version := str(latest.version)
	var size := int(latest.get("zip_size", 0))
	if size <= 0 or size > MAX_ZIP:
		return {"ok": false, "error": "The update on GitHub has an unexpected size, so it wasn't installed."}
	var tmp_dir := Settings.cache_dir().path_join("download")
	var sha_path := tmp_dir.path_join("update.sha256")
	var zip_path := tmp_dir.path_join("update.zip")
	progress.emit("Getting Homebrew Shelf v%s's fingerprint ..." % version, 0.0)
	var rs: Dictionary = await hub.download(str(latest.sha_url), sha_path, 4096)
	if not rs.ok:
		return {"ok": false, "error": rs.error}
	var sha := sha_from(FileAccess.get_file_as_string(sha_path))
	DirAccess.remove_absolute(sha_path)
	if sha == "":
		return {"ok": false, "error": "The update's fingerprint file on GitHub couldn't be read, so nothing was changed."}
	progress.emit("Downloading Homebrew Shelf v%s ..." % version, 0.0)
	var on_bytes := func(done: int, total: int):
		progress.emit("Downloading Homebrew Shelf v%s ..." % version, float(done) / total if total > 0 else 0.0)
		transfer.emit(done, total)
	hub.download_progress.connect(on_bytes)
	var r: Dictionary = await hub.download(str(latest.zip_url), zip_path, size)
	hub.download_progress.disconnect(on_bytes)
	if not r.ok:
		return {"ok": false, "error": r.error}
	var f := FileAccess.open(zip_path, FileAccess.READ)
	var got := f.get_length() if f else 0
	if f:
		f.close()
	if got != size or FileAccess.get_sha256(zip_path) != sha:
		DirAccess.remove_absolute(zip_path)
		return {"ok": false, "error": "The download didn't match its fingerprint, so nothing was changed."}
	progress.emit("Putting Homebrew Shelf v%s in place ..." % version, 1.0)
	await get_tree().process_frame
	var x := install_zip(zip_path, ports)
	DirAccess.remove_absolute(zip_path)
	return x


## Put a checked package's files in place in the Ports folder. Every file is written
## as <name>.new first; only when all are written are they swapped in, so a problem
## part-way leaves the old version as it was. {ok, error}
static func install_zip(zip_path: String, ports: String) -> Dictionary:
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		return {"ok": false, "error": "The update couldn't be opened, so nothing was changed."}
	var plan := update_plan(z.get_files())
	if not plan.ok:
		z.close()
		return {"ok": false, "error": plan.error}
	var written := []
	var total := 0
	var err := ""
	for m in plan.files:
		var data := z.read_file(m)
		total += data.size()
		if total > MAX_UNPACKED:
			err = "The update is bigger than expected, so nothing was changed."
			break
		var out := ports.path_join(m)
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var fa := FileAccess.open(out + ".new", FileAccess.WRITE)
		if fa == null:
			err = "A file couldn't be written (%s), so nothing was changed." % m
			break
		fa.store_buffer(data)
		fa.close()
		written.append(out)
		if m.ends_with(".sh") or m.ends_with(".x86_64"):
			FileAccess.set_unix_permissions(out + ".new", 0x1ED)        # rwxr-xr-x
	z.close()
	if err != "":
		for p in written:
			DirAccess.remove_absolute(str(p) + ".new")
		return {"ok": false, "error": err}
	for p in written:
		# rename() swaps the file in one step, even for the program that is running now
		if DirAccess.rename_absolute(str(p) + ".new", str(p)) != OK:
			err = "Some files couldn't be replaced. Download the new version from %s to finish." % RELEASES_PAGE
	for p in written:
		if FileAccess.file_exists(str(p) + ".new"):
			DirAccess.remove_absolute(str(p) + ".new")
	return {"ok": err == "", "error": err}


## True when the launcher will start Homebrew Shelf again after quit(RESTART_CODE).
static func can_restart() -> bool:
	return OS.get_environment("HBS_CAN_RESTART") == "1"
