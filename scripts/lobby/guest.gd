extends CharacterBody2D
class_name HearthGuest

var tint := Color(0.9, 0.86, 0.78)
var goal := Vector2.ZERO
var home := Vector2.ZERO
var wait := 0.4


func setup(color: Color, wander_center: Vector2) -> void:
	tint = color
	home = wander_center
	goal = wander_center


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 1 | 2
	var shape := CircleShape2D.new()
	shape.radius = 8.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-6, 6), Vector2(6, 6), Vector2(4, 9), Vector2(-4, 9)
	])
	shadow.color = Color(0, 0, 0, 0.28)
	shadow.z_index = -1
	add_child(shadow)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.56, 0.56)
	body.modulate = tint
	add_child(body)
	var scarf := Polygon2D.new()
	scarf.polygon = PackedVector2Array([
		Vector2(-5, 2), Vector2(5, 2), Vector2(4, 7), Vector2(-4, 7)
	])
	scarf.color = tint.darkened(0.35)
	scarf.z_index = 0
	add_child(scarf)


func _physics_process(delta: float) -> void:
	wait -= delta
	if wait <= 0.0 or global_position.distance_to(goal) < 10.0:
		wait = randf_range(0.8, 2.4)
		goal = home + Vector2(randf_range(-64.0, 64.0), randf_range(-36.0, 42.0))
	var dir := goal - global_position
	if dir.length() > 8.0:
		velocity = dir.normalized() * 26.0
	else:
		velocity = Vector2.ZERO
	move_and_slide()
