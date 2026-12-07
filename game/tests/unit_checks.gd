extends SceneTree
## Homebrew Shelf v0.1.1 - checks for the catalogue rules, using real Homebrew Hub
## answers saved in tests/fixtures/. No network needed.
## Run:  godot --headless --path game --script res://tests/unit_checks.gd

const Catalog = preload("res://scripts/catalog.gd")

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
	check(Catalog.screenshot_name(speed) == "title.png", "first screenshot is used")

	# the search URL
	check(Catalog.search_url("GB", 3, true) == "https://hh3.gbdev.io/api/search?platform=GB&page=3&page_elements=10&sort=title&order=asc", "search URL with paging and A-Z sort")
	check(Catalog.search_url("NES", 1, false, true) == "https://hh3.gbdev.io/api/search?platform=NES&page=1&page_elements=10&typetag=game", "games-only search URL")

	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
