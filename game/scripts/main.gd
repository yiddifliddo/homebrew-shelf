extends Control
## Homebrew Shelf v0.11.0 - the app, dressed as a 1970s wood-grain games console:
## a wall of shelves of console cartridges (it scrolls), a console's games (10 a page) with the
## focused game showing on a little wood-grain TV, a game's details with
## Install / Uninstall, your fan patches, and the games you have installed with
## where their files are.
## Controller-first: D-pad to move, A to choose, B to go back.
## It opens with a short start-up screen (scripts/intro.gd) that carries the disclaimer.
## While a game downloads, the TV shows an 80s-style loading screen
## (scripts/loading_screen.gd) and a floppy drive whirs (scripts/floppy_sound.gd; X on
## the shelf turns the sound off or on). A broken download shows a QR code
## (scripts/qr.gd) that opens a filled-in report form on the phone that scans it.
## Messages about a download sit under the TV, so the buttons always stay in view,
## and a game that can't be installed (no space, a copy put in Ports another way)
## says why before anything downloads.
## Y on the shelf opens Updates: Homebrew Shelf looks on its GitHub Releases page
## once a day and, when you say so, updates itself (scripts/updater.gd).
## BoxedWord, a word game made for Homebrew Shelf, has its own cartridge at the end of
## the third shelf; its screens are in scripts/boxedword_ui.gd.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")
const HubClient = preload("res://scripts/hub_client.gd")
const Installer = preload("res://scripts/installer.gd")
const Bios = preload("res://scripts/bios.gd")
const Intro = preload("res://scripts/intro.gd")
const Patcher = preload("res://scripts/patcher.gd")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const FloppySound = preload("res://scripts/floppy_sound.gd")
const Qr = preload("res://scripts/qr.gd")
const Updater = preload("res://scripts/updater.gd")
const SelfListing = preload("res://scripts/self_listing.gd")
const BoxedWordUI = preload("res://scripts/boxedword_ui.gd")

const GOOD := UiTheme.AVOCADO
const BAD := Color("ef6a4a")

const HEADER_H := 118
const STRIPE_H := 28
const FOOTER_H := 78
const CART_SIZE := Vector2(300, 272)
const DET_TV := Vector2(860, 620)          ## the TV on a game's page; messages go under it
const DET_GAP := 14
const HOME_TAG := "Free homebrew games, downloaded straight from their makers."
const CART_LIFT := 18.0
const LIST_HINTS := [["D-pad", "Choose"], ["A", "Details"], ["LB RB", "Page"], ["Y", "Sort"], ["X", "Filter"], ["B", "Back"]]

var hub: Node
var installer: Node
var updater: Node
var _screens := {}
var _screen := ""

# the console's case: header plate and footer hints
var _plate_label: Label
var _hint_row: HBoxContainer
# home: the shelf
var _carts := {}            # each console, "patches" and "installed" -> {button, count, mine}
var _counts := {}
var _home_key := "GB"
# list
var platform := "GB"
var page := 1
var page_total := 1
var results := 0
var by_title := false
var games_only := true          # leave out demos, tools and music
var entries: Array = []
var _list_title: Label
var _list_status: Label
var _list_page: Label
var _list_sort: Label
var _list_filter: Label
var _list_box: VBoxContainer
var _prev_tv: Dictionary
var _prev_info: VBoxContainer
var _focus_slug := ""
var _list_focus := 0
# detail
var entry: Dictionary = {}
var _det_tv: Dictionary
var _det_info: VBoxContainer
var _det_install: Button
var _det_back: Button
var _det_bar: ProgressBar
var _det_status: Label
var _fit_key := ""          # the message last fitted under the TV
var _det_desc: Label        # a game's description, cut short when the page wouldn't fit
var _det_desc_text := ""
var _home_tag: Label
# updates: Homebrew Shelf keeps itself up to date from GitHub (scripts/updater.gd)
var _upd_tv: Dictionary
var _upd_info: VBoxContainer
var _upd_bar: ProgressBar
var _upd_status: Label
var _upd_go: Button
var _upd_back: Button
var _upd_state := ""        # "" (not asked yet), "error", "latest", "ready", "done"
var _upd_error := ""
var _upd_busy := false
var _busy := false
# installed
var _inst_box: VBoxContainer
var _inst_status: Label
var _inst_info: VBoxContainer
var _inst_msg: Label
var _inst_focus := 0
var _armed := ""
# BIOS status, from Batocera's own check (run once, in the background)
var _bios_report := {}
var _bios_checked := false
var _bios_thread: Thread
# fan patches
var _patches: Array = []
var _pat_box: VBoxContainer
var _pat_status: Label
var _pat_info: VBoxContainer
var _pat_bar: ProgressBar
var _pat_msg: Label
var _pat_focus := 0
var _pat_armed := ""
var _pat_busy := false
var _pat_thread: Thread

var _sound_on := true
var _floppy := {}               # the drive sounds, made at start-up (floppy_sound.gd)
var _floppy_thread: Thread
var _sfx_drive: AudioStreamPlayer
var _sfx_once: AudioStreamPlayer
var _last_report := ""          # the report address shown after a failed download
var bw: Node                    # BoxedWord's screens (boxedword_ui.gd)


func _ready() -> void:
	theme = UiTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	hub = HubClient.new()
	add_child(hub)
	installer = Installer.new()
	installer.hub = hub
	add_child(installer)
	installer.progress.connect(_on_progress)
	installer.transfer.connect(_on_transfer)
	updater = Updater.new()
	updater.hub = hub
	add_child(updater)
	updater.progress.connect(_on_update_progress)
	updater.transfer.connect(func(done: int, total: int): _upd_tv.load.set_bytes(done, total))
	_sound_on = Settings.sound_on()
	_sfx_drive = AudioStreamPlayer.new()
	_sfx_drive.volume_db = -3.0
	add_child(_sfx_drive)
	_sfx_once = AudioStreamPlayer.new()
	_sfx_once.volume_db = -3.0
	add_child(_sfx_once)
	_floppy_thread = Thread.new()
	_floppy_thread.start(func(): _floppy_made.call_deferred(FloppySound.make()))
	_build_home()
	_build_list()
	_build_detail()
	_build_installed()
	_build_patches()
	_build_update()
	bw = BoxedWordUI.new()
	bw.main = self
	add_child(bw)
	bw.build()
	_build_case()
	show_home()
	var intro: Control = Intro.new()
	intro.first_launch = not Settings.notice_seen()
	add_child(intro)
	_load_counts()
	_start_bios_check()
	_check_updates(false)
	_list_self()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tour="):
			var tour: Script = load("res://tests/tour.gd")
			if tour:
				var n: Node = tour.new()
				n.set("out_dir", a.substr(7))
				n.set("main", self)
				add_child(n)


# --- the console's case: wood-grain header, stripes, footer, TV finish -------------------
func _build_case() -> void:
	var header := Control.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = HEADER_H
	add_child(header)
	var wood := UiTheme.wood(0.0, 0.0)
	wood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	header.add_child(wood)
	var shine := ColorRect.new()
	shine.color = Color(1, 0.85, 0.6, 0.18)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shine.offset_bottom = 3
	header.add_child(shine)
	var logo := UiTheme.logo("Homebrew Shelf", 62)
	logo.position = Vector2(76, (HEADER_H - logo.size.y) / 2.0)
	header.add_child(logo)
	var plate := UiTheme.chip("", Color("e6d3ab"), UiTheme.ESPRESSO, 28, 24, 8)
	plate.anchor_left = 1.0
	plate.anchor_right = 1.0
	plate.anchor_top = 0.5
	plate.anchor_bottom = 0.5
	plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	plate.grow_vertical = Control.GROW_DIRECTION_BOTH
	plate.offset_right = -80
	header.add_child(plate)
	_plate_label = plate.get_child(0)

	var band := UiTheme.stripes(UiTheme.SUNSET, STRIPE_H)
	band.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	band.offset_top = HEADER_H
	band.offset_bottom = HEADER_H + STRIPE_H
	add_child(band)

	var footer := ColorRect.new()
	footer.color = Color("100a06")
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -FOOTER_H
	add_child(footer)
	var edge := ColorRect.new()
	edge.color = UiTheme.BROWN
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	edge.offset_bottom = 3
	footer.add_child(edge)
	_hint_row = HBoxContainer.new()
	_hint_row.add_theme_constant_override("separation", 34)
	_hint_row.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_hint_row.offset_left = 80
	_hint_row.offset_top = 3
	_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_child(_hint_row)
	var credit := UiTheme.label("v%s  ·  Games from Homebrew Hub and GitHub" % Settings.VERSION, 22, UiTheme.DIM)
	credit.anchor_left = 1.0
	credit.anchor_right = 1.0
	credit.anchor_top = 0.5
	credit.anchor_bottom = 0.5
	credit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	credit.grow_vertical = Control.GROW_DIRECTION_BOTH
	credit.offset_right = -80
	footer.add_child(credit)

	add_child(UiTheme.crt_overlay())


