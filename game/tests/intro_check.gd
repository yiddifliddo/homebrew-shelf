extends SceneTree
## Homebrew Shelf v0.11.1 - checks the start-up screen with the real app: the first
## launch waits for A, later launches move on by themselves, a button skips it, and
## the shelf underneath never moves while it shows. No network needed.
## Run:  godot --headless --path game --script res://tests/intro_check.gd -- --roms=<tmp> --es=http://127.0.0.1:9

const Settings = preload("res://scripts/settings.gd")
const MAIN := "res://scenes/main.tscn"

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("Homebrew Shelf start-up screen check")
	var cfg := Settings.settings_path()
	var had := FileAccess.file_exists(cfg)
	var saved := FileAccess.get_file_as_string(cfg) if had else ""
	DirAccess.remove_absolute(cfg)

	# the very first launch: waits for A, and the D-pad doesn't move the shelf
	var app := await _launch()
	var focus := root.gui_get_focus_owner()
	await _wait(3.5)
	check(_intro(app) != null, "first launch: still showing after 3.5 seconds, waiting for A")
	_press(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.3)
	check(_intro(app) != null and root.gui_get_focus_owner() == focus, "the D-pad doesn't skip it or move the shelf behind it")
	_press(JOY_BUTTON_B)
	await _wait(0.3)
	check(_intro(app) != null, "only A carries on")
	_press(JOY_BUTTON_A)
	await _wait(0.8)
	check(_intro(app) == null and Settings.notice_seen(), "A carries on to the shelf, and is remembered")
	check(root.gui_get_focus_owner() == focus, "the A press didn't open a cartridge")
	await _close(app)

	# later launches: moves on by itself in about 2.5 seconds
	app = await _launch()
	await _wait(1.0)
	check(_intro(app) != null, "later launch: shows the start-up screen")
	await _wait(2.0)
	check(_intro(app) == null, "and moves on to the shelf by itself")
	await _close(app)

	# any button skips it
	app = await _launch()
	await _wait(0.4)
	_press(JOY_BUTTON_X)
	await _wait(0.5)
	check(_intro(app) == null, "any button skips it")
	await _close(app)

	DirAccess.remove_absolute(cfg)
	if had:
		FileAccess.open(cfg, FileAccess.WRITE).store_string(saved)
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


func _launch() -> Node:
	var app: Node = (load(MAIN) as PackedScene).instantiate()
	root.add_child(app)
	await _wait(0.1)
	return app


func _close(app: Node) -> void:
	app.queue_free()
	await _wait(0.2)


func _intro(app: Node) -> Node:
	for c in app.get_children():
		if c.get_script() == preload("res://scripts/intro.gd") and not c.is_queued_for_deletion():
			return c
	return null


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
