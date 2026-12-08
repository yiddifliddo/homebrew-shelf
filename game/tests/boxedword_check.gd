extends SceneTree
## Homebrew Shelf v0.10.0 - end-to-end check of BoxedWord in the real app, with controller
## and keyboard presses: its cartridge on the shelf, the label maker's letter wheel
## (turning, holding, wrapping round, stamping, deleting), entering six-letter words, words
## that don't count, the spelling switch waiting for the next word, hard mode, winning, the
## stats, the retro game (any letters, its own stats, retro practice), and everything kept
## after a restart (and a damaged save not stopping it).
## No network needed. --today fixes the date, so the daily word is known.
## Run:  godot --path game --script res://tests/boxedword_check.gd -- --today=2026-12-08
##          --roms=<tmp> --es=http://127.0.0.1:9 [--shots=<dir>]

const Settings = preload("res://scripts/settings.gd")
const BW = preload("res://scripts/boxedword.gd")
const MAIN := "res://scenes/main.tscn"

var failures := 0
var shots := ""


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("BoxedWord check")
	shots = Settings.arg("shots")
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	var today := BW.today()
	check(today == {"year": 2026, "month": 12, "day": 8}, "the date is fixed by --today")
	var answer := BW.daily_word(today)
	var save := BW.save_path()
	var had := FileAccess.file_exists(save)
	var saved := FileAccess.get_file_as_string(save) if had else ""
	DirAccess.remove_absolute(save)
	var cfg := Settings.settings_path()
	var had_cfg := FileAccess.file_exists(cfg)
	var saved_cfg := FileAccess.get_file_as_string(cfg) if had_cfg else ""
	Settings.set_notice_seen()                       # so the start-up screen moves on by itself

	# --- the cartridge ----------------------------------------------------------------
	var app := await _launch()
	var bw: Node = app.bw
	check(app._carts.has("boxedword") and (app._wall_rows[2] as Array).back() == "boxedword",
		"BoxedWord's cartridge stands at the end of the third shelf")
	check(app._carts.boxedword.count.text == "Word game" and app._carts.boxedword.mine.text.strip_edges() == "",
		"its label says Word game (no streak yet)")
	_press(JOY_BUTTON_DPAD_DOWN)
	await _wait(0.3)
	_press(JOY_BUTTON_DPAD_DOWN)
	await _wait(0.3)
	for i in 4:
		if root.gui_get_focus_owner() == app._carts.boxedword.button:
			break
		_press(JOY_BUTTON_DPAD_RIGHT)
		await _wait(0.3)
	check(root.gui_get_focus_owner() == app._carts.boxedword.button, "the D-pad reaches it")
	_press(JOY_BUTTON_A)
	await _wait(0.5)
	check(app._screen == "bw_menu" and app._plate_label.text == "BOXEDWORD", "A opens BoxedWord's menu")
	await _shot("bw_menu")
	_press(JOY_BUTTON_B)
	await _wait(0.4)
	check(app._screen == "home" and root.gui_get_focus_owner() == app._carts.boxedword.button,
		"B goes back to the shelf, with its cartridge still chosen")
	_press(JOY_BUTTON_A)
	await _wait(0.4)

	# --- the daily word and the letter wheel -----------------------------------------
	_press(JOY_BUTTON_A)                             # Daily word
	await _wait(0.5)
	check(app._screen == "bw_game" and bw.mode == "daily", "Daily word opens the game")
	check(bw._title.text == "Daily word #8" and bw._date_label.text == "Tuesday 8 December",
		"it is daily word #8, on Tuesday 8 December (#1 is 1 December)")
	var key: Array = []
	for n in bw._key.get_children():
		if n is Label:
			key.append((n as Label).text)
	check(bw._key.is_visible_in_tree() and key == ["Right place", "Wrong place", "Not in the word"],
		"the key to the marks is under the date: Right place, Wrong place, Not in the word")
	check(_tag_texts(bw) == ["US"], "it is tagged US, the spelling it starts with")
	check(bw._wheel.is_visible_in_tree() and bw._wheel.letter() == "a" and root.gui_get_focus_owner() == null,
		"the label maker shows, with A at the pointer and nothing else taking the D-pad")
	for i in 4:
		_press(JOY_BUTTON_DPAD_RIGHT)
		await _wait(0.12)
	check(bw._wheel.letter() == "e", "Right turns the wheel a letter at a time (A to E)")
	_press(JOY_BUTTON_DPAD_DOWN)
	await _wait(0.2)
	check(bw._wheel.letter() == "j", "Down turns it five letters (E to J)")
	_press(JOY_BUTTON_DPAD_UP)
	await _wait(0.2)
	check(bw._wheel.letter() == "e", "Up turns it back five (J to E)")
	for i in 5:
		_press(JOY_BUTTON_DPAD_LEFT)
		await _wait(0.12)
	check(bw._wheel.letter() == "z", "it goes round: Left from A comes to Z")
	_press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.2)
	var start: int = bw._wheel.target
	_hold(JOY_BUTTON_DPAD_RIGHT, true)
	await _wait(0.9)
	_hold(JOY_BUTTON_DPAD_RIGHT, false)
	await _wait(0.2)
	var moved: int = bw._wheel.target - start
	check(moved >= 5 and moved <= 12, "holding Right keeps it turning (%d letters in 0.9 seconds)" % moved)
	await _spell(bw, "ear")
	check(bw.typing == "ear" and bw._board.typing == "ear", "A stamps the letter at the pointer onto the row")
	await _shot("bw_stamping")
	_press(JOY_BUTTON_B)
	await _wait(0.2)
	check(bw.typing == "ea", "B takes the last letter off")
	await _spell(bw, "rths")
	_press(JOY_BUTTON_START)
	await _wait(1.8)
	check(bw.state.daily.guesses == ["earths"] and bw.typing == "" and bw._board.rows.size() == 1,
		"Start enters the six-letter word, and its tiles turn over")
	check(bw._board.letters == 6 and answer.length() == 6, "the daily word has six letters, and so do the rows")
	check(FileAccess.get_file_as_string(save).contains("earths"), "the guess is saved straight away")
	var marks := BW.letter_marks(BW.rows_for(["earths"], answer))
	check(bw._wheel.marks == marks, "the wheel's letters are marked from the guess")
	await _shot("bw_after_guess")

	# --- words that don't count -------------------------------------------------------
	await _type("ab")
	_key(KEY_ENTER)
	await _wait(0.6)
	check(bw._msg.text == "Not enough letters: the word has six." and (bw.state.daily.guesses as Array).size() == 1,
		"a short word isn't counted, and says why")
	await _type("\b\babcdef")
	check(bw.typing == "abcdef", "a USB keyboard types too, and Backspace deletes")
	_key(KEY_ENTER)
	await _wait(0.6)
	check(bw._msg.text == "ABCDEF isn't in the word list." and (bw.state.daily.guesses as Array).size() == 1,
		"a made-up word isn't counted")
	await _shot("bw_not_a_word")
	await _type("\b\b\b\b\b\bfibres")
	_key(KEY_ENTER)
	await _wait(0.6)
	check(bw._msg.text.contains("UK spelling") and (bw.state.daily.guesses as Array).size() == 1,
		"a UK spelling isn't counted in a US game, and it says so")
	await _type("\b\b\b\b\b\b")

	# --- the spelling switch waits for the next word -----------------------------------
	_press(JOY_BUTTON_BACK)                          # Select: the menu, the game kept
	await _wait(0.4)
	check(app._screen == "bw_menu" and bw._menu_buttons.daily.text.contains("1 of 6 tries used"),
		"Select goes to the menu, and the game is kept")
	await _move(JOY_BUTTON_DPAD_DOWN, 4)
	_press(JOY_BUTTON_A)                             # Options (under the two retro buttons)
	await _wait(0.4)
	check(app._screen == "bw_options" and bw._opt_spelling.text.contains("US"), "Options shows the spelling: US")
	_press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.3)
	check(bw.state.spelling == "UK" and bw._opt_spelling.text.contains("UK"), "Right switches it to UK")
	_press(JOY_BUTTON_DPAD_DOWN)
	await _wait(0.2)
	_press(JOY_BUTTON_A)
	await _wait(0.3)
	check(bw.state.hard and bw._opt_hard.text.contains("On"), "A turns hard mode on")
	await _shot("bw_options")
	check(BW.load_state().spelling == "UK" and BW.load_state().hard, "both are saved")
	_press(JOY_BUTTON_B)
	await _wait(0.3)
	await _move(JOY_BUTTON_DPAD_UP, 4)
	_press(JOY_BUTTON_A)                             # back to the daily word
	await _wait(0.5)
	check(bw.state.daily.spelling == "US" and not bw.state.daily.hard and _tag_texts(bw) == ["US"],
		"a game already started keeps US spelling and no hard mode")
	await _type("fibres")
	_key(KEY_ENTER)
	await _wait(0.6)
	check((bw.state.daily.guesses as Array).size() == 1, "so FIBRES still doesn't count in it")
	await _type("\b\b\b\b\b\b" + answer)
	_key(KEY_ENTER)
	await _wait(2.2)
	check(BW.result(bw.state.daily.guesses, answer) == 1 and bw._msg.text == "Two tries. Brilliant!",
		"the right word wins, in two tries")
	var st: Dictionary = bw.state.stats
	check(st.daily_played == 1 and st.daily_won == 1 and st.streak == 1 and st.best == 1 and st.wins_in == [0, 1, 0, 0, 0, 0],
		"the stats count it: played 1, won 1, streak 1, a win in two tries")
	check(not bw._wheel.is_visible_in_tree() and bw._after.get_child_count() == 2 and root.gui_get_focus_owner() == bw._after.get_child(0),
		"the label maker goes, and Practice and Menu buttons come up")
	await _shot("bw_won")
	_press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.2)
	check(root.gui_get_focus_owner() == bw._after.get_child(1), "the D-pad moves between them")
	_press(JOY_BUTTON_DPAD_LEFT)
	await _wait(0.2)

	# --- practice: the new settings, and hard mode ---------------------------------------
	_press(JOY_BUTTON_A)                             # Practice
	await _wait(0.5)
	var p: Dictionary = bw.state.practice
	check(app._screen == "bw_game" and bw.mode == "practice" and p.spelling == "UK" and p.hard and _tag_texts(bw) == ["UK", "HARD MODE"],
		"a new practice word takes the new settings: UK and hard mode")
	check(BW.practice_words("UK").has(str(p.answer)), "its word is one practice can give in UK spelling")
	var pair := _hard_pair(str(p.answer))
	await _type(pair[0])
	_key(KEY_ENTER)
	await _wait(1.6)
	await _type(pair[1])
	_key(KEY_ENTER)
	await _wait(0.6)
	check(bw._msg.text.begins_with("Hard mode:") and (p.guesses as Array).size() == 1,
		"hard mode turns down a guess that leaves out a letter found (%s)" % bw._msg.text)
	_press(JOY_BUTTON_BACK)
	await _wait(0.4)
	check(bw._menu_buttons.practice.text.contains("carry on"), "the practice game is kept too")

	# --- the retro game ------------------------------------------------------------------
	var name := BW.retro_name(today)
	check(bw._menu_buttons.retro.text == "Retro game #8  ·  ready", "the menu has today's retro game: Retro game #8, ready")
	await _move(JOY_BUTTON_DPAD_DOWN, 2)
	_press(JOY_BUTTON_A)                             # Retro game
	await _wait(0.5)
	check(app._screen == "bw_game" and bw.mode == "retro" and bw._title.text == "Retro game #8" and bw._date_label.text == "Tuesday 8 December",
		"Retro game opens today's: Retro game #8")
	check(_tag_texts(bw) == ["%d LETTERS" % name.length(), "HARD MODE"] and bw._board.letters == name.length() and bw._wheel.letters == name.length(),
		"its tag says how many letters the name has (%d), and the rows have that many" % name.length())
	await _type("ab")
	_key(KEY_ENTER)
	await _wait(0.6)
	check(bw._msg.text == "Not enough letters: the name has %s." % NUMBER_WORDS[name.length()] and (bw.state.retro.guesses as Array).is_empty(),
		"a short guess isn't counted, and says how long the name is")
	var filler := ""
	for ch in "zqxjvkwy":
		if not name.contains(ch):
			filler = ch
			break
	await _type("\b\b" + filler.repeat(name.length()))
	_key(KEY_ENTER)
	await _wait(0.6 + 0.25 * name.length())
	check(bw.state.retro.guesses == [filler.repeat(name.length())] and bw._msg.text == "",
		"any letters count as a retro guess (%s isn't a word)" % filler.repeat(name.length()).to_upper())
	await _shot("bw_retro")
	await _type(name)
	_key(KEY_ENTER)
	await _wait(1.0 + 0.25 * name.length())
	check(BW.result(bw.state.retro.guesses, name) == 1 and bw._msg.text == "Two tries. Brilliant!", "the right name wins")
	st = bw.state.stats
	check(st.retro_played == 1 and st.retro_won == 1 and st.retro_streak == 1 and st.retro_wins_in == [0, 1, 0, 0, 0, 0]
		and st.daily_played == 1 and st.wins_in == [0, 1, 0, 0, 0, 0], "it counts in the retro stats, not the daily word's")
	var after_text: Array = []
	for b in bw._after.get_children():
		after_text.append((b as Button).text)
	check(after_text == ["Retro practice", "Menu"] and root.gui_get_focus_owner() == bw._after.get_child(0), "Retro practice and Menu buttons come up")
	await _shot("bw_retro_won")
	_press(JOY_BUTTON_A)                             # Retro practice
	await _wait(0.5)
	var rp: Dictionary = bw.state.retro_practice
	check(bw.mode == "retro_practice" and bw._title.text == "Retro practice" and bw._date_label.text == "As many games as you like"
		and BW.words("RETRO").has(str(rp.answer)) and bw._board.letters == str(rp.answer).length(), "retro practice gives a name from the list")
	_press(JOY_BUTTON_BACK)
	await _wait(0.4)
	check(bw._menu_buttons.retro.text == "Retro game #8  ·  solved in 2" and bw._menu_stats.get_child(1).text.begins_with("Retro game:  won 1 of 1  ·  streak 1"),
		"the menu shows the retro game solved, and its streak")

	# --- kept after a restart ----------------------------------------------------------
	await _close(app)
	app = await _launch()
	bw = app.bw
	check(bw.state.stats.daily_won == 1 and bw.state.spelling == "UK" and bw.state.hard and (bw.state.practice.guesses as Array).size() == 1
		and bw.state.stats.retro_won == 1 and BW.result(bw.state.retro.guesses, BW.retro_name(today)) == 1,
		"after a restart the stats (retro too), settings and practice game are all there")
	check(app._carts.boxedword.mine.text == "Streak 1", "the cartridge shows the streak")
	app.show_boxedword()
	await _wait(0.3)
	bw.open_daily()
	await _wait(0.4)
	check(BW.result(bw.state.daily.guesses, answer) == 1 and not bw._wheel.is_visible_in_tree(), "today's daily word shows as solved")
	bw.show_help()
	await _wait(0.3)
	await _shot("bw_help")
	await _close(app)

	# --- a damaged save -------------------------------------------------------------------
	FileAccess.open(save, FileAccess.WRITE).store_string("{ not json")
	app = await _launch()
	bw = app.bw
	check(bw.state.stats.daily_played == 0 and bw.state.spelling == "US", "a damaged save starts afresh")
	app.show_boxedword()
	await _wait(0.3)
	check(app._screen == "bw_menu", "and BoxedWord still opens")
	await _close(app)

	DirAccess.remove_absolute(save)
	if had:
		FileAccess.open(save, FileAccess.WRITE).store_string(saved)
	DirAccess.remove_absolute(cfg)
	if had_cfg:
		FileAccess.open(cfg, FileAccess.WRITE).store_string(saved_cfg)
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


