class_name CarModel
extends RefCounted
## Внешний вид и характеристики машин.
## Кузов «вытягивается» из бокового силуэта (координаты: Z вдоль машины, Y от земли),
## в нём вырезаны арки колёс. Сверху кабина со стёклами, стойки, крыша и детали.

# top: верхняя линия кузова спереди назад; cabin: лобовое стекло → крыша → заднее стекло
const TYPES := {
	"sedan": {
		"length": 4.6, "width": 1.8, "wheelbase": 2.7, "radius": 0.36, "bottom": 0.3,
		"light_y": 0.52, "tail_y": 0.76, "doors": 4, "bumpers": false, "rim": 0,
		"mass": 1300.0, "power": 6500.0, "vmax": 175.0,
		"top": [Vector2(2.3, 0.62), Vector2(2.2, 0.76), Vector2(1.95, 0.82), Vector2(0.85, 0.93),
				Vector2(-1.15, 0.97), Vector2(-2.05, 0.94), Vector2(-2.27, 0.86), Vector2(-2.3, 0.62)],
		"cabin": [Vector2(0.85, 0.93), Vector2(0.05, 1.42), Vector2(-0.85, 1.44), Vector2(-1.35, 0.966)],
	},
	"hatchback": {
		"length": 4.0, "width": 1.75, "wheelbase": 2.5, "radius": 0.34, "bottom": 0.28,
		"light_y": 0.5, "tail_y": 0.8, "doors": 4, "bumpers": false, "rim": 1,
		"mass": 1050.0, "power": 5000.0, "vmax": 160.0,
		"top": [Vector2(2.0, 0.6), Vector2(1.9, 0.74), Vector2(1.65, 0.8), Vector2(0.75, 0.92),
				Vector2(-1.6, 0.97), Vector2(-1.95, 0.95), Vector2(-2.0, 0.6)],
		"cabin": [Vector2(0.75, 0.92), Vector2(0.0, 1.45), Vector2(-1.5, 1.46), Vector2(-1.9, 0.955)],
	},
	"suv": {
		"length": 4.8, "width": 1.95, "wheelbase": 2.85, "radius": 0.42, "bottom": 0.4,
		"light_y": 0.68, "tail_y": 0.95, "doors": 4, "bumpers": true, "rim": 2,
		"mass": 1800.0, "power": 8000.0, "vmax": 165.0,
		"top": [Vector2(2.4, 0.78), Vector2(2.3, 0.98), Vector2(2.0, 1.05), Vector2(1.1, 1.12),
				Vector2(-2.2, 1.18), Vector2(-2.38, 1.12), Vector2(-2.4, 0.78)],
		"cabin": [Vector2(1.1, 1.12), Vector2(0.35, 1.78), Vector2(-2.1, 1.8), Vector2(-2.3, 1.165)],
	},
	"pickup": {
		"length": 5.3, "width": 1.95, "wheelbase": 3.2, "radius": 0.42, "bottom": 0.4,
		"light_y": 0.7, "tail_y": 0.95, "doors": 4, "bumpers": true, "rim": 2,
		"mass": 1900.0, "power": 7500.0, "vmax": 160.0,
		"top": [Vector2(2.65, 0.8), Vector2(2.55, 1.0), Vector2(2.2, 1.08), Vector2(1.3, 1.15),
				Vector2(0.0, 1.18), Vector2(-2.6, 1.18), Vector2(-2.65, 0.8)],
		"cabin": [Vector2(1.3, 1.15), Vector2(0.6, 1.8), Vector2(-0.3, 1.82), Vector2(-0.45, 1.18)],
	},
	"sports": {
		"length": 4.4, "width": 1.9, "wheelbase": 2.6, "radius": 0.34, "bottom": 0.2,
		"light_y": 0.52, "tail_y": 0.7, "doors": 2, "bumpers": false, "rim": 3,
		"mass": 1250.0, "power": 9500.0, "vmax": 230.0,
		"top": [Vector2(2.2, 0.45), Vector2(2.1, 0.62), Vector2(1.8, 0.7), Vector2(0.4, 0.86),
				Vector2(-1.4, 0.9), Vector2(-2.1, 0.9), Vector2(-2.2, 0.78), Vector2(-2.2, 0.45)],
		"cabin": [Vector2(0.4, 0.86), Vector2(-0.35, 1.22), Vector2(-0.95, 1.24), Vector2(-1.85, 0.9)],
	},
	"van": {
		"length": 5.0, "width": 1.95, "wheelbase": 3.0, "radius": 0.38, "bottom": 0.32,
		"light_y": 0.68, "tail_y": 1.0, "doors": 2, "bumpers": true, "rim": 2,
		"mass": 2000.0, "power": 6500.0, "vmax": 140.0,
		"top": [Vector2(2.5, 0.78), Vector2(2.42, 0.95), Vector2(2.1, 1.05), Vector2(1.65, 1.15),
				Vector2(-2.45, 1.2), Vector2(-2.5, 0.8)],
		"cabin": [Vector2(1.65, 1.15), Vector2(1.0, 2.0), Vector2(-2.45, 2.05), Vector2(-2.5, 1.2)],
	},
}

