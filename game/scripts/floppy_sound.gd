extends RefCounted
## Homebrew Shelf v0.11.0 - a floppy disk drive, made in code (no recording is used).
##
## The drive motor whirring, the read head stepping across the disk in short bursts
## (one click per track, so a long move is a buzz), and a clunk as the drive starts and
## stops. The pattern comes from a fixed seed, so it is the same every time.

const RATE := 22050
const SEED := 1977
const START_LEN := 0.6         # seconds: clunk, motor spinning up, head finding track 0
const LOOP_LEN := 6.0          # seconds: the drive working; repeats while the download runs
const STOP_LEN := 0.55         # seconds: motor spinning down, head lifting
const PEAK := 0.7


## {start: AudioStreamWAV (plays the start, then repeats the working part),
##  stop: AudioStreamWAV, click: AudioStreamWAV}
static func make() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var start := _start(rng)
	var work := _work(rng)
	var stop := _stop(rng)
	var click := _click_sound(rng)
	var peak := 0.0001
	for buf in [start, work, stop, click]:
		for v in buf:
			peak = maxf(peak, absf(v))
	var gain := PEAK / peak
	var both := start.duplicate()
	both.append_array(work)
	return {
		"start": _wav(both, gain, start.size(), both.size()),
		"stop": _wav(stop, gain),
		"click": _wav(click, gain),
	}


## The parts as plain samples (-1 to 1, before the volume is set), for tests.
static func parts() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	return {"start": _start(rng), "work": _work(rng), "stop": _stop(rng), "click": _click_sound(rng)}


static func _start(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(START_LEN)
	_clunk(buf, 0.02, 1.0, rng)
	_motor(buf, rng, func(t): return clampf((t - 0.05) / 0.3, 0.0, 1.0))
	_seek(buf, 0.24, 22, 0.0034, 0.8, rng)            # back to track 0
	return buf


static func _work(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(LOOP_LEN)
	_motor(buf, rng, func(_t): return 1.0, true)
	var t := 0.12
	while t < LOOP_LEN - 0.35:
		var kind := rng.randf()
		var steps := 1
		var gap := 0.0
		if kind < 0.55:                                 # the next track or two
			steps = rng.randi_range(1, 2)
			gap = 0.008
		elif kind < 0.88:                               # a short move
			steps = rng.randi_range(4, 12)
			gap = rng.randf_range(0.0036, 0.0048)
		else:                                           # across the disk
			steps = rng.randi_range(18, 36)
			gap = rng.randf_range(0.0032, 0.0040)
		_seek(buf, t, steps, gap, rng.randf_range(0.7, 1.0), rng)
		t += steps * gap + rng.randf_range(0.12, 0.5)
	return buf


static func _stop(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(STOP_LEN)
	_motor(buf, rng, func(t): return clampf(1.0 - t / 0.4, 0.0, 1.0), false, 0.12)
	_clunk(buf, 0.06, 0.55, rng)
	return buf


static func _click_sound(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.12)
	_clunk(buf, 0.005, 0.7, rng)
	return buf


static func _silence(seconds: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * RATE))
	return buf


## The motor: a low rumble and hum, swelling a little five times a second as the
## disk turns. level(t) sets how loud it is at time t. seamless: the end joins the
## start smoothly (for the part that repeats). droop: how far the hum falls in
## pitch as it stops.
static func _motor(buf: PackedFloat32Array, rng: RandomNumberGenerator, level: Callable, seamless: bool = false, droop: float = 0.0) -> void:
	var n := buf.size()
	var fade := int(0.15 * RATE) if seamless else 0
	var noise := PackedFloat32Array()
	noise.resize(n + fade)
	var lo := 0.0
	var hi := 0.0
	var a_lo := 1.0 - exp(-TAU * 260.0 / RATE)
	var a_hi := 1.0 - exp(-TAU * 2600.0 / RATE)
	for i in n + fade:
		var x := rng.randf_range(-1.0, 1.0)
		lo += a_lo * (x - lo)
		hi += a_hi * (x - hi)
		noise[i] = lo * 0.55 + (hi - lo) * 0.05            # rumble, and a little hiss
	if seamless:
		for i in fade:
			var k := float(i) / fade
			noise[i] = noise[n + i] * (1.0 - k) + noise[i] * k
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var lv: float = level.call(t)
		if lv <= 0.0:
			continue
		var f := 1.0 - droop * (1.0 - lv)
		phase += TAU * 100.0 * f / RATE
		var turn := 0.86 + 0.14 * sin(TAU * 5.0 * t)
		var hum := 0.020 * sin(phase) + 0.011 * sin(phase * 3.0) + 0.004 * sin(phase * 12.0)
		buf[i] += lv * turn * (noise[i] * 0.45 + hum * 1.4)


## One step of the head: a sharp tick, a ring from the metal, and a soft thump.
static func _step(buf: PackedFloat32Array, at: float, loud: float, rng: RandomNumberGenerator) -> void:
	var s := int(at * RATE)
	var count := int(0.014 * RATE)
	var ring := rng.randf_range(2100.0, 2500.0)
	for j in count:
		var i := s + j
		if i >= buf.size():
			return
		var t := float(j) / RATE
		var v := rng.randf_range(-1.0, 1.0) * exp(-t / 0.0007) * 0.45
		v += sin(TAU * ring * t) * exp(-t / 0.0025) * 0.30
		v += sin(TAU * 185.0 * t) * exp(-t / 0.0060) * 0.42
		buf[i] += v * loud


## The head moving several tracks: one step every gap seconds.
static func _seek(buf: PackedFloat32Array, at: float, steps: int, gap: float, loud: float, rng: RandomNumberGenerator) -> void:
	for k in steps:
		_step(buf, at + k * gap, loud * rng.randf_range(0.85, 1.0), rng)


## The drive starting or stopping: a heavier clunk.
static func _clunk(buf: PackedFloat32Array, at: float, loud: float, rng: RandomNumberGenerator) -> void:
	var s := int(at * RATE)
	var count := int(0.09 * RATE)
	for j in count:
		var i := s + j
		if i >= buf.size():
			return
		var t := float(j) / RATE
		var v := sin(TAU * 78.0 * t) * exp(-t / 0.028) * 0.9
		v += rng.randf_range(-1.0, 1.0) * exp(-t / 0.004) * 0.55
		v += sin(TAU * 950.0 * t) * exp(-t / 0.009) * 0.28
		buf[i] += v * loud


static func _wav(buf: PackedFloat32Array, gain: float, loop_begin: int = -1, loop_end: int = -1) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop_begin >= 0:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = loop_begin
		w.loop_end = loop_end
	return w
