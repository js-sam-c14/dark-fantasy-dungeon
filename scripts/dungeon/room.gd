extends Node2D
class_name Room

var room_type := "combat"
var size := Vector2(560, 380)
var doors: Dictionary = {}
var tint := Color.WHITE
var cell := Vector2i.ZERO
var world_id := "crypt"
var wall_t := 26.0
var wall_body: StaticBody2D
var sways: Array = []


func build() -> void:
	_paint_floor()
	_make_walls()
	if room_type == "lobby":
		_dress_home()
	elif room_type == "training":
		_dress_training()
	else:
		_decor()
		_torches()


func center() -> Vector2:
	return global_position + size * 0.5


func add_sigil(local_pos: Vector2, kind: String) -> void:
	var mark := Node2D.new()
	mark.position = local_pos
	mark.z_index = 1
	mark.add_to_group("door_sigils")
	add_child(mark)
	var ink := Color(0.42, 0.3, 0.28, 0.34)
	var word := "ELITE"
	if kind == "chest":
		ink = Color(0.5, 0.42, 0.26, 0.32)
		word = "CHEST"
		_sigil_chest(mark, ink)
	elif kind == "stairs":
		ink = Color(0.46, 0.48, 0.52, 0.32)
		word = "STAIRS"
		_sigil_stairs(mark, ink)
	elif kind == "foes":
		ink = Color(0.4, 0.38, 0.36, 0.3)
		word = "FOES"
		_sigil_foes(mark, ink)
	else:
		_sigil_elite(mark, ink)
	var label := Label.new()
	label.text = word
	label.position = Vector2(-30, -7)
	label.size = Vector2(60, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.25))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 2
	mark.add_child(label)


func _sigil_elite(mark: Node2D, ink: Color) -> void:
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([
		Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0)
	])
	gem.color = ink
	mark.add_child(gem)


func _sigil_chest(mark: Node2D, ink: Color) -> void:
	var box := Polygon2D.new()
	box.polygon = PackedVector2Array([
		Vector2(-6, -2), Vector2(6, -2), Vector2(6, 4), Vector2(-6, 4)
	])
	box.color = ink
	mark.add_child(box)


func _sigil_stairs(mark: Node2D, ink: Color) -> void:
	for i in 3:
		var step := Polygon2D.new()
		var w := 10.0 - float(i) * 2.0
		step.polygon = PackedVector2Array([
			Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, 1.5), Vector2(-w * 0.5, 1.5)
		])
		step.position = Vector2(0, -5 + float(i) * 3)
		step.color = ink
		mark.add_child(step)


func _sigil_foes(mark: Node2D, ink: Color) -> void:
	var a := Polygon2D.new()
	a.polygon = PackedVector2Array([
		Vector2(-6, -1), Vector2(5, -1), Vector2(5, 1), Vector2(-6, 1)
	])
	a.color = ink
	a.rotation = -0.5
	mark.add_child(a)
	var b := Polygon2D.new()
	b.polygon = PackedVector2Array([
		Vector2(-5, -1), Vector2(6, -1), Vector2(6, 1), Vector2(-5, 1)
	])
	b.color = ink
	b.rotation = 0.5
	mark.add_child(b)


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


func _process(_delta: float) -> void:
	if sways.is_empty():
		return
	var t := float(Time.get_ticks_msec()) / 1000.0
	var i := 0
	for node in sways:
		if node is Node2D and is_instance_valid(node):
			(node as Node2D).rotation = sin(t * 1.25 + float(i) * 0.7) * 0.09
		i += 1


func doorway_center(dir: String) -> Vector2:
	var mid := _door_anchor(dir)
	var half := wall_t * 0.5
	match dir:
		"n":
			mid.y += half
		"s":
			mid.y -= half
		"w":
			mid.x += half
		_:
			mid.x -= half
	return global_position + mid


func _paint_floor() -> void:
	var base := _floor_base()
	var alt := _floor_alt()
	match room_type:
		"boss":
			base = base.lerp(_world_accent(), 0.34)
			alt = alt.lerp(_world_accent(), 0.22)
		"treasure":
			base = base.lerp(Color(0.22, 0.16, 0.08), 0.22)
			alt = alt.lerp(Color(0.26, 0.18, 0.09), 0.18)
		"elite":
			base = base.lerp(Color(0.18, 0.07, 0.06), 0.28)
			alt = alt.lerp(Color(0.2, 0.08, 0.07), 0.2)
		"exit":
			base = base.lerp(Color(0.08, 0.1, 0.14), 0.22)
			alt = alt.lerp(Color(0.1, 0.12, 0.16), 0.16)
		"start":
			base = base.lightened(0.04)
			alt = alt.lightened(0.04)
		_:
			pass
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
	_rect(rect, _wall_color(), 2)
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
	var brick := _brick_color()
	var alt := _brick_alt()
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


func _disc(host: Node, at: Vector2, radius: float, color: Color, z: int) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	var n := 14
	for i in n:
		var ang: float = TAU * float(i) / float(n)
		pts.append(Vector2.from_angle(ang) * radius)
	poly.polygon = pts
	poly.color = color
	poly.position = at
	poly.z_index = z
	host.add_child(poly)
	return poly


func _shadow_rect(rect: Rect2) -> Rect2:
	var lip := 10.0
	if rect.size.x >= rect.size.y:
		if rect.position.y < size.y * 0.5:
			return Rect2(rect.position.x, rect.position.y, rect.size.x, maxf(6.0, rect.size.y - lip))
		return Rect2(rect.position.x, rect.position.y + lip, rect.size.x, maxf(6.0, rect.size.y - lip))
	if rect.position.x < size.x * 0.5:
		return Rect2(rect.position.x, rect.position.y, maxf(6.0, rect.size.x - lip), rect.size.y)
	return Rect2(rect.position.x + lip, rect.position.y, maxf(6.0, rect.size.x - lip), rect.size.y)


func _outer_stone(rect: Rect2) -> void:
	var stone := Color(0.2, 0.18, 0.21)
	var band := 8.0
	if rect.size.x >= rect.size.y:
		if rect.position.y < size.y * 0.5:
			_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, band), stone, 3)
		else:
			_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - band, rect.size.x, band), stone, 3)
	elif rect.position.x < size.x * 0.5:
		_rect(Rect2(rect.position.x, rect.position.y, band, rect.size.y), stone, 3)
	else:
		_rect(Rect2(rect.position.x + rect.size.x - band, rect.position.y, band, rect.size.y), stone, 3)


func _inner_plaster(rect: Rect2) -> void:
	var plaster := Color(0.72, 0.64, 0.52)
	var lip := 9.0
	if rect.size.x >= rect.size.y:
		if rect.position.y < size.y * 0.5:
			_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - lip, rect.size.x, lip), plaster, 4)
		else:
			_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, lip), plaster, 4)
	elif rect.position.x < size.x * 0.5:
		_rect(Rect2(rect.position.x + rect.size.x - lip, rect.position.y, lip, rect.size.y), plaster, 4)
	else:
		_rect(Rect2(rect.position.x, rect.position.y, lip, rect.size.y), plaster, 4)


func _decor() -> void:
	var clutter := Node2D.new()
	clutter.name = "Clutter"
	clutter.z_index = 2
	add_child(clutter)
	var count := 4
	if room_type == "boss":
		count = 7
	elif room_type == "treasure":
		count = 5
	if room_type == "elite":
		_pillar(Vector2(size.x * 0.26, size.y * 0.64))
		if size.x > 400.0:
			_pillar(Vector2(size.x * 0.74, size.y * 0.36))
	if world_id == "tombs":
		_sand_dune(clutter)
		_sun_etch(clutter)
		_linen(clutter)
		_urn(clutter)
		if room_type == "boss" or room_type == "elite":
			_bones(clutter)
	elif world_id == "basements":
		_pipe_run(clutter)
		_valve(clutter)
		_puddle(clutter)
		_cracks(clutter)
	elif world_id == "pit":
		_grate(clutter)
		_hang_chain(clutter)
		_cage(clutter)
		_black_puddle(clutter)
	else:
		_banner(clutter)
		_urn(clutter)
		_cracks(clutter)
		if room_type == "boss" or room_type == "elite":
			_bones(clutter)
		if room_type == "treasure":
			_coin_glints(clutter)
		if room_type == "start":
			_candle_cluster(clutter, Vector2(size.x * 0.72, size.y * 0.7))
	if world_id == "tombs" and room_type == "treasure":
		_coin_glints(clutter)
	if world_id != "crypt" and room_type != "start" and room_type != "boss" and room_type != "lobby":
		_world_structure()
	for _i in count:
		var p := Vector2(randf_range(70, size.x - 70), randf_range(70, size.y - 70))
		if p.distance_to(size * 0.5) < 80.0:
			continue
		if _near_door(p):
			continue
		_rubble(clutter, p)