# Частота типов в городе
const KIND_WEIGHTS := {
	"sedan": 28, "hatchback": 20, "suv": 18, "pickup": 8, "van": 8,
	"sports": 6, "taxi": 9, "police": 3,
}

# Реалистичная палитра: белых, чёрных и серых машин больше всего
const PALETTE := [
	[Color(0.92, 0.92, 0.9), 18], [Color(0.04, 0.04, 0.05), 16], [Color(0.62, 0.64, 0.66), 15],
	[Color(0.32, 0.33, 0.35), 12], [Color(0.08, 0.15, 0.35), 8], [Color(0.55, 0.06, 0.06), 7],
	[Color(0.08, 0.25, 0.15), 4], [Color(0.6, 0.52, 0.4), 4], [Color(0.3, 0.18, 0.1), 3],
	[Color(0.35, 0.55, 0.75), 3], [Color(0.9, 0.7, 0.1), 2], [Color(0.9, 0.4, 0.05), 2],
	[Color(0.45, 0.05, 0.25), 2],
]


## kind: "" — случайный тип; color с alpha = 0 — случайный цвет.
static func make_spec(kind: String, color: Color, rng: RandomNumberGenerator) -> Dictionary:
	if kind == "" or not (TYPES.has(kind) or kind == "taxi" or kind == "police"):
		kind = _weighted_kind(rng)
	var base := "sedan" if kind == "taxi" or kind == "police" else kind
	var spec: Dictionary = TYPES[base].duplicate()
	spec["kind"] = kind
	if kind == "taxi":
		color = Color(0.95, 0.72, 0.06)
	elif kind == "police":
		color = Color(0.04, 0.04, 0.05)
		spec["rim"] = 2
	elif color.a == 0.0:
		color = _weighted_color(rng)
	spec["color"] = color
	spec["two_tone"] = base in ["sedan", "hatchback", "suv"] and kind == base and rng.randf() < 0.12
	return spec


