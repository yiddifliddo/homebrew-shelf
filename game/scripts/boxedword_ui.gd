extends Node
## Homebrew Shelf v0.11.1 - BoxedWord's screens, inside Homebrew Shelf (scripts/main.gd
## makes this and it adds its screens to the app). The rules and the saving are in
## scripts/boxedword.gd, the sounds in scripts/boxedword_sound.gd.
##   bw_menu     Daily word, Practice, Retro game, Retro practice, Library, Options,
##               How to play, and the stats
##   bw_game     the wooden box of letter tiles and the label maker; the stats when it's
##               over. Words are six letters; a retro game's name (or a Library one) is
##               4 to 8, and the tiles get smaller to fit a long one.
##   bw_library  Library (since 0.11.0): looking through the player's own games for names
##               (the first time, or again from Options), how far it's got, and what it
##               found. It carries on if B goes back to the menu.
##   bw_options  spelling (US or UK), hard mode, and looking through the games again
##   bw_help     how to play
## Marks have a shape as well as a colour, so they can be told apart without colour:
## right place = a solid green tile, somewhere else = a light tile with a thick orange
## ring round the letter, not in the word = a dark tile. On the letter wheel: a solid
## green square, a thick orange ring, a faded letter. The game screen has a key to them.
## Each letter that turns green plays a little celebration, a note higher each time.
## (Before 0.9.2, right place was a solid orange tile and somewhere else a mustard tile
## with a thin ring: too alike on a TV.)
## Letters are chosen like on an 80s embossing label maker: turn the wheel until the letter
## is under the pointer, then stamp it, and it comes out on the row as raised white letters
## on label tape. Controller: D-pad Left and Right turn the wheel one letter (hold to keep
## turning), Up and Down five; A stamps, B deletes, Start enters the word and Select goes
## back to the menu (the game is kept). A USB keyboard works too: letters, the arrow keys
## and Space, Backspace, Enter and Esc.

const BW = preload("res://scripts/boxedword.gd")
const BWLib = preload("res://scripts/boxedword_library.gd")
const Settings = preload("res://scripts/settings.gd")
const BWSound = preload("res://scripts/boxedword_sound.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")

const TILE := 90.0                    # six to a row (a little smaller than 0.9's five)
const RIGHT_H := 720.0                # the column beside the box: room for the stats at the end
const TILE_GAP := 12.0
const BOX_PAD := 30.0
const TURNS := {"ui_left": -1, "ui_right": 1, "ui_up": -5, "ui_down": 5}     # letters the wheel turns
const WHEEL_SCALE := 1.1
const HOLD_DELAY := 0.35              # holding the D-pad: the wheel keeps turning after this
const HOLD_REPEAT := 0.08             # ... one letter every this many seconds
const GAME_HINTS := [["D-pad", "Turn the wheel"], ["A", "Stamp"], ["B", "Delete"], ["Start", "Enter"], ["Select", "Menu"]]
const OVER_HINTS := [["D-pad", "Choose"], ["A", "OK"], ["B", "Menu"]]
const KEY := [[BW.RIGHT, "Right place"], [BW.PLACE, "Wrong place"], [BW.NONE, "Not in the word"]]
const NUMBER_WORDS := {4: "four", 5: "five", 6: "six", 7: "seven", 8: "eight"}
const WIN_WORDS := ["First try! Unbelievable.", "Two tries. Brilliant!", "Three tries. Very good!",
	"Four tries. Nicely done.", "Five tries. Got it!", "Six tries. Just in time!"]

var main: Node
var state: Dictionary
var mode := "daily"                   # the game on screen: "daily", "practice", "retro", "retro_practice" or "library"
var typing := ""                      # the word being typed
var rng := RandomNumberGenerator.new()
var _date: Dictionary
var _sounds := {}
var _sfx: AudioStreamPlayer
var _tick: AudioStreamPlayer          # the wheel's clicks, so they don't cut the other sounds off
var _cheers: Array = []               # one player for each celebration note, so they can ring together
var _busy := false                    # while the tiles turn over

var _menu_buttons := {}
const MENU := ["daily", "practice", "retro", "retro_practice", "library", "options", "help"]
var _menu_focus := "daily"
var _menu_stats: VBoxContainer

var _board: Tiles
var _title: Label
var _date_label: Label
var _key: HBoxContainer               # the key: what green, the ring and dark mean
var _tags: HBoxContainer
var _msg: Label
var _stats: VBoxContainer
var _after: HBoxContainer             # Next word / Practice / Menu, when the game is over
var _wheel: LabelMaker
var _hold := ""                       # the D-pad direction held down ("ui_left" ...)
var _hold_t := 0.0
var _stick := {}                      # the analog stick: which directions are pushed

var _opt_spelling: Button
var _opt_hard: Button
var _opt_library: Button
var _opt_library_note: Label
var _opt_sound: Label

var _library := {}                    # what the last look through the games found (see boxedword_library.gd)
var _library_names := PackedStringArray()
var _scan_thread: Thread
var _scanning := false
var _scan_progress := [0, 0, 0, ""]   # folders done, all folders, games so far, the folder just done
var _lib_status: Label
var _lib_count: Label
var _lib_buttons: HBoxContainer
var _library_loaded := false
var _scan_stop := [false]              # set to stop looking (the app is closing)


