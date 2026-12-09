extends SceneTree
## Homebrew Shelf v0.11.1 - checks for the catalogue rules, using real Homebrew Hub
## answers and a made-up GitHub list saved in tests/fixtures/. No network needed.
## Run:  godot --headless --path game --script res://tests/unit_checks.gd

const Catalog = preload("res://scripts/catalog.gd")
const Curated = preload("res://scripts/curated.gd")
const Installer = preload("res://scripts/installer.gd")
const Bios = preload("res://scripts/bios.gd")
const Settings = preload("res://scripts/settings.gd")
const Intro = preload("res://scripts/intro.gd")
const Patcher = preload("res://scripts/patcher.gd")
const Qr = preload("res://scripts/qr.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const FloppySound = preload("res://scripts/floppy_sound.gd")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const Updater = preload("res://scripts/updater.gd")
const Tic80Cart = preload("res://scripts/tic80_cart.gd")
const Hub = preload("res://scripts/hub_client.gd")
const SelfListing = preload("res://scripts/self_listing.gd")
const BW = preload("res://scripts/boxedword.gd")
const BWSound = preload("res://scripts/boxedword_sound.gd")
const Main = preload("res://scripts/main.gd")
const BWUI = preload("res://scripts/boxedword_ui.gd")
const BWLib = preload("res://scripts/boxedword_library.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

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
	check(Intro.DISCLAIMER.begins_with("Homebrew Shelf doesn't host anyone else's games.") and Intro.DISCLAIMER.find("creator / developer") >= 0, "the start-up screen carries the disclaimer")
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
	_v050_checks()
	_v060_checks()
	_v070_checks()
	_v080_checks()
	_v081_checks()
	_v082_checks()
	_v090_checks()
	_v091_checks()
	_v092_checks()
	_v0100_checks()
	_v0110_checks()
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



## 0.5.0: QR codes, the report form address, the loading screen, the floppy sound,
## and where installed games' files are.
func _v050_checks() -> void:
	# QR codes, against codes made by an independent QR library (tools/make_qr_fixtures.py)
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/qr_expected.json"))
	var same := 0
	for c in cases:
		var q := Qr.encode(str(c.text), int(c.ecl), int(c.mask))
		var bits := ""
		for v in q.get("modules", PackedByteArray()):
			bits += "1" if v else "0"
		if q.ok and q.version == int(c.version) and q.size == int(c.size) and bits.sha256_text() == str(c.sha256):
			same += 1
	check(cases.size() >= 50 and same == cases.size(), "QR codes match the independent library's, module for module (%d of %d, versions 1 to 36)" % [same, cases.size()])
	var auto := Qr.encode("HOMEBREW SHELF")
	check(auto.ok and auto.version == 1 and auto.mask >= 0 and auto.mask < 8, "the best mask is picked when none is asked for")
	check(not Qr.encode("x".repeat(3000), Qr.ECL_H).ok, "text too long for any QR code is refused")
	check(Qr.alignment_positions(7) == PackedInt32Array([6, 22, 38]) and Qr.alignment_positions(1).is_empty(), "alignment patterns sit where the standard puts them")

	# the report form address
	var md := {"slug": "gh-example", "title": "Example Game", "platform": "MD", "repo": "someone/example", "source": "github"}
	var url := Catalog.report_url(md, "GitHub answered with error 404.", "0.5.0")
	check(url.begins_with(Catalog.REPORT_FORM + "?template=broken-download.yml&title=Broken%20download%3A%20Example%20Game&"),
		"the report address opens the Broken download form with a title")
	check(url.contains("&game=Example%20Game%20%28gh-example%29&console=Mega%20Drive%2C%20from%20the%20GitHub%20list&error=GitHub%20answered%20with%20error%20404.&version=0.5.0"),
		"and fills in the game, console, error and version")
	var long_url := Catalog.report_url({"slug": "x", "title": "T".repeat(200), "platform": "GBC"}, "E".repeat(500), "0.5.0")
	check(long_url.contains("&title=Broken%20download%3A%20" + "T".repeat(60) + "&") and long_url.contains("&error=" + "E".repeat(140) + "&")
		and long_url.contains("%2C%20from%20Homebrew%20Hub&"), "a long title and error are cut short, and Homebrew Hub games say so")
	check(Qr.encode(long_url).ok, "the longest report address still fits in a QR code")
	var form := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../.github/ISSUE_TEMPLATE/broken-download.yml"))
	var ids := ["game", "console", "error", "version"]
	check(form != "" and ids.all(func(i): return form.contains("id: " + i + "\n")) and form.contains('labels: ["broken link"]'),
		"every box the address fills in is on the form")

	# the pixel font
	check(PixelFont.clean("Café ✓ ok") == "CAFE ? OK", "the loading screen's letters: capitals, accents folded, unknown signs shown as ?")
	check(PixelFont.wrap("SEARCHING FOR ASTEROIDS TREASURE HUNT", 24) == PackedStringArray(["SEARCHING FOR ASTEROIDS", "TREASURE HUNT"]), "text wraps between words")
	check(PixelFont.wrap("ABCDEFGHIJ", 4) == PackedStringArray(["ABCD", "EFGH", "IJ"]), "a word too long for a line is split")
	check(PixelFont.GLYPHS.values().all(func(g): return g.size() == 7 and g.all(func(r): return r.length() == 5)), "every letter is 5 x 7 dots")
	var img := PixelFont.render(["\u0001AB", "C"], 4, 2, Color.WHITE)
	check(img.get_size() == Vector2i(24, 16) and img.get_pixel(0, 0).a == 1.0 and img.get_pixel(1, 0).a == 0.0
		and img.get_pixel(5, 3).a == 1.0 and img.get_pixel(13, 0).a == 0.0 and img.get_pixel(0, 9).a == 1.0 and img.get_pixel(1, 9).a == 0.0,
		"a reversed line is a solid bar with the letters cut out; a normal line is just the letters")

	# the loading screen's pace
	var ls: Control = LoadingScreen.new()
	ls.size = Vector2(640, 480)
	root.add_child(ls)
	ls.start("Example")
	ls.set_bytes(1000, 1000)                       # a tiny game: downloaded at once
	var t := 0.0
	while ls.shown() < 1.0 and t < 10.0:
		ls._process(1.0 / 60.0)
		t += 1.0 / 60.0
	check(t >= LoadingScreen.MIN_TIME - 0.05 and t < LoadingScreen.MIN_TIME + 0.6, "a tiny game still loads for about %.1f seconds (%.2f)" % [LoadingScreen.MIN_TIME, t])
	ls.start("Example")
	ls.set_bytes(400, 1000)
	for i in 300:
		ls._process(1.0 / 60.0)
	check(absf(ls.shown() - 0.4) < 0.01, "the screen never runs ahead of the real download")
	ls.start("Example")
	ls.set_bytes(400, -1)                          # the site didn't say how big it is
	for i in 300:
		ls._process(1.0 / 60.0)
	check(absf(ls.shown() - 0.9) < 0.01, "with no size known it waits at 90% until the download ends")
	ls.free()

	# the floppy drive sound
	var a: Dictionary = FloppySound.make()
	var b: Dictionary = FloppySound.make()
	var rate := FloppySound.RATE
	check(a.start.data == b.start.data and a.stop.data == b.stop.data, "the drive sound is the same every time")
	check(a.start.loop_mode == AudioStreamWAV.LOOP_FORWARD and a.start.loop_begin == int(FloppySound.START_LEN * rate)
		and a.start.loop_end == int(FloppySound.START_LEN * rate) + int(FloppySound.LOOP_LEN * rate), "it starts once, then repeats the drive working for as long as the download takes")
	var peak := 0
	for w in [a.start, a.stop, a.click]:
		for i in range(0, w.data.size(), 2):
			peak = maxi(peak, absi(w.data.decode_s16(i)))
	check(peak <= int(FloppySound.PEAK * 32767.0) + 1 and peak > 16000, "it is loud enough but never clips")
	var work: PackedFloat32Array = FloppySound.parts().work
	var step := 0.0
	for i in range(1, work.size()):
		step = maxf(step, absf(work[i] - work[i - 1]))
	var seam := absf(work[0] - work[work.size() - 1])
	check(seam < 0.05 and seam < step, "the repeating part joins up without a click (%.4f)" % seam)

	# where installed games' files are
	var dir := OS.get_user_data_dir().path_join("unit_loc")
	DirAccess.make_dir_recursive_absolute(dir.path_join("ports/.data/Game/saves"))
	for pf in [["game.gbc", 2048], ["ports/Game.sh", 100], ["ports/.data/Game/game.x86_64", 5000], ["ports/.data/Game/data.pck", 1000]]:
		var fa := FileAccess.open(dir.path_join(pf[0]), FileAccess.WRITE)
		fa.store_buffer(_bytes(pf[1]))
		fa.close()
	var rom_rec := {"rom": dir.path_join("game.gbc"), "image": dir.path_join("images/game-image.png"), "source": "homebrew-hub"}
	var loc := Installer.locations(rom_rec)
	check(loc.size() == 2 and loc[0].what == "Game file" and loc[0].size == 2048 and loc[1].what == "Screenshot" and loc[1].size == -1,
		"a game's file and screenshot are listed, with sizes, and a missing one says so")
	var port_rec := {"rom": dir.path_join("ports/Game.sh"), "port_dir": dir.path_join("ports/.data/Game"),
		"files": [dir.path_join("ports/Game.sh"), dir.path_join("ports/.data/Game/game.x86_64"), dir.path_join("ports/.data/Game/data.pck")]}
	var ploc := Installer.locations(port_rec)
	check(ploc.size() == 2 and ploc[0].size == 100 and ploc[1].what == "Game folder" and ploc[1].size == 6000 and ploc[1].files == 2,
		"a Port's launcher and game folder are listed, the folder's files counted together")
	var patch_rec := {"rom": dir.path_join("gone.sfc"), "source": "patch", "base": dir.path_join("game.gbc"), "patch": dir.path_join("x.bps")}
	var tloc := Installer.locations(patch_rec)
	check(tloc.size() == 3 and tloc[0].size == -1 and tloc[0].removes and not tloc[1].removes and not tloc[2].removes and tloc[1].size == 2048,
		"a patched copy lists your own game and the patch as kept")
	check(Installer.size_text(0) == "0 bytes" and Installer.size_text(1) == "1 byte" and Installer.size_text(2048) == "2 KB"
		and Installer.size_text(3565158) == "3.4 MB" and Installer.size_text(15728640) == "15 MB" and Installer.size_text(2147483648) == "2.0 GB",
		"sizes are written for people")
	check(Settings.share_path("/userdata/roms/gbc") == "\\\\BATOCERA\\share\\roms\\gbc" and Settings.share_path("/home/me/roms") == "",
		"the network path is given for Batocera's shared folder only")
	for pf in ["ports/.data/Game/game.x86_64", "ports/.data/Game/data.pck", "ports/Game.sh", "game.gbc"]:
		DirAccess.remove_absolute(dir.path_join(pf))
	Installer.remove_empty_dirs(dir)


## Self-update: version numbers, GitHub's answer, and swapping in only Homebrew Shelf's
## own files (even the program that is running), never its userdata/ or anything else.
func _v060_checks() -> void:
	check(Updater.newer("0.6.1", "0.6.0") and Updater.newer("v0.7.0", "0.6.9") and Updater.newer("1.0", "0.9.9")
		and Updater.newer("0.6.0.1", "0.6.0") and Updater.newer("0.10.0", "0.9.0"), "a newer version number is spotted")
	check(not Updater.newer("0.6.0", "0.6.0") and not Updater.newer("0.5.9", "0.6.0") and not Updater.newer("v0.6", "0.6.0"),
		"the same or an older one isn't")
	var gh := {"tag_name": "v0.6.1", "published_at": "2027-01-02T10:00:00Z",
		"body": "## Changes\r\n- **Faster** downloads\r\n* `Y` opens Updates\r\n",
		"assets": [{"name": "HomebrewShelf-v0.6.1-batocera.zip", "size": 123, "browser_download_url": "https://example.invalid/z.zip"},
			{"name": "HomebrewShelf-v0.6.1-batocera.zip.sha256", "size": 99, "browser_download_url": "https://example.invalid/z.sha256"},
			{"name": "notes.txt", "size": 1, "browser_download_url": "https://example.invalid/n"}]}
	var rel := Updater.parse_release(gh)
	check(rel.version == "0.6.1" and rel.date == "2027-01-02" and rel.zip_size == 123 and rel.zip_url.ends_with("z.zip")
		and rel.sha_url.ends_with("z.sha256"), "GitHub's answer gives the version, date, package and fingerprint file")
	check(rel.notes == "Changes\n• Faster downloads\n• Y opens Updates", "release notes are shown as plain text (%s)" % rel.notes.c_escape())
	var no_zip := gh.duplicate(true)
	no_zip.assets = [gh.assets[0]]
	check(Updater.parse_release(no_zip).is_empty() and Updater.parse_release({"tag_name": "latest"}).is_empty(),
		"a release without both files, or without a version number, is ignored")
	check(Updater.clean_notes("### 0.6.1\n\n- **Faster** lists, now\n  wrapped [like this](https://x.invalid).\n- Two\n\nA paragraph\nthat goes on.\n\n---\n\n**New install:** steps")
		== "0.6.1\n• Faster lists, now wrapped like this.\n• Two\nA paragraph that goes on.", "wrapped lines are joined, links become text, and install steps are left out")
	var long_notes := Updater.clean_notes("- " + "word ".repeat(300))
	check(long_notes.length() <= 364 and long_notes.ends_with("word ..."), "one very long point is cut short between words")
	var many := ""
	for i in 12:
		many += "- Point %d, which is about forty letters.\n" % i
	var kept := Updater.clean_notes(many)
	check(kept.length() <= 400 and kept.ends_with("forty letters.\n(more on the Releases page)") and kept.begins_with("• Point 0,"),
		"many points: whole ones are kept, then it says there's more on the Releases page")
	var hex := "0123456789abcdef".repeat(4)
	check(Updater.sha_from(hex.to_upper() + "  HomebrewShelf-v0.6.1-batocera.zip\n") == hex and Updater.sha_from("nope") == ""
		and Updater.sha_from("g".repeat(64)) == "", "the fingerprint is read from the .sha256 file")
	check(Updater.app_dir() == "", "in the editor it won't try to update itself")

	var good := PackedStringArray(["HomebrewShelf.sh", ".data/", ".data/HomebrewShelf/", ".data/HomebrewShelf/HomebrewShelf.x86_64",
		".data/HomebrewShelf/README.md", ".data/HomebrewShelf/licenses/godot.txt"])
	var plan := Updater.update_plan(good)
	check(plan.ok and plan.files.size() == 4, "a package with only Homebrew Shelf's own files is accepted")
	for bad in [["RushOfPower.sh"], [".data/RushOfPower/game.x86_64"], [".data/HomebrewShelf/userdata/settings.cfg"],
			[".data/HomebrewShelf/../../evil.sh"], ["/etc/passwd"]]:
		check(not Updater.update_plan(good + PackedStringArray(bad)).ok, "a package with %s is refused" % bad[0])
	check(not Updater.update_plan(PackedStringArray(["HomebrewShelf.sh"])).ok, "a package without the program is refused")

	# swap a new version into a made-up Ports folder, while the old program is running
	var ports := OS.get_user_data_dir().path_join("unit_update/ports")
	var app := ports.path_join(".data/HomebrewShelf")
	DirAccess.make_dir_recursive_absolute(app.path_join("userdata"))
	for pf in [["HomebrewShelf.sh", "old launcher"], [".data/HomebrewShelf/README.md", "old readme"],
			[".data/HomebrewShelf/old-only.txt", "kept"], [".data/HomebrewShelf/userdata/settings.cfg", "my settings"], ["RushOfPower.sh", "another game"]]:
		var fa := FileAccess.open(ports.path_join(pf[0]), FileAccess.WRITE)
		fa.store_string(pf[1])
		fa.close()
	# A stand-in for the running program: a copy of sleep, or of perl where sleep won't
	# run under another name (some newer Linux sleep programs refuse, as on GitHub's
	# Ubuntu 26.04 machines since 0.10.0's first build).
	var running := -1
	for stand_in in [["/bin/sleep", ["20"]], ["/usr/bin/perl", ["-e", "sleep 20"]]]:
		if running > 0 or not FileAccess.file_exists(stand_in[0]):
			continue
		DirAccess.copy_absolute(stand_in[0], app.path_join("HomebrewShelf.x86_64"))
		FileAccess.set_unix_permissions(app.path_join("HomebrewShelf.x86_64"), 0x1ED)
		running = OS.create_process(app.path_join("HomebrewShelf.x86_64"), stand_in[1])
		OS.delay_msec(400)
		if running > 0 and not OS.is_process_running(running):
			running = -1
	var zip_path := OS.get_user_data_dir().path_join("unit_update/new.zip")
	_make_zip(zip_path, {"HomebrewShelf.sh": "new launcher", ".data/HomebrewShelf/HomebrewShelf.x86_64": "new program",
		".data/HomebrewShelf/README.md": "new readme"})
	var x := Updater.install_zip(zip_path, ports)
	var text := func(rel_path: String) -> String: return FileAccess.get_file_as_string(ports.path_join(rel_path))
	check(x.ok and text.call("HomebrewShelf.sh") == "new launcher" and text.call(".data/HomebrewShelf/HomebrewShelf.x86_64") == "new program"
		and text.call(".data/HomebrewShelf/README.md") == "new readme", "the new version's files are put in place (%s)" % x.get("error", ""))
	check(running > 0 and OS.is_process_running(running), "even the program that is running is replaced (it keeps running until it quits)")
	if running > 0:
		OS.kill(running)
	check(FileAccess.get_unix_permissions(ports.path_join("HomebrewShelf.sh")) & 0x40 != 0
		and FileAccess.get_unix_permissions(app.path_join("HomebrewShelf.x86_64")) & 0x40 != 0, "the launcher and program can be run")
	check(text.call(".data/HomebrewShelf/userdata/settings.cfg") == "my settings" and text.call("RushOfPower.sh") == "another game"
		and text.call(".data/HomebrewShelf/old-only.txt") == "kept", "settings, other games and anything else are left alone")
	check(not DirAccess.get_files_at(ports).has("HomebrewShelf.sh.new") and not DirAccess.get_files_at(app).has("HomebrewShelf.x86_64.new"),
		"no half-written files are left behind")
	_make_zip(zip_path, {"HomebrewShelf.sh": "evil launcher", ".data/HomebrewShelf/HomebrewShelf.x86_64": "evil program", "RushOfPower.sh": "replaced"})
	var refused := Updater.install_zip(zip_path, ports)
	check(not refused.ok and text.call("HomebrewShelf.sh") == "new launcher" and text.call("RushOfPower.sh") == "another game",
		"a package with a file outside its own folder changes nothing (%s)" % refused.get("error", ""))
	FileAccess.open(zip_path, FileAccess.WRITE).store_string("not a zip")
	check(not Updater.install_zip(zip_path, ports).ok and text.call("HomebrewShelf.sh") == "new launcher", "a broken package changes nothing")
	for pf in ["HomebrewShelf.sh", "RushOfPower.sh", ".data/HomebrewShelf/HomebrewShelf.x86_64", ".data/HomebrewShelf/README.md",
			".data/HomebrewShelf/old-only.txt", ".data/HomebrewShelf/userdata/settings.cfg"]:
		DirAccess.remove_absolute(ports.path_join(pf))
	DirAccess.remove_absolute(zip_path)
	Installer.remove_empty_dirs(ports.get_base_dir())

	# the launcher starts Homebrew Shelf again after an update's Restart, and only then
	var launcher := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../batocera/HomebrewShelf.sh"))
	check(launcher.contains("export HBS_CAN_RESTART=1") and launcher.contains("[ \"${status}\" -eq %d ] || exit" % Updater.RESTART_CODE),
		"the launcher restarts Homebrew Shelf when it quits with the restart code")


## v0.7.0: Arduboy games from their authors' projects and Erwin Ried's Arduboy
## Collection, and the shelf wall.
func _v070_checks() -> void:
	var hex := {"filename": "Game.hex"}
	check(Catalog.target_for({"platform": "ARDUBOY"}, hex) == {"system": "arduboy", "ext": "hex"},
		"an Arduboy program (.hex) goes in Batocera's arduboy folder")
	check(Catalog.target_for({"platform": "GB"}, hex).is_empty() and Catalog.target_for({"platform": "SNES"}, hex).is_empty(),
		"a .hex file for any other console is refused")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Curated.LIST_PATH))
	var listed := (raw.games as Array).filter(func(e): return str(e.get("platform", "")) == "ARDUBOY")
	var ardu := Curated.load_list().filter(func(e): return str(e.platform) == "ARDUBOY")
	check(listed.size() >= 150 and ardu.size() == listed.size(), "every Arduboy game in the list is valid (%d of %d)" % [ardu.size(), listed.size()])
	var slugs := {}
	var pinned := true
	var licences := true
	var names_ok := true
	for e in ardu:
		slugs[e.slug] = true
		var f: Dictionary = e.files[0]
		var base := "https://raw.githubusercontent.com/%s/" % str(e.repo)
		var commit := str(f.url).trim_prefix(base).get_slice("/", 0)
		if not str(f.url).begins_with(base) or commit.length() != 40 or not commit.is_valid_hex_number():
			pinned = false
		if Catalog.from_collection(e) and str(e.repo) != Catalog.COLLECTION_REPO:
			pinned = false
		if ["", "Proprietary", "<null>"].has(str(e.get("license", ""))):
			licences = false
		if not str(e.slug).begins_with("gh-ardu-") or Catalog.ext_of(Catalog.rom_name(f)) != "hex" or int(f.size) > Curated.MAX_HEX_BYTES:
			names_ok = false
	check(slugs.size() == ardu.size(), "no two Arduboy games share a slug")
	check(pinned, "every Arduboy file is pinned to a commit of its project, or of the Arduboy Collection")
	check(licences, "every Arduboy game has a licence that allows sharing it")
	check(names_ok, "every Arduboy game is a .hex under 1 MB, with a gh-ardu- slug")
	var c: Dictionary = (listed.filter(func(e): return Catalog.from_collection(e))[0] as Dictionary).duplicate(true)
	check(Curated.valid(c), "a game from the Arduboy Collection is accepted")
	var other := c.duplicate(true)
	other.repo = "someone/else"
	check(not Curated.valid(other), "a game marked as from the collection but on another project is refused")
	other = c.duplicate(true)
	other.platform = "SNES"
	check(not Curated.valid(other), "only Arduboy games can come from the collection")
	other = c.duplicate(true)
	other.via = "somewhere"
	check(not Curated.valid(other), "an unknown \"via\" is refused")
	other = c.duplicate(true)
	other.files[0].size = Curated.MAX_HEX_BYTES + 1
	check(not Curated.valid(other), "an Arduboy file over 1 MB is refused")
	c["source"] = "github"
	check(Catalog.source_credit(c) == "From Erwin Ried's Arduboy Collection (github.com/eried/ArduboyCollection)."
		and Catalog.source_line(c).begins_with("Downloaded from Erwin Ried's Arduboy Collection"), "a collection game credits the collection")
	check(Catalog.report_url(c, "x", "0.7.0").contains("Arduboy+Collection") or Catalog.report_url(c, "x", "0.7.0").contains("Arduboy%20Collection"),
		"a broken collection download is reported as the collection's")
	check(Installer.source_of(c) == "arduboy-collection" and Installer.source_of({"source": "github"}) == "github"
		and Installer.source_of({}) == "homebrew-hub", "Installed games says where each game came from")
	var author: Dictionary = ardu.filter(func(e): return not Catalog.from_collection(e))[0]
	check(Catalog.source_credit(author).begins_with("From the author's GitHub project"), "a game on its author's project credits the author's project")
	var seen := []
	for shelf in Catalog.SHELVES:
		seen.append_array(shelf)
	seen.sort()
	var all: Array = Catalog.PLATFORMS.duplicate()
	all.sort()
	check(seen == all, "the shelf wall shows every console once")
	check(Catalog.NAMES.has("ARDUBOY") and Catalog.ACCEPTED.has("arduboy"), "the Arduboy has a name and a Batocera folder")


