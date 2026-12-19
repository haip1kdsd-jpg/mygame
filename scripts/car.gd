class_name Car
extends VehicleBody3D
## Машина на физике. Три режима: ведёт игрок, ведёт ИИ (трафик) или стоит.
## Перёд машины смотрит на +Z.

const LANE_OFFSET := 3.5    # центр правой полосы от оси дороги
const AI_SPEED := 11.0      # ~40 км/ч

@export var body_color := Color(0.75, 0.1, 0.1)
@export var engine_power := 6000.0
@export var max_speed_kmh := 170.0
@export var brake_power := 30.0
@export var max_steer_deg := 32.0

var driver: Node3D = null
var ai_enabled := false

var _rear_wheels: Array[VehicleWheel3D] = []
var _engine_sound: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D

# ИИ
var _ai_from := Vector2i.ZERO
var _ai_to := Vector2i.ZERO
var _ai_block := 60.0
var _ai_grid := 5
var _ai_points: Array = []
var _ai_blocked := false
var _ai_check := 0.0
var _blocked_time := 0.0
var _stuck_time := 0.0
var _honk_cooldown := 0.0


func _ready() -> void:
	add_to_group("cars")
	mass = 1200.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.1, 0.1)   # низкий центр масс: реже переворачивается
	_build_body()
	for x in [0.85, -0.85]:
		_add_wheel(Vector3(x, 0.5, 1.35), true)
		_rear_wheels.append(_add_wheel(Vector3(x, 0.5, -1.35), false))
	var bank := get_tree().get_first_node_in_group("sound_bank") as SoundBank
	if bank:
		_engine_sound = AudioStreamPlayer3D.new()
		_engine_sound.stream = bank.engine
		_engine_sound.unit_size = 10.0
		_engine_sound.max_distance = 80.0
		_engine_sound.volume_db = -12.0
		add_child(_engine_sound)
		_horn = AudioStreamPlayer3D.new()
		_horn.stream = bank.horn
		_horn.unit_size = 12.0
		_horn.max_distance = 150.0
		add_child(_horn)


func _physics_process(delta: float) -> void:
	_honk_cooldown -= delta
	if driver != null:
		_player_drive(delta)
	elif ai_enabled:
		_ai_drive(delta)
	else:
		engine_force = 0.0
		steering = move_toward(steering, 0.0, delta)
		brake = 5.0
		if _engine_sound and _engine_sound.playing:
			_engine_sound.stop()


# --- Игрок за рулём ---------------------------------------------------------------

func _player_drive(delta: float) -> void:
	var throttle := Input.get_axis("move_back", "move_forward")
	var steer_input := Input.get_axis("move_right", "move_left")
	var forward_speed := linear_velocity.dot(global_transform.basis.z)
	var speed_kmh := linear_velocity.length() * 3.6

	# На скорости руль поворачивается меньше
	var steer_limit := deg_to_rad(max_steer_deg) * clampf(1.0 - speed_kmh / 250.0, 0.35, 1.0)
	steering = move_toward(steering, steer_input * steer_limit, 2.5 * delta)

	var force := 0.0
	var brake_force := 0.0
	if throttle > 0.0:
		if forward_speed < -1.0:
			brake_force = brake_power
		else:
			force = throttle * engine_power
	elif throttle < 0.0:
		if forward_speed > 1.0:
			brake_force = brake_power
		else:
			force = throttle * engine_power * 0.5   # задний ход
	if speed_kmh > max_speed_kmh:
		force = 0.0
	engine_force = force
	brake = brake_force
	_update_engine_sound(speed_kmh, absf(throttle), -10.0, delta)

	if Input.is_action_pressed("handbrake"):
		for w in _rear_wheels:
			w.brake = brake_power * 1.5

	# R: поставить машину на колёса, если перевернулась
	if Input.is_action_just_pressed("flip_car") and global_transform.basis.y.y < 0.5:
		global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y),
				global_position + Vector3.UP * 1.5)
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO


