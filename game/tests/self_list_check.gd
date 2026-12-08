extends SceneTree
## Homebrew Shelf v0.10.0 - end-to-end check of Homebrew Shelf listing itself in
## Batocera's Ports list, in a made-up Ports folder, against a stand-in for
## EmulationStation's service.
## Run:  godot --headless --path game --script res://tests/self_list_check.gd -- --app-dir=/tmp/ports/.data/HomebrewShelf --es=<mock url>

const Settings = preload("res://scripts/settings.gd")
const Installer = preload("res://scripts/installer.gd")
const SelfListing = preload("res://scripts/self_listing.gd")
const Updater = preload("res://scripts/updater.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var app := Settings.arg("app-dir")
	var ports := app.get_base_dir().get_base_dir()
	print("Homebrew Shelf self-listing check (ports: %s, es: %s)" % [ports, Settings.es_url()])
	DirAccess.make_dir_recursive_absolute(app)
	DirAccess.remove_absolute(ports.path_join(Updater.LAUNCHER))
	for path in SelfListing.media(ports).values():
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(Settings.data_dir().path_join("listed.json"))
	var inst: Node = Installer.new()
	root.add_child(inst)

	check(SelfListing.ports_for(Updater.app_dir()) == "", "no launcher in the Ports folder: it doesn't list itself")
	var r: Dictionary = await SelfListing.run(inst._es_send)
	check(not r.done and not FileAccess.file_exists(SelfListing.media(ports).image), "... and saves nothing (%s)" % r.why)
	var f := FileAccess.open(ports.path_join(Updater.LAUNCHER), FileAccess.WRITE)
	f.store_string("#!/bin/bash\n")
	f.close()
	check(SelfListing.ports_for(Updater.app_dir()) == ports, "with HomebrewShelf.sh there, it knows its Ports folder")

	var refused := func(_path: String, _xml: String) -> int: return 0
	r = await SelfListing.run(refused)
	check(not r.done and SelfListing.listed_version() == "", "EmulationStation not answering: nothing is recorded, so it tries again next start (%s)" % r.why)
	var not_taken := func(_path: String, _xml: String) -> int: return 204
	r = await SelfListing.run(not_taken)
	check(not r.done and SelfListing.listed_version() == "",
		"EmulationStation answering 204 (No game added / updated): nothing is recorded, so it tries again next start (%s)" % r.why)

	var sent := []
	var capture := func(path: String, xml: String) -> int:
		sent.append([path, xml])
		return 200
	r = await SelfListing.run(capture)
	check(r.done and sent.size() == 1 and sent[0][0] == "/addgames/ports", "it sends its entry to /addgames/ports")
	var xml: String = sent[0][1] if sent.size() > 0 else ""
	var m := SelfListing.media(ports)
	check(xml.contains("<path>%s</path>" % ports.path_join("HomebrewShelf.sh")) and xml.contains("<name>Homebrew Shelf</name>")
		and xml.contains("<image>%s</image>" % m.image) and xml.contains("<thumbnail>%s</thumbnail>" % m.thumbnail)
		and xml.contains("<marquee>%s</marquee>" % m.marquee) and xml.contains("<players>1</players>") and xml.contains("<releasedate>")
		and xml.contains("Version %s." % Settings.VERSION) and xml.contains("<developer>Yiddifliddi</developer>"),
		"the entry has its launcher, name, shelf picture, box art, logo, date, players, developer and version")
	var shelf := Image.load_from_file(m.image)
	var cover := Image.load_from_file(m.thumbnail)
	var logo := Image.load_from_file(m.marquee)
	check(shelf != null and shelf.get_size() == Vector2i(1280, 720), "its shelf is saved as images/HomebrewShelf-image.png (1280 x 720), the preview picture")
	check(cover != null and cover.get_size() == Vector2i(1280, 720), "its wood-grain cover is saved as images/HomebrewShelf-thumb.png, the box art")
	check(logo != null and logo.detect_alpha() != Image.ALPHA_NONE and logo.get_width() > logo.get_height() * 4,
		"its logo is saved as images/HomebrewShelf-marquee.png, on a clear background")
	check(SelfListing.listed_version() == Settings.VERSION, "the version it listed itself with is recorded")

	sent.clear()
	r = await SelfListing.run(capture)
	check(not r.done and sent.is_empty(), "the next start sends nothing (%s)" % r.why)
	DirAccess.remove_absolute(m.marquee)
	r = await SelfListing.run(capture)
	check(r.done and sent.size() == 1 and FileAccess.file_exists(m.marquee), "a picture that has gone is put back, and the entry sent again")

	DirAccess.remove_absolute(Settings.data_dir().path_join("listed.json"))
	r = await SelfListing.run(inst._es_send)
	check(r.done, "EmulationStation's service (the stand-in) accepted the entry")
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
