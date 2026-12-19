class_name Ambience
extends Node
## Звуки мира: ветер, море у берега, гул города в центре,
## птицы в парках, чайки у воды, гудки и далёкие сирены.

var player: Player
var city: Node   # main.gd: данные карты

var _bank: SoundBank
var _wind: AudioStreamPlayer
var _city: AudioStreamPlayer
var _waves: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _bird_timer := 2.0
var _horn_timer := 6.0
var _siren_timer := 25.0


func _ready() -> void:
	_rng.randomize()
	_bank = get_tree().get_first_node_in_group("sound_bank")
	_wind = _loop_player(_bank.wind)
	_city = _loop_player(_bank.city)
	_waves = _loop_player(_bank.waves)


func _process(delta: float) -> void:
	var pos := player.global_position
	var half: float = city.island_half
	var shore_dist := half - maxf(absf(pos.x), absf(pos.z))
	var near_sea := clampf(1.0 - shore_dist / 120.0, 0.0, 1.0)
	var downtown := clampf(1.0 - Vector2(pos.x, pos.z).length() / half, 0.0, 1.0)
	var muffle := 0.55 if player.current_car else 1.0   # в машине тише

	_fade(_city, (0.12 + 0.55 * downtown) * (1.0 - 0.7 * near_sea) * muffle, delta)
	_fade(_waves, near_sea * 0.9 * muffle, delta)
	_fade(_wind, (0.12 + 0.3 * near_sea + clampf(pos.y / 40.0, 0.0, 0.4)) * muffle, delta)

	_bird_timer -= delta
	if _bird_timer <= 0.0:
		_bird_timer = _rng.randf_range(1.5, 5.0)
		_play_bird(pos, near_sea)

	_horn_timer -= delta
	if _horn_timer <= 0.0:
		_horn_timer = _rng.randf_range(4.0, 14.0)
		if near_sea < 0.8:
			_spawn_3d(_bank.horn, pos + _random_offset(40.0, 110.0, 1.0), 12.0, 200.0, -6.0,
					_rng.randf_range(0.85, 1.15))

	_siren_timer -= delta
	if _siren_timer <= 0.0:
		_siren_timer = _rng.randf_range(25.0, 60.0)
		_spawn_3d(_bank.siren, pos + _random_offset(150.0, 300.0, 5.0), 60.0, 500.0, -2.0, 1.0)


func _play_bird(pos: Vector3, near_sea: float) -> void:
	var bird: AudioStreamWAV = _bank.birds[_rng.randi() % _bank.birds.size()]
	# Чайки у моря: тот же звук, только ниже
	if near_sea > 0.5 and _rng.randf() < 0.6:
		_spawn_3d(bird, pos + _random_offset(20.0, 60.0, 15.0), 15.0, 150.0, -4.0,
				_rng.randf_range(0.4, 0.5))
		return
	# Птицы в ближайшем парке
	for r in city.map_parks:
		var c: Vector2 = r.get_center()
		if c.distance_to(Vector2(pos.x, pos.z)) < 150.0:
			var spot := Vector3(c.x + _rng.randf_range(-15, 15), 5.0, c.y + _rng.randf_range(-15, 15))
			_spawn_3d(bird, spot, 8.0, 120.0, -4.0, _rng.randf_range(0.9, 1.2))
			return
	# Городские воробьи на крышах, пореже
	if _rng.randf() < 0.35:
		_spawn_3d(bird, pos + _random_offset(25.0, 60.0, 12.0), 8.0, 100.0, -8.0,
				_rng.randf_range(0.9, 1.3))


func _random_offset(min_d: float, max_d: float, height: float) -> Vector3:
	var a := _rng.randf() * TAU
	var d := _rng.randf_range(min_d, max_d)
	return Vector3(cos(a) * d, height, sin(a) * d)


func _spawn_3d(stream: AudioStream, pos: Vector3, unit_size: float, max_dist: float,
		volume_db: float, pitch: float) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = stream
	s.unit_size = unit_size
	s.max_distance = max_dist
	s.volume_db = volume_db
	s.pitch_scale = pitch
	s.position = pos
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


func _loop_player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p


func _fade(p: AudioStreamPlayer, gain: float, delta: float) -> void:
	var current := db_to_linear(p.volume_db)
	var next := lerpf(current, gain, clampf(delta * 2.0, 0.0, 1.0))
	p.volume_db = linear_to_db(maxf(next, 0.0001))
