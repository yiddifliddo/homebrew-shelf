extends SceneTree
## Homebrew Shelf v0.11.1 - end-to-end check of BoxedWord in the real app, with controller
## and keyboard presses: its cartridge on the shelf, the label maker's letter wheel
## (turning, holding, wrapping round, stamping, deleting), entering six-letter words, words
## that don't count, the spelling switch waiting for the next word, hard mode, winning, the
## stats, the retro game (any letters, its own stats, retro practice), Library (names
## from a pretend ROMs folder it copies into --roms, the clue after 4 guesses, looking
## again from Options, going back to the menu while it looks), and everything kept after
## a restart (and a damaged save not stopping it).
## No network needed. --today fixes the date, so the daily word is known.
## Run:  godot --path game --script res://tests/boxedword_check.gd -- --today=2026-12-08
##          --roms=<an empty folder> --es=http://127.0.0.1:9 [--shots=<dir>]

const Settings = preload("res://scripts/settings.gd")
const BW = preload("res://scripts/boxedword.gd")
const BWLib = preload("res://scripts/boxedword_library.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")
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
	var lib_cache := BWLib.cache_path()
	var had_lib := FileAccess.file_exists(lib_cache)
	var saved_lib := FileAccess.get_file_as_string(lib_cache) if had_lib else ""
	DirAccess.remove_absolute(lib_cache)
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
	await _move(JOY_BUTTON_DPAD_DOWN, 5)
	_press(JOY_BUTTON_A)                             # Options (under the retro buttons and Library)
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
	await _move(JOY_BUTTON_DPAD_UP, 5)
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

	# --- Library: names from your own games ----------------------------------------------
	var roms := Settings.roms_root()
	check(bw._menu_buttons.library.text == "Library  ·  your own games" and not FileAccess.file_exists(lib_cache),
		"the menu has Library, and it hasn't looked through the games yet")
	await _move(JOY_BUTTON_DPAD_DOWN, 2)
	check(root.gui_get_focus_owner() == bw._menu_buttons.library, "Library is under Retro practice")
	_press(JOY_BUTTON_A)                             # Library, with an empty ROMs folder
	await _wait_scan(bw)
	check(app._screen == "bw_library" and bw._lib_status.text == "No games found in %s." % roms
		and _button_texts(bw._lib_buttons) == ["Look again", "Menu"] and root.gui_get_focus_owner() == bw._lib_buttons.get_child(0),
		"with no games, Library says so, with Look again and Menu")
	await _shot("bw_library_none")
	_copy_dir(ProjectSettings.globalize_path("res://tests/fixtures/library/roms"), roms)
	_press(JOY_BUTTON_A)                             # Look again
	await _wait_scan(bw)
	var today_text := BW.date_text(Time.get_date_dict_from_system())
	check(bw._lib_status.text == "Found 14 names in your 26 games." and bw._lib_count.text == "Looked on %s." % today_text
		and _button_texts(bw._lib_buttons) == ["Play", "Menu"] and root.gui_get_focus_owner() == bw._lib_buttons.get_child(0),
		"after games are added, Look again finds 14 names in 26 games, with Play and Menu")
	check(FileAccess.file_exists(lib_cache) and (BWLib.load_cache().names as Dictionary).size() == 14, "what it found is kept")
	await _shot("bw_library_found")
	_press(JOY_BUTTON_A)                             # Play
	await _wait(0.5)
	var lg: Dictionary = bw.state.library
	var lname := str(lg.answer)
	var n := lname.length()
	check(app._screen == "bw_game" and bw.mode == "library" and bw._title.text == "Library" and LIBRARY_NAMES.has(lname)
		and lg.systems == bw._library.names[lname] and bw._board.letters == n,
		"Play gives one of the names (%s letters), and remembers which consoles it's on" % n)
	check(_tag_texts(bw) == ["%d LETTERS" % n, "HARD MODE"] and bw._date_label.text == "From your own games  ·  a clue after 4 guesses",
		"its tags say how long the name is; the line under the title says a clue comes after 4 guesses")
	var lfill := ""
	for ch in "zqxjvkwy":
		if not lname.contains(ch):
			lfill = ch
			break
	for i in 3:
		await _type(lfill.repeat(n))
		_key(KEY_ENTER)
		await _wait(0.6 + 0.25 * n)
	check((lg.guesses as Array).size() == 3 and bw._date_label.text.begins_with("From your own games"), "any letters count; no clue after 3 guesses")
	await _type(lfill.repeat(n))
	_key(KEY_ENTER)
	await _wait(0.6 + 0.25 * n)
	var clue := BWLib.clue(lg.systems)
	check((lg.guesses as Array).size() == 4 and bw._date_label.text == "Clue: " + clue.left(1).to_lower() + clue.substr(1)
		and bw._date_label.get_theme_color("font_color") == UiTheme.MUSTARD, "after 4 guesses the clue shows: %s" % bw._date_label.text)
	await _shot("bw_library_clue")
	await _type(lname)
	_key(KEY_ENTER)
	await _wait(1.0 + 0.25 * n)
	st = bw.state.stats
	check(BW.result(lg.guesses, lname) == 1 and bw._msg.text == "Five tries. Got it!" and bw._date_label.text == clue,
		"the right name wins in five tries, and the line says which consoles it's on")
	check(st.library_played == 1 and st.library_won == 1 and st.library_wins_in == [0, 0, 0, 0, 1, 0] and st.retro_played == 1
		and st.retro_wins_in == [0, 1, 0, 0, 0, 0] and st.daily_played == 1, "it counts in Library's own stats")
	check((bw._stats.get_child(0) as Label).text == "Library:  played 1  ·  won 1" and (bw._stats.get_child(1) as Label).text == "14 names from your 26 games"
		and _button_texts(bw._after) == ["Next game", "Menu"], "the stats show it, with how many names it has, and Next game and Menu")
	await _shot("bw_library_won")
	_press(JOY_BUTTON_A)                             # Next game
	await _wait(0.5)
	check(str(lg.answer) != lname and LIBRARY_NAMES.has(str(lg.answer)) and (lg.guesses as Array).is_empty()
		and bw._date_label.text.begins_with("From your own games"), "Next game gives another name")
	_press(JOY_BUTTON_BACK)
	await _wait(0.4)
	check(bw._menu_buttons.library.text == "Library  ·  a new game" and (bw._menu_stats.get_child(3) as Label).text.begins_with("Library: won 1 of 1"),
		"the menu shows Library's stats")
	# Options: look again after adding (or taking away) games
	await _move(JOY_BUTTON_DPAD_DOWN, 1)
	_press(JOY_BUTTON_A)                             # Options
	await _wait(0.4)
	await _move(JOY_BUTTON_DPAD_DOWN, 2)
	check(root.gui_get_focus_owner() == bw._opt_library and bw._opt_library_note.text == "Last looked on %s: 14 names from 26 games. Look again after adding games." % today_text,
		"Options has Look through my games again, and says what the last look found")
	DirAccess.remove_absolute(roms.path_join("ports/Rogue.sh"))
	_make_many(roms, 24, 2500)                       # enough games that looking takes a moment
	_press(JOY_BUTTON_A)
	await _wait(0.05)
	check(app._screen == "bw_library" and bw._scanning and bw._lib_status.text == "Looking through your games ..."
		and bw._lib_buttons.get_child_count() == 0, "looking again shows how far it's got (%s)" % bw._lib_count.text)
	await _shot("bw_library_looking")
	_press(JOY_BUTTON_B)
	await _wait(0.2)
	check(app._screen == "bw_menu" and (not bw._scanning or bw._menu_buttons.library.text == "Library  ·  looking through your games"),
		"B goes back to the menu while it carries on looking")
	await _wait_scan(bw)
	await _wait(0.3)
	check(bw._menu_buttons.library.text == "Library  ·  a new game" and not bw._library.names.has("rogue") and int(bw._library.games) == 25 + 24 * 2500
		and bw._library.names.has("ninja"), "when it's done, the menu has the new names (a game taken away is gone)")

	# --- kept after a restart ----------------------------------------------------------
	await _close(app)
	app = await _launch()
	bw = app.bw
	check(bw.state.stats.daily_won == 1 and bw.state.spelling == "UK" and bw.state.hard and (bw.state.practice.guesses as Array).size() == 1
		and bw.state.stats.retro_won == 1 and BW.result(bw.state.retro.guesses, BW.retro_name(today)) == 1,
		"after a restart the stats (retro too), settings and practice game are all there")
	check(app._carts.boxedword.mine.text == "Streak 1", "the cartridge shows the streak")
	check(bw.state.stats.library_won == 1 and bw._library_note() == "a new game" and bw._library.names.has("ninja") and not bw._scanning,
		"Library's stats and the names it found are kept too, so it doesn't look again")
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
	DirAccess.remove_absolute(lib_cache)
	if had_lib:
		FileAccess.open(lib_cache, FileAccess.WRITE).store_string(saved_lib)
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
## The names in the pretend ROMs folder (tests/fixtures/library/roms).
const LIBRARY_NAMES := ["contra", "digdug", "doom", "galaga", "kwirk", "megaman", "metroid", "pacman", "pokemon", "qbert",
	"rogue", "tetris", "tomba", "wordtris"]