func _world_structure() -> void:
	var variant := absi(cell.x * 3 + cell.y * 5) % 3
	if world_id == "tombs":
		if variant == 0:
			_statues()
		elif variant == 1:
			_sarcophagus()
		else:
			_colonnade()
	elif world_id == "basements":
		if variant == 0:
			_crawl_pipe(true)
		elif variant == 1:
			_crawl_pipe(false)
		else:
			_pipe_island()
	elif world_id == "pit":
		if variant == 0:
			_chain_posts()
		elif variant == 1:
			_iron_lane()
		else:
			_cage_block()


func _block(rect: Rect2, color: Color) -> void:
	if wall_body == null or rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	if _near_door(rect.position + rect.size * 0.5):
		return
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = rect.position + rect.size * 0.5
	wall_body.add_child(col)
	_rect(rect, color, 3)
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


func _statues() -> void:
	_statue(Vector2(size.x * 0.26, size.y * 0.4))
	_statue(Vector2(size.x * 0.74, size.y * 0.6))


func _statue(p: Vector2) -> void:
	if _near_door(p):
		return
	_block(Rect2(p + Vector2(-11, -4), Vector2(22, 28)), Color(0.55, 0.4, 0.22))
	var head := Polygon2D.new()
	head.polygon = _circle_pts(7.0)
	head.color = Color(0.78, 0.64, 0.4)
	head.position = p + Vector2(0, -16)
	head.z_index = 4
	add_child(head)
	var crown := Polygon2D.new()
	crown.polygon = PackedVector2Array([
		Vector2(-8, -4), Vector2(-4, -12), Vector2(0, -4), Vector2(4, -12), Vector2(8, -4)
	])
	crown.color = Color(0.9, 0.72, 0.28)
	crown.position = p + Vector2(0, -22)
	crown.z_index = 5
	add_child(crown)


func _circle_pts(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2.from_angle(TAU * float(i) / 10.0) * radius)
	return pts


func _sarcophagus() -> void:
	var rect := Rect2(Vector2(size.x * 0.5 - 36, size.y * 0.5 - 16), Vector2(72, 34))
	_block(rect, Color(0.48, 0.34, 0.18))
	var lid := Polygon2D.new()
	lid.polygon = PackedVector2Array([
		Vector2(-28, -8), Vector2(28, -8), Vector2(22, 6), Vector2(-22, 6)
	])
	lid.color = Color(0.72, 0.56, 0.3)
	lid.position = rect.position + rect.size * 0.5 + Vector2(0, -8)
	lid.z_index = 4
	add_child(lid)


func _colonnade() -> void:
	var y := size.y * 0.5
	if doors.has("n") or doors.has("s"):
		y = size.y * 0.32
	for i in 3:
		var x := size.x * (0.28 + float(i) * 0.22)
		var p := Vector2(x, y)
		if _near_door(p):
			continue
		_block(Rect2(p + Vector2(-8, -8), Vector2(16, 16)), Color(0.5, 0.38, 0.2))


func _crawl_pipe(horizontal: bool) -> void:
	var iron := Color(0.28, 0.36, 0.34)
	if horizontal:
		if doors.has("n") and doors.has("s"):
			_pipe_island()
			return
		var y := 86.0 if doors.has("s") else size.y - 128.0
		var length := size.x - 150.0
		var x0 := 75.0
		_block(Rect2(x0, y, length, 9), iron)
		_block(Rect2(x0, y + 42.0, length, 9), iron)
		_pipe_mouth(Vector2(x0, y + 21.0))
		_pipe_mouth(Vector2(x0 + length, y + 21.0))
	else:
		if doors.has("e") and doors.has("w"):
			_pipe_island()
			return
		var x := 86.0 if doors.has("e") else size.x - 128.0
		var length := size.y - 150.0
		var y0 := 75.0
		_block(Rect2(x, y0, 9, length), iron)
		_block(Rect2(x + 42.0, y0, 9, length), iron)
		_pipe_mouth(Vector2(x + 21.0, y0))
		_pipe_mouth(Vector2(x + 21.0, y0 + length))


func _pipe_mouth(p: Vector2) -> void:
	var ring := Polygon2D.new()
	ring.polygon = _circle_pts(8.0)
	ring.color = Color(0.16, 0.22, 0.2, 0.9)
	ring.position = p
	ring.z_index = 4
	add_child(ring)


func _pipe_island() -> void:
	var p := Vector2(size.x * 0.62, size.y * 0.48)
	if _near_door(p):
		p = Vector2(size.x * 0.38, size.y * 0.55)
	_block(Rect2(p + Vector2(-18, -18), Vector2(36, 36)), Color(0.24, 0.32, 0.3))
	var wheel := Polygon2D.new()
	wheel.polygon = _circle_pts(8.0)
	wheel.color = Color(0.45, 0.72, 0.48)
	wheel.position = p
	wheel.z_index = 5
	add_child(wheel)


func _chain_posts() -> void:
	var spots: Array[Vector2] = [
		Vector2(size.x * 0.32, size.y * 0.34),
		Vector2(size.x * 0.68, size.y * 0.34),
		Vector2(size.x * 0.32, size.y * 0.68),
		Vector2(size.x * 0.68, size.y * 0.68),
	]
	for p in spots:
		if _near_door(p):
			continue
		_block(Rect2(p + Vector2(-7, -7), Vector2(14, 14)), Color(0.34, 0.38, 0.44))


func _iron_lane() -> void:
	if doors.has("n") and doors.has("s"):
		_chain_posts()
		return
	var y := size.y * 0.5 - 28.0
	_block(Rect2(Vector2(90, y), Vector2(size.x - 180, 8)), Color(0.3, 0.34, 0.4))
	_block(Rect2(Vector2(90, y + 48), Vector2(size.x - 180, 8)), Color(0.3, 0.34, 0.4))


func _cage_block() -> void:
	var p := Vector2(size.x * 0.5, size.y * 0.55)
	if _near_door(p):
		p = Vector2(size.x * 0.34, size.y * 0.4)
	_block(Rect2(p + Vector2(-22, -16), Vector2(44, 36)), Color(0.16, 0.18, 0.22))
	for i in 3:
		var bar := Polygon2D.new()
		var x := -12.0 + float(i) * 12.0
		bar.polygon = PackedVector2Array([
			Vector2(x, -14), Vector2(x + 2, -14), Vector2(x + 2, 14), Vector2(x, 14)
		])
		bar.color = Color(0.55, 0.6, 0.66)
		bar.position = p
		bar.z_index = 5
		add_child(bar)


func _rubble(host: Node2D, p: Vector2) -> void:
	var bit := Polygon2D.new()
	var roll := randf()
	var pale := Color(0.55, 0.52, 0.46, 0.85)
	var stone := Color(0.22, 0.2, 0.2, 0.92)
	var shard := Color(0.62, 0.58, 0.5, 0.75)
	if world_id == "tombs":
		pale = Color(0.72, 0.56, 0.32, 0.85)
		stone = Color(0.42, 0.3, 0.16, 0.9)
		shard = Color(0.84, 0.7, 0.42, 0.75)
	elif world_id == "basements":
		pale = Color(0.36, 0.46, 0.4, 0.85)
		stone = Color(0.18, 0.24, 0.22, 0.92)
		shard = Color(0.48, 0.58, 0.5, 0.7)
	elif world_id == "pit":
		pale = Color(0.4, 0.44, 0.5, 0.85)
		stone = Color(0.14, 0.16, 0.18, 0.92)
		shard = Color(0.5, 0.58, 0.66, 0.7)
	if roll < 0.34:
		bit.polygon = PackedVector2Array([
			Vector2(-8, -2), Vector2(9, -2), Vector2(8, 2), Vector2(-7, 3)
		])
		bit.color = pale
	elif roll < 0.67:
		bit.polygon = PackedVector2Array([
			Vector2(-5, -5), Vector2(6, -3), Vector2(4, 5), Vector2(-6, 3)
		])
		bit.color = stone
	else:
		bit.polygon = PackedVector2Array([
			Vector2(-3, -8), Vector2(2, -7), Vector2(3, 6), Vector2(-2, 5)
		])
		bit.color = shard
	bit.position = p
	bit.rotation = randf_range(0, TAU)
	bit.z_index = 2
	host.add_child(bit)


func _banner(host: Node2D) -> void:
	var bucket := _bucket(host)
	host = bucket
	var p := Vector2(randf_range(90, size.x - 90), 42.0)
	if _near_door(p):
		p = Vector2(size.x * 0.22, size.y - 40.0)
		if _near_door(p):
			bucket.queue_free()
			return
	var rod := Polygon2D.new()
	rod.polygon = PackedVector2Array([
		Vector2(-14, -2), Vector2(14, -2), Vector2(14, 2), Vector2(-14, 2)
	])
	rod.color = Color(0.45, 0.32, 0.18)
	rod.position = p
	rod.z_index = 3
	host.add_child(rod)
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(-10, 0), Vector2(10, 0), Vector2(8, 26), Vector2(0, 32), Vector2(-8, 26)
	])
	if room_type == "treasure":
		cloth.color = Color(0.72, 0.58, 0.22, 0.92)
	elif room_type == "boss":
		cloth.color = Color(0.42, 0.08, 0.08, 0.92)
	else:
		cloth.color = Color(0.32, 0.14, 0.18, 0.9)
	cloth.position = p + Vector2(0, 2)
	cloth.z_index = 3
	host.add_child(cloth)
	_seal(bucket, p + Vector2(0, 34))


