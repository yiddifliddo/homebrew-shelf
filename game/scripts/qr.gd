extends RefCounted
## Homebrew Shelf v0.11.0 - makes QR codes (ISO/IEC 18004), so a phone can open a web
## address shown on the TV. Text is stored as bytes (UTF-8), in the smallest version
## (size) that fits, with the chosen error correction level. Nothing is sent anywhere:
## the code is only drawn on the screen.

const ECL_L := 0
const ECL_M := 1
const ECL_Q := 2
const ECL_H := 3
const _FORMAT_BITS := [1, 0, 3, 2]          # how each level is written in the format bits

# error correction codewords per block, and number of blocks, for versions 1 to 40
const _ECC_PER_BLOCK := [
	[-1, 7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
	[-1, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28],
	[-1, 13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
	[-1, 17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
]
const _BLOCKS := [
	[-1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
	[-1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49],
	[-1, 1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68],
	[-1, 1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81],
]


## {ok, version, size, modules (size*size bytes, 1 = dark, row by row), mask, error}.
## mask -1 picks the best of the eight masks; 0 to 7 forces one (for tests).
static func encode(text: String, ecl: int = ECL_M, mask: int = -1, min_version: int = 1) -> Dictionary:
	var data := text.to_utf8_buffer()
	var version := 0
	for v in range(maxi(1, min_version), 41):
		var count_bits := 8 if v <= 9 else 16
		if 4 + count_bits + data.size() * 8 <= data_codewords(v, ecl) * 8:
			version = v
			break
	if version == 0:
		return {"ok": false, "error": "The text is too long for a QR code."}
	var codewords := _codewords(data, version, ecl)
	var all := _add_ecc_and_interleave(codewords, version, ecl)
	var size := version * 4 + 17
	var m := PackedByteArray()
	m.resize(size * size)
	var fn := PackedByteArray()                      # 1 = part of a fixed pattern
	fn.resize(size * size)
	_draw_function_patterns(m, fn, size, version, ecl)
	_draw_codewords(m, fn, size, all)
	if mask < 0:
		var best := 0
		var best_penalty := 1 << 30
		for k in 8:
			_apply_mask(m, fn, size, k)
			_draw_format_bits(m, fn, size, ecl, k)
			var p := penalty(m, size)
			if p < best_penalty:
				best = k
				best_penalty = p
			_apply_mask(m, fn, size, k)          # masking twice undoes it
		mask = best
	_apply_mask(m, fn, size, mask)
	_draw_format_bits(m, fn, size, ecl, mask)
	return {"ok": true, "version": version, "size": size, "modules": m, "mask": mask, "error": ""}


## How many data codewords a version and level hold.
static func data_codewords(version: int, ecl: int) -> int:
	return raw_modules(version) / 8 - _ECC_PER_BLOCK[ecl][version] * _BLOCKS[ecl][version]


## Modules left for data and error correction once the fixed patterns are drawn.
static func raw_modules(version: int) -> int:
	var result := (16 * version + 128) * version + 64
	if version >= 2:
		var align := version / 7 + 2
		result -= (25 * align - 10) * align - 55
		if version >= 7:
			result -= 36
	return result


static func _codewords(data: PackedByteArray, version: int, ecl: int) -> PackedByteArray:
	var bits: Array[int] = []
	_append_bits(bits, 0x4, 4)                       # byte mode
	_append_bits(bits, data.size(), 8 if version <= 9 else 16)
	for b in data:
		_append_bits(bits, b, 8)
	var capacity := data_codewords(version, ecl) * 8
	_append_bits(bits, 0, mini(4, capacity - bits.size()))     # terminator
	_append_bits(bits, 0, (8 - bits.size() % 8) % 8)
	var out := PackedByteArray()
	for i in range(0, bits.size(), 8):
		var v := 0
		for j in 8:
			v = (v << 1) | bits[i + j]
		out.append(v)
	var pad := 0xEC
	while out.size() < capacity / 8:
		out.append(pad)
		pad = 0x11 if pad == 0xEC else 0xEC
	return out


static func _append_bits(bits: Array[int], value: int, count: int) -> void:
	for i in range(count - 1, -1, -1):
		bits.append((value >> i) & 1)


static func _add_ecc_and_interleave(data: PackedByteArray, version: int, ecl: int) -> PackedByteArray:
	var blocks: int = _BLOCKS[ecl][version]
	var ecc_len: int = _ECC_PER_BLOCK[ecl][version]
	var raw := raw_modules(version) / 8
	var short_blocks := blocks - raw % blocks
	var short_len := raw / blocks
	var divisor := _rs_divisor(ecc_len)
	var all: Array = []
	var k := 0
	for i in blocks:
		var n := short_len - ecc_len + (0 if i < short_blocks else 1)
		var dat := data.slice(k, k + n)
		k += n
		var ecc := _rs_remainder(dat, divisor)
		if i < short_blocks:
			dat.append(0)                            # a gap, skipped when interleaving
		dat.append_array(ecc)
		all.append(dat)
	var out := PackedByteArray()
	for i in (all[0] as PackedByteArray).size():
		for j in all.size():
			if i != short_len - ecc_len or j >= short_blocks:
				out.append(all[j][i])
	return out


static func _rs_divisor(degree: int) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(degree)
	result[degree - 1] = 1
	var root := 1
	for i in degree:
		for j in degree:
			result[j] = _gf_mul(result[j], root)
			if j + 1 < degree:
				result[j] ^= result[j + 1]
		root = _gf_mul(root, 0x02)
	return result


static func _rs_remainder(data: PackedByteArray, divisor: PackedByteArray) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(divisor.size())
	for b in data:
		var factor := b ^ result[0]
		result = result.slice(1)
		result.append(0)
		for i in divisor.size():
			result[i] ^= _gf_mul(divisor[i], factor)
	return result


static func _gf_mul(x: int, y: int) -> int:
	var z := 0
	for i in range(7, -1, -1):
		z = (z << 1) ^ ((z >> 7) * 0x11D)
		z ^= ((y >> i) & 1) * x
	return z & 0xFF


static func _set_fn(m: PackedByteArray, fn: PackedByteArray, size: int, x: int, y: int, dark: bool) -> void:
	m[y * size + x] = 1 if dark else 0
	fn[y * size + x] = 1


static func _draw_function_patterns(m: PackedByteArray, fn: PackedByteArray, size: int, version: int, ecl: int) -> void:
	for i in size:                                   # timing patterns
		_set_fn(m, fn, size, 6, i, i % 2 == 0)
		_set_fn(m, fn, size, i, 6, i % 2 == 0)
	for c in [[3, 3], [size - 4, 3], [3, size - 4]]:  # finder patterns, with their separators
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var x: int = c[0] + dx
				var y: int = c[1] + dy
				if x >= 0 and x < size and y >= 0 and y < size:
					var d := maxi(absi(dx), absi(dy))
					_set_fn(m, fn, size, x, y, d != 2 and d != 4)
	var pos := alignment_positions(version)
	var n := pos.size()
	for i in n:
		for j in n:
			if (i == 0 and j == 0) or (i == 0 and j == n - 1) or (i == n - 1 and j == 0):
				continue
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					_set_fn(m, fn, size, pos[i] + dx, pos[j] + dy, maxi(absi(dx), absi(dy)) != 1)
	_draw_format_bits(m, fn, size, ecl, 0)           # reserves the area; drawn again later
	if version >= 7:
		var rem := version
		for i in 12:
			rem = (rem << 1) ^ ((rem >> 11) * 0x1F25)
		var bits := (version << 12) | rem
		for i in 18:
			var dark := ((bits >> i) & 1) != 0
			var a := size - 11 + i % 3
			var b := i / 3
			_set_fn(m, fn, size, a, b, dark)
			_set_fn(m, fn, size, b, a, dark)


static func alignment_positions(version: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if version == 1:
		return out
	var n := version / 7 + 2
	var step := (version * 8 + n * 3 + 5) / (n * 4 - 4) * 2
	var size := version * 4 + 17
	var p := size - 7
	for i in n - 1:
		out.insert(0, p)
		p -= step
	out.insert(0, 6)
	return out


static func _draw_format_bits(m: PackedByteArray, fn: PackedByteArray, size: int, ecl: int, mask: int) -> void:
	var data: int = (_FORMAT_BITS[ecl] << 3) | mask
	var rem := data
	for i in 10:
		rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	var bits := ((data << 10) | rem) ^ 0x5412
	var bit := func(i: int) -> bool: return ((bits >> i) & 1) != 0
	for i in 6:
		_set_fn(m, fn, size, 8, i, bit.call(i))
	_set_fn(m, fn, size, 8, 7, bit.call(6))
	_set_fn(m, fn, size, 8, 8, bit.call(7))
	_set_fn(m, fn, size, 7, 8, bit.call(8))
	for i in range(9, 15):
		_set_fn(m, fn, size, 14 - i, 8, bit.call(i))
	for i in 8:
		_set_fn(m, fn, size, size - 1 - i, 8, bit.call(i))
	for i in range(8, 15):
		_set_fn(m, fn, size, 8, size - 15 + i, bit.call(i))
	_set_fn(m, fn, size, 8, size - 8, true)          # always dark


static func _draw_codewords(m: PackedByteArray, fn: PackedByteArray, size: int, data: PackedByteArray) -> void:
	var i := 0
	var right := size - 1
	while right >= 1:
		if right == 6:
			right = 5
		for vert in size:
			for j in 2:
				var x := right - j
				var upward := ((right + 1) & 2) == 0
				var y := size - 1 - vert if upward else vert
				if fn[y * size + x] == 0 and i < data.size() * 8:
					m[y * size + x] = (data[i >> 3] >> (7 - (i & 7))) & 1
					i += 1
		right -= 2


static func _apply_mask(m: PackedByteArray, fn: PackedByteArray, size: int, mask: int) -> void:
	for y in size:
		for x in size:
			if fn[y * size + x]:
				continue
			var flip := false
			match mask:
				0: flip = (x + y) % 2 == 0
				1: flip = y % 2 == 0
				2: flip = x % 3 == 0
				3: flip = (x + y) % 3 == 0
				4: flip = (x / 3 + y / 2) % 2 == 0
				5: flip = x * y % 2 + x * y % 3 == 0
				6: flip = (x * y % 2 + x * y % 3) % 2 == 0
				7: flip = ((x + y) % 2 + x * y % 3) % 2 == 0
			if flip:
				m[y * size + x] ^= 1


## The standard's penalty score (lower reads more easily): long runs of one colour,
## 2 x 2 blocks, finder-like patterns, and too much dark or light.
static func penalty(m: PackedByteArray, size: int) -> int:
	var score := 0
	for horizontal in [true, false]:
		for a in size:
			var run := 0
			var last := -1
			var line := PackedByteArray()
			line.resize(size)
			for b in size:
				var v: int = m[a * size + b] if horizontal else m[b * size + a]
				line[b] = v
				if v == last:
					run += 1
					if run == 5:
						score += 3
					elif run > 5:
						score += 1
				else:
					last = v
					run = 1
			score += _finder_like(line) * 40
	for y in size - 1:
		for x in size - 1:
			var c := m[y * size + x]
			if c == m[y * size + x + 1] and c == m[(y + 1) * size + x] and c == m[(y + 1) * size + x + 1]:
				score += 3
	var dark := 0
	for v in m:
		dark += v
	var total := size * size
	var k := int(ceil(absf(dark * 20.0 - total * 10.0) / total)) - 1
	score += maxi(k, 0) * 10
	return score


## How many 1:1:3:1:1 dark-light-dark-light-dark patterns with four light modules
## (or the edge) on one side a line has.
static func _finder_like(line: PackedByteArray) -> int:
	var n := line.size()
	var count := 0
	var pattern := [1, 0, 1, 1, 1, 0, 1]
	for i in n - 6:
		var hit := true
		for k in 7:
			if line[i + k] != pattern[k]:
				hit = false
				break
		if not hit:
			continue
		var before := true
		for k in range(1, 5):
			if i - k >= 0 and line[i - k] != 0:
				before = false
				break
		var after := true
		for k in range(7, 11):
			if i + k < n and line[i + k] != 0:
				after = false
				break
		if before or after:
			count += 1
	return count
