extends Node2D
class_name Room

var room_type := "combat"
var size := Vector2(560, 380)
var doors: Dictionary = {}
var tint := Color.WHITE
var cell := Vector2i.ZERO
var wall_t := 26.0
var wall_body: StaticBody2D


func build() -> void:
	_paint_floor()
	_make_walls()
	_decor()
	_torches()


func center() -> Vector2:
	return global_position + size * 0.5


func random_point(margin: float) -> Vector2:
	var m := minf(margin, minf(size.x, size.y) * 0.28)
	return global_position + Vector2(
		randf_range(m, size.x - m),
		randf_range(m, size.y - m)
	)


func door_inside(dir: String) -> Vector2:
	var anchor := _door_anchor(dir)
	match dir:
		"n":
			anchor.y += 46.0
		"s":
			anchor.y -= 46.0
		"w":
			anchor.x += 46.0
		_:
			anchor.x -= 46.0
	return global_position + anchor


func _paint_floor() -> void:
	var base := Color(0.07, 0.065, 0.08)
	var alt := Color(0.1, 0.092, 0.11)
	match room_type:
		"start":
			base = Color(0.09, 0.08, 0.07)
			alt = Color(0.12, 0.1, 0.08)
		"boss":
			base = Color(0.09, 0.05, 0.05)
			alt = Color(0.12, 0.06, 0.06)
		"treasure":
			base = Color(0.09, 0.08, 0.05)
			alt = Color(0.12, 0.1, 0.06)
		"exit":
			base = Color(0.07, 0.075, 0.09)
			alt = Color(0.09, 0.1, 0.12)
		"elite":
			base = Color(0.09, 0.06, 0.06)
			alt = Color(0.12, 0.07, 0.07)
	_rect(Rect2(Vector2.ZERO, size), base, 0)
	var step := 48.0
	var y := 0.0
	var row := 0
	while y < size.y - 1.0:
		var x := 0.0
		var col := 0
		while x < size.x - 1.0:
			if (row + col) % 2 == 0:
				_rect(Rect2(x + 2, y + 2, step - 4, step - 4), alt, 0)
			x += step
			col += 1
		y += step
		row += 1


func _make_walls() -> void:
	wall_body = StaticBody2D.new()
	wall_body.collision_layer = 1
	wall_body.collision_mask = 0
	wall_body.add_to_group("walls")
	add_child(wall_body)
	_side_h(0.0, "n")
	_side_h(size.y - wall_t, "s")
	_side_v(0.0, "w")
	_side_v(size.x - wall_t, "e")


func _side_h(y: float, dir: String) -> void:
	if doors.has(dir):
		var gap := float(doors[dir])
		var g0 := (size.x - gap) * 0.5
		var g1 := g0 + gap
		_wall(Rect2(0, y, g0, wall_t))
		_wall(Rect2(g1, y, size.x - g1, wall_t))
	else:
		_wall(Rect2(0, y, size.x, wall_t))


func _side_v(x: float, dir: String) -> void:
	if doors.has(dir):
		var gap := float(doors[dir])
		var g0 := (size.y - gap) * 0.5
		var g1 := g0 + gap
		_wall(Rect2(x, 0, wall_t, g0))
		_wall(Rect2(x, g1, wall_t, size.y - g1))
	else:
		_wall(Rect2(x, 0, wall_t, size.y))


func _wall(rect: Rect2) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = rect.position + rect.size * 0.5
	wall_body.add_child(col)
	_rect(rect, Color(0.24, 0.22, 0.26), 2)
	_bricks(rect)
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	poly.cull_mode = OccluderPolygon2D.CULL_DISABLED
	poly.polygon = PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.position + rect.size,
		rect.position + Vector2(0, rect.size.y),
	])
	occ.occluder = poly
	add_child(occ)


func _bricks(rect: Rect2) -> void:
	var brick := Color(0.4, 0.36, 0.38)
	var alt := Color(0.33, 0.3, 0.34)
	var span := 18.0
	var thick := 8.0
	if rect.size.x > rect.size.y:
		var y0 := rect.position.y
		if rect.position.y < size.y * 0.5:
			y0 = rect.position.y + rect.size.y - thick
		var x := rect.position.x + 3.0
		var i := 0
		var limit := rect.position.x + rect.size.x - 3.0
		while x < limit:
			var w := minf(span - 3.0, limit - x)
			if w > 3.0:
				_rect(Rect2(x, y0 + 1.0, w, thick - 2.0), brick if i % 2 == 0 else alt, 4)
			x += span
			i += 1
	else:
		var x0 := rect.position.x
		if rect.position.x < size.x * 0.5:
			x0 = rect.position.x + rect.size.x - thick
		var y := rect.position.y + 3.0
		var i := 0
		var limit := rect.position.y + rect.size.y - 3.0
		while y < limit:
			var h := minf(span - 3.0, limit - y)
			if h > 3.0:
				_rect(Rect2(x0 + 1.0, y, thick - 2.0, h), brick if i % 2 == 0 else alt, 4)
			y += span
			i += 1


func _rect(rect: Rect2, color: Color, z: int) -> void:
	var fill := ColorRect.new()
	fill.position = rect.position
	fill.size = rect.size
	fill.color = color
	fill.z_index = z
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)