## v0.8.0: TIC-80 games from their makers' projects and their makers' own uploads on
## tic80.com, with the cover read from inside each cartridge.
func _v080_checks() -> void:
	var tic := {"filename": "Game.tic"}
	check(Catalog.target_for({"platform": "TIC80"}, tic) == {"system": "tic80", "ext": "tic"},
		"a TIC-80 cartridge (.tic) goes in Batocera's tic80 folder")
	check(Catalog.target_for({"platform": "GB"}, tic).is_empty() and Catalog.target_for({"platform": "ARDUBOY"}, tic).is_empty(),
		"a .tic file for any other console is refused")
	check(Catalog.target_for({"platform": "TIC80"}, {"filename": "game.png"}).is_empty()
		and Catalog.target_for({"platform": "TIC80"}, {"filename": "game.lua"}).is_empty(),
		"a TIC-80 game that isn't a .tic cartridge is refused (Batocera only lists .tic)")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Curated.LIST_PATH))
	var listed := (raw.games as Array).filter(func(e): return str(e.get("platform", "")) == "TIC80")
	var tics := Curated.load_list().filter(func(e): return str(e.platform) == "TIC80")
	check(listed.size() >= 40 and tics.size() == listed.size(), "every TIC-80 game in the list is valid (%d of %d)" % [tics.size(), listed.size()])
	var slugs := {}
	var pinned := true
	var licences := true
	var names_ok := true
	for e in tics:
		slugs[e.slug] = true
		var f: Dictionary = e.files[0]
		if Catalog.from_tic80_site(e):
			var hash := str(f.url).trim_prefix(Catalog.TIC80_CART).get_slice("/", 0)
			if hash.length() != 32 or not hash.is_valid_hex_number():
				pinned = false
		else:
			var base := "https://raw.githubusercontent.com/%s/" % str(e.repo)
			var commit := str(f.url).trim_prefix(base).get_slice("/", 0)
			if not str(f.url).begins_with(base) or commit.length() != 40 or not commit.is_valid_hex_number():
				pinned = false
		if ["", "Proprietary", "<null>"].has(str(e.get("license", ""))):
			licences = false
		if not str(e.slug).begins_with("gh-tic-") or Catalog.ext_of(Catalog.rom_name(f)) != "tic" or int(f.size) > Curated.MAX_TIC_BYTES:
			names_ok = false
	check(slugs.size() == tics.size(), "no two TIC-80 games share a slug")
	check(pinned, "every TIC-80 file is pinned: to a commit of its maker's project, or to a tic80.com upload's fingerprint address")
	check(licences, "every TIC-80 game has a licence that allows sharing it")
	check(names_ok, "every TIC-80 game is a .tic under 1 MB, with a gh-tic- slug")
	var site: Dictionary = (listed.filter(func(e): return Catalog.from_tic80_site(e))[0] as Dictionary).duplicate(true)
	check(Curated.valid(site) and str(site.get("repo", "")) == "", "a game from its maker's tic80.com upload is accepted, with no GitHub project")
	var other := site.duplicate(true)
	other.platform = "ARDUBOY"
	check(not Curated.valid(other), "only TIC-80 games can come from tic80.com")
	other = site.duplicate(true)
	other.files[0].url = "https://example.com/cart/game.tic"
	check(not Curated.valid(other), "a tic80.com game must download from tic80.com's cartridge addresses")
	other = site.duplicate(true)
	other.erase("via")
	check(not Curated.valid(other), "a tic80.com address isn't accepted for a game not marked as from tic80.com")
	other = site.duplicate(true)
	other.via = Catalog.COLLECTION_VIA
	check(not Curated.valid(other), "a TIC-80 game can't be marked as from the Arduboy Collection")
	other = site.duplicate(true)
	other.files[0].size = Curated.MAX_TIC_BYTES + 1
	check(not Curated.valid(other), "a TIC-80 file over 1 MB is refused")
	site["source"] = "github"
	check(Catalog.source_credit(site).begins_with("From its maker's own upload on tic80.com (tic80.com/")
		and Catalog.source_line(site).begins_with("Downloaded from its maker's own upload on tic80.com"), "a tic80.com game credits its maker's upload")
	check(Catalog.report_url(site, "x", "0.8.0").contains("from%20tic80.com"), "a broken tic80.com download is reported as tic80.com's")
	check(Installer.source_of(site) == "tic80.com", "Installed games says a tic80.com game came from tic80.com")
	check(Hub._site("https://tic80.com/cart/0123/x.tic") == "tic80.com" and Hub._site("https://raw.githubusercontent.com/a/b") == "GitHub",
		"download errors name tic80.com when it is tic80.com that failed")
	var gh: Dictionary = tics.filter(func(e): return not Catalog.from_tic80_site(e))[0]
	check(Catalog.source_credit(gh).begins_with("From the author's GitHub project"), "a TIC-80 game on its maker's project credits the project")
	check(Catalog.rom_base({"title": "Surf", "slug": "s"}, "tic80") == "Surf (game)"
		and Catalog.rom_base({"title": "CONSOLE", "slug": "s"}, "tic80") == "CONSOLE (game)",
		"a TIC-80 game is never saved as surf.tic or console.tic (they open TIC-80's cartridge browser)")
	check(Catalog.rom_base({"title": "Surf", "slug": "s"}, "gb") == "Surf" and Catalog.rom_base({"title": "Surfing", "slug": "s"}, "tic80") == "Surfing",
		"other names are left as they are")
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/tic80/expected.json"))
	var covers_ok := 0
	for name in expected:
		var img := Tic80Cart.cover(FileAccess.get_file_as_bytes("res://tests/fixtures/tic80/" + name))
		var got = null
		if img != null:
			var h := HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			h.update(img.get_data())
			got = h.finish().hex_encode()
		if got == expected[name]:
			covers_ok += 1
	check(covers_ok == expected.size() and expected.size() == 9,
		"TIC-80 covers read the same as Pillow reads them: screens with and without a palette, one saved without its trailing zeros, plain, interlaced and busy GIFs, none (%d of %d)" % [covers_ok, expected.size()])
	check(Tic80Cart.blocks(FileAccess.get_file_as_bytes("res://tests/fixtures/tic80/broken.tic")).is_empty()
		and Tic80Cart.blocks(FileAccess.get_file_as_bytes("res://tests/fixtures/tic80/screen.tic")).size() == 3,
		"a damaged cartridge is recognised, and a good one's blocks are found")
	var tmp := OS.get_temp_dir().path_join("hbs_tic_cover.png")
	check(Tic80Cart.save_cover(ProjectSettings.globalize_path("res://tests/fixtures/tic80/gif.tic"), tmp) and Image.load_from_file(tmp).get_size() == Vector2i(240, 136)
		and not Tic80Cart.save_cover(ProjectSettings.globalize_path("res://tests/fixtures/tic80/nocover.tic"), tmp + ".none"),
		"a cover is saved as a 240 x 136 PNG for Batocera's list, and a cartridge without one saves nothing")
	DirAccess.remove_absolute(tmp)
	var count: Array = tics.filter(func(e): return str(e.title) == "CountNumbers")
	var split: Array = tics.filter(func(e): return str(e.title) == "MathSplit")
	check(count.size() == 1 and split.size() == 1 and not Catalog.uses_cart_cover(count[0]) and Catalog.uses_cart_cover(split[0]),
		"CountNumbers shows no picture (its cartridge carries MathSplit's cover); MathSplit shows its own")
	check(tics.filter(func(e): return not Catalog.uses_cart_cover(e)).size() == 1 and not Catalog.uses_cart_cover({"platform": "ARDUBOY"}),
		"every other TIC-80 game uses the cover inside its cartridge")
	other = site.duplicate(true)
	other.erase("source")
	other.cover = "no"
	check(not Curated.valid(other), "the cover switch must be true or false")
	var ardu: Dictionary = (raw.games as Array).filter(func(e): return str(e.get("platform", "")) == "ARDUBOY")[0].duplicate(true)
	ardu.cover = false
	check(not Curated.valid(ardu), "only TIC-80 games have a cover switch")
	var third: Array = Catalog.SHELVES[2]
	check(third.has("ARDUBOY") and third.has("TIC80"), "the TIC-80 sits on the third shelf, beside the Arduboy")
	check(Catalog.NAMES.get("TIC80", "") == "TIC-80" and Catalog.ACCEPTED.get("tic80", []) == ["tic"]
		and Bios.status("tic80", {}, true).text == "No BIOS needed", "the TIC-80 has a name, a Batocera folder that takes .tic, and needs no BIOS")


