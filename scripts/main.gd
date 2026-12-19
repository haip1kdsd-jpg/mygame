extends Node3D
## Точка входа прототипа Riviera Bay.
## Строит остров Солтворк: дороги, дома с фасадами, парки, пляж и море.
## Ставит Лео, машины, трафик, прохожих, звуки и запускает миссии.

const BLOCK := 60.0      # расстояние между осями дорог (м)
const ROAD := 14.0       # ширина дороги (м)
const GRID := 5          # кварталов в каждую сторону от центра
const FLOOR_H := 3.2     # высота этажа (совпадает с текстурой фасада)
const BAY_W := 3.0       # ширина окна-пролёта (совпадает с текстурой фасада)

const ROAD_LINE := Color(0.85, 0.7, 0.15)
const PARKED_COLORS := [
	Color(0.75, 0.08, 0.08), Color(0.1, 0.25, 0.7), Color(0.9, 0.9, 0.88),
	Color(0.1, 0.1, 0.1), Color(0.95, 0.75, 0.1), Color(0.15, 0.5, 0.3),
]

# Данные для миникарты, навигатора, трафика и звуков (координаты X/Z мира)
var map_block := BLOCK
var map_grid := GRID
var map_road := ROAD
var island_half := BLOCK * GRID + 40.0   # примерно где начинается вода
var map_roads: Array = []
var map_buildings: Array = []
var map_parks: Array = []
var map_blocks: Array = []               # центры кварталов (Vector3)

var _rng := RandomNumberGenerator.new()
var _materials := {}
var _tex: TextureBank
var _water_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("city")
	_rng.seed = 1984
	_setup_input()

	_tex = TextureBank.new()          # первым: текстуры нужны всем
	add_child(_tex)
	var sounds := SoundBank.new()     # до машин: им нужен звук мотора
	add_child(sounds)

	_build_environment()
	_build_city()
	_build_shore()
	_build_ramps()

	var hud := Hud.new()
	add_child(hud)

	var player := Player.new()
	player.name = "Leo"
	player.position = Vector3(9, 1, 9)   # на тротуаре у перекрёстка
	add_child(player)

	# Припаркованные машины у обочины: позиция и поворот (0 = смотрит на +Z)
	var spots := [
		[Vector3(-6.2, 1, 16), 0.0],
		[Vector3(6.2, 1, 26), PI],
		[Vector3(16, 1, -6.2), PI / 2],
		[Vector3(66.2, 1, 30), 0.0],
		[Vector3(-66.2, 1, -30), PI],
		[Vector3(30, 1, -66.2), PI / 2],
	]
	for i in spots.size():
		_spawn_car(spots[i][0], spots[i][1], PARKED_COLORS[i % PARKED_COLORS.size()])

	var traffic := TrafficManager.new()
	traffic.player = player
	traffic.city = self
	add_child(traffic)

	var missions := MissionManager.new()
	missions.player = player
	missions.hud = hud
	add_child(missions)

	var ambience := Ambience.new()
	ambience.player = player
	ambience.city = self
	add_child(ambience)


func _process(delta: float) -> void:
	# Рябь на воде
	_water_mat.uv1_offset += Vector3(delta * 0.004, delta * 0.0025, 0.0)


# --- Управление -------------------------------------------------------------

func _setup_input() -> void:
	# physical_keycode: клавиши работают и на русской раскладке
	_bind("move_forward", [KEY_W, KEY_UP])
	_bind("move_back", [KEY_S, KEY_DOWN])
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("jump", [KEY_SPACE])
	_bind("handbrake", [KEY_SPACE])
	_bind("sprint", [KEY_SHIFT])
	_bind("interact", [KEY_E, KEY_F])
	_bind("flip_car", [KEY_R])


func _bind(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# --- Свет и атмосфера --------------------------------------------------------

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.45, 0.8)
	sky_mat.sky_horizon_color = Color(0.85, 0.75, 0.65)
	sky_mat.ground_horizon_color = Color(0.85, 0.75, 0.65)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.glow_enabled = true
	env.sdfgi_enabled = true          # глобальное освещение
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.75, 0.7)
	env.fog_density = 0.0015
	env.fog_aerial_perspective = 0.6

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)   # предвечернее солнце
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	add_child(sun)


# --- Город -------------------------------------------------------------------

func _build_city() -> void:
	var inner := island_half - 20.0
	_box_m(Vector3(inner * 2, 1, inner * 2), Vector3(0, -0.5, 0), _tex.grass)

	var road_len := BLOCK * GRID * 2 + ROAD
	for i in range(-GRID, GRID + 1):
		var p: float = i * BLOCK
		_box_m(Vector3(road_len, 0.02, ROAD), Vector3(0, 0.01, p), _tex.asphalt, false)
		_box_m(Vector3(ROAD, 0.02, road_len), Vector3(p, 0.012, 0), _tex.asphalt, false)
		_box(Vector3(road_len, 0.02, 0.2), Vector3(0, 0.02, p), ROAD_LINE, false)
		_box(Vector3(0.2, 0.02, road_len), Vector3(p, 0.02, 0), ROAD_LINE, false)
		map_roads.append(Rect2(-road_len / 2.0, p - ROAD / 2.0, road_len, ROAD))
		map_roads.append(Rect2(p - ROAD / 2.0, -road_len / 2.0, ROAD, road_len))

	for ix in range(-GRID, GRID):
		for iz in range(-GRID, GRID):
			_build_block(Vector3((ix + 0.5) * BLOCK, 0, (iz + 0.5) * BLOCK))


