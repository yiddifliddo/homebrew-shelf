extends SceneTree
## Homebrew Shelf v0.10.1 - end-to-end check against the real Homebrew Hub and GitHub.
## Downloads one small NES game from Homebrew Hub, and one game from the GitHub
## list, into a temporary ROM folder, registers each with a stand-in
## EmulationStation service, then removes them again. A TIC-80 game is installed from
## its maker's upload on tic80.com, with the cover read from inside the cartridge.
## Run:  godot --headless --path game --script res://tests/live_check.gd -- --roms=<tmp> --es=<url>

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
	print("Homebrew Shelf live check (roms: %s, es: %s)" % [Settings.roms_root(), Settings.es_url()])
	var hub: Node = HubClient.new()
	root.add_child(hub)
	hub.clear_cache()
	var inst: Node = Installer.new()
	inst.hub = hub
	root.add_child(inst)
	var counts: Dictionary = await hub.counts()
	check(counts.get("GB", 0) > 100 and counts.get("NES", 0) > 10, "games per console: %s" % str(counts))
	var everything: Dictionary = await hub.counts(false)
	check(everything.get("GB", 0) > counts.get("GB", 0), "everything (with demos, tools, music) is more: %s" % str(everything))
	var games: Dictionary = await hub.search("GBC", 1, false, true)
	check(games.ok and games.entries.size() == 10 and games.entries.all(func(e): return str(e.get("typetag", "game")) == "game"),
		"a games-only page holds 10 games and nothing else")
	var r: Dictionary = await hub.search("NES", 1, true, true)
	check(r.ok and r.entries.size() > 0, "NES games page 1, A to Z: %d entries of %d" % [r.entries.size(), r.get("results", 0)])
	var t0 := Time.get_ticks_msec()
	var again: Dictionary = await hub.search("NES", 1, true, true)
	check(again.ok and Time.get_ticks_msec() - t0 < 100, "the same page comes from the cache")
	var pick: Dictionary = {}
	for e in r.entries:
		var f := Catalog.pick_rom(e)
		if not f.is_empty() and not Catalog.target_for(e, f).is_empty():
			pick = e
			break
	check(not pick.is_empty(), "found an installable game: %s" % pick.get("title", "-"))
	if pick.is_empty():
		_done()
		return
	var res: Dictionary = await inst.install(pick)
	check(res.ok, "installed %s -> %s (%s)" % [pick.title, res.get("rom", ""), res.get("error", "")])
	var rom := str(res.get("rom", ""))
	var size := 0
	var fa := FileAccess.open(rom, FileAccess.READ)
	if fa:
		size = fa.get_length()
		var magic := fa.get_buffer(4)
		check(magic == PackedByteArray([0x4E, 0x45, 0x53, 0x1A]), "the file is an NES ROM (iNES header)")
	check(size > 1024 and rom.begins_with(Settings.roms_root().path_join("nes")), "ROM saved in roms/nes (%d bytes)" % size)
	check(res.get("registered", false), "EmulationStation's service accepted the game")
	check(inst.is_installed(str(pick.slug)), "recorded as installed")
	var un: Dictionary = await inst.uninstall(str(pick.slug))
	check(un.ok and not FileAccess.file_exists(rom) and not inst.is_installed(str(pick.slug)), "uninstalled: file and record removed")
	await _github(hub, inst)
	await _tic80(hub, inst)
	_done()


## Games from the GitHub list: one committed file and one zipped release, each
## downloaded, fingerprint checked, installed and removed.
func _github(hub: Node, inst: Node) -> void:
	var list: Array = hub.curated()
	check(list.size() > 0, "the GitHub list has %d games" % list.size())
	var counts: Dictionary = await hub.counts()
	check(Catalog.GITHUB_PLATFORMS.all(func(p): return counts.get(p, 0) > 0), "every GitHub console has games: %s" % str(counts))
	# ROM games only: a Port installs a launcher and a folder, not one file, and has its
	# own end-to-end check (port_check.gd)
	var roms: Array = list.filter(func(e): return not Catalog.is_port(e))
	var raw: Array = roms.filter(func(e): return str(e.files[0].url).begins_with("https://raw.githubusercontent.com/"))
	var zipped: Array = roms.filter(func(e): return Catalog.rom_name(e.files[0]) != str(e.files[0].filename))
	for pick in [raw[0] if raw.size() > 0 else roms[0], zipped[0] if zipped.size() > 0 else roms[0]]:
		await _github_one(inst, pick)
	# a file that doesn't match its fingerprint must never reach the ROM folder
	var bad: Dictionary = (raw[0] if raw.size() > 0 else roms[0]).duplicate(true)
	bad.slug = "gh-tampered"
	bad.files[0].sha256 = "0".repeat(64)
	var system := str(Catalog.target_for(bad, Catalog.pick_rom(bad)).get("system", ""))
	var before := DirAccess.get_files_at(Settings.roms_root().path_join(system)).size()
	var res: Dictionary = await inst.install(bad)
	check(not res.ok and DirAccess.get_files_at(Settings.roms_root().path_join(system)).size() == before and not inst.is_installed("gh-tampered"),
		"a download that doesn't match its fingerprint is refused and nothing is installed (%s)" % res.get("error", ""))