## Press the D-pad this many times.
## Wait until Library has finished looking through the games (at most 60 seconds).
func _wait_scan(bw: Node) -> void:
	for i in 600:
		await _wait(0.1)
		if not bw._scanning:
			break
	await _wait(0.2)


func _button_texts(box: Node) -> Array:
	var out := []
	for b in box.get_children():
		out.append((b as Button).text)
	return out


## Copy a folder's files and folders into another (the pretend ROMs folder into --roms).
func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	var d := DirAccess.open(from)
	d.include_hidden = true
	for sub in d.get_directories():
		_copy_dir(from.path_join(sub), to.path_join(sub))


## Pretend console folders full of games ("Ninja 12"; only one, NINJA, is one word).
func _make_many(roms: String, folders: int, games: int) -> void:
	for i in folders:
		var dir := roms.path_join("pretend%02d" % i)
		DirAccess.make_dir_recursive_absolute(dir)
		var xml := PackedStringArray(["<?xml version=\"1.0\"?>", "<gameList>"])
		for g in games:
			var title := "Ninja" if i == 0 and g == 0 else "Ninja %d" % (i * games + g)
			xml.append("\t<game><path>./game%d.zip</path><name>%s</name><desc>A pretend game, for the test.</desc></game>" % [g, title])
		xml.append("</gameList>")
		FileAccess.open(dir.path_join("gamelist.xml"), FileAccess.WRITE).store_string("\n".join(xml))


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
