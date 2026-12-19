class_name Minimap
extends Control
## Круглая миникарта: поворачивается вместе с камерой, отдаляется на скорости,
## показывает маршрут навигатора и метку цели.

const SIZE := 240
const CIRCLE_SHADER := """
shader_type canvas_item;
void fragment() {
	float r = length(UV - vec2(0.5));
	vec4 c = texture(TEXTURE, UV);
	float inside = smoothstep(0.5, 0.485, r);
	float ring = smoothstep(0.455, 0.47, r);
	COLOR = mix(c, vec4(0.04, 0.04, 0.05, 1.0), ring);
	COLOR.a = inside;
}
"""

var _view: MapView
var _nav: Navigator
var _nav_label: Label
var _player: Player
var _city: Node
var _has_destination := false
var _destination := Vector2.ZERO
var _route_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_city = get_tree().get_first_node_in_group("city")
	_nav = Navigator.new(_city.map_block, _city.map_grid, _city.map_road)

	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_view = MapView.new()
	_view.size = Vector2(SIZE, SIZE)
	_view.city = _city
	vp.add_child(_view)

	var tex := TextureRect.new()
	tex.texture = vp.get_texture()
	tex.size = Vector2(SIZE, SIZE)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = CIRCLE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	tex.material = mat
	add_child(tex)

	# Подсказка навигатора над картой
	_nav_label = Label.new()
	_nav_label.position = Vector2(0, -40)
	_nav_label.add_theme_font_size_override("font_size", 22)
	_nav_label.add_theme_constant_override("outline_size", 6)
	_nav_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_nav_label.add_theme_color_override("font_color", Color(0.85, 0.6, 1.0))
	add_child(_nav_label)


func set_destination(pos: Vector3) -> void:
	_has_destination = true
	_destination = Vector2(pos.x, pos.z)
	_route_timer = 0.0


func clear_destination() -> void:
	_has_destination = false
	_view.route = PackedVector2Array()
	_view.blips = []
	_nav_label.text = ""


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	var pos := _player.global_position
	var heading := _player.get_heading()
	var speed := _player.current_car.linear_velocity.length() if _player.current_car else 0.0

	_view.player_pos = Vector2(pos.x, pos.z)
	_view.heading = Vector2(heading.x, heading.z)
	_view.rot = _player.get_camera_yaw()
	_view.zoom = lerpf(_view.zoom, lerpf(0.75, 0.4, clampf(speed / 40.0, 0.0, 1.0)), clampf(delta * 2.0, 0.0, 1.0))

	if _has_destination:
		_route_timer -= delta
		if _route_timer <= 0.0:
			_route_timer = 0.3
			_view.route = _nav.find_route(_view.player_pos, _destination)
			_view.blips = [{"pos": _destination, "color": Color(1.0, 0.8, 0.1)}]
			_nav_label.text = "НАВИГАТОР: " + _nav.describe(_view.route, _view.heading)
	_view.queue_redraw()
