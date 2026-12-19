class_name Humanoid
extends Node3D
## Человек из простых частей тела: ноги, таз, торс, руки, голова с лицом, причёска.
## Смотрит на -Z. Анимация ходьбы и бега: качание рук и ног.

var _root: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _phase := 0.0
var _amount := 0.0


func build(look: Dictionary) -> void:
	var s: float = look.get("height", 1.0)
	scale = Vector3(s, s, s)
	var skin: Material = look["skin"]
	var shirt: Material = look["shirt"]
	var pants: Material = look["pants"]
	var hair: Material = look["hair"]
	var shoes: Material = look["shoes"]

	_root = Node3D.new()
	add_child(_root)

	# Ноги и обувь
	_leg_l = _pivot(Vector3(-0.1, 0.92, 0))
	_leg_r = _pivot(Vector3(0.1, 0.92, 0))
	for leg in [_leg_l, _leg_r]:
		_capsule(leg, 0.085, 0.9, Vector3(0, -0.45, 0), pants)
		_box(leg, Vector3(0.12, 0.08, 0.26), Vector3(0, -0.88, -0.04), shoes)

	# Таз, торс, шея
	_box(_root, Vector3(0.32, 0.2, 0.2), Vector3(0, 0.95, 0), pants)
	var torso := _capsule(_root, 0.17, 0.66, Vector3(0, 1.3, 0), shirt)
	torso.scale = Vector3(1.15, 1.0, 0.72)
	var neck := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.055
	cyl.height = 0.12
	neck.mesh = cyl
	neck.position = Vector3(0, 1.62, 0)
	neck.material_override = skin
	_root.add_child(neck)

	# Голова с лицом
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.115
	sphere.height = 0.26
	head.mesh = sphere
	head.position = Vector3(0, 1.76, 0)
	head.material_override = look["face"]
	_root.add_child(head)
	_build_hair(look.get("hair_style", 0), hair, shirt)

	# Руки: рукав, предплечье, кисть
	_arm_l = _pivot(Vector3(-0.235, 1.53, 0))
	_arm_r = _pivot(Vector3(0.235, 1.53, 0))
	_arm_l.rotation.z = -0.06
	_arm_r.rotation.z = 0.06
	for arm in [_arm_l, _arm_r]:
		_capsule(arm, 0.058, 0.36, Vector3(0, -0.16, 0), shirt)
		_capsule(arm, 0.048, 0.34, Vector3(0, -0.44, 0), skin)
		var hand := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.05
		hs.height = 0.11
		hand.mesh = hs
		hand.position = Vector3(0, -0.63, 0)
		hand.material_override = skin
		arm.add_child(hand)


func _build_hair(style: int, hair: Material, cap: Material) -> void:
	var top := MeshInstance3D.new()
	var hemi := SphereMesh.new()
	hemi.is_hemisphere = true
	hemi.radius = 0.117 if style == 3 else 0.124
	hemi.height = 0.14
	top.mesh = hemi
	top.position = Vector3(0, 1.795, 0.012)
	top.rotation.x = 0.35   # открыть лоб, закрыть затылок
	top.material_override = cap if style == 2 else hair
	_root.add_child(top)
	if style == 1:   # длинные волосы
		_box(_root, Vector3(0.24, 0.28, 0.08), Vector3(0, 1.67, 0.09), hair)
	elif style == 2:   # кепка с козырьком
		_box(_root, Vector3(0.2, 0.02, 0.11), Vector3(0, 1.83, -0.15), cap)


## speed в м/с: 0 — стоит, ~1.3 — идёт, 4+ — бежит.
func animate(speed: float, delta: float) -> void:
	var target := clampf(speed / 1.4, 0.0, 1.4)
	_amount = lerpf(_amount, target, clampf(delta * 8.0, 0.0, 1.0))
	_phase += delta * (3.0 + speed * 1.8)
	var swing := sin(_phase) * 0.55 * minf(_amount, 1.2)
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.9
	_arm_r.rotation.x = swing * 0.9
	_root.position.y = absf(cos(_phase)) * 0.035 * _amount


## Лежит на спине (после удара машиной).
func set_fallen(on: bool) -> void:
	rotation.x = -PI / 2.0 if on else 0.0
	position.y = 0.15 if on else 0.0
	if on:
		_leg_l.rotation.x = 0.0
		_leg_r.rotation.x = 0.0


func _pivot(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	_root.add_child(n)
	return n


func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.radial_segments = 12
	cap.rings = 4
	m.mesh = cap
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
