extends RefCounted
## Homebrew Shelf v0.11.1 - BoxedWord, the word game built into Homebrew Shelf: its rules,
## its words and what it saves. (Its screens are in scripts/boxedword_ui.gd.)
##
## Guess the hidden six-letter word in six tries (five letters before 0.10.0). After
## each guess every letter is marked RIGHT (the right letter in the right place), PLACE
## (in the word, somewhere else) or NONE (not in the word, or not as many times as it
## was used).
## The daily word is the same for everyone on the same day, and comes from the date
## alone, so no internet is needed. Practice words are picked at random.
## Retro game (since 0.10.0): the hidden answer is the name of a classic game, one word
## of 4 to 8 letters, and any letters count as a guess. A daily one (with its own
## streak) and retro practice, as for the words.
## Library (since 0.11.0): the hidden name is one of the player's own games, 4 to 8
## letters (one word, or since 0.11.1 two short words joined up, or a long name's main
## title), as many as they like, with a clue after 4 guesses: which consoles it's
## on (scripts/boxedword_library.gd finds the names).
## Spelling is US (COLOR) or UK (COLOUR), US to start. It decides which spellings
## count as words and which practice words can come up; the daily word is always spelt
## the same both ways. A game keeps the spelling and hard mode it started with, so a
## change in Options waits for the next word.
## The words come from SCOWL (scripts/boxedword_words.gd, made by
## tools/make_boxedword_words.py; licence in licenses/SCOWL.txt).

const Words = preload("res://scripts/boxedword_words.gd")
const Settings = preload("res://scripts/settings.gd")

const LETTERS := 6                    # a word's letters (5 before 0.10.0)
const RETRO_SHORTEST := 4             # a retro game name's letters, at least ...
const RETRO_LONGEST := 8              # ... and at most (a Library name too)
const LIBRARY_CLUE := 4               # Library's clue shows after this many guesses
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

const MODES := ["daily", "practice", "retro", "retro_practice", "library"]

static var _lists := {}          # "DAILY" etc. -> PackedStringArray
static var _guesses := {}        # "US" / "UK" -> {word: true}
static var _blocked := {}        # fingerprint -> true


# --- the words --------------------------------------------------------------------------
## One of the lists in boxedword_words.gd as words: DAILY, PRACTICE_US, PRACTICE_UK,
## GUESS_BOTH, GUESS_US, GUESS_UK, RETRO (the retro game names) or BLOCKED (the
## fingerprints of rude or hurtful words).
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
			"RETRO": lines = Words.RETRO
			"BLOCKED": lines = Words.BLOCKED
		var out := PackedStringArray()
		for line in lines:
			var s := str(line)
			if name == "RETRO" or name == "BLOCKED":   # different lengths, spaced
				out.append_array(s.split(" ", false))
				continue
			for i in range(0, s.length(), LETTERS):
				out.append(s.substr(i, LETTERS))
		_lists[name] = out
	return _lists[name]


## {fingerprint: true} for the words that are never answers (Library leaves them out).
static func blocked() -> Dictionary:
	if _blocked.is_empty():
		for h in words("BLOCKED"):
			_blocked[h] = true
	return _blocked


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
	return _pick(practice_words(spelling), rng, avoid)


## A retro game name for retro practice, never the one just played.
static func random_retro(rng: RandomNumberGenerator, avoid: String = "") -> String:
	return _pick(words("RETRO"), rng, avoid)


static func _pick(pool: PackedStringArray, rng: RandomNumberGenerator, avoid: String) -> String:
	var w := pool[rng.randi_range(0, pool.size() - 1)]
	if w == avoid:
		w = pool[(pool.find(w) + 1) % pool.size()]
	return w


## Whether a retro (or Library) guess can be checked: as long as the name, plain letters
## a to z.
## (Any letters count: there is no list of names to guess from.)
static func retro_guess_ok(guess: String, name: String) -> bool:
	return guess.length() == name.length() and _letters_only(guess.to_lower())


static func _letters_only(s: String) -> bool:
	for ch in s:
		if ch < "a" or ch > "z":
			return false
	return s != ""


