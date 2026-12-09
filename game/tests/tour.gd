extends Node
## Homebrew Shelf v0.11.1 - developer tool: drives the app with controller presses
## and saves screenshots. Not shipped in builds.
## Run:  godot --path game -- --tour=<dir> --roms=<tmp> --patches=<tmp> --es=<url> --first-launch --today=2026-12-08
##          [--broken-url=<url>] [--release-dir=<dir> --release-url=<url> --update-url=<url> --app-dir=<dir>]
## --broken-url: where the Port's download is fetched from instead, for the broken
## download screenshots; give an address that answers "not found".
## --release-dir/--release-url: a folder served by tools/test_server.py at that address,
## where the tour puts a made-up newer release for the Updates screenshots (give
## --update-url=<release-url>/latest.json, and --app-dir a made-up
## <tmp>/ports/.data/HomebrewShelf to update; set HBS_CAN_RESTART=1 to show Restart).

const Settings = preload("res://scripts/settings.gd")
const Catalog = preload("res://scripts/catalog.gd")
const BW = preload("res://scripts/boxedword.gd")

var out_dir := ""
var main: Node


func _ready() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(0.35)                           # the TV switching on
	await _shot("00a_startup_tv_on")
	await _wait(1.9)                            # first launch: the disclaimer, waiting for A
	await _shot("00b_startup_notice")
	_press(JOY_BUTTON_DPAD_RIGHT)               # ignored: only A carries on
	await _wait(0.3)
	_press(JOY_BUTTON_A)
	if not await _counts_loaded(60.0):          # counts load from Homebrew Hub
		print("TOUR FAILED: the shelf still says \"loading ...\" after 60 seconds")
		get_tree().quit(1)
		return
	await _wait(0.5)
	await _shot("01_shelf")                     # the Ports preview is made from this one
	_press(JOY_BUTTON_X)                        # sound off (the hint changes) ...
	await _wait(0.4)
	await _shot("01b_shelf_sound_off")
	_press(JOY_BUTTON_X)                        # ... and on again
	await _wait(0.3)
	_press(JOY_BUTTON_DPAD_RIGHT)               # Game Boy Color cartridge
	await _wait(0.4)
	_press(JOY_BUTTON_A)
	await _wait(4.0)
	_press(JOY_BUTTON_DPAD_DOWN)
	await _wait(3.0)                            # preview screenshot
	await _shot("02_list_gbc")
	_press(JOY_BUTTON_X)                        # show everything (demos, tools, music)
	await _wait(4.0)
	await _shot("02b_list_everything")
	_press(JOY_BUTTON_X)                        # back to games only
	await _wait(3.0)
	_press(JOY_BUTTON_Y)                        # sort A to Z
	await _wait(4.0)
	await _shot("03_list_a_to_z")
	_press(JOY_BUTTON_RIGHT_SHOULDER)           # next page
	await _wait(4.0)
	await _shot("04_list_page2")
	_press(JOY_BUTTON_A)                        # details
	await _wait(3.5)
	await _shot("05_details")
	_press(JOY_BUTTON_A)                        # install: the loading screen on the TV
	await _wait(0.25)
	await _shot("06a_loading_search")
	await _wait(0.75)
	await _shot("06_installing")
	await _wait(6.0)
	await _shot("07_installed")
	_press(JOY_BUTTON_B)                        # back to the list
	await _wait(3.0)
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	await _shot("08_shelf_after")
	_press(JOY_BUTTON_DPAD_DOWN)                # down to the Mega Drive cartridge (GitHub list)
	await _wait(0.4)
	await _shot("08b_shelf_megadrive")
	_press(JOY_BUTTON_A)
	await _wait(1.0)
	for i in 2:                                 # down to KleleAtoms MD (a release download)
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	await _wait(3.0)
	await _shot("08c_list_megadrive")
	_press(JOY_BUTTON_A)                        # details of a GitHub game
	await _wait(3.0)
	await _shot("08d_details_github")
	_press(JOY_BUTTON_A)                        # install: downloaded, fingerprint checked
	await _wait(8.0)
	await _shot("08e_installed_github")
	_press(JOY_BUTTON_B)                        # back to the list
	await _wait(1.5)
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	for i in 2:                                 # along the bottom shelf to Ports
		_press(JOY_BUTTON_DPAD_RIGHT)
		await _wait(0.25)
	await _wait(0.3)
	await _shot("08f_shelf_ports")
	_press(JOY_BUTTON_A)
	await _wait(3.0)
	await _shot("08g_list_ports")
	_press(JOY_BUTTON_A)                        # Rush of Power's details
	await _wait(3.0)
	await _shot("08h_details_port")
	var broken := _arg("broken-url")
	if broken != "":
		main.entry.files[0].url = broken
	_press(JOY_BUTTON_A)                        # install: the download is broken
	await _wait(5.0)
	await _shot("08i_broken_download")          # a QR code for reporting it
	_press(JOY_BUTTON_B)                        # back to the list, and in again
	await _wait(1.5)
	_press(JOY_BUTTON_A)
	await _wait(3.0)
	var hand := Settings.roms_root().path_join("ports").path_join(str(main.entry.port.launcher))
	var hf := FileAccess.open(hand, FileAccess.WRITE)   # a copy put in Ports by hand
	hf.store_string("#!/bin/bash\n")
	hf.close()
	_press(JOY_BUTTON_A)                        # install: it says why not, before downloading
	await _wait(1.0)
	await _shot("08j_already_there")
	DirAccess.remove_absolute(hand)
	_press(JOY_BUTTON_B)
	await _wait(1.0)
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	_press(JOY_BUTTON_DPAD_DOWN)                # down the wall to the third shelf (BoxedWord)
	await _wait(0.6)                            # the wall scrolls
	for i in 2:                                 # the Arduboy, first on that shelf
		_press(JOY_BUTTON_DPAD_LEFT)
		await _wait(0.3)
	await _shot("08k_shelf_arduboy")
	_press(JOY_BUTTON_A)
	await _wait(1.5)
	var pick := -1                              # Ardu Buggy (from the Arduboy Collection, with a
	for i in main.entries.size():               # picture), or else the first such game
		var e: Dictionary = main.entries[i]
		if str(e.get("via", "")) != "" and not (e.get("screenshots", []) as Array).is_empty():
			if pick < 0 or str(e.title) == "Ardu Buggy":
				pick = i
	pick = maxi(pick, 0)
	for i in pick:
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	await _wait(3.0)
	await _shot("08l_list_arduboy")
	_press(JOY_BUTTON_A)                        # details: where it comes from
	await _wait(3.0)
	await _shot("08m_details_arduboy")
	_press(JOY_BUTTON_A)                        # install: a .hex, fingerprint checked
	await _wait(6.0)
	await _shot("08n_installed_arduboy")
	_press(JOY_BUTTON_B)                        # back to the list
	await _wait(1.5)
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	_press(JOY_BUTTON_DPAD_RIGHT)               # the TIC-80, beside the Arduboy
	await _wait(0.4)
	await _shot("08o_shelf_tic80")
	_press(JOY_BUTTON_A)
	await _wait(1.5)
	pick = -1                                   # Comets (its maker's upload on tic80.com,
	for i in main.entries.size():               # with a cover inside the cartridge), or
		var e: Dictionary = main.entries[i]     # else the first game from tic80.com
		if str(e.get("via", "")) == "tic80.com" and (pick < 0 or str(e.title) == "Comets"):
			pick = i
	pick = maxi(pick, 0)
	for i in pick:
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	await _wait(6.0)                            # the cover is read from the cartridge
	await _shot("08p_list_tic80")
	_press(JOY_BUTTON_A)                        # details: where it comes from
	await _wait(3.0)
	await _shot("08q_details_tic80")
	_press(JOY_BUTTON_A)                        # install: a .tic, fingerprint checked
	await _wait(6.0)
	await _shot("08r_installed_tic80")
	_press(JOY_BUTTON_B)                        # back to the list
	await _wait(1.5)
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	await _boxedword()
	_press(JOY_BUTTON_DPAD_UP)                  # back up the wall (to the Master System)
	await _wait(0.6)
	_press(JOY_BUTTON_DPAD_RIGHT)               # Ports
	await _wait(0.25)
	var gone := ""                              # delete the Mega Drive game by hand, as a
	for slug in main.installer.installed():     # player might, so it shows as missing
		if str(slug).begins_with("gh-") and not str(slug).begins_with("gh-ardu-") and not str(slug).begins_with("gh-tic-"):
			gone = slug
			DirAccess.remove_absolute(str(main.installer.installed()[slug].rom))
	_press(JOY_BUTTON_DPAD_RIGHT)               # "Installed games"
	await _wait(0.25)
	_press(JOY_BUTTON_A)
	await _wait(1.0)
	await _shot("09_installed_games")           # where its files are, and how big
	for i in main._installed_slugs().find(gone):
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	await _wait(0.3)
	await _shot("09b_installed_missing")
	_press(JOY_BUTTON_A)                        # arm removal
	await _wait(0.6)
	await _shot("10_remove_confirm")
	_press(JOY_BUTTON_A)                        # remove
	await _wait(2.0)
	await _shot("11_removed")
	# fan patches: run it with the test games from tests/fixtures/patches/roms copied
	# into the ROM folder, and its patches/ copied into the patches folder
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	_press(JOY_BUTTON_DPAD_UP)                  # up to the Fan patches cartridge
	await _wait(0.4)
	await _shot("12_shelf_patches")
	_press(JOY_BUTTON_A)
	await _wait(2.5)                            # looks for each patch's game
	await _shot("13_patches_list")
	for i in 3:                                 # down to a translation that's ready to make
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	await _wait(0.3)
	await _shot("14_patch_ready")
	_press(JOY_BUTTON_A)                        # make the patched copy
	await _wait(2.5)
	await _shot("15_patch_made")
	_press(JOY_BUTTON_DPAD_DOWN)                # an MSU-1 music patch: not supported
	await _wait(0.4)
	await _shot("16_patch_music")
	for i in 2:                                 # a patch whose game isn't in the ROM folders
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	await _wait(0.3)
	await _shot("17_patch_no_game")
	_press(JOY_BUTTON_B)                        # shelf
	await _wait(1.0)
	await _shot("18_shelf_patch_made")
	if _arg("release-dir") != "":
		await _updates()
	print("TOUR DONE")
	get_tree().quit()


