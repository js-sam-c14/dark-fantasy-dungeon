extends RefCounted
class_name Vfx

static func number(host: Node, pos: Vector2, amount: float, color: Color) -> void:
	if host == null:
		return
	var label := Label.new()
	label.text = str(int(round(amount)))
	label.z_index = 80
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	host.add_child(label)
	label.global_position = pos
	var tw := label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "global_position", pos + Vector2(randf_range(-6, 6), -28), 0.5)
	tw.tween_property(label, "modulate:a", 0.0, 0.5)
	tw.finished.connect(label.queue_free)


static func burst(host: Node, pos: Vector2, color: Color) -> void:
	if host == null:
		return
	var particles := CPUParticles2D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = 10
	particles.lifetime = 0.32
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 180)
	particles.initial_velocity_min = 20.0
	particles.initial_velocity_max = 80.0
	particles.scale_amount_min = 1.4
	particles.scale_amount_max = 2.6
	particles.color = color
	particles.z_index = 70
	host.add_child(particles)
	particles.global_position = pos
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


static func slash(host: Node, origin: Vector2, dir: Vector2, reach: float, heavy: bool, tint: Color = Color(0.9, 0.94, 1.0)) -> void:
	if host == null:
		return
	var spread := 0.95 if heavy else 0.7
	var glow := _arc(origin, dir, reach, spread, 10)
	var glow_col := Color(tint.r, tint.g, tint.b, 0.26)
	_line(host, glow, 7.0 if heavy else 4.2, glow_col, 0.16)
	var core := _arc(origin, dir, reach * 0.92, spread * 0.7, 9)
	var core_col := Color(minf(tint.r + 0.25, 1.6), minf(tint.g + 0.18, 1.4), minf(tint.b + 0.12, 1.3), 0.95)
	_line(host, core, 2.0 if heavy else 1.45, core_col, 0.12)


static func _arc(origin: Vector2, dir: Vector2, reach: float, spread: float, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var ang := dir.angle()
	var last := maxi(steps - 1, 1)
	for i in steps:
		var t: float = float(i) / float(last)
		var a: float = ang + lerpf(-spread * 0.5, spread * 0.5, t)
		var r: float = reach * lerpf(0.58, 1.0, sin(t * PI))
		pts.append(origin + Vector2.from_angle(a) * r)
	return pts


static func _line(host: Node, pts: PackedVector2Array, width: float, color: Color, time: float) -> void:
	var line := Line2D.new()
	line.z_index = 60
	line.top_level = true
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.points = pts
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.15))
	curve.add_point(Vector2(0.5, 1.0))
	curve.add_point(Vector2(1.0, 0.12))
	line.width_curve = curve
	host.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, time)
	tw.finished.connect(line.queue_free)
