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
		stone = Color(0.78, 0.7, 0.58)
	_rect(rect, stone, 2)
	if room_type == "lobby":
		_wainscot(rect)
	else:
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
	var pot := Polygon2D.new()
	pot.polygon = PackedVector2Array([
		Vector2(-7, -4), Vector2(7, -4), Vector2(9, 8), Vector2(-9, 8)
	])
	pot.color = Color(0.38, 0.26, 0.2)
	pot.position = p
	pot.z_index = 3
	host.add_child(pot)
	var lip := Polygon2D.new()
	lip.polygon = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(7, -4), Vector2(-7, -4)
	])
	lip.color = Color(0.52, 0.36, 0.26)
	lip.position = p
	lip.z_index = 3
	host.add_child(lip)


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
	_rect(Rect2(Vector2.ZERO, size), Color(0.34, 0.22, 0.13), 0)
	var y := 0.0
	var row := 0
	while y < size.y:
		var plank := Color(0.5, 0.32, 0.18)
		if row % 2 == 0:
			plank = Color(0.42, 0.27, 0.15)
		_rect(Rect2(0, y, size.x, 16), plank, 0)
		var seam := Color(0.24, 0.15, 0.08, 0.45)
		_rect(Rect2(0, y, size.x, 1), seam, 1)
		var x := 18.0 + float(row % 3) * 22.0
		while x < size.x - 10.0:
			_rect(Rect2(x, y + 1, 2, 14), Color(0.28, 0.17, 0.09, 0.35), 1)
			x += 86.0
		y += 16.0
		row += 1
	var rug := Rect2(size.x * 0.3, size.y * 0.4, 250, 150)
	_rect(rug, Color(0.42, 0.13, 0.12), 1)
	_rect(rug.grow(-10), Color(0.62, 0.24, 0.16), 1)
	_rect(rug.grow(-22), Color(0.48, 0.16, 0.14), 1)
	var mid := rug.position + rug.size * 0.5
	_rect(Rect2(mid.x - 14, mid.y - 14, 28, 28), Color(0.86, 0.7, 0.32), 2)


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
	_fireplace(home, Vector2(150, 78))
	_window(home, Vector2(28, 120))
	_window(home, Vector2(28, 300))
	_window(home, Vector2(size.x - 40, 120))
	_window(home, Vector2(size.x - 40, 320))
	_bed(home, Vector2(78, 390))
	_table(home, Vector2(330, 236))
	_chair(home, Vector2(312, 268), false)
	_chair(home, Vector2(468, 268), true)
	_shelf(home, Vector2(748, 188))
	_plant(home, Vector2(96, 210))
	_plant(home, Vector2(500, 430))
	_plant(home, Vector2(700, 96))
	_painting(home, Vector2(250, 48))
	_painting(home, Vector2(620, 52))
	_beam(home, 150.0)
	_beam(home, 390.0)
	_barrel(home, Vector2(720, 450))
	_basket(home, Vector2(150, 470))
	_lantern(home, Vector2(220, 70), Color(1.0, 0.72, 0.38))
	_lantern(home, Vector2(620, 150), Color(1.0, 0.78, 0.46))
	_lantern(home, Vector2(180, 360), Color(1.0, 0.7, 0.36))
	var hearth := PointLight2D.new()
	Art.configure_light(hearth, Color(1.0, 0.62, 0.28), 1.7, 2.4)
	hearth.position = Vector2(150, 90)
	hearth.set_meta("base_energy", 1.7)
	hearth.set_meta("phase", 0.2)
	hearth.add_to_group("torches")
	home.add_child(hearth)
	var wash := PointLight2D.new()
	Art.configure_light(wash, Color(1.0, 0.9, 0.72), 0.85, 3.2)
	wash.position = size * 0.5
	wash.set_meta("base_energy", 0.85)
	wash.set_meta("phase", 1.0)
	wash.add_to_group("torches")
	home.add_child(wash)