func _urn(host: Node2D) -> void:
	var bucket := _bucket(host)
	host = bucket
	var p := Vector2(size.x - 58.0, 78.0)
	if _near_door(p):
		p = Vector2(58.0, size.y - 78.0)
		if _near_door(p):
			bucket.queue_free()
			return
	_disc(host, p, 10.0, Color(0.28, 0.2, 0.16), 3)
	_disc(host, p, 7.0, Color(0.5, 0.36, 0.26), 4)
	_disc(host, p, 3.2, Color(0.16, 0.11, 0.09), 5)
	_seal(bucket, p + Vector2(0, 10))


func _cracks(host: Node2D) -> void:
	for i in 2:
		var line := Polygon2D.new()
		line.polygon = PackedVector2Array([
			Vector2(-16, -1), Vector2(18, 0), Vector2(14, 2), Vector2(-12, 1)
		])
		line.color = Color(0.03, 0.03, 0.035, 0.55)
		line.position = Vector2(randf_range(90, size.x - 90), randf_range(90, size.y - 90))
		line.rotation = randf_range(0, TAU)
		line.z_index = 1
		host.add_child(line)


func _bones(host: Node2D) -> void:
	var origin := Vector2(size.x * 0.62, size.y * 0.72)
	if _near_door(origin):
		origin = Vector2(size.x * 0.35, size.y * 0.28)
	for i in 3:
		var bone := Polygon2D.new()
		bone.polygon = PackedVector2Array([
			Vector2(-8, -1.5), Vector2(8, -1.5), Vector2(8, 1.5), Vector2(-8, 1.5)
		])
		bone.color = Color(0.78, 0.74, 0.66, 0.9)
		bone.position = origin + Vector2(randf_range(-10, 10), randf_range(-8, 8))
		bone.rotation = randf_range(0, TAU)
		bone.z_index = 3
		host.add_child(bone)


func _coin_glints(host: Node2D) -> void:
	for i in 4:
		var coin := Polygon2D.new()
		coin.polygon = PackedVector2Array([
			Vector2(-3, -2), Vector2(3, -2), Vector2(3, 2), Vector2(-3, 2)
		])
		coin.color = Color(0.95, 0.78, 0.32, 0.9)
		coin.position = Vector2(size.x * 0.5, size.y * 0.58) + Vector2(randf_range(-28, 28), randf_range(-16, 16))
		coin.rotation = randf_range(0, 0.6)
		coin.z_index = 3
		host.add_child(coin)


func _candle_cluster(host: Node2D, p: Vector2) -> void:
	if _near_door(p):
		return
	for i in 3:
		var stick := Polygon2D.new()
		var h := 8.0 + float(i) * 3.0
		stick.polygon = PackedVector2Array([
			Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(1.5, -h), Vector2(-1.5, -h)
		])
		stick.color = Color(0.86, 0.8, 0.66)
		stick.position = p + Vector2(float(i) * 7.0 - 7.0, 0)
		stick.z_index = 3
		host.add_child(stick)
		_disc(host, stick.position + Vector2(0, -h - 2.0), 2.2, Color(1.0, 0.78, 0.38), 4)


func _floor_base() -> Color:
	if world_id == "tombs":
		return Color(0.2, 0.14, 0.08)
	if world_id == "basements":
		return Color(0.07, 0.09, 0.08)
	if world_id == "pit":
		return Color(0.055, 0.06, 0.075)
	if world_id == "heart":
		return Color(0.07, 0.025, 0.028)
	return Color(0.07, 0.065, 0.08)


func _floor_alt() -> Color:
	if world_id == "tombs":
		return Color(0.26, 0.18, 0.1)
	if world_id == "basements":
		return Color(0.1, 0.13, 0.11)
	if world_id == "pit":
		return Color(0.08, 0.09, 0.11)
	if world_id == "heart":
		return Color(0.11, 0.035, 0.038)
	return Color(0.1, 0.092, 0.11)


func _wall_color() -> Color:
	if world_id == "tombs":
		return Color(0.42, 0.3, 0.16)
	if world_id == "basements":
		return Color(0.2, 0.26, 0.24)
	if world_id == "pit":
		return Color(0.16, 0.18, 0.22)
	if world_id == "heart":
		return Color(0.18, 0.07, 0.07)
	return Color(0.24, 0.22, 0.26)


func _brick_color() -> Color:
	if world_id == "tombs":
		return Color(0.62, 0.46, 0.26)
	if world_id == "basements":
		return Color(0.34, 0.42, 0.38)
	if world_id == "pit":
		return Color(0.28, 0.32, 0.36)
	if world_id == "heart":
		return Color(0.36, 0.12, 0.12)
	return Color(0.4, 0.36, 0.38)


func _brick_alt() -> Color:
	if world_id == "tombs":
		return Color(0.5, 0.36, 0.18)
	if world_id == "basements":
		return Color(0.24, 0.32, 0.3)
	if world_id == "pit":
		return Color(0.18, 0.2, 0.24)
	if world_id == "heart":
		return Color(0.22, 0.06, 0.06)
	return Color(0.33, 0.3, 0.34)


func _torch_color() -> Color:
	if world_id == "tombs":
		return Color(1.05, 0.72, 0.32)
	if world_id == "basements":
		return Color(0.55, 0.95, 0.62)
	if world_id == "pit":
		return Color(0.55, 0.7, 0.95)
	if world_id == "heart":
		return Color(0.85, 0.22, 0.16)
	return Color(1.0, 0.62, 0.28)


func _world_accent() -> Color:
	if world_id == "tombs":
		return Color(0.45, 0.24, 0.08)
	if world_id == "basements":
		return Color(0.12, 0.28, 0.16)
	if world_id == "pit":
		return Color(0.22, 0.12, 0.08)
	if world_id == "heart":
		return Color(0.32, 0.05, 0.05)
	return Color(0.28, 0.08, 0.08)


func _sand_dune(host: Node2D) -> void:
	var dune := Polygon2D.new()
	dune.polygon = PackedVector2Array([
		Vector2(48, size.y * 0.72),
		Vector2(size.x * 0.55, size.y * 0.66),
		Vector2(size.x - 70, size.y * 0.74),
		Vector2(size.x * 0.62, size.y * 0.8),
		Vector2(90, size.y * 0.78)
	])
	dune.color = Color(0.34, 0.24, 0.12, 0.55)
	dune.z_index = 1
	host.add_child(dune)


func _sun_etch(host: Node2D) -> void:
	var at := Vector2(size.x * 0.32, size.y * 0.42)
	if _near_door(at):
		at = Vector2(size.x * 0.68, size.y * 0.58)
	_disc(host, at, 16.0, Color(0.55, 0.4, 0.18, 0.28), 1)
	_disc(host, at, 6.0, Color(0.72, 0.52, 0.22, 0.35), 1)


func _linen(host: Node2D) -> void:
	var bucket := _bucket(host)
	host = bucket
	var p := Vector2(size.x * 0.5, 40.0)
	if _near_door(p):
		p = Vector2(size.x * 0.22, size.y - 42.0)
		if _near_door(p):
			bucket.queue_free()
			return
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(-12, 0), Vector2(12, 0), Vector2(8, 28), Vector2(0, 22), Vector2(-9, 30)
	])
	cloth.color = Color(0.72, 0.62, 0.42, 0.88)
	cloth.position = p
	cloth.z_index = 3
	host.add_child(cloth)
	_seal(bucket, p + Vector2(0, 30))


func _pipe_run(host: Node2D) -> void:
	var y := 42.0
	if _near_door(Vector2(size.x * 0.5, y)):
		y = size.y - 46.0
	var bar := Polygon2D.new()
	bar.polygon = PackedVector2Array([
		Vector2(40, y), Vector2(size.x - 40, y), Vector2(size.x - 40, y + 7), Vector2(40, y + 7)
	])
	bar.color = Color(0.32, 0.4, 0.38, 0.95)
	bar.z_index = 3
	host.add_child(bar)
	var span := (size.x - 120.0) / 2.0
	for i in 3:
		_disc(host, Vector2(70.0 + float(i) * span, y + 3.5), 5.5, Color(0.18, 0.24, 0.22), 4)


func _valve(host: Node2D) -> void:
	var p := Vector2(size.x - 72.0, size.y * 0.58)
	if _near_door(p):
		p = Vector2(72.0, size.y * 0.42)
	_disc(host, p, 12.0, Color(0.26, 0.32, 0.3), 3)
	_disc(host, p, 4.0, Color(0.45, 0.78, 0.5), 4)
	var arm := Polygon2D.new()
	arm.polygon = PackedVector2Array([
		Vector2(-2, -16), Vector2(2, -16), Vector2(2, 16), Vector2(-2, 16)
	])
	arm.color = Color(0.55, 0.58, 0.52)
	arm.position = p
	arm.rotation = 0.6
	arm.z_index = 5
	host.add_child(arm)


