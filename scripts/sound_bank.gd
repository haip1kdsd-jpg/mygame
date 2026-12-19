class_name SoundBank
extends Node
## Процедурные звуки: генерируются кодом при запуске, без аудиофайлов.
## Позже их можно заменить настоящими записями (.ogg / .wav).

const RATE := 22050

var wind: AudioStreamWAV
var city: AudioStreamWAV
var waves: AudioStreamWAV
var engine: AudioStreamWAV
var horn: AudioStreamWAV
var siren: AudioStreamWAV
var birds: Array = []

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("sound_bank")
	_rng.seed = 7
	wind = _to_wav(_make_wind(8.0), true)
	city = _to_wav(_make_city(8.0), true)
	waves = _to_wav(_make_waves(12.0), true)
	engine = _to_wav(_make_engine(1.0), true)
	horn = _to_wav(_make_horn(0.7), false)
	siren = _to_wav(_make_siren(4.0), false)
	for i in 4:
		birds.append(_to_wav(_make_bird(), false))


# --- Петли (зацикленные фоны) ---------------------------------------------

func _make_wind(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var fade := RATE / 2
	var s := PackedFloat32Array()
	s.resize(n + fade)
	var lp := 0.0
	var lp2 := 0.0
	for i in n + fade:
		var t := float(i) / RATE
		# Порывы: медленная волна громкости и «яркости»
		var gust := 0.5 + 0.5 * sin(TAU * t * 2.0 / seconds) * sin(TAU * t * 3.0 / seconds + 1.0)
		var a := 0.004 + 0.02 * gust
		lp += a * (_rng.randf_range(-1.0, 1.0) - lp)
		lp2 += a * (lp - lp2)
		s[i] = lp2 * (0.3 + gust)
	return _normalize(_loop(s, n, fade), 0.7)


func _make_city(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var fade := RATE / 2
	var s := PackedFloat32Array()
	s.resize(n + fade)
	var brown := 0.0
	var lp := 0.0
	var lp_slow := 0.0
	for i in n + fade:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		brown = (brown + noise * 0.02) * 0.998          # низкий гул
		lp += 0.08 * (noise - lp)
		lp_slow += 0.01 * (lp - lp_slow)
		var hiss := lp - lp_slow                          # шорох шин вдалеке
		var swell := 0.6 + 0.4 * sin(TAU * t * 3.0 / seconds) * sin(TAU * t * 5.0 / seconds)
		s[i] = brown + hiss * 0.8 * swell
	return _normalize(_loop(s, n, fade), 0.6)


func _make_waves(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var fade := RATE / 2
	var s := PackedFloat32Array()
	s.resize(n + fade)
	var lp := 0.0
	var lp2 := 0.0
	for i in n + fade:
		var t := float(i) / RATE
		var ph := fmod(t, seconds / 2.0) / (seconds / 2.0)   # две волны за петлю
		var env := pow(sin(PI * ph), 2.0)
		var a := 0.02 + 0.2 * env
		lp += a * (_rng.randf_range(-1.0, 1.0) - lp)
		lp2 += 0.3 * (lp - lp2)
		s[i] = lp2 * (0.15 + env)
	return _normalize(_loop(s, n, fade), 0.8)


func _make_engine(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var fade := RATE / 10
	var s := PackedFloat32Array()
	s.resize(n + fade)
	var lp := 0.0
	for i in n + fade:
		var t := float(i) / RATE
		var ph := TAU * 40.0 * t                          # 40 Гц: холостые обороты
		var v := sin(ph) + 0.6 * sin(2.0 * ph + 0.3) + 0.4 * sin(3.0 * ph + 0.8) \
				+ 0.25 * sin(4.0 * ph) + 0.15 * sin(6.0 * ph)
		v *= 0.8 + 0.2 * sin(ph * 0.5)                   # «рокот» цилиндров
		lp += 0.2 * (_rng.randf_range(-1.0, 1.0) - lp)
		s[i] = tanh((v + lp * 0.6) * 0.7)
	return _normalize(_loop(s, n, fade), 0.7)


# --- Одиночные звуки ---------------------------------------------------------

func _make_horn(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.02) * minf(1.0, (dur - t) / 0.08)
		var v := 0.0
		for f in [392.0, 494.0]:
			for h in [1.0, 2.0, 3.0, 4.0, 5.0]:
				v += sin(TAU * f * h * t) / h
		s[i] = tanh(v * 0.8) * env
	return _normalize(s, 0.8)


func _make_siren(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 700.0 + 450.0 * (0.5 - 0.5 * cos(TAU * t / 2.0))
		phase += TAU * f / RATE
		var env := minf(1.0, t / 0.3) * minf(1.0, (dur - t) / 0.5)
		s[i] = (sin(phase) + 0.3 * sin(2.0 * phase)) * env
	return _normalize(s, 0.7)


func _make_bird() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	var base := _rng.randf_range(2500.0, 4200.0)
	var phase := 0.0
	for syl in _rng.randi_range(2, 5):
		var dur := _rng.randf_range(0.06, 0.15)
		var f_start := base * _rng.randf_range(0.8, 1.2)
		var f_end := f_start * _rng.randf_range(0.6, 1.5)
		var n := int(dur * RATE)
		for i in n:
			var k := float(i) / n
			phase += TAU * lerpf(f_start, f_end, k) / RATE
			s.append(sin(phase) * sin(PI * k))
		for i in int(_rng.randf_range(0.04, 0.1) * RATE):
			s.append(0.0)
	return _normalize(s, 0.6)


# --- Помощники ---------------------------------------------------------------

func _loop(s: PackedFloat32Array, n: int, fade: int) -> PackedFloat32Array:
	# Склейка конца с началом, чтобы петля звучала без щелчка
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = s[i]
	for i in fade:
		var k := float(i) / fade
		out[i] = s[i] * k + s[n + i] * (1.0 - k)
	return out


func _normalize(s: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var m := 0.0001
	for v in s:
		m = maxf(m, absf(v))
	var k := peak / m
	for i in s.size():
		s[i] *= k
	return s


func _to_wav(s: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w