# --- marking ----------------------------------------------------------------------------
## How each letter of a guess is marked against the answer (RIGHT, PLACE or NONE).
## A letter used more times than the answer has it is only marked as many times as the
## answer has it, right places first: SPEED against ABIDE marks one E, not two.
## Any length (six-letter words, retro names of 4 to 8): as many marks as the guess has
## letters, and letters past the end of the answer are NONE.
static func mark(guess: String, answer: String) -> Array:
	var g := guess.to_lower()
	var a := answer.to_lower()
	var out := []
	var left := {}                       # the answer's letters not yet matched
	for i in g.length():
		if i < a.length() and g[i] == a[i]:
			out.append(RIGHT)
		else:
			out.append(NONE)
	for i in a.length():
		if i >= g.length() or g[i] != a[i]:
			left[a[i]] = int(left.get(a[i], 0)) + 1
	for i in g.length():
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
		for i in word.length():
			if int(r.marks[i]) == RIGHT and (i >= g.length() or g[i] != word[i]):
				return "Hard mode: letter %d must be %s." % [i + 1, word[i].to_upper()]
		var need := {}
		for i in word.length():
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
		for i in word.length():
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


## "Retro game #8", or just "Retro game" before the first day. Numbered from the same
## day as the daily words.
static func retro_title(number: int) -> String:
	return "Retro game #%d" % number if number >= 1 else "Retro game"


## The daily retro game name on this date. After the last one, the list starts again.
static func retro_name(date: Dictionary) -> String:
	return retro_name_for(daily_number(date))


static func retro_name_for(number: int) -> String:
	var r := words("RETRO")
	return r[posmod(number - 1, r.size())]


## "Tuesday 8 December"
static func date_text(date: Dictionary) -> String:
	var w := Time.get_datetime_dict_from_unix_time(_day(date) * 86400 + 43200)
	return "%s %d %s" % [WEEKDAYS[int(w.weekday)], int(date.day), MONTHS[int(date.month) - 1]]


