extends Node2D
class_name GearStall

var hud: GameHUD
var figure: Node2D


func setup(h: GameHUD) -> void:
	hud = h


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	figure = Node2D.new()
	figure.position = Vector2(0, -36)
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("square", Color(0.42, 0.38, 0.34))
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.7, 0.9)
	figure.add_child(body)
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(-16, 4), Vector2(16, 4), Vector2(14, 16), Vector2(-14, 16)
	])
	cloth.color = Color(0.36, 0.24, 0.14)
	figure.add_child(cloth)
	var rack := Polygon2D.new()
	rack.polygon = PackedVector2Array([
		Vector2(-22, -8), Vector2(22, -8), Vector2(22, -4), Vector2(-22, -4)
	])
	rack.color = Color(0.55, 0.48, 0.36)
	rack.position = Vector2(0, -18)
	figure.add_child(rack)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 46)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -36)
	blocker.add_child(col)
	add_child(blocker)


func _process(_delta: float) -> void:
	if figure == null:
		return
	figure.position.y = -36.0 + sin(float(Time.get_ticks_msec()) / 420.0) * 1.6


func can_interact() -> bool:
	return true


func prompt_text() -> String:
	return "Wares"


func interact(_player) -> void:
	if hud:
		hud.open_wares()
