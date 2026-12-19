class_name TextureBank
extends Node
## Процедурные текстуры: фасады домов, асфальт, плитка, трава, песок,
## одежда, волосы и лица людей. Генерируются кодом при запуске.

var asphalt: StandardMaterial3D
var sidewalk: StandardMaterial3D
var grass: StandardMaterial3D
var sand: StandardMaterial3D
var roof: StandardMaterial3D
var facades: Array = []   # 0 панель, 1 кирпич, 2 стекло, 3 штукатурка, 4 тёмный модерн
var skins: Array = []     # [{"body": материал, "face": материал}]
var shirts: Array = []
var pants: Array = []
var hairs: Array = []
var shoes: Array = []
var leather: StandardMaterial3D

# Машины
var car_flake: Texture2D            # «зерно» металлика для краски
var car_glass: StandardMaterial3D
var car_tire: StandardMaterial3D
var car_rims: Array = []            # 0 серебро 5 спиц, 1 много спиц, 2 штампованный, 3 спорт с суппортом
var car_grille: StandardMaterial3D
var car_plastic: StandardMaterial3D
var car_chrome: StandardMaterial3D
var car_well: StandardMaterial3D
var car_headlight: StandardMaterial3D
var car_taillight: StandardMaterial3D
var car_plates: Array = []
var taxi_checker: StandardMaterial3D
var taxi_sign: StandardMaterial3D
var police_door: StandardMaterial3D
var police_red: StandardMaterial3D
var police_blue: StandardMaterial3D

