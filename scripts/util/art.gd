extends RefCounted
class_name Art

static var _shapes: Dictionary = {}
static var _light_tex: Texture2D
static var _cone_tex: Texture2D
static var _marks: Dictionary = {}


static func apply(sprite: Sprite2D, path: String, height: float, fallback: Color, linear: bool = true) -> void:
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex = load(path)
	else:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(fallback)
		tex = ImageTexture.create_from_image(img)
	sprite.texture = tex
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if linear else CanvasItem.TEXTURE_FILTER_NEAREST
	var th := maxf(float(tex.get_height()), 1.0)
	sprite.scale = Vector2.ONE * (height / th)


static func shape_texture(kind: String, color: Color) -> Texture2D:
	var key := "%s_%d_%d_%d" % [kind, int(color.r * 255.0), int(color.g * 255.0), int(color.b * 255.0)]
	if _shapes.has(key):
		return _shapes[key]
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := color.darkened(0.45)
	var lit := color.lightened(0.22)
	if kind == "player":
		_fill_rect(img, 10, 20, 28, 24, Color(0.08, 0.09, 0.12))
		_fill_rect(img, 12, 23, 24, 18, Color(0.24, 0.26, 0.34))
		_fill_rect(img, 12, 23, 24, 4, Color(0.36, 0.38, 0.48))
		_fill_rect(img, 17, 8, 14, 14, Color(0.8, 0.72, 0.58))
		_fill_rect(img, 20, 13, 3, 3, Color(0.08, 0.08, 0.1))
		_fill_rect(img, 26, 13, 3, 3, Color(0.08, 0.08, 0.1))
	elif kind == "diamond":
		_fill_poly(img, PackedVector2Array([Vector2(24, 4), Vector2(44, 24), Vector2(24, 44), Vector2(4, 24)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(24, 8), Vector2(40, 24), Vector2(24, 40), Vector2(8, 24)]), color)
		_fill_rect(img, 20, 18, 3, 3, Color(0.05, 0.05, 0.07))
		_fill_rect(img, 26, 18, 3, 3, Color(0.05, 0.05, 0.07))
	elif kind == "triangle":
		_fill_poly(img, PackedVector2Array([Vector2(24, 4), Vector2(44, 42), Vector2(4, 42)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(24, 10), Vector2(38, 40), Vector2(10, 40)]), color)
		_fill_rect(img, 20, 24, 3, 3, Color(0.05, 0.05, 0.07))
		_fill_rect(img, 26, 24, 3, 3, Color(0.05, 0.05, 0.07))
	elif kind == "circle":
		_fill_circle(img, 24, 24, 20, edge)
		_fill_circle(img, 24, 24, 16, color)
		_fill_rect(img, 17, 20, 3, 3, Color(0.05, 0.05, 0.07))
		_fill_rect(img, 27, 20, 3, 3, Color(0.05, 0.05, 0.07))
	elif kind == "hex":
		_fill_poly(img, PackedVector2Array([Vector2(8, 20), Vector2(1, 4), Vector2(16, 16)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(40, 20), Vector2(47, 4), Vector2(32, 16)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(4, 8), Vector2(10, 16), Vector2(7, 18)]), lit)
		_fill_poly(img, PackedVector2Array([Vector2(44, 8), Vector2(38, 16), Vector2(41, 18)]), lit)
		_fill_poly(img, _hex(24, 28, 18), edge)
		_fill_poly(img, _hex(24, 28, 14), color)
		_fill_rect(img, 11, 16, 26, 3, Color(0.92, 0.74, 0.28))
		_fill_rect(img, 15, 24, 5, 4, Color(1.0, 0.32, 0.14))
		_fill_rect(img, 28, 24, 5, 4, Color(1.0, 0.32, 0.14))
		_fill_rect(img, 18, 32, 12, 3, Color(0.16, 0.04, 0.04))
	elif kind == "shard":
		_fill_poly(img, PackedVector2Array([Vector2(24, 2), Vector2(42, 16), Vector2(34, 44), Vector2(14, 44), Vector2(6, 16)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(24, 8), Vector2(36, 18), Vector2(30, 40), Vector2(18, 40), Vector2(12, 18)]), color)
		_fill_rect(img, 20, 20, 3, 3, Color(0.05, 0.05, 0.07))
		_fill_rect(img, 26, 20, 3, 3, Color(0.05, 0.05, 0.07))
	elif kind == "star":
		_fill_poly(img, _star(24, 26, 22, 9), edge)
		_fill_poly(img, _star(24, 26, 15, 6), color)
		_fill_rect(img, 20, 22, 3, 3, Color(0.05, 0.05, 0.07))
		_fill_rect(img, 26, 22, 3, 3, Color(0.05, 0.05, 0.07))
	elif kind == "crescent":
		_fill_circle(img, 20, 24, 16, edge)
		_fill_circle(img, 20, 24, 13, color)
		_fill_circle(img, 30, 22, 13, Color(0, 0, 0, 0))
		_fill_rect(img, 12, 20, 3, 3, Color(0.9, 0.2, 0.16))
	elif kind == "pillar":
		_fill_rect(img, 14, 3, 20, 42, edge)
		_fill_rect(img, 17, 6, 14, 36, color)
		_fill_rect(img, 17, 6, 14, 4, lit)
		_fill_rect(img, 20, 18, 3, 4, Color(0.05, 0.05, 0.07))
		_fill_rect(img, 26, 18, 3, 4, Color(0.05, 0.05, 0.07))
	elif kind == "eye":
		_fill_poly(img, PackedVector2Array([Vector2(4, 24), Vector2(24, 8), Vector2(44, 24), Vector2(24, 40)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(10, 24), Vector2(24, 14), Vector2(38, 24), Vector2(24, 34)]), color)
		_fill_circle(img, 24, 24, 6, Color(0.05, 0.04, 0.08))
		_fill_rect(img, 23, 16, 2, 16, Color(0.95, 0.9, 0.75))
	else:
		_fill_rect(img, 6, 8, 36, 36, edge)
		_fill_rect(img, 9, 11, 30, 30, color)
		_fill_rect(img, 9, 11, 30, 5, lit)
		_fill_rect(img, 16, 20, 4, 4, Color(0.06, 0.06, 0.08))
		_fill_rect(img, 28, 20, 4, 4, Color(0.06, 0.06, 0.08))
	var tex := ImageTexture.create_from_image(img)
	_shapes[key] = tex
	return tex


