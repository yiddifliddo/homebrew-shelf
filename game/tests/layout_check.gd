extends SceneTree
## Homebrew Shelf v0.11.0 - checks that every game fits on the screen: each game on the
## GitHub list (and any Homebrew Hub games saved in a cache folder) is shown in a
## console's games list and on its details screen in the real app. Neither screen may be
## wider than the 1920 x 1080 picture or run off the bottom (so Install and Back stay in
## view), and no real game's words may be cut off. A made-up game with the longest real
## title, developer and licence and a very long description is tried too, and the same
## again with no spaces to wrap at: its words may be cut off at the edge, but the screens
## must stay the same size. Then pictures of every size and shape (huge, tiny, very tall,
## very wide) are put on the TVs, which must stay the same size too. Last, BoxedWord's
## screens (its menu, a game being played with the longest message, a lost game with huge
## stats, Options and How to play) must fit too, with nothing cut off.
## No network needed. Heights are only measured with a display, so run it with xvfb-run
## (without --headless); --headless checks the widths only.
## Run:  xvfb-run godot --path game --script res://tests/layout_check.gd -- --roms=/userdata/roms --es=http://127.0.0.1:9 [--hub-cache=<cache folder>] [--shots=<folder>]
## --shots=<folder> saves pictures of ColorMix, the game with the longest description and
## a made-up game, in the games list and on the details screen.

const Settings = preload("res://scripts/settings.gd")
const Catalog = preload("res://scripts/catalog.gd")
const MAIN := "res://scenes/main.tscn"

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("Homebrew Shelf layout check")
	var app: Node = (load(MAIN) as PackedScene).instantiate()
	root.add_child(app)
	await _wait(3.0)                                      # the start-up screen, ready for A
	_press(JOY_BUTTON_A)
	await _wait(0.8)
	var intro_gone := true
	for c in app.get_children():
		if c.get_script() == preload("res://scripts/intro.gd") and not c.is_queued_for_deletion():
			intro_gone = false
	check(intro_gone, "the start-up screen is out of the way")
	var width: float = app.get_viewport_rect().size.x
	var height: float = app.get_viewport_rect().size.y
	var games: Array = app.hub.curated()
	var hub := _hub_games(Settings.arg("hub-cache"))
	# the worst real case: the longest title, developer and licence on the lists, the most
	# tags, and a very long description, all on one made-up game; then the same lengths
	# with no spaces to wrap at
	var worst := {"slug": "x-worst", "platform": "TIC80", "date": "2026-12-08", "title": "", "developer": "", "license": "", "tags": [],
		"description": "A long made-up description that goes on and on, to see that it is cut short. ".repeat(30),
		"website": "https://example.com/" + "a".repeat(120)}
	for g in games + hub:
		for key in ["title", "license"]:
			if str(g.get(key, "")).length() > str(worst[key]).length():
				worst[key] = str(g.get(key, ""))
		if Catalog.developer_text(g).length() > str(worst.developer).length():
			worst.developer = Catalog.developer_text(g)
		if g.get("tags") is Array and (g.tags as Array).size() > (worst.tags as Array).size():
			worst.tags = g.tags
	var unbroken := {"slug": "x-word", "platform": "GBA", "title": "x".repeat(str(worst.title).length()),
		"developer": "y".repeat(str(worst.developer).length()), "license": "z".repeat(str(worst.license).length())}
	var made_up := [worst, unbroken]
	print("%d games from the GitHub list, %d from Homebrew Hub, %d made up" % [games.size(), hub.size(), made_up.size()])

	var too_wide := []
	var too_tall := []
	var cut_off := []
	var list_tv := []
	for e in games + hub + made_up:
		var w := await _widths(app, e)
		if w.list > width + 0.5 or w.detail > width + 0.5:
			too_wide.append("%s (games list %d, details %d)" % [str(e.get("title", "")).left(40), w.list, w.detail])
		if w.list_h > height + 0.5 or w.detail_h > height + 0.5:
			too_tall.append("%s (games list %d, details %d)" % [str(e.get("title", "")).left(40), w.list_h, w.detail_h])
		if not w.fits and not made_up.has(e):
			cut_off.append(str(e.get("title", "")).left(40))
		if not list_tv.has(w.tv):
			list_tv.append(w.tv)
	for t in too_wide:
		print("    too wide: " + t)
	check(too_wide.is_empty(), "every game fits across the screen, in the games list and on its details screen (%d checked)" % (games.size() + hub.size() + made_up.size()))
	for t in too_tall:
		print("    too tall: " + t)
	if DisplayServer.get_name() == "headless":
		print("  --    heights need a display (run with xvfb-run, without --headless): not checked")
	else:
		check(too_tall.is_empty(), "nothing runs off the bottom of the screen: Install and Back stay in view")
		for t in cut_off:
			print("    cut off: " + t)
		check(cut_off.is_empty(), "no real game's words are cut off, in the games list or on its details screen")
		var longest: Dictionary = {}
		for g in games:
			if str(g.get("description", "")).length() > str(longest.get("description", "")).length():
				longest = g
		await _widths(app, longest)
		var button: Rect2 = app._det_install.get_global_rect()
		check(app._det_desc.text.ends_with(" ...") and app._det_desc.text.length() < 420 and button.end.y <= height,
			"the longest description (%s) is cut short to fit, and the Install button shows" % str(longest.get("title", "")))
	check(list_tv.size() == 1, "the games list's TV is the same size for every game (%s)" % ", ".join(list_tv.map(func(v): return "%dx%d" % [v.x, v.y])))
	await _pictures(app, games[0], width, height)
	var color: Array = games.filter(func(g): return str(g.title) == "ColorMix")
	var w := await _widths(app, color[0]) if color.size() == 1 else {"list": INF, "detail": INF, "lines": 0}
	check(w.list <= width + 0.5 and w.detail <= width + 0.5 and w.lines >= 2,
		"ColorMix's long licence wraps onto a second line, with its full credit")
	await _boxedword(app, width, height)
	var shots := Settings.arg("shots")
	if shots != "" and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(shots)
		var long_desc: Dictionary = {}
		for g in games:
			if str(g.get("description", "")).length() > str(long_desc.get("description", "")).length():
				long_desc = g
		for pair in [["colormix", color[0] if color.size() == 1 else {}], ["longest", long_desc], ["made_up", made_up[0]]]:
			await _widths(app, pair[1], shots.path_join(pair[0]))
		print("    pictures saved in " + shots)
	app.queue_free()
	await _wait(0.2)
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


