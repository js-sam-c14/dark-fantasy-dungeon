extends RefCounted
class_name Vfx

static func number(host: Node, pos: Vector2, amount: float, color: Color) -> void:
	if host == null:
		return
	var label := Label.new()
	label.text = str(int(round(amount)))
	label.z_index = 80
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 5)
	host.add_child(label)
	label.global_position = pos
	var tw := label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "global_position", pos + Vector2(randf_range(-6, 6), -34), 0.55)
	tw.tween_property(label, "modulate:a", 0.0, 0.55)
	tw.finished.connect(label.queue_free)


static func burst(host: Node, pos: Vector2, color: Color) -> void:
	if host == null:
		return
	var particles := CPUParticles2D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = 14
	particles.lifetime = 0.38
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 240)
	particles.initial_velocity_min = 28.0
	particles.initial_velocity_max = 110.0
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.5
	particles.color = color
	particles.z_index = 70
	host.add_child(particles)
	particles.global_position = pos
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


static func slash(host: Node, origin: Vector2, dir: Vector2, reach: float, heavy: bool) -> void:
	if host == null:
		return
	var line := Line2D.new()
	line.z_index = 60
	line.top_level = true
	line.width = 16.0 if heavy else 9.0
	line.default_color = Color(1.0, 0.82, 0.55, 0.95) if heavy else Color(0.95, 0.95, 1.0, 0.9)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var side := Vector2(-dir.y, dir.x)
	var a := origin + dir * (reach * 0.22) + side * reach * 0.62
	var b := origin + dir * reach
	var c := origin + dir * (reach * 0.22) - side * reach * 0.62
	line.points = PackedVector2Array([a, b, c])
	host.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.12)
	tw.finished.connect(line.queue_free)