## The plate in the header names where you are; the footer shows the buttons.
func _case(plate: String, hints: Array) -> void:
	_plate_label.text = plate
	_clear(_hint_row)
	for it in hints:
		_hint_row.add_child(UiTheme.hint(it[0], it[1]))


# --- shared helpers ------------------------------------------------------------------
func _screen_root(name: String) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 80)
	m.add_theme_constant_override("margin_right", 80)
	m.add_theme_constant_override("margin_top", HEADER_H + STRIPE_H + 26)
	m.add_theme_constant_override("margin_bottom", FOOTER_H + 22)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	_screens[name] = m
	return v


func _show(name: String) -> void:
	_screen = name
	for k in _screens:
		_screens[k].visible = k == name


func _wrap(text: String, size: int, color: Color = UiTheme.TEXT) -> Label:
	var l := UiTheme.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A column of text in a fixed frame, so it can never stretch the screen: however long
## its text gets, it keeps the width and height it is given, and anything that still
## doesn't fit is cut off at the frame's edge (a long description is cut short with
## " ..." first, so that rarely shows).
func _guarded(content: Control) -> ScrollContainer:
	var frame := ScrollContainer.new()
	frame.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	frame.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_child(content)
	return frame


static func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _texture(path: String) -> Texture2D:
	if path == "" or not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	return ImageTexture.create_from_image(img) if img and not img.is_empty() else null


## A little wood-grain TV: screenshots show on its screen.
func _make_tv(min_size: Vector2) -> Dictionary:
	var root := Control.new()
	root.custom_minimum_size = min_size
	var wood := UiTheme.wood(26.0, 7.0)
	wood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(wood)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 26)
	m.add_theme_constant_override("margin_top", 26)
	m.add_theme_constant_override("margin_bottom", 26)
	m.add_theme_constant_override("margin_right", 118)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(m)
	var screen := PanelContainer.new()
	screen.add_theme_stylebox_override("panel", UiTheme.box(Color("0b0705"), Color("1a0f08"), 8, 34, 22))
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(screen)
	var tex := TextureRect.new()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.add_child(tex)
	var msg := UiTheme.heading("", 30, UiTheme.DIM)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen.add_child(msg)
	var loading: Control = LoadingScreen.new()      # shown over the picture while a game downloads
	screen.add_child(loading)
	var deco := Control.new()
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.draw.connect(_draw_tv_knobs.bind(deco))
	root.add_child(deco)
	return {"root": root, "tex": tex, "msg": msg, "load": loading}


func _draw_tv_knobs(c: Control) -> void:
	var x := c.size.x - 60.0
	for i in 2:
		var at := Vector2(x, 72.0 + i * 92.0)
		c.draw_circle(at, 31, Color("1a0f08"))
		c.draw_circle(at, 27, Color("d9c7a3"))
		c.draw_circle(at, 19, Color("bba57d"))
		var a := -0.9 + i * 1.9
		c.draw_line(at, at + Vector2(cos(a), sin(a)) * 23, Color("3a2414"), 5)
	var y := 72.0 + 2 * 92.0 - 14.0
	while y < c.size.y - 40:
		c.draw_line(Vector2(x - 30, y), Vector2(x + 30, y), Color("1f1108"), 6)
		y += 14.0


func _tv_show(tv: Dictionary, tex: Texture2D, msg: String) -> void:
	tv.tex.texture = tex
	tv.msg.text = "" if tex else msg


# --- home: the shelf of cartridges ------------------------------------------------------
## The shelf wall: every shelf stands in it, and when they don't all fit on the screen
## it slides up and down to show the shelf of the chosen cartridge.
const WALL_PAD := 30.0          # room above a shelf for a chosen cartridge's glow
var _wall: Control              # the part of the wall that shows
var _shelves: VBoxContainer     # every shelf; slides up and down inside _wall
var _wall_rows: Array = []      # the cartridges on each shelf, top to bottom
var _wall_row := 0              # the shelf of the chosen cartridge
var _wall_top := 0.0            # how far the wall has slid up
var _wall_tween: Tween
var _more: Label                # "More shelves below" / "More shelves above"


func _build_home() -> void:
	var v := _screen_root("home")
	var top_line := HBoxContainer.new()
	v.add_child(top_line)
	_home_tag = UiTheme.label(HOME_TAG, 32, UiTheme.TAN)       # says when an update is ready
	_home_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(_home_tag)
	_more = UiTheme.label(" ", 26, UiTheme.TAN)                # "More shelves below"
	_more.size_flags_vertical = Control.SIZE_SHRINK_END
	top_line.add_child(_more)
	_wall = Control.new()
	_wall.clip_contents = true
	_wall.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_wall)
	_shelves = VBoxContainer.new()
	_shelves.add_theme_constant_override("separation", 0)
	_shelves.position.y = WALL_PAD
	_wall.add_child(_shelves)
	_wall.resized.connect(_on_wall_resized)
	# the consoles' shelves, with Fan patches and Installed games at the end of the first two,
	# and BoxedWord at the end of the third
	_wall_rows = []
	for r in Catalog.SHELVES.size():
		var keys: Array = (Catalog.SHELVES[r] as Array).duplicate()
		var row := _shelf(_shelves)
		for p in keys:
			row.add_child(_make_cart(p, Catalog.NAMES[p], UiTheme.SUNSET, open_list.bind(p)))
		if r == 0:
			row.add_child(_make_cart("patches", "Fan patches", UiTheme.PLUM, show_patches))
			keys.append("patches")
		elif r == 1:
			row.add_child(_make_cart("installed", "Installed games", UiTheme.MEADOW, show_installed))
			keys.append("installed")
		elif r == 2:
			row.add_child(_make_cart("boxedword", "BoxedWord", UiTheme.OAK, show_boxedword))
			keys.append("boxedword")
		_wall_rows.append(keys)
		for k in keys:
			(_carts[k].button as Button).focus_entered.connect(_scroll_wall.bind(r))
	_link_carts(_wall_rows)
	v.add_child(_wrap(Intro.DISCLAIMER, 24, UiTheme.CREAM))


func _on_wall_resized() -> void:
	_shelves.size.x = _wall.size.x
	_scroll_wall(_wall_row, false)


