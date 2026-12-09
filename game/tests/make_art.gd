extends SceneTree
## Homebrew Shelf v0.11.1 - developer tool: draws Homebrew Shelf's own pictures with the
## app's own drawing code (wood grain, logo, sunset stripes), into game/art/:
##   splash.png   1920 x 1080  shown by Godot from the moment the app starts, until the
##                             start-up screen begins (project setting boot_splash/image)
##   cover.png    1280 x 720   Homebrew Shelf's box art in Batocera's Ports list
##   marquee.png  the logo on a clear background, for the Ports list's logo slot
##   screenshot.png  1280 x 720  the shelf, the Ports list's preview picture: made from
##                             the screenshot tour's 01_shelf.png when --shelf= gives it
## No outside pictures are used. Needs a display (it renders), so run it with one:
##   xvfb-run -a godot --path game --script res://tests/make_art.gd [-- --shelf=<tour>/01_shelf.png]

const UiTheme = preload("res://scripts/ui_theme.gd")
const Settings = preload("res://scripts/settings.gd")
const OUT := "res://art"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await _save(_splash(), Vector2i(1920, 1080), false, "splash.png")
	await _save(_cover(), Vector2i(1280, 720), false, "cover.png")
	var logo := UiTheme.logo("Homebrew Shelf", 120)
	var pad := Control.new()                       # room for the outline all round
	logo.position = Vector2(24, 24)
	pad.add_child(logo)
	await _save(pad, Vector2i(ceili(logo.size.x) + 48, ceili(logo.size.y) + 48), true, "marquee.png")
	if Settings.arg("shelf") != "":
		var shot := Image.load_from_file(Settings.arg("shelf"))
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		shot.save_png(ProjectSettings.globalize_path(OUT.path_join("screenshot.png")))
	print("ART DONE")
	quit()


## The start-up screen as it settles (wood band, logo, stripes), with "Loading ..."
## where the version goes, so the app opens onto the same picture.
func _splash() -> Control:
	var view := Vector2(1920, 1080)
	var root := _backdrop(view)
	var band_top := view.y * 0.22                  # as in intro.gd
	var band_h := 300.0
	_band(root, view, band_top, band_h, 140, 16, 3.0)
	var loading := UiTheme.heading("Loading ...", 30, UiTheme.TAN)
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	loading.position = Vector2(80, band_top + band_h + 64 + 40)
	loading.size = Vector2(view.x - 160, 60)
	root.add_child(loading)
	root.add_child(UiTheme.crt_overlay())
	return root


## The picture for Batocera's Ports list: the logo on wood, the tagline, and a shelf of
## blank cartridges in the app's colours.
func _cover() -> Control:
	var view := Vector2(1280, 720)
	var root := _backdrop(view)
	_band(root, view, 56.0, 210.0, 104, 10, 7.0)
	var tag := UiTheme.label("Free homebrew games, downloaded straight from their makers.", 34, UiTheme.CREAM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(40, 322)
	tag.size = Vector2(view.x - 80, 50)
	root.add_child(tag)
	var cart := Vector2(150, 136)
	var colours := [UiTheme.SUNSET, UiTheme.SUNSET, UiTheme.PLUM, UiTheme.MEADOW, UiTheme.SUNSET]
	var gap := 34.0
	var left := (view.x - (cart.x * colours.size() + gap * (colours.size() - 1))) / 2.0
	var shelf_y := 590.0
	for i in colours.size():
		var c := _cartridge(cart, colours[i])
		c.position = Vector2(left + i * (cart.x + gap), shelf_y - cart.y - (14.0 if i == 2 else 0.0))
		root.add_child(c)
	var plank := UiTheme.wood(0.0, 4.0)
	plank.position = Vector2(70, shelf_y)
	plank.size = Vector2(view.x - 140, 22)
	root.add_child(plank)
	var foot := UiTheme.label("Browse and install with a controller. Every game belongs to its maker.", 22, UiTheme.DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.position = Vector2(40, 650)
	foot.size = Vector2(view.x - 80, 36)
	root.add_child(foot)
	return root


func _backdrop(view: Vector2) -> Control:
	var root := Control.new()
	root.size = view
	root.theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.size = view
	root.add_child(bg)
	return root


## A wood-grain band right across, the logo in the middle of it, and the four sunset
## stripes under it.
func _band(root: Control, view: Vector2, top: float, h: float, logo_size: int, stripe: float, seed: float) -> void:
	var wood := UiTheme.wood(0.0, seed)
	wood.position = Vector2(0, top)
	wood.size = Vector2(view.x, h)
	root.add_child(wood)
	for i in UiTheme.SUNSET.size():
		var bar := ColorRect.new()
		bar.color = UiTheme.SUNSET[i]
		bar.position = Vector2(0, top + h + i * stripe)
		bar.size = Vector2(view.x, stripe)
		root.add_child(bar)
	var logo := UiTheme.logo("Homebrew Shelf", logo_size)
	logo.position = Vector2((view.x - logo.size.x) / 2.0, top + (h - logo.size.y) / 2.0)
	root.add_child(logo)


## A blank cartridge, drawn like the shelf's (dark shell, grip ridges, a cream label
## with stripes), at half size and with no name on it.
func _cartridge(size: Vector2, colours: Array) -> Control:
	var c := Control.new()
	c.size = size
	c.draw.connect(func():
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2b2623")
		sb.corner_radius_top_left = 12
		sb.corner_radius_top_right = 12
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		sb.set_border_width_all(2)
		sb.border_color = Color("453c37")
		sb.anti_aliasing = true
		c.draw_style_box(sb, Rect2(Vector2.ZERO, size))
		for i in 4:
			var y := 8.0 + i * 4.5
			c.draw_line(Vector2(22, y), Vector2(size.x - 22, y), Color("161311"), 2.0)
			c.draw_line(Vector2(22, y + 1.2), Vector2(size.x - 22, y + 1.2), Color("4a413b"), 1.0)
		var label := Rect2(11, 30, size.x - 22, size.y - 30 - 17)
		var plate := StyleBoxFlat.new()
		plate.bg_color = UiTheme.CREAM
		plate.set_border_width_all(1)
		plate.border_color = Color("cdb58a")
		plate.set_corner_radius_all(4)
		c.draw_style_box(plate, label)
		for i in colours.size():
			c.draw_rect(Rect2(label.position.x + 1, label.position.y + 3 + i * 3.0, label.size.x - 2, 3.0), colours[i])
		c.draw_rect(Rect2(14, size.y - 11, size.x - 28, 5), Color("191614")))
	return c


func _save(scene: Control, size: Vector2i, clear: bool, name: String) -> void:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = clear
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(scene)
	root.add_child(vp)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8 if clear else Image.FORMAT_RGB8)
	if clear:                                      # trim the clear space, keeping a small margin
		var used := img.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img = img.get_region(used)
	var path := ProjectSettings.globalize_path(OUT.path_join(name))
	print("%s %dx%d -> %s" % [name, img.get_width(), img.get_height(), "saved" if img.save_png(path) == OK else "FAILED"])
	vp.queue_free()
