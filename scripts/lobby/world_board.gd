extends Node2D
class_name WorldBoard

var hud: GameHUD


func setup(h: GameHUD) -> void:
	hud = h


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(-34, -46), Vector2(34, -46), Vector2(30, -8), Vector2(-30, -8)
	])
	board.color = Color(0.28, 0.2, 0.12)
	add_child(board)
	var page := Polygon2D.new()
	page.polygon = PackedVector2Array([
		Vector2(-26, -40), Vector2(26, -40), Vector2(24, -14), Vector2(-24, -14)
	])
	page.color = Color(0.72, 0.6, 0.4)
	add_child(page)
	var road := Polygon2D.new()
	road.polygon = PackedVector2Array([
		Vector2(-16, -34), Vector2(-4, -28), Vector2(6, -32), Vector2(16, -22), Vector2(8, -18), Vector2(-6, -20), Vector2(-14, -26)
	])
	road.color = Color(0.45, 0.28, 0.16)
	add_child(road)
	for i in 4:
		var dot := Polygon2D.new()
		dot.polygon = PackedVector2Array([
			Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)
		])
		dot.position = Vector2(-12.0 + float(i) * 8.0, -30.0 + float(i % 2) * 6.0)
		dot.color = Color(0.55, 0.16, 0.14) if i == 0 else Color(0.25, 0.18, 0.14)
		add_child(dot)
	var leg := Polygon2D.new()
	leg.polygon = PackedVector2Array([
		Vector2(-4, -8), Vector2(4, -8), Vector2(6, 10), Vector2(-6, 10)
	])
	leg.color = Color(0.18, 0.12, 0.08)
	add_child(leg)
	var sign := Label.new()
	sign.text = "WORLDS"
	sign.position = Vector2(-32, -62)
	sign.add_theme_font_size_override("font_size", 11)
	sign.add_theme_color_override("font_color", Color(0.93, 0.84, 0.62))
	sign.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sign.add_theme_constant_override("outline_size", 3)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sign)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(68, 40)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -24)
	body.add_child(col)


func can_interact() -> bool:
	return hud != null


func prompt_text() -> String:
	return "Worlds"


func interact(_player) -> void:
	if hud and hud.has_method("open_worlds"):
		hud.open_worlds(false)
