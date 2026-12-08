extends RefCounted
## Homebrew Shelf v0.9.2 - BoxedWord, the word game built into Homebrew Shelf: its rules,
## its words and what it saves. (Its screens are in scripts/boxedword_ui.gd.)
##
## Guess the hidden five-letter word in six tries. After each guess every letter is
## marked RIGHT (the right letter in the right place), PLACE (in the word, somewhere
## else) or NONE (not in the word, or not as many times as it was used).
## The daily word is the same for everyone on the same day, and comes from the date
## alone, so no internet is needed. Practice words are picked at random.
## Spelling is US (COLOR) or UK (COLOUR), US to start. It decides which spellings
## count as words and which practice words can come up; the daily word is always spelt
## the same both ways. A game keeps the spelling and hard mode it started with, so a
## change in Options waits for the next word.
## The words come from SCOWL (scripts/boxedword_words.gd, made by
## tools/make_boxedword_words.py; licence in licenses/SCOWL.txt).

const Words = preload("res://scripts/boxedword_words.gd")
const Settings = preload("res://scripts/settings.gd")

const LETTERS := 5
const TRIES := 6
const NONE := 0
const PLACE := 1
const RIGHT := 2
## Daily word #1 (since 0.9.2; it was 8 December, so a Batocera whose date was still
## 7 December showed "#0"). A date before it has no number (a clock set wrong).
const FIRST_DAY := {"year": 2026, "month": 12, "day": 1}
const SAVE_FILE := "boxedword.json"
const MONTHS := ["January", "February", "March", "April", "May", "June", "July",
	"August", "September", "October", "November", "December"]
const WEEKDAYS := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

static var _lists := {}          # "DAILY" etc. -> PackedStringArray
static var _guesses := {}        # "US" / "UK" -> {word: true}


# --- the words --------------------------------------------------------------------------
## One of the lists in boxedword_words.gd as words: DAILY, PRACTICE_US, PRACTICE_UK,
## GUESS_BOTH, GUESS_US or GUESS_UK.
static func words(name: String) -> PackedStringArray:
	if not _lists.has(name):
		var lines: Array = []
		match name:
			"DAILY": lines = Words.DAILY
			"PRACTICE_US": lines = Words.PRACTICE_US
			"PRACTICE_UK": lines = Words.PRACTICE_UK
			"GUESS_BOTH": lines = Words.GUESS_BOTH
			"GUESS_US": lines = Words.GUESS_US
			"GUESS_UK": lines = Words.GUESS_UK
		var out := PackedStringArray()
		for line in lines:
			var s := str(line)
			for i in range(0, s.length(), LETTERS):
				out.append(s.substr(i, LETTERS))
		_lists[name] = out
	return _lists[name]


## "US" or "UK" (anything else counts as US).
static func spelling_of(s: String) -> String:
	return "UK" if s == "UK" else "US"


## Whether a word counts as a guess in this spelling.
static func is_word(word: String, spelling: String) -> bool:
	var sp := spelling_of(spelling)
	if not _guesses.has(sp):
		var d := {}
		for w in words("GUESS_BOTH"):
			d[w] = true
		for w in words("GUESS_" + sp):
			d[w] = true
		_guesses[sp] = d
	return (_guesses[sp] as Dictionary).has(word.to_lower())


## The words practice can pick from in this spelling.
static func practice_words(spelling: String) -> PackedStringArray:
	var out := words("DAILY").duplicate()
	out.append_array(words("PRACTICE_" + spelling_of(spelling)))
	return out


static func random_practice_word(spelling: String, rng: RandomNumberGenerator, avoid: String = "") -> String:
	var pool := practice_words(spelling)
	var w := pool[rng.randi_range(0, pool.size() - 1)]
	if w == avoid:
		w = pool[(pool.find(w) + 1) % pool.size()]
	return w


