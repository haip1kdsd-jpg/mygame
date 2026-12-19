class_name Player
extends CharacterBody3D
## Лео Корвин: ходьба, камера от третьего лица, посадка в машину и выход.

const WALK_SPEED := 4.5
const RUN_SPEED := 8.5
const JUMP_VELOCITY := 5.0
const MOUSE_SENS := 0.0025
const ENTER_DISTANCE := 4.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var current_car: Car = null

var _collision: CollisionShape3D
var _model: Node3D
var _cam_pivot: Node3D
var _spring: SpringArm3D
var _camera: Camera3D
var _mouse_idle := 0.0
var _hud: Hud


func _ready() -> void:
	add_to_group("player")
	_hud = get_tree().get_first_node_in_group("hud")
	_build_body()
	_build_camera()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_body() -> void:
	_collision = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	_collision.shape = shape
	_collision.position.y = 0.9
	add_child(_collision)

	collision_mask = 1 | 2   # мир + прохожие (в них Лео упирается)

	# Модель Лео: кожаная куртка, джинсы
	var textures := get_tree().get_first_node_in_group("textures") as TextureBank
	var human := Humanoid.new()
	_model = human
	add_child(human)
	human.build(textures.leo_look())


func _build_camera() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.top_level = true   # камера не крутится вместе с телом
	_cam_pivot.position = position + Vector3.UP * 1.6
	add_child(_cam_pivot)
	_spring = SpringArm3D.new()
	_spring.spring_length = 4.0
	_spring.margin = 0.2
	_spring.rotation.x = deg_to_rad(-15)
	_spring.add_excluded_object(get_rid())
	_cam_pivot.add_child(_spring)
	_camera = Camera3D.new()
	_camera.fov = 70
	_spring.add_child(_camera)
	_camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_cam_pivot.rotation.y -= motion.relative.x * MOUSE_SENS
		_spring.rotation.x = clampf(_spring.rotation.x - motion.relative.y * MOUSE_SENS,
				deg_to_rad(-70), deg_to_rad(25))
		_mouse_idle = 0.0
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact"):
		if current_car:
			_exit_car()
		else:
			_try_enter_car()


func _process(delta: float) -> void:
	var target: Vector3
	if current_car:
		target = current_car.global_position + Vector3.UP * 1.8
		_spring.spring_length = lerpf(_spring.spring_length, 7.0, 3.0 * delta)
		# Если мышь не трогали, камера сама заходит за машину
		_mouse_idle += delta
		if _mouse_idle > 1.5 and current_car.linear_velocity.length() > 3.0:
			var behind := current_car.global_rotation.y + PI
			_cam_pivot.rotation.y = lerp_angle(_cam_pivot.rotation.y, behind, 2.5 * delta)
		_hud.set_speed(current_car.linear_velocity.length() * 3.6)
		_hud.set_hint("")
	else:
		target = global_position + Vector3.UP * 1.6
		_spring.spring_length = lerpf(_spring.spring_length, 4.0, 3.0 * delta)
		_hud.set_speed(-1.0)
		_hud.set_hint("E — сесть в машину" if _find_nearest_car() else "")
	_cam_pivot.global_position = _cam_pivot.global_position.lerp(target, clampf(20.0 * delta, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if current_car:
		global_position = current_car.global_position
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (Basis(Vector3.UP, _cam_pivot.rotation.y) * Vector3(input.x, 0.0, input.y)).normalized()
	var speed := RUN_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	if dir != Vector3.ZERO:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
	move_and_slide()
	(_model as Humanoid).animate(Vector2(velocity.x, velocity.z).length(), delta)


## Куда смотрит камера (для миникарты).
func get_camera_yaw() -> float:
	return _cam_pivot.rotation.y


## Куда направлен Лео или его машина.
func get_heading() -> Vector3:
	if current_car:
		return current_car.global_transform.basis.z
	return -_model.global_transform.basis.z


func _find_nearest_car() -> Car:
	var best: Car = null
	var best_d := ENTER_DISTANCE
	for c in get_tree().get_nodes_in_group("cars"):
		var d: float = global_position.distance_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best


func _try_enter_car() -> void:
	var car := _find_nearest_car()
	if car == null:
		return
	if car.ai_enabled:
		# Угон: водитель выскакивает и убегает
		car.ai_enabled = false
		var traffic = get_tree().get_first_node_in_group("traffic")
		if traffic:
			traffic.eject_driver(car.global_transform * Vector3(1.6, 0.0, 0.3))
	current_car = car
	car.driver = self
	_spring.add_excluded_object(car.get_rid())
	_collision.disabled = true
	_model.visible = false
	velocity = Vector3.ZERO


func _exit_car() -> void:
	var car := current_car
	current_car = null
	car.driver = null
	_spring.remove_excluded_object(car.get_rid())
	# Выходим с левой (водительской) стороны
	global_position = car.global_transform * Vector3(1.6, 0.3, 0.3)
	_model.rotation.y = car.global_rotation.y + PI
	_collision.disabled = false
	_model.visible = true
	velocity = Vector3.ZERO

