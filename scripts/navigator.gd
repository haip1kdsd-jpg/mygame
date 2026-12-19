class_name Navigator
extends RefCounted
## GPS-навигатор: ищет маршрут по сетке дорог (алгоритм A*)
## и подсказывает следующий поворот.

var _astar := AStar2D.new()
var _block: float
var _grid: int
var _road: float


func _init(block: float, grid: int, road: float) -> void:
	_block = block
	_grid = grid
	_road = road
	# Точки графа: перекрёстки. Рёбра: участки дорог между ними.
	for ix in range(-grid, grid + 1):
		for iz in range(-grid, grid + 1):
			_astar.add_point(_id(ix, iz), Vector2(ix * block, iz * block))
	for ix in range(-grid, grid + 1):
		for iz in range(-grid, grid + 1):
			if ix < grid:
				_astar.connect_points(_id(ix, iz), _id(ix + 1, iz))
			if iz < grid:
				_astar.connect_points(_id(ix, iz), _id(ix, iz + 1))


func find_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_cost := INF
	for a in _corners(from):
		for b in _corners(to):
			var path := _astar.get_point_path(_astar.get_closest_point(a), _astar.get_closest_point(b))
			var cost: float = from.distance_to(a) + _length(path) + to.distance_to(b)
			if cost < best_cost:
				best_cost = cost
				best = path
	var route := PackedVector2Array([from])
	for q in best:
		if q.distance_to(route[route.size() - 1]) > 1.0:
			route.append(q)
	if to.distance_to(route[route.size() - 1]) > 1.0:
		route.append(to)
	return route


## Текст подсказки. heading: куда сейчас смотрит машина/игрок (в плоскости XZ).
func describe(route: PackedVector2Array, heading: Vector2) -> String:
	if route.size() < 2:
		return ""
	var total := _length(route)
	if total < 25.0:
		return "Цель рядом"
	var first := route[1] - route[0]
	if heading.length() > 0.1 and absf(heading.angle_to(first)) > deg_to_rad(120) and first.length() > 15.0:
		return "Развернитесь"
	var travelled := 0.0
	for i in range(1, route.size() - 1):
		var a := route[i] - route[i - 1]
		var b := route[i + 1] - route[i]
		travelled += a.length()
		if absf(a.angle_to(b)) > deg_to_rad(30):
			var side := "направо" if a.cross(b) > 0.0 else "налево"
			return "Через %d м %s" % [_round10(travelled), side]
	return "Прямо %d м" % _round10(total)


func _id(ix: int, iz: int) -> int:
	return (ix + _grid) * (2 * _grid + 1) + (iz + _grid)


func _corners(p: Vector2) -> Array:
	# Перекрёстки вокруг точки; предпочитаем те, что на той же дороге
	var ix0 := clampi(int(floor(p.x / _block)), -_grid, _grid)
	var iz0 := clampi(int(floor(p.y / _block)), -_grid, _grid)
	var all := []
	for ix in [ix0, mini(ix0 + 1, _grid)]:
		for iz in [iz0, mini(iz0 + 1, _grid)]:
			var c := Vector2(ix * _block, iz * _block)
			if not all.has(c):
				all.append(c)
	var on_road := []
	for c in all:
		if absf(p.x - c.x) < _road or absf(p.y - c.y) < _road:
			on_road.append(c)
	return on_road if not on_road.is_empty() else all


func _length(path: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, path.size()):
		l += path[i].distance_to(path[i - 1])
	return l


func _round10(d: float) -> int:
	return maxi(10, int(round(d / 10.0)) * 10)