## Slide the wall just enough to show the whole of this shelf (glow included).
func _scroll_wall(row: int, animate: bool = true) -> void:
	_wall_row = row
	var view := _wall.size.y
	if view <= 0.0 or row >= _shelves.get_child_count():
		return
	var top := 0.0
	for i in row:
		top += (_shelves.get_child(i) as Control).size.y
	var bottom := top + (_shelves.get_child(row) as Control).size.y + WALL_PAD
	var most := maxf(0.0, _shelves.size.y + WALL_PAD - view)
	var o := _wall_top
	if top < o:
		o = top
	elif bottom > o + view:
		o = bottom - view
	_wall_top = clampf(o, 0.0, most)
	if _wall_tween:
		_wall_tween.kill()
	if animate:
		_wall_tween = _shelves.create_tween()
		_wall_tween.tween_property(_shelves, "position:y", WALL_PAD - _wall_top, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_shelves.position.y = WALL_PAD - _wall_top
	if most <= 0.0:
		_more.text = " "
	else:
		_more.text = "\u25BC  More shelves below" if _wall_top < most else "\u25B2  More shelves above"


## The D-pad moves between cartridges like a grid, and stops at the edges. Up and down
## go to the nearest cartridge on the next shelf: the shelves are centred, so a short
## shelf's cartridges stand under the middle of a long one. (Godot's own guess can pick
## a cartridge on the same shelf, because the chosen one is raised.)
func _link_carts(rows: Array) -> void:
	for r in rows.size():
		var row: Array = rows[r]
		for c in row.size():
			var b: Button = _carts[row[c]].button
			var up: Button = _nearest_cart(rows[r - 1], row.size(), c) if r > 0 else b
			var down: Button = _nearest_cart(rows[r + 1], row.size(), c) if r < rows.size() - 1 else b
			b.focus_neighbor_top = b.get_path_to(up)
			b.focus_neighbor_bottom = b.get_path_to(down)
			b.focus_neighbor_left = b.get_path_to(_carts[row[c - 1]].button if c > 0 else b)
			b.focus_neighbor_right = b.get_path_to(_carts[row[c + 1]].button if c < row.size() - 1 else b)


## The cartridge on another shelf that stands nearest to cartridge c of a shelf of n.
func _nearest_cart(other: Array, n: int, c: int) -> Button:
	var x := c - (n - 1) / 2.0
	var mid := (other.size() - 1) / 2.0
	var best := 0
	for i in other.size():
		if absf(i - mid - x) < absf(best - mid - x):
			best = i
	return _carts[other[best]].button


## One wooden shelf; returns the row its cartridges stand in.
func _shelf(parent: Control) -> HBoxContainer:
	var shelf := VBoxContainer.new()
	shelf.add_theme_constant_override("separation", 0)
	parent.add_child(shelf)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	shelf.add_child(row)
	var plank := UiTheme.wood(0.0, 3.0 + parent.get_child_count())
	plank.custom_minimum_size = Vector2(0, 30)
	shelf.add_child(plank)
	var shine := ColorRect.new()
	shine.color = Color(1, 0.85, 0.6, 0.22)
	shine.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shine.offset_bottom = 3
	plank.add_child(shine)
	var lip := ColorRect.new()
	lip.color = Color("2a160b")
	lip.custom_minimum_size = Vector2(0, 12)
	shelf.add_child(lip)
	return row


## One cartridge on the shelf. It rises and glows when it has the focus.
func _make_cart(key: String, title: String, colors: Array, action: Callable) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(CART_SIZE.x, CART_SIZE.y + CART_LIFT)
	var b := Button.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.position = Vector2(0, CART_LIFT)
	b.size = CART_SIZE
	b.pressed.connect(action)
	b.focus_entered.connect(_lift.bind(b, true))
	b.focus_exited.connect(_lift.bind(b, false))
	b.draw.connect(_draw_cart.bind(b))
	holder.add_child(b)

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.CREAM, Color("cdb58a"), 2, 8, 0))
	card.position = Vector2(22, 60)
	card.size = Vector2(CART_SIZE.x - 44, CART_SIZE.y - 60 - 34)
	b.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(cv)
	cv.add_child(UiTheme.stripes(colors, 22))
	var inner := MarginContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		inner.add_theme_constant_override("margin_" + side, 12)
	cv.add_child(inner)
	var iv := VBoxContainer.new()
	iv.alignment = BoxContainer.ALIGNMENT_CENTER
	iv.add_theme_constant_override("separation", 2)
	iv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(iv)
	var name_l := UiTheme.heading(title, 32, UiTheme.ESPRESSO)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(name_l)
	var count := UiTheme.label("", 24, UiTheme.BROWN)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	iv.add_child(count)
	var mine := UiTheme.label(" ", 22, Color("5d6b1f"))
	mine.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	iv.add_child(mine)
	_carts[key] = {"button": b, "count": count, "mine": mine}
	return holder