## v0.8.1: Homebrew Shelf's own cover, logo and description in Batocera's Ports list,
## and its start-up picture.
func _v081_checks() -> void:
	check(ProjectSettings.get_setting("application/boot_splash/show_image") == true
		and ProjectSettings.get_setting("application/boot_splash/image") == "res://art/splash.png"
		and int(ProjectSettings.get_setting("application/boot_splash/stretch_mode")) == 1,
		"the start-up picture is on: the logo on wood-grain, kept in proportion")
	var splash := (load("res://art/splash.png") as Texture2D).get_image()
	var cover := (load("res://art/cover.png") as Texture2D).get_image()
	var logo := (load("res://art/marquee.png") as Texture2D).get_image()
	check(splash.get_size() == Vector2i(1920, 1080) and splash.detect_alpha() == Image.ALPHA_NONE,
		"the start-up picture is 1920 x 1080 and solid")
	var bg := splash.get_pixel(4, 4)
	check(bg.is_equal_approx(ProjectSettings.get_setting("application/boot_splash/bg_color")) or bg.v < 0.2,
		"its edges are the dark background, so it sits cleanly on any TV")
	check(cover.get_size() == Vector2i(1280, 720) and cover.detect_alpha() == Image.ALPHA_NONE, "the Ports box art is 1280 x 720 and solid")
	check(logo.detect_alpha() != Image.ALPHA_NONE and logo.get_width() > logo.get_height() * 4
		and logo.get_pixel(0, 0).a == 0.0 and logo.get_pixel(logo.get_width() - 1, logo.get_height() - 1).a == 0.0,
		"the Ports logo is a wide logo on a clear background, with nothing cut off at its edges")

	var ports := "/userdata/roms/ports"
	var m := SelfListing.media(ports)
	check(m.image == "/userdata/roms/ports/images/HomebrewShelf-image.png" and m.thumbnail == "/userdata/roms/ports/images/HomebrewShelf-thumb.png"
		and m.marquee == "/userdata/roms/ports/images/HomebrewShelf-marquee.png" and m.size() == 3,
		"its pictures go in ports/images/, named the way Batocera names a Port's pictures")
	var x := SelfListing.xml(ports)
	var parser := XMLParser.new()
	var parsed := parser.open_buffer(x.to_utf8_buffer()) == OK
	while parsed and parser.read() == OK:
		pass
	check(parsed and x.begins_with("<?xml") and x.contains("<gameList><game>") and x.ends_with("</game></gameList>"),
		"its entry is a gamelist EmulationStation can read")
	check(x.contains("<path>/userdata/roms/ports/HomebrewShelf.sh</path>") and x.contains("<name>Homebrew Shelf</name>")
		and x.contains("<image>%s</image>" % m.image) and x.contains("<thumbnail>%s</thumbnail>" % m.thumbnail)
		and x.contains("<marquee>%s</marquee>" % m.marquee),
		"the entry points at its launcher, with its name, preview picture, box art and logo")
	check(x.contains("today&apos;s homebrew developers") and x.contains("every game belongs to its creator / developer")
		and x.contains("Version %s." % Settings.VERSION) and x.contains("<developer>Yiddifliddi</developer>"),
		"its description says what it is, that games belong to their makers, and which version it is")
	var desc := "%s\n\nVersion %s. github.com/yiddifliddo/homebrew-shelf" % [SelfListing.DESCRIPTION, Settings.VERSION]
	check(x.contains("<desc>%s</desc>" % Catalog.xml_escape(desc)) and not x.contains("http"),
		"its description is exactly the app's own words and version, with no links to follow")
	check(SelfListing.xml("/a&b/ports").contains("<path>/a&amp;b/ports/HomebrewShelf.sh</path>"), "a folder name with & in it is written safely")

	var tmp := OS.get_temp_dir().path_join("hbs_selflist_%d" % Time.get_ticks_usec())
	var app := tmp.path_join("ports/.data/HomebrewShelf")
	DirAccess.make_dir_recursive_absolute(app)
	check(SelfListing.ports_for("") == "" and SelfListing.ports_for(app) == "",
		"it doesn't list itself when it isn't run from Batocera's Ports folder")
	var f := FileAccess.open(tmp.path_join("ports/HomebrewShelf.sh"), FileAccess.WRITE)
	f.store_string("#!/bin/bash\n")
	f.close()
	check(SelfListing.ports_for(app) == tmp.path_join("ports"), "with its launcher next to .data/HomebrewShelf/, it lists itself in that folder")
	var record := Settings.data_dir().path_join("listed.json")
	DirAccess.remove_absolute(record)
	var tp := tmp.path_join("ports")
	check(SelfListing.listed_version() == "" and SelfListing.needed(tp), "never listed: it needs to list itself")
	DirAccess.make_dir_recursive_absolute(record.get_base_dir())
	f = FileAccess.open(record, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": Settings.VERSION}))
	f.close()
	check(SelfListing.needed(tp), "listed for this version, but its pictures are missing: it lists itself again")
	check(SelfListing.save_art(tp), "it saves its pictures")
	var saved := Image.load_from_file(SelfListing.media(tp).image)
	var thumb := Image.load_from_file(SelfListing.media(tp).thumbnail)
	check(saved != null and saved.get_size() == Vector2i(1280, 720) and thumb != null and thumb.get_size() == Vector2i(1280, 720)
		and Image.load_from_file(SelfListing.media(tp).marquee) != null,
		"the saved pictures are real PNGs, the same size as the app's own")
	check(not SelfListing.needed(tp), "listed for this version with all its pictures there: nothing to do")
	DirAccess.remove_absolute(SelfListing.media(tp).thumbnail)
	check(SelfListing.needed(tp), "the box art gone: it lists itself again")
	SelfListing.save_art(tp)
	f = FileAccess.open(record, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": "0.8.0"}))
	f.close()
	check(SelfListing.needed(tp), "after an update it lists itself again, so the description shows the new version")
	f = FileAccess.open(record, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	check(SelfListing.listed_version() == "" and SelfListing.needed(tp), "a damaged record is treated as never listed")
	DirAccess.remove_absolute(record)
	for p in SelfListing.media(tp).values() + [tp.path_join("HomebrewShelf.sh")]:
		DirAccess.remove_absolute(p)
	for d in [tp.path_join("images"), app, tp.path_join(".data"), tp, tmp]:
		DirAccess.remove_absolute(d)
	check(FileAccess.get_file_as_string("res://scripts/main.gd").contains("SelfListing.run(installer._es_send)"),
		"the app lists itself each time it starts (it only sends anything when it needs to)")



## v0.8.2: long lines wrap and long descriptions are cut short, so every game fits on the
## screen (tests/layout_check.gd checks every game in the real app); the Ports entry
## shows the shelf, with box art, a date and the number of players.
func _v082_checks() -> void:
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(not main.contains('UiTheme.label("Licence: ') and main.count('_wrap("Licence: ') == 2,
		"the licence line wraps, under the TV and on a game's details screen (a long one can't push the screen wide)")
	check(main.contains("_wrap(str(bios.text), 24"), "the BIOS line on a game's details screen wraps too")
	var framed := 0
	for col in ["_prev_info", "info", "_pat_info", "_inst_info"]:
		if main.contains("right.add_child(_guarded(%s))" % col):
			framed += 1
	check(framed == 4 and main.count("SCROLL_MODE_SHOW_NEVER") >= 2,
		"the words beside every TV (games list, details, updates, patches, installed games) sit in a frame that can't stretch the screen")
	check(main.contains("func _fit_detail()") and main.contains("_det_desc.text = _shorten(_det_desc_text, limit)"),
		"a long description is cut short to fit on a game's details screen")
	var Main = load("res://scripts/main.gd")
	var cut: String = Main._shorten("one two three four five six seven", 20)
	check(cut == "one two three four ..." and Main._shorten("short", 20) == "short",
		"a description is cut at a word, ending with ' ...', and a short one is left alone")
	var shot := (load("res://art/screenshot.png") as Texture2D).get_image()
	check(shot.get_size() == Vector2i(1280, 720) and shot.detect_alpha() == Image.ALPHA_NONE,
		"the Ports preview picture (the shelf) is 1280 x 720 and solid")
	var wood := 0
	for i in 40:
		var c := shot.get_pixel(32 * i + 8, 60)
		if c.r > c.b + 0.08 and c.v > 0.12:
			wood += 1
	check(wood > 30, "it is the app's own screen: the wood-grain header runs across the top")
	var parts := Settings.RELEASE_DATE.split("-")
	check(parts.size() == 3 and parts[0].length() == 4 and parts[0].is_valid_int() and parts[1].to_int() in range(1, 13)
		and parts[2].to_int() in range(1, 32), "this version's release date is a real date (%s)" % Settings.RELEASE_DATE)
	var x := SelfListing.xml("/userdata/roms/ports")
	check(x.contains("<releasedate>%s</releasedate>" % Catalog.es_date(Settings.RELEASE_DATE)) and x.contains("<players>1</players>"),
		"the Ports entry gives the date and 1 player, so neither says Unknown")
	check(SelfListing.ART.image == "res://art/screenshot.png" and SelfListing.ART.thumbnail == "res://art/cover.png",
		"its preview picture is the shelf, and the wood-grain cover is its box art")


## v0.9.0: BoxedWord, the word game built in. Its rules, its words, the daily word, and
## what it saves (tests/boxedword_check.gd plays it in the real app).
func _v090_checks() -> void:
	var R := BW.RIGHT
	var P := BW.PLACE
	var N := BW.NONE
	# (six-letter words since 0.10.0)
	check(BW.mark("chafed", "chafed") == [R, R, R, R, R, R], "the right word is all right places")
	check(BW.mark("levees", "bridle") == [P, P, N, N, N, N], "LEVEES against a word with one E marks only one E")
	check(BW.mark("teepee", "thrice") == [R, N, N, N, N, R], "a right place is counted before somewhere else: TEEPEE against THRICE")
	check(BW.mark("llamas", "hollow") == [P, P, N, N, N, N], "two L's guessed and two in the word: both marked")
	check(BW.mark("Earths", "CHAFED") == BW.mark("earths", "chafed"), "capital letters make no difference")
	var rows := BW.rows_for(["earths"], "chafed")
	check(BW.letter_marks(rows) == {"e": P, "a": P, "r": N, "t": N, "h": P, "s": N}, "the letter wheel gets each letter's mark")
	check(BW.letter_marks(BW.rows_for(["earths", "chafed"], "chafed")).a == R, "a letter keeps its best mark")
	check(BW.result([], "chafed") == 0 and BW.result(["earths", "chafed"], "chafed") == 1
		and BW.result(["earths", "earths", "earths", "earths", "earths", "earths"], "chafed") == -1, "a game is won, lost (six tries) or still going")
	# hard mode
	var r2 := BW.rows_for(["cabins"], "chafed")
	check(BW.hard_problem("crater", r2) == "", "hard mode: a guess using what's been found is fine")
	check(BW.hard_problem("brainy", r2) == "Hard mode: letter 1 must be C.", "hard mode: a right letter must stay in its place")
	check(BW.hard_problem("cliffs", r2) == "Hard mode: use the A you found.", "hard mode: a letter found somewhere else must be used")
	# the words
	var ok_words := true
	var seen := {}
	for name in ["DAILY", "PRACTICE_US", "PRACTICE_UK", "GUESS_BOTH", "GUESS_US", "GUESS_UK"]:
		for w in BW.words(name):
			if w.length() != BW.LETTERS or w != w.to_lower() or not w.is_valid_identifier() or w.contains("_"):
				ok_words = false
			if name.begins_with("DAILY") or name.begins_with("PRACTICE"):
				if seen.has(w):
					ok_words = false
				seen[w] = true
	check(ok_words and BW.LETTERS == 6, "every word is six plain letters, and no answer is listed twice")
	var daily := BW.words("DAILY")
	check(daily.size() > 1500 and BW.words("PRACTICE_US").size() > 10 and BW.words("PRACTICE_UK").size() > 10 and BW.words("GUESS_BOTH").size() > 10000,
		"there are %d daily words, practice words for each spelling and %d words to guess with" % [daily.size(), BW.words("GUESS_BOTH").size()])
	var both := true
	for w in daily:
		if not BW.is_word(w, "US") or not BW.is_word(w, "UK"):
			both = false
	check(both, "every daily word counts in US and in UK spelling")
	var us_only := true
	for w in BW.words("PRACTICE_US"):
		if not BW.is_word(w, "US") or BW.is_word(w, "UK"):
			us_only = false
	var uk_only := true
	for w in BW.words("PRACTICE_UK"):
		if not BW.is_word(w, "UK") or BW.is_word(w, "US"):
			uk_only = false
	check(us_only and uk_only, "US practice words are US spellings only, and UK ones UK only")
	check(BW.is_word("center", "US") and not BW.is_word("center", "UK") and BW.is_word("fibres", "UK") and not BW.is_word("fibres", "US")
		and BW.is_word("CENTER", "US") and not BW.is_word("abcdef", "US"), "CENTER counts in US and FIBRES in UK, not the other way round")
	var blocked := {}
	var list_file := ProjectSettings.globalize_path("res://").path_join("../tools/boxedword_blocked.txt").simplify_path()
	for line in FileAccess.get_file_as_string(list_file).split("\n"):
		if line.length() == 64 and not line.begins_with("#"):
			blocked[line] = true
	var clean := true
	for w in BW.practice_words("US") + BW.words("PRACTICE_UK"):
		if blocked.has(w.sha256_text()):
			clean = false
	check(blocked.size() >= 30 and clean, "no answer is a rude or hurtful word (%d blocked, checked by fingerprint)" % blocked.size())
	# the daily word
	var first := {"year": 2026, "month": 12, "day": 1}
	check(BW.daily_number(first) == 1 and BW.daily_word(first) == daily[0], "1 December 2026 is daily word #1 (since 0.9.2)")
	check("".join(daily).sha256_text() == "7ac66d29928e1d143e089836e9403502b5fb72e1058c8aae9f6b98e606fc8e7c",
		"the daily words' order is fixed, so everyone gets the same word on the same day")
	var next := {"year": 2026, "month": 12, "day": 2}
	var year_on := {"year": 2027, "month": 12, "day": 1}
	check(BW.daily_number(next) == 2 and BW.daily_word(next) == daily[1] and BW.daily_number(year_on) == 366,
		"each day is the next word (a year on is #366)")
	var after := Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 1, "hour": 12})) + daily.size() * 86400)
	check(BW.daily_number(after) == daily.size() + 1 and BW.daily_word(after) == daily[0], "after the last daily word, they start again")
	check(BW.date_text(first) == "Tuesday 1 December" and BW.date_text({"year": 2027, "month": 2, "day": 28}) == "Sunday 28 February",
		"the date is written out in full")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var fine := true
	for i in 200:
		var w := BW.random_practice_word("UK", rng, "chafed")
		if w == "chafed" or not BW.practice_words("UK").has(w) or BW.words("PRACTICE_US").has(w):
			fine = false
	check(fine, "a practice word is never the one just played, and never the other spelling's")
	# what is saved
	var st := BW.blank()
	var game := BW.daily_game(st, first)
	check(game.number == 1 and game.guesses.is_empty() and game.spelling == "US" and not game.hard, "a new daily game starts US, without hard mode")
	st.spelling = "UK"
	st.hard = true
	BW.take_settings(st, game)
	check(game.spelling == "UK" and game.hard, "an unstarted game takes a change in Options")
	game.guesses.append("earths")
	st.spelling = "US"
	st.hard = false
	BW.take_settings(st, game)
	check(game.spelling == "UK" and game.hard, "a started game keeps the spelling and hard mode it began with")
	check(BW.daily_game(st, first) == game and BW.daily_game(st, next).guesses.is_empty() and st.daily.number == 2,
		"the daily game carries on today, and a new one starts the next day")
	st = BW.blank()
	BW.record(st, "daily", true, 3, 1)
	BW.record(st, "daily", true, 2, 2)
	check(st.stats.streak == 2 and st.stats.best == 2 and BW.streak_now(st, 2) == 2 and BW.streak_now(st, 3) == 2,
		"wins on days in a row make a streak, and it still stands the next day")
	check(BW.streak_now(st, 4) == 0, "a day missed loses the streak")
	BW.record(st, "daily", true, 1, 4)
	check(st.stats.streak == 1 and st.stats.best == 2, "a win after a missed day starts again at 1")
	BW.record(st, "daily", false, 6, 5)
	check(st.stats.streak == 0 and st.stats.daily_played == 4 and st.stats.daily_won == 3, "a lost daily word ends the streak")
	BW.record(st, "practice", true, 4, 0)
	BW.record(st, "practice", false, 6, 0)
	check(st.stats.practice_played == 2 and st.stats.practice_won == 1 and st.stats.wins_in == [1, 1, 1, 1, 0, 0] and st.stats.streak == 0,
		"practice is counted on its own, and doesn't touch the streak")
	var path := BW.save_path()
	var had := FileAccess.file_exists(path)
	var old := FileAccess.get_file_as_string(path) if had else ""
	BW.save_state(st)
	var back := BW.load_state()
	check(back.stats == st.stats and back.daily == st.daily and back.practice == st.practice and back.spelling == st.spelling,
		"what's saved comes back the same")
	FileAccess.open(path, FileAccess.WRITE).store_string("not { json")
	check(BW.load_state() == BW.blank(), "a damaged save starts afresh")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"spelling": "UK", "stats": {"best": 4, "wins_in": [1]}, "daily": {"guesses": ["earths", "toolong", 7]}}')
	var part := BW.load_state()
	check(part.spelling == "UK" and part.stats.best == 4 and part.stats.wins_in == [1, 0, 0, 0, 0, 0] and part.daily.guesses == ["earths"]
		and part.practice.answer == "", "a partial or odd save keeps what's good and fills in the rest")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"spelling": "Martian"}')
	check(BW.load_state().spelling == "US", "an unknown spelling becomes US")
	DirAccess.remove_absolute(path)
	if had:
		FileAccess.open(path, FileAccess.WRITE).store_string(old)
	check(path.get_base_dir() == Settings.data_dir(), "it saves in Homebrew Shelf's own folder, which updates keep")
	# sounds, the cartridge, the wording
	var sounds := BWSound.make()
	var made := true
	for k in ["click", "stamp", "tap", "knock", "win", "buzz"]:
		if not sounds.has(k) or (sounds[k] as AudioStreamWAV).data.size() < 400:
			made = false
	check(made, "its sounds are made in code: the wheel's click, the stamp, the tap, the knock, the win and the buzz")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main.contains('_make_cart("boxedword", "BoxedWord", UiTheme.OAK, show_boxedword)') and main.contains("elif r == 2:"),
		"BoxedWord's cartridge is on the third shelf")
	var ui := FileAccess.get_file_as_string("res://scripts/boxedword_ui.gd")
	check(ui.contains("Input.is_joy_button_pressed(jb.device, JOY_BUTTON_BACK)") and ui.contains("JOY_BUTTON_GUIDE"),
		"Start with Select (or the hotkey) held is left alone, so it still quits")
	check(Intro.DISCLAIMER == "Homebrew Shelf doesn't host anyone else's games. Every game belongs to its creator / developer and downloads straight from where they publish it."
		and main.contains("_wrap(Intro.DISCLAIMER, 24") and SelfListing.DESCRIPTION.contains("doesn't host anyone else's games")
		and SelfListing.DESCRIPTION.contains("BoxedWord"), "the new wording: on the start-up screen, under the shelf and in the Ports list")
	var lic := ProjectSettings.globalize_path("res://").path_join("../licenses/SCOWL.txt").simplify_path()
	check(FileAccess.get_file_as_string(lic).contains("Kevin Atkinson"), "SCOWL's licence comes with it")