static func light_texture() -> Texture2D:
	if _light_tex != null:
		return _light_tex
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := float(n - 1) * 0.5
	for y in n:
		for x in n:
			var dx := (float(x) - c) / c
			var dy := (float(y) - c) / c
			var dist := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - dist, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			a = pow(a, 1.25)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_light_tex = ImageTexture.create_from_image(img)
	return _light_tex


static func apply_weapon(sprite: Sprite2D, key: String, height: float, tint: Color) -> void:
	var path := "res://assets/sprites/icon_%s.png" % key
	if ResourceLoader.exists(path):
		apply(sprite, path, height, tint, false)
	else:
		sprite.texture = _weapon_mark(key)
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2.ONE * (height / 48.0)
	sprite.modulate = tint


static func armor_texture(slot: String, color: Color, piece_id: String = "") -> Texture2D:
	var key := "arm_%s_%s_%d_%d_%d" % [slot, piece_id, int(color.r * 255.0), int(color.g * 255.0), int(color.b * 255.0)]
	if _marks.has(key):
		return _marks[key]
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := color.darkened(0.4)
	var lit := color.lightened(0.25)
	if slot == "helm":
		_fill_poly(img, PackedVector2Array([Vector2(8, 22), Vector2(14, 8), Vector2(34, 8), Vector2(40, 22), Vector2(36, 30), Vector2(12, 30)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(12, 22), Vector2(16, 12), Vector2(32, 12), Vector2(36, 22), Vector2(33, 27), Vector2(15, 27)]), color)
		_fill_rect(img, 16, 12, 16, 3, lit)
		_fill_rect(img, 20, 20, 3, 3, Color(0.05, 0.05, 0.08))
		_fill_rect(img, 26, 20, 3, 3, Color(0.05, 0.05, 0.08))
	else:
		_fill_rect(img, 8, 10, 32, 28, edge)
		_fill_rect(img, 11, 13, 26, 22, color)
		_fill_rect(img, 11, 13, 26, 4, lit)
		_fill_rect(img, 22, 16, 4, 16, edge)
		_fill_poly(img, PackedVector2Array([Vector2(4, 14), Vector2(14, 12), Vector2(10, 30)]), edge)
		_fill_poly(img, PackedVector2Array([Vector2(44, 14), Vector2(34, 12), Vector2(38, 30)]), edge)
	if piece_id == "iron_cap" or piece_id == "warden_helm":
		_fill_rect(img, 14, 26, 20, 3, lit)
	elif piece_id == "hex_visor":
		_fill_rect(img, 16, 22, 16, 3, Color(0.75, 0.35, 1.0))
	elif piece_id == "crown_ash":
		_fill_poly(img, PackedVector2Array([Vector2(16, 16), Vector2(20, 6), Vector2(24, 16), Vector2(28, 6), Vector2(32, 16)]), lit)
	elif piece_id == "grave_sallet":
		_fill_poly(img, PackedVector2Array([Vector2(24, 10), Vector2(34, 28), Vector2(14, 28)]), edge)
	elif piece_id == "bone_mail":
		_fill_rect(img, 14, 16, 20, 2, Color(0.95, 0.9, 0.75))
		_fill_rect(img, 14, 22, 20, 2, Color(0.95, 0.9, 0.75))
		_fill_rect(img, 14, 28, 20, 2, Color(0.95, 0.9, 0.75))
	elif piece_id == "spellward":
		_fill_circle(img, 24, 24, 6, Color(0.45, 0.7, 1.0))
	elif piece_id == "void_harness":
		_fill_poly(img, PackedVector2Array([Vector2(12, 14), Vector2(18, 14), Vector2(36, 34), Vector2(30, 34)]), Color(0.55, 0.25, 0.85))
	elif piece_id == "titan_shell":
		_fill_rect(img, 6, 12, 8, 10, edge)
		_fill_rect(img, 34, 12, 8, 10, edge)
	var tex := ImageTexture.create_from_image(img)
	_marks[key] = tex
	return tex