# Пиксельный шрифт 5×7 для номеров и надписей
const FONT := {
	"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
	"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
	"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
	"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
	"6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
	"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("textures")
	_rng.seed = 42
	asphalt = _world_mat(_tex(_asphalt_img()), 0.25, 0.9)
	sidewalk = _world_mat(_tex(_tiles_img()), 0.5, 0.8)
	grass = _world_mat(_tex(_grass_img()), 0.2, 0.95)
	sand = _world_mat(_tex(_grain_img(Color(1.0, 0.97, 0.9), 0.07, 128)), 0.3, 0.95)
	sand.vertex_color_use_as_albedo = true
	roof = _world_mat(_tex(_grain_img(Color(0.4, 0.4, 0.39), 0.08, 128)), 0.25, 0.9)
	for style in 5:
		facades.append(_facade_mat(style))
	_build_people()
	_build_car_parts()


## Случайная внешность прохожего.
func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var skin: Dictionary = skins[rng.randi() % skins.size()]
	return {
		"skin": skin["body"], "face": skin["face"],
		"shirt": shirts[rng.randi() % shirts.size()],
		"pants": pants[rng.randi() % pants.size()],
		"hair": hairs[rng.randi() % hairs.size()],
		"shoes": shoes[rng.randi() % shoes.size()],
		"hair_style": rng.randi() % 4,
		"height": rng.randf_range(0.92, 1.06),
	}


## Внешность Лео: кожаная куртка, джинсы, тёмные волосы.
func leo_look() -> Dictionary:
	return {
		"skin": skins[1]["body"], "face": skins[1]["face"],
		"shirt": leather, "pants": pants[0], "hair": hairs[0], "shoes": shoes[0],
		"hair_style": 0, "height": 1.0,
	}


# --- Земля и дороги -----------------------------------------------------------

func _asphalt_img() -> Image:
	var patches := _seamless(256, 0.03, 11)
	var img := _new_img(256, 256)
	for y in 256:
		for x in 256:
			var v := 0.15 + (patches.get_pixel(x, y).r - 0.5) * 0.06 + _rng.randf_range(-0.035, 0.035)
			if _rng.randf() < 0.008:
				v += 0.12   # светлые камешки
			img.set_pixel(x, y, Color(v, v, v * 1.03))
	return img


func _tiles_img() -> Image:
	var img := _new_img(256, 256)
	var tone := {}
	for y in 256:
		for x in 256:
			var key := Vector2i(x / 64, y / 64)
			if not tone.has(key):
				tone[key] = _rng.randf_range(-0.04, 0.04)
			var v: float = 0.6 + tone[key] + _rng.randf_range(-0.03, 0.03)
			if x % 64 < 2 or y % 64 < 2:
				v = 0.42
			img.set_pixel(x, y, Color(v, v * 0.99, v * 0.95))
	return img


func _grass_img() -> Image:
	var big := _seamless(256, 0.02, 1)
	var small := _seamless(256, 0.15, 2)
	var img := _new_img(256, 256)
	for y in 256:
		for x in 256:
			var c := Color(0.2, 0.33, 0.14).lerp(Color(0.38, 0.48, 0.2), big.get_pixel(x, y).r)
			var k := 0.85 + 0.3 * small.get_pixel(x, y).r + _rng.randf_range(-0.05, 0.05)
			img.set_pixel(x, y, _shade(c, k))
	return img


func _grain_img(base: Color, amount: float, size: int) -> Image:
	var img := _new_img(size, size)
	for y in size:
		for x in size:
			img.set_pixel(x, y, _shade(base, 1.0 + _rng.randf_range(-amount, amount)))
	return img


# --- Фасады (256×256 = 2 окна × 2 этажа; окно 3 м, этаж 3,2 м) ---------------

func _facade_mat(style: int) -> StandardMaterial3D:
	var walls := [Color(0.72, 0.7, 0.66), Color(0.55, 0.27, 0.2), Color(0.3, 0.33, 0.36),
			Color(0.85, 0.77, 0.62), Color(0.2, 0.2, 0.22)]
	var wall: Color = walls[style]
	var img := _new_img(256, 256)
	var rough := _new_img(256, 256)
	rough.fill(Color(0.85, 0.85, 0.85))
	for y in 256:
		for x in 256:
			var c := _shade(wall, 1.0 + _rng.randf_range(-0.05, 0.05))
			if style == 1:   # кирпичная кладка
				var row := y / 8
				var off := 8 if row % 2 == 1 else 0
				if y % 8 == 0 or (x + off) % 16 == 0:
					c = Color(0.68, 0.65, 0.6)
				else:
					c = _shade(c, 1.0 + float((row * 7 + (x + off) / 16 * 13) % 5 - 2) * 0.04)
			img.set_pixel(x, y, c)

	for by in 2:
		for bx in 2:
			var ox := bx * 128
			var oy := by * 128
			match style:
				0:   # панельный дом
					_fill(img, rough, Rect2i(ox, oy, 128, 2), _shade(wall, 0.75), 0.9)
					_fill(img, rough, Rect2i(ox, oy, 2, 128), _shade(wall, 0.75), 0.9)
					_window(img, rough, Rect2i(ox + 26, oy + 30, 76, 62), Color(0.92, 0.92, 0.9), 4)
					_fill(img, rough, Rect2i(ox + 22, oy + 92, 84, 5), Color(0.8, 0.8, 0.78), 0.7)
				1:   # кирпич
					_fill(img, rough, Rect2i(ox + 30, oy + 18, 68, 8), Color(0.78, 0.74, 0.66), 0.8)
					_window(img, rough, Rect2i(ox + 34, oy + 26, 60, 70), Color(0.92, 0.92, 0.9), 4)
					_fill(img, rough, Rect2i(ox + 30, oy + 96, 68, 5), Color(0.78, 0.74, 0.66), 0.8)
				2:   # стеклянный офис
					_window(img, rough, Rect2i(ox, oy, 128, 100), Color(0.15, 0.16, 0.18), 3)
					_fill(img, rough, Rect2i(ox + 62, oy, 4, 100), Color(0.15, 0.16, 0.18), 0.4)
					_fill(img, rough, Rect2i(ox, oy + 100, 128, 28), Color(0.22, 0.24, 0.27), 0.45)
				3:   # штукатурка со ставнями и балконом
					var shutter := Color(0.25, 0.42, 0.35) if (bx + by) % 2 == 0 else Color(0.25, 0.35, 0.5)
					_fill(img, rough, Rect2i(ox + 20, oy + 30, 14, 64), shutter, 0.7)
					_fill(img, rough, Rect2i(ox + 94, oy + 30, 14, 64), shutter, 0.7)
					_window(img, rough, Rect2i(ox + 36, oy + 30, 56, 64), Color(0.4, 0.3, 0.2), 4)
					_fill(img, rough, Rect2i(ox + 14, oy + 100, 100, 4), Color(0.15, 0.15, 0.15), 0.5)
					for i in 9:
						_fill(img, rough, Rect2i(ox + 16 + i * 12, oy + 100, 2, 20), Color(0.15, 0.15, 0.15), 0.5)
				4:   # тёмный модерн
					_window(img, rough, Rect2i(ox + 20, oy + 10, 88, 104), Color(0.08, 0.08, 0.08), 3)

	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(img)
	m.roughness_texture = _tex(rough)
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _window(img: Image, rough: Image, r: Rect2i, frame: Color, fp: int) -> void:
	_fill(img, rough, r, frame, 0.6)
	# Стекло: тёмное, иногда свет в комнате или шторы
	var roll := _rng.randf()
	var glass := Color(0.17, 0.23, 0.3).lerp(Color(0.25, 0.32, 0.36), _rng.randf())
	var glass_rough := 0.08
	if roll < 0.1:
		glass = Color(0.75, 0.62, 0.42)
		glass_rough = 0.3
	elif roll < 0.25:
		glass = Color(0.62, 0.55, 0.5).lerp(Color(0.5, 0.35, 0.3), _rng.randf())
		glass_rough = 0.6
	var gx := r.position.x + fp
	var gy := r.position.y + fp
	var gw := r.size.x - fp * 2
	var gh := r.size.y - fp * 2
	for yy in gh:
		for xx in gw:
			var c := glass.lerp(_shade(glass, 1.5), float(yy) / gh * 0.6)
			if absf((xx - yy * 0.6) - gw * 0.3) < 3.0:
				c = c.lightened(0.2)   # блик
			img.set_pixel(gx + xx, gy + yy, c)
			rough.set_pixel(gx + xx, gy + yy, Color(glass_rough, glass_rough, glass_rough))


# --- Люди ----------------------------------------------------------------------

func _build_people() -> void:
	var tones := [Color(0.96, 0.8, 0.69), Color(0.87, 0.68, 0.53), Color(0.76, 0.57, 0.42),
			Color(0.55, 0.38, 0.26), Color(0.36, 0.24, 0.16)]
	for t in tones:
		var body := StandardMaterial3D.new()
		body.albedo_color = t
		body.roughness = 0.7
		var face := StandardMaterial3D.new()
		face.albedo_texture = _tex(_face_img(t))
		face.roughness = 0.7
		skins.append({"body": body, "face": face})

	var colors := [Color(0.85, 0.15, 0.15), Color(0.15, 0.3, 0.7), Color(0.95, 0.95, 0.95),
			Color(0.1, 0.1, 0.1), Color(0.2, 0.55, 0.3), Color(0.95, 0.75, 0.15),
			Color(0.5, 0.2, 0.55), Color(0.55, 0.6, 0.65), Color(0.95, 0.5, 0.6), Color(0.3, 0.6, 0.8)]
	for c in colors:
		shirts.append(_cloth(_fabric_img(c, "solid")))
	for c in [Color(0.15, 0.25, 0.55), Color(0.7, 0.15, 0.15), Color(0.1, 0.1, 0.1)]:
		shirts.append(_cloth(_fabric_img(c, "stripes")))
	for c in [Color(0.65, 0.15, 0.12), Color(0.2, 0.35, 0.25)]:
		shirts.append(_cloth(_fabric_img(c, "plaid")))
	leather = _cloth(_fabric_img(Color(0.32, 0.2, 0.12), "leather"))
	leather.roughness = 0.45

	pants.append(_cloth(_fabric_img(Color(0.2, 0.3, 0.5), "denim")))
	pants.append(_cloth(_fabric_img(Color(0.12, 0.17, 0.3), "denim")))
	pants.append(_cloth(_fabric_img(Color(0.1, 0.1, 0.11), "solid")))
	pants.append(_cloth(_fabric_img(Color(0.62, 0.55, 0.4), "solid")))
	pants.append(_cloth(_fabric_img(Color(0.4, 0.4, 0.42), "solid")))

	for c in [Color(0.05, 0.04, 0.04), Color(0.2, 0.12, 0.07), Color(0.4, 0.26, 0.15),
			Color(0.85, 0.7, 0.4), Color(0.6, 0.25, 0.1), Color(0.7, 0.7, 0.7)]:
		var h := _cloth(_fabric_img(c, "hair"))
		h.roughness = 0.55
		hairs.append(h)

	for c in [Color(0.08, 0.08, 0.08), Color(0.92, 0.92, 0.92), Color(0.35, 0.22, 0.12)]:
		var s := StandardMaterial3D.new()
		s.albedo_color = c
		s.roughness = 0.5
		shoes.append(s)


func _face_img(skin: Color) -> Image:
	# Развёртка сферы: лицо в центре (u = 0.5 смотрит на -Z)
	var img := _new_img(256, 128)
	img.fill(skin)
	var iris: Color = [Color(0.3, 0.18, 0.08), Color(0.2, 0.35, 0.55), Color(0.25, 0.4, 0.25)][_rng.randi() % 3]
	var brow := _shade(skin, 0.45)
	for side in [-1, 1]:
		var ex: int = 128 + side * 12
		_ellipse(img, ex, 57, 4.5, 2.6, Color(0.96, 0.96, 0.94))
		_ellipse(img, ex, 57, 2.2, 2.2, iris)
		img.set_pixel(ex, 57, Color(0.02, 0.02, 0.02))
		img.fill_rect(Rect2i(ex - 5, 50, 10, 2), brow)
	_ellipse(img, 128, 67, 2.5, 3.5, _shade(skin, 0.85))      # нос
	img.fill_rect(Rect2i(121, 79, 14, 2), Color(skin.r * 0.7 + 0.15, skin.g * 0.5, skin.b * 0.5))
	_ellipse(img, 116, 70, 4, 3, Color(skin.r, skin.g * 0.9, skin.b * 0.9))   # румянец
	_ellipse(img, 140, 70, 4, 3, Color(skin.r, skin.g * 0.9, skin.b * 0.9))
	return img


func _fabric_img(base: Color, kind: String) -> Image:
	var img := _new_img(64, 64)
	var col_tone := []
	for x in 64:
		col_tone.append(_rng.randf_range(-0.1, 0.1))
	for y in 64:
		for x in 64:
			var k := 1.0 + _rng.randf_range(-0.04, 0.04)
			var c := base
			match kind:
				"stripes":
					if (y / 6) % 2 == 0:
						c = Color(0.92, 0.92, 0.9)
				"plaid":
					if (x / 8) % 2 == 0:
						k *= 0.8
					if (y / 8) % 2 == 0:
						k *= 0.8
					if x % 16 == 0 or y % 16 == 0:
						c = Color(0.9, 0.85, 0.6)
				"denim":
					k *= 1.06 if (x + y) % 4 < 2 else 0.94
				"leather":
					k *= 1.0 + _rng.randf_range(-0.06, 0.06)
				"hair":
					k *= 1.0 + col_tone[x]
			img.set_pixel(x, y, _shade(c, k))
	return img


func _cloth(img: Image) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(img)
	m.roughness = 0.85
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(4, 4, 4)
	return m


# --- Машины --------------------------------------------------------------------

func _build_car_parts() -> void:
	car_flake = _tex(_grain_img(Color(1, 1, 1), 0.06, 64))

	car_glass = StandardMaterial3D.new()
	car_glass.albedo_color = Color(0.05, 0.07, 0.09)
	car_glass.metallic = 0.3
	car_glass.roughness = 0.04
	car_glass.metallic_specular = 0.9

	car_tire = _solid(Color(0.06, 0.06, 0.065), 0.9)
	car_plastic = _solid(Color(0.07, 0.07, 0.08), 0.7)
	car_well = _solid(Color(0.02, 0.02, 0.02), 1.0)
	car_chrome = _solid(Color(0.85, 0.86, 0.88), 0.12)
	car_chrome.metallic = 1.0

	for style in 4:
		var rim := StandardMaterial3D.new()
		rim.albedo_texture = _tex(_rim_img(style))
		rim.metallic = 0.85 if style != 2 else 0.4
		rim.roughness = 0.3
		rim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		rim.alpha_scissor_threshold = 0.5
		car_rims.append(rim)

	var grille := _new_img(64, 32)
	for y in 32:
		for x in 64:
			var v := 0.25 if y % 6 < 2 else 0.04
			if x < 2 or x > 61 or y < 2 or y > 29:
				v = 0.5   # хромированная рамка
			grille.set_pixel(x, y, Color(v, v, v * 1.05))
	car_grille = StandardMaterial3D.new()
	car_grille.albedo_texture = _tex(grille)
	car_grille.metallic = 0.6
	car_grille.roughness = 0.35

	var head := _new_img(64, 32)
	head.fill(Color(0.75, 0.78, 0.82))
	for cx in [18, 46]:
		_ellipse(head, cx, 16, 11, 11, Color(0.55, 0.58, 0.62))
		_ellipse(head, cx, 16, 6, 6, Color(1, 0.98, 0.92))
	car_headlight = StandardMaterial3D.new()
	car_headlight.albedo_texture = _tex(head)
	car_headlight.emission_enabled = true
	car_headlight.emission = Color(1, 0.96, 0.85)
	car_headlight.emission_energy_multiplier = 0.6
	car_headlight.roughness = 0.08
	car_headlight.metallic = 0.4

	var tail := _new_img(64, 32)
	for y in 32:
		for x in 64:
			var c := Color(0.75, 0.05, 0.04) if (x / 8) % 2 == 0 else Color(0.6, 0.03, 0.03)
			if x > 48:
				c = Color(0.85, 0.85, 0.85)   # белый фонарь заднего хода
			tail.set_pixel(x, y, c)
	car_taillight = StandardMaterial3D.new()
	car_taillight.albedo_texture = _tex(tail)
	car_taillight.emission_enabled = true
	car_taillight.emission = Color(0.9, 0.05, 0.03)
	car_taillight.emission_energy_multiplier = 0.5
	car_taillight.roughness = 0.1

	# Номера Ривьера-Бэй: синяя полоса «RB» и случайный номер вида A123BC
	var letters := "ABCEHKMOPTXY"
	for i in 12:
		var text := letters[_rng.randi() % letters.length()]
		for d in 3:
			text += str(_rng.randi() % 10)
		for d in 2:
			text += letters[_rng.randi() % letters.length()]
		var plate := _new_img(192, 48)
		plate.fill(Color(0.95, 0.95, 0.93))
		plate.fill_rect(Rect2i(0, 0, 192, 3), Color(0.1, 0.1, 0.1))
		plate.fill_rect(Rect2i(0, 45, 192, 3), Color(0.1, 0.1, 0.1))
		plate.fill_rect(Rect2i(0, 0, 3, 48), Color(0.1, 0.1, 0.1))
		plate.fill_rect(Rect2i(189, 0, 3, 48), Color(0.1, 0.1, 0.1))
		plate.fill_rect(Rect2i(3, 3, 22, 42), Color(0.1, 0.25, 0.65))
		_draw_text(plate, "RB", 4, 18, 2, Color.WHITE)
		_draw_text(plate, text, 32, 10, 4, Color(0.08, 0.08, 0.1))
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex(plate)
		m.roughness = 0.4
		car_plates.append(m)

	# Такси: шашечки и световой короб «TAXI»
	var checker := _new_img(64, 16)
	for y in 16:
		for x in 64:
			var black := ((x / 8) + (y / 8)) % 2 == 0
			checker.set_pixel(x, y, Color(0.05, 0.05, 0.05) if black else Color(0.95, 0.95, 0.92))
	taxi_checker = StandardMaterial3D.new()
	taxi_checker.albedo_texture = _tex(checker)
	taxi_checker.roughness = 0.4
	taxi_checker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

	var sign_img := _new_img(128, 40)
	sign_img.fill(Color(1.0, 0.85, 0.2))
	_draw_text(sign_img, "TAXI", 18, 6, 4, Color(0.05, 0.05, 0.05))
	taxi_sign = StandardMaterial3D.new()
	taxi_sign.albedo_texture = _tex(sign_img)
	taxi_sign.emission_enabled = true
	taxi_sign.emission_texture = taxi_sign.albedo_texture
	taxi_sign.emission_energy_multiplier = 0.5

	# Полиция: белая дверь с надписью и синей полосой, мигалка
	var door := _new_img(256, 64)
	door.fill(Color(0.95, 0.95, 0.95))
	door.fill_rect(Rect2i(0, 52, 256, 12), Color(0.1, 0.25, 0.7))
	_draw_text(door, "POLICE", 40, 10, 5, Color(0.1, 0.2, 0.6))
	police_door = StandardMaterial3D.new()
	police_door.albedo_texture = _tex(door)
	police_door.roughness = 0.3
	police_red = _solid(Color(0.9, 0.05, 0.05), 0.2)
	police_red.emission_enabled = true
	police_red.emission = Color(1, 0.1, 0.1)
	police_red.emission_energy_multiplier = 1.5
	police_blue = _solid(Color(0.05, 0.15, 0.9), 0.2)
	police_blue.emission_enabled = true
	police_blue.emission = Color(0.1, 0.3, 1)
	police_blue.emission_energy_multiplier = 1.5


func _rim_img(style: int) -> Image:
	var img := _new_img(128, 128)
	img.fill(Color(0, 0, 0, 0))
	var metal: Color = [Color(0.78, 0.79, 0.8), Color(0.7, 0.71, 0.73),
			Color(0.14, 0.14, 0.15), Color(0.22, 0.22, 0.24)][style]
	var spokes: int = [5, 10, 0, 6][style]
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5)
			var r := d.length() / 63.5
			if r > 1.0:
				continue
			var a := atan2(d.y, d.x)
			var c := Color(0.07, 0.07, 0.08)   # глубина диска
			if r > 0.86:
				c = _shade(metal, 1.15 - (r - 0.86) * 2.0)   # обод
			elif r < 0.2:
				c = metal
				if r > 0.1 and r < 0.15 and fposmod(a / TAU * 5.0, 1.0) < 0.3:
					c = _shade(metal, 0.5)   # гайки
			elif spokes == 0:
				c = _shade(metal, 0.9)
				if absf(r - 0.55) < 0.09 and fposmod(a / TAU * 8.0, 1.0) < 0.35:
					c = Color(0.05, 0.05, 0.05)   # отверстия
			else:
				var k := fposmod(a / TAU * spokes, 1.0)
				var w := (0.16 if spokes <= 6 else 0.11) * (1.3 - r * 0.5)
				if k < w or k > 1.0 - w:
					c = _shade(metal, 0.95 + 0.15 * (1.0 - r))
				elif style == 3 and r > 0.5 and r < 0.8 and a > -0.7 and a < 0.3:
					c = Color(0.8, 0.08, 0.05)   # красный суппорт
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	return img


