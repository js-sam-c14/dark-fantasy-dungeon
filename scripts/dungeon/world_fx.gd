extends Node2D
class_name WorldFx

var world_id := "crypt"
var specks: Array[Polygon2D] = []
var gust := 2.4
var field := Rect2(0, 0, 1120, 760)
var wind := Vector2(8, 26)


func setup(id: String, area: Rect2) -> void:
	world_id = id
	field = area
	position = area.position
	for node in specks:
		if is_instance_valid(node):
			node.queue_free()
	specks.clear()
	for child in get_children():
		child.queue_free()
	var haze := Color(0, 0, 0, 0)
	var count := 28
	wind = Vector2(10, 22)
	if world_id == "tombs":
		haze = Color(0.78, 0.58, 0.28, 0.05)
		count = 70
		wind = Vector2(150, 16)
	elif world_id == "basements":
		haze = Color(0.35, 0.7, 0.5, 0.035)
		count = 34
		wind = Vector2(12, -36)
	elif world_id == "pit":
		haze = Color(0.16, 0.22, 0.3, 0.045)
		count = 42
		wind = Vector2(6, 78)
	elif world_id == "heart":
		haze = Color(0.28, 0.04, 0.04, 0.06)
		count = 40
		wind = Vector2(10, 22)
	if haze.a > 0.0:
		var veil := Polygon2D.new()
		veil.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(area.size.x, 0), Vector2(area.size.x, area.size.y), Vector2(0, area.size.y)
		])
		veil.color = haze
		veil.z_index = 0
		add_child(veil)
	for _i in count:
		var bit := Polygon2D.new()
		bit.polygon = _shape()
		bit.color = _ink()
		bit.position = Vector2(randf_range(0.0, area.size.x), randf_range(0.0, area.size.y))
		bit.rotation = randf() * TAU
		bit.z_index = 1
		add_child(bit)
		specks.append(bit)
	gust = randf_range(2.0, 4.5)


func _shape() -> PackedVector2Array:
	if world_id == "tombs":
		return PackedVector2Array([
			Vector2(-14, -0.7), Vector2(16, -0.3), Vector2(14, 0.7), Vector2(-12, 0.5)
		])
	if world_id == "basements":
		return PackedVector2Array([
			Vector2(-1.4, -5), Vector2(1.4, -5), Vector2(1.1, 6), Vector2(-1.1, 6)
		])
	if world_id == "pit":
		return PackedVector2Array([
			Vector2(-1.1, -3.2), Vector2(1.1, -3.2), Vector2(0.7, 3.4), Vector2(-0.7, 3.4)
		])
	if world_id == "heart":
		return PackedVector2Array([
			Vector2(-1.6, -2.2), Vector2(1.8, -1.4), Vector2(1.0, 2.4), Vector2(-1.2, 1.6)
		])
	return PackedVector2Array([
		Vector2(-2.2, -2), Vector2(2.4, -1.2), Vector2(1.2, 2.2), Vector2(-1.6, 1.8)
	])


func _ink() -> Color:
	if world_id == "tombs":
		return Color(0.9, 0.72, 0.38, randf_range(0.22, 0.5))
	if world_id == "basements":
		return Color(0.62, 0.9, 0.7, randf_range(0.16, 0.36))
	if world_id == "pit":
		return Color(0.55, 0.68, 0.82, randf_range(0.18, 0.42))
	if world_id == "heart":
		return Color(0.85, 0.22, 0.14, randf_range(0.2, 0.48))
	return Color(0.62, 0.56, 0.5, randf_range(0.12, 0.28))


func _process(delta: float) -> void:
	var wide := field.size.x
	var tall := field.size.y
	if wide < 8.0 or tall < 8.0:
		return
	for bit in specks:
		if not is_instance_valid(bit):
			continue
		bit.position += wind * delta
		if world_id == "tombs":
			bit.rotation = 0.12
		elif world_id == "pit":
			bit.rotation = 0.0
		var p := bit.position
		while p.x > wide:
			p.x -= wide
		while p.x < 0.0:
			p.x += wide
		while p.y > tall:
			p.y -= tall
		while p.y < 0.0:
			p.y += tall
		bit.position = p
	gust -= delta
	if gust > 0.0:
		return
	gust = randf_range(4.0, 8.0)
	var at := field.get_center()
	if world_id == "tombs":
		Sfx.world("gust", at, -6.0, randf_range(0.72, 0.92))
	elif world_id == "basements":
		Sfx.world("hiss", at, -10.0, randf_range(0.7, 0.88))
	elif world_id == "pit":
		Sfx.world("drip_a", at, -8.0, randf_range(0.8, 1.05))
	elif world_id == "heart":
		Sfx.world("heartbeat", at, -10.0, randf_range(0.64, 0.78))