static func _weapon_mark(key: String) -> Texture2D:
	if _marks.has("w_" + key):
		return _marks["w_" + key]
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var metal := Color(0.82, 0.78, 0.7)
	var wood := Color(0.45, 0.32, 0.2)
	if key == "spear":
		_fill_rect(img, 22, 14, 4, 28, wood)
		_fill_poly(img, PackedVector2Array([Vector2(24, 2), Vector2(34, 18), Vector2(14, 18)]), metal)
		_fill_rect(img, 16, 16, 16, 3, metal.darkened(0.2))
	elif key == "wand_bone":
		_fill_rect(img, 22, 16, 4, 26, Color(0.86, 0.8, 0.66))
		_fill_circle(img, 24, 14, 5, Color(0.93, 0.88, 0.74))
		_fill_circle(img, 24, 40, 4, Color(0.7, 0.62, 0.48))
		_fill_rect(img, 18, 22, 3, 8, Color(0.78, 0.72, 0.58))
		_fill_rect(img, 27, 28, 3, 8, Color(0.78, 0.72, 0.58))
	elif key == "wand_cinder":
		_fill_rect(img, 22, 22, 4, 22, wood)
		_fill_poly(img, PackedVector2Array([Vector2(24, 2), Vector2(34, 18), Vector2(24, 14), Vector2(14, 20)]), Color(1.0, 0.42, 0.12))
		_fill_poly(img, PackedVector2Array([Vector2(24, 6), Vector2(29, 16), Vector2(19, 16)]), Color(1.0, 0.78, 0.28))
	elif key == "wand_frost":
		_fill_rect(img, 23, 18, 2, 24, Color(0.55, 0.72, 0.82))
		_fill_poly(img, PackedVector2Array([Vector2(24, 2), Vector2(30, 16), Vector2(18, 16)]), Color(0.78, 0.95, 1.0))
		_fill_poly(img, PackedVector2Array([Vector2(24, 8), Vector2(27, 15), Vector2(21, 15)]), Color(0.95, 1.0, 1.0))
		_fill_rect(img, 16, 34, 16, 3, Color(0.45, 0.7, 0.9))
	elif key == "wand_hex":
		_fill_rect(img, 22, 18, 4, 24, Color(0.35, 0.22, 0.42))
		_fill_poly(img, PackedVector2Array([Vector2(24, 6), Vector2(34, 16), Vector2(24, 22), Vector2(14, 16)]), Color(0.62, 0.28, 0.9))
		_fill_circle(img, 24, 15, 3, Color(0.9, 0.55, 1.0))
		_fill_rect(img, 14, 26, 6, 2, Color(0.55, 0.3, 0.7))
		_fill_rect(img, 28, 32, 6, 2, Color(0.55, 0.3, 0.7))
	elif key == "wand_star":
		_fill_rect(img, 22, 22, 4, 20, Color(0.55, 0.42, 0.22))
		_fill_poly(img, PackedVector2Array([
			Vector2(24, 2), Vector2(27, 12), Vector2(38, 12), Vector2(29, 18),
			Vector2(32, 28), Vector2(24, 22), Vector2(16, 28), Vector2(19, 18),
			Vector2(10, 12), Vector2(21, 12)
		]), Color(1.0, 0.86, 0.42))
	else:
		_fill_rect(img, 20, 8, 8, 30, metal)
	var tex := ImageTexture.create_from_image(img)
	_marks["w_" + key] = tex
	return tex