func _draw_text(img: Image, text: String, x: int, y: int, scale: int, c: Color) -> void:
	var cx := x
	for ch in text:
		if FONT.has(ch):
			var rows: Array = FONT[ch]
			for ry in 7:
				var row: String = rows[ry]
				for rx in 5:
					if row[rx] == "1":
						img.fill_rect(Rect2i(cx + rx * scale, y + ry * scale, scale, scale), c)
		cx += 6 * scale


func _solid(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


# --- Помощники ---------------------------------------------------------------

func _world_mat(tex: Texture2D, scale: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _new_img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


func _tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _seamless(size: int, freq: float, seed_value: int) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = freq
	return noise.get_seamless_image(size, size)


func _shade(c: Color, k: float) -> Color:
	return Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), 1.0)


func _fill(img: Image, rough: Image, r: Rect2i, c: Color, roughness: float) -> void:
	img.fill_rect(r, c)
	rough.fill_rect(r, Color(roughness, roughness, roughness))


func _ellipse(img: Image, cx: int, cy: int, rx: float, ry: float, c: Color) -> void:
	for y in range(cy - int(ry) - 1, cy + int(ry) + 2):
		for x in range(cx - int(rx) - 1, cx + int(rx) + 2):
			var dx := (x - cx) / rx
			var dy := (y - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, c)
