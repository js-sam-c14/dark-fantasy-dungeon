extends Node2D
class_name Oathkeeper

var hud: GameHUD
var face_up := false


func setup(h: GameHUD, upward: bool = false) -> void:
	hud = h
	face_up = upward


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	y_sort_enabled = false
	if face_up:
		_build_up()
	else:
		_build_down()
	_flatten_draw(self)


func _build_down() -> void:
	var stone := Polygon2D.new()
	stone.polygon = PackedVector2Array([
		Vector2(-36, -34), Vector2(36, -34), Vector2(32, -6), Vector2(-32, -6)
	])
	stone.color = Color(0.22, 0.2, 0.24)
	add_child(stone)
	var lip := Polygon2D.new()
	lip.polygon = PackedVector2Array([
		Vector2(-40, -10), Vector2(40, -10), Vector2(36, 6), Vector2(-36, 6)
	])
	lip.color = Color(0.14, 0.12, 0.14)
	add_child(lip)
	var book := Polygon2D.new()
	book.polygon = PackedVector2Array([
		Vector2(-16, -30), Vector2(16, -30), Vector2(14, -16), Vector2(-14, -16)
	])
	book.color = Color(0.28, 0.1, 0.1)
	add_child(book)
	var page := Polygon2D.new()
	page.polygon = PackedVector2Array([
		Vector2(-12, -28), Vector2(12, -28), Vector2(10, -18), Vector2(-10, -18)
	])
	page.color = Color(0.48, 0.4, 0.26)
	add_child(page)
	var ink := Polygon2D.new()
	ink.polygon = PackedVector2Array([
		Vector2(-6, -26), Vector2(4, -24), Vector2(2, -22), Vector2(-6, -23)
	])
	ink.color = Color(0.2, 0.08, 0.08)
	add_child(ink)
	var figure := Node2D.new()
	figure.position = Vector2(0, -48)
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.58, 0.58)
	body.modulate = Color(0.28, 0.26, 0.32)
	figure.add_child(body)
	var hood := Polygon2D.new()
	hood.polygon = _circle(8.0)
	hood.color = Color(0.12, 0.1, 0.14)
	hood.position = Vector2(0, -8)
	figure.add_child(hood)
	var sign := Label.new()
	sign.text = "OATH"
	sign.position = Vector2(-18, -78)
	sign.add_theme_font_size_override("font_size", 12)
	sign.add_theme_color_override("font_color", Color(0.86, 0.7, 0.46))
	sign.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sign.add_theme_constant_override("outline_size", 3)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sign)
	var lamp := PointLight2D.new()
	Art.configure_light(lamp, Color(0.72, 0.55, 0.9), 0.4, 0.7)
	lamp.position = Vector2(0, -28)
	lamp.set_meta("base_energy", 0.4)
	lamp.set_meta("phase", 1.7)
	lamp.add_to_group("torches")
	add_child(lamp)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(72, 28)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -10)
	blocker.add_child(col)
	add_child(blocker)
	_pin_feet(Vector2(0, 6))


func _build_up() -> void:
	var lip := Polygon2D.new()
	lip.polygon = PackedVector2Array([
		Vector2(-40, -4), Vector2(40, -4), Vector2(36, 10), Vector2(-36, 10)
	])
	lip.color = Color(0.14, 0.12, 0.14)
	add_child(lip)
	var stone := Polygon2D.new()
	stone.polygon = PackedVector2Array([
		Vector2(-34, 6), Vector2(34, 6), Vector2(30, 38), Vector2(-30, 38)
	])
	stone.color = Color(0.22, 0.2, 0.24)
	add_child(stone)
	var book := Polygon2D.new()
	book.polygon = PackedVector2Array([
		Vector2(-14, 10), Vector2(14, 10), Vector2(12, 24), Vector2(-12, 24)
	])
	book.color = Color(0.28, 0.1, 0.1)
	add_child(book)
	var page := Polygon2D.new()
	page.polygon = PackedVector2Array([
		Vector2(-10, 12), Vector2(10, 12), Vector2(8, 22), Vector2(-8, 22)
	])
	page.color = Color(0.48, 0.4, 0.26)
	add_child(page)
	var figure := Node2D.new()
	figure.position = Vector2(0, 54)
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.58, 0.58)
	body.modulate = Color(0.28, 0.26, 0.32)
	figure.add_child(body)
	var hood := Polygon2D.new()
	hood.polygon = _circle(8.0)
	hood.color = Color(0.12, 0.1, 0.14)
	hood.position = Vector2(0, -8)
	figure.add_child(hood)
	var sign := Label.new()
	sign.text = "OATH"
	sign.position = Vector2(-18, 22)
	sign.add_theme_font_size_override("font_size", 12)
	sign.add_theme_color_override("font_color", Color(0.86, 0.7, 0.46))
	sign.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sign.add_theme_constant_override("outline_size", 3)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sign)
	var lamp := PointLight2D.new()
	Art.configure_light(lamp, Color(0.72, 0.55, 0.9), 0.4, 0.7)
	lamp.position = Vector2(0, 16)
	lamp.set_meta("base_energy", 0.4)
	lamp.set_meta("phase", 1.7)
	lamp.add_to_group("torches")
	add_child(lamp)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(72, 64)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 30)
	blocker.add_child(col)
	add_child(blocker)


func _pin_feet(foot: Vector2) -> void:
	var kids: Array[Node] = []
	for c in get_children():
		kids.append(c)
	for c in kids:
		if c is Node2D:
			(c as Node2D).position -= foot
		elif c is Control:
			(c as Control).position -= foot
		_flatten_draw(c)
	position += foot


func _flatten_draw(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).z_index = 0
		(n as CanvasItem).z_as_relative = true
	for c in n.get_children():
		_flatten_draw(c)


func _circle(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = TAU * float(i) / 10.0
		pts.append(Vector2.from_angle(ang) * radius)
	return pts


func can_interact() -> bool:
	return true


func prompt_text() -> String:
	return "Swear an oath"


func interact(_player) -> void:
	if hud:
		hud.open_oath()
