extends Control
## Homebrew Shelf v0.11.1 - the loading screen on the TV while a game downloads.
##
## In the style of an 80s home computer loading a game: coloured stripes flicker
## round the border, and a blue screen in blocky letters says what is loading and how
## far it has got. It plays for at least MIN_TIME seconds, so even a tiny game shows
## it, and goes at the download's own pace for a big one. When a download fails it
## can show a QR code for reporting it instead.

const PixelFont = preload("res://scripts/pixel_font.gd")
const Settings = preload("res://scripts/settings.gd")

const MIN_TIME := 1.5          # seconds from the start until it can say it has finished
const SEARCH_TIME := 0.45      # "SEARCHING FOR ..." before the loading starts
const STRIPE_COLOURS := [Color("1d1d1d"), Color("f2f2f2"), Color("a8433b"), Color("71c4cc"),
	Color("a35aa8"), Color("63b35c"), Color("4537a6"), Color("d6d97a"), Color("a6683a"),
	Color("6e5020"), Color("d47b72"), Color("5c5c5c"), Color("8a8a8a"), Color("a8e09a"),
	Color("8678de"), Color("b8b8b8")]
const SCREEN := Color("4537a6")
const INK := Color("8678de")
const PAPER := Color("f2f2f2")

var title := ""
var state := "idle"            # idle, search, load, done, error, report
var _t := 0.0
var _fraction := 0.0           # how far the download really is (-1 if its size is unknown)
var _shown := 0.0              # how far the screen says it is
var _stripes: Array = []       # [[height in px, colour], ...] from the top
var _stripe_clock := 0.0
var _text: ImageTexture
var _text_key := ""
var _qr: Dictionary = {}       # {size, modules} from qr.gd
var _qr_caption := PackedStringArray()
var _cap_tex: ImageTexture     # kept here: a texture made inside _draw is freed before it shows
var _cap_key := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_process(false)
	resized.connect(func(): _text_key = "")


## Start loading a game.
func start(game_title: String) -> void:
	title = game_title
	state = "search"
	_t = 0.0
	_fraction = 0.0
	_shown = 0.0
	_stripes = []
	_text_key = ""
	visible = true
	set_process(true)


## How far the download is: done and total bytes (total <= 0 when it isn't known).
func set_bytes(done: int, total: int) -> void:
	_fraction = clampf(float(done) / total, 0.0, 1.0) if total > 0 else -1.0


## The download has finished: waits until the screen has caught up (and at least
## MIN_TIME has passed), shows READY, then returns.
func finish() -> void:
	if state == "idle":
		return
	_fraction = 1.0
	while state in ["search", "load"] and _shown < 1.0 and is_inside_tree():
		await get_tree().process_frame
	state = "done"
	_text_key = ""
	queue_redraw()
	if is_inside_tree():
		await get_tree().create_timer(0.4).timeout


## The download failed.
func fail() -> void:
	state = "error"
	_text_key = ""
	queue_redraw()


## Show a QR code on the screen (after a failed download), with a caption.
func show_report(qr: Dictionary, caption: String) -> void:
	_qr = qr
	_qr_caption = PackedStringArray(caption.split("\n"))
	state = "report"
	visible = true
	set_process(false)
	queue_redraw()


## Back to the game's picture.
func stop() -> void:
	state = "idle"
	visible = false
	set_process(false)


## How far the screen says the download is, 0 to 1.
func shown() -> float:
	return _shown


func _process(delta: float) -> void:
	_t += delta
	if state == "search" and _t >= SEARCH_TIME:
		state = "load"
	if state == "load":
		# never faster than MIN_TIME allows, never ahead of the real download
		var pace := clampf((_t - SEARCH_TIME) / (MIN_TIME - SEARCH_TIME), 0.0, 1.0)
		var real := _fraction if _fraction >= 0.0 else 0.9     # size unknown: wait at 90%
		_shown = move_toward(_shown, minf(real, pace), delta * 3.0)
	_stripe_clock -= delta
	if _stripe_clock <= 0.0:
		_new_stripes()
	queue_redraw()


## The border: calm two-colour bands while searching, a busy flicker while loading.
func _new_stripes() -> void:
	_stripes = []
	var y := 0.0
	if state == "search":
		_stripe_clock = 0.12
		var a: Color = STRIPE_COLOURS[3] if int(_t / 0.12) % 2 == 0 else STRIPE_COLOURS[6]
		var b: Color = STRIPE_COLOURS[6] if a == STRIPE_COLOURS[3] else STRIPE_COLOURS[3]
		while y < size.y:
			var h := 26.0
			_stripes.append([h, a if int(y / h) % 2 == 0 else b])
			y += h
	else:
		_stripe_clock = 0.045
		while y < size.y:
			var h := float(_rng.randi_range(3, 18))
			_stripes.append([h, STRIPE_COLOURS[_rng.randi() % STRIPE_COLOURS.size()]])
			y += h


