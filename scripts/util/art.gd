extends RefCounted
class_name Art

static var _shapes: Dictionary = {}
static var _light_tex: Texture2D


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
		_fill_rect(img, 8, 16, 32, 28, Color(0.1, 0.11, 0.15))
		_fill_rect(img, 10, 18, 28, 24, Color(0.2, 0.22, 0.3))
		_fill_rect(img, 16, 4, 16, 14, Color(0.78, 0.7, 0.56))
		_fill_rect(img, 19, 9, 3, 3, Color(0.08, 0.08, 0.1))
		_fill_rect(img, 26, 9, 3, 3, Color(0.08, 0.08, 0.1))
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
		_fill_poly(img, _hex(24, 26, 22), edge)
		_fill_poly(img, _hex(24, 26, 17), color)
		_fill_rect(img, 16, 22, 4, 4, Color(0.05, 0.04, 0.05))
		_fill_rect(img, 28, 22, 4, 4, Color(0.05, 0.04, 0.05))
		_fill_rect(img, 18, 30, 12, 3, lit)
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


static func configure_light(light: PointLight2D, color: Color, energy: float, scale: float) -> void:
	light.texture = light_texture()
	light.texture_scale = scale
	light.color = color
	light.energy = energy
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_color = Color(0, 0, 0, 1)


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
