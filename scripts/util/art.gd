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
		sprite.scale = Vector2.ONE * (height / float(sprite.texture.get_height()))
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
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var metal := Color(0.9, 0.86, 0.76)
	var edge := Color(0.16, 0.14, 0.12)
	var wood := Color(0.46, 0.3, 0.16)
	var grip := Color(0.32, 0.16, 0.12)
	var gold := Color(0.95, 0.74, 0.28)
	match key:
		"dagger":
			_fill_poly(img, PackedVector2Array([Vector2(32, 16), Vector2(40, 36), Vector2(24, 36)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(32, 18), Vector2(37, 34), Vector2(27, 34)]), metal)
			_fill_rect(img, 22, 34, 20, 3, gold)
			_fill_rect(img, 29, 38, 6, 12, grip)
			_fill_circle(img, 32, 52, 4, gold)
		"greatsword", "cleaver":
			var wide := 16 if key == "cleaver" else 11
			_fill_poly(img, PackedVector2Array([Vector2(32, 2), Vector2(32 + wide, 40), Vector2(32 - wide, 40)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(32, 6), Vector2(32 + wide - 3, 38), Vector2(32 - wide + 3, 38)]), metal)
			_fill_rect(img, 31, 10, 2, 24, Color(0.55, 0.52, 0.48))
			_fill_rect(img, 12, 38, 40, 4, gold)
			_fill_rect(img, 28, 43, 8, 12, grip)
			_fill_circle(img, 32, 58, 4, metal)
		"axe":
			_fill_rect(img, 30, 10, 4, 48, wood)
			_fill_poly(img, PackedVector2Array([Vector2(34, 8), Vector2(56, 16), Vector2(52, 34), Vector2(34, 28)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(34, 11), Vector2(52, 18), Vector2(48, 31), Vector2(34, 26)]), metal)
			_fill_rect(img, 26, 16, 8, 3, gold)
		"mace":
			_fill_rect(img, 30, 24, 4, 32, wood)
			_fill_circle(img, 32, 18, 12, edge)
			_fill_circle(img, 32, 18, 9, metal)
			_fill_rect(img, 30, 4, 4, 8, metal)
			_fill_rect(img, 18, 16, 6, 4, metal)
			_fill_rect(img, 40, 16, 6, 4, metal)
			_fill_circle(img, 32, 18, 3, gold)
		"flail":
			_fill_rect(img, 18, 46, 16, 5, wood)
			_fill_rect(img, 24, 28, 2, 18, metal)
			_fill_rect(img, 28, 20, 2, 16, metal.darkened(0.15))
			_fill_circle(img, 40, 16, 10, edge)
			_fill_circle(img, 40, 16, 7, metal)
			_fill_rect(img, 38, 6, 3, 6, gold)
		"hammer":
			_fill_rect(img, 30, 20, 4, 38, wood)
			_fill_rect(img, 12, 8, 40, 16, edge)
			_fill_rect(img, 15, 11, 34, 10, metal)
			_fill_rect(img, 15, 11, 34, 3, gold)
			_fill_rect(img, 28, 18, 8, 6, grip)
		"scythe":
			_fill_rect(img, 18, 8, 4, 50, wood)
			_fill_poly(img, PackedVector2Array([Vector2(20, 8), Vector2(52, 10), Vector2(48, 22), Vector2(24, 28)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(22, 11), Vector2(48, 13), Vector2(44, 20), Vector2(24, 24)]), metal)
			_fill_rect(img, 16, 24, 8, 3, gold)
		"spear", "pike":
			var shaft_w := 3 if key == "pike" else 4
			_fill_rect(img, 32 - int(shaft_w / 2), 18, shaft_w, 42, wood)
			_fill_poly(img, PackedVector2Array([Vector2(32, 2), Vector2(44, 22), Vector2(20, 22)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(32, 6), Vector2(40, 20), Vector2(24, 20)]), metal)
			_fill_rect(img, 22, 20, 20, 3, gold)
		"glaive":
			_fill_rect(img, 22, 16, 4, 44, wood)
			_fill_poly(img, PackedVector2Array([Vector2(24, 4), Vector2(48, 18), Vector2(40, 28), Vector2(24, 22)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(26, 8), Vector2(44, 18), Vector2(38, 25), Vector2(26, 20)]), metal)
			_fill_rect(img, 18, 20, 10, 3, gold)
		"halberd":
			_fill_rect(img, 30, 14, 4, 46, wood)
			_fill_poly(img, PackedVector2Array([Vector2(32, 2), Vector2(40, 16), Vector2(24, 16)]), metal)
			_fill_poly(img, PackedVector2Array([Vector2(34, 14), Vector2(54, 18), Vector2(48, 32), Vector2(34, 26)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(34, 16), Vector2(50, 20), Vector2(46, 29), Vector2(34, 24)]), metal)
			_fill_rect(img, 20, 30, 8, 3, gold)
		"rapier":
			_fill_rect(img, 31, 6, 2, 36, metal)
			_fill_circle(img, 32, 44, 8, edge)
			_fill_circle(img, 32, 44, 5, Color(0.2, 0.18, 0.16, 0))
			_fill_circle(img, 32, 44, 6, gold)
			_fill_circle(img, 32, 44, 3, Color(0, 0, 0, 0))
			_fill_rect(img, 30, 48, 4, 10, grip)
		"khopesh":
			_fill_poly(img, PackedVector2Array([
				Vector2(22, 40), Vector2(26, 18), Vector2(40, 8), Vector2(50, 16),
				Vector2(46, 24), Vector2(32, 22), Vector2(28, 42)
			]), edge)
			_fill_poly(img, PackedVector2Array([
				Vector2(24, 38), Vector2(28, 20), Vector2(38, 12), Vector2(46, 18),
				Vector2(34, 20), Vector2(28, 40)
			]), metal)
			_fill_rect(img, 20, 40, 12, 4, gold)
			_fill_rect(img, 22, 44, 6, 12, grip)
		"whip":
			_fill_rect(img, 14, 46, 10, 8, grip)
			_fill_poly(img, PackedVector2Array([
				Vector2(22, 48), Vector2(30, 36), Vector2(24, 28), Vector2(36, 18),
				Vector2(30, 10), Vector2(46, 8), Vector2(40, 16), Vector2(32, 22),
				Vector2(40, 34), Vector2(28, 42)
			]), metal)
		"claws":
			_fill_rect(img, 16, 40, 32, 10, grip)
			_fill_poly(img, PackedVector2Array([Vector2(18, 40), Vector2(14, 8), Vector2(22, 40)]), metal)
			_fill_poly(img, PackedVector2Array([Vector2(28, 40), Vector2(30, 4), Vector2(36, 40)]), metal)
			_fill_poly(img, PackedVector2Array([Vector2(40, 40), Vector2(48, 12), Vector2(52, 40)]), metal)
			_fill_rect(img, 16, 38, 36, 3, gold)
		"saw":
			_fill_rect(img, 14, 28, 36, 10, edge)
			_fill_rect(img, 16, 30, 32, 6, metal)
			for i in 6:
				_fill_poly(img, PackedVector2Array([
					Vector2(16 + i * 6, 28), Vector2(19 + i * 6, 16), Vector2(22 + i * 6, 28)
				]), metal)
			_fill_rect(img, 28, 38, 8, 16, grip)
		"trident":
			_fill_rect(img, 30, 22, 4, 38, wood)
			_fill_rect(img, 16, 8, 4, 22, metal)
			_fill_rect(img, 30, 4, 4, 22, metal)
			_fill_rect(img, 44, 8, 4, 22, metal)
			_fill_rect(img, 16, 22, 32, 4, gold)
		"staff":
			_fill_rect(img, 30, 14, 4, 46, wood)
			_fill_circle(img, 32, 12, 9, edge)
			_fill_circle(img, 32, 12, 6, Color(0.55, 0.72, 1.0))
			_fill_rect(img, 24, 20, 16, 3, gold)
		"lantern":
			_fill_rect(img, 30, 4, 4, 8, metal)
			_fill_rect(img, 18, 12, 28, 28, edge)
			_fill_rect(img, 22, 16, 20, 20, Color(1.0, 0.72, 0.28))
			_fill_rect(img, 18, 38, 28, 4, metal)
			_fill_rect(img, 28, 42, 8, 12, grip)
		"bell":
			_fill_poly(img, PackedVector2Array([Vector2(32, 8), Vector2(50, 36), Vector2(14, 36)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(32, 12), Vector2(46, 34), Vector2(18, 34)]), metal)
			_fill_rect(img, 16, 34, 32, 4, gold)
			_fill_circle(img, 32, 44, 4, metal)
			_fill_rect(img, 30, 46, 4, 10, grip)
		"candle":
			_fill_rect(img, 28, 22, 8, 28, Color(0.92, 0.86, 0.7))
			_fill_poly(img, PackedVector2Array([Vector2(32, 4), Vector2(40, 22), Vector2(24, 22)]), Color(1.0, 0.46, 0.12))
			_fill_poly(img, PackedVector2Array([Vector2(32, 10), Vector2(36, 20), Vector2(28, 20)]), Color(1.0, 0.86, 0.4))
			_fill_rect(img, 26, 48, 12, 6, gold)
		"crook":
			_fill_rect(img, 28, 22, 4, 36, wood)
			_fill_poly(img, PackedVector2Array([
				Vector2(30, 22), Vector2(30, 8), Vector2(46, 8), Vector2(50, 16), Vector2(42, 16), Vector2(40, 12), Vector2(34, 12), Vector2(34, 22)
			]), gold)
		"wand_bone":
			_fill_rect(img, 30, 18, 4, 36, Color(0.9, 0.84, 0.7))
			_fill_circle(img, 32, 14, 7, Color(0.95, 0.9, 0.78))
			_fill_rect(img, 20, 26, 6, 3, Color(0.82, 0.76, 0.62))
			_fill_rect(img, 38, 34, 6, 3, Color(0.82, 0.76, 0.62))
			_fill_circle(img, 32, 56, 4, Color(0.7, 0.62, 0.48))
		"wand_cinder":
			_fill_rect(img, 30, 26, 4, 30, wood)
			_fill_poly(img, PackedVector2Array([Vector2(32, 4), Vector2(46, 24), Vector2(32, 18), Vector2(18, 26)]), Color(1.0, 0.4, 0.1))
			_fill_poly(img, PackedVector2Array([Vector2(32, 8), Vector2(40, 22), Vector2(24, 22)]), Color(1.0, 0.82, 0.32))
		"wand_frost":
			_fill_rect(img, 31, 18, 2, 36, Color(0.62, 0.78, 0.9))
			_fill_poly(img, PackedVector2Array([Vector2(32, 4), Vector2(46, 20), Vector2(32, 16), Vector2(18, 20)]), Color(0.82, 0.96, 1.0))
			_fill_rect(img, 18, 28, 28, 2, Color(0.7, 0.9, 1.0))
			_fill_rect(img, 20, 40, 24, 2, Color(0.7, 0.9, 1.0))
		"wand_hex":
			_fill_rect(img, 30, 22, 4, 34, Color(0.32, 0.18, 0.4))
			_fill_poly(img, _hex(32, 16, 12), Color(0.58, 0.24, 0.9))
			_fill_circle(img, 32, 16, 4, Color(0.92, 0.6, 1.0))
		"wand_star":
			_fill_rect(img, 30, 28, 4, 28, Color(0.5, 0.36, 0.16))
			_fill_poly(img, _star(32, 16, 14, 6), Color(1.0, 0.86, 0.4))
		_:
			_fill_poly(img, PackedVector2Array([Vector2(32, 4), Vector2(42, 40), Vector2(22, 40)]), edge)
			_fill_poly(img, PackedVector2Array([Vector2(32, 8), Vector2(38, 38), Vector2(26, 38)]), metal)
			_fill_rect(img, 31, 12, 2, 22, Color(0.55, 0.52, 0.46))
			_fill_rect(img, 18, 38, 28, 4, gold)
			_fill_rect(img, 28, 43, 8, 12, grip)
			_fill_circle(img, 32, 58, 4, metal)
	var tex := ImageTexture.create_from_image(img)
	_marks["w_" + key] = tex
	return tex


