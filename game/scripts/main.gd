extends Control
## Homebrew Shelf v0.1.0 - the app: the shelf of consoles, a game list per console
## (10 games a page, as Homebrew Hub serves them), a game's details with Install /
## Uninstall, and the games you have installed. Controller-first.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")
const HubClient = preload("res://scripts/hub_client.gd")
const Installer = preload("res://scripts/installer.gd")

const GOOD := Color("5fb27a")
const BAD := Color("e06a5a")

var hub: Node
var installer: Node
var _screens := {}
var _screen := ""

# home
var _home_buttons := {}
var _counts := {}
var _installed_button: Button
# list
var platform := "GB"
var page := 1
var page_total := 1
var results := 0
var by_title := false
var entries: Array = []
var _list_title: Label
var _list_status: Label
var _list_box: VBoxContainer
var _prev_tex: TextureRect
var _prev_info: VBoxContainer
var _focus_slug := ""
var _list_focus := 0
# detail
var entry: Dictionary = {}
var _det_tex: TextureRect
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
	show_home()
	_load_counts()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tour="):
			var tour: Script = load("res://tests/tour.gd")
			if tour:
				var n: Node = tour.new()
				n.set("out_dir", a.substr(7))
				n.set("main", self)
				add_child(n)


# --- shared helpers ------------------------------------------------------------------
func _screen_root(name: String) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 90)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 60)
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


func _hints(parent: Control, items: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	for it in items:
		row.add_child(UiTheme.hint(it[0], it[1]))
	parent.add_child(row)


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


# --- home: the shelf -------------------------------------------------------------------
func _build_home() -> void:
	var v := _screen_root("home")
	var t := UiTheme.label("HOMEBREW SHELF", 96, Color.WHITE)
	t.add_theme_font_override("font", UiTheme.heavy_font(1.1, 4))
	v.add_child(t)
	v.add_child(UiTheme.label("Free homebrew games, downloaded straight from their makers  ·  version %s" % Settings.VERSION, 28, UiTheme.MUTED))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	v.add_child(gap)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.custom_minimum_size = Vector2(980, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(col)
	for p in Catalog.PLATFORMS:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 84)
		b.pressed.connect(open_list.bind(p))
		col.add_child(b)
		_home_buttons[p] = b
	_installed_button = Button.new()
	_installed_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_installed_button.custom_minimum_size = Vector2(0, 84)
	_installed_button.pressed.connect(show_installed)
	col.add_child(_installed_button)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	v.add_child(_wrap("Games come from Homebrew Hub (hh.gbdev.io), the community archive of Game Boy, Game Boy Advance and NES homebrew. Every game belongs to its author: the details screen shows who made it and its licence. Nothing is hosted by Homebrew Shelf.", 22, UiTheme.MUTED))
	v.add_child(UiTheme.label("Games are installed into %s" % Settings.roms_root(), 20, UiTheme.DIM))
	_hints(v, [["D-pad", "Choose"], ["A", "Open"], ["Select + Start", "Quit"]])


func _refresh_home() -> void:
	for p in Catalog.PLATFORMS:
		var c = _counts.get(p, null)
		var n := "loading ..." if c == null else ("offline" if int(c) < 0 else "%d games" % int(c))
		var mine: int = installer.count_for(Catalog.PLATFORM_SYSTEM[p])
		_home_buttons[p].text = "%s      %s%s" % [Catalog.NAMES[p], n, ("  ·  %d installed" % mine) if mine > 0 else ""]
	_installed_button.text = "Installed games      %d" % installer.installed().size()


func show_home() -> void:
	_show("home")
	_refresh_home()
	(_home_buttons.get(platform, _home_buttons["GB"]) as Button).grab_focus.call_deferred()


func _load_counts() -> void:
	_counts = await hub.counts()
	_refresh_home()


# --- list: one console's games ------------------------------------------------------------
func _build_list() -> void:
	var v := _screen_root("list")
	_list_title = UiTheme.label("", 44, Color.WHITE)
	_list_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	v.add_child(_list_title)
	_list_status = UiTheme.label("", 24, UiTheme.MUTED)
	v.add_child(_list_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 6)
	_list_box.custom_minimum_size = Vector2(900, 0)
	row.add_child(_list_box)
	var prev := PanelContainer.new()
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(prev)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	prev.add_child(pv)
	_prev_tex = TextureRect.new()
	_prev_tex.custom_minimum_size = Vector2(0, 400)
	_prev_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prev_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prev_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pv.add_child(_prev_tex)
	_prev_info = VBoxContainer.new()
	_prev_info.add_theme_constant_override("separation", 6)
	pv.add_child(_prev_info)
	_hints(v, [["LB RB", "Page"], ["Y", "Sort"], ["A", "Details"], ["B", "Back"]])


func open_list(p: String) -> void:
	if platform != p:
		page = 1
		_list_focus = 0
	platform = p
	_show("list")
	await _load_page()


func _load_page() -> void:
	_list_title.text = Catalog.NAMES[platform]
	_list_status.text = "Loading page %d ..." % page
	_list_status.add_theme_color_override("font_color", UiTheme.MUTED)
	_clear(_list_box)
	var r: Dictionary = await hub.search(platform, page, by_title)
	if not r.ok:
		_list_status.text = r.error + "  Press A to try again."
		_list_status.add_theme_color_override("font_color", BAD)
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
	_list_title.text = "%s  ·  %d games" % [Catalog.NAMES[platform], results]
	_list_status.text = "Page %d of %d  ·  %s" % [page, page_total, "A to Z" if by_title else "Newest first"]
	for i in entries.size():
		var e: Dictionary = entries[i]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 26)
		b.clip_text = true
		b.text = str(e.get("title", "?")) + ("   (installed)" if installer.is_installed(str(e.get("slug", ""))) else "")
		b.focus_entered.connect(_preview.bind(i))
		b.pressed.connect(open_detail.bind(e))
		_list_box.add_child(b)
	if _list_box.get_child_count() > 0:
		(_list_box.get_child(clampi(_list_focus, 0, _list_box.get_child_count() - 1)) as Button).grab_focus.call_deferred()