## A box of letter tiles: the game's 6 rows, the menu's, and How to play's examples.
## rows: [{word, marks}] - a mark of -1 shows a plain cream tile, and a row shorter than
## the letters leaves empty slots. With tape on (the game), the row being typed is a strip
## of label tape with the letters stamped into it. Its size is fixed (area, for six
## letters); set_letters() changes how many tiles a row has, smaller to fit up to eight,
## centred in the area.
class Tiles extends Control:
	const UiT = preload("res://scripts/ui_theme.gd")
	const TAPE := Color("b0322a")
	const TAPE_EDGE := Color("6e1c16")
	const TAPE_INK := Color("f6f1e6")
	const SLOT := Color("140c07")
	const SLOT_EDGE := Color("3a2414")
	const PLAIN := Color("ecd3a4")
	const PLAIN_EDGE := Color("b48a5a")
	const DARK := Color("3a2414")
	const DARK_EDGE := Color("24160c")
	const RING_TILE := Color("fff8ea")            # somewhere else: a light tile ...
	const RING_TILE_EDGE := Color("c9a676")
	const RING := Color("e8772e")                 # ... with a thick orange ring round the letter (UiTheme.ORANGE)
	const RIGHT_TILE := Color("3fa34d")           # right place: a solid green tile
	const RIGHT_EDGE := Color("22612b")
	var tile := 100.0
	var base_tile := 100.0
	var gap := 12.0
	var lines := 6
	var letters := 6
	var area := Vector2.ZERO
	var rows: Array = []
	var typing := ""
	var tape := false
	var typing_row := true        # the tape row shows while the game is being played
	var reveal_row := -1          # the row turning over, and how far (0 to its last tile)
	var reveal := 99.0
	var shake := 0.0              # 0 to 1: the typed row shaking (a word that doesn't count)
	var hop_row := -1             # the winning row hopping, 0 to 1
	var hop := 0.0

	func _init(t: float = 100.0, g: float = 12.0, n: int = 6, l: int = 6) -> void:
		tile = t
		base_tile = t
		gap = g
		lines = n
		letters = l
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		area = Vector2(l * t + (l - 1) * g, n * t + (n - 1) * g)
		custom_minimum_size = area

	## How many tiles a row has: the tiles shrink to fit more than the area was made for.
	func set_letters(n: int) -> void:
		letters = n
		tile = minf(base_tile, (area.x - gap * (n - 1)) / n)
		queue_redraw()

	## Where the first tile goes, so the tiles sit in the middle of the area.
	func origin() -> Vector2:
		return (area - Vector2(letters * tile + (letters - 1) * gap, lines * tile + (lines - 1) * gap)) / 2.0

	func set_reveal(v: float) -> void:
		reveal = v
		queue_redraw()

	func set_shake(v: float) -> void:
		shake = v
		queue_redraw()

	func set_hop(v: float) -> void:
		hop = v
		queue_redraw()

	func _draw() -> void:
		var o := origin()
		for r in lines:
			if tape and r == rows.size() and typing_row:
				_draw_tape(o.y + r * (tile + gap))
				continue
			for c in letters:
				var rect := Rect2(o.x + c * (tile + gap), o.y + r * (tile + gap), tile, tile)
				var letter := ""
				var kind := -2
				var squash := 1.0
				if r < rows.size():
					var word: String = str(rows[r].word)
					if c < word.length():
						letter = word[c]
						kind = int(rows[r].marks[c]) if c < (rows[r].marks as Array).size() else -1
					if r == reveal_row:
						var p := clampf(reveal - c, 0.0, 1.0)
						if p < 0.5:
							kind = -3 if tape else -1
							squash = 1.0 - p * 2.0
						else:
							squash = p * 2.0 - 1.0
				elif r == rows.size() and c < typing.length():
					letter = typing[c]
					kind = -1
				if r == rows.size() and shake > 0.0:
					rect.position.x += sin(shake * PI * 6.0) * 16.0 * (1.0 - shake)
				if r == hop_row and hop > 0.0:
					rect.position.y -= maxf(0.0, sin(clampf(hop * 1.6 - c * 0.12, 0.0, 1.0) * PI)) * tile * 0.25
				if squash < 1.0:
					var mid := rect.get_center()
					draw_set_transform(mid, 0.0, Vector2(1.0, maxf(0.02, squash)))
					draw_tile(self, Rect2(-rect.size / 2.0, rect.size), letter, kind)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					draw_tile(self, rect, letter, kind)

	## The row being typed: a strip of red label tape across the row, with the letters
	## stamped so far as raised white letters, a little uneven like real ones.
	func _draw_tape(y: float) -> void:
		var dx := sin(shake * PI * 6.0) * 16.0 * (1.0 - shake) if shake > 0.0 else 0.0
		dx += origin().x
		var band := Rect2(dx - 8.0, y + tile * 0.1, letters * tile + (letters - 1) * gap + 16.0, tile * 0.8)
		draw_style_box(_tape_box(), band)
		draw_rect(Rect2(band.position + Vector2(10, 7), Vector2(band.size.x - 20, band.size.y * 0.14)), Color(1, 1, 1, 0.13))
		for c in letters:
			var rect := Rect2(dx + c * (tile + gap), y, tile, tile)
			if c < typing.length():
				emboss(self, rect, typing[c], c)
			elif c == typing.length():                   # where the next letter goes
				draw_rect(Rect2(rect.position.x + tile * 0.3, y + tile * 0.74, tile * 0.4, 4), Color(TAPE_INK, 0.45))
			if c > 0:
				var x := rect.position.x - gap / 2.0
				draw_line(Vector2(x, y + tile * 0.2), Vector2(x, y + tile * 0.8), Color(0, 0, 0, 0.18), 2.0)

	static func _tape_box() -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = TAPE
		sb.border_color = TAPE_EDGE
		sb.border_width_bottom = 5
		sb.set_corner_radius_all(6)
		sb.anti_aliasing = true
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		return sb

	## A letter stamped into label tape: raised white plastic with a shadow under it.
	static func emboss(ci: CanvasItem, rect: Rect2, letter: String, n: int) -> void:
		var font: Font = UiT.DISPLAY_FONT
		var fs := int(rect.size.y * 0.5)
		var mid := rect.get_center()
		var tilt: float = [-0.035, 0.025, -0.015, 0.04, -0.03][n % 5]          # no two stamped alike
		var drop: float = [1.5, -1.0, 2.0, -0.5, 1.0][n % 5]
		ci.draw_set_transform(mid + Vector2(0, drop), tilt, Vector2.ONE)
		var base := (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
		var at := Vector2(-rect.size.x / 2.0, base)
		var l := letter.to_upper()
		ci.draw_string(font, at + Vector2(2, 3), l, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, Color(0, 0, 0, 0.45))
		ci.draw_string(font, at + Vector2(-1, -1), l, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, Color(1, 1, 1, 0.5))
		ci.draw_string(font, at, l, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, TAPE_INK)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## One tile: -3 a piece of label tape with its letter (about to turn over), -2 an empty
	## slot, -1 a plain letter, or BoxedWord's NONE, PLACE, RIGHT.
	static func draw_tile(ci: CanvasItem, rect: Rect2, letter: String, kind: int) -> void:
		if kind == -3:
			ci.draw_style_box(_tape_box(), Rect2(rect.position + Vector2(0, rect.size.y * 0.1), Vector2(rect.size.x, rect.size.y * 0.8)))
			emboss(ci, rect, letter, 0)
			return
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(rect.size.x * 0.12))
		sb.anti_aliasing = true
		var ink := UiT.ESPRESSO
		match kind:
			-2:
				sb.bg_color = SLOT
				sb.border_color = SLOT_EDGE
				sb.set_border_width_all(3)
			-1:
				sb.bg_color = PLAIN
				sb.border_color = PLAIN_EDGE
				sb.border_width_bottom = int(rect.size.y * 0.07)
			0:
				sb.bg_color = DARK
				sb.border_color = DARK_EDGE
				sb.border_width_bottom = int(rect.size.y * 0.07)
				ink = UiT.DIM
			1:
				sb.bg_color = RING_TILE
				sb.border_color = RING_TILE_EDGE
				sb.border_width_bottom = int(rect.size.y * 0.07)
			_:
				sb.bg_color = RIGHT_TILE
				sb.border_color = RIGHT_EDGE
				sb.border_width_bottom = int(rect.size.y * 0.07)
		ci.draw_style_box(sb, rect)
		var mid := rect.get_center() - Vector2(0, rect.size.y * 0.03)
		if kind == 1:
			ci.draw_arc(mid, rect.size.x * 0.37, 0.0, TAU, 56, RING, maxf(4.0, rect.size.x * 0.09), true)
		if letter != "":
			var font: Font = UiT.DISPLAY_FONT
			var fs := int(rect.size.y * 0.56)
			var base := mid.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
			ci.draw_string(font, Vector2(rect.position.x, base), letter.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, ink)


## One small tile for the key on the game screen (what each mark means).
class KeyTile extends Control:
	var kind := 0

	func _init(k: int, side: float) -> void:
		kind = k
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		Tiles.draw_tile(self, Rect2(Vector2.ZERO, size), "A", kind)