# --- ИИ-водитель ---------------------------------------------------------------

## Начать ездить по дорогам: машина стоит на участке from → to (номера перекрёстков).
func start_ai(from: Vector2i, to: Vector2i, block: float, grid: int) -> void:
	ai_enabled = true
	_ai_block = block
	_ai_grid = grid
	_ai_from = from
	_ai_to = to
	_ai_points = [_lane_point(from, to, false)]
	_stuck_time = 0.0
	_blocked_time = 0.0


func is_stuck() -> bool:
	return _stuck_time > 8.0 or global_transform.basis.y.y < 0.3


func _ai_drive(delta: float) -> void:
	if _ai_points.size() < 2:
		_ai_next_segment()
	var target: Vector3 = _ai_points[0]
	var local := to_local(target)
	if Vector2(local.x, local.z).length() < 7.0:
		_ai_points.pop_front()
		target = _ai_points[0]
		local = to_local(target)

	# Руль: целимся в следующую точку полосы
	var max_steer := deg_to_rad(max_steer_deg)
	var steer_target := clampf(atan2(local.x, local.z), -max_steer, max_steer)
	steering = move_toward(steering, steer_target, 2.0 * delta)

	var speed := linear_velocity.length()
	var desired := AI_SPEED * clampf(1.0 - absf(steer_target) * 1.5, 0.4, 1.0)
	# Притормозить перед поворотом на перекрёстке
	if _ai_points.size() >= 2 and local.length() < 20.0:
		var p0: Vector3 = _ai_points[0]
		var p1: Vector3 = _ai_points[1]
		var approach := Vector2(p0.x - global_position.x, p0.z - global_position.z)
		var next := Vector2(p1.x - p0.x, p1.z - p0.z)
		if absf(approach.angle_to(next)) > 0.5:
			desired = minf(desired, 6.0)

	# Препятствие впереди: стоим и сигналим. Если долго стоим, пробуем объехать.
	_ai_check -= delta
	if _ai_check <= 0.0:
		_ai_check = 0.1
		_ai_blocked = _obstacle_ahead()
	if _ai_blocked:
		_blocked_time += delta
		if _blocked_time > 3.0:
			_honk()
		if _blocked_time < 8.0:
			desired = 0.0
		elif _blocked_time > 11.0:
			_blocked_time = 0.0
	else:
		_blocked_time = 0.0

	var force := 0.0
	var brake_force := 0.0
	if speed < desired - 0.5:
		force = engine_power * 0.6 * clampf((desired - speed) / 3.0, 0.2, 1.0)
	elif speed > desired + 1.0:
		brake_force = brake_power * 0.4
	if desired == 0.0 and speed < 1.0:
		brake_force = brake_power
	engine_force = force
	brake = brake_force

	if speed < 0.5 and not _ai_blocked:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	_update_engine_sound(speed * 3.6, 0.3 if force > 0.0 else 0.0, -16.0, delta)


func _ai_next_segment() -> void:
	var options := []
	for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = _ai_to + step
		if absi(n.x) <= _ai_grid and absi(n.y) <= _ai_grid and n != _ai_from:
			options.append(n)
	var straight: Vector2i = _ai_to + (_ai_to - _ai_from)
	var next: Vector2i = options[randi() % options.size()]
	if options.has(straight) and randf() < 0.5:
		next = straight
	_ai_from = _ai_to
	_ai_to = next
	_ai_points.append(_lane_point(_ai_from, _ai_to, true))
	_ai_points.append(_lane_point(_ai_from, _ai_to, false))


func _lane_point(from: Vector2i, to: Vector2i, start: bool) -> Vector3:
	var a := Vector2(from) * _ai_block
	var b := Vector2(to) * _ai_block
	var d := (b - a).normalized()
	var right := Vector2(-d.y, d.x) * LANE_OFFSET
	var p := (a + d * 10.0 if start else b - d * 10.0) + right
	return Vector3(p.x, 0.0, p.y)