func _make_zip(path: String, files: Dictionary) -> void:
	var zp := ZIPPacker.new()
	zp.open(path)
	for name in files:
		zp.start_file(name)
		zp.write_file(str(files[name]).to_utf8_buffer())
		zp.close_file()
	zp.close()


## v0.9.1: the message after an install. When Batocera's game-list service didn't answer,
## the console's name was given to a message with no gap for it, which wrote an error to
## the log (the message itself still showed). And the Ports entry's safety net.
func _v091_checks() -> void:
	check(Main.installed_text(true, "GB") == "Installed! Find it under Game Boy in Batocera.",
		"installed and listed: the message names the console")
	check(Main.installed_text(true, "NOPE") == "Installed! Find it under its console in Batocera.",
		"an unknown console still gives a sensible message")
	check(Main.installed_text(false, "GB") == "Installed. Batocera will list it after Game Settings > Update Gamelists.",
		"installed but not listed: says how to list it, with no console name to fit in")
	check(not Main.installed_text(false, "GBC").contains("%"), "no gap left in the message")
	# Its Ports entry only counts as done when EmulationStation took it: 204 is its
	# "No game added / updated", and then it tries again next start.
	check(SelfListing.accepted(200) and SelfListing.accepted(201), "EmulationStation's OK and Game added count as listed")
	check(not SelfListing.accepted(204) and not SelfListing.accepted(0) and not SelfListing.accepted(403)
		and not SelfListing.accepted(404), "No game added, no answer, forbidden and not found don't")