func _puddle(host: Node2D) -> void:
	var p := Vector2(size.x * 0.4, size.y * 0.62)
	if _near_door(p):
		return
	var wet := Polygon2D.new()
	wet.polygon = PackedVector2Array([
		Vector2(-22, -6), Vector2(18, -8), Vector2(26, 4), Vector2(4, 10), Vector2(-20, 6)
	])
	wet.color = Color(0.15, 0.28, 0.22, 0.45)
	wet.position = p
	wet.z_index = 1
	host.add_child(wet)


func _grate(host: Node2D) -> void:
	var p := Vector2(size.x * 0.32, size.y * 0.62)
	if _near_door(p):
		p = Vector2(size.x * 0.68, size.y * 0.38)
	var grate := Polygon2D.new()
	grate.polygon = PackedVector2Array([
		Vector2(-28, -16), Vector2(28, -16), Vector2(28, 16), Vector2(-28, 16)
	])
	grate.color = Color(0.1, 0.12, 0.14, 0.85)
	grate.position = p
	grate.z_index = 1
	host.add_child(grate)
	for i in 4:
		var bar := Polygon2D.new()
		var x := -18.0 + float(i) * 12.0
		bar.polygon = PackedVector2Array([
			Vector2(x, -14), Vector2(x + 2.0, -14), Vector2(x + 2.0, 14), Vector2(x, 14)
		])
		bar.color = Color(0.42, 0.46, 0.5, 0.9)
		bar.position = p
		bar.z_index = 2
		host.add_child(bar)


func _hang_chain(host: Node2D) -> void:
	var p := Vector2(size.x * 0.5, 36.0)
	if _near_door(p):
		p = Vector2(size.x * 0.22, 48.0)
		if _near_door(p):
			return
	var rig := Node2D.new()
	rig.position = p
	rig.z_index = 3
	host.add_child(rig)
	sways.append(rig)
	for i in 4:
		var link := Polygon2D.new()
		var y := float(i) * 8.0
		link.polygon = PackedVector2Array([
			Vector2(-3, y), Vector2(3, y), Vector2(3, y + 5), Vector2(-3, y + 5)
		])
		link.color = Color(0.5, 0.54, 0.58, 0.95)
		rig.add_child(link)


func _cage(host: Node2D) -> void:
	var p := Vector2(size.x - 78.0, size.y * 0.55)
	if _near_door(p):
		p = Vector2(78.0, size.y * 0.4)
		if _near_door(p):
			return
	var box := Polygon2D.new()
	box.polygon = PackedVector2Array([
		Vector2(-16, -22), Vector2(16, -22), Vector2(16, 18), Vector2(-16, 18)
	])
	box.color = Color(0.12, 0.13, 0.15, 0.55)
	box.position = p
	box.z_index = 2
	host.add_child(box)
	for i in 3:
		var bar := Polygon2D.new()
		var x := -10.0 + float(i) * 10.0
		bar.polygon = PackedVector2Array([
			Vector2(x, -20), Vector2(x + 2.0, -20), Vector2(x + 2.0, 16), Vector2(x, 16)
		])
		bar.color = Color(0.38, 0.42, 0.46)
		bar.position = p
		bar.z_index = 3
		host.add_child(bar)


func _black_puddle(host: Node2D) -> void:
	var p := Vector2(size.x * 0.42, size.y * 0.7)
	if _near_door(p):
		return
	var wet := Polygon2D.new()
	wet.polygon = PackedVector2Array([
		Vector2(-20, -5), Vector2(16, -7), Vector2(24, 3), Vector2(2, 9), Vector2(-18, 5)
	])
	wet.color = Color(0.08, 0.12, 0.16, 0.55)
	wet.position = p
	wet.z_index = 1
	host.add_child(wet)


func _pew(host: Node2D) -> void:
	var p := Vector2(size.x * 0.28, size.y * 0.62)
	if _near_door(p):
		p = Vector2(size.x * 0.62, size.y * 0.34)
	var bench := Polygon2D.new()
	bench.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(120, 0), Vector2(120, 12), Vector2(0, 12)
	])
	bench.color = Color(0.28, 0.24, 0.34)
	bench.position = p
	bench.z_index = 3
	host.add_child(bench)
	var back := Polygon2D.new()
	back.polygon = PackedVector2Array([
		Vector2(0, -10), Vector2(120, -10), Vector2(120, 0), Vector2(0, 0)
	])
	back.color = Color(0.2, 0.16, 0.26)
	back.position = p
	back.z_index = 3
	host.add_child(back)


func _glass_shards(host: Node2D) -> void:
	var origin := Vector2(size.x * 0.7, size.y * 0.55)
	if _near_door(origin):
		origin = Vector2(size.x * 0.3, size.y * 0.4)
	for i in 4:
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([
			Vector2(0, -6), Vector2(3, 0), Vector2(0, 5), Vector2(-3, 1)
		])
		shard.color = Color(0.62, 0.45, 0.9, 0.75)
		shard.position = origin + Vector2(float(i) * 9.0 - 12.0, float(i % 2) * 6.0)
		shard.rotation = float(i) * 0.7
		shard.z_index = 2
		host.add_child(shard)


func _choir_flames(host: Node2D) -> void:
	var p := Vector2(size.x * 0.5, size.y * 0.3)
	if _near_door(p):
		return
	for i in 3:
		var stick := Polygon2D.new()
		var h := 8.0 + float(i) * 3.0
		stick.polygon = PackedVector2Array([
			Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(1.5, -h), Vector2(-1.5, -h)
		])
		stick.color = Color(0.82, 0.78, 0.7)
		stick.position = p + Vector2(float(i) * 8.0 - 8.0, 0)
		stick.z_index = 3
		host.add_child(stick)
		_disc(host, stick.position + Vector2(0, -h - 2.0), 2.2, Color(0.75, 0.5, 1.0), 4)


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
	var bucket := _bucket(self)
	var block := Polygon2D.new()
	block.polygon = PackedVector2Array([
		Vector2(-12, -16), Vector2(12, -16), Vector2(12, 16), Vector2(-12, 16)
	])
	block.color = Color(0.18, 0.17, 0.2)
	block.position = p
	block.z_index = 2
	bucket.add_child(block)
	var cap := Polygon2D.new()
	cap.polygon = PackedVector2Array([
		Vector2(-14, -18), Vector2(14, -18), Vector2(14, -12), Vector2(-14, -12)
	])
	cap.color = Color(0.3, 0.28, 0.32)
	cap.position = p
	cap.z_index = 3
	bucket.add_child(cap)
	_seal(bucket, p + Vector2(0, 16))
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
	var col := _torch_color()
	var energy := 1.05
	match room_type:
		"start":
			n = 3
			energy = 1.12
		"boss":
			n = 4
			col = col.lerp(_world_accent(), 0.45)
			energy = 1.2
		"treasure":
			n = 2
			energy = 1.05
		"exit":
			n = 2
			energy = 0.85
		_:
			pass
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


func _paint_home_floor() -> void:
	_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.22, 0.13), 0)
	var y := 0.0
	var row := 0
	while y < size.y:
		var plank := Color(0.58, 0.38, 0.22)
		if row % 2 == 0:
			plank = Color(0.48, 0.31, 0.18)
		_rect(Rect2(0, y, size.x, 22), plank, 0)
		_rect(Rect2(0, y, size.x, 1), Color(0.22, 0.13, 0.07, 0.55), 1)
		var joint := 28.0 + float((row * 37) % 70)
		while joint < size.x - 8.0:
			_rect(Rect2(joint, y + 1, 2, 20), Color(0.26, 0.16, 0.09, 0.45), 1)
			joint += 92.0
		y += 22.0
		row += 1
	var rug := Rect2(292, 228, 250, 168)
	_rect(rug, Color(0.34, 0.12, 0.11), 1)
	_rect(rug.grow(-8), Color(0.58, 0.22, 0.16), 1)
	_rect(rug.grow(-18), Color(0.46, 0.16, 0.13), 1)
	var mid := rug.position + rug.size * 0.5
	_disc(self, mid, 16.0, Color(0.72, 0.54, 0.24), 2)
	_disc(self, mid, 7.0, Color(0.45, 0.16, 0.12), 2)
	var fringe := 0.0
	while fringe < rug.size.x:
		_rect(Rect2(rug.position.x + fringe, rug.position.y - 4, 3, 4), Color(0.72, 0.54, 0.28), 2)
		_rect(Rect2(rug.position.x + fringe, rug.position.y + rug.size.y, 3, 4), Color(0.72, 0.54, 0.28), 2)
		fringe += 8.0