func _build_block(center: Vector3) -> void:
	map_blocks.append(center)
	var inner := BLOCK - ROAD
	_box_m(Vector3(inner, 0.15, inner), center + Vector3(0, 0.075, 0), _tex.sidewalk)

	if _rng.randf() < 0.12:
		_build_park(center, inner)
		return

	# Ближе к центру острова дома выше и чаще стеклянные
	var downtown := clampf(1.0 - center.length() / (BLOCK * GRID), 0.0, 1.0)
	var lot := inner / 2.0
	for lx in [-1, 1]:
		for lz in [-1, 1]:
			var w := BAY_W * _rng.randi_range(3, 5)
			var d := BAY_W * _rng.randi_range(3, 5)
			var floors := _rng.randi_range(2, 7) + int(_rng.randf() * 16.0 * downtown)
			var h := floors * FLOOR_H
			var facade: StandardMaterial3D
			if floors >= 12:
				facade = _tex.facades[2 if _rng.randf() < 0.6 else 4]
			else:
				facade = _tex.facades[[0, 1, 3, 1, 0][_rng.randi() % 5]]
			var pos := center + Vector3(lx * lot / 2.0, 0.15, lz * lot / 2.0)
			_building(pos, w, h, d, facade)
			map_buildings.append(Rect2(pos.x - w / 2.0, pos.z - d / 2.0, w, d))


func _building(base: Vector3, w: float, h: float, d: float, facade: Material) -> void:
	var body := StaticBody3D.new()
	body.position = base
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	col.shape = shape
	col.position.y = h / 2.0
	body.add_child(col)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _building_mesh(w, h, d, facade)
	body.add_child(mesh)
	add_child(body)


## Коробка дома с UV в метрах: окна на фасаде всегда одного размера.
func _building_mesh(w: float, h: float, d: float, facade: Material) -> ArrayMesh:
	var hw := w / 2.0
	var hd := d / 2.0
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Стены: нормаль наружу и ширина стены
	for side in [[Vector3(0, 0, -1), w, hd], [Vector3(0, 0, 1), w, hd],
			[Vector3(-1, 0, 0), d, hw], [Vector3(1, 0, 0), d, hw]]:
		var n: Vector3 = side[0]
		var width: float = side[1]
		var dist: float = side[2]
		var right := (-n).cross(Vector3.UP)    # «вправо», если смотреть на стену снаружи
		var c := n * dist
		var bl := c - right * width / 2.0
		var br := c + right * width / 2.0
		var u1 := width / (BAY_W * 2.0)
		var v1 := -h / (FLOOR_H * 2.0)
		_quad(walls, n, bl, bl + Vector3.UP * h, br + Vector3.UP * h, br,
				Vector2(0, 0), Vector2(0, v1), Vector2(u1, v1), Vector2(u1, 0))
	var mesh := walls.commit()
	mesh.surface_set_material(0, facade)

	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(top, Vector3.UP, Vector3(-hw, h, hd), Vector3(-hw, h, -hd), Vector3(hw, h, -hd), Vector3(hw, h, hd),
			Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	top.commit(mesh)
	mesh.surface_set_material(1, _tex.roof)
	return mesh


## Четырёхугольник по часовой стрелке (лицевая сторона в Godot).
func _quad(st: SurfaceTool, n: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	for pair in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		st.set_normal(n)
		st.set_uv(pair[1])
		st.add_vertex(pair[0])


func _build_park(center: Vector3, inner: float) -> void:
	_box_m(Vector3(inner - 4, 0.05, inner - 4), center + Vector3(0, 0.17, 0), _tex.grass, false)
	map_parks.append(Rect2(center.x - (inner - 4) / 2.0, center.z - (inner - 4) / 2.0, inner - 4, inner - 4))
	for i in 8:
		var p := center + Vector3(_rng.randf_range(-18, 18), 0.15, _rng.randf_range(-18, 18))
		_box(Vector3(0.4, 3.0, 0.4), p + Vector3(0, 1.5, 0), Color(0.35, 0.25, 0.15))
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 2.0
		sphere.height = 3.5
		crown.mesh = sphere
		crown.material_override = _mat(Color(0.2, 0.42, 0.18))
		crown.position = p + Vector3(0, 4.0, 0)
		add_child(crown)


# --- Берег и море -------------------------------------------------------------

## Пляж: от края травы песок плавно уходит под воду и дальше на глубину ~5 м.
func _build_shore() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.012
	var inner := island_half - 20.0
	var cell := 5.0
	var ext := inner + 140.0
	var n := int(ext * 2.0 / cell)

	# Сетка высот
	var heights := PackedFloat32Array()
	heights.resize((n + 1) * (n + 1))
	for iz in n + 1:
		for ix in n + 1:
			var x := -ext + ix * cell
			var z := -ext + iz * cell
			var dist := maxf(absf(x), absf(z)) - inner + noise.get_noise_2d(x, z) * 10.0
			var t := clampf(dist / 120.0, 0.0, 1.0)
			heights[iz * (n + 1) + ix] = -0.03 - 5.0 * t * t * (3.0 - 2.0 * t) if dist > 0.0 else -0.03

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in n:
		for ix in n:
			var x0 := -ext + ix * cell
			var z0 := -ext + iz * cell
			if maxf(absf(x0 + cell / 2.0), absf(z0 + cell / 2.0)) < inner - 30.0:
				continue   # середина острова закрыта травой
			# Сверху: BL(+z) → TL(-z) → TR → BR — по часовой
			var bl := Vector2i(ix, iz + 1)
			var tl := Vector2i(ix, iz)
			var tr := Vector2i(ix + 1, iz)
			var br := Vector2i(ix + 1, iz + 1)
			for v in [bl, tl, tr, bl, tr, br]:
				_shore_vertex(st, heights, n, v, ext, cell)
	var mesh := st.commit()
	mesh.surface_set_material(0, _tex.sand)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)
	add_child(body)

	# Дно дальше от берега
	_box(Vector3(6000, 1, 6000), Vector3(0, -5.55, 0), Color(0.3, 0.33, 0.28))

	# Вода с рябью
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 6000)
	water.mesh = plane
	water.position.y = -0.8
	var ripples := NoiseTexture2D.new()
	ripples.width = 512
	ripples.height = 512
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 4.0
	var rn := FastNoiseLite.new()
	rn.frequency = 0.03
	ripples.noise = rn
	_water_mat = StandardMaterial3D.new()
	_water_mat.albedo_color = Color(0.08, 0.3, 0.38, 0.75)
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.roughness = 0.05
	_water_mat.metallic = 0.2
	_water_mat.normal_enabled = true
	_water_mat.normal_texture = ripples
	_water_mat.normal_scale = 0.5
	_water_mat.uv1_scale = Vector3(400, 400, 1)
	water.material_override = _water_mat
	add_child(water)


