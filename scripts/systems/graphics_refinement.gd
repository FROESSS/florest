class_name GraphicsRefinement
extends RefCounted
## Camada adicional de acabamento pixel a pixel. Não altera a grade, colisões ou lógica das salas.

const TILE := 16
const INK := Color("0c0b0e")

static func _hash2(x: int, y: int, seed_value: int) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (seed_value * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

static func _shade(c: Color, factor: float) -> Color:
	return Color(clampf(c.r * factor, 0.0, 1.0), clampf(c.g * factor, 0.0, 1.0), clampf(c.b * factor, 0.0, 1.0), c.a)

static func _pixel(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

static func _distance(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return dr * dr + dg * dg + db * db

static func _is_ink(c: Color) -> bool:
	return c.a > 0.5 and _distance(c, INK) < 0.002

## Textura determinística extra por tile: grão, desgaste, fissuras e detalhes de material.
static func finish_room(img: Image, wall: PackedByteArray, w: int, h: int, theme_name: String, seed_value: int, intensity: float = 1.0) -> void:
	if img == null or intensity <= 0.0 or w <= 0 or h <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x4f1bbcdc
	for ty in range(h):
		for tx in range(w):
			var index := ty * w + tx
			if wall[index] == 1:
				if ty + 1 < h and wall[(ty + 1) * w + tx] == 0:
					_finish_wall(img, tx, ty, theme_name, seed_value, rng, intensity)
			else:
				_finish_floor(img, tx, ty, theme_name, seed_value, rng, intensity)

static func _finish_floor(img: Image, tx: int, ty: int, theme_name: String, seed_value: int, rng: RandomNumberGenerator, intensity: float) -> void:
	var x0 := tx * TILE
	var y0 := ty * TILE
	var tile_hash := _hash2(tx, ty, seed_value + 1701)
	var marks := int(lerpf(3.0, 9.0, clampf(intensity, 0.0, 1.5)))
	for i in range(marks):
		var hv := _hash2(tx * 17 + i, ty * 29 - i, seed_value + 91)
		var px := x0 + 1 + hv % 14
		var py := y0 + 1 + (hv >> 4) % 14
		var original := img.get_pixel(px, py)
		if original.a < 0.5:
			continue
		var factor := 0.82 if hv % 3 == 0 else (1.12 if hv % 3 == 1 else 0.94)
		_pixel(img, px, py, _shade(original, factor))
	match theme_name:
		"orfanato", "quarto", "memoria":
			if tile_hash % 3 == 0:
				var seam_x := x0 + 3 + tile_hash % 10
				var seam_y := y0 + 4 + (tile_hash >> 3) % 8
				for k in range(4 + tile_hash % 5):
					_pixel(img, seam_x + k, seam_y + (k % 2), Color("30251e"))
			if tile_hash % 5 == 1:
				var knot_x := x0 + 4 + tile_hash % 8
				var knot_y := y0 + 4 + (tile_hash >> 4) % 8
				_pixel(img, knot_x, knot_y, Color("302016"))
				_pixel(img, knot_x + 1, knot_y, Color("8c6744"))
				_pixel(img, knot_x, knot_y + 1, Color("4a3425"))
		"lab":
			if tile_hash % 4 == 0:
				var crack_x := x0 + 3 + tile_hash % 9
				var crack_y := y0 + 2 + (tile_hash >> 4) % 7
				for k in range(5 + tile_hash % 5):
					_pixel(img, crack_x + (k / 3), crack_y + k, Color("555953"))
				_pixel(img, crack_x - 1, crack_y + 2, Color("d0d2c8"))
		"exterior":
			for i in range(2 + tile_hash % 3):
				var gx := x0 + 2 + (tile_hash >> (i * 3)) % 12
				var gy := y0 + 3 + (tile_hash >> (i * 4 + 1)) % 10
				_pixel(img, gx, gy, Color("77944c"))
				_pixel(img, gx + 1, gy - 1, Color("9aac5a"))
				_pixel(img, gx, gy + 1, Color("344c2a"))
		"ruina", "concreto", "estrada":
			if tile_hash % 3 == 0:
				var cx := x0 + 3 + tile_hash % 9
				var cy := y0 + 3 + (tile_hash >> 4) % 8
				for k in range(4 + tile_hash % 6):
					_pixel(img, cx + (k / 3), cy + k, Color("242321"))
					if k % 3 == 0:
						_pixel(img, cx + 1 + (k / 3), cy + k, Color("77736b"))
			if tile_hash % 7 == 2:
				_pixel(img, x0 + 4 + tile_hash % 8, y0 + 4 + (tile_hash >> 5) % 8, Color("b0a28a"))
		"organico":
			var vein_x := x0 + 3 + tile_hash % 10
			var vein_y := y0 + 2 + (tile_hash >> 4) % 8
			for k in range(5):
				_pixel(img, vein_x + (k % 2), vein_y + k, Color("672332"))
			_pixel(img, vein_x - 1, vein_y + 2, Color("c06a7e"))
			if tile_hash % 4 == 0:
				_pixel(img, vein_x + 2, vein_y + 1, Color("e08b98"))

static func _finish_wall(img: Image, tx: int, ty: int, theme_name: String, seed_value: int, rng: RandomNumberGenerator, intensity: float) -> void:
	var x0 := tx * TILE
	var y0 := ty * TILE
	var hv := _hash2(tx, ty, seed_value + 2903)
	# Borda de luz quebrada: reforça a profundidade sem suavizar os pixels.
	for k in range(2 + hv % 4):
		var px := x0 + 2 + (hv >> (k * 2)) % 12
		_pixel(img, px, y0 + 1 + k, Color("9a957f") if theme_name != "lab" else Color("d7d8cf"))
	if hv % 3 == 0:
		var cx := x0 + 3 + hv % 9
		var cy := y0 + 5 + (hv >> 4) % 5
		for k in range(4 + hv % 6):
			_pixel(img, cx + (k / 3), cy + k, Color("211d19"))
			if k % 3 == 0:
				_pixel(img, cx + 1 + (k / 3), cy + k, Color("817667"))
	if theme_name in ["orfanato", "quarto", "memoria"] and hv % 5 == 0:
		_pixel(img, x0 + 3 + hv % 10, y0 + 5 + (hv >> 3) % 7, Color("c1a06b"))
		_pixel(img, x0 + 4 + hv % 10, y0 + 5 + (hv >> 3) % 7, Color("4a3828"))
	if theme_name == "lab" and hv % 4 == 0:
		for k in range(3):
			_pixel(img, x0 + 4 + (hv >> (k * 2)) % 9, y0 + 7 + k, Color("8e5945"))
	if theme_name == "organico" and hv % 3 == 0:
		var vx := x0 + 5 + hv % 7
		for k in range(6):
			_pixel(img, vx + (k % 2), y0 + 6 + k, Color("34101c"))
			if k % 2 == 0:
				_pixel(img, vx + 1, y0 + 6 + k, Color("b34d67"))

## Acabamento dos sprites: sombreamento orientado, textura de tecido, cabelo e pele.
static func enhance_character(img: Image, style: Dictionary, style_name: String, direction: String, animation: String, frame: int) -> void:
	var src := img.duplicate() as Image
	var palette: Array[Color] = [
		style.get("shirt", Color("3f72b8")),
		style.get("pants", Color("4b4d5c")),
		style.get("skin", Color("e0b08c")),
		style.get("hair", Color("2a1c18")),
	]
	var seed_value := (style_name + direction + animation).hash() + frame * 101
	for y in range(1, img.get_height() - 1):
		for x in range(1, img.get_width() - 1):
			var c := src.get_pixel(x, y)
			if c.a < 0.5 or _is_ink(c):
				continue
			# Mantém a silhueta limpa: só trabalha pixels realmente internos.
			if src.get_pixel(x - 1, y).a < 0.5 or src.get_pixel(x + 1, y).a < 0.5 or src.get_pixel(x, y - 1).a < 0.5 or src.get_pixel(x, y + 1).a < 0.5:
				continue
			var material := -1
			var nearest := 999.0
			for i in range(palette.size()):
				var d := _distance(c, palette[i])
				if d < nearest:
					nearest = d
					material = i
			if nearest > 0.22:
				continue
			var hv := _hash2(x, y, seed_value)
			var factor := 1.0
			match material:
				0: # tecido: trama discreta e dobras
					if hv % 17 == 0:
						factor = 0.78
					elif hv % 29 == 0 or (y % 7 == 0 and x % 3 == 0):
						factor = 1.18
				1: # tecido da calça: vincos verticais
					if x % 4 == 0 and y > 18:
						factor = 0.84
					elif hv % 23 == 0:
						factor = 1.12
				2: # pele: pequenas variações de luz
					if hv % 19 == 0:
						factor = 1.12
					elif hv % 31 == 0:
						factor = 0.88
				3: # cabelo: mechas e áreas de sombra
					if (x + y + frame) % 6 == 0:
						factor = 1.17
					elif hv % 13 == 0:
						factor = 0.76
			if factor != 1.0:
				_pixel(img, x, y, _shade(c, factor))

## Pequenos sinais de uso nos props, respeitando transparência e contorno existentes.
static func enhance_prop(img: Image, kind: String, w: int, h: int, variant: String) -> void:
	if w < 4 or h < 4:
		return
	var seed_value := (kind + variant).hash() + w * 31 + h * 7
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var metal := kind in ["panel", "terminal", "console", "capsule", "locker", "cabinet", "boiler", "reactor", "bucket", "elevator", "labdoor", "surgery", "fridge", "stove"]
	var wood := kind in ["bed", "wardrobe", "desk", "reception", "drawers", "dresser", "toybox", "chair", "table", "bench", "crib", "schooldesk", "shelf", "crate", "box", "door", "musicbox"]
	# Luz superior e oclusão inferior dão volume sem alterar o tamanho do sprite.
	for x in range(1, w - 1):
		var top := img.get_pixel(x, 1)
		if top.a > 0.5 and not _is_ink(top):
			_pixel(img, x, 1, _shade(top, 1.16))
		var bottom := img.get_pixel(x, h - 2)
		if bottom.a > 0.5 and not _is_ink(bottom):
			_pixel(img, x, h - 2, _shade(bottom, 0.78))
	for i in range(mini(8, maxi(2, int(w * h / 36)))):
		var x := rng.randi_range(1, w - 2)
		var y := rng.randi_range(1, h - 2)
		var c := img.get_pixel(x, y)
		if c.a < 0.5 or _is_ink(c):
			continue
		if metal:
			_pixel(img, x, y, _shade(c, 0.72))
			_pixel(img, x + 1, y, Color("b8c0c2"))
		elif wood:
			_pixel(img, x, y, _shade(c, 0.76))
			if i % 2 == 0:
				_pixel(img, x + 1, y, Color("b18a5c"))
		else:
			_pixel(img, x, y, _shade(c, 0.84))
	# Rebites discretos em máquinas e móveis maiores.
	if metal and w >= 12 and h >= 12:
		for p in [Vector2i(3, 3), Vector2i(w - 4, 3), Vector2i(3, h - 4), Vector2i(w - 4, h - 4)]:
			var c := img.get_pixel(p.x, p.y)
			if c.a > 0.5:
				_pixel(img, p.x, p.y, Color("d4d0bf"))
				_pixel(img, p.x + 1, p.y, Color("454b50"))