## v0.9.2: BoxedWord's daily words start on 1 December 2026 (a Batocera still on
## 7 December showed "Daily word #0"), the right place is green and the wrong-place mark
## can't be mistaken for it, each letter that turns green has its celebration, and
## second spellings like DONUT count as guesses.
func _v092_checks() -> void:
	check(BW.daily_number({"year": 2026, "month": 12, "day": 7}) == 7 and BW.daily_number({"year": 2026, "month": 12, "day": 8}) == 8,
		"7 December 2026 is daily word #7 and 8 December #8: no #0")
	check(BW.daily_title(8) == "Daily word #8" and BW.daily_title(1) == "Daily word #1", "the daily word's title has its number")
	var before := BW.daily_number({"year": 2026, "month": 11, "day": 30})
	check(before == 0 and BW.daily_title(before) == "Daily word" and BW.daily_title(-400) == "Daily word",
		"a date before 1 December 2026 (a clock set wrong) has no number, not #0 or less")
	check(BW.words("DAILY").has(BW.daily_word({"year": 2020, "month": 1, "day": 1})), "... and still has a word")
	var T = BWUI.Tiles
	var g: Color = T.RIGHT_TILE
	check(g.g > g.r + 0.2 and g.g > g.b + 0.2, "right place is a green tile")
	check(T.RING_TILE.get_luminance() > 0.85 and g.get_luminance() < 0.6 and T.RING == UiTheme.ORANGE,
		"wrong place is a light tile with an orange ring, far lighter than the solid green right place")
	check(T.RING_TILE != T.PLAIN and T.RING_TILE.get_luminance() > T.PLAIN.get_luminance(), "... and not the same as a plain tile")
	check(BWUI.KEY.size() == 3 and BWUI.KEY[0] == [BW.RIGHT, "Right place"] and BWUI.KEY[1] == [BW.PLACE, "Wrong place"]
		and BWUI.KEY[2] == [BW.NONE, "Not in the word"], "the game screen's key: Right place, Wrong place, Not in the word")
	var sounds := BWSound.make()
	var cheers := true
	for n in BW.RETRO_LONGEST:
		if not sounds.has("cheer%d" % n) or (sounds["cheer%d" % n] as AudioStreamWAV).data.size() < 4000:
			cheers = false
	check(cheers, "a celebration for each letter that turns green, eight in all (for a long retro name, since 0.10.0)")
	var notes: Array = BWSound.CHEER_NOTES
	var rising := notes.size() == BW.RETRO_LONGEST
	for n in range(1, notes.size()):
		rising = rising and float(notes[n]) > float(notes[n - 1])
	check(rising, "... each a note higher than the one before")
	var ui := FileAccess.get_file_as_string("res://scripts/boxedword_ui.gd")
	check(ui.contains("if int(marks[c]) == BW.RIGHT:") and ui.contains("tw.tween_callback(_cheer.bind(greens))"),
		"... played as each green tile shows when the row turns over")
	var second := true
	for w in ["donuts", "catsup", "racoon", "lychee"]:
		second = second and BW.is_word(w, "US") and BW.is_word(w, "UK")
	check(second, "second spellings count as guesses in US and UK spelling (DONUTS, CATSUP, RACOON, LYCHEE)")
	check(not BW.words("DAILY").has("donuts") and not BW.words("PRACTICE_US").has("donuts") and not BW.words("PRACTICE_UK").has("donuts"),
		"... but are never the answer")