func _wainscot(rect: Rect2) -> void:
	var wood := Color(0.4, 0.24, 0.14)
	if rect.size.x > rect.size.y:
		var y0 := rect.position.y
		if rect.position.y < size.y * 0.5:
			y0 = rect.position.y + rect.size.y - 10.0
		_rect(Rect2(rect.position.x, y0, rect.size.x, 10), wood, 4)
		_rect(Rect2(rect.position.x, y0, rect.size.x, 2), Color(0.62, 0.42, 0.22), 5)
	else:
		var x0 := rect.position.x
		if rect.position.x < size.x * 0.5:
			x0 = rect.position.x + rect.size.x - 10.0
		_rect(Rect2(x0, rect.position.y, 10, rect.size.y), wood, 4)


func _dress_home() -> void:
	var home := Node2D.new()
	home.name = "HomeDress"
	home.z_index = 2
	add_child(home)
	_guild_rug(home, Vector2(190, 168))
	_guild_fire(home, Vector2(44, 32))
	_guild_banner(home, Vector2(220, 28), Color(0.34, 0.1, 0.1))
	_guild_banner(home, Vector2(300, 28), Color(0.28, 0.22, 0.12))
	_guild_banner(home, Vector2(380, 28), Color(0.14, 0.16, 0.26))
	_notice(home, Vector2(168, 78))
	_weapon_rack(home, Vector2(40, 118))
	_weapon_rack(home, Vector2(40, 220))
	_guild_table(home, Vector2(196, 156))
	_bench(home, Vector2(216, 136))
	_bench(home, Vector2(216, 256))
	_hall_pillar(home, Vector2(168, 210))
	_barrel(home, Vector2(78, 390))
	_crate(home, Vector2(118, 378))
	_guild_sign(home, Vector2(236, 58))
	_yard_mark(home, Vector2(size.x - 118, size.y * 0.5 - 28))
	var flame := _torch_color()
	_torch(Vector2(70, 70), flame, 0.72)
	_torch(Vector2(400, 96), flame, 0.72)
	_torch(Vector2(70, size.y - 70), flame.darkened(0.08), 0.55)
	_torch(Vector2(480, 310), flame.darkened(0.08), 0.55)


func _dress_training() -> void:
	var yard := Node2D.new()
	yard.name = "YardDress"
	yard.z_index = 2
	add_child(yard)
	_weapon_rack(yard, Vector2(size.x - 64, 120))
	_weapon_rack(yard, Vector2(size.x - 64, 240))
	_barrel(yard, Vector2(70, size.y - 80))
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(-8, -4), Vector2(120, -4), Vector2(120, 22), Vector2(-8, 22)
	])
	board.color = Color(0.16, 0.11, 0.08)
	board.position = Vector2(size.x * 0.5 - 60, 48)
	board.z_index = 5
	yard.add_child(board)
	var sign := Label.new()
	sign.text = "TRAINING"
	sign.position = board.position + Vector2(18, 0)
	sign.add_theme_font_size_override("font_size", 13)
	sign.add_theme_color_override("font_color", Color(0.72, 0.62, 0.4))
	sign.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sign.add_theme_constant_override("outline_size", 4)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.z_index = 6
	yard.add_child(sign)
	for spot in [Vector2(150, 130), Vector2(150, 250), Vector2(300, 190)]:
		_disc(yard, spot, 18.0, Color(0.1, 0.08, 0.09), 1)
		_disc(yard, spot, 12.0, Color(0.16, 0.12, 0.1), 1)
	var yard_flame := _torch_color()
	_torch(Vector2(64, 64), yard_flame, 0.7)
	_torch(Vector2(size.x - 64, 64), yard_flame, 0.7)
	_torch(Vector2(64, size.y - 64), yard_flame.darkened(0.08), 0.55)
	_torch(Vector2(size.x - 64, size.y - 64), yard_flame.darkened(0.08), 0.55)


func _yard_mark(host: Node, at: Vector2) -> void:
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(78, 0), Vector2(78, 22), Vector2(0, 22)
	])
	board.color = Color(0.16, 0.11, 0.08)
	board.position = at
	board.z_index = 4
	host.add_child(board)
	var sign := Label.new()
	sign.text = "YARD"
	sign.position = at + Vector2(16, 2)
	sign.add_theme_font_size_override("font_size", 13)
	sign.add_theme_color_override("font_color", Color(0.72, 0.62, 0.4))
	sign.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sign.add_theme_constant_override("outline_size", 4)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.z_index = 5
	host.add_child(sign)


func _fill_light(host: Node, at: Vector2, energy: float, scale: float) -> void:
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.86, 0.66), energy, scale)
	light.position = at
	light.set_meta("base_energy", energy)
	light.set_meta("phase", at.x * 0.01)
	light.add_to_group("torches")
	host.add_child(light)


func _fireplace(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x, at.y, 168, 46))
	var stone := Polygon2D.new()
	stone.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(168, 0), Vector2(168, 50), Vector2(0, 50)
	])
	stone.color = Color(0.42, 0.39, 0.36)
	stone.position = at
	host.add_child(stone)
	var mouth := Polygon2D.new()
	mouth.polygon = PackedVector2Array([
		Vector2(28, 10), Vector2(140, 10), Vector2(140, 40), Vector2(28, 40)
	])
	mouth.color = Color(0.08, 0.05, 0.04)
	mouth.position = at
	mouth.z_index = 1
	host.add_child(mouth)
	var log := Polygon2D.new()
	log.polygon = PackedVector2Array([
		Vector2(48, 28), Vector2(118, 24), Vector2(120, 30), Vector2(50, 34)
	])
	log.color = Color(0.32, 0.18, 0.1)
	log.position = at
	log.z_index = 2
	host.add_child(log)
	_disc(host, at + Vector2(70, 24), 10.0, Color(0.95, 0.42, 0.12), 3)
	_disc(host, at + Vector2(84, 26), 7.0, Color(1.0, 0.72, 0.28), 4)
	_disc(host, at + Vector2(76, 22), 3.5, Color(1.0, 0.94, 0.7), 5)
	var hearth := Polygon2D.new()
	hearth.polygon = PackedVector2Array([
		Vector2(18, 50), Vector2(150, 50), Vector2(158, 78), Vector2(10, 78)
	])
	hearth.color = Color(0.34, 0.31, 0.29)
	hearth.position = at
	hearth.z_index = 1
	host.add_child(hearth)
	var mantel := Polygon2D.new()
	mantel.polygon = PackedVector2Array([
		Vector2(-6, -4), Vector2(174, -4), Vector2(174, 6), Vector2(-6, 6)
	])
	mantel.color = Color(0.4, 0.24, 0.14)
	mantel.position = at
	mantel.z_index = 4
	host.add_child(mantel)


func _wall_window(host: Node, at: Vector2, wh: Vector2, side: bool) -> void:
	var root := Node2D.new()
	root.name = "NightWindow"
	root.add_to_group("night_windows")
	root.position = at
	root.z_index = 5
	host.add_child(root)
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([
		Vector2(-3, -3), Vector2(wh.x + 3, -3), Vector2(wh.x + 3, wh.y + 3), Vector2(-3, wh.y + 3)
	])
	frame.color = Color(0.36, 0.22, 0.12)
	root.add_child(frame)
	var glass := Polygon2D.new()
	glass.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(wh.x, 0), Vector2(wh.x, wh.y), Vector2(0, wh.y)
	])
	glass.color = Color(0.03, 0.035, 0.05)
	glass.z_index = 1
	root.add_child(glass)
	var bar := Polygon2D.new()
	if side:
		bar.polygon = PackedVector2Array([
			Vector2(wh.x * 0.42, 0), Vector2(wh.x * 0.58, 0), Vector2(wh.x * 0.58, wh.y), Vector2(wh.x * 0.42, wh.y)
		])
	else:
		bar.polygon = PackedVector2Array([
			Vector2(0, wh.y * 0.42), Vector2(wh.x, wh.y * 0.42), Vector2(wh.x, wh.y * 0.58), Vector2(0, wh.y * 0.58)
		])
	bar.color = Color(0.28, 0.18, 0.1)
	bar.z_index = 2
	root.add_child(bar)
	var cloth := Color(0.48, 0.16, 0.14, 0.92)
	if side:
		_rect_on(root, Rect2(-6, 0, 6, wh.y), cloth, 3)
		_rect_on(root, Rect2(wh.x, 0, 6, wh.y), cloth, 3)
	else:
		_rect_on(root, Rect2(0, wh.y, 14, 10), cloth, 3)
		_rect_on(root, Rect2(wh.x - 14, wh.y, 14, 10), cloth, 3)


func _rect_on(host: Node, rect: Rect2, color: Color, z: int) -> void:
	var fill := Polygon2D.new()
	fill.polygon = PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.position + rect.size,
		rect.position + Vector2(0, rect.size.y),
	])
	fill.color = color
	fill.z_index = z
	host.add_child(fill)