## BoxedWord, from the TIC-80 beside it and back: the daily word (give --today=2026-12-08,
## so it is daily word #8), spelt on the label maker's wheel with the D-pad and A, then
## Options, How to play, the daily retro game (retro game #8) and Library (with the
## pretend games from tests/fixtures/library put in the ROMs folder for it, and taken
## out again after).
func _boxedword() -> void:
	_press(JOY_BUTTON_DPAD_RIGHT)               # BoxedWord, at the end of the third shelf
	await _wait(0.4)
	await _shot("24_shelf_boxedword")
	_press(JOY_BUTTON_A)
	await _wait(0.8)
	await _shot("25_boxedword_menu")
	_press(JOY_BUTTON_A)                        # Daily word
	await _wait(0.8)
	await _spell("gar")
	await _wait(0.3)
	await _shot("26_boxedword_stamping")        # stamped onto the label tape
	await _spell("den")
	_press(JOY_BUTTON_START)                    # enter: the tiles turn over
	await _wait(2.0)
	await _shot("27_boxedword_guess")
	await _spell(BW.daily_word(BW.today()))
	_press(JOY_BUTTON_START)
	await _wait(2.4)
	await _shot("28_boxedword_won")
	_press(JOY_BUTTON_B)                        # the menu
	await _wait(0.6)
	for i in 5:                                 # past Practice, Retro game, Retro practice and Library
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	_press(JOY_BUTTON_A)                        # Options
	await _wait(0.8)
	await _shot("29_boxedword_options")
	_press(JOY_BUTTON_B)
	await _wait(0.6)
	_press(JOY_BUTTON_DPAD_DOWN)
	await _wait(0.3)
	_press(JOY_BUTTON_A)                        # How to play
	await _wait(0.8)
	await _shot("30_boxedword_help")
	_press(JOY_BUTTON_B)
	await _wait(0.6)
	for i in 4:                                 # up from How to play to Retro game
		_press(JOY_BUTTON_DPAD_UP)
		await _wait(0.3)
	_press(JOY_BUTTON_A)                        # today's retro game
	await _wait(0.8)
	var name := BW.retro_name(BW.today())
	var guess := ""
	for g in ["pong", "ninja", "contra", "tempest", "defender", "zork", "rally", "tetris", "gradius", "galaxian"]:
		if g.length() == name.length() and g != name:
			guess = g
			break
	await _spell(guess)
	_press(JOY_BUTTON_START)                    # any letters count as a retro guess
	await _wait(2.0)
	await _shot("30a_boxedword_retro")
	await _spell(name)
	_press(JOY_BUTTON_START)
	await _wait(2.6)
	await _shot("30b_boxedword_retro_won")
	_press(JOY_BUTTON_B)                        # the menu
	await _wait(0.6)
	var added := _add_library_games()
	for i in 2:                                 # down to Library
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.3)
	_press(JOY_BUTTON_A)                        # Library: it looks through the games first
	await _wait(0.5)
	for i in 300:
		if not main.bw._scanning:
			break
		await _wait(0.1)
	await _wait(0.6)
	await _shot("30c_boxedword_library")
	_press(JOY_BUTTON_A)                        # Play
	await _wait(0.8)
	var lib_name := str(main.bw.state.library.answer)
	var tries := []
	for w in Array(main.bw._library_names) + Array(BW.words("RETRO")):
		if str(w).length() == lib_name.length() and w != lib_name and not tries.has(w) and tries.size() < 4:
			tries.append(w)
	while tries.size() < 4:
		tries.append("z".repeat(lib_name.length()))
	for w in tries:
		await _spell(w)
		_press(JOY_BUTTON_START)
		await _wait(0.8 + 0.25 * lib_name.length())
	await _wait(0.4)
	await _shot("30d_boxedword_library_clue")   # after 4 guesses: which consoles it's on
	await _spell(lib_name)
	_press(JOY_BUTTON_START)
	await _wait(1.4 + 0.25 * lib_name.length())
	await _shot("30e_boxedword_library_won")
	_press(JOY_BUTTON_B)                        # the menu
	await _wait(0.6)
	for f in added:                             # the pretend games come out again
		_remove_dir(f)
	_press(JOY_BUTTON_B)                        # the shelf: its cartridge shows the streak
	await _wait(1.0)
	await _shot("31_shelf_boxedword_streak")
	_press(JOY_BUTTON_DPAD_LEFT)                # back to the TIC-80
	await _wait(0.4)