## Собирает кузов, коллизию и детали внутри машины.
static func build(car: Node3D, spec: Dictionary, tex: TextureBank, rng: RandomNumberGenerator) -> void:
	var L: float = spec["length"]
	var W: float = spec["width"]
	var r: float = spec["radius"]
	var bottom: float = spec["bottom"]
	var gy := 0.26 - r     # из «высоты над землёй» в координаты машины
	var cab: Array = spec["cabin"]
	var ws: Vector2 = cab[0]      # низ лобового стекла
	var rf: Vector2 = cab[1]      # крыша спереди
	var rr: Vector2 = cab[2]      # крыша сзади
	var rb: Vector2 = cab[3]      # низ заднего стекла
	var cw := W - 0.16            # ширина кабины (уже кузова)
	var kind: String = spec["kind"]
	var paint := _paint(spec["color"], tex, rng)
	var roof_paint: Material = paint
	if spec["two_tone"]:
		roof_paint = _paint(Color(0.04, 0.04, 0.05), tex, rng)

	# Коллизия: низ кузова + кабина
	var belt := ws.y
	_collision(car, Vector3(W, belt - bottom, L), Vector3(0, (belt + bottom) / 2.0 + gy, 0))
	var roof_y := maxf(rf.y, rr.y)
	_collision(car, Vector3(cw, roof_y - belt, ws.x - rb.x),
			Vector3(0, (roof_y + belt) / 2.0 + gy, (ws.x + rb.x) / 2.0))

	# Кузов, стёкла, крыша
	_extrude(car, _lower_profile(spec), W, gy, paint)
	_extrude(car, PackedVector2Array(cab), cw, gy, tex.car_glass)
	_extrude(car, PackedVector2Array([rf + Vector2(0.04, 0.025), rr + Vector2(-0.03, 0.025),
			rr + Vector2(-0.03, -0.03), rf + Vector2(0.04, -0.03)]), cw + 0.02, gy, roof_paint)

	# Стойки: передняя (A), средняя (B), задняя (C)
	var zm := lerpf(ws.x, rb.x, 0.45)
	var roof_at_zm := lerpf(rf.y, rr.y, clampf((rf.x - zm) / maxf(rf.x - rr.x, 0.01), 0.0, 1.0))
	for side in [-1.0, 1.0]:
		var x: float = side * (cw / 2.0 + 0.006)
		_bar(car, Vector3(x, ws.y + gy, ws.x), Vector3(x, rf.y + gy, rf.x), 0.07, roof_paint)
		_bar(car, Vector3(x, rr.y + gy, rr.x), Vector3(x, rb.y + gy, rb.x), 0.09, roof_paint)
		if spec["doors"] == 4:
			_bar(car, Vector3(x, belt + gy, zm), Vector3(x, roof_at_zm + gy, zm), 0.08, roof_paint)

	# Фургон: глухой грузовой отсек позади водителя
	if kind == "van":
		_box(car, Vector3(cw + 0.03, rr.y - belt + 0.03, 3.0), Vector3(0, (rr.y + belt) / 2.0 + gy, -0.95), paint)
	# Пикап: кузов закрыт чёрным тентом
	if kind == "pickup":
		_box(car, Vector3(W - 0.12, 0.04, 2.1), Vector3(0, 1.2 + gy, -1.55), tex.car_plastic)

	# Арки колёс изнутри: тёмные ниши
	var wb: float = spec["wheelbase"]
	var a := r + 0.07
	for wz in [-wb / 2.0, wb / 2.0]:
		var well := MeshInstance3D.new()   # круглая, точно по форме арки
		var wc := CylinderMesh.new()
		wc.top_radius = a - 0.005
		wc.bottom_radius = a - 0.005
		wc.height = W - 0.56
		well.mesh = wc
		well.rotation.z = PI / 2.0
		well.position = Vector3(0, r + gy, wz)
		well.material_override = tex.car_well
		car.add_child(well)

	# Фары, решётка, фонари
	var ly: float = spec["light_y"]
	var ty: float = spec["tail_y"]
	for side in [-1.0, 1.0]:
		_box(car, Vector3(0.36, 0.13, 0.06), Vector3(side * (W / 2.0 - 0.32), ly + gy, L / 2.0 - 0.01), tex.car_headlight)
		_box(car, Vector3(0.34, 0.12, 0.06), Vector3(side * (W / 2.0 - 0.27), ty + gy, -L / 2.0 + 0.01), tex.car_taillight)
	var big := bool(spec["bumpers"])
	var nose: Vector2 = spec["top"][0]   # верх передней панели: решётка не должна торчать на капоте
	var grille_y := minf(ly - 0.03, nose.y - (0.13 if big else 0.1))
	_box(car, Vector3(W * (0.5 if big else 0.38), 0.2 if big else 0.13, 0.05),
			Vector3(0, grille_y + gy, L / 2.0 + 0.005), tex.car_grille)

	# Бамперы (чёрный пластик) или нижняя губа
	var plate_z := L / 2.0 + 0.012
	var plate_y := bottom + 0.18
	if big:
		for s in [-1.0, 1.0]:
			_box(car, Vector3(W + 0.04, 0.16, 0.16), Vector3(0, bottom + 0.1 + gy, s * (L / 2.0 + 0.02)), tex.car_plastic)
		plate_z = L / 2.0 + 0.105
		plate_y = bottom + 0.1
	else:
		_box(car, Vector3(W - 0.1, 0.06, 0.1), Vector3(0, bottom + 0.03 + gy, L / 2.0 - 0.03), tex.car_plastic)

	# Номера спереди и сзади
	var plate: Material = tex.car_plates[rng.randi() % tex.car_plates.size()]
	_quad(car, Vector2(0.52, 0.13), Vector3(0, plate_y + gy, plate_z), 0.0, plate)
	_quad(car, Vector2(0.52, 0.13), Vector3(0, plate_y + gy, -plate_z), PI, plate)

	# Зеркала
	for side in [-1.0, 1.0]:
		_box(car, Vector3(0.2, 0.11, 0.09), Vector3(side * (W / 2.0 + 0.09), belt + 0.1 + gy, ws.x - 0.2), paint)
		_box(car, Vector3(0.1, 0.03, 0.04), Vector3(side * (W / 2.0 + 0.02), belt + 0.08 + gy, ws.x - 0.18), tex.car_plastic)

	# Швы дверей и ручки
	var seams := [ws.x, zm, rb.x + 0.05] if spec["doors"] == 4 else [ws.x, rb.x + 0.35]
	if kind == "van" or kind == "pickup":
		seams = [ws.x, 0.0, -0.45] if kind == "pickup" else [ws.x, 0.55]
	var seam_h := belt - bottom - 0.14
	for side in [-1.0, 1.0]:
		var x: float = side * (W / 2.0 + 0.003)
		for i in seams.size():
			_box(car, Vector3(0.006, seam_h, 0.012), Vector3(x, bottom + 0.1 + seam_h / 2.0 + gy, seams[i]), tex.car_plastic)
			if i < seams.size() - 1:
				_box(car, Vector3(0.015, 0.03, 0.14), Vector3(x, belt - 0.1 + gy, float(seams[i + 1]) + 0.18), tex.car_chrome)

	# Выхлопная труба
	var pipe := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.04
	cyl.height = 0.16
	pipe.mesh = cyl
	pipe.rotation.x = PI / 2.0
	pipe.position = Vector3(W / 2.0 - 0.4, bottom + 0.05 + gy, -L / 2.0 - 0.02)
	pipe.material_override = tex.car_chrome
	car.add_child(pipe)

	# Такси: шашечки по бокам и короб на крыше
	if kind == "taxi":
		var strip_len := 2.6
		for side in [-1.0, 1.0]:
			var q := _quad(car, Vector2(strip_len, 0.1), Vector3(side * (W / 2.0 + 0.006), belt - 0.16 + gy, -0.2),
					side * PI / 2.0, tex.taxi_checker)
			var m := tex.taxi_checker.duplicate() as StandardMaterial3D
			m.uv1_scale = Vector3(strip_len / 0.1 / 4.0, 1, 1)
			q.material_override = m
		var sign_box := StandardMaterial3D.new()   # сам короб без надписи, надпись на лицевых панелях
		sign_box.albedo_color = Color(1.0, 0.85, 0.2)
		sign_box.emission_enabled = true
		sign_box.emission = Color(1.0, 0.85, 0.2)
		sign_box.emission_energy_multiplier = 0.3
		_box(car, Vector3(0.6, 0.16, 0.22), Vector3(0, rr.y + 0.1 + gy, (rf.x + rr.x) / 2.0), sign_box)
		for s in [0.0, PI]:
			_quad(car, Vector2(0.58, 0.15), Vector3(0, rr.y + 0.1 + gy, (rf.x + rr.x) / 2.0 + (0.112 if s == 0.0 else -0.112)),
					s, tex.taxi_sign)

	# Полиция: белые двери с надписью и мигалка
	if kind == "police":
		for side in [-1.0, 1.0]:
			_quad(car, Vector2(1.9, 0.48), Vector3(side * (W / 2.0 + 0.006), belt - 0.27 + gy, zm),
					side * PI / 2.0, tex.police_door)
		var bar_z := (rf.x + rr.x) / 2.0
		_box(car, Vector3(0.55, 0.1, 0.26), Vector3(-0.3, roof_y + 0.08 + gy, bar_z), tex.police_red)
		_box(car, Vector3(0.55, 0.1, 0.26), Vector3(0.3, roof_y + 0.08 + gy, bar_z), tex.police_blue)