## How wide and tall the games list and the details screen are with this game showing,
## whether all its words fit in their frames, and the size of the games list's TV.
func _widths(app: Node, e: Dictionary, shot: String = "") -> Dictionary:
	app.entries = [e]
	app._show("list")
	app._preview(0)                                       # the picture is only fetched later
	await process_frame
	await process_frame
	var list: float = app._screens.list.size.x
	var list_h: float = app._screens.list.size.y
	var fits := _fits(app._prev_info)
	var tv: Vector2 = app._prev_tv.root.size
	if shot != "":
		await _snap(shot + "_list.png")
	var licence := 0
	for c in app._prev_info.get_children():
		if c is Label and c.text.begins_with("Licence:"):
			licence = c.get_line_count()
	app.entry = e
	app._show("detail")                                   # the list stops waiting for its picture
	app._det_status.text = ""                             # as open_detail does
	app._refresh_detail()
	for i in 20:                                          # the page fits itself in a few frames
		await process_frame
		if i > 1 and _fits(app._det_info):
			break
	var detail: float = app._screens.detail.size.x
	var detail_h: float = app._screens.detail.size.y
	fits = fits and _fits(app._det_info)
	if shot != "":
		await _snap(shot + "_details.png")
	app._show("home")
	return {"list": list, "detail": detail, "list_h": list_h, "detail_h": detail_h, "lines": licence, "fits": fits, "tv": tv}


## Whether a column of words fits in its frame, so nothing is cut off at the edge.
func _fits(info: Control) -> bool:
	var frame := info.get_parent() as Control
	var need := info.get_combined_minimum_size()
	return need.x <= frame.size.x + 0.5 and need.y <= frame.size.y + 0.5