## The 80s label maker the letters are chosen with: a cream letter wheel, A to Z round its
## ridged rim, in a chunky orange body with a cream squeeze lever. The letter under the
## pointer is the one stamped, and it shows big in the middle of the wheel. Letters are
## marked as on the tiles. The word being typed comes out of it on a strip of label tape.
class LabelMaker extends Control:
	const UiT = preload("res://scripts/ui_theme.gd")
	const CENTRE := Vector2(250, 262)
	const RADIUS := 200.0
	const LETTER_R := 158.0
	const HUB_R := 92.0
	const WHEEL := Color("efe3c8")
	const WHEEL_DARK := Color("d8c7a3")
	const LEVER := Color("e6d8b8")
	const OUTLINE := Color("2a160b")
	const STEP := TAU / 26.0
	var pos := 0.0              # how far the wheel has turned, in letters (0: A at the pointer)
	var target := 0             # the letter it is turning to
	var marks := {}             # letter -> the best mark it has had
	var typing := ""            # the word being typed, on the tape coming out
	var letters := 6            # how many it can have (the stamped letters are closer for more)
	var press := 0.0            # 0 to 1: the lever squeezed to stamp

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(900, 470)

	## The letter at the pointer ("a" to "z").
	func letter() -> String:
		return char(97 + posmod(target, 26))

	func set_pos(v: float) -> void:
		pos = v
		queue_redraw()

	func set_press(v: float) -> void:
		press = v
		queue_redraw()

	func _draw() -> void:
		var sink := Vector2(0, press * 6.0)
		draw_set_transform(Vector2(560, 456), 0.0, Vector2(1.0, 0.08))   # its shadow
		draw_circle(Vector2.ZERO, 380.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var lever := Rect2(Vector2(612, 318 - press * 20.0), Vector2(250, 62))   # squeezed up
		_part(lever, 31, LEVER, LEVER.darkened(0.25))
		for i in 7:
			var x := lever.position.x + 70.0 + i * 20.0
			draw_line(Vector2(x, lever.end.y - 26), Vector2(x, lever.end.y - 10), Color(OUTLINE, 0.35), 3.0)
		_handle()
		_part(Rect2(310, 36, 290, 390), 70, UiT.ORANGE, UiT.ORANGE.darkened(0.3))         # the head
		draw_circle(Vector2(560, 96), 11.0, OUTLINE)                                     # a screw
		draw_circle(Vector2(560, 96), 8.0, UiT.ORANGE.darkened(0.15))
		draw_line(Vector2(554, 96), Vector2(566, 96), OUTLINE, 2.0)
		_tape(Rect2(300, 420, 330, 40))
		_part(Rect2(Vector2(170, 4) + sink, Vector2(330, 56)), 28, UiT.ORANGE, UiT.ORANGE.darkened(0.3))   # the arm
		_wheel(CENTRE + sink)
		var tip := Vector2(CENTRE.x, 88) + sink                       # the pointer
		var tri := PackedVector2Array([tip + Vector2(-20, -32), tip + Vector2(20, -32), tip])
		draw_colored_polygon(tri, UiT.ORANGE)
		tri.append(tri[0])
		draw_polyline(tri, OUTLINE, 3.0, true)

	## The handle: it narrows away from the head to a rounded end.
	func _handle() -> void:
		var pts := PackedVector2Array([Vector2(560, 104), Vector2(812, 146)])
		for i in 17:
			pts.append(Vector2(812, 226) + Vector2.from_angle(-PI / 2.0 + PI * i / 16.0) * 80.0)
		pts.append(Vector2(560, 344))
		var under := PackedVector2Array()
		for p in pts:
			under.append(p + Vector2(0, 12))
		draw_colored_polygon(under, UiT.ORANGE.darkened(0.3))
		under.append(under[0])
		draw_polyline(under, OUTLINE, 3.0, true)
		draw_colored_polygon(pts, UiT.ORANGE)
		var edge := pts.duplicate()
		edge.append(edge[0])
		draw_polyline(edge, OUTLINE, 3.0, true)
		draw_line(Vector2(600, 122), Vector2(800, 158), Color(1, 0.9, 0.75, 0.4), 10.0, true)

	## A moulded plastic part: shaded underneath, with a shine along the top.
	func _part(r: Rect2, radius: int, colour: Color, under_colour: Color) -> void:
		var under := StyleBoxFlat.new()
		under.bg_color = under_colour
		under.border_color = OUTLINE
		under.set_border_width_all(3)
		under.set_corner_radius_all(radius)
		under.anti_aliasing = true
		draw_style_box(under, Rect2(r.position + Vector2(0, 12), r.size))
		var top := under.duplicate() as StyleBoxFlat
		top.bg_color = colour
		draw_style_box(top, r)
		var shine := StyleBoxFlat.new()
		shine.bg_color = Color(1, 0.9, 0.75, 0.4)
		shine.set_corner_radius_all(int(minf(radius, 12)))
		shine.anti_aliasing = true
		draw_style_box(shine, Rect2(r.position + Vector2(radius * 0.6, 9), Vector2(r.size.x - radius * 1.2, 12)))

	## The label tape coming out under the head, with the letters stamped so far.
	func _tape(r: Rect2) -> void:
		var band := PackedVector2Array([r.position, Vector2(r.end.x - 14, r.position.y), Vector2(r.end.x, r.end.y),
			Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(band, Tiles.TAPE)
		draw_line(Vector2(r.position.x, r.end.y - 2), Vector2(r.end.x, r.end.y - 2), Tiles.TAPE_EDGE, 4.0)
		draw_line(r.position + Vector2(0, 6), Vector2(r.end.x - 16, r.position.y + 6), Color(1, 1, 1, 0.15), 4.0)
		var step := minf(46.0, 250.0 / maxf(1.0, letters))
		for i in typing.length():
			var cell := Rect2(Vector2(r.position.x + 62.0 + i * step, r.position.y - 3.0), Vector2(step, 46))
			Tiles.emboss(self, cell, typing[i], i)

	func _wheel(c: Vector2) -> void:
		var turn := -pos * STEP
		for k in 72:                                                  # the ridged rim
			draw_circle(c + Vector2.from_angle(turn + k * TAU / 72.0) * (RADIUS - 8.0), 14.0, OUTLINE)
		draw_circle(c, RADIUS - 5.0, OUTLINE)
		for k in 72:
			draw_circle(c + Vector2.from_angle(turn + k * TAU / 72.0) * (RADIUS - 8.0), 11.0, WHEEL)
		draw_circle(c, RADIUS - 8.0, WHEEL)
		draw_arc(c, RADIUS - 22.0, 0.0, TAU, 96, WHEEL_DARK, 3.0, true)
		for i in 26:
			var a := -PI / 2.0 + (i - pos) * STEP
			draw_set_transform(c + Vector2.from_angle(a) * LETTER_R, a + PI / 2.0, Vector2.ONE)
			_letter(Vector2.ZERO, char(97 + i), 30, int(marks.get(char(97 + i), -1)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var at := c + Vector2(0, -LETTER_R)                           # the letter at the pointer
		var frame := StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = UiT.ORANGE
		frame.set_border_width_all(4)
		frame.set_corner_radius_all(10)
		frame.anti_aliasing = true
		draw_style_box(frame, Rect2(at - Vector2(23, 29), Vector2(46, 58)))
		draw_circle(c, HUB_R, OUTLINE)                                # the hub, with the letter big
		draw_circle(c, HUB_R - 3.0, WHEEL_DARK)
		draw_circle(c, HUB_R - 14.0, WHEEL)
		_letter(c, letter(), 96, int(marks.get(letter(), -1)))

	## A letter on the wheel, marked like the tiles: a solid green square (right place),
	## a thick orange ring (somewhere else) or faded (not in the word).
	func _letter(at: Vector2, l: String, fs: int, m: int) -> void:
		var font: Font = UiT.DISPLAY_FONT
		var ink := UiT.ESPRESSO
		var s := fs * 1.3
		if m == 2:
			var sq := StyleBoxFlat.new()
			sq.bg_color = Tiles.RIGHT_TILE
			sq.set_corner_radius_all(int(s * 0.18))
			sq.anti_aliasing = true
			draw_style_box(sq, Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)))
		elif m == 1:
			draw_circle(at, s * 0.56, Tiles.RING_TILE)
			draw_arc(at, s * 0.5, 0.0, TAU, 48, Tiles.RING, maxf(3.0, s * 0.11), true)
		elif m == 0:
			ink = Color(UiT.ESPRESSO, 0.22)
		var base := at.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
		draw_string(font, Vector2(at.x - 100.0, base), l.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 200.0, fs, ink)


func build() -> void:
	rng.randomize()
	state = BW.load_state()
	_sounds = BWSound.make()
	_sfx = AudioStreamPlayer.new()
	_sfx.volume_db = -4.0
	add_child(_sfx)
	_tick = AudioStreamPlayer.new()
	_tick.volume_db = -6.0
	add_child(_tick)
	for n in BW.RETRO_LONGEST:                        # a long retro name can have eight greens
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		p.stream = _sounds["cheer%d" % n]
		add_child(p)
		_cheers.append(p)
	_build_menu()
	_build_game()
	_build_options()
	_build_help()
	_build_library()


# --- shared --------------------------------------------------------------------------
## The wooden box the tiles sit in.
func _box(tiles: Tiles, pad: float) -> Control:
	var box := Control.new()
	box.custom_minimum_size = tiles.custom_minimum_size + Vector2(pad, pad) * 2.0
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var wood := UiTheme.wood(22.0, 5.0)
	wood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(wood)
	var edge := Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := UiTheme.box(Color(0, 0, 0, 0), Color("2a160b"), 4, 22, 0)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 18
	edge.add_theme_stylebox_override("panel", sb)
	box.add_child(edge)
	tiles.position = Vector2(pad, pad)
	box.add_child(tiles)
	return box


func _button(text: String, width: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 84)
	b.add_theme_font_size_override("font_size", 34)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	return b


func _clear(c: Node) -> void:
	for ch in c.get_children():
		c.remove_child(ch)
		ch.queue_free()


func _play(sound: String) -> void:
	if main and main._sound_on and _sounds.has(sound):
		var player := _tick if sound == "click" else _sfx
		player.stream = _sounds[sound]
		player.play()


## The celebration as a letter turns green: n is how many have turned green before it
## in this row, so each one rings a note higher.
func _cheer(n: int) -> void:
	if main and main._sound_on and n < _cheers.size():
		(_cheers[n] as AudioStreamPlayer).play()


func _number() -> int:
	return BW.daily_number(BW.today())


## The cartridge's second line on the shelf: the daily streak.
func streak_text() -> String:
	var s := BW.streak_now(state, _number())
	return ("Streak %d" % s) if s > 0 else " "


## The stats for words, retro games ("retro") or Library ("library").
func _stat_lines(into: VBoxContainer, size: int, kind: String = "words") -> void:
	var s: Dictionary = state.stats
	if kind == "library":
		into.add_child(UiTheme.label("Library:  played %d  ·  won %d" % [s.library_played, s.library_won], size, UiTheme.CREAM))
		into.add_child(UiTheme.label("%s names from your %s games" % [BWLib.grouped(_library_names.size()),
			BWLib.grouped(int(_library.get("games", 0)))], size, UiTheme.CREAM))
		return
	if kind == "retro":
		into.add_child(UiTheme.label("Retro game:  played %d  ·  won %d  ·  streak %d  ·  best %d" % [
			s.retro_played, s.retro_won, BW.streak_now(state, _number(), true), s.retro_best], size, UiTheme.CREAM))
		into.add_child(UiTheme.label("Retro practice:  played %d  ·  won %d" % [s.retro_practice_played, s.retro_practice_won], size, UiTheme.CREAM))
		return
	into.add_child(UiTheme.label("Daily word:  played %d  ·  won %d  ·  streak %d  ·  best %d" % [
		s.daily_played, s.daily_won, BW.streak_now(state, _number()), s.best], size, UiTheme.CREAM))
	into.add_child(UiTheme.label("Practice:  played %d  ·  won %d" % [s.practice_played, s.practice_won], size, UiTheme.CREAM))


## Wins in 1 to 6 tries, as bars (words, retro games or Library).
func _win_bars(into: VBoxContainer, kind: String = "words") -> void:
	into.add_child(UiTheme.label("Wins in ... tries", 24, UiTheme.TAN))
	var wins: Array = state.stats.wins_in
	if kind != "words":
		wins = state.stats[kind + "_wins_in"]
	var most := 1
	for n in wins:
		most = maxi(most, int(n))
	for i in BW.TRIES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var l := UiTheme.label(str(i + 1), 24, UiTheme.TAN)
		l.custom_minimum_size = Vector2(22, 0)
		row.add_child(l)
		var n := int(wins[i])
		var bar := ColorRect.new()
		bar.color = UiTheme.ORANGE if n > 0 else Color("3a2414")
		bar.custom_minimum_size = Vector2(16 + 440.0 * n / most, 24)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		row.add_child(UiTheme.label(str(n), 24, UiTheme.CREAM))
		into.add_child(row)


# --- menu ------------------------------------------------------------------------------
func _build_menu() -> void:
	var v: VBoxContainer = main._screen_root("bw_menu")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 80)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var left := VBoxContainer.new()                  # the tiles, and the stats under them
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_theme_constant_override("separation", 30)
	row.add_child(left)
	var demo := Tiles.new(112.0, 14.0, 2, 5)
	demo.rows = [{"word": "boxed", "marks": [2, 2, 2, 2, 2]}, {"word": "word", "marks": [1, 2, 0, 1]}]
	left.add_child(_box(demo, 34.0))
	_menu_stats = VBoxContainer.new()
	_menu_stats.add_theme_constant_override("separation", 6)
	left.add_child(_menu_stats)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	right.add_child(UiTheme.logo("BoxedWord", 84))
	right.add_child(main._wrap("A word game, made by Yiddifliddi for Homebrew Shelf. Guess the hidden six-letter word, or a game's name, in six tries.", 26, UiTheme.TAN))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	right.add_child(gap)
	var actions := {"daily": open_daily, "practice": open_practice, "retro": open_retro,
		"retro_practice": open_retro_practice, "library": open_library, "options": show_options, "help": show_help}
	for key in MENU:
		var b := _button("", 720, actions[key])
		b.custom_minimum_size.y = 64                  # seven to fit (68 for six before 0.11.0)
		b.add_theme_font_size_override("font_size", 31)
		b.focus_entered.connect(func(): _menu_focus = key)
		right.add_child(b)
		_menu_buttons[key] = b
	var keys := MENU
	for i in keys.size():
		var b: Button = _menu_buttons[keys[i]]
		b.focus_neighbor_top = b.get_path_to(_menu_buttons[keys[maxi(0, i - 1)]])
		b.focus_neighbor_bottom = b.get_path_to(_menu_buttons[keys[mini(keys.size() - 1, i + 1)]])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)


func show_menu() -> void:
	typing = ""
	main._show("bw_menu")
	main._case("BOXEDWORD", [["D-pad", "Choose"], ["A", "Open"], ["B", "Shelf"]])
	_refresh_menu()
	(_menu_buttons[_menu_focus] as Button).grab_focus.call_deferred()


func _refresh_menu() -> void:
	var today := BW.today()
	var n := BW.daily_number(today)
	(_menu_buttons.daily as Button).text = "%s  ·  %s" % [BW.daily_title(n), _note(state.daily, BW.daily_word(today), n)]
	(_menu_buttons.retro as Button).text = "%s  ·  %s" % [BW.retro_title(n), _note(state.retro, BW.retro_name(today), n)]
	(_menu_buttons.practice as Button).text = "Practice  ·  carry on" if _going(state.practice) else "Practice  ·  a new word"
	(_menu_buttons.retro_practice as Button).text = "Retro practice  ·  carry on" if _going(state.retro_practice) else "Retro practice  ·  a new game"
	(_menu_buttons.library as Button).text = "Library  ·  " + _library_note()
	(_menu_buttons.options as Button).text = "Options"
	(_menu_buttons.help as Button).text = "How to play"
	_clear(_menu_stats)
	var s: Dictionary = state.stats
	_menu_stats.add_child(main._wrap("Daily word:  won %d of %d  ·  streak %d  ·  best %d" % [
		s.daily_won, s.daily_played, BW.streak_now(state, n), s.best], 26, UiTheme.CREAM))
	_menu_stats.add_child(main._wrap("Retro game:  won %d of %d  ·  streak %d  ·  best %d" % [
		s.retro_won, s.retro_played, BW.streak_now(state, n, true), s.retro_best], 26, UiTheme.CREAM))
	_menu_stats.add_child(main._wrap("Practice: won %d of %d  ·  Retro practice: won %d of %d" % [
		s.practice_won, s.practice_played, s.retro_practice_won, s.retro_practice_played], 24, UiTheme.TAN))
	_menu_stats.add_child(main._wrap("Library: won %d of %d  ·  Spelling: %s  ·  Hard mode: %s" % [
		s.library_won, s.library_played, state.spelling, "on" if state.hard else "off"], 24, UiTheme.TAN))


## How today's daily game stands, for its menu button.
func _note(game: Dictionary, answer: String, n: int) -> String:
	if int(game.number) != n:
		return "ready"
	var res := BW.result(game.guesses, answer)
	if res == 1:
		return "solved in %d" % (game.guesses as Array).size()
	if res == -1:
		return "not solved"
	if not (game.guesses as Array).is_empty():
		return "%d of 6 tries used" % (game.guesses as Array).size()
	return "ready"


## How Library stands, for its menu button.
func _library_note() -> String:
	if _scanning:
		return "looking through your games"
	if _library_data().is_empty():
		return "your own games"
	if _library_names.is_empty():
		return "no names found"
	return "carry on" if _going(state.library) else "a new game"


## A practice game that's been started and isn't over.
func _going(p: Dictionary) -> bool:
	return str(p.answer) != "" and BW.result(p.guesses, str(p.answer)) == 0 and not (p.guesses as Array).is_empty()


# --- the game --------------------------------------------------------------------------
func _build_game() -> void:
	var v: VBoxContainer = main._screen_root("bw_game")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 64)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_board = Tiles.new(TILE, TILE_GAP, BW.TRIES)
	_board.tape = true
	var box := _box(_board, BOX_PAD)
	row.add_child(box)
	var right := VBoxContainer.new()                 # as tall as the box, beside it
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.custom_minimum_size = Vector2(0, maxf(box.custom_minimum_size.y, RIGHT_H))
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	right.add_child(top)
	_title = UiTheme.heading("", 54, UiTheme.CREAM)
	top.add_child(_title)
	_tags = HBoxContainer.new()
	_tags.add_theme_constant_override("separation", 10)
	_tags.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_tags)
	_date_label = main._wrap("", 28, UiTheme.TAN)       # Library's clue can take two lines
	right.add_child(_date_label)
	_key = HBoxContainer.new()                        # what the marks mean, always on show
	_key.add_theme_constant_override("separation", 10)
	for k in KEY:
		if _key.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(18, 0)
			_key.add_child(gap)
		_key.add_child(KeyTile.new(int(k[0]), 46.0))
		var l := UiTheme.label(str(k[1]), 26, UiTheme.CREAM)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_key.add_child(l)
	right.add_child(_key)
	_msg = main._wrap("", 30, UiTheme.MUSTARD)
	_msg.custom_minimum_size = Vector2(0, 46)
	right.add_child(_msg)
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 6)
	_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frame: ScrollContainer = main._guarded(_stats)
	right.add_child(frame)
	_after = HBoxContainer.new()
	_after.add_theme_constant_override("separation", 20)
	right.add_child(_after)
	_wheel = LabelMaker.new()
	var holder := Control.new()                       # the label maker, drawn a little bigger
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.custom_minimum_size = _wheel.custom_minimum_size * WHEEL_SCALE
	_wheel.scale = Vector2.ONE * WHEEL_SCALE
	holder.add_child(_wheel)
	right.add_child(holder)


