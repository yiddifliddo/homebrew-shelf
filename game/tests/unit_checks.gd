extends SceneTree
## Homebrew Shelf v0.4.0 - checks for the catalogue rules, using real Homebrew Hub
## answers and a made-up GitHub list saved in tests/fixtures/. No network needed.
## Run:  godot --headless --path game --script res://tests/unit_checks.gd

const Catalog = preload("res://scripts/catalog.gd")
const Curated = preload("res://scripts/curated.gd")
const Installer = preload("res://scripts/installer.gd")
const Bios = preload("res://scripts/bios.gd")
const Settings = preload("res://scripts/settings.gd")
const Intro = preload("res://scripts/intro.gd")
const Patcher = preload("res://scripts/patcher.gd")

const ZIP := "res://tests/fixtures/tiny_game.zip"
const ZIP_SIZE := 637
const ZIP_SHA := "067582b32655edc9ac576a6ef2373d2dd649ecfe4762975b4396acf11db24ae8"
const MEMBER_SHA := "4181f2d87c05d51962bbf773c479c02d04bc4c2e53b26953afb2bc7178a53640"

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + name))


func _initialize() -> void:
	print("Homebrew Shelf unit checks")
	var nes := _fixture("search_nes_p1.json")
	var gbc := _fixture("search_gbc_p1.json")
	check(nes.entries.size() == 10 and gbc.entries.size() == 10, "fixtures load (10 entries a page)")

	# picking the ROM: a game shipped with its manual
	var annalog: Dictionary = nes.entries.filter(func(e): return e.slug == "annalog")[0]
	var f := Catalog.pick_rom(annalog)
	check(f.get("filename", "") == "annalog.nes", "picks the ROM, not the PDF manual (%s)" % f.get("filename", ""))
	check(Catalog.target_for(annalog, f) == {"system": "nes", "ext": "nes"}, "NES ROM goes to roms/nes")

	# ROM in a subfolder: the URL keeps the folder, encoded
	var helmet: Dictionary = nes.entries.filter(func(e): return e.slug == "plourples_helmet-nes")[0]
	check(Catalog.file_url(helmet, "files/helmet.nes") == "https://hh3.gbdev.io/static/database-nes/entries/plourples_helmet-nes/files/helmet.nes",
		"file URL uses /static/<database>/entries/<slug>/<path>")
	check(Catalog.file_url({"basepath": "database-gb", "slug": "a b"}, "my game.gb").ends_with("/a%20b/my%20game.gb"), "file URL encodes spaces")

	# .cgb is saved as .gbc; a source zip is never chosen over a ROM
	var cwan := {"slug": "cwan", "platform": "GBC", "files": [{"filename": "cwan.zip"}, {"filename": "CWAN.src.zip"}, {"filename": "Cwan.cgb"}]}
	var fc := Catalog.pick_rom(cwan)
	check(fc.filename == "Cwan.cgb" and Catalog.target_for(cwan, fc) == {"system": "gbc", "ext": "gbc"}, ".cgb ROM is chosen and saved as .gbc")
	var gb_tagged_gbc := {"platform": "GB", "files": [{"filename": "x.gbc", "default": true}]}
	check(Catalog.target_for(gb_tagged_gbc, Catalog.pick_rom(gb_tagged_gbc)).system == "gbc", "a .gbc file goes to gbc even when tagged GB")
	var zip_only := {"platform": "GBA", "files": [{"filename": "game.zip", "playable": true}]}
	check(Catalog.target_for(zip_only, Catalog.pick_rom(zip_only)) == {"system": "gba", "ext": "zip"}, "a playable zip goes to its platform's folder")
	var src_only := {"platform": "GB", "files": [{"filename": "source.zip"}]}
	check(Catalog.pick_rom(src_only).is_empty(), "a lone source zip is not installed")
	var pdf_only := {"platform": "NES", "files": [{"filename": "manual.pdf", "default": true}]}
	check(Catalog.pick_rom(pdf_only).is_empty(), "an entry with no ROM can't be installed")

	# authors in all three shapes
	var speed: Dictionary = gbc.entries.filter(func(e): return e.slug == "speed-kidd")[0]
	var koro: Dictionary = gbc.entries.filter(func(e): return e.slug == "koro")[0]
	check(Catalog.developer_text(speed) == "Studio 77", "author as an object")
	check(Catalog.developer_text(koro) == "Krzysztof Krystian Jankowski, Cyfrowy Nomada", "authors as a list")
	check(Catalog.developer_text(helmet) == "plourples", "author as text")
	check(Catalog.developer_text({}) == "Unknown author", "no author")

	# names, dates, licences
	check(Catalog.safe_name("Tobu: Tobu / Girl?", "x") == "Tobu Tobu Girl", "file names lose unsafe characters")
	check(Catalog.safe_name("   ", "slug") == "slug", "empty title falls back to the slug")
	check(Catalog.es_date("2025-12-25") == "20251225T000000" and Catalog.es_date("2026") == "20260101T000000" and Catalog.es_date("") == "",
		"dates become EmulationStation dates")
	check(Catalog.licence_text(helmet) == "Not stated" and Catalog.licence_text({"license": "MIT"}) == "MIT", "licence shown, or 'Not stated'")

	# the gamelist entry for EmulationStation
	var x := Catalog.gamelist_xml(speed, "/userdata/roms/gbc/SPEED KIDD.gbc", "/userdata/roms/gbc/images/SPEED KIDD-image.png")
	var p := XMLParser.new()
	var parsed := p.open_buffer(x.to_utf8_buffer()) == OK
	var tags := []
	while parsed and p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT:
			tags.append(p.get_node_name())
	check(parsed and tags.has("path") and tags.has("name") and tags.has("image") and tags.has("developer"), "gamelist entry is valid XML with path, name, image and author")
	check(x.find("Homebrew Hub") >= 0 and x.find("Licence: Not stated") >= 0, "the description credits the author, the licence and Homebrew Hub")
	check(Catalog.xml_escape("A & B <C>") == "A &amp; B &lt;C&gt;", "XML special characters are escaped")

	# the disclaimer: on the details screen, in Batocera's game list and on the start-up screen
	check(x.find("Not hosted by Homebrew Shelf. This game belongs to Studio 77.") >= 0, "the game list description says Homebrew Shelf doesn't host the game, and whose it is")
	check(Catalog.disclaimer(speed) == "Homebrew Shelf doesn't host this game. It belongs to Studio 77.", "the details screen's disclaimer names the developer")
	check(Catalog.disclaimer({}).ends_with("belongs to its creator / developer.") and Catalog.disclaimer({"developer": "Unknown"}).ends_with("its creator / developer."),
		"with no developer named, it belongs to 'its creator / developer'")
	check(Intro.DISCLAIMER.begins_with("Homebrew Shelf doesn't host any games.") and Intro.DISCLAIMER.find("creator / developer") >= 0, "the start-up screen carries the disclaimer")
	var cfg := Settings.settings_path()
	var had_cfg := FileAccess.file_exists(cfg)
	var old_cfg := FileAccess.get_file_as_string(cfg) if had_cfg else ""
	DirAccess.remove_absolute(cfg)
	check(not Settings.notice_seen(), "first launch: the start-up notice hasn't been accepted yet")
	Settings.set_notice_seen()
	check(Settings.notice_seen(), "once A is pressed, later launches don't wait for it")
	DirAccess.remove_absolute(cfg)
	if had_cfg:
		FileAccess.open(cfg, FileAccess.WRITE).store_string(old_cfg)
	check(Catalog.screenshot_name(speed) == "title.png", "first screenshot is used")

	# the search URL
	check(Catalog.search_url("GB", 3, true) == "https://hh3.gbdev.io/api/search?platform=GB&page=3&page_elements=10&sort=title&order=asc", "search URL with paging and A-Z sort")
	check(Catalog.search_url("NES", 1, false, true) == "https://hh3.gbdev.io/api/search?platform=NES&page=1&page_elements=10&typetag=game", "games-only search URL")
	check(Catalog.screenshot_url(speed).ends_with("/entries/speed-kidd/title.png"), "Homebrew Hub screenshots come from Homebrew Hub")

	# the GitHub list: Super Nintendo, Mega Drive, Master System
	var list := Curated.load_list("res://tests/fixtures/github_list.json")
	var slugs := list.map(func(e): return e.slug)
	check(list.size() == 18, "the list keeps the 18 complete, pinned, fingerprinted games (%d)" % list.size())
	check(not slugs.has("no-prefix") and not slugs.has("gh-badsha") and not slugs.has("gh-http") and not slugs.has("gh-other-host"),
		"refused: no gh- name, a broken fingerprint, plain http, a host that isn't GitHub")
	check(not slugs.has("gh-huge") and not slugs.has("gh-gb") and not slugs.has("gh-pdf") and not slugs.has("gh-shot") and not slugs.has("gh-norepo"),
		"refused: too big, wrong console, no game file, an off-site picture, no project")
	check(not slugs.has("gh-zip-unchecked"), "refused: a game inside a zip without its own fingerprint")
	check(slugs.has("gh-port-demo") and not slugs.has("gh-port-slash") and not slugs.has("gh-port-hidden")
		and not slugs.has("gh-port-notzip") and not slugs.has("gh-port-empty"),
		"Ports: a good one is kept; a launcher in a folder, a hidden folder, a non-zip and an empty size are refused")
	check(list.all(func(e): return Catalog.is_github(e)), "every list entry is marked as coming from GitHub")
	var snes := Curated.page_of(list, "SNES", 1, false, true)
	check(snes.results == 12 and snes.entries.size() == 10 and snes.page_total == 2 and snes.entries[0].title == "Zeta Run",
		"Super Nintendo: 12 games, 10 a page, list order kept")
	var snes2 := Curated.page_of(list, "SNES", 2, false, true)
	check(snes2.entries.size() == 2 and snes2.page_current == 2, "page 2 holds the last 2")
	var az := Curated.page_of(list, "SNES", 1, true, true)
	check(az.entries[0].title == "alpha Quest" and az.entries[1].title == "Beta Blaster", "A to Z ignores capitals")
	check(Curated.page_of(list, "SNES", 99, false, true).page_current == 2, "a page past the end shows the last one")
	check(Curated.page_of(list, "SMS", 1, false, true).results == 2 and Curated.page_of(list, "SMS", 1, false, false).results == 3,
		"games only hides the Master System demo")
	check(Curated.page_of(list, "GB", 1, false, true).results == 0, "the list has nothing for Homebrew Hub's consoles")
	var md: Dictionary = list.filter(func(e): return e.slug == "gh-md-zip")[0]
	var mf := Catalog.pick_rom(md)
	check(Catalog.rom_name(mf) == "Game.md" and Catalog.target_for(md, mf) == {"system": "megadrive", "ext": "md"},
		"a game inside a zip: the .md goes to roms/megadrive")
	check(Catalog.file_url_for(md, mf) == "https://github.com/someone/zipracer/releases/download/v1.0/zipracer.zip",
		"GitHub files download from their pinned address")
	check(Catalog.screenshot_url(md).begins_with("https://raw.githubusercontent.com/") and Catalog.screenshot_url(md).ends_with("/shots/title.png"),
		"GitHub screenshots keep their full address")
	var bin_md: Dictionary = list.filter(func(e): return e.slug == "gh-md-bin")[0]
	var bin_sms: Dictionary = list.filter(func(e): return e.slug == "gh-sms-bin")[0]
	check(Catalog.target_for(bin_md, Catalog.pick_rom(bin_md)).system == "megadrive" and Catalog.target_for(bin_sms, Catalog.pick_rom(bin_sms)).system == "mastersystem",
		"a .bin goes by its console: Mega Drive or Master System")
	var sfc: Dictionary = list.filter(func(e): return e.slug == "gh-snes-00")[0]
	check(Catalog.target_for(sfc, Catalog.pick_rom(sfc)) == {"system": "snes", "ext": "sfc"}, "a .sfc goes to roms/snes")
	var gx := Catalog.gamelist_xml(md, "/userdata/roms/megadrive/Zip Racer.md", "")
	check(gx.find("github.com/someone/zipracer") >= 0 and gx.find("Homebrew Hub") < 0 and gx.find("Licence: MIT") >= 0,
		"a GitHub game's description credits its project, not Homebrew Hub")
	check(Catalog.system_name("megadrive") == "Mega Drive" and Catalog.system_name("gbc") == "Game Boy Color" and Catalog.system_name("x") == "X",
		"ROM folders are shown by console name")
	check(Catalog.source_line(md).find("SHA-256") >= 0 and Catalog.source_line(speed).find("Homebrew Hub") >= 0, "the details screen names the source")

	# Ports: whole games with their own launcher
	var demo: Dictionary = list.filter(func(e): return e.slug == "gh-port-demo")[0]
	check(Catalog.is_port(demo) and Catalog.target_for(demo, Catalog.pick_rom(demo)) == {"system": "ports", "ext": "sh"}, "a Port goes to roms/ports")
	check(Curated.page_of(list, "PORTS", 1, false, true).results == 1, "the Ports cartridge lists Ports")
	var port := {"launcher": "Demo.sh", "folder": "Demo"}
	var good := PackedStringArray(["Demo.sh", ".data/", ".data/Demo/", ".data/Demo/Demo.x86_64", "images/Demo-image.png", "manuals/Demo-manual.pdf"])
	var plan := Installer.port_plan(good, port)
	check(plan.ok and plan.files.size() == 4, "a Port brings its launcher, its .data folder, its images and its manual")
	for bad in [["Demo.sh", "../evil.sh"], ["Demo.sh", "/etc/evil"], ["Demo.sh", ".data/Other/x"], ["Demo.sh", "images/Other-image.png"],
			["Demo.sh", "images/sub/Demo-x.png"], ["Demo.sh", ".data/Demo/../../x"], ["Demo.sh", "Other.sh"], [".data/Demo/x"], ["Demo.sh", ".data/Demo\\x"]]:
		check(not Installer.port_plan(PackedStringArray(bad), port).ok, "refused: a Port with %s" % str(bad))
	var pdir := OS.get_user_data_dir().path_join("unit_tmp/ports")
	var px := Installer.extract_port("res://tests/fixtures/tiny_port.zip", port, pdir)
	check(px.ok and px.files.size() == 6 and FileAccess.file_exists(pdir.path_join("Demo.sh")) and FileAccess.file_exists(pdir.path_join(".data/Demo/Demo.x86_64")),
		"a Port is unpacked into the Ports folder (%d files)" % px.get("files", []).size())
	check(FileAccess.get_unix_permissions(pdir.path_join("Demo.sh")) & 0x40 != 0 and FileAccess.get_unix_permissions(pdir.path_join(".data/Demo/Demo.x86_64")) & 0x40 != 0,
		"its launcher and program can be run")
	var pa := Installer.port_artwork(px.get("files", []), port, pdir)
	check(pa.image.ends_with("images/Demo-image.png") and pa.marquee.ends_with("images/Demo-marquee.png") and pa.manual.ends_with("manuals/Demo-manual.pdf") and pa.thumbnail == "",
		"its own artwork and manual go into Batocera's list")
	var gp := Catalog.gamelist_xml(demo, pdir.path_join("Demo.sh"), pa.image, pa)
	check(gp.find("<marquee>") >= 0 and gp.find("<manual>") >= 0 and gp.find("<thumbnail>") < 0, "the Ports list entry names the marquee and manual")
	var saves := pdir.path_join(".data/Demo/userdata/save.dat")       # made by the game, not by Homebrew Shelf
	DirAccess.make_dir_recursive_absolute(saves.get_base_dir())
	FileAccess.open(saves, FileAccess.WRITE).store_string("progress")
	for written in px.get("files", []):
		DirAccess.remove_absolute(written)
	Installer.remove_empty_dirs(pdir.path_join(".data/Demo"))
	check(FileAccess.file_exists(saves) and not FileAccess.file_exists(pdir.path_join(".data/Demo/Demo.x86_64")), "uninstalling keeps the game's own saves")
	DirAccess.remove_absolute(saves)
	Installer.remove_empty_dirs(pdir.path_join(".data/Demo"))
	check(not DirAccess.dir_exists_absolute(pdir.path_join(".data/Demo")), "and its empty folder goes")

	# BIOS status, from Batocera's own check
	var report := "> gba\nMISSING a860e8c0b6d573d191e4ec7db1b1e4f6 bios/gba_bios.bin\nMISSING 32fbbd84168d3482956eb3c5051637f5 bios/gb_bios.bin\n> dreamcast\nUNTESTED e10c53c2f8b90bab96ead2d368858623 bios/dc/dc_boot.bin\n"
	var bios_report := Bios.parse(report)
	check(bios_report.get("gba", {}).get("bios/gba_bios.bin", "") == "MISSING" and bios_report.get("dreamcast", {}).get("bios/dc/dc_boot.bin", "") == "UNTESTED",
		"Batocera's BIOS report is read")
	check(Bios.parse("No missing bios\n").is_empty(), "'No missing bios' means nothing is missing")
	check(Bios.status("snes", bios_report, true).text == "No BIOS needed" and Bios.status("ports", {}, false).text == "No BIOS needed", "consoles without a BIOS say so")
	check(Bios.status("gba", bios_report, true).level == "note" and Bios.status("gba", bios_report, true).text.contains("games still run"), "a missing optional BIOS is a note, not an error")
	check(Bios.status("gba", {}, true).text == "BIOS found (gba_bios.bin)", "a BIOS that isn't reported missing is found")
	check(Bios.status("gba", {}, false).text == "", "nothing is claimed before the check has run")

	# the list that ships with the app
	var shipped: Array = JSON.parse_string(FileAccess.get_file_as_string(Curated.LIST_PATH)).games
	var loaded := Curated.load_list()
	check(loaded.size() == shipped.size() and loaded.size() > 0, "every game on the shipped list passes the rules (%d of %d)" % [loaded.size(), shipped.size()])
	check(Catalog.GITHUB_PLATFORMS.all(func(p): return Curated.page_of(loaded, p, 1, false, true).results > 0), "the shipped list has games for every GitHub console")
	var rop: Array = loaded.filter(func(e): return e.slug == "gh-rush-of-power")
	check(rop.size() == 1 and Catalog.is_port(rop[0]) and rop[0].port.launcher == "RushOfPower.sh", "Rush of Power is on the list as a Port")
	var seen := {}
	for e in loaded:
		seen[e.slug] = true
	check(seen.size() == loaded.size(), "no two games share a name on the list")

	# checking downloads and taking the game out of a zip
	check(Installer.verify(ZIP, ZIP_SHA, ZIP_SIZE), "a file with the right size and fingerprint passes")
	check(not Installer.verify(ZIP, "0".repeat(64), ZIP_SIZE), "a wrong fingerprint fails")
	check(not Installer.verify(ZIP, ZIP_SHA, ZIP_SIZE + 1), "a wrong size fails")
	check(not Installer.verify("user://missing.bin", ZIP_SHA, ZIP_SIZE), "a missing file fails")
	var out := OS.get_user_data_dir().path_join("unit_tmp/Game.md")
	check(Installer.extract_member(ZIP, "Game.md", out) == "" and Installer.verify(out, MEMBER_SHA, 10263), "the game comes out of the zip intact")
	check(Installer.extract_member(ZIP, "Other.md", out + "2") != "" and not FileAccess.file_exists(out + "2"), "a game missing from the zip is reported")
	check(Installer.extract_member("res://tests/fixtures/search_nes_p1.json", "Game.md", out + "3") != "", "a file that isn't a zip is reported")
	DirAccess.remove_absolute(out)
	DirAccess.remove_absolute(out.get_base_dir())

	_patch_checks()
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


