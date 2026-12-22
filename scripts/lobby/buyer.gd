extends Node2D
class_name GearBuyer

var hud: GameHUD
var figure: Node2D


func setup(h: GameHUD) -> void:
	hud = h


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	_stall()
	figure = Node2D.new()
	figure.position = Vector2(0, -34)
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.58, 0.58)
	body.modulate = Color(0.34, 0.4, 0.36)
	figure.add_child(body)
	var cowl := Polygon2D.new()
	cowl.polygon = PackedVector2Array([
		Vector2(-8, -6), Vector2(8, -6), Vector2(6, 4), Vector2(-6, 4)
	])
	cowl.color = Color(0.16, 0.22, 0.2)
	figure.add_child(cowl)
	var scale_bar := Polygon2D.new()
	scale_bar.polygon = PackedVector2Array([
		Vector2(-14, -16), Vector2(14, -16), Vector2(14, -13), Vector2(-14, -13)
	])
	scale_bar.color = Color(0.72, 0.66, 0.42)
	figure.add_child(scale_bar)
	var pan_l := Polygon2D.new()
	pan_l.polygon = _circle(4.0)
	pan_l.color = Color(0.78, 0.7, 0.4)
	pan_l.position = Vector2(-12, -8)
	figure.add_child(pan_l)
	var pan_r := Polygon2D.new()
	pan_r.polygon = _circle(4.0)
	pan_r.color = Color(0.62, 0.7, 0.62)
	pan_r.position = Vector2(12, -8)
	figure.add_child(pan_r)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(78, 34)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -8)
	blocker.add_child(col)
	add_child(blocker)


func _stall() -> void:
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(-36, -52), Vector2(36, -52), Vector2(36, -28), Vector2(-36, -28)
	])
	cloth.color = Color(0.12, 0.22, 0.18)
	add_child(cloth)
	var stripe := Polygon2D.new()
	stripe.polygon = PackedVector2Array([
		Vector2(-36, -44), Vector2(36, -44), Vector2(36, -40), Vector2(-36, -40)
	])
	stripe.color = Color(0.72, 0.58, 0.28)
	add_child(stripe)
	var counter := Polygon2D.new()
	counter.polygon = PackedVector2Array([
		Vector2(-32, -26), Vector2(32, -26), Vector2(30, -4), Vector2(-30, -4)
	])
	counter.color = Color(0.22, 0.16, 0.12)
	add_child(counter)
	var sign := Label.new()
	sign.text = "SELL"
	sign.position = Vector2(-16, -68)
	sign.add_theme_font_size_override("font_size", 11)
	sign.add_theme_color_override("font_color", Color(0.9, 0.84, 0.62))
	sign.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.06))
	sign.add_theme_constant_override("outline_size", 3)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sign)
	var lamp := PointLight2D.new()
	Art.configure_light(lamp, Color(0.72, 0.86, 0.62), 0.42, 0.7)
	lamp.position = Vector2(0, -18)
	lamp.set_meta("base_energy", 0.42)
	lamp.set_meta("phase", 1.4)
	lamp.add_to_group("torches")
	add_child(lamp)


func _process(_delta: float) -> void:
	if figure == null:
		return
	figure.position.y = -34.0 + sin(float(Time.get_ticks_msec()) / 460.0) * 1.5


func can_interact() -> bool:
	return true


func prompt_text() -> String:
	return "Sell"


func interact(_player) -> void:
	if hud:
		hud.open_sell()


func _circle(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = TAU * float(i) / 10.0
		pts.append(Vector2.from_angle(ang) * radius)
	return pts