func _lift(b: Button, up: bool) -> void:
	if b.has_meta("tween"):
		(b.get_meta("tween") as Tween).kill()
	var tw := b.create_tween()
	tw.tween_property(b, "position:y", 0.0 if up else CART_LIFT, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.set_meta("tween", tw)


func _draw_cart(b: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2b2623")
	sb.corner_radius_top_left = 22
	sb.corner_radius_top_right = 22
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.set_border_width_all(3)
	sb.border_color = Color("453c37")
	sb.anti_aliasing = true
	if b.has_focus():
		sb.border_color = UiTheme.ORANGE
		sb.set_border_width_all(5)
		sb.shadow_color = Color(UiTheme.ORANGE, 0.5)
		sb.shadow_size = 26
	b.draw_style_box(sb, Rect2(Vector2.ZERO, b.size))
	for i in 4:                                    # the grip ridges
		var y := 16.0 + i * 9.0
		b.draw_line(Vector2(44, y), Vector2(b.size.x - 44, y), Color("161311"), 3.0)
		b.draw_line(Vector2(44, y + 2.5), Vector2(b.size.x - 44, y + 2.5), Color("4a413b"), 1.0)
	b.draw_rect(Rect2(28, b.size.y - 22, b.size.x - 56, 10), Color("191614"))


func _refresh_home() -> void:
	for p in Catalog.PLATFORMS:
		var c = _counts.get(p, null)
		_carts[p].count.text = "loading ..." if c == null else ("offline" if int(c) < 0 else "%d game%s" % [int(c), "" if int(c) == 1 else "s"])
		var mine: int = installer.count_for(Catalog.PLATFORM_SYSTEM[p])
		_carts[p].mine.text = ("%d installed" % mine) if mine > 0 else " "
	var n: int = installer.installed().size()
	_carts["installed"].count.text = "%d game%s" % [n, "" if n == 1 else "s"]
	var np := Patcher.patch_files(Settings.patches_dir()).size()
	_carts["patches"].count.text = ("%d patch%s" % [np, "" if np == 1 else "es"]) if np > 0 else "Your own patches"
	var made: int = installer.patch_count()
	_carts["patches"].mine.text = ("%d made" % made) if made > 0 else " "
	_carts["boxedword"].count.text = "Word game"
	_carts["boxedword"].mine.text = bw.streak_text()


func _home_hints() -> Array:
	return [["D-pad", "Choose"], ["A", "Open"], ["X", "Sound: on" if _sound_on else "Sound: off"],
		["Y", "Update ready!" if updater.available() and _upd_state != "done" else "Updates"], ["Select + Start", "Quit"]]


## BoxedWord's menu.
func show_boxedword() -> void:
	_home_key = "boxedword"
	bw.show_menu()


func show_home() -> void:
	_show("home")
	_case("THE SHELF", _home_hints())
	_refresh_home()
	(_carts.get(_home_key, _carts["GB"]).button as Button).grab_focus.call_deferred()


# --- BIOS status ---------------------------------------------------------------------
## Run Batocera's BIOS check once, off the main thread (it reads every BIOS file).
func _start_bios_check() -> void:
	var cmd := Settings.bios_command()
	if cmd == "":
		return
	_bios_thread = Thread.new()
	_bios_thread.start(func():
		var out := []
		OS.execute(cmd, [], out, true)
		_bios_done.call_deferred("\n".join(out)))


func _bios_done(report: String) -> void:
	_bios_thread.wait_to_finish()
	_bios_report = Bios.parse(report)
	_bios_checked = true
	if _screen == "list" and not entries.is_empty():
		_set_list_status()
	elif _screen == "detail" and not _busy:
		_refresh_detail()


func _exit_tree() -> void:
	if _bios_thread != null and _bios_thread.is_started():
		_bios_thread.wait_to_finish()
	if _floppy_thread != null and _floppy_thread.is_started():
		_floppy_thread.wait_to_finish()
	if _pat_thread != null and _pat_thread.is_started():
		_pat_thread.wait_to_finish()


## {text, level} for a console's BIOS ("" text when there is nothing to say yet).
func _bios_for(p: String) -> Dictionary:
	return Bios.status(str(Catalog.PLATFORM_SYSTEM.get(p, "")), _bios_report, _bios_checked)


func _bios_colour(level: String) -> Color:
	return GOOD if level == "ok" else (UiTheme.MUSTARD if level == "note" else BAD)


func _load_counts() -> void:
	_counts = await hub.counts()
	_refresh_home()


# --- list: one console's games ------------------------------------------------------------
func _build_list() -> void:
	var v := _screen_root("list")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	_list_title = UiTheme.heading("", 56, UiTheme.CREAM)
	top.add_child(_list_title)
	_list_status = UiTheme.label("", 26, UiTheme.TAN)       # game count, loading or an error
	_list_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_list_status.clip_text = true
	top.add_child(_list_status)
	var page_chip := UiTheme.chip("", UiTheme.CREAM, UiTheme.ESPRESSO, 24)
	page_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(page_chip)
	_list_page = page_chip.get_child(0)
	var sort_chip := UiTheme.chip("", UiTheme.MUSTARD, UiTheme.ESPRESSO, 24)
	sort_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(sort_chip)
	_list_sort = sort_chip.get_child(0)
	var filter_chip := UiTheme.chip("", UiTheme.AVOCADO, UiTheme.ESPRESSO, 24)
	filter_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(filter_chip)
	_list_filter = filter_chip.get_child(0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 8)
	_list_box.custom_minimum_size = Vector2(920, 0)
	row.add_child(_list_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	row.add_child(right)
	_prev_tv = _make_tv(Vector2(0, 460))
	right.add_child(_prev_tv.root)
	_prev_info = VBoxContainer.new()
	_prev_info.add_theme_constant_override("separation", 4)
	right.add_child(_guarded(_prev_info))


func open_list(p: String) -> void:
	if platform != p:
		page = 1
		_list_focus = 0
	platform = p
	_home_key = p
	_show("list")
	_case(Catalog.NAMES[platform].to_upper(), LIST_HINTS)
	await _load_page()


func _load_page() -> void:
	_list_title.text = Catalog.NAMES[platform]
	_list_status.text = "Loading page %d ..." % page
	_list_status.add_theme_color_override("font_color", UiTheme.TAN)
	_list_sort.text = "A TO Z" if by_title else "NEWEST FIRST"
	_list_filter.text = "GAMES ONLY" if games_only else "EVERYTHING"
	_clear(_list_box)
	_clear(_prev_info)
	_tv_show(_prev_tv, null, "TUNING IN ...")
	var r: Dictionary = await hub.search(platform, page, by_title, games_only)
	if not r.ok:
		_list_status.text = r.error + "  Press A to try again."
		_list_status.add_theme_color_override("font_color", BAD)
		_tv_show(_prev_tv, null, "NO SIGNAL")
		var retry := Button.new()
		retry.text = "Try again"
		retry.pressed.connect(_load_page)
		_list_box.add_child(retry)
		retry.grab_focus.call_deferred()
		return
	entries = r.entries
	results = r.results
	page_total = maxi(1, r.page_total)
	page = clampi(r.page_current, 1, page_total)
	_set_list_status()
	_list_page.text = "PAGE %d / %d" % [page, page_total]
	for i in entries.size():
		var e: Dictionary = entries[i]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 28)
		b.clip_text = true
		b.text = str(e.get("title", "?"))
		if installer.is_installed(str(e.get("slug", ""))):
			var badge := UiTheme.chip("INSTALLED", UiTheme.AVOCADO, UiTheme.ESPRESSO, 18, 10, 2)
			badge.anchor_left = 1.0
			badge.anchor_right = 1.0
			badge.anchor_top = 0.5
			badge.anchor_bottom = 0.5
			badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			badge.grow_vertical = Control.GROW_DIRECTION_BOTH
			badge.offset_right = -16
			b.add_child(badge)
		b.focus_entered.connect(_preview.bind(i))
		b.pressed.connect(open_detail.bind(e))
		_list_box.add_child(b)
	if _list_box.get_child_count() > 0:
		(_list_box.get_child(clampi(_list_focus, 0, _list_box.get_child_count() - 1)) as Button).grab_focus.call_deferred()


## "249 games  ·  No BIOS needed"
func _set_list_status() -> void:
	var t := ("%d game%s" if games_only else "%d game%s, demos, tools and music") % [results, "" if results == 1 else "s"]
	var bios := _bios_for(platform)
	if str(bios.text) != "":
		t += "  ·  " + str(bios.text)
	_list_status.text = t
	_list_status.add_theme_color_override("font_color", UiTheme.TAN if bios.level == "ok" else _bios_colour(bios.level))


func _preview(i: int) -> void:
	_list_focus = i
	var e: Dictionary = entries[i]
	_focus_slug = str(e.get("slug", ""))
	_clear(_prev_info)
	var t := _wrap(str(e.get("title", "")), 34, UiTheme.CREAM)
	t.add_theme_font_override("font", UiTheme.DISPLAY_FONT)
	_prev_info.add_child(t)
	_prev_info.add_child(_wrap("By " + Catalog.developer_text(e), 26, UiTheme.MUSTARD))
	if Catalog.tags_text(e) != "":
		_prev_info.add_child(_wrap(Catalog.tags_text(e), 22, UiTheme.TAN))
	_prev_info.add_child(_wrap("Licence: " + Catalog.licence_text(e), 22, UiTheme.TAN))
	if installer.is_installed(_focus_slug):
		_prev_info.add_child(UiTheme.label("Installed", 22, GOOD))
	elif Catalog.pick_rom(e).is_empty() or Catalog.target_for(e, Catalog.pick_rom(e)).is_empty():
		_prev_info.add_child(UiTheme.label("No file Batocera can run", 22, BAD))
	_tv_show(_prev_tv, null, "TUNING IN ...")
	var slug := _focus_slug
	await get_tree().create_timer(0.2).timeout          # don't fetch while scrolling fast
	if slug != _focus_slug or _screen != "list":
		return
	var path: String = await hub.screenshot(e)
	if slug == _focus_slug:
		_tv_show(_prev_tv, _texture(path), "NO PICTURE")


# --- detail: one game -----------------------------------------------------------------
## A page with the TV on the left (the download bar and messages under it) and
## information on the right. {tv, bar, status, info, right}
func _tv_page(v: VBoxContainer) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	# left: the TV, with the download bar and messages under it
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", DET_GAP)
	row.add_child(left)
	var tv := _make_tv(DET_TV)
	tv.root.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left.add_child(tv.root)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 30)
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.visible = false
	left.add_child(bar)
	var status := _wrap("", 28, UiTheme.TAN)
	left.add_child(status)
	# right: about it, then the buttons
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_guarded(info))
	return {"tv": tv, "bar": bar, "status": status, "info": info, "right": right}


func _build_detail() -> void:
	var v := _screen_root("detail")
	var page := _tv_page(v)
	_det_tv = page.tv
	_det_bar = page.bar
	_det_status = page.status
	_det_info = page.info
	var right: VBoxContainer = page.right
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	right.add_child(buttons)
	_det_install = Button.new()
	_det_install.custom_minimum_size = Vector2(380, 80)
	_det_install.add_theme_font_size_override("font_size", 36)
	_det_install.pressed.connect(_install_or_remove)
	buttons.add_child(_det_install)
	_det_back = Button.new()
	_det_back.text = "Back"
	_det_back.custom_minimum_size = Vector2(220, 80)
	_det_back.add_theme_font_size_override("font_size", 36)
	_det_back.pressed.connect(_back)
	buttons.add_child(_det_back)


func open_detail(e: Dictionary) -> void:
	entry = e
	_show("detail")
	_det_tv.load.stop()
	_last_report = ""
	_case(Catalog.NAMES.get(str(e.get("platform", "")), "GAME").to_upper(), [["D-pad", "Choose"], ["A", "OK"], ["B", "Back"]])
	_det_bar.visible = false
	_det_status.text = ""
	_refresh_detail()
	_det_install.grab_focus.call_deferred()
	_tv_show(_det_tv, null, "TUNING IN ...")
	var slug := str(e.get("slug", ""))
	var path: String = await hub.screenshot(e)
	if _screen == "detail" and str(entry.get("slug", "")) == slug:
		_tv_show(_det_tv, _texture(path), "NO PICTURE")