## Fan patches. The test games are made-up bytes (tools/make_patch_fixtures.py); one BPS
## patch was made, and every BPS patch checked, by an independent BPS tool (python-bps).
func _patch_checks() -> void:
	var fx := ProjectSettings.globalize_path("res://tests/fixtures/patches")
	var roms := fx.path_join("roms")
	var pdir := fx.path_join("patches")
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(fx.path_join("expected.json")))
	check(Patcher.crc32("123456789".to_ascii_buffer()) == 0xCBF43926, "CRC32 gives the standard check value")
	var quest := FileAccess.get_file_as_bytes(roms.path_join("snes/Example Quest.sfc"))
	for name in expected:
		var want: Dictionary = expected[name]
		var info := Patcher.read_patch(pdir.path_join(name), true)
		check(info.ok and int(info.source_size) == int(want.source_size) and Patcher.hex8(int(info.source_crc)) == want.source_crc
			and Patcher.hex8(int(info.target_crc)) == want.target_crc, "%s: read, with the game it needs and the result it makes" % name)
		var found := Patcher.find_base(info, roms)
		var r := Patcher.apply(info, Patcher.read_base(found)) if not found.is_empty() else {"ok": false, "data": PackedByteArray()}
		check(r.ok and r.data.size() == int(want.target_size) and Patcher.hex8(Patcher.crc32(r.data)) == want.target_crc,
			"%s: applied, and the result matches its fingerprint" % name)
	var tr := Patcher.read_patch(pdir.path_join("Example Quest - Translation.bps"), true)
	var racer_zip := Patcher.zip_entries(roms.path_join("megadrive/Example Racer.zip"))
	check(racer_zip.size() == 1 and racer_zip[0].name == "Example Racer.md" and int(racer_zip[0].size) == 16384
		and Patcher.hex8(int(racer_zip[0].crc)) == expected["Example Racer - Improved.ups"].source_crc, "a zip's games are read from its directory, without unpacking")
	var quest_found := Patcher.find_base(tr, roms)
	check(quest_found.get("path", "").ends_with("snes/Example Quest.sfc") and quest_found.member == "", "the game a patch needs is found by its size and fingerprint")
	var ups := Patcher.find_base(Patcher.read_patch(pdir.path_join("Example Racer - Improved.ups")), roms)
	check(ups.get("member", "") == "Example Racer.md" and ups.system == "megadrive", "and found inside a zip")
	var puzzle := Patcher.find_base(Patcher.read_patch(pdir.path_join("Example Puzzle - Hack.bps")), roms)
	check(int(puzzle.get("skip", 0)) == 512, "a Super Nintendo game with an old copier header is found, and the header is skipped")
	check(Patcher.output_name(puzzle, Patcher.read_patch(pdir.path_join("Example Puzzle - Hack.bps"))) == "Example Puzzle [Hack].sfc",
		"the patched copy has its own name (and loses the header's .smc)")
	check(Patcher.output_name(quest_found, tr) == "Example Quest [Translation].sfc", "the patched copy is named after your game and the patch, without saying the game twice")
	check(Patcher.output_name(quest_found, {"title": "Fan Translation"}) == "Example Quest [Fan Translation].sfc", "a patch named differently keeps its whole name")
	check(Patcher.output_name(quest_found, {"title": "Example Quest"}) == "Example Quest [Example Quest].sfc", "and the copy never gets your original's name")
	check(Patcher.find_base(Patcher.read_patch(pdir.path_join("Missing Game - Translation.bps")), roms).is_empty(), "a patch whose game you don't have finds nothing")
	var wrong := quest.duplicate()
	wrong[100] = wrong[100] ^ 1
	check(not Patcher.apply(tr, wrong).ok, "a patch is never applied to the wrong game (one byte different)")
	var bad := Patcher.read_patch(fx.path_join("bad/Example Quest - Out of Range.bps"), true)
	check(bad.ok and not Patcher.apply(bad, quest).ok, "a patch that reaches past the end of the game is refused")
	check(Patcher.read_patch(pdir.path_join("Example Broken Patch.bps")).kind == "damaged", "a damaged patch file is found out by its own fingerprint")
	check(Patcher.read_patch(pdir.path_join("Old Patch.ips")).kind == "unsupported", "IPS patches aren't used (they can't be checked)")
	check(Patcher.read_patch(pdir.path_join("Example Quest MSU-1.bps")).kind == "music", "MSU-1 music patches aren't supported")
	var scan := Patcher.scan(pdir, roms)
	var kinds := {}
	for it in scan:
		kinds[it.kind] = kinds.get(it.kind, 0) + 1
	check(scan.size() == 8 and kinds == {"ready": 4, "nogame": 1, "damaged": 1, "unsupported": 1, "music": 1},
		"the folder: 4 ready, 1 without its game, 1 damaged, 1 IPS, 1 MSU-1, and the readme ignored (%s)" % str(kinds))
	var sfc := Catalog.ACCEPTED["snes"] as Array
	check(Patcher.SYSTEMS.all(func(s): return Catalog.ACCEPTED.has(s)) and sfc.has("sfc"), "every console searched has its ROM types")

