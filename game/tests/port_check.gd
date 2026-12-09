extends SceneTree
## Homebrew Shelf v0.11.1 - end-to-end check of installing a Port from the GitHub list.
## The Port's package is fetched from --port-url instead of its listed address (for a
## repository that isn't public yet, or to test offline), and must still match the
## list's size and SHA-256 fingerprint.
## Run:  godot --headless --path game --script res://tests/port_check.gd -- \
##         --roms=<tmp> --es=<url> --port-url=<url> [--slug=gh-rush-of-power]

const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")
const HubClient = preload("res://scripts/hub_client.gd")
const Installer = preload("res://scripts/installer.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var url := Settings._arg("port-url")
	var slug := Settings._arg("slug")
	if slug == "":
		slug = "gh-rush-of-power"
	print("Homebrew Shelf Port check (%s from %s, roms: %s)" % [slug, url, Settings.roms_root()])
	var hub: Node = HubClient.new()
	root.add_child(hub)
	var inst: Node = Installer.new()
	inst.hub = hub
	root.add_child(inst)
	var found: Array = hub.curated().filter(func(e): return e.slug == slug)
	check(found.size() == 1, "%s is on the GitHub list" % slug)
	if found.is_empty() or url == "":
		_done()
		return
	var entry: Dictionary = found[0].duplicate(true)
	entry.files[0].url = url
	var port: Dictionary = entry.port
	var ports := Settings.roms_root().path_join("ports")
	var launcher := ports.path_join(str(port.launcher))
	var game_dir := ports.path_join(".data").path_join(str(port.folder))

	var res: Dictionary = await inst.install(entry)
	check(res.ok and res.rom == launcher, "installed %s -> %s (%s)" % [entry.title, res.get("rom", ""), res.get("error", "")])
	var rec: Dictionary = inst.installed().get(slug, {})
	var files: Array = rec.get("files", [])
	check(files.size() > 0 and files.all(func(p): return FileAccess.file_exists(p) and str(p).begins_with(ports + "/")),
		"%d files unpacked, all inside the Ports folder" % files.size())
	check(FileAccess.get_unix_permissions(launcher) & 0x40 != 0, "the launcher can be run")
	var programs := files.filter(func(p): return str(p).ends_with(".x86_64"))
	check(programs.size() == 1 and FileAccess.get_unix_permissions(programs[0]) & 0x40 != 0, "the game's program can be run")
	check(files.any(func(p): return str(p).ends_with("images/%s-image.png" % port.folder)), "its artwork is in ports/images")
	check(res.get("registered", false), "EmulationStation's service accepted it into the Ports list")
	check(inst.is_installed(slug), "recorded as installed")
	var leftovers := DirAccess.get_files_at(Settings.cache_dir().path_join("download"))
	check(leftovers.is_empty(), "no temporary download left behind")

	# the game makes its own saves; uninstalling must keep them
	var save := game_dir.path_join("userdata/save-test.dat")
	DirAccess.make_dir_recursive_absolute(save.get_base_dir())
	FileAccess.open(save, FileAccess.WRITE).store_string("a saved game")
	var un: Dictionary = await inst.uninstall(slug)
	check(un.ok and files.all(func(p): return not FileAccess.file_exists(p)), "uninstalled: every unpacked file removed")
	check(FileAccess.file_exists(save), "the game's own saves are kept")
	check(not inst.is_installed(slug), "no longer recorded as installed")

	# a launcher that Homebrew Shelf didn't put there is left alone
	FileAccess.open(launcher, FileAccess.WRITE).store_string("#!/bin/bash\n# installed by hand\n")
	var why: String = inst.precheck(entry)
	check(why.contains("put there another way") and why.contains("delete %s from Ports" % port.launcher) and why.contains("saves are kept"),
		"before anything downloads, it says a copy is already there and how to let Homebrew Shelf take it over")
	var t := Time.get_ticks_msec()
	var clash: Dictionary = await inst.install(entry)
	check(not clash.ok and clash.error == why and FileAccess.get_file_as_string(launcher).contains("by hand")
		and Time.get_ticks_msec() - t < 1000 and DirAccess.get_files_at(Settings.cache_dir().path_join("download")).is_empty(),
		"refused to overwrite a copy installed by hand, without downloading anything")
	DirAccess.remove_absolute(launcher)

	# a package that doesn't match its fingerprint never reaches the Ports folder
	var bad := entry.duplicate(true)
	bad.files[0].sha256 = "0".repeat(64)
	var before := DirAccess.get_files_at(ports).size()
	var tampered: Dictionary = await inst.install(bad)
	check(not tampered.ok and DirAccess.get_files_at(ports).size() == before and not FileAccess.file_exists(launcher),
		"a package with the wrong fingerprint is refused (%s)" % tampered.get("error", ""))
	check(tampered.get("report", false), "and the QR code for reporting it is offered")

	# a download that isn't there (the site says "not found") can be reported ...
	var gone := entry.duplicate(true)
	gone.files[0].url = url + "-not-there"
	var missing: Dictionary = await inst.install(gone)
	check(not missing.ok and missing.get("report", false) and not FileAccess.file_exists(launcher),
		"a download that isn't there can be reported (%s)" % missing.get("error", ""))
	# ... but being offline is the player's own connection, not a broken link. Behind a
	# proxy this can't be tried: the proxy answers for an address nothing listens on,
	# with an error of its own, so the check is skipped there.
	if OS.get_environment("HTTPS_PROXY") != "" or OS.get_environment("https_proxy") != "":
		print("  skip  no report when the site can't be reached (a proxy is in use, and it answers instead)")
	else:
		var offline := entry.duplicate(true)
		offline.files[0].url = "http://127.0.0.1:9/nothing-listens-here.zip"
		var off: Dictionary = await inst.install(offline)
		check(not off.ok and not off.get("report", true), "no report is offered when the site can't be reached (%s)" % off.get("error", ""))
	_done()


func _done() -> void:
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