func _preview(i: int) -> void:
	_list_focus = i
	var e: Dictionary = entries[i]
	_focus_slug = str(e.get("slug", ""))
	_clear(_prev_info)
	var t := _wrap(str(e.get("title", "")), 32, Color.WHITE)
	_prev_info.add_child(t)
	_prev_info.add_child(_wrap("By " + Catalog.developer_text(e), 24, UiTheme.TEXT))
	if Catalog.tags_text(e) != "":
		_prev_info.add_child(_wrap(Catalog.tags_text(e), 22, UiTheme.MUTED))
	_prev_info.add_child(UiTheme.label("Licence: " + Catalog.licence_text(e), 22, UiTheme.MUTED))
	if installer.is_installed(_focus_slug):
		_prev_info.add_child(UiTheme.label("Installed", 22, GOOD))
	elif Catalog.pick_rom(e).is_empty() or Catalog.target_for(e, Catalog.pick_rom(e)).is_empty():
		_prev_info.add_child(UiTheme.label("No file Batocera can run", 22, BAD))
	_prev_tex.texture = null
	var slug := _focus_slug
	await get_tree().create_timer(0.2).timeout          # don't fetch while scrolling fast
	if slug != _focus_slug or _screen != "list":
		return
	var path: String = await hub.screenshot(e)
	if slug == _focus_slug:
		_prev_tex.texture = _texture(path)


# --- detail: one game -----------------------------------------------------------------
func _build_detail() -> void:
	var v := _screen_root("detail")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_det_tex = TextureRect.new()
	_det_tex.custom_minimum_size = Vector2(760, 0)
	_det_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_det_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_det_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_det_tex)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	row.add_child(right)
	_det_info = VBoxContainer.new()
	_det_info.add_theme_constant_override("separation", 8)
	_det_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_det_info)
	_det_bar = ProgressBar.new()
	_det_bar.custom_minimum_size = Vector2(0, 26)
	_det_bar.max_value = 1.0
	_det_bar.show_percentage = false
	right.add_child(_det_bar)
	_det_status = _wrap("", 24, UiTheme.MUTED)
	right.add_child(_det_status)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 18)
	right.add_child(buttons)
	_det_install = Button.new()
	_det_install.custom_minimum_size = Vector2(360, 72)
	_det_install.pressed.connect(_install_or_remove)
	buttons.add_child(_det_install)
	_det_back = Button.new()
	_det_back.text = "Back"
	_det_back.custom_minimum_size = Vector2(220, 72)
	_det_back.pressed.connect(_back)
	buttons.add_child(_det_back)
	_hints(v, [["A", "Choose"], ["B", "Back"]])


