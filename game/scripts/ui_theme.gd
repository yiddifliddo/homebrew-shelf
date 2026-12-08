extends RefCounted
## Homebrew Shelf v0.10.0 - shared look and feel: a 1970s wood-grain games console.
##
## Walnut wood-grain panels, the sunset stripes (mustard, orange, rust and brown),
## cream lettering, chunky switch-like buttons and a soft TV glow. Everything is
## sized for a TV across the room, and the focused item lights up orange, so a
## controller user always knows where they are.
##
## Fonts (SIL Open Font License 1.1, see licenses/): Shrikhand for the logo,
## Righteous for headings and buttons, Nunito for reading text.

const BG := Color("1b110b")
const PANEL := Color("2b1a10")
const PANEL_EDGE := Color("5a3820")
const CREAM := Color("f4e3c1")
const TAN := Color("cfae80")
const DIM := Color("8f6d4c")
const ESPRESSO := Color("1b110b")
const MUSTARD := Color("f2b33d")
const ORANGE := Color("e8772e")
const RUST := Color("c4432b")
const BROWN := Color("7a3b1e")
const AVOCADO := Color("a9bc4a")
## The four-colour stripes, top to bottom.
const SUNSET := [MUSTARD, ORANGE, RUST, BROWN]
const PLUM := [Color("e8a9c8"), Color("c2789f"), Color("8f4a73"), Color("5c2a4b")]
const MEADOW := [Color("e3d873"), AVOCADO, Color("71892f"), Color("4a5c20")]
const OAK := [Color("ecc98c"), Color("c8955a"), Color("9a6534"), Color("643f1f")]     # BoxedWord's cartridge

## Names the screens use for text colours.
const TEXT := CREAM
const MUTED := TAN
const ACCENT := MUSTARD

const FONT_SIZE := 30

const LOGO_FONT: FontFile = preload("res://fonts/Shrikhand-Regular.ttf")
const DISPLAY_FONT: FontFile = preload("res://fonts/Righteous-Regular.ttf")
const _NUNITO: FontFile = preload("res://fonts/Nunito-Variable.ttf")

## Walnut wood grain, drawn by the GPU so it needs no image files. `radius`
## rounds the corners (for the TV cabinet); `seed` gives each piece its own grain.
const WOOD_SHADER := "
shader_type canvas_item;
uniform vec4 dark : source_color = vec4(0.19, 0.095, 0.045, 1.0);
uniform vec4 mid : source_color = vec4(0.34, 0.18, 0.085, 1.0);
uniform vec4 light : source_color = vec4(0.50, 0.29, 0.14, 1.0);
uniform float seed = 0.0;
uniform float radius = 0.0;
uniform vec2 rect_size = vec2(0.0);
varying vec2 local;
void vertex() { local = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}
void fragment() {
	vec2 p = local + vec2(seed * 517.0, seed * 91.0);
	float warp = fbm(vec2(p.x * 0.0022, p.y * 0.011)) * 9.0;
	float rings = smoothstep(-0.3, 1.0, sin(p.y * 0.105 + warp * 2.3));
	float fibres = fbm(vec2(p.x * 0.004, p.y * 0.42));
	float t = clamp(rings * 0.55 + fibres * 0.62 - 0.12, 0.0, 1.0);
	vec3 c = mix(dark.rgb, mid.rgb, smoothstep(0.0, 0.6, t));
	c = mix(c, light.rgb, smoothstep(0.6, 1.0, t));
	float a = 1.0;
	if (radius > 0.0 && rect_size.x > 0.0) {
		vec2 h = rect_size * 0.5;
		vec2 q = abs(local - h) - (h - vec2(radius));
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		a = clamp(0.5 - d, 0.0, 1.0);
	}
	COLOR = vec4(c, a);
}
"

## A soft old-TV finish over the whole screen: faint scanlines and darker corners.
const CRT_SHADER := "
shader_type canvas_item;
uniform float lines = 0.07;
uniform float vignette = 0.42;
void fragment() {
	float s = mod(floor(FRAGCOORD.y), 3.0) < 1.0 ? lines : 0.0;
	vec2 uv = SCREEN_UV - vec2(0.5);
	float v = smoothstep(0.42, 0.92, length(uv * vec2(1.0, 1.25))) * vignette;
	COLOR = vec4(0.0, 0.0, 0.0, clamp(s + v, 0.0, 1.0));
}
"

static var _text_font: FontVariation
static var _shaders := {}


## Nunito at a bold weight: easy to read on a TV from the sofa.
static func text_font() -> Font:
	if _text_font == null:
		_text_font = FontVariation.new()
		_text_font.base_font = _NUNITO
		_text_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return _text_font