func _fireplace(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x - 78, at.y - 36, 156, 52))
	var stone := Polygon2D.new()
	stone.polygon = PackedVector2Array([
		Vector2(-80, -28), Vector2(80, -28), Vector2(80, 24), Vector2(-80, 24)
	])
	stone.color = Color(0.55, 0.5, 0.46)
	stone.position = at
	host.add_child(stone)
	var mouth := Polygon2D.new()
	mouth.polygon = PackedVector2Array([
		Vector2(-42, -12), Vector2(42, -12), Vector2(42, 16), Vector2(-42, 16)
	])
	mouth.color = Color(0.12, 0.07, 0.05)
	mouth.position = at
	mouth.z_index = 1
	host.add_child(mouth)
	var flame := Polygon2D.new()
	flame.polygon = PackedVector2Array([
		Vector2(0, -22), Vector2(16, 8), Vector2(0, 4), Vector2(-16, 8)
	])
	flame.color = Color(1.0, 0.55, 0.16)
	flame.position = at + Vector2(0, -2)
	flame.z_index = 2
	flame.set_meta("phase", 0.3)
	flame.add_to_group("flames")
	host.add_child(flame)
	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(0, -12), Vector2(7, 6), Vector2(-7, 6)
	])
	core.color = Color(1.0, 0.9, 0.55)
	core.position = at + Vector2(0, 0)
	core.z_index = 3
	host.add_child(core)
	var mantel := Polygon2D.new()
	mantel.polygon = PackedVector2Array([
		Vector2(-88, -32), Vector2(88, -32), Vector2(88, -22), Vector2(-88, -22)
	])
	mantel.color = Color(0.42, 0.26, 0.14)
	mantel.position = at
	mantel.z_index = 4
	host.add_child(mantel)


func _window(host: Node, at: Vector2) -> void:
	var glass := Polygon2D.new()
	glass.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(14, 0), Vector2(14, 64), Vector2(0, 64)
	])
	glass.color = Color(0.62, 0.78, 0.95, 0.95)
	glass.position = at
	glass.z_index = 3
	host.add_child(glass)
	var mullion := Polygon2D.new()
	mullion.polygon = PackedVector2Array([
		Vector2(6, 0), Vector2(8, 0), Vector2(8, 64), Vector2(6, 64)
	])
	mullion.color = Color(0.36, 0.24, 0.14)
	mullion.position = at
	mullion.z_index = 4
	host.add_child(mullion)
	var bar := Polygon2D.new()
	bar.polygon = PackedVector2Array([
		Vector2(0, 30), Vector2(14, 30), Vector2(14, 33), Vector2(0, 33)
	])
	bar.color = Color(0.36, 0.24, 0.14)
	bar.position = at
	bar.z_index = 4
	host.add_child(bar)
	var curtain := Polygon2D.new()
	curtain.polygon = PackedVector2Array([
		Vector2(-6, -2), Vector2(0, -2), Vector2(2, 58), Vector2(-4, 50)
	])
	curtain.color = Color(0.55, 0.18, 0.16, 0.9)
	curtain.position = at
	curtain.z_index = 5
	host.add_child(curtain)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(0.75, 0.86, 1.0), 0.7, 1.15)
	light.position = at + Vector2(8, 32)
	light.set_meta("base_energy", 0.7)
	light.set_meta("phase", at.x * 0.01)
	light.add_to_group("torches")
	host.add_child(light)


func _bed(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x, at.y, 150, 86))
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(150, 0), Vector2(150, 86), Vector2(0, 86)
	])
	frame.color = Color(0.4, 0.24, 0.14)
	frame.position = at
	host.add_child(frame)
	var sheet := Polygon2D.new()
	sheet.polygon = PackedVector2Array([
		Vector2(8, 10), Vector2(142, 10), Vector2(142, 76), Vector2(8, 76)
	])
	sheet.color = Color(0.72, 0.28, 0.24)
	sheet.position = at
	sheet.z_index = 1
	host.add_child(sheet)
	var pillow := Polygon2D.new()
	pillow.polygon = PackedVector2Array([
		Vector2(16, 16), Vector2(58, 16), Vector2(58, 36), Vector2(16, 36)
	])
	pillow.color = Color(0.92, 0.88, 0.78)
	pillow.position = at
	pillow.z_index = 2
	host.add_child(pillow)


