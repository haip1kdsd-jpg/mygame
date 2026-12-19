class_name TrafficManager
extends Node
## Трафик и прохожие: создаёт ИИ-машины на дорогах и людей на тротуарах,
## следит, чтобы машин было достаточно, и возвращает застрявшие на дорогу.

const CAR_COUNT := 18
const ACTIVE_RADIUS := 180.0   # дальше этого прохожие «спят» и не рисуются
const CAR_COLORS := [
	Color(0.75, 0.08, 0.08), Color(0.1, 0.25, 0.7), Color(0.9, 0.9, 0.88),
	Color(0.1, 0.1, 0.1), Color(0.95, 0.75, 0.1), Color(0.15, 0.5, 0.3),
	Color(0.5, 0.52, 0.55), Color(0.4, 0.15, 0.1), Color(0.85, 0.45, 0.1),
]

var player: Player
var city: Node
var cars: Array = []      # все машины (обновляется каждый кадр, нужно прохожим)

var _rng := RandomNumberGenerator.new()
var _textures: TextureBank
var _check_timer := 2.0


func _ready() -> void:
	add_to_group("traffic")
	_rng.randomize()
	_textures = get_tree().get_first_node_in_group("textures")
	for i in CAR_COUNT:
		_spawn_car(false)
	_spawn_pedestrians()


func _process(delta: float) -> void:
	cars = get_tree().get_nodes_in_group("cars")
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 2.0
	var ai_count := 0
	for c in cars:
		if not c.ai_enabled:
			continue
		ai_count += 1
		if c.is_stuck() and c.global_position.distance_to(player.global_position) > 70.0:
			_place_on_road(c, true)
	if ai_count < CAR_COUNT:
		_spawn_car(true)


func is_far(pos: Vector3) -> bool:
	return pos.distance_squared_to(player.global_position) > ACTIVE_RADIUS * ACTIVE_RADIUS


## Водитель угнанной машины выскакивает и убегает.
func eject_driver(pos: Vector3) -> void:
	var b: float = city.map_block
	var g: int = city.map_grid
	var cx := clampi(int(floor(pos.x / b)), -g, g - 1)
	var cz := clampi(int(floor(pos.z / b)), -g, g - 1)
	var ped := Pedestrian.new()
	ped.setup(_textures.random_look(_rng), Vector3((cx + 0.5) * b, 0, (cz + 0.5) * b), self, pos)
	add_child(ped)


func _spawn_pedestrians() -> void:
	for c in city.map_blocks:
		var center: Vector3 = c
		var downtown := clampf(1.0 - center.length() / city.island_half, 0.0, 1.0)
		var count := 0
		if _rng.randf() < 0.65:
			count += 1
		if _rng.randf() < downtown:
			count += 1
		for i in count:
			var ped := Pedestrian.new()
			ped.setup(_textures.random_look(_rng), center, self)
			add_child(ped)


func _spawn_car(far_from_player: bool) -> void:
	var car := Car.new()
	car.body_color = CAR_COLORS[_rng.randi() % CAR_COLORS.size()]
	add_child(car)
	if not _place_on_road(car, far_from_player):
		car.queue_free()


func _place_on_road(car: Car, far_from_player: bool) -> bool:
	var g: int = city.map_grid
	for attempt in 20:
		var from := Vector2i(_rng.randi_range(-g, g), _rng.randi_range(-g, g))
		var steps := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		var to: Vector2i = from + steps[_rng.randi() % 4]
		if absi(to.x) > g or absi(to.y) > g:
			continue
		var b: float = city.map_block
		var a := Vector2(from) * b
		var e := Vector2(to) * b
		var d := (e - a).normalized()
		var p := a.lerp(e, _rng.randf_range(0.3, 0.7)) + Vector2(-d.y, d.x) * Car.LANE_OFFSET
		var pos := Vector3(p.x, 0.8, p.y)
		if far_from_player and pos.distance_to(player.global_position) < 80.0:
			continue
		if _occupied(pos, car):
			continue
		car.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), pos)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.start_ai(from, to, b, g)
		return true
	return false


func _occupied(pos: Vector3, except: Node) -> bool:
	for c in get_tree().get_nodes_in_group("cars"):
		if c != except and c.global_position.distance_to(pos) < 12.0:
			return true
	return false
