extends RefCounted
## Homebrew Shelf v0.10.0 - reads the cover picture inside a TIC-80 cartridge (.tic).
##
## A TIC-80 game carries its own cover: the picture its maker saved with it. It is used
## as the game's picture on the details screen and in Batocera's game list, so TIC-80
## games need no screenshots from anywhere else. Nothing in the cartridge is run.
##
## A .tic file is a row of blocks. Each block has a 4-byte header: its type in the low
## 5 bits of the first byte (its bank in the top 3), then its size (16-bit, low byte
## first), then a spare byte; its data follows. Newer cartridges keep the cover as a
## 240 x 136 screen of 4-bit colours (block 18) drawn with the cartridge's palette
## (block 12); older ones keep it as a GIF picture (block 3). TIC-80 saves each block
## without its trailing zero bytes, so a short screen or palette is filled out with
## zeros, as TIC-80 does when it loads one.

const W := 240
const H := 136
const CODE := 5
const COVER_GIF := 3
const PALETTE := 12
const DEFAULT := 17
const SCREEN := 18
const BINARY := 19
const BANK := 65536

## TIC-80's palette for cartridges that keep the standard one ("Sweetie 16"), and the
## older standard ("DB16") for cartridges made before TIC-80 0.80, which saved no palette.
const SWEETIE16 := ["1a1c2c", "5d275d", "b13e53", "ef7d57", "ffcd75", "a7f070", "38b764", "257179",
	"29366f", "3b5dc9", "41a6f6", "73eff7", "f4f4f4", "94b0c2", "566c86", "333c57"]
const DB16 := ["140c1c", "442434", "30346d", "4e4a4e", "854c30", "346524", "d04648", "757161",
	"597dce", "d27d2c", "8595a1", "6daa2c", "d2aa99", "6dc2ca", "dad45e", "deeed6"]


## The cartridge's blocks as [{type, bank, from, size}], or [] if they don't add up to
## the whole file.
static func blocks(data: PackedByteArray) -> Array:
	var out := []
	var i := 0
	while i < data.size():
		if i + 4 > data.size():
			return []
		var kind := data[i] & 0x1F
		var size := data[i + 1] | (data[i + 2] << 8)
		if size == 0 and (kind == CODE or kind == BINARY):
			size = BANK                             # a full 64 KB bank is stored as size 0
		if i + 4 + size > data.size():
			return []
		out.append({"type": kind, "bank": data[i] >> 5, "from": i + 4, "size": size})
		i += 4 + size
	return out


## The cover picture, or null if the cartridge has none (or isn't a cartridge).
static func cover(data: PackedByteArray) -> Image:
	var list := blocks(data)
	var screen := {}
	var gif := {}
	var palette := {}
	var has_default := false
	for b in list:
		if b.bank != 0:
			continue
		match int(b.type):
			SCREEN:
				screen = b
			COVER_GIF:
				gif = b
			PALETTE:
				palette = b
			DEFAULT:
				has_default = true
	if not screen.is_empty():
		return _screen(_filled(data, screen, W * H / 2), _palette(data, palette, has_default))
	if not gif.is_empty():
		return gif_image(data.slice(gif.from, gif.from + int(gif.size)))
	return null


## Save a cartridge's cover as a PNG. False if it has no cover.
static func save_cover(cart_path: String, png_path: String) -> bool:
	var img := cover(FileAccess.get_file_as_bytes(cart_path))
	if img == null:
		return false
	DirAccess.make_dir_recursive_absolute(png_path.get_base_dir())
	return img.save_png(png_path) == OK


static func _palette(data: PackedByteArray, block: Dictionary, has_default: bool) -> PackedByteArray:
	if not block.is_empty():
		return _filled(data, block, 48)
	var rgb := PackedByteArray()
	for hex in (SWEETIE16 if has_default else DB16):
		var c := Color(hex)
		rgb.append_array([c.r8, c.g8, c.b8])
	return rgb


## A block's first n bytes, filled out with zeros if the block is shorter.
static func _filled(data: PackedByteArray, block: Dictionary, n: int) -> PackedByteArray:
	var out := data.slice(block.from, block.from + mini(int(block.size), n))
	out.resize(n)
	return out


## A 240 x 136 screen of 4-bit colours, two to a byte (the left one in the low half).
static func _screen(pixels: PackedByteArray, palette: PackedByteArray) -> Image:
	var rgb := PackedByteArray()
	rgb.resize(W * H * 3)
	for i in W * H:
		var c: int = (pixels[i >> 1] >> ((i & 1) << 2)) & 0x0F
		rgb[i * 3] = palette[c * 3]
		rgb[i * 3 + 1] = palette[c * 3 + 1]
		rgb[i * 3 + 2] = palette[c * 3 + 2]
	return Image.create_from_data(W, H, false, Image.FORMAT_RGB8, rgb)