func _obstacle_ahead() -> bool:
	var look := 7.0 + linear_velocity.length() * 1.3
	for group in ["cars", "player"]:
		for o in get_tree().get_nodes_in_group(group):
			if o == self:
				continue
			var op: Vector3 = o.global_position
			if op.distance_squared_to(global_position) > (look + 3.0) * (look + 3.0):
				continue
			var rel := to_local(op)
			if rel.z > 1.0 and rel.z < look and absf(rel.x) < 2.3:
				return true
	return false


func _honk() -> void:
	if _horn and _honk_cooldown <= 0.0:
		_horn.pitch_scale = randf_range(0.85, 1.15)
		_horn.play()
		_honk_cooldown = randf_range(4.0, 8.0)


# --- Звук мотора ---------------------------------------------------------------

func _update_engine_sound(speed_kmh: float, throttle: float, base_db: float, delta: float) -> void:
	if _engine_sound == null:
		return
	if not _engine_sound.playing:
		_engine_sound.play()
	# Пять «передач»: обороты растут и падают при переключении
	var g := speed_kmh / max_speed_kmh * 5.0
	var gear := floorf(minf(g, 4.99))
	var rpm := g - gear
	var target := 0.9 + gear * 0.15 + rpm * 1.3 + throttle * 0.15
	var k := clampf(8.0 * delta, 0.0, 1.0)
	_engine_sound.pitch_scale = lerpf(_engine_sound.pitch_scale, target, k)
	_engine_sound.volume_db = lerpf(_engine_sound.volume_db, base_db + throttle * 6.0, k)


# --- Внешний вид ---------------------------------------------------------------

func _build_body() -> void:
	_add_box_collision(Vector3(1.8, 0.7, 4.2), Vector3(0, 0.75, 0))
	_add_box_collision(Vector3(1.6, 0.55, 2.0), Vector3(0, 1.37, -0.2))
	_add_box_mesh(Vector3(1.8, 0.7, 4.2), Vector3(0, 0.75, 0), _mat(body_color, 0.3))
	_add_box_mesh(Vector3(1.6, 0.55, 2.0), Vector3(0, 1.37, -0.2), _mat(Color(0.1, 0.12, 0.15), 0.1))
	# Фары и стопы
	var head := _mat(Color(1, 0.95, 0.8), 0.2, Color(1, 0.95, 0.8))
	var tail := _mat(Color(0.8, 0.05, 0.05), 0.2, Color(1, 0.1, 0.1))
	for x in [0.6, -0.6]:
		_add_box_mesh(Vector3(0.4, 0.15, 0.05), Vector3(x, 0.85, 2.11), head)
		_add_box_mesh(Vector3(0.4, 0.15, 0.05), Vector3(x, 0.85, -2.11), tail)


func _add_wheel(pos: Vector3, front: bool) -> VehicleWheel3D:
	var w := VehicleWheel3D.new()
	w.position = pos
	w.use_as_steering = front
	w.use_as_traction = not front     # задний привод: можно дрифтить
	w.wheel_radius = 0.38
	w.wheel_rest_length = 0.3
	w.suspension_travel = 0.25
	w.suspension_stiffness = 40.0
	w.suspension_max_force = 15000.0
	w.damping_compression = 2.0
	w.damping_relaxation = 2.5
	w.wheel_friction_slip = 3.2 if front else 2.8
	w.wheel_roll_influence = 0.1
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.38
	cyl.bottom_radius = 0.38
	cyl.height = 0.26
	mesh.mesh = cyl
	mesh.rotation_degrees.z = 90
	mesh.material_override = _mat(Color(0.05, 0.05, 0.05), 0.9)
	w.add_child(mesh)
	add_child(w)
	return w


func _add_box_collision(size: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = pos
	add_child(col)


func _add_box_mesh(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.position = pos
	mesh.material_override = mat
	add_child(mesh)


func _mat(color: Color, roughness: float, emission := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.3 if roughness < 0.5 else 0.0
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 2.0
	return m