## Pictures of every size and shape on the games list's TV and a game's TV: the TVs and
## the screens must stay the same size, and each picture must stay inside its TV.
func _pictures(app: Node, e: Dictionary, width: float, height: float) -> void:
	var sizes := [Vector2i(4000, 3000), Vector2i(64, 2000), Vector2i(3000, 40), Vector2i(1, 1), Vector2i(160, 144), Vector2i(1920, 1080)]
	var bad := []
	for where in ["list", "detail"]:
		app.entries = [e]
		app.entry = e
		app._show(where)
		if where == "list":
			app._preview(0)
			app._focus_slug = "x-picture-check"              # so its own picture doesn't come in later
		else:
			app._det_status.text = ""
			app._refresh_detail()
		var tv: Dictionary = app._prev_tv if where == "list" else app._det_tv
		var screen: Control = app._screens[where]
		await process_frame
		await process_frame
		var tv_size: Vector2 = tv.root.size
		for s in sizes:
			var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
			img.fill(Color(0.9, 0.5, 0.2))
			app._tv_show(tv, ImageTexture.create_from_image(img), "NO PICTURE")
			await process_frame
			await process_frame
			var inside: Rect2 = (tv.tex.get_parent() as Control).get_global_rect()
			var pic: Rect2 = tv.tex.get_global_rect()
			if tv.root.size != tv_size or screen.size.x > width + 0.5 or screen.size.y > height + 0.5 or not inside.encloses(pic):
				bad.append("%s %dx%d (TV %dx%d, was %dx%d)" % [where, s.x, s.y, tv.root.size.x, tv.root.size.y, tv_size.x, tv_size.y])
		app._tv_show(tv, null, "")
	app._show("home")
	for b in bad:
		print("    picture stretched it: " + b)
	check(bad.is_empty(), "pictures of every size and shape (huge, tiny, very tall, very wide) keep both TVs and their screens the same size")


## BoxedWord's screens, at their fullest: each must fit on the screen, every framed
## column of words must fit in its frame, and the label maker and the buttons under the
## stats must stay above the footer. What's saved isn't touched.
func _boxedword(app: Node, width: float, height: float) -> void:
	var BW = load("res://scripts/boxedword.gd")
	var bw: Node = app.bw
	var keep: Dictionary = bw.state
	var st: Dictionary = BW.blank()
	var n: int = BW.daily_number(BW.today())
	st.hard = true
	for k in st.stats:                               # every count as big as it gets
		if k.ends_with("wins_in"):
			st.stats[k] = [9999, 9999, 9999, 9999, 9999, 9999]
		elif k.ends_with("last_win") or k.ends_with("last_daily"):
			st.stats[k] = n
		else:
			st.stats[k] = 99999 if k.ends_with("played") or k.ends_with("won") else 9999
	st.daily = {"number": n, "guesses": ["earths", "cabins"], "spelling": "US", "hard": true}
	bw.state = st
	var heights := DisplayServer.get_name() != "headless"
	var bottom: float = height - float((app.get_script() as GDScript).get_script_constant_map().FOOTER_H)
	var bad := []
	bw.show_menu()
	await _bw_fits(app, "bw_menu", width, height, bad)
	bw.mode = "daily"
	bw._date = BW.today()
	bw.typing = "fibr"
	app._show("bw_game")
	bw._refresh_game()
	bw._msg.text = "FIBRES is the UK spelling. This word uses US spelling (Options)."
	await _bw_fits(app, "bw_game", width, height, bad)
	var maker: Rect2 = bw._wheel.get_parent().get_global_rect()
	if heights and (maker.end.y > bottom + 0.5 or maker.end.x > width - 80.0 + 0.5):
		bad.append("the label maker runs off (%s)" % maker)
	var words := ["earths", "cabins", "bright", "summit", "thrift", "crater"]
	words.erase(BW.daily_word(bw._date))
	while words.size() < 6:
		words.append("lemony" if not words.has("lemony") else "grapes")
	st.daily.guesses = words
	bw.typing = ""
	bw._refresh_game()
	await _bw_fits(app, "bw_game (lost, huge stats)", width, height, bad)
	for b in bw._after.get_children():
		if heights and (b as Control).get_global_rect().end.y > bottom + 0.5:
			bad.append("the %s button runs off the bottom" % (b as Button).text)
	# retro names: the longest (eight letters, smaller tiles) and the shortest (four)
	for size in [BW.RETRO_LONGEST, BW.RETRO_SHORTEST]:
		var name := ""
		for w in BW.words("RETRO"):
			if w.length() == size:
				name = w
				break
		var tries := []
		for i in 5:
			tries.append("abcdefghij".substr(i, size))
		st.retro_practice = {"answer": name, "guesses": tries, "hard": true}
		bw.mode = "retro_practice"
		bw.typing = name.substr(0, size - 1)
		bw._refresh_game()
		bw._msg.text = "Hard mode: use the %s you found." % name[0].to_upper()
		await _bw_fits(app, "bw_game (retro, %d letters)" % size, width, height, bad)
		var board: Control = bw._board
		var o: Vector2 = board.origin()
		if o.x < -0.5 or o.y < -0.5 or board.letters != size or (size == BW.RETRO_LONGEST and board.tile >= board.base_tile):
			bad.append("the %d-letter retro board doesn't fit its box" % size)
		st.retro_practice.guesses.append(name)
		bw.typing = ""
		bw._refresh_game()
		await _bw_fits(app, "bw_game (retro won, %d letters)" % size, width, height, bad)
	# Library: an eight-letter name, the clue at its longest, and huge numbers
	var keep_lib: Dictionary = bw._library
	var keep_names: PackedStringArray = bw._library_names
	var keep_loaded: bool = bw._library_loaded
	var long_day := int(Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 9, "day": 30, "hour": 12, "minute": 0, "second": 0}))
	bw._library = {"version": 1, "games": 1234567, "scanned": long_day, "names": {"wordtris": ["gba", "ngpc", "wswanc", "pcenginecd", "gb"]}}
	bw._library_names = PackedStringArray()
	bw._library_names.resize(123456)
	bw._library_loaded = true
	st.library = {"answer": "wordtris", "systems": ["gba", "ngpc", "wswanc", "pcenginecd", "gb", "nes", "snes", "psx", "n64",
		"megadrive", "gamegear", "saturn", "dreamcast", "lynx"], "guesses": ["abcdefgh", "bcdefghi", "cdefghij", "defghijk"], "hard": true}
	bw.mode = "library"
	bw.typing = "wordtri"
	app._show("bw_game")
	bw._refresh_game()
	bw._msg.text = "Hard mode: use the W you found."
	await _bw_fits(app, "bw_game (library, clue)", width, height, bad)
	st.library.guesses.append_array(["efghijkl", "fghijklm"])
	bw.typing = ""
	bw._refresh_game()
	await _bw_fits(app, "bw_game (library lost, huge stats)", width, height, bad)
	for b in bw._after.get_children():
		if heights and (b as Control).get_global_rect().end.y > bottom + 0.5:
			bad.append("the %s button runs off the bottom (Library)" % (b as Button).text)
	bw._scanning = true
	bw._scan_progress = [999, 999, 1234567, "ngpc"]
	bw.show_library()
	await _bw_fits(app, "bw_library (looking)", width, height, bad)
	bw._scanning = false
	bw._refresh_library()
	await _bw_fits(app, "bw_library (found)", width, height, bad)
	for b in bw._lib_buttons.get_children():
		if heights and (b as Control).get_global_rect().end.y > bottom + 0.5:
			bad.append("the %s button runs off the bottom (Library's screen)" % (b as Button).text)
	bw._library_names = PackedStringArray()
	bw._refresh_library()
	await _bw_fits(app, "bw_library (no names)", width, height, bad)
	bw._library_names.resize(123456)
	bw.mode = "daily"
	bw.show_options()
	await _bw_fits(app, "bw_options", width, height, bad)
	bw._library = keep_lib
	bw._library_names = keep_names
	bw._library_loaded = keep_loaded
	bw.show_help()
	await _bw_fits(app, "bw_help", width, height, bad)
	bw.state = keep
	bw.typing = ""
	app.show_home()
	for b in bad:
		print("    BoxedWord: " + b)
	check(bad.is_empty(), "BoxedWord's screens fit, at their fullest, with nothing cut off")