func _table(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x, at.y, 130, 70))
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(130, 0), Vector2(130, 70), Vector2(0, 70)
	])
	top.color = Color(0.48, 0.3, 0.16)
	top.position = at
	host.add_child(top)
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(18, 8), Vector2(112, 8), Vector2(112, 62), Vector2(18, 62)
	])
	cloth.color = Color(0.58, 0.2, 0.16)
	cloth.position = at
	cloth.z_index = 1
	host.add_child(cloth)
	var bowl := Polygon2D.new()
	bowl.polygon = PackedVector2Array([
		Vector2(48, 28), Vector2(78, 28), Vector2(74, 40), Vector2(52, 40)
	])
	bowl.color = Color(0.82, 0.78, 0.7)
	bowl.position = at
	bowl.z_index = 2
	host.add_child(bowl)
	var candle := Polygon2D.new()
	candle.polygon = PackedVector2Array([
		Vector2(96, 18), Vector2(102, 18), Vector2(102, 36), Vector2(96, 36)
	])
	candle.color = Color(0.95, 0.9, 0.75)
	candle.position = at
	candle.z_index = 2
	host.add_child(candle)
	var wick := Polygon2D.new()
	wick.polygon = PackedVector2Array([
		Vector2(99, 8), Vector2(104, 18), Vector2(94, 18)
	])
	wick.color = Color(1.0, 0.72, 0.28)
	wick.position = at
	wick.z_index = 3
	host.add_child(wick)


func _chair(host: Node, at: Vector2, flip: bool) -> void:
	var dir := 1.0
	if flip:
		dir = -1.0
	var seat := Polygon2D.new()
	seat.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(26 * dir, 0), Vector2(26 * dir, 16), Vector2(0, 16)
	])
	seat.color = Color(0.38, 0.22, 0.12)
	seat.position = at
	seat.z_index = 2
	host.add_child(seat)
	var back := Polygon2D.new()
	back.polygon = PackedVector2Array([
		Vector2(0, -18), Vector2(8 * dir, -18), Vector2(8 * dir, 8), Vector2(0, 8)
	])
	back.color = Color(0.32, 0.18, 0.1)
	back.position = at
	back.z_index = 2
	host.add_child(back)


func _shelf(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x, at.y, 42, 150))
	var case := Polygon2D.new()
	case.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(42, 0), Vector2(42, 150), Vector2(0, 150)
	])
	case.color = Color(0.36, 0.22, 0.12)
	case.position = at
	host.add_child(case)
	var colors: Array[Color] = [
		Color(0.55, 0.16, 0.16), Color(0.2, 0.32, 0.55), Color(0.72, 0.58, 0.22),
		Color(0.28, 0.4, 0.28), Color(0.45, 0.22, 0.48), Color(0.7, 0.7, 0.72)
	]
	for i in colors.size():
		var book := Polygon2D.new()
		var col: int = i % 3
		var row: int = int(i / 3.0)
		book.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(8, 0), Vector2(8, 22), Vector2(0, 22)
		])
		book.color = colors[i]
		book.position = at + Vector2(8 + float(col) * 10, 14 + float(row) * 48)
		book.z_index = 1
		host.add_child(book)


