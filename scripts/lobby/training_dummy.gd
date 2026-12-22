extends CharacterBody2D
class_name TrainingDummy

var alive := true
var is_boss := false
var flash := 0.0


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	z_index = 0
	z_as_relative = true
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -12)
	add_child(col)
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-8, -2), Vector2(8, -2), Vector2(5, 2), Vector2(-5, 2)
	])
	shadow.color = Color(0, 0, 0, 0.35)
	add_child(shadow)
	var post := Polygon2D.new()
	post.polygon = PackedVector2Array([
		Vector2(-4, -38), Vector2(4, -38), Vector2(4, 0), Vector2(-4, 0)
	])
	post.color = Color(0.26, 0.16, 0.1)
	add_child(post)
	var arm := Polygon2D.new()
	arm.polygon = PackedVector2Array([
		Vector2(-16, -30), Vector2(16, -30), Vector2(16, -26), Vector2(-16, -26)
	])
	arm.color = Color(0.32, 0.2, 0.12)
	add_child(arm)
	var shield := Polygon2D.new()
	shield.polygon = _circle(10.0)
	shield.color = Color(0.28, 0.1, 0.09)
	shield.position = Vector2(0, -28)
	add_child(shield)
	var boss := Polygon2D.new()
	boss.polygon = _circle(3.0)
	boss.color = Color(0.46, 0.36, 0.16)
	boss.position = Vector2(0, -28)
	add_child(boss)


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	modulate = Color(1.45, 0.72, 0.58) if flash > 0.0 else Color.WHITE


func take_damage(amount: float, _hit_dir: Vector2 = Vector2.ZERO, _knock: float = 0.0, crit: bool = false) -> void:
	if not alive:
		return
	flash = 0.12
	var col := Color(1.0, 0.82, 0.25) if crit else Color(1.0, 0.92, 0.86)
	Vfx.number(get_tree().current_scene, global_position + Vector2(0, -40), amount, col)
	Vfx.burst(get_tree().current_scene, global_position + Vector2(0, -24), Color(0.7, 0.08, 0.08, 0.9))
	Sfx.world("hit", global_position, 0.0, randf_range(0.9, 1.12))


func silence() -> void:
	alive = false
	set_process(false)


func _circle(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = TAU * float(i) / 10.0
		pts.append(Vector2.from_angle(ang) * radius)
	return pts