func open_detail(e: Dictionary) -> void:
	entry = e
	_show("detail")
	_det_bar.visible = false
	_det_status.text = ""
	_refresh_detail()
	_det_install.grab_focus.call_deferred()
	_det_tex.texture = null
	var slug := str(e.get("slug", ""))
	var path: String = await hub.screenshot(e)
	if _screen == "detail" and str(entry.get("slug", "")) == slug:
		_det_tex.texture = _texture(path)


func _refresh_detail() -> void:
	_clear(_det_info)
	var e := entry
	var t := _wrap(str(e.get("title", "")), 48, Color.WHITE)
	t.add_theme_font_override("font", UiTheme.heavy_font(0.7))
	_det_info.add_child(t)
	_det_info.add_child(_wrap("By " + Catalog.developer_text(e), 28, UiTheme.TEXT))
	var meta := PackedStringArray([Catalog.NAMES.get(str(e.get("platform", "")), str(e.get("platform", "")))])
	if str(e.get("date", "")) != "":
		meta.append(str(e.date))
	if Catalog.tags_text(e) != "":
		meta.append(Catalog.tags_text(e))
	_det_info.add_child(_wrap("  ·  ".join(meta), 22, UiTheme.MUTED))
	_det_info.add_child(UiTheme.label("Licence: " + Catalog.licence_text(e), 24, UiTheme.ACCENT))
	var desc := str(e.get("description", "")).strip_edges()
	if desc != "":
		var d := _wrap(desc.substr(0, 700) + ("..." if desc.length() > 700 else ""), 24, UiTheme.TEXT)
		_det_info.add_child(d)
	if str(e.get("website", "")) != "":
		_det_info.add_child(_wrap("Website: " + str(e.website), 20, UiTheme.MUTED))
	_det_info.add_child(_wrap("Downloaded from Homebrew Hub, from the %s database." % str(e.get("basepath", "")).replace("database-", "").to_upper(), 20, UiTheme.DIM))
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
		_det_info.add_child(UiTheme.label("Installs to %s" % Settings.roms_root().path_join(target.system), 20, UiTheme.DIM))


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
	_det_status.text = text
	_det_status.add_theme_color_override("font_color", UiTheme.MUTED)
	_det_bar.value = fraction


# --- installed games -------------------------------------------------------------------
func _build_installed() -> void:
	var v := _screen_root("installed")
	var t := UiTheme.label("Installed games", 44, Color.WHITE)
	t.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	v.add_child(t)
	_inst_status = UiTheme.label("", 24, UiTheme.MUTED)
	v.add_child(_inst_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_inst_box = VBoxContainer.new()
	_inst_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inst_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_inst_box)
	_hints(v, [["A", "Remove (press twice)"], ["B", "Back"]])


func show_installed() -> void:
	_show("installed")
	_armed = ""
	_fill_installed()


func _fill_installed() -> void:
	_clear(_inst_box)
	var all: Dictionary = installer.installed()
	_inst_status.text = "%d games installed by Homebrew Shelf" % all.size() if not all.is_empty() else "Nothing installed yet. Pick a console on the shelf."
	var slugs := all.keys()
	slugs.sort_custom(func(a, b): return str(all[a].title).nocasecmp_to(str(all[b].title)) < 0)
	for slug in slugs:
		var e: Dictionary = all[slug]
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 26)
		b.text = "%s   ·   %s   ·   %s" % [e.title, str(e.system).to_upper(), e.get("developer", "")]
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
			await _load_page()
		"list", "installed":
			show_home()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") or event.is_action_pressed("ui_cancel"):
		if _screen != "home":
			get_viewport().set_input_as_handled()
			_back()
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