## Two words for the hard mode check: the first shares a letter with the answer, and the
## second doesn't use that letter.
func _hard_pair(answer: String) -> Array:
	var first := ""
	for w in BW.words("DAILY"):
		if w != answer and w[0] == answer[0]:
			first = w
			break
	var second := ""
	for w in BW.words("DAILY"):
		if not w.contains(answer[0]) and w != answer:
			second = w
			break
	return [first, second]


const NUMBER_WORDS := {4: "four", 5: "five", 6: "six", 7: "seven", 8: "eight"}


## Press the D-pad this many times.
func _move(button: JoyButton, times: int) -> void:
	for i in times:
		_press(button)
		await _wait(0.2)


func _tag_texts(bw: Node) -> Array:
	var out := []
	for c in bw._tags.get_children():
		out.append((c.get_child(0) as Label).text)
	return out


## Spell a word on the wheel with the D-pad, stamping each letter with A.
func _spell(bw: Node, word: String) -> void:
	for ch in word:
		var steps := posmod(ch.unicode_at(0) - 97 - int(bw._wheel.target), 26)
		if steps > 13:
			steps -= 26
		while absi(steps) >= 5:
			_press(JOY_BUTTON_DPAD_DOWN if steps > 0 else JOY_BUTTON_DPAD_UP)
			steps -= 5 * signi(steps)
			await _wait(0.12)
		while steps != 0:
			_press(JOY_BUTTON_DPAD_RIGHT if steps > 0 else JOY_BUTTON_DPAD_LEFT)
			steps -= signi(steps)
			await _wait(0.1)
		_press(JOY_BUTTON_A)
		await _wait(0.2)


## Type on a USB keyboard ("\b" is Backspace).
func _type(text: String) -> void:
	for ch in text:
		_key(KEY_BACKSPACE if ch == "\b" else (KEY_A + ch.unicode_at(0) - 97) as Key)
		await _wait(0.08)


func _key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up := down.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event.call_deferred(up)


func _launch() -> Node:
	var app: Node = (load(MAIN) as PackedScene).instantiate()
	root.add_child(app)
	await _wait(0.6)
	_press(JOY_BUTTON_B)                             # any button skips the start-up screen
	await _wait(0.8)
	return app


func _close(app: Node) -> void:
	app.queue_free()
	await _wait(0.3)


func _press(button: JoyButton) -> void:
	_hold(button, true)
	var up := InputEventJoypadButton.new()
	up.button_index = button
	up.pressed = false
	Input.parse_input_event.call_deferred(up)


func _hold(button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	if shots == "":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
