extends Node2D
class_name WorldFx

var world_id := "crypt"
var specks: Array[Polygon2D] = []
var gust := 2.4


func setup(id: String) -> void:
	world_id = id
	for node in specks:
		if is_instance_valid(node):
			node.queue_free()
	specks.clear()
	for child in get_children():
		child.queue_free()
	var haze := Color(0, 0, 0, 0)
	var count := 22
	if world_id == "tombs":
		haze = Color(0.78, 0.58, 0.28, 0.07)
		count = 46
	elif world_id == "basements":
		haze = Color(0.35, 0.7, 0.5, 0.045)
		count = 20
	elif world_id == "choir":
		haze = Color(0.55, 0.4, 0.85, 0.05)
		count = 24
	if haze.a > 0.0:
		var veil := Polygon2D.new()
		veil.polygon = PackedVector2Array([
			Vector2(-520, -340), Vector2(520, -340), Vector2(520, 340), Vector2(-520, 340)
		])
		veil.color = haze
		veil.z_index = 0
		add_child(veil)
	for _i in count:
		var bit := Polygon2D.new()
		bit.polygon = _shape()
		bit.color = _ink()
		bit.position = Vector2(randf_range(-440, 440), randf_range(-280, 280))
		bit.rotation = randf_range(-0.4, 0.4) if world_id == "tombs" else randf() * TAU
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
	if world_id == "choir":
		return PackedVector2Array([
			Vector2(0, -5), Vector2(2.2, 0), Vector2(0, 5), Vector2(-2.2, 0)
		])
	return PackedVector2Array([
		Vector2(-2.2, -2), Vector2(2.4, -1.2), Vector2(1.2, 2.2), Vector2(-1.6, 1.8)
	])


func _ink() -> Color:
	if world_id == "tombs":
		return Color(0.9, 0.72, 0.38, randf_range(0.22, 0.5))
	if world_id == "basements":
		return Color(0.62, 0.9, 0.7, randf_range(0.16, 0.36))
	if world_id == "choir":
		return Color(0.78, 0.62, 1.0, randf_range(0.2, 0.46))
	return Color(0.62, 0.56, 0.5, randf_range(0.12, 0.28))


func _process(delta: float) -> void:
	var host := get_tree().get_first_node_in_group("player") as Node2D
	if host == null:
		return
	global_position = host.global_position
	var wind := Vector2(8, 26)
	if world_id == "tombs":
		wind = Vector2(168, 18)
	elif world_id == "basements":
		wind = Vector2(16, -42)
	elif world_id == "choir":
		wind = Vector2(6, -24)
	for bit in specks:
		if not is_instance_valid(bit):
			continue
		bit.position += wind * delta
		if world_id == "choir":
			bit.rotation += delta * 0.35
		elif world_id == "tombs":
			bit.rotation = 0.12
		var p := bit.position
		if p.x > 470.0:
			p.x = -470.0
		elif p.x < -470.0:
			p.x = 470.0
		if p.y > 310.0:
			p.y = -310.0
		elif p.y < -310.0:
			p.y = 310.0
		bit.position = p
	gust -= delta
	if gust > 0.0:
		return
	gust = randf_range(4.0, 8.0)
	if world_id == "tombs":
		Sfx.world("gust", host.global_position, -6.0, randf_range(0.72, 0.92))
	elif world_id == "basements":
		Sfx.world("hiss", host.global_position, -10.0, randf_range(0.7, 0.88))
	elif world_id == "choir":
		Sfx.world("ghost", host.global_position, -14.0, randf_range(1.05, 1.25))