## v0.10.0: BoxedWord's words are six letters, and there's a retro game mode: guess a
## classic game's name (one word, 4 to 8 letters), a daily one with its own streak and
## retro practice. A 0.9 save carries on: stats and streak kept, today not counted twice.
func _v0100_checks() -> void:
	var R := BW.RIGHT
	var P := BW.PLACE
	var N := BW.NONE
	var retro := BW.words("RETRO")
	var fine := retro.size() == 168
	var seen := {}
	for w in retro:
		fine = fine and w.length() >= BW.RETRO_SHORTEST and w.length() <= BW.RETRO_LONGEST and BW._letters_only(w) and not seen.has(w)
		seen[w] = true
	check(fine and BW.RETRO_SHORTEST == 4 and BW.RETRO_LONGEST == 8, "168 retro game names, each one word of 4 to 8 plain letters, none twice")
	var src := ProjectSettings.globalize_path("res://").path_join("../tools/boxedword_retro.txt").simplify_path()
	var listed := {}
	for line in FileAccess.get_file_as_string(src).split("\n"):
		var name := line.get_slice("#", 0).strip_edges()
		if name != "":
			listed[name] = true
	var same := listed.size() == retro.size()
	for w in retro:
		same = same and listed.has(w)
	check(same, "... the same names as tools/boxedword_retro.txt")
	var blocked := {}
	var list_file := ProjectSettings.globalize_path("res://").path_join("../tools/boxedword_blocked.txt").simplify_path()
	for line in FileAccess.get_file_as_string(list_file).split("\n"):
		if line.length() == 64 and not line.begins_with("#"):
			blocked[line] = true
	var clean := true
	for w in retro:
		clean = clean and not blocked.has(w.sha256_text())
	check(clean, "no retro name is a blocked word")
	# the daily retro game
	var first := {"year": 2026, "month": 12, "day": 1}
	check(BW.retro_name(first) == retro[0] and BW.retro_name({"year": 2026, "month": 12, "day": 2}) == retro[1],
		"1 December 2026 is retro game #1, and each day the next name")
	check("".join(retro).sha256_text() == "8283bd98e4cbbd61822a18cfd82019ccf14ef36fa1209e96c4d9dc853ed96fa0",
		"the retro names' order is fixed, so everyone gets the same game on the same day")
	check(BW.retro_name_for(169) == retro[0] and BW.retro_name_for(0) == retro[167], "after the last name, they start again")
	check(BW.retro_title(8) == "Retro game #8" and BW.retro_title(0) == "Retro game", "the retro game's title has its number (none before 1 December)")
	# guessing a name
	check(BW.retro_guess_ok("zzzzzzz", "shinobi") and BW.retro_guess_ok("TETRIS", "tetris"), "any letters count as a retro guess")
	check(not BW.retro_guess_ok("tetri", "tetris") and not BW.retro_guess_ok("tetr1s", "tetris") and not BW.retro_guess_ok("", ""),
		"... as long as it's the name's length, in plain letters")
	check(BW.mark("shinobi", "shinobi").size() == 7 and BW.mark("shinobi", "shinobi").count(R) == 7, "a seven-letter name: seven marks")
	check(BW.mark("ninja", "rogue") == [N, N, N, N, N] and BW.mark("mercs", "pacmen") == [P, P, N, P, N],
		"names of other lengths are marked the same way")
	check(BW.mark("outcast", "outcast") == [R, R, R, R, R, R, R] and BW.result(["outcast"], "outcast") == 1, "the right name wins")
	var rr := BW.rows_for(["bomberzz"], "bombjack")
	check(BW.hard_problem("bombjack", rr) == "" and BW.hard_problem("zombjack", rr) == "Hard mode: letter 1 must be B.",
		"hard mode works on retro names too")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pick_ok := true
	for i in 200:
		var w := BW.random_retro(rng, "tetris")
		pick_ok = pick_ok and w != "tetris" and retro.has(w)
	check(pick_ok, "retro practice picks a name from the list, never the one just played")
	# its own streak, and nothing counted twice
	var st := BW.blank()
	var game := BW.retro_game(st, first)
	check(game.number == 1 and game.guesses.is_empty() and not game.has("spelling"), "a new daily retro game: no spelling, names are the same in US and UK")
	BW.record(st, "retro", true, 3, 1)
	BW.record(st, "retro", true, 4, 2)
	check(st.stats.retro_streak == 2 and st.stats.retro_best == 2 and st.stats.retro_played == 2 and st.stats.retro_won == 2
		and st.stats.retro_wins_in == [0, 0, 1, 1, 0, 0], "retro wins on days in a row make a retro streak")
	check(st.stats.daily_played == 0 and st.stats.streak == 0 and st.stats.wins_in == [0, 0, 0, 0, 0, 0] and BW.streak_now(st, 2) == 0
		and BW.streak_now(st, 2, true) == 2, "... kept apart from the daily word's")
	BW.record(st, "retro", true, 1, 2)
	check(st.stats.retro_played == 2 and st.stats.retro_streak == 2, "the same daily retro game is never counted twice")
	BW.record(st, "daily", true, 2, 2)
	BW.record(st, "daily", false, 6, 2)
	check(st.stats.daily_played == 1 and st.stats.daily_won == 1, "the same daily word is never counted twice")
	BW.record(st, "retro_practice", true, 5, 0)
	BW.record(st, "retro_practice", false, 6, 0)
	check(st.stats.retro_practice_played == 2 and st.stats.retro_practice_won == 1 and st.stats.retro_wins_in[4] == 1
		and st.stats.practice_played == 0, "retro practice is counted on its own")
	# a 0.9 save (five-letter words)
	var path := BW.save_path()
	var had := FileAccess.file_exists(path)
	var old := FileAccess.get_file_as_string(path) if had else ""
	FileAccess.open(path, FileAccess.WRITE).store_string(
		'{"daily": {"number": 8, "guesses": ["earth", "chafe", "crane", "tried", "bloke", "spine"]}, "practice": {"answer": "chafe", "guesses": ["earth"]},'
		+ ' "retro_practice": {"answer": "notagame", "guesses": ["zzzzzzzz"]}, "stats": {"daily_played": 7, "daily_won": 6, "streak": 0, "best": 5, "last_win": 7}}')
	st = BW.load_state()
	check(st.stats.last_daily == 8 and st.daily.number == 8 and st.daily.guesses.is_empty() and st.stats.daily_played == 7 and st.stats.best == 5,
		"a 0.9 save: today's finished five-letter game is put aside, its stats kept")
	check(st.practice.answer == "" and st.practice.guesses.is_empty() and st.retro_practice.answer == "" and st.retro_practice.guesses.is_empty(),
		"... a five-letter practice word is swapped for a new one, and a name that isn't on the list is dropped")
	var today8 := {"year": 2026, "month": 12, "day": 8}
	check(BW.daily_game(st, today8).guesses.is_empty() and BW.daily_word(today8).length() == 6, "... and today's six-letter word can still be played")
	BW.record(st, "daily", true, 2, 8)
	check(st.stats.daily_played == 7 and st.stats.daily_won == 6, "... but isn't counted, as today's game already was")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"daily": {"number": 8, "guesses": ["earth", "chafe"]}, "stats": {"daily_played": 7, "daily_won": 7, "streak": 3, "best": 3, "last_win": 7}}')
	st = BW.load_state()
	BW.record(st, "daily", true, 2, 8)
	check(st.stats.daily_played == 8 and st.stats.streak == 4 and st.stats.best == 4,
		"a five-letter game left half played wasn't counted, so today's six-letter word is, and the streak goes on")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"daily": {"number": 8, "guesses": ["earth", "chafe"]}, "stats": {"daily_played": 8, "streak": 4, "last_win": 8}}')
	check(BW.load_state().stats.last_daily == 8, "a five-letter game won today was counted: today isn't counted again")
	var name8 := BW.retro_name_for(8)
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({"retro": {"number": 8, "guesses": ["abc", name8, "toolongname", 4]},
		"retro_practice": {"answer": "TETRIS", "guesses": ["zzzzzz", "ab"]}}))
	st = BW.load_state()
	check(st.retro.guesses == [name8] and st.retro_practice.answer == "TETRIS" and st.retro_practice.guesses == ["zzzzzz"],
		"retro guesses that don't fit the name are dropped from a save")
	DirAccess.remove_absolute(path)
	if had:
		FileAccess.open(path, FileAccess.WRITE).store_string(old)
	# the screens
	var t = BWUI.Tiles.new(100.0, 12.0, 6)
	var area: Vector2 = t.area
	t.set_letters(8)
	var eight: float = t.tile
	var fits: bool = 8 * eight + 7 * 12.0 <= area.x + 0.01 and t.origin().x >= -0.01
	t.set_letters(4)
	check(area.x == 6 * 100.0 + 5 * 12.0 and eight < 100.0 and fits and t.tile == 100.0 and t.origin().x > 0.0,
		"the tiles get smaller to fit an eight-letter name, and a short one sits in the middle")
	t.free()
	check(BWUI.MENU == ["daily", "practice", "retro", "retro_practice", "library", "options", "help"],
		"the menu: Daily word, Practice, Retro game, Retro practice, Library (since 0.11.0), Options, How to play")
	check(BWUI.NUMBER_WORDS[7] == "seven" and BWUI.NUMBER_WORDS[6] == "six", "'Not enough letters: the name has seven.'")
	var ui := FileAccess.get_file_as_string("res://scripts/boxedword_ui.gd")
	check(ui.contains("elif _named():") and ui.contains("BW.record(state, mode, res == 1"), "a retro (or Library) guess skips the word check, and each mode counts in its own stats")
	check(BWSound.CHEER_NOTES.size() == BW.RETRO_LONGEST, "a celebration note for each of up to eight greens")