func _github_one(inst: Node, pick: Dictionary) -> void:
	var res: Dictionary = await inst.install(pick)
	check(res.ok, "installed %s from %s -> %s (%s)" % [pick.title, pick.repo, res.get("rom", ""), res.get("error", "")])
	var rom := str(res.get("rom", ""))
	var system := str(Catalog.target_for(pick, Catalog.pick_rom(pick)).get("system", ""))
	check(FileAccess.file_exists(rom) and rom.begins_with(Settings.roms_root().path_join(system)), "ROM saved in roms/%s" % system)
	var f: Dictionary = pick.files[0]
	var want := str(f.sha256) if Catalog.rom_name(f) == str(f.filename) else str(f.member_sha256)
	check(FileAccess.get_sha256(rom) == want, "the installed file is the checked copy (%s)" % ("taken out of the zip" if want != str(f.sha256) else "as downloaded"))
	check(res.get("registered", false), "EmulationStation's service accepted the game")
	var leftovers := DirAccess.get_files_at(Settings.cache_dir().path_join("download"))
	check(leftovers.is_empty(), "no temporary download left behind")
	var un: Dictionary = await inst.uninstall(str(pick.slug))
	check(un.ok and not FileAccess.file_exists(rom), "uninstalled %s" % pick.title)


## TIC-80 games: one from its maker's upload on tic80.com, installed with the cover
## from inside its cartridge; the list's picture for one on its maker's project; and
## no picture for a cartridge without a cover.
func _tic80(hub: Node, inst: Node) -> void:
	var tics: Array = hub.curated().filter(func(e): return str(e.platform) == "TIC80")
	var site: Array = tics.filter(func(e): return Catalog.from_tic80_site(e) and str(e.title) == "Comets")
	check(site.size() == 1, "Comets is on the list, from its maker's upload on tic80.com")
	if site.is_empty():
		return
	var pick: Dictionary = site[0]
	var res: Dictionary = await inst.install(pick)
	check(res.ok, "installed %s from tic80.com -> %s (%s)" % [pick.title, res.get("rom", ""), res.get("error", "")])
	var rom := str(res.get("rom", ""))
	check(rom.begins_with(Settings.roms_root().path_join("tic80")) and rom.ends_with(".tic") and FileAccess.get_sha256(rom) == str(pick.files[0].sha256),
		"the cartridge is saved in roms/tic80, and is the checked copy")
	var image: String = inst.installed().get(str(pick.slug), {}).get("image", "")
	var img := Image.load_from_file(image) if image != "" else null
	check(img != null and img.get_size() == Vector2i(240, 136) and image.begins_with(Settings.roms_root().path_join("tic80").path_join("images")),
		"its cover, from inside the cartridge, is saved for Batocera's list (%s)" % image.get_file())
	check(res.get("registered", false), "EmulationStation's service accepted the game")
	var un: Dictionary = await inst.uninstall(str(pick.slug))
	check(un.ok and not FileAccess.file_exists(rom) and not FileAccess.file_exists(image), "uninstalled %s, with its cover" % pick.title)
	var gh: Array = tics.filter(func(e): return str(e.title) == "Chunky Tanks")
	var shot: String = await hub.screenshot(gh[0]) if gh.size() == 1 else ""
	var pic := Image.load_from_file(shot) if shot != "" else null
	check(pic != null and pic.get_size() == Vector2i(240, 136), "the list shows a picture for Chunky Tanks, read from its cartridge on its maker's project")
	var none: Array = tics.filter(func(e): return str(e.title) == "Downhill")
	check(none.size() == 1 and await hub.screenshot(none[0]) == "", "a cartridge without a cover shows no picture")


func _done() -> void:
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
