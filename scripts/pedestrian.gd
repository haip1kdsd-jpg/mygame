class_name Pedestrian
extends CharacterBody3D
## Прохожий: гуляет по тротуару вокруг своего квартала, иногда останавливается.
## Если сбить машиной, отлетает, лежит, потом встаёт и в панике убегает.

enum { WALK, IDLE, KNOCKED, LYING, RETURN, PANIC }

const RING := 21.5          # тропинка: 21,5 м от центра квартала (на тротуаре)
const SIDEWALK_Y := 0.15
const CORNERS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

var center := Vector3.ZERO
var manager: Node            # TrafficManager

var _look: Dictionary
var _body: Humanoid
var _t := 0.0
var _dir := 1.0
var _speed := 1.3
var _state := WALK
var _timer := 0.0
var _vel := Vector3.ZERO
var _spawn_at := Vector3.INF
var _rng := RandomNumberGenerator.new()


## Вызвать до add_child. spawn_at: если задан, человек появляется там и убегает
## (например, водитель, которого выкинули из машины).
func setup(look: Dictionary, block_center: Vector3, mgr: Node, spawn_at := Vector3.INF) -> void:
	_look = look
	center = block_center
	manager = mgr
	_spawn_at = spawn_at


func _ready() -> void:
	add_to_group("peds")
	collision_layer = 2   # Лео в них упирается, машины проходят (удар считаем сами)
	collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.7
	col.shape = shape
	col.position.y = 0.85
	add_child(col)

	_body = Humanoid.new()
	add_child(_body)
	_body.build(_look)

	_rng.randomize()
	_speed = _rng.randf_range(1.0, 1.6)
	_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_timer = _rng.randf_range(5.0, 20.0)
	if _spawn_at != Vector3.INF:
		global_position = _spawn_at
		_state = RETURN
		_timer = 0.0
	else:
		_t = _rng.randf() * RING * 8.0
		global_position = _ring_point(_t)


func _process(delta: float) -> void:
	if manager.is_far(global_position):
		visible = false
		return
	visible = true

	match _state:
		WALK, PANIC:
			var speed := _speed if _state == WALK else 4.5
			var prev := global_position
			_t += _dir * speed * delta
			global_position = _ring_point(_t)
			_face(global_position - prev)
			_body.animate(speed, delta)
			_timer -= delta
			if _timer <= 0.0:
				if _state == PANIC:
					_state = WALK
				elif _rng.randf() < 0.3:
					_state = IDLE
					_timer = _rng.randf_range(2.0, 5.0)
					_check_hits()
					return
				elif _rng.randf() < 0.3:
					_dir = -_dir
				_timer = _rng.randf_range(6.0, 20.0)
			_check_hits()
		IDLE:
			_body.animate(0.0, delta)
			_timer -= delta
			if _timer <= 0.0:
				_state = WALK
				_timer = _rng.randf_range(6.0, 20.0)
			_check_hits()
		KNOCKED:
			_vel.y -= 9.8 * delta
			global_position += _vel * delta
			_body.rotation.x -= 7.0 * delta
			var ground := _ground_height()
			if global_position.y <= ground and _vel.y < 0.0:
				global_position.y = ground
				_body.set_fallen(true)
				_state = LYING
				_timer = 4.0
		LYING:
			_timer -= delta
			if _timer <= 0.0:
				_body.set_fallen(false)
				_state = RETURN
		RETURN:
			# Дойти до ближайшей точки тротуара, потом убегать
			var t := _ring_param(global_position)
			var target := _ring_point(t)
			var to := target - global_position
			to.y = 0.0
			if to.length() < 0.3:
				global_position = target
				_t = t
				_start_panic()
			else:
				var step := to.normalized() * 3.0 * delta
				global_position += step
				global_position.y = lerpf(global_position.y, target.y, 0.2)
				_face(step)
				_body.animate(3.0, delta)


func _start_panic() -> void:
	_state = PANIC
	_timer = 6.0
	# Бежим в сторону, которая дальше от Лео
	var player_pos: Vector3 = manager.player.global_position
	var ahead := _ring_point(_t + 2.0).distance_to(player_pos)
	var back := _ring_point(_t - 2.0).distance_to(player_pos)
	_dir = 1.0 if ahead > back else -1.0


func _check_hits() -> void:
	for c in manager.cars:
		var v: Vector3 = c.linear_velocity
		if v.length_squared() < 16.0:
			continue
		if c.global_position.distance_squared_to(global_position) > 20.0:
			continue
		var rel: Vector3 = c.to_local(global_position + Vector3.UP * 0.9)
		if absf(rel.x) < 1.3 and absf(rel.z) < 2.6:
			_state = KNOCKED
			_vel = v * 0.8 + Vector3.UP * (2.5 + v.length() * 0.15)
			return


func _ground_height() -> float:
	var l := global_position - center
	return SIDEWALK_Y if absf(l.x) < 23.0 and absf(l.z) < 23.0 else 0.0


func _face(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.0005:
		rotation.y = atan2(-dir.x, -dir.z)


func _ring_point(t: float) -> Vector3:
	var side_len := RING * 2.0
	t = fposmod(t, side_len * 4.0)
	var side := int(t / side_len)
	var a: Vector2 = CORNERS[side] * RING
	var b: Vector2 = CORNERS[(side + 1) % 4] * RING
	var p := a.lerp(b, (t - side * side_len) / side_len)
	return Vector3(center.x + p.x, SIDEWALK_Y, center.z + p.y)


func _ring_param(pos: Vector3) -> float:
	var l := Vector2(pos.x - center.x, pos.z - center.z)
	var best_t := 0.0
	var best_d := INF
	for side in 4:
		var a: Vector2 = CORNERS[side] * RING
		var b: Vector2 = CORNERS[(side + 1) % 4] * RING
		var ab := b - a
		var k := clampf((l - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := l.distance_to(a + ab * k)
		if d < best_d:
			best_d = d
			best_t = (side + k) * RING * 2.0
	return best_t