## Turn the letter wheel by this many letters (it goes round and round).
func _turn(steps: int) -> void:
	_wheel.target += steps
	if _wheel.has_meta("tween"):
		(_wheel.get_meta("tween") as Tween).kill()
	var tw := _wheel.create_tween()
	tw.tween_method(_wheel.set_pos, _wheel.pos, float(_wheel.target), 0.07 if absi(steps) == 1 else 0.14) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_wheel.set_meta("tween", tw)
	_play("click")


## Turn the wheel the short way round to a letter (typed on a USB keyboard).
func _turn_to(ch: String) -> void:
	var steps := posmod(ch.unicode_at(0) - 97 - _wheel.target, 26)
	if steps > 13:
		steps -= 26
	if steps != 0:
		_turn(steps)


## A D-pad press turns the wheel, and holding it keeps it turning (see _process).
func _start_turn(a: String) -> void:
	_turn(TURNS[a])
	_hold = a
	_hold_t = HOLD_DELAY


func _process(delta: float) -> void:
	if _hold == "":
		return
	if main == null or str(main._screen) != "bw_game" or _over() or not Input.is_action_pressed(_hold):
		_hold = ""
		return
	_hold_t -= delta
	if _hold_t <= 0.0:
		_hold_t = HOLD_REPEAT
		_turn(TURNS[_hold])