## v0.11.0: BoxedWord's Library mode, with names from the player's own games, read from
## a pretend ROMs folder (tests/fixtures/library/roms: game lists and empty files).
func _v0110_checks() -> void:
	# the blocked words' fingerprints are in the app now
	var listed := {}
	var list_file := ProjectSettings.globalize_path("res://").path_join("../tools/boxedword_blocked.txt").simplify_path()
	for line in FileAccess.get_file_as_string(list_file).split("\n"):
		if line.length() == 64 and not line.begins_with("#"):
			listed[line] = true
	var in_app := BW.words("BLOCKED")
	var same := in_app.size() == listed.size() and listed.size() >= 200
	for h in in_app:
		same = same and listed.has(h) and BW.blocked().has(h)
	check(same, "the blocked words' fingerprints are in the app, the same %d as tools/boxedword_blocked.txt" % listed.size())
	# one name
	var cases := {"Tetris (USA)": "tetris", "Pac-Man": "pacman", "Q*bert": "qbert", "R-Type [!]": "rtype", "Pokémon": "pokemon",
		"Tetris™": "tetris", "PONG": "pong", "Doom 64": "", "Super Mario Land": "", "Super_Mario": "", "Bomberman": "",
		"Abc": "", "Ghosts &amp; Goblins": "", "Tekken3": "", "Readme": "", "(USA)": "", "Yoshi!": "yoshi",
		# since 0.11.1: two short words, and a long name's main title
		"Dig Dug": "digdug", "Sky_Kid (Japan)": "skykid", "Ms. Pac-Man": "mspacman", "Golden Axe": "", "Donkey Kong": "",
		"Metroid: Zero Mission": "metroid", "Metroid - Zero Mission (USA)": "metroid", "Mega Man: Dr. Wily's Revenge": "megaman",
		"Pokémon - Red Version (USA, Europe)": "pokemon", "Castlevania: Aria of Sorrow": "", "Street Fighter II: Turbo": "",
		"Halo: Reach": "halo", "Pac-Man - Championship Edition": "pacman", "Super Mario Land 2: 6 Golden Coins": ""}
	var all_ok := true
	for raw in cases:
		if BWLib.clean_name(raw) != cases[raw]:
			all_ok = false
			print("      %s -> '%s'" % [raw, BWLib.clean_name(raw)])
	check(all_ok, "a name is used if it's 4 to 8 letters once (USA), [!], accents and marks are taken off: one word, two short words joined up, or a long name's main title")
	check(BWLib.untagged("Tetris (World) (Rev 1) [!]") == "Tetris" and BWLib.untagged("Ghosts &amp; Goblins") == "Ghosts & Goblins",
		"tags come off, and &amp; reads as &")
	# a game list
	var root := ProjectSettings.globalize_path("res://tests/fixtures/library/roms")
	var gl := BWLib.read_gamelist(root.path_join("gb/gamelist.xml"))
	check(gl.size() == 6 and gl[0].name == "Tetris" and gl[0].path == "./Tetris (World) (Rev 1).gb" and not gl[0].hidden
		and gl[2].name == "Secret" and gl[2].hidden and gl[4].name == "Pokémon Red Version",
		"a gamelist.xml's games are read (a folder's entry isn't one), with their paths and which are hidden")
	# the whole ROMs folder
	var lib := BWLib.scan(root, {})
	var want := {"contra": ["nes"], "digdug": ["nes"], "doom": ["dos", "snes"], "galaga": ["mame"], "kwirk": ["gb"],
		"megaman": ["gb"], "metroid": ["gba", "nes"], "pacman": ["nes"], "pokemon": ["snes"], "qbert": ["gb"], "rogue": ["ports"],
		"tetris": ["gb", "nes"], "tomba": ["psx"], "wordtris": ["gb"]}
	check(lib.names == want, "the pretend ROMs folder gives 14 names, each with the consoles it's on")
	check(int(lib.games) == 26 and int(lib.version) == BWLib.CACHE_VERSION and lib.root == root,
		"... from 26 games (a CD game's .cue and .bin count once)")
	check(not lib.names.has("secret") and not lib.names.has("neogeo") and not lib.names.has("mslug") and not lib.names.has("lost"),
		"hidden games, BIOS files, arcade code names (MSLUG.ZIP) and hidden folders are left out")
	check(lib.names.has("wordtris") and lib.names.has("qbert") and lib.names.has("kwirk") and lib.names.has("doom"),
		"games the game list doesn't have yet come from their file names, in folders too (DOOM.PC is one game)")
	var blocked_lib := BWLib.scan(root, {"wordtris".sha256_text(): true})
	check(not blocked_lib.names.has("wordtris") and blocked_lib.names.size() == 13 and int(blocked_lib.games) == 26,
		"a name whose fingerprint is blocked is left out")
	var none := BWLib.scan(root.path_join("no_such_folder"), {})
	check(int(none.games) == 0 and (none.names as Dictionary).is_empty(), "no ROMs folder: no games and no names")
	check(BWLib.scan(root, {}, Callable(), [true]) == {"stopped": true}, "it can be stopped (the app closing)")
	# consoles and the clue
	check(BWLib.console_name("gba") == "Game Boy Advance" and BWLib.console_name("psx") == "PlayStation"
		and BWLib.console_name("megadrive") == "Mega Drive", "console names for Batocera's folders")
	var es := BWLib.es_system_names(ProjectSettings.globalize_path("res://tests/fixtures/library/es_systems.cfg"))
	check(es == {"pretend": "Pretend Console", "gba": "Another Name For It"}, "other consoles' names come from Batocera's es_systems.cfg")
	check(BWLib.clue(["gb"]) == "You have it on Game Boy." and BWLib.clue(["gb", "nes"]) == "You have it on Game Boy and NES."
		and BWLib.clue(["gb", "nes", "psx"]) == "You have it on Game Boy, NES and PlayStation."
		and BWLib.clue(["gb", "nes", "psx", "n64", "snes"]) == "You have it on Game Boy, NES, PlayStation and 2 more."
		and BWLib.clue(["gc", "gamecube"]) == "You have it on GameCube.", "the clue says which consoles it's on")
	check(BWLib.clue(["psx", "n64", "snes"]) == "You have it on PlayStation, Nintendo 64 and Super Nintendo."
		and BWLib.clue(["gba", "ngpc", "wswanc"]) == "You have it on Game Boy Advance and 2 more."
		and BWLib.clue(["ngpc", "wswanc", "pcenginecd", "gb", "nes"]) == "You have it on Neo Geo Pocket Color and 4 more."
		and BWLib.clue(["gba", "ngpc", "wswanc"], 200) == "You have it on Game Boy Advance, Neo Geo Pocket Color and WonderSwan Color.",
		"long console names: it names fewer, so the clue stays one line")
	check(BW.LIBRARY_CLUE == 4, "the clue shows after 4 guesses")
	check(BWLib.grouped(190000) == "190,000" and BWLib.grouped(12) == "12" and BWLib.grouped(1234567) == "1,234,567", "big numbers have commas")
	var names := PackedStringArray(["doom", "pong", "tetris"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var picks_ok := true
	for i in 100:
		var n := BWLib.pick(names, rng, "tetris")
		picks_ok = picks_ok and n != "tetris" and names.has(n)
	check(picks_ok and BWLib.pick(PackedStringArray(["pong"]), rng, "pong") == "pong" and BWLib.pick(PackedStringArray(), rng) == "",
		"Library picks one of the names, never the one just played")
	# what was found is kept
	var cache := BWLib.cache_path()
	var had := FileAccess.file_exists(cache)
	var old := FileAccess.get_file_as_string(cache) if had else ""
	BWLib.save_cache(lib)
	var back := BWLib.load_cache()
	check(back.names == lib.names and int(back.games) == 26, "what the look found is kept in boxedword_library.json")
	FileAccess.open(cache, FileAccess.WRITE).store_string("{not json")
	var damaged := BWLib.load_cache()
	FileAccess.open(cache, FileAccess.WRITE).store_string('{"version": 99, "names": {}}')
	check(damaged.is_empty() and BWLib.load_cache().is_empty(), "a damaged or older file counts as not looked yet")
	if had:
		FileAccess.open(cache, FileAccess.WRITE).store_string(old)
	else:
		DirAccess.remove_absolute(cache)
	# its own stats, and the save
	var st := BW.blank()
	check(st.library == {"answer": "", "systems": [], "guesses": [], "hard": false} and BW.MODES.has("library"), "a new save has a Library game")
	BW.record(st, "library", true, 5, 0)
	BW.record(st, "library", false, 6, 0)
	check(st.stats.library_played == 2 and st.stats.library_won == 1 and st.stats.library_wins_in == [0, 0, 0, 0, 1, 0]
		and st.stats.retro_practice_played == 0 and st.stats.practice_played == 0 and st.stats.wins_in == [0, 0, 0, 0, 0, 0],
		"Library is counted in its own stats")
	var path := BW.save_path()
	var had_save := FileAccess.file_exists(path)
	var old_save := FileAccess.get_file_as_string(path) if had_save else ""
	FileAccess.open(path, FileAccess.WRITE).store_string('{"stats": {"daily_played": 3, "retro_wins_in": [0, 1, 0, 0, 0, 0]}}')
	st = BW.load_state()
	check(st.library.answer == "" and st.stats.library_played == 0 and st.stats.library_wins_in == [0, 0, 0, 0, 0, 0]
		and st.stats.daily_played == 3, "a 0.10 save gets an empty Library game, and keeps its stats")
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({"library": {"answer": "galaga", "systems": ["mame", 5],
		"guesses": ["zzzzzz", "abc", "galaga", "toolong1"], "hard": true}}))
	st = BW.load_state()
	check(st.library.answer == "galaga" and st.library.systems == ["mame"] and st.library.guesses == ["zzzzzz", "galaga"] and st.library.hard,
		"a Library game is kept in the save; guesses that don't fit the name are dropped")
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({"library": {"answer": "supermarioland", "guesses": ["zzzz"]}}))
	st = BW.load_state()
	check(st.library.answer == "" and st.library.guesses.is_empty(), "... and a name that can't be one is dropped")
	if had_save:
		FileAccess.open(path, FileAccess.WRITE).store_string(old_save)
	else:
		DirAccess.remove_absolute(path)
	var ui := FileAccess.get_file_as_string("res://scripts/boxedword_ui.gd")
	check(ui.contains("BWLib.scan(root, blocked, step, stop)") and ui.contains("_scan_thread.start("),
		"the games are looked through on another thread, so the screens keep moving")
	_v0111_checks()


