extends Control
## Homebrew Shelf v0.11.0 - the start-up screen.
##
## An old TV switching on (a white line that opens into the picture), the sunset
## stripes sliding in, the logo dropping onto a wood-grain panel, the version, and
## the disclaimer. It takes about 2.5 seconds and any button skips it. On the very
## first launch it waits for A instead, so the disclaimer is read once.
## The shelf is built underneath while it plays, so nothing waits for it.

signal finished

const UiTheme = preload("res://scripts/ui_theme.gd")
const Settings = preload("res://scripts/settings.gd")

const DISCLAIMER := "Homebrew Shelf doesn't host anyone else's games. Every game belongs to its creator / developer and downloads straight from where they publish it."
const LENGTH := 2.2        # seconds until it moves on by itself (not on the first launch)
const FADE := 0.3

var first_launch := false

var _scene: Control        # everything after the TV has switched on
var _line: ColorRect
var _logo: Control
var _logo_y := 0.0
var _bars: Array = []
var _version: Label
var _notice: Label
var _prompt: Control
var _tween: Tween
var _pulse: Tween
var _waiting := false      # first launch: the animation is over and A is needed
var _leaving := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var view := get_viewport_rect().size
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)

	_scene = Control.new()
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.modulate.a = 0.0
	add_child(_scene)
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(bg)
	var band_top := view.y * 0.22
	var band_h := 300.0
	var wood := UiTheme.wood(0.0, 3.0)
	wood.position = Vector2(0, band_top)
	wood.size = Vector2(view.x, band_h)
	_scene.add_child(wood)
	for i in UiTheme.SUNSET.size():               # mustard, orange, rust, brown
		var bar := ColorRect.new()
		bar.color = UiTheme.SUNSET[i]
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size = Vector2(view.x, 16)
		bar.position = Vector2(-view.x, band_top + band_h + i * 16)
		_scene.add_child(bar)
		_bars.append(bar)

	_logo = UiTheme.logo("Homebrew Shelf", 140)
	_logo_y = band_top + (band_h - _logo.size.y) / 2.0
	_logo.position = Vector2((view.x - _logo.size.x) / 2.0, -_logo.size.y - 20)
	_scene.add_child(_logo)

	var text_top := band_top + band_h + 64 + 40
	_version = _centred(UiTheme.heading("Version %s" % Settings.VERSION, 30, UiTheme.TAN), view, text_top, 60)
	# "creator / developer" is kept on one line
	_notice = _centred(UiTheme.label(DISCLAIMER.replace(" / ", "\u00a0/\u00a0"), 34, UiTheme.CREAM), view, text_top + 70, 110)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.size.x = minf(1300.0, view.x - 160)
	_notice.position.x = (view.x - _notice.size.x) / 2.0
	if first_launch:
		_prompt = HBoxContainer.new()
		_prompt.add_theme_constant_override("separation", 14)
		_prompt.add_child(UiTheme.chip("A", UiTheme.CREAM, UiTheme.ESPRESSO, 32, 18, 4))
		_prompt.add_child(UiTheme.heading("Continue", 34, UiTheme.MUSTARD))
		_prompt.position = Vector2(view.x / 2.0 - 110, view.y - 150)
		(func(): _prompt.position.x = (view.x - _prompt.get_combined_minimum_size().x) / 2.0).call_deferred()
	else:
		_prompt = _centred(UiTheme.label("Press any button to skip", 22, UiTheme.DIM), view, view.y - 110, 40)
	_prompt.modulate.a = 0.0
	_scene.add_child(_prompt)
	for l in [_version, _notice]:
		l.modulate.a = 0.0
		_scene.add_child(l)

	_line = ColorRect.new()
	_line.color = Color(1, 0.97, 0.9)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.position = Vector2(view.x / 2.0, view.y / 2.0 - 2)
	_line.size = Vector2(0, 4)
	add_child(_line)
	add_child(UiTheme.crt_overlay())
	_play(view)


func _centred(l: Label, view: Vector2, y: float, h: float) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(80, y)
	l.size = Vector2(view.x - 160, h)
	return l


func _play(view: Vector2) -> void:
	_tween = create_tween()
	# the TV switches on: a white line opens across the screen, then into the picture
	_tween.tween_interval(0.1)
	_tween.tween_property(_line, "size:x", view.x, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_line, "position:x", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_line, "size:y", view.y, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_line, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_line, "modulate:a", 0.0, 0.3).set_delay(0.08)
	_tween.parallel().tween_property(_scene, "modulate:a", 1.0, 0.25).set_delay(0.08)
	# the logo drops onto the wood, the stripes slide in under it
	_tween.tween_property(_logo, "position:y", _logo_y, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for i in _bars.size():
		_tween.parallel().tween_property(_bars[i], "position:x", 0.0, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).set_delay(0.06 * i)
	_tween.tween_property(_version, "modulate:a", 1.0, 0.2)
	_tween.tween_property(_notice, "modulate:a", 1.0, 0.25)
	_tween.parallel().tween_property(_prompt, "modulate:a", 1.0, 0.25)
	_tween.finished.connect(_played)


func _played() -> void:
	if first_launch:
		_waiting = true
		_pulse = create_tween().set_loops()
		_pulse.tween_property(_prompt, "modulate:a", 0.45, 0.6)
		_pulse.tween_property(_prompt, "modulate:a", 1.0, 0.6)
	else:
		await get_tree().create_timer(maxf(0.1, LENGTH - 1.65)).timeout
		_leave()


## Straight to how it ends (a button was pressed while it played).
func _skip_to_end() -> void:
	if _tween and _tween.is_running():
		_tween.custom_step(10.0)


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	if _pulse:
		_pulse.kill()
	if first_launch:
		Settings.set_notice_seen()
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, FADE)
	out.finished.connect(func():
		finished.emit()
		queue_free())


## Every button goes to the start-up screen while it shows, except the ones Batocera
## uses to quit (Hotkey/Select + Start), so the shelf underneath never moves.
func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]:
		return
	if event is InputEventKey and (event.keycode in [KEY_F4, KEY_F11] or event.alt_pressed):
		return
	get_viewport().set_input_as_handled()
	var pressed: bool = (event is InputEventJoypadButton or event is InputEventKey) and event.pressed and not event.is_echo()
	if not pressed:
		return
	if not first_launch:
		_skip_to_end()
		_leave()
	elif _waiting:
		if event.is_action_pressed("ui_accept"):
			_leave()
	else:
		_skip_to_end()