## Stamp the letter at the wheel's pointer onto the row.
func stamp() -> void:
	type_letter(_wheel.letter())


func _game() -> Dictionary:
	return state[mode]


func _answer() -> String:
	match mode:
		"daily": return BW.daily_word(_date)
		"retro": return BW.retro_name(_date)
	return str(_game().answer)


func _retro() -> bool:
	return mode.begins_with("retro")


## A game's name to guess (retro or Library), not a word: any letters count.
func _named() -> bool:
	return _retro() or mode == "library"


## Which stats the game on screen counts in: "words", "retro" or "library".
func _kind() -> String:
	return "retro" if _retro() else ("library" if mode == "library" else "words")


func open_daily() -> void:
	mode = "daily"
	_open_game()


func open_practice() -> void:
	mode = "practice"
	_open_game()


func open_retro() -> void:
	mode = "retro"
	_open_game()


func open_retro_practice() -> void:
	mode = "retro_practice"
	_open_game()


## Library: the first time, it looks through the games first (bw_library shows how far
## it's got, then Play). If it found no names, that screen says so.
func open_library() -> void:
	if _scanning or _library_data().is_empty() or _library_names.is_empty():
		if not _scanning and _library_data().is_empty():
			start_scan()
		show_library()
		return
	mode = "library"
	_open_game()


func _open_game() -> void:
	_date = BW.today()
	match mode:
		"daily":
			BW.daily_game(state, _date)
		"retro":
			BW.retro_game(state, _date)
		"practice":
			var p: Dictionary = state.practice
			var over := str(p.answer) != "" and BW.result(p.guesses, str(p.answer)) != 0
			if str(p.answer) == "" or over or ((p.guesses as Array).is_empty() and BW.spelling_of(str(p.spelling)) != state.spelling):
				_new_practice()
		"retro_practice", "library":
			var p: Dictionary = state[mode]
			if str(p.answer) == "" or BW.result(p.guesses, str(p.answer)) != 0:
				_new_practice()
	BW.take_settings(state, _game())
	BW.save_state(state)
	typing = ""
	_msg.text = ""
	main._show("bw_game")
	_refresh_game()


