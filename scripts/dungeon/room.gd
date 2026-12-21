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
	if room_type == "lobby":
		_dress_home()
	else:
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
	if room_type == "lobby":
		_paint_home_floor()
		return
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
	var stone := Color(0.24, 0.22, 0.26)
	if room_type == "lobby":
		stone = Color(0.12, 0.11, 0.13)
	_rect(rect, stone, 2)
	if room_type == "lobby":
		_outer_stone(rect)
		_inner_plaster(rect)
		_wainscot(rect)
	else:
		_bricks(rect)
	var shadow := rect
	if room_type == "lobby":
		shadow = _shadow_rect(rect)
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	poly.cull_mode = OccluderPolygon2D.CULL_DISABLED
	poly.polygon = PackedVector2Array([
		shadow.position,
		shadow.position + Vector2(shadow.size.x, 0),
		shadow.position + shadow.size,
		shadow.position + Vector2(0, shadow.size.y),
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
	_banner(clutter)
	_urn(clutter)
	_cracks(clutter)
	if room_type == "boss" or room_type == "elite":
		_bones(clutter)
	if room_type == "treasure":
		_coin_glints(clutter)
	if room_type == "start":
		_candle_cluster(clutter, Vector2(size.x * 0.72, size.y * 0.7))
	for _i in count:
		var p := Vector2(randf_range(70, size.x - 70), randf_range(70, size.y - 70))
		if p.distance_to(size * 0.5) < 80.0:
			continue
		if _near_door(p):
			continue
		_rubble(clutter, p)


func _rubble(host: Node2D, p: Vector2) -> void:
	var bit := Polygon2D.new()
	var roll := randf()
	if roll < 0.34:
		bit.polygon = PackedVector2Array([
			Vector2(-8, -2), Vector2(9, -2), Vector2(8, 2), Vector2(-7, 3)
		])
		bit.color = Color(0.55, 0.52, 0.46, 0.85)
	elif roll < 0.67:
		bit.polygon = PackedVector2Array([
			Vector2(-5, -5), Vector2(6, -3), Vector2(4, 5), Vector2(-6, 3)
		])
		bit.color = Color(0.22, 0.2, 0.2, 0.92)
	else:
		bit.polygon = PackedVector2Array([
			Vector2(-3, -8), Vector2(2, -7), Vector2(3, 6), Vector2(-2, 5)
		])
		bit.color = Color(0.62, 0.58, 0.5, 0.75)
	bit.position = p
	bit.rotation = randf_range(0, TAU)
	bit.z_index = 2
	host.add_child(bit)


func _banner(host: Node2D) -> void:
	var p := Vector2(randf_range(90, size.x - 90), 42.0)
	if _near_door(p):
		p = Vector2(size.x * 0.22, size.y - 40.0)
		if _near_door(p):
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


func _urn(host: Node2D) -> void:
	var p := Vector2(size.x - 58.0, 78.0)
	if _near_door(p):
		p = Vector2(58.0, size.y - 78.0)
		if _near_door(p):
			return
	_disc(host, p, 10.0, Color(0.28, 0.2, 0.16), 3)
	_disc(host, p, 7.0, Color(0.5, 0.36, 0.26), 4)
	_disc(host, p, 3.2, Color(0.16, 0.11, 0.09), 5)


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
	_fireplace(home, Vector2(118, 40))
	_wall_window(home, Vector2(310, 6), Vector2(78, 18), false)
	_wall_window(home, Vector2(560, 6), Vector2(78, 18), false)
	_wall_window(home, Vector2(4, 200), Vector2(18, 86), true)
	_wall_window(home, Vector2(size.x - 22, 210), Vector2(18, 86), true)
	_bed(home, Vector2(58, 372))
	_table(home, Vector2(328, 252))
	_chair(home, Vector2(368, 228), Vector2(0, 1))
	_chair(home, Vector2(400, 360), Vector2(0, -1))
	_chair(home, Vector2(300, 292), Vector2(1, 0))
	_shelf(home, Vector2(762, 168))
	_plant(home, Vector2(96, 168))
	_plant(home, Vector2(250, 500))
	_plant(home, Vector2(720, 470))
	_painting(home, Vector2(250, 8), Color(0.22, 0.32, 0.28))
	_painting(home, Vector2(470, 8), Color(0.36, 0.24, 0.18))
	_barrel(home, Vector2(730, 400))
	_basket(home, Vector2(240, 400))
	_floor_lamp(home, Vector2(230, 120))
	_floor_lamp(home, Vector2(520, 150))
	_floor_lamp(home, Vector2(150, 500))
	_fill_light(home, Vector2(220, 200), 1.05, 2.35)
	_fill_light(home, Vector2(620, 220), 0.95, 2.2)
	_fill_light(home, Vector2(250, 430), 0.9, 2.15)
	_fill_light(home, Vector2(600, 420), 0.9, 2.15)
	var hearth := PointLight2D.new()
	Art.configure_light(hearth, Color(1.0, 0.62, 0.28), 1.85, 1.75)
	hearth.position = Vector2(168, 78)
	hearth.set_meta("base_energy", 1.85)
	hearth.set_meta("phase", 0.2)
	hearth.add_to_group("torches")
	home.add_child(hearth)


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