func _refresh_detail() -> void:
	_clear(_det_info)
	var e := entry
	var t := _wrap(str(e.get("title", "")), 54, UiTheme.CREAM)
	t.add_theme_font_override("font", UiTheme.DISPLAY_FONT)
	_det_info.add_child(t)
	_det_info.add_child(_wrap("By " + Catalog.developer_text(e), 30, UiTheme.MUSTARD))
	var meta := PackedStringArray([Catalog.NAMES.get(str(e.get("platform", "")), str(e.get("platform", "")))])
	if str(e.get("date", "")) != "":
		meta.append(str(e.date))
	if Catalog.tags_text(e) != "":
		meta.append(Catalog.tags_text(e))
	_det_info.add_child(_wrap("  ·  ".join(meta), 24, UiTheme.TAN))
	_det_info.add_child(_wrap("Licence: " + Catalog.licence_text(e), 26, UiTheme.ORANGE))
	var bios := _bios_for(str(e.get("platform", "")))
	if str(bios.text) != "":
		_det_info.add_child(_wrap(str(bios.text), 24, _bios_colour(bios.level)))
	var desc := str(e.get("description", "")).strip_edges()
	_det_desc = null
	_det_desc_text = desc
	if desc != "":
		_det_desc = _wrap(_shorten(desc, 420), 26, UiTheme.CREAM)
		_det_info.add_child(_det_desc)
	if str(e.get("website", "")) != "":
		_det_info.add_child(_wrap("Website: " + str(e.website), 22, UiTheme.TAN))
	_det_info.add_child(_wrap(Catalog.source_line(e), 22, UiTheme.DIM))
	_det_info.add_child(_wrap(Catalog.disclaimer(e), 22, UiTheme.TAN))
	var file := Catalog.pick_rom(e)
	var target := Catalog.target_for(e, file) if not file.is_empty() else {}
	var slug := str(e.get("slug", ""))
	if installer.is_installed(slug):
		_det_install.text = "Uninstall"
		_det_install.disabled = false
	elif target.is_empty():
		_det_install.text = "Can't install"
		_det_install.disabled = true
		_det_status.text = "This entry has no game file Batocera can run."
	else:
		_det_install.text = "Install"
		_det_install.disabled = false
		_det_info.add_child(_wrap("Installs to %s" % Settings.roms_root().path_join(target.system), 22, UiTheme.DIM))


## Long descriptions are cut at a word, so the credit and the disclaimer always fit.
## (Batocera's game list gets the whole description.)
static func _shorten(text: String, limit: int) -> String:
	if text.length() <= limit:
		return text
	var cut := text.substr(0, limit)
	var space := cut.rfind(" ")
	return (cut.substr(0, space) if space > limit / 2 else cut).strip_edges() + " ..."


## The message under the TV after an install. Only the first one names the console:
## the second has no gap for it (giving it one anyway wrote an error to the log).
static func installed_text(registered: bool, platform: String) -> String:
	if registered:
		return "Installed! Find it under %s in Batocera." % Catalog.NAMES.get(platform, "its console")
	return "Installed. Batocera will list it after Game Settings > Update Gamelists."


func _install_or_remove() -> void:
	if _busy:
		return
	_busy = true
	_det_install.disabled = true
	_det_back.disabled = true
	var slug := str(entry.get("slug", ""))
	var r: Dictionary
	if installer.is_installed(slug):
		_det_status.text = "Removing ..."
		r = await installer.uninstall(slug)
		_det_status.text = "Removed." if r.ok else r.error
	elif installer.precheck(entry) != "":
		# Can't be installed (no space, or a copy already put there another way, ...):
		# say why, and leave the game's picture on the TV.
		r = {"ok": false, "error": installer.precheck(entry)}
		_det_status.text = r.error
	else:
		_det_bar.visible = true
		_det_bar.value = 0.0
		var screen: Control = _det_tv.load
		screen.start(str(entry.get("title", "")))
		_drive_start()
		r = await installer.install(entry)
		if r.ok:
			await screen.finish()                  # the loading screen catches up, says READY
			_drive_stop()
			screen.stop()
			_det_status.text = installed_text(r.registered, str(entry.get("platform", "")))
		else:
			screen.fail()
			_drive_stop()
			_det_status.text = r.error
			if r.get("report", false):
				await get_tree().create_timer(1.0).timeout
				_show_report(str(r.error))
	_det_status.add_theme_color_override("font_color", GOOD if r.ok else BAD)
	_det_bar.visible = false
	_busy = false
	_det_back.disabled = false
	_refresh_detail()
	_det_install.grab_focus.call_deferred()


## The download looks broken: a QR code on the TV opens the report form on a phone,
## already filled in. Nothing is sent by Homebrew Shelf.
func _show_report(error: String) -> void:
	if _screen != "detail":
		return
	_last_report = Catalog.report_url(entry, error, Settings.VERSION)
	var code := Qr.encode(_last_report, Qr.ECL_M)
	if not code.ok:
		return
	_det_tv.load.show_report(code, "BROKEN DOWNLOAD?\nSCAN TO REPORT IT")
	_det_status.text = "%s\nScan the code on the TV to report it, or visit github.com/yiddifliddo/homebrew-shelf/issues." % error


## The message under a game's TV is 28 px, and only gets smaller when a long one
## wouldn't otherwise fit above the footer (so the buttons always stay in view).
func _process(_delta: float) -> void:
	var status: Label = _det_status if _screen == "detail" else (_upd_status if _screen == "update" else null)
	if status:
		var bar: ProgressBar = _det_bar if _screen == "detail" else _upd_bar
		var key := "%s|%s|%s|%d" % [_screen, status.text, bar.visible, int(get_viewport_rect().size.y)]
		if key != _fit_key:
			_fit_key = key
			_fit_status(status, bar)
	if _screen == "detail":
		_fit_detail()


## A long description is cut short (ending " ...") just enough that a game's details fit
## in their frame above Install and Back. The full description still goes into
## Batocera's game list.
func _fit_detail() -> void:
	var frame := _det_info.get_parent() as Control
	var over: float = _det_info.get_combined_minimum_size().y - frame.size.y
	if over <= 0.5 or _det_desc == null or not is_instance_valid(_det_desc) or not _det_desc.visible:
		return
	var lines := maxi(1, _det_desc.get_line_count())
	var line_h := maxf(1.0, _det_desc.get_line_height() + _det_desc.get_theme_constant("line_spacing"))
	var keep := lines - ceili(over / line_h)
	if keep < 1:
		_det_desc.visible = false
		return
	var limit := int(_det_desc.text.length() * float(keep) / lines) - 4
	if limit < 20:
		_det_desc.visible = false
		return
	_det_desc.text = _shorten(_det_desc_text, limit)


func _fit_status(status: Label, bar: ProgressBar) -> void:
	var room := get_viewport_rect().size.y - (HEADER_H + STRIPE_H + 26) - (FOOTER_H + 22) - DET_TV.y - DET_GAP
	if bar.visible:
		room -= bar.custom_minimum_size.y + DET_GAP
	for fs in [28, 26, 24, 22, 20]:
		status.add_theme_font_size_override("font_size", fs)
		if status.get_minimum_size().y <= room:
			return


func _on_transfer(done: int, total: int) -> void:
	if _screen == "detail":
		_det_tv.load.set_bytes(done, total)


# --- sound: a floppy drive while a game downloads ----------------------------------------
func _floppy_made(sounds: Dictionary) -> void:
	_floppy_thread.wait_to_finish()
	_floppy = sounds


func _drive_start() -> void:
	if _sound_on and _floppy.has("start"):
		_sfx_drive.stream = _floppy.start
		_sfx_drive.play()


func _drive_stop() -> void:
	if _sfx_drive.playing:
		_sfx_drive.stop()
		if _floppy.has("stop"):
			_sfx_once.stream = _floppy.stop
			_sfx_once.play()


func _toggle_sound() -> void:
	_sound_on = not _sound_on
	Settings.set_sound_on(_sound_on)
	if _sound_on and _floppy.has("click"):
		_sfx_once.stream = _floppy.click
		_sfx_once.play()
	show_home()


