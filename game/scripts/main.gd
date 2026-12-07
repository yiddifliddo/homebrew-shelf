extends Control
## Homebrew Shelf v0.4.0 - the app, dressed as a 1970s wood-grain games console:
## two shelves of console cartridges, a console's games (10 a page) with the
## focused game showing on a little wood-grain TV, a game's details with
## Install / Uninstall, your fan patches, and the games you have installed.
## Controller-first: D-pad to move, A to choose, B to go back.
## It opens with a short start-up screen (scripts/intro.gd) that carries the disclaimer.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")
const HubClient = preload("res://scripts/hub_client.gd")
const Installer = preload("res://scripts/installer.gd")
const Bios = preload("res://scripts/bios.gd")
const Intro = preload("res://scripts/intro.gd")
const Patcher = preload("res://scripts/patcher.gd")

const GOOD := UiTheme.AVOCADO
const BAD := Color("ef6a4a")

const HEADER_H := 118
const STRIPE_H := 28
const FOOTER_H := 78
const CART_SIZE := Vector2(300, 272)
const CART_LIFT := 18.0
const LIST_HINTS := [["D-pad", "Choose"], ["A", "Details"], ["LB RB", "Page"], ["Y", "Sort"], ["X", "Filter"], ["B", "Back"]]

var hub: Node
var installer: Node
var _screens := {}
var _screen := ""

# the console's case: header plate and footer hints
var _plate_label: Label
var _hint_row: HBoxContainer
# home: the shelf
var _carts := {}            # "GB" ... "SMS" and "installed" -> {button, count, mine}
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
var _busy := false
# installed
var _inst_box: VBoxContainer
var _inst_status: Label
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
	_build_home()
	_build_list()
	_build_detail()
	_build_installed()
	_build_patches()
	_build_case()
	show_home()
	var intro: Control = Intro.new()
	intro.first_launch = not Settings.notice_seen()
	add_child(intro)
	_load_counts()
	_start_bios_check()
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
	var deco := Control.new()
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.draw.connect(_draw_tv_knobs.bind(deco))
	root.add_child(deco)
	return {"root": root, "tex": tex, "msg": msg}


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
func _build_home() -> void:
	var v := _screen_root("home")
	v.add_child(UiTheme.label("Free homebrew games, downloaded straight from their makers.", 32, UiTheme.TAN))
	# top shelf: Homebrew Hub's consoles; bottom shelf: the GitHub list's, and your games
	var top_row := _shelf(v)
	for p in Catalog.HUB_PLATFORMS:
		top_row.add_child(_make_cart(p, Catalog.NAMES[p], UiTheme.SUNSET, open_list.bind(p)))
	top_row.add_child(_make_cart("patches", "Fan patches", UiTheme.PLUM, show_patches))
	var bottom_row := _shelf(v)
	for p in Catalog.GITHUB_PLATFORMS:
		bottom_row.add_child(_make_cart(p, Catalog.NAMES[p], UiTheme.SUNSET, open_list.bind(p)))
	bottom_row.add_child(_make_cart("installed", "Installed games", UiTheme.MEADOW, show_installed))
	_link_carts([Catalog.HUB_PLATFORMS + ["patches"], Catalog.GITHUB_PLATFORMS + ["installed"]])
	var bottom_gap := Control.new()
	bottom_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(bottom_gap)
	v.add_child(_wrap("Homebrew Shelf doesn't host any games. Every game belongs to its creator / developer and downloads straight from where they publish it.", 24, UiTheme.CREAM))


## The D-pad moves between cartridges like a grid, and stops at the edges. (Godot's own
## guess can pick a cartridge on the same shelf, because the chosen one is raised.)
func _link_carts(rows: Array) -> void:
	for r in rows.size():
		var row: Array = rows[r]
		for c in row.size():
			var b: Button = _carts[row[c]].button
			var up: Button = _carts[rows[r - 1][mini(c, rows[r - 1].size() - 1)]].button if r > 0 else b
			var down: Button = _carts[rows[r + 1][mini(c, rows[r + 1].size() - 1)]].button if r < rows.size() - 1 else b
			b.focus_neighbor_top = b.get_path_to(up)
			b.focus_neighbor_bottom = b.get_path_to(down)
			b.focus_neighbor_left = b.get_path_to(_carts[row[c - 1]].button if c > 0 else b)
			b.focus_neighbor_right = b.get_path_to(_carts[row[c + 1]].button if c < row.size() - 1 else b)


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