func _decor() -> void:
	var count := 2
	if room_type == "boss":
		count = 4
	if room_type == "elite":
		_pillar(Vector2(size.x * 0.28, size.y * 0.62))
	for _i in count:
		var p := Vector2(randf_range(70, size.x - 70), randf_range(70, size.y - 70))
		if p.distance_to(size * 0.5) < 70.0:
			continue
		if _near_door(p):
			continue
		var bit := Polygon2D.new()
		if randf() < 0.5:
			bit.polygon = PackedVector2Array([
				Vector2(-7, -2), Vector2(8, -2), Vector2(8, 2), Vector2(-7, 2)
			])
			bit.color = Color(0.55, 0.52, 0.46, 0.8)
		else:
			bit.polygon = PackedVector2Array([
				Vector2(-4, -4), Vector2(5, -3), Vector2(3, 4), Vector2(-5, 3)
			])
			bit.color = Color(0.22, 0.2, 0.2, 0.9)
		bit.position = p
		bit.rotation = randf_range(0, TAU)
		bit.z_index = 2
		add_child(bit)


func _near_door(p: Vector2) -> bool:
	for dir in doors.keys():
		if p.distance_to(_door_anchor(dir)) < 64.0:
			return true
	return false


func _door_anchor(dir: String) -> Vector2:
	match dir:
		"n":
			return Vector2(size.x * 0.5, 0)
		"s":
			return Vector2(size.x * 0.5, size.y)
		"w":
			return Vector2(0, size.y * 0.5)
		_:
			return Vector2(size.x, size.y * 0.5)


func _pillar(p: Vector2) -> void:
	var block := Polygon2D.new()
	block.polygon = PackedVector2Array([
		Vector2(-12, -16), Vector2(12, -16), Vector2(12, 16), Vector2(-12, 16)
	])
	block.color = Color(0.18, 0.17, 0.2)
	block.position = p
	block.z_index = 2
	add_child(block)
	var cap := Polygon2D.new()
	cap.polygon = PackedVector2Array([
		Vector2(-14, -18), Vector2(14, -18), Vector2(14, -12), Vector2(-14, -12)
	])
	cap.color = Color(0.3, 0.28, 0.32)
	cap.position = p
	cap.z_index = 3
	add_child(cap)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 28)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = p
	wall_body.add_child(col)
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	poly.cull_mode = OccluderPolygon2D.CULL_DISABLED
	poly.polygon = PackedVector2Array([
		p + Vector2(-11, -14),
		p + Vector2(11, -14),
		p + Vector2(11, 14),
		p + Vector2(-11, 14),
	])
	occ.occluder = poly
	add_child(occ)


func _torches() -> void:
	var inset := 58.0
	var pts := [
		Vector2(inset, inset),
		Vector2(size.x - inset, inset),
		Vector2(inset, size.y - inset),
		Vector2(size.x - inset, size.y - inset),
	]
	pts.shuffle()
	var n := 2
	var col := Color(1.0, 0.62, 0.28)
	var energy := 1.05
	match room_type:
		"start":
			n = 3
			col = Color(1.0, 0.74, 0.4)
		"boss":
			n = 4
			col = Color(1.0, 0.38, 0.22)
			energy = 1.2
		"treasure":
			n = 2
			col = Color(1.0, 0.78, 0.42)
		"exit":
			n = 2
			col = Color(0.7, 0.78, 1.0)
			energy = 0.85
	for i in n:
		if _near_door(pts[i]):
			continue
		_torch(pts[i], col, energy)


func _torch(local_pos: Vector2, color: Color, energy: float) -> void:
	var holder := Node2D.new()
	holder.position = local_pos
	holder.z_index = 4
	add_child(holder)
	var bracket := Polygon2D.new()
	bracket.polygon = PackedVector2Array([
		Vector2(-3, 2), Vector2(3, 2), Vector2(3, 16), Vector2(-3, 16)
	])
	bracket.color = Color(0.22, 0.18, 0.16)
	holder.add_child(bracket)
	var cup := Polygon2D.new()
	cup.polygon = PackedVector2Array([
		Vector2(-6, 0), Vector2(6, 0), Vector2(4, 6), Vector2(-4, 6)
	])
	cup.color = Color(0.35, 0.28, 0.2)
	holder.add_child(cup)
	var flame := Node2D.new()
	flame.position = Vector2(0, -2)
	flame.set_meta("phase", randf() * TAU)
	flame.add_to_group("flames")
	holder.add_child(flame)
	var outer := Polygon2D.new()
	outer.polygon = PackedVector2Array([
		Vector2(0, -16), Vector2(7, 2), Vector2(0, 4), Vector2(-7, 2)
	])
	outer.color = Color(color.r, color.g, color.b, 0.9)
	flame.add_child(outer)
	var mid := Polygon2D.new()
	mid.polygon = PackedVector2Array([
		Vector2(0, -11), Vector2(4, 1), Vector2(0, 3), Vector2(-4, 1)
	])
	mid.color = color.lightened(0.25)
	flame.add_child(mid)
	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(0, -6), Vector2(2, 1), Vector2(-2, 1)
	])
	core.color = Color(1.0, 0.95, 0.75)
	flame.add_child(core)
	var light := PointLight2D.new()
	Art.configure_light(light, color, energy, 1.85)
	light.set_meta("base_energy", energy)
	light.set_meta("phase", randf() * TAU)
	light.add_to_group("torches")
	holder.add_child(light)