func _new_practice() -> void:
	if mode == "library":
		var l: Dictionary = state.library
		l.answer = BWLib.pick(_library_names, rng, str(l.answer))
		l.systems = ((_library.names as Dictionary).get(l.answer, []) as Array).duplicate()
		l.guesses = []
		l.hard = state.hard
		return
	if mode == "retro_practice":
		var r: Dictionary = state.retro_practice
		r.answer = BW.random_retro(rng, str(r.answer))
		r.guesses = []
		r.hard = state.hard
		return
	var p: Dictionary = state.practice
	p.answer = BW.random_practice_word(state.spelling, rng, str(p.answer))
	p.guesses = []
	p.spelling = state.spelling
	p.hard = state.hard


func _over() -> bool:
	return BW.result(_game().guesses, _answer()) != 0


func _refresh_game() -> void:
	var g := _game()
	var rows := BW.rows_for(g.guesses, _answer())
	var n := _answer().length()
	_board.set_letters(n)
	_wheel.letters = n
	_board.rows = rows
	_board.typing = typing
	_wheel.typing = typing
	_board.reveal_row = -1
	_board.reveal = 99.0
	_board.shake = 0.0
	_board.queue_redraw()
	match mode:
		"daily": _title.text = BW.daily_title(int(state.daily.number))
		"retro": _title.text = BW.retro_title(int(state.retro.number))
		"practice": _title.text = "Practice"
		"library": _title.text = "Library"
		_: _title.text = "Retro practice"
	match mode:
		"practice": _date_label.text = "As many words as you like"
		"retro_practice": _date_label.text = "As many games as you like"
		"library": _date_label.text = _clue_text()
		_: _date_label.text = BW.date_text(_date)
	_date_label.add_theme_color_override("font_color", UiTheme.MUSTARD if mode == "library" and _clue_shown() else UiTheme.TAN)
	_clear(_tags)
	if _named():                                     # names are the same in US and UK
		_tags.add_child(UiTheme.chip("%d LETTERS" % n, UiTheme.MUSTARD, UiTheme.ESPRESSO, 24, 14, 2))
	else:
		_tags.add_child(UiTheme.chip(str(g.spelling), UiTheme.CREAM, UiTheme.ESPRESSO, 24, 14, 2))
	if g.hard:
		_tags.add_child(UiTheme.chip("HARD MODE", UiTheme.RUST, UiTheme.CREAM, 24, 14, 2))
	_wheel.marks = BW.letter_marks(rows)
	_wheel.queue_redraw()
	_clear(_stats)
	_clear(_after)
	var res := BW.result(g.guesses, _answer())
	_wheel.get_parent().visible = res == 0
	_board.typing_row = res == 0
	if res == 0:
		main._case("BOXEDWORD", GAME_HINTS)
		get_viewport().gui_release_focus()          # nothing has the focus: the wheel has the D-pad
		return
	main._case("BOXEDWORD", OVER_HINTS)
	if res == 1:
		_msg.text = WIN_WORDS[(g.guesses as Array).size() - 1]
	else:
		_msg.text = "Out of tries. The %s was %s." % ["game" if _named() else "word", _answer().to_upper()]
	_stat_lines(_stats, 26, _kind())
	_win_bars(_stats, _kind())
	var first: Button
	match mode:
		"practice": first = _button("Next word", 360, _next_word)
		"retro_practice", "library": first = _button("Next game", 360, _next_word)
		"retro": first = _button("Retro practice", 360, open_retro_practice)
		_: first = _button("Practice", 360, open_practice)
	first.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_after.add_child(first)
	var menu := _button("Menu", 240, show_menu)
	menu.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_after.add_child(menu)
	first.focus_neighbor_left = first.get_path_to(first)
	first.focus_neighbor_right = first.get_path_to(menu)
	menu.focus_neighbor_left = menu.get_path_to(first)
	menu.focus_neighbor_right = menu.get_path_to(menu)
	for b in [first, menu]:
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
	first.grab_focus.call_deferred()


## Library's clue: once 4 guesses are in (or the game is over), which consoles the game
## is on; before that, when it will show.
func _clue_shown() -> bool:
	var g: Dictionary = state.library
	return (g.guesses as Array).size() >= BW.LIBRARY_CLUE or BW.result(g.guesses, str(g.answer)) != 0


func _clue_text() -> String:
	var g: Dictionary = state.library
	if not _clue_shown():
		return "From your own games  ·  a clue after %d guesses" % BW.LIBRARY_CLUE
	var c := BWLib.clue(g.systems)
	if BW.result(g.guesses, str(g.answer)) != 0:
		return c
	return "Clue: " + c.left(1).to_lower() + c.substr(1)


func _next_word() -> void:
	_new_practice()
	BW.take_settings(state, _game())
	BW.save_state(state)
	typing = ""
	_msg.text = ""
	_refresh_game()


func type_letter(ch: String) -> void:
	if _busy or _over() or typing.length() >= _answer().length():
		return
	typing += ch.to_lower()
	_msg.text = ""
	_board.typing = typing
	_board.queue_redraw()
	_wheel.typing = typing
	_wheel.queue_redraw()
	_play("stamp")
	var tw := _wheel.create_tween()
	tw.tween_method(_wheel.set_press, 0.0, 1.0, 0.05)
	tw.tween_method(_wheel.set_press, 1.0, 0.0, 0.1)


func delete() -> void:
	if _busy or _over() or typing == "":
		return
	typing = typing.left(typing.length() - 1)
	_msg.text = ""
	_board.typing = typing
	_board.queue_redraw()
	_wheel.typing = typing
	_wheel.queue_redraw()
	_play("tap")


## Check the typed word and, if it counts, turn its tiles over.
func enter() -> void:
	if _busy or _over():
		return
	var g := _game()
	var problem := ""
	var n := _answer().length()
	if typing.length() < n:
		problem = "Not enough letters: the %s has %s." % ["name" if _named() else "word", NUMBER_WORDS.get(n, str(n))]
	elif _named():                                   # any letters count as a retro or Library guess
		if g.hard:
			problem = BW.hard_problem(typing, BW.rows_for(g.guesses, _answer()))
	elif not BW.is_word(typing, str(g.spelling)):
		var other := "UK" if str(g.spelling) == "US" else "US"
		if BW.is_word(typing, other):
			problem = "%s is the %s spelling. This word uses %s spelling (Options)." % [typing.to_upper(), other, g.spelling]
		else:
			problem = "%s isn't in the word list." % typing.to_upper()
	elif g.hard:
		problem = BW.hard_problem(typing, BW.rows_for(g.guesses, _answer()))
	if problem != "":
		_msg.text = problem
		_play("buzz")
		var tw := _board.create_tween()
		tw.tween_method(_board.set_shake, 0.0, 1.0, 0.4)
		tw.tween_callback(_board.set_shake.bind(0.0))
		return
	(g.guesses as Array).append(typing)
	typing = ""
	var rows := BW.rows_for(g.guesses, _answer())
	var res := BW.result(g.guesses, _answer())
	if res != 0:
		var number := int(state.retro.number) if mode == "retro" else int(state.daily.number)
		BW.record(state, mode, res == 1, (g.guesses as Array).size(), number)
	BW.save_state(state)
	_busy = true
	_board.rows = rows
	_board.typing = ""
	_board.typing_row = res == 0
	_wheel.typing = ""
	_wheel.queue_redraw()
	_board.reveal_row = rows.size() - 1
	_board.reveal = 0.0
	_board.queue_redraw()
	var tw := _board.create_tween()
	var marks: Array = rows[rows.size() - 1].marks
	var greens := 0
	for c in marks.size():
		tw.tween_callback(_play.bind("knock"))
		tw.tween_method(_board.set_reveal, float(c), c + 0.5, 0.1)
		if int(marks[c]) == BW.RIGHT:                   # it shows green halfway over: celebrate
			tw.tween_callback(_cheer.bind(greens))
			greens += 1
		tw.tween_method(_board.set_reveal, c + 0.5, float(c + 1), 0.1)
	tw.tween_callback(_turned.bind(res, rows.size() - 1))