## The first picture in a GIF file, or null if it can't be read.
static func gif_image(d: PackedByteArray) -> Image:
	if d.size() < 13 or d.slice(0, 3).get_string_from_ascii() != "GIF":
		return null
	var w := d[6] | (d[7] << 8)
	var h := d[8] | (d[9] << 8)
	if w <= 0 or h <= 0 or w > 1024 or h > 1024:
		return null
	var pos := 13
	var table := PackedByteArray()
	if d[10] & 0x80:
		var n := 3 * (1 << ((d[10] & 7) + 1))
		table = d.slice(pos, pos + n)
		pos += n
	while pos < d.size():
		var kind := d[pos]
		pos += 1
		if kind == 0x21:                                    # an extension: skip it
			pos += 1
			while pos < d.size() and d[pos] != 0:
				pos += d[pos] + 1
			pos += 1
		elif kind == 0x2C:                                  # the picture
			if pos + 9 > d.size():
				return null
			var x0 := d[pos] | (d[pos + 1] << 8)
			var y0 := d[pos + 2] | (d[pos + 3] << 8)
			var iw := d[pos + 4] | (d[pos + 5] << 8)
			var ih := d[pos + 6] | (d[pos + 7] << 8)
			var flags := d[pos + 8]
			pos += 9
			if flags & 0x80:
				var n := 3 * (1 << ((flags & 7) + 1))
				table = d.slice(pos, pos + n)
				pos += n
			if pos >= d.size() or table.is_empty():
				return null
			var min_bits := d[pos]
			pos += 1
			var packed := PackedByteArray()
			while pos < d.size() and d[pos] != 0:
				packed.append_array(d.slice(pos + 1, pos + 1 + d[pos]))
				pos += d[pos] + 1
			var idx := _lzw(packed, min_bits, iw * ih)
			if idx.size() < iw * ih:
				return null
			return _paint(w, h, x0, y0, iw, ih, flags & 0x40 != 0, idx, table)
		else:
			return null
	return null


static func _paint(w: int, h: int, x0: int, y0: int, iw: int, ih: int, interlaced: bool,
		idx: PackedByteArray, table: PackedByteArray) -> Image:
	var rows := PackedInt32Array()
	if interlaced:
		for step in [[0, 8], [4, 8], [2, 4], [1, 2]]:      # GIF's four interlace passes
			for r in range(step[0], ih, step[1]):
				rows.append(r)
	else:
		for r in ih:
			rows.append(r)
	var rgb := PackedByteArray()
	rgb.resize(w * h * 3)
	var colours := table.size() / 3
	for k in ih:
		var y: int = y0 + rows[k]
		if y >= h:
			continue
		for x in iw:
			var c: int = idx[k * iw + x]
			if x0 + x >= w or c >= colours:
				continue
			var o := (y * w + x0 + x) * 3
			rgb[o] = table[c * 3]
			rgb[o + 1] = table[c * 3 + 1]
			rgb[o + 2] = table[c * 3 + 2]
	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, rgb)


## GIF's LZW unpacking: up to `count` colour numbers.
static func _lzw(data: PackedByteArray, min_bits: int, count: int) -> PackedByteArray:
	var out := PackedByteArray()
	if min_bits < 2 or min_bits > 8:
		return out
	out.resize(count)
	var clear := 1 << min_bits
	var stop := clear + 1
	var bits := min_bits + 1
	var next := stop + 1
	var prefix := PackedInt32Array()
	prefix.resize(4096)
	var suffix := PackedByteArray()
	suffix.resize(4096)
	for i in clear:
		suffix[i] = i
	var stack := PackedByteArray()
	stack.resize(4097)
	var bit := 0
	var total := data.size() * 8
	var old := -1
	var first := 0
	var op := 0
	data = data.duplicate()
	data.append_array([0, 0, 0])                           # so three bytes can always be read
	while op < count and bit + bits <= total:
		var at := bit >> 3
		var v: int = data[at] | (data[at + 1] << 8) | (data[at + 2] << 16)
		var code: int = (v >> (bit & 7)) & ((1 << bits) - 1)
		bit += bits
		if code == clear:
			bits = min_bits + 1
			next = stop + 1
			old = -1
			continue
		if code == stop:
			break
		if old == -1:
			if code >= clear:
				break
			out[op] = code
			op += 1
			old = code
			first = code
			continue
		var c := code
		var sp := 0
		if code >= next:                                   # the code being made right now
			stack[sp] = first
			sp += 1
			c = old
		while c >= clear and sp < 4096:
			stack[sp] = suffix[c]
			sp += 1
			c = prefix[c]
		stack[sp] = c
		sp += 1
		first = c
		while sp > 0 and op < count:
			sp -= 1
			out[op] = stack[sp]
			op += 1
		if next < 4096:
			prefix[next] = old
			suffix[next] = first
			next += 1
			if next == (1 << bits) and bits < 12:
				bits += 1
		old = code
	out.resize(op)
	return out
