extends SceneTree
## Homebrew Shelf v0.10.1 - end-to-end check of Homebrew Shelf updating itself, against
## made-up releases served by tools/test_server.py on this machine (GitHub is never
## asked). The "installed" copy is a made-up Ports folder.
## Run:  python3 tools/test_server.py 18798 <dir> &
##       godot --headless --path game --script res://tests/update_check.gd -- \
##         --server=http://127.0.0.1:18798 --dir=<dir> --app-dir=<tmp>/ports/.data/HomebrewShelf \
##         --update-url=http://127.0.0.1:18798/latest.json

const Settings = preload("res://scripts/settings.gd")
const HubClient = preload("res://scripts/hub_client.gd")
const Updater = preload("res://scripts/updater.gd")

var failures := 0
var server := ""
var dir := ""


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	server = Settings.arg("server")
	dir = Settings.arg("dir")
	var app := Updater.app_dir()
	var ports := Updater.ports_dir(app)
	print("Homebrew Shelf update check (%s, installed in %s)" % [server, app])
	check(app != "" and ports.path_join(".data/HomebrewShelf") == app, "the made-up install is recognised as a Ports install")
	DirAccess.make_dir_recursive_absolute(app.path_join("userdata"))
	_write(ports.path_join("HomebrewShelf.sh"), "launcher " + Settings.VERSION)
	_write(app.path_join("HomebrewShelf.x86_64"), "program " + Settings.VERSION)
	_write(app.path_join("userdata/settings.cfg"), "[sound]\non=false\n")
	var hub: Node = HubClient.new()
	root.add_child(hub)
	var up: Node = Updater.new()
	up.hub = hub
	root.add_child(up)

	# no releases yet: GitHub says "not found"
	DirAccess.remove_absolute(dir.path_join("latest.json"))
	var r: Dictionary = await up.check(true)
	check(r.ok and not up.available(), "with no releases yet, there's nothing to update (%s)" % r.error)

	# the newest release is this version
	_release(Settings.VERSION, {"HomebrewShelf.sh": "x", ".data/HomebrewShelf/HomebrewShelf.x86_64": "x"})
	r = await up.check(true)
	check(r.ok and not up.available() and up.latest.version == Settings.VERSION, "when the newest release is this version, it says so")

	# a newer one, but asked again the same day: last answer is used, GitHub isn't asked
	var next := _next_version()
	_release(next, {"HomebrewShelf.sh": "launcher " + next, ".data/HomebrewShelf/HomebrewShelf.x86_64": "program " + next,
		".data/HomebrewShelf/README.md": "readme " + next})
	r = await up.check(false)
	check(r.ok and not up.available(), "it asks at most once a day")
	r = await up.check(true)
	check(r.ok and up.available() and up.latest.version == next and up.latest.notes.contains("Made-up release"),
		"asked now, it finds v%s and its notes" % next)
	check(up.precheck() == "", "the update can go ahead")

	# a package that doesn't match its fingerprint changes nothing
	var good_zip := FileAccess.get_file_as_bytes(dir.path_join("HomebrewShelf-v%s-batocera.zip" % next))
	_write(dir.path_join("HomebrewShelf-v%s-batocera.zip.sha256" % next), "0".repeat(64) + "  x.zip\n")
	var bad: Dictionary = await up.apply()
	check(not bad.ok and FileAccess.get_file_as_string(app.path_join("HomebrewShelf.x86_64")) == "program " + Settings.VERSION,
		"a package that doesn't match its fingerprint changes nothing (%s)" % bad.get("error", ""))
	_write(dir.path_join("HomebrewShelf-v%s-batocera.zip.sha256" % next),
		"%s  HomebrewShelf-v%s-batocera.zip\n" % [_sha(good_zip), next])

	# the real thing, with the progress the Updates screen shows
	var seen := {"bytes": 0, "texts": []}
	up.transfer.connect(func(done: int, _t: int): seen.bytes = maxi(seen.bytes, done))
	up.progress.connect(func(text: String, _f: float): seen.texts.append(text))
	var res: Dictionary = await up.apply()
	check(res.ok and FileAccess.get_file_as_string(app.path_join("HomebrewShelf.x86_64")) == "program " + next
		and FileAccess.get_file_as_string(ports.path_join("HomebrewShelf.sh")) == "launcher " + next
		and FileAccess.get_file_as_string(app.path_join("README.md")) == "readme " + next, "updated to v%s (%s)" % [next, res.get("error", "")])
	check(FileAccess.get_file_as_string(app.path_join("userdata/settings.cfg")).contains("on=false"), "your settings are kept")
	check(seen.bytes == good_zip.size() and seen.texts.any(func(t): return str(t).begins_with("Downloading Homebrew Shelf v" + next)),
		"the download's progress is shown")
	check(DirAccess.get_files_at(Settings.cache_dir().path_join("download")).is_empty(), "no temporary download left behind")

	# Restart: the launcher starts Homebrew Shelf again after code 42, then returns on a normal quit
	var real_launcher := ProjectSettings.globalize_path("res://").path_join("../batocera/HomebrewShelf.sh")
	DirAccess.copy_absolute(real_launcher, ports.path_join("HomebrewShelf.sh"))
	_write(app.path_join("HomebrewShelf.x86_64"), "#!/bin/bash\necho run >> runs.txt\n[ \"$HBS_CAN_RESTART\" = 1 ] || exit 3\n"
		+ "[ $(wc -l < runs.txt) -ge 2 ] && exit 0\nexit %d\n" % Updater.RESTART_CODE)
	FileAccess.set_unix_permissions(app.path_join("HomebrewShelf.x86_64"), 0x1ED)
	var code := OS.execute("bash", [ports.path_join("HomebrewShelf.sh")])
	var runs := FileAccess.get_file_as_string(app.path_join("runs.txt")).count("run")
	check(code == 0 and runs == 2, "the launcher opens it again after Restart, and goes back to Batocera after a normal quit (%d runs)" % runs)

	for f in ["HomebrewShelf.x86_64", "README.md", "runs.txt", "userdata/settings.cfg"]:
		DirAccess.remove_absolute(app.path_join(f))
	DirAccess.remove_absolute(ports.path_join("HomebrewShelf.sh"))
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


## Put a made-up release on the test server: the package, its .sha256 and the answer
## GitHub's API would give.
func _release(version: String, files: Dictionary) -> void:
	var name := "HomebrewShelf-v%s-batocera.zip" % version
	var zp := ZIPPacker.new()
	zp.open(dir.path_join(name))
	for f in files:
		zp.start_file(f)
		zp.write_file(str(files[f]).to_utf8_buffer())
		zp.close_file()
	zp.close()
	var data := FileAccess.get_file_as_bytes(dir.path_join(name))
	_write(dir.path_join(name + ".sha256"), "%s  %s\n" % [_sha(data), name])
	var answer := {"tag_name": "v" + version, "published_at": "2027-01-02T10:00:00Z",
		"body": "## Made-up release\n- for the update check",
		"assets": [{"name": name, "size": data.size(), "browser_download_url": "%s/%s" % [server, name]},
			{"name": name + ".sha256", "size": 100, "browser_download_url": "%s/%s.sha256" % [server, name]}]}
	_write(dir.path_join("latest.json"), JSON.stringify(answer))


func _next_version() -> String:
	var p := Settings.VERSION.split(".")
	return "%s.%s.%d" % [p[0], p[1], int(p[2]) + 1]


func _sha(data: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish().hex_encode()


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