func _bed(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x, at.y, 168, 108))
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(168, 0), Vector2(168, 108), Vector2(0, 108)
	])
	frame.color = Color(0.38, 0.22, 0.12)
	frame.position = at
	host.add_child(frame)
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(4, 4), Vector2(22, 4), Vector2(22, 100), Vector2(4, 100)
	])
	board.color = Color(0.28, 0.16, 0.09)
	board.position = at
	board.z_index = 2
	host.add_child(board)
	var sheet := Polygon2D.new()
	sheet.polygon = PackedVector2Array([
		Vector2(26, 10), Vector2(156, 10), Vector2(156, 98), Vector2(26, 98)
	])
	sheet.color = Color(0.82, 0.78, 0.7)
	sheet.position = at
	sheet.z_index = 1
	host.add_child(sheet)
	var blanket := Polygon2D.new()
	blanket.polygon = PackedVector2Array([
		Vector2(26, 42), Vector2(156, 42), Vector2(156, 98), Vector2(26, 98)
	])
	blanket.color = Color(0.55, 0.22, 0.2)
	blanket.position = at
	blanket.z_index = 2
	host.add_child(blanket)
	var pillow := Polygon2D.new()
	pillow.polygon = PackedVector2Array([
		Vector2(32, 14), Vector2(78, 14), Vector2(78, 36), Vector2(32, 36)
	])
	pillow.color = Color(0.94, 0.92, 0.86)
	pillow.position = at
	pillow.z_index = 3
	host.add_child(pillow)


func _table(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x + 10, at.y + 8, 116, 64))
	_disc(host, at + Vector2(8, 8), 5.0, Color(0.26, 0.15, 0.08), 2)
	_disc(host, at + Vector2(128, 8), 5.0, Color(0.26, 0.15, 0.08), 2)
	_disc(host, at + Vector2(8, 72), 5.0, Color(0.26, 0.15, 0.08), 2)
	_disc(host, at + Vector2(128, 72), 5.0, Color(0.26, 0.15, 0.08), 2)
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(136, 0), Vector2(136, 80), Vector2(0, 80)
	])
	top.color = Color(0.5, 0.32, 0.16)
	top.position = at
	top.z_index = 3
	host.add_child(top)
	var runner := Polygon2D.new()
	runner.polygon = PackedVector2Array([
		Vector2(48, 6), Vector2(88, 6), Vector2(88, 74), Vector2(48, 74)
	])
	runner.color = Color(0.58, 0.18, 0.14)
	runner.position = at
	runner.z_index = 4
	host.add_child(runner)
	_disc(host, at + Vector2(28, 28), 8.0, Color(0.86, 0.82, 0.74), 5)
	_disc(host, at + Vector2(28, 28), 4.0, Color(0.55, 0.22, 0.16), 6)
	_disc(host, at + Vector2(104, 24), 3.4, Color(0.95, 0.92, 0.82), 5)
	_disc(host, at + Vector2(104, 24), 1.5, Color(1.0, 0.82, 0.38), 6)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.78, 0.42), 0.7, 0.85)
	light.position = at + Vector2(104, 24)
	light.set_meta("base_energy", 0.7)
	light.set_meta("phase", 1.4)
	light.add_to_group("torches")
	host.add_child(light)


func _chair(host: Node, at: Vector2, face: Vector2) -> void:
	var seat := Polygon2D.new()
	seat.polygon = PackedVector2Array([
		Vector2(-11, -11), Vector2(11, -11), Vector2(11, 11), Vector2(-11, 11)
	])
	seat.color = Color(0.4, 0.24, 0.13)
	seat.position = at
	seat.z_index = 3
	host.add_child(seat)
	var back := Polygon2D.new()
	var n := face.normalized()
	var side := Vector2(-n.y, n.x)
	back.polygon = PackedVector2Array([
		-n * 12.0 - side * 12.0,
		-n * 12.0 + side * 12.0,
		-n * 6.0 + side * 12.0,
		-n * 6.0 - side * 12.0,
	])
	back.color = Color(0.28, 0.16, 0.09)
	back.position = at
	back.z_index = 4
	host.add_child(back)


func _shelf(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x, at.y, 34, 168))
	var case := Polygon2D.new()
	case.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(34, 0), Vector2(34, 168), Vector2(0, 168)
	])
	case.color = Color(0.34, 0.2, 0.11)
	case.position = at
	case.z_index = 3
	host.add_child(case)
	var colors: Array[Color] = [
		Color(0.55, 0.16, 0.16), Color(0.2, 0.32, 0.55), Color(0.72, 0.58, 0.22),
		Color(0.28, 0.42, 0.28), Color(0.45, 0.22, 0.48), Color(0.75, 0.72, 0.68),
		Color(0.4, 0.24, 0.16), Color(0.25, 0.38, 0.42)
	]
	for i in colors.size():
		var book := Polygon2D.new()
		var col: int = i % 4
		var row: int = int(i / 4.0)
		book.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(6, 0), Vector2(6, 18), Vector2(0, 18)
		])
		book.color = colors[i]
		book.position = at + Vector2(5 + float(col) * 7, 16 + float(row) * 70)
		book.z_index = 4
		host.add_child(book)


func _plant(host: Node, at: Vector2) -> void:
	_disc(host, at, 11.0, Color(0.4, 0.22, 0.14), 3)
	_disc(host, at, 7.5, Color(0.22, 0.14, 0.08), 4)
	_disc(host, at + Vector2(-8, -2), 7.0, Color(0.24, 0.48, 0.24), 5)
	_disc(host, at + Vector2(7, -4), 6.0, Color(0.32, 0.58, 0.28), 5)
	_disc(host, at + Vector2(1, 7), 5.5, Color(0.2, 0.42, 0.22), 5)
	_disc(host, at + Vector2(2, -1), 3.0, Color(0.5, 0.72, 0.36), 6)


func _painting(host: Node, at: Vector2, tone: Color) -> void:
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(46, 0), Vector2(46, 16), Vector2(0, 16)
	])
	frame.color = Color(0.42, 0.28, 0.14)
	frame.position = at
	frame.z_index = 5
	host.add_child(frame)
	var art := Polygon2D.new()
	art.polygon = PackedVector2Array([
		Vector2(3, 3), Vector2(43, 3), Vector2(43, 13), Vector2(3, 13)
	])
	art.color = tone
	art.position = at
	art.z_index = 6
	host.add_child(art)


func _barrel(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x - 14, at.y - 14, 28, 28))
	_disc(host, at, 16.0, Color(0.36, 0.22, 0.12), 3)
	_disc(host, at, 12.0, Color(0.48, 0.3, 0.16), 4)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([
		Vector2(-12, -2), Vector2(12, -2), Vector2(12, 2), Vector2(-12, 2)
	])
	band.color = Color(0.62, 0.5, 0.26)
	band.position = at
	band.z_index = 5
	host.add_child(band)
	_seal(bucket, at + Vector2(0, 16))


func _basket(host: Node, at: Vector2) -> void:
	_disc(host, at, 13.0, Color(0.55, 0.4, 0.2), 3)
	_disc(host, at, 8.0, Color(0.4, 0.28, 0.14), 4)


func _floor_lamp(host: Node, at: Vector2) -> void:
	var root := Node2D.new()
	root.name = "FloorLamp"
	root.add_to_group("floor_lamps")
	root.position = at
	root.z_index = 4
	host.add_child(root)
	_disc(root, Vector2.ZERO, 12.0, Color(0.08, 0.05, 0.04, 0.35), 0)
	_disc(root, Vector2.ZERO, 8.0, Color(0.24, 0.15, 0.09), 1)
	_disc(root, Vector2.ZERO, 5.2, Color(0.95, 0.78, 0.46), 2)
	_disc(root, Vector2.ZERO, 2.2, Color(1.0, 0.96, 0.82), 3)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.8, 0.48), 1.35, 1.45)
	light.set_meta("base_energy", 1.35)
	light.set_meta("phase", at.x * 0.02)
	light.add_to_group("torches")
	root.add_child(light)


func _seal(node: Node2D, foot: Vector2) -> void:
	node.name = "SortProp"
	node.add_to_group("sort_props")
	node.z_index = 0
	node.z_as_relative = true
	for c in node.get_children():
		if c is Node2D:
			(c as Node2D).position -= foot
		elif c is Control:
			(c as Control).position -= foot
		_zero_draw(c)
	node.position = foot


func _zero_draw(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).z_index = 0
		(n as CanvasItem).z_as_relative = true
	for c in n.get_children():
		_zero_draw(c)


func _bucket(host: Node) -> Node2D:
	var node := Node2D.new()
	host.add_child(node)
	return node


func _solid(rect: Rect2) -> void:
	if wall_body == null:
		return
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = rect.position + rect.size * 0.5
	wall_body.add_child(col)