# --- marking ----------------------------------------------------------------------------
## How each letter of a guess is marked against the answer (RIGHT, PLACE or NONE).
## A letter used more times than the answer has it is only marked as many times as the
## answer has it, right places first: SPEED against ABIDE marks one E, not two.
static func mark(guess: String, answer: String) -> Array:
	var g := guess.to_lower()
	var a := answer.to_lower()
	var out := []
	var left := {}                       # the answer's letters not yet matched
	for i in LETTERS:
		if g[i] == a[i]:
			out.append(RIGHT)
		else:
			out.append(NONE)
			left[a[i]] = int(left.get(a[i], 0)) + 1
	for i in LETTERS:
		if out[i] == NONE and int(left.get(g[i], 0)) > 0:
			out[i] = PLACE
			left[g[i]] = int(left[g[i]]) - 1
	return out


## In hard mode, every letter found so far must be used: a RIGHT letter in the same
## place, and a PLACE letter somewhere. Returns what's missing, or "" if the guess is
## fine. rows: [{word, marks}] of the guesses so far.
static func hard_problem(guess: String, rows: Array) -> String:
	var g := guess.to_lower()
	for r in rows:
		var word: String = str(r.word).to_lower()
		for i in LETTERS:
			if int(r.marks[i]) == RIGHT and g[i] != word[i]:
				return "Hard mode: letter %d must be %s." % [i + 1, word[i].to_upper()]
		var need := {}
		for i in LETTERS:
			if int(r.marks[i]) != NONE:
				need[word[i]] = int(need.get(word[i], 0)) + 1
		for ch in need:
			if g.count(ch) < int(need[ch]):
				if int(need[ch]) == 1:
					return "Hard mode: use the %s you found." % ch.to_upper()
				return "Hard mode: use %s %s." % [ch.to_upper(), "twice" if int(need[ch]) == 2 else "%d times" % need[ch]]
	return ""


## The best mark each letter has had so far, for the keyboard: {letter: mark}.
static func letter_marks(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		var word: String = str(r.word).to_lower()
		for i in LETTERS:
			out[word[i]] = maxi(int(out.get(word[i], -1)), int(r.marks[i]))
	return out


## [{word, marks}] for a game's guesses.
static func rows_for(guesses: Array, answer: String) -> Array:
	var out := []
	for g in guesses:
		out.append({"word": str(g), "marks": mark(str(g), answer)})
	return out


## 1 if the game is won, -1 if it is lost, 0 while it is still being played.
static func result(guesses: Array, answer: String) -> int:
	if not guesses.is_empty() and str(guesses[-1]).to_lower() == answer.to_lower():
		return 1
	return -1 if guesses.size() >= TRIES else 0


# --- the daily word ---------------------------------------------------------------------
## Today's date, as {year, month, day} (--today=YYYY-MM-DD sets it, for tests).
static func today() -> Dictionary:
	var t := Settings.arg("today")
	if t.count("-") == 2:
		var p := t.split("-")
		return {"year": int(p[0]), "month": int(p[1]), "day": int(p[2])}
	var d := Time.get_date_dict_from_system()
	return {"year": int(d.year), "month": int(d.month), "day": int(d.day)}


static func _day(date: Dictionary) -> int:
	var t := Time.get_unix_time_from_datetime_dict({"year": int(date.year), "month": int(date.month),
		"day": int(date.day), "hour": 12, "minute": 0, "second": 0})
	return int(floor(t / 86400.0))


## The daily word's number on this date: 1 on BoxedWord's first day.
static func daily_number(date: Dictionary) -> int:
	return _day(date) - _day(FIRST_DAY) + 1


## "Daily word #8", or just "Daily word" before the first day (no #0 or less).
static func daily_title(number: int) -> String:
	return "Daily word #%d" % number if number >= 1 else "Daily word"


## The daily word on this date. After the last one, the list starts again.
static func daily_word(date: Dictionary) -> String:
	var d := words("DAILY")
	return d[posmod(daily_number(date) - 1, d.size())]


## "Tuesday 8 December"
static func date_text(date: Dictionary) -> String:
	var w := Time.get_datetime_dict_from_unix_time(_day(date) * 86400 + 43200)
	return "%s %d %s" % [WEEKDAYS[int(w.weekday)], int(date.day), MONTHS[int(date.month) - 1]]


# --- what is saved ----------------------------------------------------------------------
## Everything BoxedWord keeps: the settings, the daily and practice games, and the stats.
static func blank() -> Dictionary:
	return {
		"spelling": "US",
		"hard": false,
		"daily": {"number": 0, "guesses": [], "spelling": "US", "hard": false},
		"practice": {"answer": "", "guesses": [], "spelling": "US", "hard": false},
		"stats": {"daily_played": 0, "daily_won": 0, "streak": 0, "best": 0, "last_win": -1000000,
			"practice_played": 0, "practice_won": 0, "wins_in": [0, 0, 0, 0, 0, 0]},
	}


static func save_path() -> String:
	return Settings.data_dir().path_join(SAVE_FILE)


## The saved state, or a fresh one. A damaged file or a missing part is filled in from
## a fresh state, so a bad save can never stop the game.
static func load_state() -> Dictionary:
	var d := blank()
	if FileAccess.file_exists(save_path()):
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(save_path())) == OK and j.data is Dictionary:
			_fill(d, j.data)
	d.spelling = spelling_of(str(d.spelling))
	for g in [d.daily, d.practice]:
		g.spelling = spelling_of(str(g.spelling))
		var clean := []
		for w in g.guesses:
			if str(w).length() == LETTERS:
				clean.append(str(w).to_lower())
		g.guesses = clean.slice(0, TRIES)
	d.daily.number = int(d.daily.number)
	for k in d.stats:
		if k != "wins_in":
			d.stats[k] = int(d.stats[k])
	var wins := []
	for i in TRIES:
		wins.append(int(d.stats.wins_in[i]) if i < (d.stats.wins_in as Array).size() else 0)
	d.stats.wins_in = wins
	return d