func _on_progress(text: String, fraction: float) -> void:
	var label := _pat_msg if _screen == "patches" else _det_status
	var bar := _pat_bar if _screen == "patches" else _det_bar
	label.text = text
	label.add_theme_color_override("font_color", UiTheme.TAN)
	bar.value = fraction


# --- updates: Homebrew Shelf keeps itself up to date from its GitHub Releases -----------
func _build_update() -> void:
	var v := _screen_root("update")
	var page := _tv_page(v)
	_upd_tv = page.tv
	_upd_bar = page.bar
	_upd_status = page.status
	_upd_info = page.info
	var right: VBoxContainer = page.right
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	right.add_child(buttons)
	_upd_go = Button.new()
	_upd_go.custom_minimum_size = Vector2(380, 80)
	_upd_go.add_theme_font_size_override("font_size", 36)
	_upd_go.pressed.connect(_update_pressed)
	buttons.add_child(_upd_go)
	_upd_back = Button.new()
	_upd_back.text = "Back"
	_upd_back.custom_minimum_size = Vector2(220, 80)
	_upd_back.add_theme_font_size_override("font_size", 36)
	_upd_back.pressed.connect(_back)
	buttons.add_child(_upd_back)


func show_update() -> void:
	_show("update")
	_case("UPDATES", [["D-pad", "Choose"], ["A", "OK"], ["B", "Back"]])
	_upd_tv.load.stop()
	_upd_bar.visible = false
	if not _upd_busy:
		_upd_status.text = _upd_error
		_upd_status.add_theme_color_override("font_color", BAD)
	_refresh_update()
	_upd_go.grab_focus.call_deferred()


func _refresh_update() -> void:
	_clear(_upd_info)
	var latest: Dictionary = updater.latest
	var ver := str(latest.get("version", ""))
	_upd_info.add_child(UiTheme.heading("Homebrew Shelf", 56, UiTheme.CREAM))
	_upd_info.add_child(UiTheme.label("You have v%s." % Settings.VERSION, 30, UiTheme.TAN))
	var tv_text := "V%s" % Settings.VERSION
	match _upd_state:
		"ready":
			_upd_info.add_child(_wrap("v%s is on GitHub%s." % [ver, (" (%s)" % latest.date) if str(latest.get("date", "")) != "" else ""], 30, UiTheme.ORANGE))
			if str(latest.get("notes", "")) != "":
				_upd_info.add_child(UiTheme.label("What's new", 28, UiTheme.CREAM))
				_upd_info.add_child(_wrap(str(latest.notes), 24, UiTheme.TEXT))
			_upd_go.text = "Update now"
			tv_text = "NEW: V%s" % ver
		"done":
			_upd_info.add_child(_wrap("v%s is installed. %s" % [ver,
				"Restart Homebrew Shelf to use it." if Updater.can_restart() else "Quit, then open Homebrew Shelf again from Ports to use it."], 30, GOOD))
			_upd_go.text = "Restart" if Updater.can_restart() else "Quit"
			tv_text = "V%s\nREADY" % ver
		"latest":
			_upd_info.add_child(_wrap("This is the newest version.", 30, GOOD))
			_upd_go.text = "Check again"
			tv_text = "V%s\nUP TO DATE" % Settings.VERSION
		_:
			_upd_info.add_child(_wrap("Homebrew Shelf looks on GitHub for a newer version of itself once a day.", 26, UiTheme.TAN))
			_upd_go.text = "Check now"
	if _upd_busy and _upd_state != "ready":
		_upd_go.text = "Checking ..."
	_upd_info.add_child(_wrap("Updates come from %s and are only used if their SHA-256 fingerprint matches. Only Homebrew Shelf's own files are replaced: your settings, games and saves are kept." % Updater.RELEASES_PAGE, 22, UiTheme.DIM))
	_upd_info.add_child(_wrap("Looking for updates asks GitHub for the newest version number. Nothing about you or your games is sent.", 22, UiTheme.DIM))
	if not _upd_tv.load.visible:
		_tv_show(_upd_tv, null, tv_text)


func _update_pressed() -> void:
	if _upd_busy:
		return
	match _upd_state:
		"done":
			get_tree().quit(Updater.RESTART_CODE if Updater.can_restart() else 0)
		"ready":
			await _apply_update()
		_:
			await _check_updates(true)


## Ask GitHub for the newest release: once a day at start, or now when asked.
## Homebrew Shelf's own entry in Batocera's Ports list: its cover, logo and description,
## once per version (see self_listing.gd). Nothing is shown; it tries again next start.
func _list_self() -> void:
	var r: Dictionary = await SelfListing.run(installer._es_send)
	print("Ports list: %s" % ("Homebrew Shelf added with its preview picture, box art and logo" if r.done else r.why))


func _check_updates(force: bool) -> void:
	if _upd_busy:
		return
	_upd_busy = true
	if _screen == "update":
		_upd_status.text = "Asking GitHub for the newest version ..."
		_upd_status.add_theme_color_override("font_color", UiTheme.TAN)
		_upd_go.disabled = true
		_refresh_update()
	var r: Dictionary = await updater.check(force)
	_upd_busy = false
	_upd_error = "" if r.ok else str(r.error)
	if r.ok:
		_upd_state = "ready" if updater.available() else "latest"
	elif _upd_state != "ready":
		_upd_state = "error"
	_upd_go.disabled = false
	_refresh_home_note()
	if _screen == "update":
		_upd_status.text = _upd_error
		_upd_status.add_theme_color_override("font_color", BAD)
		_refresh_update()
		_upd_go.grab_focus.call_deferred()


func _apply_update() -> void:
	var why: String = updater.precheck()
	if why != "":
		_upd_status.text = why                     # nothing starts; the TV stays as it is
		_upd_status.add_theme_color_override("font_color", BAD)
		return
	_upd_busy = true
	_upd_go.disabled = true
	_upd_back.disabled = true
	_upd_bar.visible = true
	_upd_bar.value = 0.0
	var screen: Control = _upd_tv.load
	screen.start("Homebrew Shelf v%s" % str(updater.latest.version))
	_drive_start()
	var r: Dictionary = await updater.apply()
	if r.ok:
		await screen.finish()
		_drive_stop()
		screen.stop()
		_upd_state = "done"
		_upd_status.text = "Updated to v%s." % str(updater.latest.version)
	else:
		screen.fail()
		_drive_stop()
		_upd_status.text = r.error
	_upd_status.add_theme_color_override("font_color", GOOD if r.ok else BAD)
	_upd_bar.visible = false
	_upd_busy = false
	_upd_go.disabled = false
	_upd_back.disabled = false
	_refresh_update()
	_upd_go.grab_focus.call_deferred()


func _on_update_progress(text: String, fraction: float) -> void:
	_upd_status.text = text
	_upd_status.add_theme_color_override("font_color", UiTheme.TAN)
	_upd_bar.value = fraction


## The line at the top of the shelf says when a newer Homebrew Shelf is ready.
func _refresh_home_note() -> void:
	if updater.available() and _upd_state != "done":
		_home_tag.text = "Homebrew Shelf v%s is out! Press Y to see what's new." % str(updater.latest.version)
		_home_tag.add_theme_color_override("font_color", UiTheme.ORANGE)
	else:
		_home_tag.text = HOME_TAG
		_home_tag.add_theme_color_override("font_color", UiTheme.TAN)
	if _screen == "home":
		_case("THE SHELF", _home_hints())


# --- fan patches: your own patches for games you already own --------------------------
func _build_patches() -> void:
	var v := _screen_root("patches")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	top.add_child(UiTheme.heading("Fan patches", 56, UiTheme.CREAM))
	_pat_status = UiTheme.label("", 26, UiTheme.TAN)
	_pat_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pat_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_pat_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(920, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_pat_box = VBoxContainer.new()
	_pat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pat_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_pat_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	_pat_info = VBoxContainer.new()
	_pat_info.add_theme_constant_override("separation", 10)
	_pat_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_guarded(_pat_info))
	_pat_bar = ProgressBar.new()
	_pat_bar.custom_minimum_size = Vector2(0, 30)
	_pat_bar.max_value = 1.0
	_pat_bar.show_percentage = false
	_pat_bar.visible = false
	right.add_child(_pat_bar)
	_pat_msg = _wrap("", 24, UiTheme.TAN)
	right.add_child(_pat_msg)