## Put the pretend games from tests/fixtures/library/roms into the ROMs folder, for
## Library's screenshots: only console folders that aren't there already. Returns the
## folders made, to take out again.
func _add_library_games() -> Array:
	var from := ProjectSettings.globalize_path("res://tests/fixtures/library/roms")
	var made := []
	for sub in DirAccess.get_directories_at(from):
		var to := Settings.roms_root().path_join(sub)
		if not DirAccess.dir_exists_absolute(to):
			_copy_dir(from.path_join(sub), to)
			made.append(to)
	return made


func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for sub in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(sub), to.path_join(sub))


func _remove_dir(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		_remove_dir(dir.path_join(sub))
	DirAccess.remove_absolute(dir)


## Spell a word on BoxedWord's letter wheel: Left and Right turn it a letter, Up and Down
## five, and A stamps the letter at the pointer.
func _spell(word: String) -> void:
	for ch in word:
		var steps := posmod(ch.unicode_at(0) - 97 - int(main.bw._wheel.target), 26)
		if steps > 13:
			steps -= 26
		while absi(steps) >= 5:
			_press(JOY_BUTTON_DPAD_DOWN if steps > 0 else JOY_BUTTON_DPAD_UP)
			steps -= 5 * signi(steps)
			await _wait(0.15)
		while steps != 0:
			_press(JOY_BUTTON_DPAD_RIGHT if steps > 0 else JOY_BUTTON_DPAD_LEFT)
			steps -= signi(steps)
			await _wait(0.12)
		_press(JOY_BUTTON_A)
		await _wait(0.25)


## Updates: up to date at first (no release yet), then a made-up newer release
## appears on the test server, is found, and is installed into a made-up Ports folder.
func _updates() -> void:
	_press(JOY_BUTTON_Y)                        # Updates
	await _wait(1.0)
	await _shot("19_updates_latest")
	var p := Settings.VERSION.split(".")
	var next := "%s.%s.%d" % [p[0], p[1], int(p[2]) + 1]   # always one newer than this version
	_release(next)
	_press(JOY_BUTTON_A)                        # Check again
	await _wait(2.0)
	await _shot("20_updates_ready")             # the new version and what's new
	_press(JOY_BUTTON_B)                        # the shelf says an update is ready
	await _wait(1.0)
	await _shot("21_shelf_update_ready")
	_press(JOY_BUTTON_Y)
	await _wait(0.8)
	_press(JOY_BUTTON_A)                        # Update now: the loading screen on the TV
	await _wait(2.5)
	await _shot("22_updates_downloading")
	await _wait(9.0)
	await _shot("23_updates_done")              # Restart


func _release(version: String) -> void:
	var dir := _arg("release-dir")
	var name := "HomebrewShelf-v%s-batocera.zip" % version
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var program := PackedByteArray()
	program.resize(2 * 1024 * 1024)                   # big enough to watch it download
	for i in program.size():
		program[i] = rng.randi() % 256
	var zp := ZIPPacker.new()
	zp.open(dir.path_join(name))
	for f in [["HomebrewShelf.sh", "#!/bin/bash\n".to_utf8_buffer()], [".data/HomebrewShelf/HomebrewShelf.x86_64", program]]:
		zp.start_file(f[0])
		zp.write_file(f[1])
		zp.close_file()
	zp.close()
	var data := FileAccess.get_file_as_bytes(dir.path_join(name))
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	var sf := FileAccess.open(dir.path_join(name + ".sha256"), FileAccess.WRITE)
	sf.store_string("%s  %s\n" % [h.finish().hex_encode(), name])
	sf.close()
	var url := _arg("release-url")
	var answer := {"tag_name": "v" + version, "published_at": "2027-01-02T10:00:00Z",
		"body": ("- **Faster game lists:** each console's games appear sooner, and pages you have\n  already seen open straight away.\n"
			+ "- **New games on the GitHub list** for Super Nintendo and Mega Drive, each checked\n  against its fingerprint.\n"
			+ "- **Installed games** shows when each game was installed.\n"
			+ "- Screenshots retaken.\n\n---\n\n**New install:** download the zip below."),
		"assets": [{"name": name, "size": data.size(), "browser_download_url": "%s/slow/%s?rate=262144" % [url, name]},
			{"name": name + ".sha256", "size": 100, "browser_download_url": "%s/%s.sha256" % [url, name]}]}
	var jf := FileAccess.open(dir.path_join("latest.json"), FileAccess.WRITE)
	jf.store_string(JSON.stringify(answer))
	jf.close()


func _arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.split("=", true, 1)[1]
	return ""


func _press(button: JoyButton) -> void:
	var down := InputEventJoypadButton.new()
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventJoypadButton.new()
	up.button_index = button
	up.pressed = false
	Input.parse_input_event.call_deferred(up)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Wait (up to limit seconds) until every console's game count has come from Homebrew
## Hub, so no cartridge says "loading ..." or "offline". 01_shelf becomes the Ports
## preview picture (tests/make_art.gd --shelf=), so it must show the counts.
func _counts_loaded(limit: float) -> bool:
	var waited := 0.0
	while waited < limit:
		if _all_counts():
			return true
		await _wait(0.25)
		waited += 0.25
	return _all_counts()


func _all_counts() -> bool:
	for p in Catalog.PLATFORMS:
		var c = main._counts.get(p, null)
		if c == null or int(c) < 0:
			return false
	return true


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