static func _fill(into: Dictionary, from: Dictionary) -> void:
	for k in into:
		if not from.has(k):
			continue
		var v = from[k]
		if into[k] is Dictionary and v is Dictionary:
			_fill(into[k], v)
		elif typeof(into[k]) == typeof(v) or (into[k] is int and v is float) or (into[k] is float and v is int):
			into[k] = v


static func save_state(state: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(Settings.data_dir())
	var f := FileAccess.open(save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state, "\t"))
		f.close()


## Today's daily game: the saved one if it is today's, or a fresh one.
static func daily_game(state: Dictionary, date: Dictionary) -> Dictionary:
	var n := daily_number(date)
	if int(state.daily.number) != n:
		state.daily = {"number": n, "guesses": [], "spelling": state.spelling, "hard": state.hard}
	return state.daily


## A game takes the current settings until its first guess, and keeps them after that.
static func take_settings(state: Dictionary, game: Dictionary) -> void:
	if (game.guesses as Array).is_empty():
		game.spelling = state.spelling
		game.hard = state.hard


## Count a finished game in the stats. Wins in a row on the daily word make the streak.
static func record(state: Dictionary, daily: bool, won: bool, tries: int, number: int) -> void:
	var s: Dictionary = state.stats
	if daily:
		s.daily_played = int(s.daily_played) + 1
		if won:
			s.daily_won = int(s.daily_won) + 1
			s.streak = (int(s.streak) + 1) if int(s.last_win) == number - 1 else 1
			s.last_win = number
			s.best = maxi(int(s.best), int(s.streak))
		else:
			s.streak = 0
	else:
		s.practice_played = int(s.practice_played) + 1
		if won:
			s.practice_won = int(s.practice_won) + 1
	if won and tries >= 1 and tries <= TRIES:
		s.wins_in[tries - 1] = int(s.wins_in[tries - 1]) + 1


## The streak as it stands today: it is lost once a day goes by without a daily win.
static func streak_now(state: Dictionary, number: int) -> int:
	return int(state.stats.streak) if int(state.stats.last_win) >= number - 1 else 0