func show_home() -> void:
	_show("home")
	_case("THE SHELF", [["D-pad", "Choose"], ["A", "Open"], ["Select + Start", "Quit"]])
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
	right.add_child(_prev_info)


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
	_prev_info.add_child(UiTheme.label("Licence: " + Catalog.licence_text(e), 22, UiTheme.TAN))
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
func _build_detail() -> void:
	var v := _screen_root("detail")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_det_tv = _make_tv(Vector2(860, 660))
	_det_tv.root.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_det_tv.root)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	_det_info = VBoxContainer.new()
	_det_info.add_theme_constant_override("separation", 8)
	_det_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_det_info)
	_det_bar = ProgressBar.new()
	_det_bar.custom_minimum_size = Vector2(0, 30)
	_det_bar.max_value = 1.0
	_det_bar.show_percentage = false
	_det_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	right.add_child(_det_bar)
	_det_status = _wrap("", 24, UiTheme.TAN)
	right.add_child(_det_status)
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
	_det_info.add_child(UiTheme.label("Licence: " + Catalog.licence_text(e), 26, UiTheme.ORANGE))
	var bios := _bios_for(str(e.get("platform", "")))
	if str(bios.text) != "":
		_det_info.add_child(UiTheme.label(str(bios.text), 24, _bios_colour(bios.level)))
	var desc := str(e.get("description", "")).strip_edges()
	if desc != "":
		_det_info.add_child(_wrap(_shorten(desc, 420), 26, UiTheme.CREAM))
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
	else:
		_det_bar.visible = true
		_det_bar.value = 0.0
		r = await installer.install(entry)
		if r.ok:
			_det_status.text = ("Installed! Find it under %s in Batocera." if r.registered
				else "Installed. Batocera will list it after Game Settings > Update Gamelists.") % Catalog.NAMES.get(str(entry.get("platform", "")), "its console")
		else:
			_det_status.text = r.error
	_det_status.add_theme_color_override("font_color", GOOD if r.ok else BAD)
	_det_bar.visible = false
	_busy = false
	_det_back.disabled = false
	_refresh_detail()
	_det_install.grab_focus.call_deferred()


func _on_progress(text: String, fraction: float) -> void:
	var label := _pat_msg if _screen == "patches" else _det_status
	var bar := _pat_bar if _screen == "patches" else _det_bar
	label.text = text
	label.add_theme_color_override("font_color", UiTheme.TAN)
	bar.value = fraction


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
	right.add_child(_pat_info)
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
		if dir.begins_with("/userdata/"):                # Batocera shares /userdata as \\BATOCERA\share
			where = "%s over the network, or %s on the machine." % ["\\\\BATOCERA\\share\\" + dir.trim_prefix("/userdata/").replace("/", "\\"), dir]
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
	_inst_status = UiTheme.label("", 26, UiTheme.TAN)
	var t := UiTheme.heading("Installed games", 56, UiTheme.CREAM)
	v.add_child(t)
	v.add_child(_inst_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_inst_box = VBoxContainer.new()
	_inst_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inst_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_inst_box)


func show_installed() -> void:
	_home_key = "installed"
	_show("installed")
	_case("INSTALLED GAMES", [["D-pad", "Choose"], ["A", "Remove (press twice)"], ["B", "Back"]])
	_armed = ""
	_fill_installed()


func _fill_installed() -> void:
	_clear(_inst_box)
	var all: Dictionary = installer.installed()
	_inst_status.text = "%d game%s installed by Homebrew Shelf" % [all.size(), "" if all.size() == 1 else "s"] if not all.is_empty() else "Nothing installed yet. Pick a cartridge on the shelf."
	var slugs := all.keys()
	slugs.sort_custom(func(a, b): return str(all[a].title).nocasecmp_to(str(all[b].title)) < 0)
	for slug in slugs:
		var e: Dictionary = all[slug]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 62)
		b.add_theme_font_size_override("font_size", 28)
		b.text = "%s   ·   %s   ·   %s" % [e.title, Catalog.system_name(str(e.system)), e.get("developer", "")]
		b.pressed.connect(_remove_installed.bind(slug, b))
		_inst_box.add_child(b)
	if _inst_box.get_child_count() > 0:
		(_inst_box.get_child(0) as Button).grab_focus.call_deferred()


func _remove_installed(slug: String, b: Button) -> void:
	if _armed != slug:
		_armed = slug
		b.text = "Press A again to remove %s" % installer.installed()[slug].title
		return
	_armed = ""
	var r: Dictionary = await installer.uninstall(slug)
	_fill_installed()
	_inst_status.text = "Removed." if r.ok else r.error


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		if _screen != "home":
			get_viewport().set_input_as_handled()
			_back()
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