func _guild_rug(host: Node, at: Vector2) -> void:
	_rect_on(host, Rect2(at.x, at.y, 340, 170), Color(0.12, 0.05, 0.05), 1)
	_rect_on(host, Rect2(at.x + 8, at.y + 8, 324, 154), Color(0.08, 0.04, 0.04), 1)
	_rect_on(host, Rect2(at.x, at.y, 340, 4), Color(0.28, 0.2, 0.1), 2)
	_rect_on(host, Rect2(at.x, at.y + 166, 340, 4), Color(0.28, 0.2, 0.1), 2)
	var crest := Polygon2D.new()
	crest.polygon = PackedVector2Array([
		Vector2(0, -16), Vector2(16, 0), Vector2(0, 16), Vector2(-16, 0)
	])
	crest.color = Color(0.22, 0.16, 0.1)
	crest.position = at + Vector2(170, 84)
	crest.z_index = 2
	host.add_child(crest)


func _guild_banner(host: Node, at: Vector2, cloth: Color) -> void:
	var bucket := _bucket(host)
	host = bucket
	var rod := Polygon2D.new()
	rod.polygon = PackedVector2Array([
		Vector2(-16, 0), Vector2(16, 0), Vector2(16, 4), Vector2(-16, 4)
	])
	rod.color = Color(0.28, 0.22, 0.16)
	rod.position = at
	rod.z_index = 4
	host.add_child(rod)
	var flag := Polygon2D.new()
	flag.polygon = PackedVector2Array([
		Vector2(-13, 4), Vector2(13, 4), Vector2(11, 48), Vector2(0, 56), Vector2(-11, 48)
	])
	flag.color = cloth
	flag.position = at
	flag.z_index = 3
	host.add_child(flag)
	var mark := Polygon2D.new()
	mark.polygon = PackedVector2Array([
		Vector2(0, 18), Vector2(6, 26), Vector2(0, 34), Vector2(-6, 26)
	])
	mark.color = Color(0.5, 0.4, 0.2)
	mark.position = at
	mark.z_index = 4
	host.add_child(mark)
	_seal(bucket, at + Vector2(0, 56))


func _guild_fire(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x, at.y, 150, 48))
	var stone := Polygon2D.new()
	stone.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(150, 0), Vector2(150, 54), Vector2(0, 54)
	])
	stone.color = Color(0.2, 0.18, 0.2)
	stone.position = at
	stone.z_index = 3
	host.add_child(stone)
	var mouth := Polygon2D.new()
	mouth.polygon = PackedVector2Array([
		Vector2(28, 12), Vector2(122, 12), Vector2(122, 44), Vector2(28, 44)
	])
	mouth.color = Color(0.05, 0.03, 0.03)
	mouth.position = at
	mouth.z_index = 4
	host.add_child(mouth)
	var log := Polygon2D.new()
	log.polygon = PackedVector2Array([
		Vector2(46, 32), Vector2(104, 28), Vector2(106, 36), Vector2(48, 38)
	])
	log.color = Color(0.24, 0.14, 0.08)
	log.position = at
	log.z_index = 5
	host.add_child(log)
	_disc(host, at + Vector2(68, 30), 8.0, Color(0.62, 0.24, 0.08), 6)
	_disc(host, at + Vector2(82, 32), 5.0, Color(0.82, 0.48, 0.16), 7)
	var mantel := Polygon2D.new()
	mantel.polygon = PackedVector2Array([
		Vector2(-4, -4), Vector2(154, -4), Vector2(154, 6), Vector2(-4, 6)
	])
	mantel.color = Color(0.26, 0.16, 0.1)
	mantel.position = at
	mantel.z_index = 6
	host.add_child(mantel)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.48, 0.18), 0.78, 1.25)
	light.position = at + Vector2(75, 36)
	light.set_meta("base_energy", 0.78)
	light.set_meta("phase", 0.3)
	light.add_to_group("torches")
	host.add_child(light)
	_seal(bucket, at + Vector2(75, 58))


func _weapon_rack(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x - 8, at.y, 18, 72))
	var post := Polygon2D.new()
	post.polygon = PackedVector2Array([
		Vector2(-6, 0), Vector2(6, 0), Vector2(6, 86), Vector2(-6, 86)
	])
	post.color = Color(0.2, 0.14, 0.1)
	post.position = at
	post.z_index = 3
	host.add_child(post)
	var peg := Polygon2D.new()
	peg.polygon = PackedVector2Array([
		Vector2(-16, 16), Vector2(16, 16), Vector2(16, 20), Vector2(-16, 20)
	])
	peg.color = Color(0.32, 0.28, 0.24)
	peg.position = at
	peg.z_index = 4
	host.add_child(peg)
	var blade := Polygon2D.new()
	blade.polygon = PackedVector2Array([
		Vector2(-10, 18), Vector2(-7, 18), Vector2(-7, 58), Vector2(-10, 58)
	])
	blade.color = Color(0.55, 0.57, 0.6)
	blade.position = at
	blade.z_index = 5
	host.add_child(blade)
	var haft := Polygon2D.new()
	haft.polygon = PackedVector2Array([
		Vector2(6, 20), Vector2(9, 20), Vector2(9, 54), Vector2(6, 54)
	])
	haft.color = Color(0.36, 0.24, 0.14)
	haft.position = at
	haft.z_index = 5
	host.add_child(haft)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([
		Vector2(9, 22), Vector2(18, 28), Vector2(9, 36)
	])
	head.color = Color(0.5, 0.52, 0.56)
	head.position = at
	head.z_index = 6
	host.add_child(head)
	_seal(bucket, at + Vector2(0, 86))


func _shield_row(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	var tones: Array[Color] = [
		Color(0.32, 0.12, 0.11),
		Color(0.18, 0.2, 0.28),
		Color(0.28, 0.22, 0.14),
		Color(0.16, 0.2, 0.16),
	]
	for i in 4:
		var p := at + Vector2(0, float(i) * 48)
		_disc(host, p, 16.0, Color(0.14, 0.12, 0.12), 3)
		_disc(host, p, 12.5, tones[i], 4)
		_disc(host, p, 3.0, Color(0.48, 0.38, 0.18), 5)
	_seal(bucket, at + Vector2(0, 160))


func _guild_table(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x + 12, at.y + 10, 244, 78))
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(8, 8), Vector2(276, 8), Vector2(268, 104), Vector2(0, 104)
	])
	shadow.color = Color(0, 0, 0, 0.35)
	shadow.position = at
	shadow.z_index = 2
	host.add_child(shadow)
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(268, 0), Vector2(268, 96), Vector2(0, 96)
	])
	top.color = Color(0.18, 0.11, 0.07)
	top.position = at
	top.z_index = 3
	host.add_child(top)
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(8, 8), Vector2(260, 8), Vector2(260, 88), Vector2(8, 88)
	])
	board.color = Color(0.32, 0.2, 0.11)
	board.position = at
	board.z_index = 4
	host.add_child(board)
	for corner in [Vector2(8, 8), Vector2(248, 8), Vector2(8, 76), Vector2(248, 76)]:
		var tick := Polygon2D.new()
		tick.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(12, 0), Vector2(12, 3), Vector2(0, 3)
		])
		tick.color = Color(0.55, 0.42, 0.18)
		tick.position = at + corner
		tick.z_index = 5
		host.add_child(tick)
	var runner := Polygon2D.new()
	runner.polygon = PackedVector2Array([
		Vector2(122, 10), Vector2(148, 10), Vector2(148, 86), Vector2(122, 86)
	])
	runner.color = Color(0.28, 0.08, 0.08)
	runner.position = at
	runner.z_index = 5
	host.add_child(runner)
	var map := Polygon2D.new()
	map.polygon = PackedVector2Array([
		Vector2(18, 16), Vector2(108, 14), Vector2(104, 78), Vector2(16, 74)
	])
	map.color = Color(0.4, 0.32, 0.2)
	map.position = at
	map.z_index = 6
	host.add_child(map)
	var ink_a := Polygon2D.new()
	ink_a.polygon = PackedVector2Array([
		Vector2(28, 28), Vector2(70, 24), Vector2(92, 40), Vector2(64, 48), Vector2(30, 36)
	])
	ink_a.color = Color(0.16, 0.12, 0.1)
	ink_a.position = at
	ink_a.z_index = 7
	host.add_child(ink_a)
	var ink_b := Polygon2D.new()
	ink_b.polygon = PackedVector2Array([
		Vector2(40, 52), Vector2(86, 58), Vector2(84, 62), Vector2(38, 56)
	])
	ink_b.color = Color(0.42, 0.14, 0.12)
	ink_b.position = at
	ink_b.z_index = 7
	host.add_child(ink_b)
	_disc(host, at + Vector2(78, 36), 3.2, Color(0.55, 0.16, 0.12), 8)
	var book := Polygon2D.new()
	book.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(28, 0), Vector2(28, 18), Vector2(0, 18)
	])
	book.color = Color(0.22, 0.1, 0.1)
	book.position = at + Vector2(168, 16)
	book.z_index = 6
	host.add_child(book)
	var page := Polygon2D.new()
	page.polygon = PackedVector2Array([
		Vector2(3, 3), Vector2(25, 3), Vector2(25, 15), Vector2(3, 15)
	])
	page.color = Color(0.55, 0.46, 0.3)
	page.position = book.position
	page.z_index = 7
	host.add_child(page)
	_disc(host, at + Vector2(176, 58), 9.0, Color(0.5, 0.46, 0.38), 6)
	_disc(host, at + Vector2(176, 58), 5.5, Color(0.24, 0.16, 0.1), 7)
	_disc(host, at + Vector2(214, 46), 8.0, Color(0.46, 0.42, 0.34), 6)
	_disc(host, at + Vector2(214, 46), 4.5, Color(0.2, 0.13, 0.08), 7)
	_disc(host, at + Vector2(196, 74), 4.0, Color(0.28, 0.16, 0.1), 6)
	_disc(host, at + Vector2(230, 70), 3.4, Color(0.22, 0.14, 0.09), 6)
	_disc(host, at + Vector2(248, 28), 3.0, Color(0.62, 0.5, 0.22), 7)
	_disc(host, at + Vector2(240, 34), 2.4, Color(0.7, 0.58, 0.28), 7)
	var stand := Polygon2D.new()
	stand.polygon = PackedVector2Array([
		Vector2(156, 78), Vector2(236, 78), Vector2(236, 84), Vector2(156, 84)
	])
	stand.color = Color(0.28, 0.2, 0.12)
	stand.position = at
	stand.z_index = 6
	host.add_child(stand)
	_hall_candle(host, at + Vector2(168, 74))
	_hall_candle(host, at + Vector2(196, 72))
	_hall_candle(host, at + Vector2(224, 74))
	_seal(bucket, at + Vector2(134, 96))