func _shore_vertex(st: SurfaceTool, heights: PackedFloat32Array, n: int, v: Vector2i,
		ext: float, cell: float) -> void:
	var h := heights[v.y * (n + 1) + v.x]
	var hl := heights[v.y * (n + 1) + maxi(v.x - 1, 0)]
	var hr := heights[v.y * (n + 1) + mini(v.x + 1, n)]
	var hu := heights[maxi(v.y - 1, 0) * (n + 1) + v.x]
	var hd := heights[mini(v.y + 1, n) * (n + 1) + v.x]
	st.set_normal(Vector3(hl - hr, 2.0 * cell, hu - hd).normalized())
	# Сухой песок → мокрый у воды → тёмное дно
	var dry := Color(0.86, 0.79, 0.6)
	var wet := Color(0.6, 0.53, 0.38)
	var deep := Color(0.3, 0.34, 0.28)
	var c := dry
	if h < -0.6:
		c = dry.lerp(wet, clampf((-0.6 - h) / 0.5, 0.0, 1.0))
	if h < -1.1:
		c = wet.lerp(deep, clampf((-1.1 - h) / 3.0, 0.0, 1.0))
	st.set_color(c)
	st.add_vertex(Vector3(-ext + v.x * cell, h, -ext + v.y * cell))


func _build_ramps() -> void:
	# Трамплины для хаоса
	_ramp(Vector3(0, 0, -100), 0.0)
	_ramp(Vector3(-100, 0, 120), PI / 2)
	_ramp(Vector3(180, 0, 60), PI)


func _ramp(pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 1.0, 0)
	body.rotation = Vector3(deg_to_rad(15), yaw, 0)
	var size := Vector3(6, 0.6, 10)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = _mat(Color(0.8, 0.35, 0.1))
	body.add_child(mesh)
	add_child(body)


func _spawn_car(pos: Vector3, yaw: float, color: Color) -> void:
	var car := Car.new()
	car.body_color = color
	car.position = pos
	car.rotation.y = yaw
	add_child(car)


# --- Помощники ---------------------------------------------------------------

func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		_materials[key] = m
	return _materials[key]


func _box(size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> Node3D:
	return _box_m(size, pos, _mat(color), collide)


func _box_m(size: Vector3, pos: Vector3, mat: Material, collide: bool = true) -> Node3D:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	if not collide:
		mesh.position = pos
		add_child(mesh)
		return mesh
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.add_child(mesh)
	add_child(body)
	return body
