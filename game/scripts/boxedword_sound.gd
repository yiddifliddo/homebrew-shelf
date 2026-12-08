extends RefCounted
## Homebrew Shelf v0.9.0 - BoxedWord's sounds, made in code (no recording is used):
## the letter wheel clicking round a notch, a crunch as a letter is stamped into the
## label tape, a wooden tap when a letter is taken off, a knock as each tile turns over,
## a little three-note chime for a win and a low double buzz for a word that doesn't count.

const RATE := 22050
const PEAK := 0.6


## {click, stamp, tap, knock, win, buzz: AudioStreamWAV}
static func make() -> Dictionary:
	return {
		"click": _wav(_click(), 0.3),
		"stamp": _wav(_stamp()),
		"tap": _wav(_tok(880.0, 0.06, 0.025)),
		"knock": _wav(_tok(520.0, 0.12, 0.05)),
		"win": _wav(_chime([523.25, 659.25, 783.99], 0.16, 0.6)),
		"buzz": _wav(_buzz()),
	}


## A short wooden knock: a quickly dying tone with a click at the start.
static func _tok(freq: float, length: float, decay: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t / decay)
		var click := rng.randf_range(-1.0, 1.0) * exp(-t / 0.002) * 0.5
		buf[i] = (sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 2.76 * t) * 0.25) * env + click
	return buf


## One notch of the letter wheel: a tiny plastic click.
static func _click() -> PackedFloat32Array:
	var n := int(0.03 * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var t := float(i) / RATE
		buf[i] = (rng.randf_range(-1.0, 1.0) * 0.6 + sin(TAU * 2600.0 * t) * 0.4) * exp(-t / 0.004)
	return buf


## Stamping a letter into the tape: a dull crunch as it presses in, and a click as the
## handle lets go.
static func _stamp() -> PackedFloat32Array:
	var n := int(0.16 * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var dull := 0.0
	for i in n:
		var t := float(i) / RATE
		dull += (rng.randf_range(-1.0, 1.0) - dull) * 0.35
		var v := dull * minf(1.0, t / 0.004) * exp(-t / 0.03) * 0.9 + sin(TAU * 140.0 * t) * exp(-t / 0.025) * 0.6
		var after := t - 0.1
		if after >= 0.0:
			v += (rng.randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 1800.0 * after) * 0.3) * exp(-after / 0.006)
		buf[i] = v
	return buf


## Notes one after another, like a small marimba.
static func _chime(notes: Array, gap: float, ring: float) -> PackedFloat32Array:
	var n := int((gap * (notes.size() - 1) + ring) * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for k in notes.size():
		var start := int(k * gap * RATE)
		var f: float = notes[k]
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env := exp(-t / (ring * 0.3)) * minf(1.0, t / 0.004)
			buf[i] += (sin(TAU * f * t) + sin(TAU * f * 4.0 * t) * 0.15) * env * 0.6
	return buf


## Two low buzzes.
static func _buzz() -> PackedFloat32Array:
	var n := int(0.3 * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var part := 0.0 if t < 0.15 else 0.15
		var local := t - part
		if local > 0.11:
			continue
		var env := minf(1.0, local / 0.005) * exp(-local / 0.06)
		var wave := 1.0 if fmod(local * 130.0, 1.0) < 0.5 else -1.0
		buf[i] = wave * env * 0.5
	return buf


static func _wav(buf: PackedFloat32Array, loudest: float = PEAK) -> AudioStreamWAV:
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	var gain := loudest / peak
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