func _draw() -> void:
	if state == "idle" or size.x < 40 or size.y < 40:
		return
	var b := roundf(minf(size.x, size.y) * 0.085)
	var inner := Rect2(Vector2(b, b), size - Vector2(b, b) * 2.0)
	# border
	match state:
		"search", "load":
			var y := 0.0
			for s in _stripes:
				draw_rect(Rect2(0, y, size.x, s[0]), s[1])
				y += s[0]
		"report":
			draw_rect(Rect2(Vector2.ZERO, size), PAPER)
		_:
			draw_rect(Rect2(Vector2.ZERO, size), INK)
	if state == "report":
		_draw_report(inner)
		return
	draw_rect(inner, SCREEN)
	# the text, in cells: as many columns as fit at a whole-number scale
	var scale := maxi(2, floori(inner.size.x / (PixelFont.CELL.x * 24.0)))     # about 24 letters a line
	var cols := floori((inner.size.x - 16) / (PixelFont.CELL.x * scale))
	var rows := floori((inner.size.y - 16) / (PixelFont.CELL.y * scale))
	var lines := _lines(cols)
	var key := "%s|%d|%d|%s" % [state, cols, rows, "\n".join(lines)]
	if key != _text_key:
		_text_key = key
		_text = ImageTexture.create_from_image(PixelFont.render(lines, cols, rows, INK))
	var at := inner.position + Vector2(8, 8)
	draw_texture_rect(_text, Rect2(at, Vector2(cols * PixelFont.CELL.x, rows * PixelFont.CELL.y) * scale), false)
	# the flashing cursor: after "SEARCHING FOR ...", and under READY or the error
	if state != "load" and (int(_t / 0.35) % 2 == 0 or state != "search"):
		var cr := lines.size() - 1 if state == "search" else lines.size()
		var cc := lines[lines.size() - 1].length() + 1 if state == "search" else 0
		if cr < rows and cc < cols:
			draw_rect(Rect2(at + Vector2(cc * PixelFont.CELL.x, cr * PixelFont.CELL.y) * scale,
				Vector2(PixelFont.CELL.x, PixelFont.CELL.y - 1) * scale), INK)


## What the blue screen says.
func _lines(cols: int) -> PackedStringArray:
	var out := PackedStringArray(["HOMEBREW SHELF " + Settings.VERSION, "", "READY."])
	out.append_array(PixelFont.wrap("LOAD \"%s\"" % title, cols))
	out.append("")
	out.append_array(PixelFont.wrap("SEARCHING FOR " + title, cols))
	if state == "search":
		return out
	out.append_array(PixelFont.wrap("FOUND " + title, cols))
	if state == "error":
		out.append("")
		out.append("?LOAD ERROR")
		return out
	out.append("LOADING %3d%%" % roundi(_shown * 100.0))
	var bar := cols - 2
	var full := roundi(_shown * bar)
	out.append("\u0001" + " ".repeat(full) if full > 0 else "")
	if state == "done":
		out.append("")
		out.append("READY.")
	return out


## A white screen with the QR code in the middle and the caption above and below it.
func _draw_report(inner: Rect2) -> void:
	if _qr.is_empty():
		return
	var n: int = _qr.size
	var quiet := 4
	var scale_txt := maxi(2, floori(inner.size.x / (PixelFont.CELL.x * 18.0)))
	var cols := floori(inner.size.x / (PixelFont.CELL.x * scale_txt))
	var lines := []
	for l in _qr_caption:
		lines.append_array(Array(PixelFont.wrap(l, cols)))
	var cap_h := lines.size() * PixelFont.CELL.y * scale_txt + 12
	var module := floorf(minf(inner.size.x, inner.size.y - cap_h) / float(n + quiet * 2))
	if module < 2:
		module = 2
	var side := module * (n + quiet * 2)
	var origin := Vector2(inner.position.x + (inner.size.x - side) / 2.0, inner.position.y + cap_h)
	draw_rect(Rect2(origin, Vector2(side, side)), Color.WHITE)
	var m: PackedByteArray = _qr.modules
	for y in n:
		for x in n:
			if m[y * n + x]:
				draw_rect(Rect2(origin + Vector2(x + quiet, y + quiet) * module, Vector2(module, module)), Color.BLACK)
	var key := "%d|%s" % [cols, "\n".join(lines)]
	if key != _cap_key:
		_cap_key = key
		_cap_tex = ImageTexture.create_from_image(PixelFont.render(lines, cols, lines.size(), SCREEN))
	var w := Vector2(cols * PixelFont.CELL.x, lines.size() * PixelFont.CELL.y) * scale_txt
	draw_texture_rect(_cap_tex, Rect2(Vector2(inner.position.x + (inner.size.x - w.x) / 2.0, inner.position.y), w), false)