static func guide_plate(kind: String) -> Texture2D:
	var cache := "guide_" + kind
	if _marks.has(cache):
		return _marks[cache]
	var img := Image.create(168, 104, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.07, 0.055, 0.045, 1))
	var stone := Color(0.22, 0.18, 0.15)
	var ink := Color(0.9, 0.78, 0.48)
	var dim := Color(0.45, 0.38, 0.3)
	match kind:
		"hall":
			_fill_rect(img, 18, 16, 132, 72, stone)
			_fill_rect(img, 22, 20, 124, 64, Color(0.12, 0.1, 0.09))
			_fill_rect(img, 28, 26, 22, 14, Color(0.55, 0.22, 0.16))
			_fill_rect(img, 118, 24, 20, 16, Color(0.72, 0.58, 0.28))
			_fill_rect(img, 26, 64, 18, 14, Color(0.18, 0.55, 0.38))
			_fill_rect(img, 112, 58, 24, 16, Color(0.46, 0.32, 0.62))
			_fill_rect(img, 70, 74, 18, 10, ink)
			_fill_rect(img, 138, 42, 8, 18, Color(0.35, 0.48, 0.38))
			_fill_circle(img, 78, 48, 4, Color(0.95, 0.9, 0.7))
		"worlds":
			for i in 4:
				var h := 16 + i * 12
				_fill_rect(img, 24 + i * 34, 80 - h, 24, h, ink.darkened(0.15 * float(3 - i)))
				_fill_rect(img, 28 + i * 34, 84 - h, 16, 4, Color(0.95, 0.9, 0.7))
		"floor":
			_fill_rect(img, 18, 22, 40, 28, stone)
			_fill_rect(img, 64, 22, 40, 28, stone)
			_fill_rect(img, 64, 56, 40, 28, stone)
			_fill_rect(img, 110, 56, 40, 28, stone)
			_fill_rect(img, 54, 32, 14, 6, dim)
			_fill_rect(img, 80, 46, 6, 14, dim)
			_fill_rect(img, 100, 66, 14, 6, dim)
			_fill_circle(img, 32, 34, 4, Color(0.95, 0.55, 0.2))
			_fill_rect(img, 124, 64, 10, 10, ink)
			_fill_circle(img, 78, 32, 3, Color(0.45, 0.7, 1.0))
		"fight":
			_fill_circle(img, 48, 58, 10, Color(0.75, 0.68, 0.55))
			_fill_rect(img, 42, 66, 12, 16, Color(0.3, 0.28, 0.32))
			_fill_poly(img, PackedVector2Array([Vector2(58, 52), Vector2(120, 28), Vector2(112, 40), Vector2(58, 60)]), ink)
			_fill_poly(img, PackedVector2Array([Vector2(70, 70), Vector2(130, 46), Vector2(118, 78)]), Color(1, 1, 1, 0.16))
			_fill_circle(img, 132, 36, 8, Color(0.7, 0.22, 0.18))
		"gear":
			var cols: Array[Color] = [
				Color(0.78, 0.74, 0.66), Color(0.45, 0.8, 0.45), Color(0.4, 0.62, 1.0),
				Color(0.75, 0.42, 1.0), Color(1.0, 0.7, 0.22), Color(1.0, 0.36, 0.46)
			]
			for i in cols.size():
				_fill_poly(img, PackedVector2Array([
					Vector2(22 + i * 24, 28), Vector2(38 + i * 24, 52), Vector2(22 + i * 24, 76), Vector2(6 + i * 24, 52)
				]), cols[i])
		"together":
			_fill_circle(img, 46, 58, 11, Color(0.9, 0.82, 0.62))
			_fill_circle(img, 84, 44, 11, Color(0.45, 0.7, 1.0))
			_fill_circle(img, 120, 60, 11, Color(0.45, 0.85, 0.55))
			_fill_rect(img, 54, 54, 20, 3, ink)
			_fill_rect(img, 92, 50, 18, 3, ink)
		"heart":
			_fill_circle(img, 70, 52, 22, Color(0.55, 0.08, 0.1))
			_fill_circle(img, 98, 52, 22, Color(0.55, 0.08, 0.1))
			_fill_poly(img, PackedVector2Array([Vector2(50, 60), Vector2(84, 92), Vector2(118, 60)]), Color(0.7, 0.1, 0.12))
			_fill_rect(img, 82, 40, 4, 28, Color(1.0, 0.55, 0.3))
		_:
			_fill_rect(img, 20, 20, 128, 64, stone)
	_fill_rect(img, 0, 0, 168, 2, ink)
	_fill_rect(img, 0, 102, 168, 2, ink)
	var tex := ImageTexture.create_from_image(img)
	_marks[cache] = tex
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
		"spirit_hit":
			_fill_poly(img, PackedVector2Array([Vector2(24, 6), Vector2(40, 24), Vector2(24, 42), Vector2(8, 24)]), edge)
			_fill_rect(img, 22, 14, 4, 20, tint)
			_fill_rect(img, 16, 22, 16, 4, lit)
		"crit_power":
			_fill_poly(img, _star(24, 24, 18, 8), edge)
			_fill_poly(img, _star(24, 24, 10, 4), tint)
		"reach":
			_fill_rect(img, 8, 22, 32, 4, edge)
			_fill_poly(img, PackedVector2Array([Vector2(36, 16), Vector2(46, 24), Vector2(36, 32)]), tint)
			_fill_rect(img, 10, 22, 20, 4, lit)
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