static func configure_light(light: PointLight2D, color: Color, energy: float, scale: float) -> void:
	light.texture = light_texture()
	light.texture_scale = scale
	light.color = color
	light.energy = energy
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_color = Color(0, 0, 0, 1)


static func cone_texture() -> Texture2D:
	if _cone_tex != null:
		return _cone_tex
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := float(n - 1) * 0.5
	for y in n:
		for x in n:
			var dx := (float(x) - c) / c
			var dy := (float(y) - c) / c
			if dx < 0.0:
				continue
			var along: float = clampf(dx, 0.0, 1.0)
			var half_w: float = lerpf(0.58, 0.98, along)
			var side := absf(dy) / maxf(half_w, 0.001)
			if side > 1.0:
				continue
			var edge := 1.0 - _smooth((side - 0.28) / 0.72)
			var fall: float = pow(1.0 - along, 0.85) * (1.0 - _smooth((along - 0.42) / 0.58))
			var core := 1.0 - _smooth(side / 0.45)
			var a := clampf(edge * fall * (0.45 + 0.55 * core), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_cone_tex = ImageTexture.create_from_image(img)
	return _cone_tex


static func talisman_texture(effect: String, tint: Color) -> Texture2D:
	var key := "%s_%d_%d_%d" % [effect, int(tint.r * 255.0), int(tint.g * 255.0), int(tint.b * 255.0)]
	if _marks.has(key):
		return _marks[key]
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := tint.darkened(0.4)
	var lit := tint.lightened(0.28)
	match effect:
		"health":
			_fill_rect(img, 18, 6, 12, 36, edge)
			_fill_rect(img, 6, 18, 36, 12, edge)
			_fill_rect(img, 20, 8, 8, 32, tint)
			_fill_rect(img, 8, 20, 32, 8, tint)
			_fill_rect(img, 20, 20, 8, 8, lit)
		"spirit_kill":
			_fill_poly(img, PackedVector2Array([Vector2(24, 4), Vector2(40, 28), Vector2(24, 44), Vector2(8, 28)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(24, 10), Vector2(34, 28), Vector2(24, 40), Vector2(14, 28)]), tint)
			_fill_rect(img, 22, 18, 4, 10, lit)
		"speed":
			_fill_poly(img, PackedVector2Array([Vector2(6, 14), Vector2(28, 14), Vector2(18, 24), Vector2(6, 24)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(14, 24), Vector2(42, 24), Vector2(30, 36), Vector2(14, 36)]), tint)
			_fill_poly(img, PackedVector2Array([Vector2(10, 16), Vector2(24, 16), Vector2(16, 22)]), lit)
		"reduction":
			_fill_poly(img, PackedVector2Array([Vector2(24, 4), Vector2(42, 14), Vector2(36, 40), Vector2(12, 40), Vector2(6, 14)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(24, 10), Vector2(36, 16), Vector2(32, 36), Vector2(16, 36), Vector2(12, 16)]), tint)
			_fill_rect(img, 21, 18, 6, 12, lit)
		"crit":
			_fill_poly(img, PackedVector2Array([Vector2(24, 6), Vector2(42, 24), Vector2(24, 42), Vector2(6, 24)]), edge)
			_fill_circle(img, 24, 24, 10, tint)
			_fill_circle(img, 24, 24, 4, Color(0.05, 0.04, 0.06))
			_fill_rect(img, 28, 16, 4, 4, lit)
		"haste":
			_fill_poly(img, PackedVector2Array([Vector2(8, 12), Vector2(30, 18), Vector2(8, 24)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(16, 22), Vector2(42, 28), Vector2(16, 36)]), tint)
			_fill_rect(img, 22, 8, 4, 8, lit)
		"lifesteal":
			_fill_rect(img, 20, 8, 8, 32, edge)
			_fill_rect(img, 8, 20, 32, 8, edge)
			_fill_circle(img, 24, 38, 5, tint)
			_fill_rect(img, 22, 22, 4, 4, lit)
		"spirit":
			_fill_poly(img, PackedVector2Array([Vector2(24, 6), Vector2(40, 18), Vector2(34, 40), Vector2(14, 40), Vector2(8, 18)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(24, 12), Vector2(34, 20), Vector2(30, 36), Vector2(18, 36), Vector2(14, 20)]), tint)
			_fill_circle(img, 24, 24, 3, lit)
		"gems":
			_fill_poly(img, PackedVector2Array([Vector2(24, 4), Vector2(42, 18), Vector2(34, 42), Vector2(14, 42), Vector2(6, 18)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(24, 12), Vector2(34, 20), Vector2(30, 36), Vector2(18, 36), Vector2(14, 20)]), tint)
			_fill_rect(img, 22, 20, 4, 10, lit)
		"regen":
			_fill_circle(img, 24, 24, 16, edge)
			_fill_circle(img, 24, 24, 12, Color(0.05, 0.04, 0.06))
			_fill_rect(img, 21, 12, 6, 24, tint)
			_fill_rect(img, 12, 21, 24, 6, tint)
			_fill_rect(img, 22, 22, 4, 4, lit)
		_:
			_fill_poly(img, PackedVector2Array([Vector2(24, 40), Vector2(8, 16), Vector2(18, 16), Vector2(24, 6), Vector2(30, 16), Vector2(40, 16)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(24, 34), Vector2(14, 18), Vector2(20, 18), Vector2(24, 10), Vector2(28, 18), Vector2(34, 18)]), tint)
			_fill_rect(img, 22, 18, 4, 6, lit)
	var tex := ImageTexture.create_from_image(img)
	_marks[key] = tex
	return tex


static func _smooth(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, color: Color) -> void:
	for y in h:
		for x in w:
			var px := x0 + x
			var py := y0 + y
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				img.set_pixel(px, py, color)


static func _fill_circle(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	var r2 := radius * radius
	for y in img.get_height():
		for x in img.get_width():
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, color)


static func _fill_poly(img: Image, pts: PackedVector2Array, color: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if Geometry2D.is_point_in_polygon(Vector2(x, y), pts):
				img.set_pixel(x, y, color)


static func _hex(cx: float, cy: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := -PI * 0.5 + TAU * float(i) / 6.0
		pts.append(Vector2(cx, cy) + Vector2.from_angle(a) * r)
	return pts


static func _star(cx: float, cy: float, outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * float(i) / 10.0
		var r := outer if i % 2 == 0 else inner
		pts.append(Vector2(cx, cy) + Vector2.from_angle(a) * r)
	return pts