static func box(bg: Color, edge: Color, edge_width: int = 2, radius: int = 10, pad: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(edge_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = true
	return sb


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = text_font()
	t.default_font_size = FONT_SIZE

	# Buttons are chunky console switches; the focused one lights up orange.
	var normal := box(PANEL, PANEL_EDGE, 2, 14, 14)
	normal.border_width_bottom = 6
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("3a2415")
	hover.border_color = ORANGE.darkened(0.35)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = ORANGE.darkened(0.15)
	pressed.border_color = MUSTARD
	pressed.border_width_bottom = 2
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("22150d")
	disabled.border_color = Color("3a2617")
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = ORANGE
	focus.border_color = MUSTARD
	focus.set_border_width_all(3)
	focus.border_width_bottom = 6
	focus.shadow_color = Color(ORANGE, 0.45)
	focus.shadow_size = 14

	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", CREAM)
	t.set_color("font_focus_color", "Button", ESPRESSO)
	t.set_color("font_hover_pressed_color", "Button", ESPRESSO)
	t.set_color("font_pressed_color", "Button", ESPRESSO)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_font("font", "Button", DISPLAY_FONT)
	t.set_font_size("font_size", "Button", 32)

	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, PANEL_EDGE, 2, 14, 22))
	t.set_stylebox("panel", "Panel", box(PANEL, PANEL_EDGE, 2, 14, 22))
	t.set_constant("separation", "VBoxContainer", 14)
	t.set_constant("separation", "HBoxContainer", 14)

	# The download bar fills with the sunset stripes.
	t.set_stylebox("background", "ProgressBar", box(Color("120b07"), PANEL_EDGE, 2, 8, 0))
	var fill := StyleBoxTexture.new()
	fill.texture = stripe_texture(SUNSET)
	t.set_stylebox("fill", "ProgressBar", fill)

	var track := box(Color("120b07"), Color("120b07"), 0, 6, 0)
	track.content_margin_left = 8
	var grab := box(TAN, TAN, 0, 6, 0)
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", box(MUSTARD, MUSTARD, 0, 6, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(ORANGE, ORANGE, 0, 6, 0))
	return t


static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


## A wood-grain panel. Give it a size or anchors like any ColorRect.
static func wood(radius: float = 0.0, seed: float = 0.0) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _shader(WOOD_SHADER)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("seed", seed)
	r.material = m
	r.resized.connect(func(): m.set_shader_parameter("rect_size", r.size))
	return r


## The old-TV finish, laid over everything. It never takes input.
static func crt_overlay() -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = _shader(CRT_SHADER)
	r.material = m
	return r


## Hard-edged horizontal stripes, top to bottom, as a texture.
static func stripe_texture(colors: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
		cols.append(colors[i])
	g.offsets = offsets
	g.colors = cols
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 64
	return tex


static func stripes(colors: Array = SUNSET, height: int = 28) -> TextureRect:
	var r := TextureRect.new()
	r.texture = stripe_texture(colors)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.custom_minimum_size = Vector2(0, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## "Homebrew Shelf" in the 70s style: cream letters over a stack of sunset colours.
static func logo(text: String, size: int) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var step := maxf(2.0, size / 22.0)
	var s := LOGO_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	c.custom_minimum_size = s + Vector2(step * 4 + 12, step * 4 + 8)
	c.size = c.custom_minimum_size
	c.draw.connect(func():
		var base := Vector2(6, LOGO_FONT.get_ascent(size) + 4)
		for i in range(4, -1, -1):
			var at := base + Vector2(step, step) * i
			c.draw_string_outline(LOGO_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(step * 2.5), ESPRESSO)
			c.draw_string(LOGO_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, CREAM if i == 0 else SUNSET[i - 1]))
	return c


## A rounded label: a brushed-cream plate, a chip or a badge.
static func chip(text: String, bg: Color, fg: Color, size: int = 24, pad_x: int = 16, pad_y: int = 4) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := box(bg, bg.darkened(0.45), 2, 10, 0)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	p.add_theme_stylebox_override("panel", sb)
	var l := heading(text, size, fg)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## A controller button chip followed by what it does, e.g. [A] Open.
static func hint(glyph: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip(glyph, CREAM, ESPRESSO, 22, 12, 2))
	var l := label(text, 24, TAN)
	row.add_child(l)
	return row


static func label(text: String, size: int = FONT_SIZE, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func heading(text: String, size: int, color: Color = CREAM) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", DISPLAY_FONT)
	return l