## Колесо: шина + диск (диск крутится вместе с колесом).
static func build_wheel(wheel: Node3D, spec: Dictionary, tex: TextureBank, side: float) -> void:
	var r: float = spec["radius"]
	var tire := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.24
	cyl.radial_segments = 28
	tire.mesh = cyl
	tire.rotation_degrees.z = 90
	tire.material_override = tex.car_tire
	wheel.add_child(tire)
	var rim := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(r * 1.5, r * 1.5)
	rim.mesh = q
	rim.position.x = side * 0.122
	rim.rotation.y = side * PI / 2.0
	rim.material_override = tex.car_rims[int(spec["rim"])]
	wheel.add_child(rim)


static func wheel_positions(spec: Dictionary) -> Array:
	var W: float = spec["width"]
	var wb: float = spec["wheelbase"]
	var x := W / 2.0 - 0.14
	# [позиция, передняя?, сторона]
	return [
		[Vector3(x, 0.5, wb / 2.0), true, 1.0], [Vector3(-x, 0.5, wb / 2.0), true, -1.0],
		[Vector3(x, 0.5, -wb / 2.0), false, 1.0], [Vector3(-x, 0.5, -wb / 2.0), false, -1.0],
	]


# --- Внутреннее ----------------------------------------------------------------