func _turned(res: int, row: int) -> void:
	_busy = false
	_refresh_game()
	if res == 1:
		_play("win")
		_board.hop_row = row
		var tw := _board.create_tween()
		tw.tween_method(_board.set_hop, 0.0, 1.0, 0.9)
		tw.tween_callback(func(): _board.hop_row = -1)
	elif res == -1:
		_play("buzz")
	elif mode == "library" and row + 1 == BW.LIBRARY_CLUE:     # the clue has just come up
		_play("tap")


func back() -> void:
	match main._screen:
		"bw_menu":
			main.show_home()
		_:
			show_menu()


# --- options ---------------------------------------------------------------------------
func _build_options() -> void:
	var v: VBoxContainer = main._screen_root("bw_options")
	v.add_child(UiTheme.heading("Options", 56, UiTheme.CREAM))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(main._guarded(col))
	_opt_spelling = _button("", 720, _toggle_spelling)
	col.add_child(_opt_spelling)
	col.add_child(main._wrap("US: CENTER, FIBERS, SOMBER.  UK: CENTRE, FIBRES, SOMBRE. It decides which spellings count as words, and which words practice can give you. The daily word is always one that's spelt the same both ways, and retro game names are the same either way.", 26, UiTheme.TAN))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap)
	_opt_hard = _button("", 720, _toggle_hard)
	col.add_child(_opt_hard)
	col.add_child(main._wrap("Every letter you've found has to be used in your next guesses: a solid green letter in the same place, and a ringed letter somewhere.", 26, UiTheme.TAN))
	var gap_l := Control.new()
	gap_l.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap_l)
	_opt_library = _button("Library:  look through my games again", 720, _look_again)
	col.add_child(_opt_library)
	_opt_library_note = main._wrap("", 26, UiTheme.TAN)
	col.add_child(_opt_library_note)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap2)
	_opt_sound = UiTheme.label("", 28, UiTheme.CREAM)
	col.add_child(_opt_sound)
	col.add_child(main._wrap("A change starts with your next word: a game you've started keeps its spelling and hard mode.", 26, UiTheme.MUSTARD))
	var opts := [_opt_spelling, _opt_hard, _opt_library]
	for i in opts.size():
		var b: Button = opts[i]
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(opts[maxi(0, i - 1)])
		b.focus_neighbor_bottom = b.get_path_to(opts[mini(opts.size() - 1, i + 1)])


func show_options() -> void:
	main._show("bw_options")
	main._case("BOXEDWORD", [["D-pad", "Choose"], ["A", "Change"], ["B", "Back"]])
	_refresh_options()
	_opt_spelling.grab_focus.call_deferred()


func _refresh_options() -> void:
	_opt_spelling.text = "Spelling:  %s   ◀ ▶" % state.spelling
	_opt_hard.text = "Hard mode:  %s" % ("On" if state.hard else "Off")
	_opt_library_note.text = _library_summary()
	_opt_sound.text = "Sound: %s. Press X on the shelf to turn it %s." % (["On", "off"] if main._sound_on else ["Off", "on"])


func _toggle_spelling() -> void:
	state.spelling = "UK" if state.spelling == "US" else "US"
	BW.save_state(state)
	_refresh_options()
	_play("tap")


func _toggle_hard() -> void:
	state.hard = not state.hard
	BW.save_state(state)
	_refresh_options()
	_play("tap")


# --- library ---------------------------------------------------------------------------
func _build_library() -> void:
	var v: VBoxContainer = main._screen_root("bw_library")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 80)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(left)
	var demo := Tiles.new(80.0, 12.0, 1, 7)
	demo.rows = [{"word": "library", "marks": [2, 2, 1, 2, 0, 2, 2]}]
	left.add_child(_box(demo, 30.0))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 16)
	row.add_child(right)
	right.add_child(UiTheme.heading("Library", 64, UiTheme.CREAM))
	right.add_child(main._wrap("Guess the names of your own games: 4 to 8 letters, like TETRIS. Two short words are joined up (Dig Dug is DIGDUG), and a long name is cut to its main title (Metroid: Zero Mission is METROID). Any letters count, and after %d guesses a clue shows which consoles it's on." % BW.LIBRARY_CLUE, 28, UiTheme.CREAM))
	right.add_child(main._wrap("The names come from the game lists and ROM folders on this Batocera (%s). They're looked through once and remembered: after adding games, choose Look through my games again in Options. Nothing is sent anywhere." % Settings.roms_root(), 24, UiTheme.TAN))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	right.add_child(gap)
	_lib_status = main._wrap("", 32, UiTheme.MUSTARD)
	right.add_child(_lib_status)
	_lib_count = main._wrap("", 26, UiTheme.CREAM)
	right.add_child(_lib_count)
	_lib_buttons = HBoxContainer.new()
	_lib_buttons.add_theme_constant_override("separation", 20)
	right.add_child(_lib_buttons)


func show_library() -> void:
	main._show("bw_library")
	_refresh_library()


func _refresh_library() -> void:
	_clear(_lib_buttons)
	if _scanning:
		main._case("BOXEDWORD", [["B", "Menu"]])
		_lib_status.text = "Looking through your games ..."
		var p := _scan_progress
		if int(p[1]) > 0:
			_lib_count.text = "%s so far  ·  %s (%d of %d)" % [_count(int(p[2]), "game"), BWLib.console_name(str(p[3])), p[0], p[1]]
		else:
			_lib_count.text = "Starting ..."
		get_viewport().gui_release_focus()
		return
	main._case("BOXEDWORD", [["D-pad", "Choose"], ["A", "OK"], ["B", "Menu"]])
	var games := int(_library_data().get("games", 0))
	var buttons := []
	if not _library_names.is_empty():
		_lib_status.text = "Found %s in your %s." % [_count(_library_names.size(), "name"), _count(games, "game")]
		_lib_count.text = "Looked on %s." % _scan_date()
		buttons = [["Play", open_library], ["Menu", show_menu]]
	else:
		if games > 0:
			_lib_status.text = "No names found: none of your %s has a name of 4 to 8 letters." % _count(games, "game")
		else:
			_lib_status.text = "No games found in %s." % Settings.roms_root()
		_lib_count.text = "Library uses the games on this Batocera. Add some, then look again."
		buttons = [["Look again", _look_again], ["Menu", show_menu]]
	for b in buttons:
		var btn := _button(str(b[0]), 300, b[1])
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lib_buttons.add_child(btn)
	var kids := _lib_buttons.get_children()
	for i in kids.size():
		var btn: Button = kids[i]
		btn.focus_neighbor_left = btn.get_path_to(kids[maxi(0, i - 1)])
		btn.focus_neighbor_right = btn.get_path_to(kids[mini(kids.size() - 1, i + 1)])
		btn.focus_neighbor_top = btn.get_path_to(btn)
		btn.focus_neighbor_bottom = btn.get_path_to(btn)
	(kids[0] as Button).grab_focus.call_deferred()