## v0.11.1: more Library names, from two short words and long names' main titles.
func _v0111_checks() -> void:
	check(BWLib.main_title("Metroid: Zero Mission") == "Metroid" and BWLib.main_title("Metroid - Zero Mission") == "Metroid"
		and BWLib.main_title("Pac-Man") == "Pac-Man" and BWLib.main_title("Tetris") == "Tetris"
		and BWLib.main_title("Halo: Reach - Legendary") == "Halo", "a long name's main title is before its first colon or spaced dash")
	check(BWLib.name_words("Dig Dug (Japan)") == PackedStringArray(["dig", "dug"]) and BWLib.name_words("Tetris") == PackedStringArray(["tetris"])
		and BWLib.name_words("Super Mario Land").is_empty(), "a name's words are kept, one or two")
	check(BWLib.library_name("Dig Dug", {}) == "digdug" and BWLib.library_name("Dig Dug", {"dug".sha256_text(): true}) == ""
		and BWLib.library_name("Dig Dug", {"digdug".sha256_text(): true}) == "", "two words: neither word, nor both joined, may be blocked")
	check(BWLib.CACHE_VERSION == 2, "a look from 0.11.0 is done again, to find the new names")
	var lib := BWLib.scan(ProjectSettings.globalize_path("res://tests/fixtures/library/roms"), {})
	check(lib.names.has("digdug") and lib.names.has("megaman") and lib.names.get("metroid") == ["gba", "nes"]
		and not lib.names.has("goldenaxe") and not lib.names.has("supermetroid") and not lib.names.has("donkeykong"),
		"the pretend folder: DIGDUG and MEGAMAN are found, METROID is on both consoles, and too-long joins are left out")
	var ui := FileAccess.get_file_as_string("res://scripts/boxedword_ui.gd")
	check(ui.contains("Dig Dug is DIGDUG") and ui.contains("Metroid: Zero Mission is METROID"), "Library and How to play say how names are made")


func _bytes(n: int) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(n)
	return p