static func _weighted_kind(rng: RandomNumberGenerator) -> String:
	var total := 0
	for k in KIND_WEIGHTS:
		total += KIND_WEIGHTS[k]
	var roll := rng.randi() % total
	for k in KIND_WEIGHTS:
		roll -= KIND_WEIGHTS[k]
		if roll < 0:
			return k
	return "sedan"


static func _weighted_color(rng: RandomNumberGenerator) -> Color:
	var total := 0
	for p in PALETTE:
		total += p[1]
	var roll := rng.randi() % total
	for p in PALETTE:
		roll -= p[1]
		if roll < 0:
			return p[0]
	return PALETTE[0][0]


static func _paint(color: Color, tex: TextureBank, rng: RandomNumberGenerator) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = tex.car_flake
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(6, 6, 6)
	var roll := rng.randf()
	if roll < 0.55:      # металлик с лаком
		m.metallic = 0.6
		m.roughness = 0.28
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.08
	elif roll < 0.85:    # обычная краска с лаком
		m.metallic = 0.0
		m.roughness = 0.35
		m.clearcoat_enabled = true
		m.clearcoat = 0.6
		m.clearcoat_roughness = 0.15
	else:                # старая, выцветшая
		m.albedo_color = color.darkened(0.12).lerp(Color(0.5, 0.5, 0.5), 0.12)
		m.metallic = 0.0
		m.roughness = 0.7
	return m


static func _lower_profile(spec: Dictionary) -> PackedVector2Array:
	var L: float = spec["length"]
	var r: float = spec["radius"]
	var wb: float = spec["wheelbase"]
	var bottom: float = spec["bottom"]
	var a := r + 0.07
	var pts := PackedVector2Array()
	pts.append(Vector2(-L / 2.0, bottom))
	for wz in [-wb / 2.0, wb / 2.0]:      # арки: сзади, потом спереди
		pts.append(Vector2(wz - a, bottom))
		for i in 9:
			var th := PI - PI * i / 8.0
			pts.append(Vector2(wz + cos(th) * a, r + sin(th) * a))
		pts.append(Vector2(wz + a, bottom))
	pts.append(Vector2(L / 2.0, bottom))
	for p in spec["top"]:
		pts.append(p)
	return pts


## Вытягивает плоский контур (Z, Y) на ширину width вдоль X.
static func _extrude(parent: Node3D, poly: PackedVector2Array, width: float, gy: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width / 2.0
	var count := poly.size()
	var area := 0.0
	for i in count:
		var p := poly[i]
		var q := poly[(i + 1) % count]
		area += p.x * q.y - q.x * p.y
	var ccw := area > 0.0

	# Боковины
	var idx := Geometry2D.triangulate_polygon(poly)
	for side in [-1.0, 1.0]:
		var n := Vector3(side, 0, 0)
		for t in range(0, idx.size(), 3):
			_tri(st, _p(poly[idx[t]], side * hw, gy), _p(poly[idx[t + 1]], side * hw, gy),
					_p(poly[idx[t + 2]], side * hw, gy), n)
	# Поверхность по контуру
	for i in count:
		var p := poly[i]
		var q := poly[(i + 1) % count]
		var e := q - p
		if e.length() < 0.0001:
			continue
		var o := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)
		var n := Vector3(0, o.y, o.x).normalized()
		var p0 := _p(p, -hw, gy)
		var p1 := _p(p, hw, gy)
		var q0 := _p(q, -hw, gy)
		var q1 := _p(q, hw, gy)
		_tri(st, p0, p1, q1, n)
		_tri(st, p0, q1, q0, n)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


static func _p(v: Vector2, x: float, gy: float) -> Vector3:
	return Vector3(x, v.y + gy, v.x)


## Треугольник лицевой стороной наружу (в Godot лицевая сторона — по часовой).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


static func _bar(parent: Node3D, from: Vector3, to: Vector3, thick: float, mat: Material) -> void:
	var dir := to - from
	var y := dir.normalized()
	var x := Vector3.RIGHT
	var z := x.cross(y)
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(thick, dir.length(), thick)
	m.mesh = b
	m.transform = Transform3D(Basis(x, y, z), (from + to) / 2.0)
	m.material_override = mat
	parent.add_child(m)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)


static func _quad(parent: Node3D, size: Vector2, pos: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.position = pos
	m.rotation.y = yaw
	m.material_override = mat
	parent.add_child(m)
	return m


static func _collision(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = pos
	parent.add_child(col)
