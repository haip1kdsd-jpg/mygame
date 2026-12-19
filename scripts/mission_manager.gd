class_name MissionManager
extends Node
## Миссии: звонок по телефону → маркер на точке → старт миссии.
## Настоящие имена заказчиков игрок узнаёт по ходу сюжета,
## а до тех пор в телефоне они «Неизвестный номер» или прозвище.

const MEET_POINT := Vector3(240, 0, -240)
const MARKER_RADIUS := 3.0

var player: Player
var hud: Hud
var _marker: Node3D
var _waiting_at_marker := false


func _ready() -> void:
	await get_tree().create_timer(5.0).timeout
	await _phone_call("Неизвестный номер", [
		["???", "Корвин. Знаешь, кто звонит?"],
		["Лео", "Без понятия. Но, кажется, сейчас узнаю."],
		["???", "Груз пропал. Фургон сгорел. А долг остался."],
		["???", "Приезжай к старой солеварне. Я жду."],
	])
	_spawn_marker(MEET_POINT)
	hud.set_destination(MEET_POINT)
	_waiting_at_marker = true


func _process(_delta: float) -> void:
	if not _waiting_at_marker:
		return
	var flat := Vector2(player.global_position.x - MEET_POINT.x, player.global_position.z - MEET_POINT.z)
	var dist := flat.length()
	if dist > MARKER_RADIUS:
		hud.set_objective("Приезжай на точку встречи (жёлтая метка на карте)")
		return
	if player.current_car and player.current_car.linear_velocity.length() > 2.0:
		hud.set_objective("Остановись в маркере")
		return
	_waiting_at_marker = false
	_marker.queue_free()
	hud.clear_destination()
	_start_mission_debt()


func _phone_call(caller: String, lines: Array) -> void:
	hud.show_call(caller)
	await get_tree().create_timer(1.5).timeout
	for line in lines:
		hud.say(line[0], line[1])
		await get_tree().create_timer(3.2).timeout
	hud.clear_subtitle()
	hud.hide_call()


func _start_mission_debt() -> void:
	hud.set_objective("")
	await hud.show_title("ДОЛГ", 3.0)
	for line in [
		["???", "Ты опоздал. Это тоже пойдёт в счёт."],
		["Лео", "Я не крал твой груз."],
		["???", "Мне всё равно, кто его украл. Платить будешь ты."],
		["???", "Для начала пригонишь мне одну машину. Без единой царапины."],
	]:
		hud.say(line[0], line[1])
		await get_tree().create_timer(3.5).timeout
	hud.clear_subtitle()
	hud.set_objective("Прототип: здесь начнётся первая миссия. Продолжение следует...")


func _spawn_marker(pos: Vector3) -> void:
	_marker = Node3D.new()
	_marker.position = pos

	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = MARKER_RADIUS
	disc.bottom_radius = MARKER_RADIUS
	disc.height = 0.08
	ring.mesh = disc
	ring.position.y = 0.06
	ring.material_override = _glow(0.45)
	_marker.add_child(ring)

	# Луч в небо, чтобы точку было видно издалека
	var beam := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.5
	tube.bottom_radius = 0.5
	tube.height = 80.0
	beam.mesh = tube
	beam.position.y = 40.0
	beam.material_override = _glow(0.2)
	_marker.add_child(beam)

	# «?»: заказчик пока неизвестен
	var label := Label3D.new()
	label.text = "?"
	label.font_size = 256
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1, 0.85, 0.2)
	label.position.y = 5.0
	_marker.add_child(label)

	add_child(_marker)


func _glow(alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.8, 0.1, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