func _plant(host: Node, at: Vector2) -> void:
	var pot := Polygon2D.new()
	pot.polygon = PackedVector2Array([
		Vector2(-8, 0), Vector2(8, 0), Vector2(6, 12), Vector2(-6, 12)
	])
	pot.color = Color(0.52, 0.28, 0.18)
	pot.position = at
	pot.z_index = 3
	host.add_child(pot)
	var leaf := Polygon2D.new()
	leaf.polygon = PackedVector2Array([
		Vector2(0, -22), Vector2(10, 0), Vector2(0, -4), Vector2(-10, 0)
	])
	leaf.color = Color(0.28, 0.55, 0.28)
	leaf.position = at
	leaf.z_index = 4
	host.add_child(leaf)
	var leaf2 := Polygon2D.new()
	leaf2.polygon = PackedVector2Array([
		Vector2(-8, -14), Vector2(2, -2), Vector2(-2, -2)
	])
	leaf2.color = Color(0.4, 0.68, 0.32)
	leaf2.position = at
	leaf2.z_index = 4
	host.add_child(leaf2)


func _painting(host: Node, at: Vector2) -> void:
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(54, 0), Vector2(54, 36), Vector2(0, 36)
	])
	frame.color = Color(0.45, 0.3, 0.16)
	frame.position = at
	frame.z_index = 3
	host.add_child(frame)
	var art := Polygon2D.new()
	art.polygon = PackedVector2Array([
		Vector2(4, 4), Vector2(50, 4), Vector2(50, 32), Vector2(4, 32)
	])
	art.color = Color(0.35, 0.48, 0.62)
	art.position = at
	art.z_index = 4
	host.add_child(art)
	var sun := Polygon2D.new()
	sun.polygon = PackedVector2Array([
		Vector2(14, 10), Vector2(22, 10), Vector2(22, 18), Vector2(14, 18)
	])
	sun.color = Color(0.95, 0.78, 0.32)
	sun.position = at
	sun.z_index = 5
	host.add_child(sun)


func _beam(host: Node, y: float) -> void:
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([
		Vector2(26, y), Vector2(size.x - 26, y), Vector2(size.x - 26, y + 8), Vector2(26, y + 8)
	])
	beam.color = Color(0.33, 0.2, 0.11, 0.85)
	beam.z_index = 1
	host.add_child(beam)


func _barrel(host: Node, at: Vector2) -> void:
	_solid(Rect2(at.x - 14, at.y - 16, 28, 32))
	var drum := Polygon2D.new()
	drum.polygon = PackedVector2Array([
		Vector2(-14, -16), Vector2(14, -16), Vector2(14, 16), Vector2(-14, 16)
	])
	drum.color = Color(0.42, 0.26, 0.14)
	drum.position = at
	drum.z_index = 3
	host.add_child(drum)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([
		Vector2(-14, -4), Vector2(14, -4), Vector2(14, -1), Vector2(-14, -1)
	])
	band.color = Color(0.62, 0.5, 0.28)
	band.position = at
	band.z_index = 4
	host.add_child(band)


func _basket(host: Node, at: Vector2) -> void:
	var basket := Polygon2D.new()
	basket.polygon = PackedVector2Array([
		Vector2(-12, -4), Vector2(12, -4), Vector2(10, 10), Vector2(-10, 10)
	])
	basket.color = Color(0.62, 0.46, 0.24)
	basket.position = at
	basket.z_index = 3
	host.add_child(basket)


func _lantern(host: Node, at: Vector2, color: Color) -> void:
	var hook := Polygon2D.new()
	hook.polygon = PackedVector2Array([
		Vector2(-1, -16), Vector2(1, -16), Vector2(1, 0), Vector2(-1, 0)
	])
	hook.color = Color(0.3, 0.22, 0.14)
	hook.position = at
	hook.z_index = 4
	host.add_child(hook)
	var box := Polygon2D.new()
	box.polygon = PackedVector2Array([
		Vector2(-7, 0), Vector2(7, 0), Vector2(6, 14), Vector2(-6, 14)
	])
	box.color = color
	box.position = at
	box.z_index = 5
	host.add_child(box)
	var light := PointLight2D.new()
	Art.configure_light(light, color, 1.05, 1.25)
	light.position = at + Vector2(0, 8)
	light.set_meta("base_energy", 1.05)
	light.set_meta("phase", at.x * 0.02)
	light.add_to_group("torches")
	host.add_child(light)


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