func _bw_fits(app: Node, name: String, width: float, height: float, bad: Array) -> void:
	for i in 5:
		await process_frame
	var screen: Control = app._screens[name.get_slice(" ", 0)]
	if screen.size.x > width + 0.5 or (DisplayServer.get_name() != "headless" and screen.size.y > height + 0.5):
		bad.append("%s is %dx%d" % [name, screen.size.x, screen.size.y])
	if DisplayServer.get_name() == "headless":
		return
	var frames := screen.find_children("*", "ScrollContainer", true, false)
	for f in frames:
		var sc := f as ScrollContainer
		if sc.is_visible_in_tree() and sc.get_child_count() > 0:
			var need := (sc.get_child(0) as Control).get_combined_minimum_size()
			if need.x > sc.size.x + 0.5 or need.y > sc.size.y + 0.5:
				bad.append("%s: words cut off (%dx%d in a %dx%d frame)" % [name, need.x, need.y, sc.size.x, sc.size.y])


## Homebrew Hub games saved in a cache folder by the app (pages of its list).
func _hub_games(dir: String) -> Array:
	var out := []
	if dir == "":
		return out
	for f in DirAccess.get_files_at(dir):
		var d = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f))) if f.ends_with(".json") else null
		if d is Dictionary and d.get("entries") is Array:
			for e in d.entries:
				if e is Dictionary:
					out.append(e)
	return out


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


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
	await create_timer(seconds).timeout