func show_patches() -> void:
	_home_key = "patches"
	_show("patches")
	_case("FAN PATCHES", [["D-pad", "Choose"], ["A", "Make / Remove"], ["Y", "Look again"], ["B", "Back"]])
	_pat_msg.text = ""
	_scan_patches()


## Look through the patches folder, and your ROM folders for each patch's game, off the
## main thread (it reads the games whose size matches).
func _scan_patches() -> void:
	if _pat_busy:
		return
	_pat_busy = true
	_pat_armed = ""
	_clear(_pat_box)
	_clear(_pat_info)
	_pat_status.text = "Looking for your games ..."
	var dir := Settings.patches_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	if not FileAccess.file_exists(dir.path_join("README.txt")):
		var f := FileAccess.open(dir.path_join("README.txt"), FileAccess.WRITE)
		if f:
			f.store_string(Patcher.README)
			f.close()
	var roms := Settings.roms_root()
	_pat_thread = Thread.new()
	_pat_thread.start(func(): _patches_scanned.call_deferred(Patcher.scan(dir, roms)))


func _patches_scanned(list: Array) -> void:
	_pat_thread.wait_to_finish()
	_pat_busy = false
	_patches = list
	if _screen == "patches":
		_fill_patches()


func _fill_patches() -> void:
	_clear(_pat_box)
	_clear(_pat_info)
	if _patches.is_empty():
		_pat_status.text = "No patches yet"
		_pat_info.add_child(_wrap("Put BPS or UPS patch files (fan translations, fixes, improvements) for games you already own in the patches folder:", 28, UiTheme.CREAM))
		var dir := Settings.patches_dir()
		var where := dir
		if Settings.share_path(dir) != "":
			where = "%s over the network, or %s on the machine." % [Settings.share_path(dir), dir]
		_pat_info.add_child(_wrap(where, 26, UiTheme.MUSTARD))
		_pat_info.add_child(_wrap("Your game must be in its usual ROM folder, as a file or in a zip. Homebrew Shelf makes a separate patched copy with its own saves, and never changes your original. Then press Y to look again.", 24, UiTheme.TAN))
		_pat_info.add_child(_wrap("IPS patches can't be checked, so they aren't used. MSU-1 music patches aren't supported. Homebrew Shelf doesn't host or download games or patches.", 22, UiTheme.DIM))
		return
	var ready := _patches.filter(func(p): return p.kind == "ready" and not installer.is_installed(str(p.id))).size()
	var made := _patches.filter(func(p): return installer.is_installed(str(p.id))).size()
	_pat_status.text = "%d patch%s  ·  %d ready to make  ·  %d made" % [_patches.size(), "" if _patches.size() == 1 else "es", ready, made]
	for i in _patches.size():
		var p: Dictionary = _patches[i]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 26)
		b.clip_text = true
		b.text = str(p.name)
		var chip: Array = _patch_chip(p)
		var badge := UiTheme.chip(chip[0], chip[1], UiTheme.ESPRESSO, 18, 10, 2)
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.anchor_top = 0.5
		badge.anchor_bottom = 0.5
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BOTH
		badge.offset_right = -16
		b.add_child(badge)
		b.focus_entered.connect(_patch_preview.bind(i))
		b.pressed.connect(_patch_pressed.bind(i, b))
		_pat_box.add_child(b)
	(_pat_box.get_child(clampi(_pat_focus, 0, _pat_box.get_child_count() - 1)) as Button).grab_focus.call_deferred()


func _patch_chip(p: Dictionary) -> Array:
	if installer.is_installed(str(p.id)):
		return ["MADE", UiTheme.AVOCADO]
	match str(p.kind):
		"ready":
			return ["READY", UiTheme.MUSTARD]
		"nogame":
			return ["NO GAME", UiTheme.TAN]
		"damaged":
			return ["DAMAGED", BAD]
	return ["NOT SUPPORTED", BAD]


func _patch_preview(i: int) -> void:
	if i != _pat_focus:
		_pat_armed = ""
		_pat_msg.text = ""                          # the last message was about another patch
	_pat_focus = i
	_clear(_pat_info)
	var p: Dictionary = _patches[i]
	var t := _wrap(str(p.title), 40, UiTheme.CREAM)
	t.add_theme_font_override("font", UiTheme.DISPLAY_FONT)
	_pat_info.add_child(t)
	_pat_info.add_child(UiTheme.label("%s patch" % p.format, 24, UiTheme.TAN))
	var id := str(p.id)
	if installer.is_installed(id):
		var rec: Dictionary = installer.installed()[id]
		_pat_info.add_child(_wrap("Made: %s" % str(rec.rom).get_file(), 26, GOOD))
		_pat_info.add_child(_wrap("Find it under %s in Batocera. It has its own saves, and your original is untouched." % Catalog.system_name(str(rec.system)), 24, UiTheme.TAN))
	elif p.kind == "ready":
		var base := str(p.base.member) if str(p.base.member) != "" else str(p.base.path).get_file()
		_pat_info.add_child(_wrap("Patches your copy of %s (%s)." % [base, Catalog.system_name(str(p.base.system))], 26, UiTheme.MUSTARD))
		_pat_info.add_child(_wrap("Makes a separate copy: %s" % str(p.output).get_file(), 24, UiTheme.TAN))
		_pat_info.add_child(_wrap("It gets its own saves. Your original stays exactly as it is.", 22, UiTheme.DIM))
	else:
		_pat_info.add_child(_wrap(str(p.error), 26, UiTheme.MUSTARD if p.kind == "nogame" else BAD))
	var meta := str(p.get("metadata", ""))
	if meta != "" and not meta.begins_with("<"):
		_pat_info.add_child(_wrap(_shorten(meta, 240), 22, UiTheme.TAN))
	_pat_info.add_child(_wrap("Homebrew Shelf doesn't host games or patches. The patch belongs to its author, and the game to its creator / developer.", 22, UiTheme.TAN))


func _patch_pressed(i: int, b: Button) -> void:
	if _pat_busy:
		return
	var p: Dictionary = _patches[i]
	var id := str(p.id)
	var r: Dictionary
	if installer.is_installed(id):
		if _pat_armed != id:
			_pat_armed = id
			b.text = "Press A again to remove the patched copy"
			return
		_pat_armed = ""
		_pat_busy = true
		r = await installer.uninstall(id)
		_pat_busy = false
		_pat_msg.text = "The patched copy was removed. Your original is untouched." if r.ok else r.error
	elif p.kind == "ready":
		_pat_busy = true
		_pat_bar.visible = true
		_pat_bar.value = 0.1
		r = await installer.install_patch(p)
		_pat_bar.visible = false
		_pat_busy = false
		if r.ok:
			_pat_msg.text = ("Made! Find it under %s in Batocera." if r.registered
				else "Made. Batocera will list it after Game Settings > Update Gamelists.") % Catalog.system_name(str(p.base.system))
		else:
			_pat_msg.text = r.error
	else:
		_pat_msg.text = str(p.error)
		_pat_msg.add_theme_color_override("font_color", UiTheme.MUSTARD)
		return
	_pat_msg.add_theme_color_override("font_color", GOOD if r.ok else BAD)
	_fill_patches()


# --- installed games -------------------------------------------------------------------
func _build_installed() -> void:
	var v := _screen_root("installed")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	top.add_child(UiTheme.heading("Installed games", 56, UiTheme.CREAM))
	_inst_status = UiTheme.label("", 26, UiTheme.TAN)
	_inst_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inst_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_inst_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(920, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_inst_box = VBoxContainer.new()
	_inst_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inst_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_inst_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	_inst_info = VBoxContainer.new()
	_inst_info.add_theme_constant_override("separation", 8)
	_inst_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_guarded(_inst_info))
	_inst_msg = _wrap("", 24, UiTheme.TAN)
	right.add_child(_inst_msg)