## "1 game", "12,345 games"
func _count(n: int, thing: String) -> String:
	return "%s %s%s" % [BWLib.grouped(n), thing, "" if n == 1 else "s"]


## The day the games were last looked through: "Tuesday 8 December".
func _scan_date() -> String:
	var t := Time.get_datetime_dict_from_unix_time(int(_library_data().get("scanned", 0)))
	return BW.date_text({"year": int(t.year), "month": int(t.month), "day": int(t.day)})


## For Options: when the games were last looked through, and what was found.
func _library_summary() -> String:
	if _scanning:
		return "Looking through your games now."
	if _library_data().is_empty():
		return "Library looks through your games the first time you play it."
	return "Last looked on %s: %s from %s. Look again after adding games." % [_scan_date(),
		_count(_library_names.size(), "name"), _count(int(_library.get("games", 0)), "game")]


func _look_again() -> void:
	start_scan()
	show_library()


## What the last look found, read from its file the first time it's wanted.
func _library_data() -> Dictionary:
	if not _library_loaded:
		_library_loaded = true
		_set_library(BWLib.load_cache())
	return _library


func _set_library(lib: Dictionary) -> void:
	_library = lib
	var keys: Array = (lib.get("names", {}) as Dictionary).keys()
	keys.sort()                                   # the same order every time, for the tests
	_library_names = PackedStringArray(keys)


## Look through the games on another thread, so the screens keep moving. B can go back
## to the menu while it does.
func start_scan() -> void:
	if _scanning:
		return
	_library_data()
	_scanning = true
	_scan_progress = [0, 0, 0, ""]
	_scan_stop = [false]
	var root := Settings.roms_root()
	var blocked := BW.blocked()
	var step := _scan_step
	var stop := _scan_stop
	_scan_thread = Thread.new()
	_scan_thread.start(func(): _scan_done.call_deferred(BWLib.scan(root, blocked, step, stop)))


func _scan_step(done: int, total: int, games: int, system: String) -> void:
	_scan_progress = [done, total, games, system]
	if main and str(main._screen) == "bw_library" and _scanning:
		_refresh_library()


func _scan_done(lib: Dictionary) -> void:
	if _scan_thread != null:
		_scan_thread.wait_to_finish()
	_scan_thread = null
	_scanning = false
	if lib.get("stopped", false):
		return
	BWLib.save_cache(lib)
	_set_library(lib)
	match str(main._screen):
		"bw_library": _refresh_library()
		"bw_menu": _refresh_menu()
		"bw_options": _refresh_options()


func _exit_tree() -> void:
	if _scan_thread != null and _scan_thread.is_started():
		_scan_stop[0] = true                        # it stops after the folder it's on
		_scan_thread.wait_to_finish()


# --- how to play -----------------------------------------------------------------------
func _build_help() -> void:
	var v: VBoxContainer = main._screen_root("bw_help")
	v.add_child(UiTheme.heading("How to play BoxedWord", 56, UiTheme.CREAM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 60)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 10)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(main._guarded(text))
	for t in [
		"Guess the hidden six-letter word in six tries. Spell a real word on the label maker and press Start: each letter is then marked, as shown on the right.",
		"A letter can be in the word more than once. Used more times than the word has it, the extra ones are dark.",
		"Daily word: one a day, the same for everyone, with a streak for days in a row. Practice: as many as you like.",
		"Retro game: guess a classic 70s to 90s game's name, one word of 4 to 8 letters (the tiles show how many). Any letters count. One a day with its own streak, and retro practice.",
		"Library: the same, with your own games' names (Dig Dug is DIGDUG, Metroid: Zero Mission is METROID), and a clue after 4 guesses.",
		"Hard mode (in Options): every letter you've found has to be used in your next guesses.",
		"The label maker: Left and Right turn the wheel one letter (hold to keep turning), Up and Down five. A stamps the letter at the pointer, B takes the last one off, Start enters it and Select goes to the menu (your game is kept).",
		"A USB keyboard works too: type the letters, then Enter. Backspace deletes and Esc goes to the menu."]:
		text.add_child(main._wrap(t, 26, UiTheme.CREAM))
	var examples := VBoxContainer.new()
	examples.add_theme_constant_override("separation", 10)
	var ex_frame: ScrollContainer = main._guarded(examples)
	ex_frame.size_flags_horizontal = Control.SIZE_FILL       # a fixed width; the text has the rest
	ex_frame.custom_minimum_size = Vector2(600, 0)
	row.add_child(ex_frame)
	for ex in [["bright", [2, -1, -1, -1, -1, -1], "B is in the word, in the right place: a solid green tile."],
			["summit", [-1, -1, 1, -1, -1, -1], "M is in the word, but somewhere else: a light tile with an orange ring."],
			["thrift", [-1, -1, -1, -1, 0, -1], "F isn't in the word: a dark tile."]]:
		var t := Tiles.new(68.0, 10.0, 1)
		t.rows = [{"word": ex[0], "marks": ex[1]}]
		examples.add_child(t)
		examples.add_child(main._wrap(ex[2], 26, UiTheme.TAN))


func show_help() -> void:
	main._show("bw_help")
	main._case("BOXEDWORD", [["B", "Back"]])


# --- buttons and keys ------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if main == null:
		return
	match str(main._screen):
		"bw_game":
			_game_input(event)
		"bw_options":
			if (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
				var f := get_viewport().gui_get_focus_owner()
				if f == _opt_spelling:
					get_viewport().set_input_as_handled()
					_toggle_spelling()
				elif f == _opt_hard:
					get_viewport().set_input_as_handled()
					_toggle_hard()


func _game_input(event: InputEvent) -> void:
	var over := _over()
	if not over:
		for a in TURNS:
			if event.is_action(a):
				get_viewport().set_input_as_handled()
				if event is InputEventJoypadMotion:     # the stick: turn once as it's pushed
					var on := event.is_action_pressed(a)
					if on and not _stick.get(a, false):
						_start_turn(a)
					_stick[a] = on
				elif event.is_pressed() and not event.is_echo():
					_start_turn(a)
				return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
			return
		var code := k.keycode
		if code >= KEY_A and code <= KEY_Z:
			get_viewport().set_input_as_handled()
			if not k.echo and not over and not _busy:
				_turn_to(char(code).to_lower())
				type_letter(char(code).to_lower())
		elif code == KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			if over:
				show_menu()
			else:
				delete()
		elif (code == KEY_ENTER or code == KEY_KP_ENTER) and not over:
			get_viewport().set_input_as_handled()
			if not k.echo:
				enter()
		elif code == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			show_menu()
		elif code == KEY_SPACE and not over:
			get_viewport().set_input_as_handled()
			if not k.echo:
				stamp()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		match jb.button_index:
			JOY_BUTTON_A:
				if not over:
					get_viewport().set_input_as_handled()
					stamp()
			JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				if over:
					show_menu()
				else:
					delete()
			JOY_BUTTON_START:
				# Select (or the hotkey) + Start quits the app: leave that to GameInput.
				if Input.is_joy_button_pressed(jb.device, JOY_BUTTON_BACK) or Input.is_joy_button_pressed(jb.device, JOY_BUTTON_GUIDE):
					return
				get_viewport().set_input_as_handled()
				if over:
					var f := get_viewport().gui_get_focus_owner()
					if f is Button and _after.is_ancestor_of(f):
						(f as Button).pressed.emit()
				else:
					enter()
			JOY_BUTTON_BACK:
				get_viewport().set_input_as_handled()
				show_menu()
