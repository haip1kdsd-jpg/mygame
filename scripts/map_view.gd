class_name MapView
extends Control
## Рисует содержимое миникарты (внутри SubViewport).

const SEA := Color(0.11, 0.23, 0.34)
const SAND := Color(0.55, 0.5, 0.36)
const LAND := Color(0.2, 0.24, 0.2)
const ROAD := Color(0.55, 0.57, 0.6)
const BUILDING := Color(0.32, 0.34, 0.38)
const PARK := Color(0.2, 0.38, 0.2)
const ROUTE := Color(0.75, 0.35, 1.0)

var city: Node
var player_pos := Vector2.ZERO
var heading := Vector2(0, -1)
var rot := 0.0
var zoom := 0.75
var route := PackedVector2Array()
var blips: Array = []


func _draw() -> void:
	var c := size / 2.0
	var p := player_pos
	draw_rect(Rect2(Vector2.ZERO, size), SEA)

	# Мир: центр карты = игрок, карта повёрнута за камерой
	draw_set_transform(c, rot, Vector2(zoom, zoom))
	var half: float = city.island_half
	draw_rect(Rect2(Vector2(-half - 30, -half - 30) - p, Vector2(half + 30, half + 30) * 2.0), SAND)
	draw_rect(Rect2(Vector2(-half, -half) - p, Vector2(half, half) * 2.0), LAND)
	var view_r := size.x / zoom
	for r in city.map_roads:
		draw_rect(Rect2(r.position - p, r.size), ROAD)
	for r in city.map_parks:
		if r.get_center().distance_to(p) < view_r:
			draw_rect(Rect2(r.position - p, r.size), PARK)
	for r in city.map_buildings:
		if r.get_center().distance_to(p) < view_r:
			draw_rect(Rect2(r.position - p, r.size), BUILDING)
	if route.size() >= 2:
		var pts := PackedVector2Array()
		for q in route:
			pts.append(q - p)
		draw_polyline(pts, ROUTE, 7.0 / zoom, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Метки: если цель далеко, прижимаем к краю круга
	var edge := size.x / 2.0 - 16.0
	for b in blips:
		var bp: Vector2 = b["pos"]
		var bc: Color = b["color"]
		var s := ((bp - p) * zoom).rotated(rot)
		if s.length() > edge:
			s = s.normalized() * edge
		draw_circle(c + s, 8.0, Color.BLACK)
		draw_circle(c + s, 6.0, bc)

	# Стрелка игрока
	var h := heading.normalized().rotated(rot) if heading.length() > 0.01 else Vector2(0, -1)
	var arrow := PackedVector2Array([c + h * 11.0, c + h.rotated(2.5) * 8.0, c + h.rotated(-2.5) * 8.0])
	draw_colored_polygon(arrow, Color.WHITE)

	# Север
	var n := c + Vector2(0, -1).rotated(rot) * edge
	draw_circle(n, 10.0, Color(0, 0, 0, 0.75))
	draw_string(get_theme_default_font(), n + Vector2(-5, 5), "N",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