# --- what is saved ----------------------------------------------------------------------
## Everything BoxedWord keeps: the settings, the daily and practice games (words and
## retro), the Library game (its name and the consoles it's on), and the stats. last_daily: the daily number last counted in the stats, so a
## daily game is never counted twice (and a 0.9 player's five-letter game that day
## isn't counted again when today's six-letter word is played).
static func blank() -> Dictionary:
	return {
		"spelling": "US",
		"hard": false,
		"daily": {"number": 0, "guesses": [], "spelling": "US", "hard": false},
		"practice": {"answer": "", "guesses": [], "spelling": "US", "hard": false},
		"retro": {"number": 0, "guesses": [], "hard": false},
		"retro_practice": {"answer": "", "guesses": [], "hard": false},
		"library": {"answer": "", "systems": [], "guesses": [], "hard": false},
		"stats": {"daily_played": 0, "daily_won": 0, "streak": 0, "best": 0, "last_win": -1000000,
			"last_daily": -1000000, "practice_played": 0, "practice_won": 0, "wins_in": [0, 0, 0, 0, 0, 0],
			"retro_played": 0, "retro_won": 0, "retro_streak": 0, "retro_best": 0, "retro_last_win": -1000000,
			"retro_last_daily": -1000000, "retro_practice_played": 0, "retro_practice_won": 0,
			"retro_wins_in": [0, 0, 0, 0, 0, 0], "library_played": 0, "library_won": 0,
			"library_wins_in": [0, 0, 0, 0, 0, 0]},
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
	d.daily.number = int(d.daily.number)
	d.retro.number = int(d.retro.number)
	for k in d.stats:
		if not k.ends_with("wins_in"):
			d.stats[k] = int(d.stats[k])
	# A daily game from before 0.10.0 (five-letter words): if it finished (won that day, or
	# all six tries used), it was counted, so today's six-letter word isn't counted again.
	# Half played, it wasn't, so today's new word still counts. A streak is kept either way.
	var old_game := false
	for w in d.daily.guesses:
		old_game = old_game or str(w).length() != LETTERS
	var n_old := int(d.daily.number)
	if old_game and ((d.daily.guesses as Array).size() >= TRIES or int(d.stats.last_win) == n_old):
		d.stats.last_daily = maxi(int(d.stats.last_daily), n_old)
	if str(d.practice.answer).length() != LETTERS:     # a five-letter practice word: a new one
		d.practice.answer = ""
		d.practice.guesses = []
	var name := str(d.retro_practice.answer).to_lower()
	if not words("RETRO").has(name):
		d.retro_practice.answer = ""
		d.retro_practice.guesses = []
	for g in [d.daily, d.practice]:
		g.spelling = spelling_of(str(g.spelling))
		g.guesses = _clean(g.guesses, LETTERS)
	d.retro.guesses = _clean(d.retro.guesses, retro_name_for(int(d.retro.number)).length())
	d.retro_practice.guesses = _clean(d.retro_practice.guesses, name.length())
	var lib := str(d.library.answer).to_lower()
	if lib.length() < RETRO_SHORTEST or lib.length() > RETRO_LONGEST or not _letters_only(lib):
		lib = ""
	d.library.answer = lib
	d.library.guesses = _clean(d.library.guesses, lib.length()) if lib != "" else []
	var systems := []
	for s in d.library.systems:                          # console folders: text only
		if s is String:
			systems.append(s)
	d.library.systems = systems
	for k in ["wins_in", "retro_wins_in", "library_wins_in"]:
		var wins := []
		for i in TRIES:
			wins.append(int(d.stats[k][i]) if i < (d.stats[k] as Array).size() else 0)
		d.stats[k] = wins
	return d


## The guesses that fit: plain letters, this long, at most six.
static func _clean(guesses: Array, length: int) -> Array:
	var out := []
	for w in guesses:
		var s := str(w).to_lower()
		if s.length() == length and _letters_only(s):
			out.append(s)
	return out.slice(0, TRIES)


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


## Today's daily retro game: the saved one if it is today's, or a fresh one.
static func retro_game(state: Dictionary, date: Dictionary) -> Dictionary:
	var n := daily_number(date)
	if int(state.retro.number) != n:
		state.retro = {"number": n, "guesses": [], "hard": state.hard}
	return state.retro


## A game takes the current settings until its first guess, and keeps them after that.
## (Retro games have no spelling: names are the same either way.)
static func take_settings(state: Dictionary, game: Dictionary) -> void:
	if (game.guesses as Array).is_empty():
		if game.has("spelling"):
			game.spelling = state.spelling
		game.hard = state.hard


## Count a finished game in the stats: mode is "daily", "practice", "retro",
## "retro_practice" or "library". Wins in a row on the daily word (or the daily retro
## game) make its streak. A daily number is only ever counted once.
static func record(state: Dictionary, mode: String, won: bool, tries: int, number: int) -> void:
	var s: Dictionary = state.stats
	var p := "retro_" if mode.begins_with("retro") else ("library_" if mode == "library" else "")
	if mode == "daily" or mode == "retro":
		var played := "daily_played" if p == "" else "retro_played"
		var wins := "daily_won" if p == "" else "retro_won"
		if number == int(s[p + "last_daily"]):
			return
		s[p + "last_daily"] = number
		s[played] = int(s[played]) + 1
		if won:
			s[wins] = int(s[wins]) + 1
			s[p + "streak"] = (int(s[p + "streak"]) + 1) if int(s[p + "last_win"]) == number - 1 else 1
			s[p + "last_win"] = number
			s[p + "best"] = maxi(int(s[p + "best"]), int(s[p + "streak"]))
		else:
			s[p + "streak"] = 0
	elif mode == "library":
		s.library_played = int(s.library_played) + 1
		if won:
			s.library_won = int(s.library_won) + 1
	else:
		s[p + "practice_played"] = int(s[p + "practice_played"]) + 1
		if won:
			s[p + "practice_won"] = int(s[p + "practice_won"]) + 1
	if won and tries >= 1 and tries <= TRIES:
		s[p + "wins_in"][tries - 1] = int(s[p + "wins_in"][tries - 1]) + 1


## The streak as it stands today: it is lost once a day goes by without a daily win.
## retro: the daily retro game's streak instead of the daily word's.
static func streak_now(state: Dictionary, number: int, retro: bool = false) -> int:
	var p := "retro_" if retro else ""
	return int(state.stats[p + "streak"]) if int(state.stats[p + "last_win"]) >= number - 1 else 0