func _hall_candle(host: Node, at: Vector2) -> void:
	var stick := Polygon2D.new()
	stick.polygon = PackedVector2Array([
		Vector2(-2, 0), Vector2(2, 0), Vector2(2, 10), Vector2(-2, 10)
	])
	stick.color = Color(0.5, 0.42, 0.28)
	stick.position = at
	stick.z_index = 6
	host.add_child(stick)
	_disc(host, at + Vector2(0, -2), 2.0, Color(0.9, 0.58, 0.22), 7)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.58, 0.24), 0.36, 0.62)
	light.position = at
	light.set_meta("base_energy", 0.36)
	light.set_meta("phase", at.x * 0.01)
	light.add_to_group("torches")
	host.add_child(light)


func _bench(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x + 6, at.y, 208, 16))
	var plank := Polygon2D.new()
	plank.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(220, 0), Vector2(220, 14), Vector2(0, 14)
	])
	plank.color = Color(0.18, 0.12, 0.08)
	plank.position = at
	plank.z_index = 3
	host.add_child(plank)
	var leg_a := Polygon2D.new()
	leg_a.polygon = PackedVector2Array([
		Vector2(10, 12), Vector2(16, 12), Vector2(16, 24), Vector2(10, 24)
	])
	leg_a.color = Color(0.12, 0.08, 0.06)
	leg_a.position = at
	leg_a.z_index = 2
	host.add_child(leg_a)
	var leg_b := Polygon2D.new()
	leg_b.polygon = PackedVector2Array([
		Vector2(198, 12), Vector2(204, 12), Vector2(204, 24), Vector2(198, 24)
	])
	leg_b.color = Color(0.12, 0.08, 0.06)
	leg_b.position = at
	leg_b.z_index = 2
	host.add_child(leg_b)
	_seal(bucket, at + Vector2(110, 24))


func _hall_pillar(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x - 12, at.y - 14, 24, 30))
	var shaft := Polygon2D.new()
	shaft.polygon = PackedVector2Array([
		Vector2(-11, -16), Vector2(11, -16), Vector2(11, 16), Vector2(-11, 16)
	])
	shaft.color = Color(0.2, 0.18, 0.22)
	shaft.position = at
	shaft.z_index = 3
	host.add_child(shaft)
	var cap := Polygon2D.new()
	cap.polygon = PackedVector2Array([
		Vector2(-15, -20), Vector2(15, -20), Vector2(15, -12), Vector2(-15, -12)
	])
	cap.color = Color(0.32, 0.28, 0.26)
	cap.position = at
	cap.z_index = 4
	host.add_child(cap)
	_seal(bucket, at + Vector2(0, 16))


func _dummy(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x - 10, at.y - 6, 20, 34))
	var post := Polygon2D.new()
	post.polygon = PackedVector2Array([
		Vector2(-4, -4), Vector2(4, -4), Vector2(4, 34), Vector2(-4, 34)
	])
	post.color = Color(0.26, 0.16, 0.1)
	post.position = at
	post.z_index = 3
	host.add_child(post)
	var arm := Polygon2D.new()
	arm.polygon = PackedVector2Array([
		Vector2(-16, 4), Vector2(16, 4), Vector2(16, 8), Vector2(-16, 8)
	])
	arm.color = Color(0.32, 0.2, 0.12)
	arm.position = at
	arm.z_index = 4
	host.add_child(arm)
	_disc(host, at + Vector2(0, 0), 10.0, Color(0.28, 0.1, 0.09), 5)
	_disc(host, at + Vector2(0, 0), 3.0, Color(0.46, 0.36, 0.16), 6)
	_seal(bucket, at + Vector2(0, 34))


func _notice(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(72, 0), Vector2(72, 46), Vector2(0, 46)
	])
	board.color = Color(0.18, 0.12, 0.09)
	board.position = at
	board.z_index = 4
	host.add_child(board)
	var slips: Array[Color] = [Color(0.36, 0.3, 0.2), Color(0.32, 0.26, 0.18), Color(0.28, 0.22, 0.16)]
	for i in 3:
		var slip := Polygon2D.new()
		slip.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(16, 0), Vector2(16, 22), Vector2(0, 22)
		])
		slip.color = slips[i]
		slip.position = at + Vector2(8 + float(i) * 20, 8)
		slip.z_index = 5
		host.add_child(slip)
	_seal(bucket, at + Vector2(36, 46))


func _trophy(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	var plate := Polygon2D.new()
	plate.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(52, 0), Vector2(52, 36), Vector2(0, 36)
	])
	plate.color = Color(0.16, 0.14, 0.16)
	plate.position = at
	plate.z_index = 4
	host.add_child(plate)
	var helm := Polygon2D.new()
	helm.polygon = PackedVector2Array([
		Vector2(14, 8), Vector2(38, 8), Vector2(36, 26), Vector2(16, 26)
	])
	helm.color = Color(0.42, 0.43, 0.46)
	helm.position = at
	helm.z_index = 5
	host.add_child(helm)
	var slit := Polygon2D.new()
	slit.polygon = PackedVector2Array([
		Vector2(20, 14), Vector2(32, 14), Vector2(32, 17), Vector2(20, 17)
	])
	slit.color = Color(0.06, 0.05, 0.05)
	slit.position = at
	slit.z_index = 6
	host.add_child(slit)
	_seal(bucket, at + Vector2(26, 36))


func _hall_chains(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	for i in 5:
		var link := Polygon2D.new()
		link.polygon = PackedVector2Array([
			Vector2(-3, 0), Vector2(3, 0), Vector2(3, 8), Vector2(-3, 8)
		])
		link.color = Color(0.3, 0.28, 0.26)
		link.position = at + Vector2(0, float(i) * 10)
		link.z_index = 4
		host.add_child(link)
	_seal(bucket, at + Vector2(0, 50))


func _crate(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	_solid(Rect2(at.x, at.y, 34, 26))
	var box := Polygon2D.new()
	box.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(34, 0), Vector2(34, 26), Vector2(0, 26)
	])
	box.color = Color(0.22, 0.14, 0.09)
	box.position = at
	box.z_index = 3
	host.add_child(box)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([
		Vector2(0, 11), Vector2(34, 11), Vector2(34, 14), Vector2(0, 14)
	])
	band.color = Color(0.36, 0.28, 0.14)
	band.position = at
	band.z_index = 4
	host.add_child(band)
	_seal(bucket, at + Vector2(17, 26))


func _guild_sign(host: Node, at: Vector2) -> void:
	var bucket := _bucket(host)
	host = bucket
	var board := Polygon2D.new()
	board.polygon = PackedVector2Array([
		Vector2(-8, -4), Vector2(132, -4), Vector2(132, 22), Vector2(-8, 22)
	])
	board.color = Color(0.16, 0.11, 0.08)
	board.position = at
	board.z_index = 5
	host.add_child(board)
	var sign := Label.new()
	sign.text = "GUILD HALL"
	sign.position = at + Vector2(8, 0)
	sign.add_theme_font_size_override("font_size", 16)
	sign.add_theme_color_override("font_color", Color(0.96, 0.84, 0.42))
	sign.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sign.add_theme_constant_override("outline_size", 4)
	sign.z_index = 6
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(sign)
	_seal(bucket, at + Vector2(62, 22))
	bucket.z_index = 20

