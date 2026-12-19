class_name Hud
extends CanvasLayer
## Интерфейс: входящий звонок, субтитры, задание, спидометр, подсказки.

var _phone: PanelContainer
var _phone_label: Label
var _subtitle: Label
var _objective: Label
var _speed: Label
var _hint: Label
var _title: Label
var _minimap: Minimap


func _ready() -> void:
	add_to_group("hud")

	_minimap = Minimap.new()
	add_child(_minimap)
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_minimap.offset_left = 24
	_minimap.offset_right = 24 + Minimap.SIZE
	_minimap.offset_top = -24 - Minimap.SIZE
	_minimap.offset_bottom = -24

	_objective = _make_label(24)
	_objective.position = Vector2(24, 20)

	var controls := _make_label(15)
	controls.position = Vector2(24, 60)
	controls.modulate = Color(1, 1, 1, 0.7)
	controls.text = "WASD — движение · Мышь — камера · Shift — бег · Пробел — прыжок / ручник\nE — сесть / выйти · R — перевернуть машину · Esc — показать курсор"

	_subtitle = _make_label(26)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_top = -130
	_subtitle.offset_bottom = -70
	_subtitle.offset_left = 300    # не залезать на миникарту
	_subtitle.offset_right = -300
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_hint = _make_label(22)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -190
	_hint.offset_bottom = -150
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_speed = _make_label(34)
	_speed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_speed.offset_left = -260
	_speed.offset_top = -70
	_speed.offset_right = -30
	_speed.offset_bottom = -20
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_title = _make_label(72)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.modulate = Color(1.0, 0.85, 0.3)
	_title.visible = false

	_phone = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.85)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16)
	_phone.add_theme_stylebox_override("panel", style)
	add_child(_phone)
	_phone.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_phone.offset_left = -360
	_phone.offset_top = 20
	_phone.offset_right = -20
	_phone.offset_bottom = 110
	_phone_label = Label.new()
	_phone_label.add_theme_font_size_override("font_size", 22)
	_phone.add_child(_phone_label)
	_phone.visible = false


func show_call(caller: String) -> void:
	_phone_label.text = "ВХОДЯЩИЙ ЗВОНОК\n" + caller
	_phone.visible = true


## Навигатор: проложить маршрут до точки.
func set_destination(pos: Vector3) -> void:
	_minimap.set_destination(pos)


func clear_destination() -> void:
	_minimap.clear_destination()


func hide_call() -> void:
	_phone.visible = false


func say(speaker: String, text: String) -> void:
	_subtitle.text = "%s: %s" % [speaker, text]


func clear_subtitle() -> void:
	_subtitle.text = ""


func set_objective(text: String) -> void:
	_objective.text = text


func set_hint(text: String) -> void:
	_hint.text = text


func set_speed(kmh: float) -> void:
	_speed.text = "%d км/ч" % int(kmh) if kmh >= 0.0 else ""


func show_title(text: String, seconds: float) -> void:
	_title.text = text
	_title.visible = true
	await get_tree().create_timer(seconds).timeout
	_title.visible = false


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