func show_installed() -> void:
	_home_key = "installed"
	_show("installed")
	_case("INSTALLED GAMES", [["D-pad", "Choose"], ["A", "Remove (press twice)"], ["B", "Back"]])
	_armed = ""
	_inst_focus = 0
	_inst_msg.text = ""
	_fill_installed()


func _installed_slugs() -> Array:
	var all: Dictionary = installer.installed()
	var slugs := all.keys()
	slugs.sort_custom(func(a, b): return str(all[a].title).nocasecmp_to(str(all[b].title)) < 0)
	return slugs


func _fill_installed() -> void:
	_clear(_inst_box)
	_clear(_inst_info)
	var all: Dictionary = installer.installed()
	if all.is_empty():
		_inst_status.text = ""
		_inst_info.add_child(_wrap("Nothing installed yet. Pick a cartridge on the shelf.", 30, UiTheme.CREAM))
		_inst_info.add_child(_wrap("Every game Homebrew Shelf installs is listed here, with where its files went and how much space they use, so it can be removed cleanly.", 24, UiTheme.TAN))
		return
	var total := 0
	var missing := 0
	for slug in all:
		if installer.is_missing(slug):
			missing += 1
		for l in Installer.locations(all[slug]):
			if l.removes and l.size > 0:
				total += l.size
	_inst_status.text = "%d game%s  ·  %s in all%s" % [all.size(), "" if all.size() == 1 else "s",
		Installer.size_text(total), ("  ·  %d missing" % missing) if missing > 0 else ""]
	var slugs := _installed_slugs()
	for i in slugs.size():
		var slug: String = slugs[i]
		var e: Dictionary = all[slug]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 26)
		b.clip_text = true
		b.text = str(e.title)
		var badge: PanelContainer
		if installer.is_missing(slug):
			badge = UiTheme.chip("MISSING", BAD, UiTheme.ESPRESSO, 18, 10, 2)
		else:
			badge = UiTheme.chip(Catalog.system_name(str(e.system)).to_upper(), UiTheme.TAN, UiTheme.ESPRESSO, 18, 10, 2)
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.anchor_top = 0.5
		badge.anchor_bottom = 0.5
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BOTH
		badge.offset_right = -16
		b.add_child(badge)
		b.focus_entered.connect(_installed_preview.bind(slug, i))
		b.pressed.connect(_remove_installed.bind(slug, b))
		_inst_box.add_child(b)
	_inst_focus = clampi(_inst_focus, 0, _inst_box.get_child_count() - 1)    # stays put after a removal
	(_inst_box.get_child(_inst_focus) as Button).grab_focus.call_deferred()


## The focused game: where each of its files is, and how big.
func _installed_preview(slug: String, i: int) -> void:
	if i != _inst_focus:
		_armed = ""
		_inst_msg.text = ""
		if _inst_box.get_child_count() > _inst_focus:      # put back the other button's name
			var other := _inst_box.get_child(_inst_focus) as Button
			var slugs := _installed_slugs()
			if _inst_focus < slugs.size():
				other.text = str(installer.installed()[slugs[_inst_focus]].title)
	_inst_focus = i
	_clear(_inst_info)
	var e: Dictionary = installer.installed()[slug]
	var t := _wrap(str(e.title), 40, UiTheme.CREAM)
	t.add_theme_font_override("font", UiTheme.DISPLAY_FONT)
	_inst_info.add_child(t)
	var source := {"homebrew-hub": "from Homebrew Hub", "github": "from the GitHub list",
		"arduboy-collection": "from the Arduboy Collection", "tic80.com": "from tic80.com", "patch": "fan patch you made"}
	var when := _date_text(e.get("installed", ""))
	_inst_info.add_child(UiTheme.label("%s  ·  %s%s" % [Catalog.system_name(str(e.system)),
		source.get(str(e.get("source", "")), "installed"), ("  ·  " + when) if when != "" else ""], 24, UiTheme.TAN))
	var missing: bool = installer.is_missing(slug)
	if missing:
		_inst_info.add_child(_wrap("MISSING: the game's file isn't there any more. It may have been deleted or moved outside Homebrew Shelf. Press A twice to tidy it off this list.", 26, BAD))
	for l in Installer.locations(e):
		if str(l.path) == "":
			continue
		var head := "%s:  %s" % [l.what, Installer.size_text(l.size) if l.size >= 0 else "gone"]
		if l.files > 1:
			head += "  (%d files)" % l.files
		if not l.removes:
			head += "  ·  kept"
		_inst_info.add_child(UiTheme.label(head, 26, UiTheme.MUSTARD if l.size >= 0 else BAD))
		_inst_info.add_child(_wrap(str(l.path), 24, UiTheme.CREAM if l.size >= 0 else UiTheme.DIM))
	var share := Settings.share_path(str(e.get("rom", "")).get_base_dir())
	if share != "" and not missing:
		_inst_info.add_child(_wrap("From a PC on your network: " + share, 24, UiTheme.TAN))
	var note := "Removing it deletes the files above"
	if str(e.get("port_dir", "")) != "":
		note += ", and keeps any saves or settings the game made in its folder."
	elif str(e.get("source", "")) == "patch":
		note = "Removing it deletes only the patched copy. Your own game and the patch are kept."
	else:
		note += " and takes it off Batocera's list."
	_inst_info.add_child(_wrap(note, 22, UiTheme.TAN))


static func _date_text(v) -> String:
	if v is float or v is int:
		return Time.get_datetime_string_from_unix_time(int(v)).split("T")[0] if int(v) > 0 else ""
	return str(v).split("T")[0]


func _remove_installed(slug: String, b: Button) -> void:
	if _armed != slug:
		_armed = slug
		b.text = "Press A again to remove %s" % installer.installed()[slug].title
		return
	_armed = ""
	var e: Dictionary = installer.installed()[slug]
	var was_missing: bool = installer.is_missing(slug)
	var freed := 0
	for l in Installer.locations(e):
		if l.removes and l.size > 0:
			freed += l.size
	var r: Dictionary = await installer.uninstall(slug)
	_fill_installed()
	if not r.ok:
		_inst_msg.text = r.error
		_inst_msg.add_theme_color_override("font_color", BAD)
		return
	_inst_msg.add_theme_color_override("font_color", GOOD)
	if was_missing:
		_inst_msg.text = "%s is off the list. Its game file was already gone." % e.title
	else:
		_inst_msg.text = "Removed %s (%s freed)." % [e.title, Installer.size_text(freed)]


# --- navigation ---------------------------------------------------------------------------
func _back() -> void:
	match _screen:
		"detail":
			if _busy:
				return
			_show("list")
			_case(Catalog.NAMES[platform].to_upper(), LIST_HINTS)
			await _load_page()
		"list", "installed":
			show_home()
		"patches":
			if not _pat_busy:
				show_home()
		"update":
			if not _upd_busy:
				show_home()
		"bw_menu", "bw_game", "bw_options", "bw_help", "bw_library":
			bw.back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		if _screen != "home":
			get_viewport().set_input_as_handled()
			_back()
		return
	if _screen == "home" and event.is_action_pressed("filter"):
		get_viewport().set_input_as_handled()
		_toggle_sound()
		return
	if _screen == "home" and event.is_action_pressed("sort"):
		get_viewport().set_input_as_handled()
		show_update()
		return
	if _screen == "patches" and event.is_action_pressed("sort"):
		get_viewport().set_input_as_handled()
		_pat_msg.text = ""
		_scan_patches()
		return
	if _screen == "list":
		if event.is_action_pressed("page_next") and page < page_total:
			get_viewport().set_input_as_handled()
			page += 1
			_list_focus = 0
			_load_page()
		elif event.is_action_pressed("page_prev") and page > 1:
			get_viewport().set_input_as_handled()
			page -= 1
			_list_focus = 0
			_load_page()
		elif event.is_action_pressed("sort"):
			get_viewport().set_input_as_handled()
			by_title = not by_title
			page = 1
			_list_focus = 0
			_load_page()
		elif event.is_action_pressed("filter"):
			get_viewport().set_input_as_handled()
			games_only = not games_only
			page = 1
			_list_focus = 0
			_load_page()
