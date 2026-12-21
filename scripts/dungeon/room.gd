extends Node2D
class_name Room

var room_type := "combat"
var size := Vector2(768, 512)
var doors: Dictionary = {}
var tint := Color.WHITE
var cell := Vector2i.ZERO
var wall_t := 32.0
var wall_body: StaticBody2D
var floor_tex: Texture2D
var wall_tex: Texture2D

func build() -> void:
	if ResourceLoader.exists("res://assets/sprites/floor.png"):
		floor_tex = load("res://assets/sprites/floor.png")
	if ResourceLoader.exists("res://assets/sprites/wall.png"):
		wall_tex = load("res://assets/sprites/wall.png")
	_paint_floor()
	_make_walls()
	_decor()
	_torches()


func center() -> Vector2:
	return global_position + size * 0.5


func random_point(margin: float) -> Vector2:
	return global_position + Vector2(
		randf_range(margin, size.x - margin),
		randf_range(margin, size.y - margin)
	)


func _paint_floor() -> void:
	var root := Node2D.new()
	root.modulate = tint
	root.z_index = 0
	add_child(root)
	if floor_tex == null:
		var fill := ColorRect.new()
		fill.size = size
		fill.color = Color(0.12, 0.11, 0.14)
		root.add_child(fill)
		return
	var step := 128.0
	var y := 0.0
	while y < size.y - 0.5:
		var x := 0.0
		while x < size.x - 0.5:
			var sprite := Sprite2D.new()
			sprite.texture = floor_tex
			sprite.centered = false
			sprite.position = Vector2(x, y)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			root.add_child(sprite)
			x += step
		y += step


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
	if wall_tex == null:
		var fill := ColorRect.new()
		fill.position = rect.position
		fill.size = rect.size
		fill.color = Color(0.28, 0.26, 0.32)
		fill.z_index = 1
		add_child(fill)
		return
	var step := 32.0
	var y := rect.position.y
	while y < rect.position.y + rect.size.y - 0.5:
		var x := rect.position.x
		var th := minf(step, rect.position.y + rect.size.y - y)
		while x < rect.position.x + rect.size.x - 0.5:
			var tw := minf(step, rect.position.x + rect.size.x - x)
			var sprite := Sprite2D.new()
			sprite.texture = wall_tex
			sprite.centered = false
			sprite.position = Vector2(x, y)
			sprite.z_index = 1
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, tw * 2.0, th * 2.0)
			sprite.scale = Vector2(0.5, 0.5)
			add_child(sprite)
			x += step
		y += step


func _decor() -> void:
	var count := 4 + randi() % 4
	if room_type == "boss":
		count += 3
	if room_type == "secret":
		count += 2
	for _i in count:
		var p := Vector2(randf_range(100, size.x - 100), randf_range(100, size.y - 100))
		if p.distance_to(size * 0.5) < 90.0:
			continue
		if _near_door(p):
			continue
		if randf() < 0.22 and room_type != "start":
			_pillar(p)
		else:
			var file := "bones.png" if randf() < 0.55 else "rubble.png"
			var sprite := Sprite2D.new()
			Art.apply(sprite, "res://assets/sprites/%s" % file, 34.0, Color(0.7, 0.65, 0.6), true)
			sprite.position = p
			sprite.z_index = 2
			sprite.rotation = randf_range(0, TAU)
			add_child(sprite)


func _near_door(p: Vector2) -> bool:
	for dir in doors.keys():
		if p.distance_to(_door_anchor(dir)) < 70.0:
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
	var sprite := Sprite2D.new()
	Art.apply(sprite, "res://assets/sprites/pillar.png", 54.0, Color(0.5, 0.5, 0.55), true)
	sprite.position = p
	sprite.z_index = 2
	add_child(sprite)
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = p
	wall_body.add_child(col)


func _torches() -> void:
	var pts := [
		Vector2(86, 86),
		Vector2(size.x - 86, 86),
		Vector2(86, size.y - 86),
		Vector2(size.x - 86, size.y - 86),
	]
	pts.shuffle()
	var n := 2
	var col := Color(1.0, 0.68, 0.32)
	var energy := 1.15
	match room_type:
		"start":
			n = 3
			col = Color(1.0, 0.76, 0.42)
		"boss":
			n = 4
			col = Color(1.0, 0.42, 0.25)
			energy = 1.25
		"secret":
			n = 2
			col = Color(0.55, 0.68, 1.1)
			energy = 0.75
		"treasure":
			n = 3
			col = Color(1.0, 0.8, 0.45)
	for i in n:
		_torch(pts[i], col, energy)


func _torch(local_pos: Vector2, color: Color, energy: float) -> void:
	var holder := Node2D.new()
	holder.position = local_pos
	holder.z_index = 3
	add_child(holder)
	var sprite := Sprite2D.new()
	Art.apply(sprite, "res://assets/sprites/torch.png", 44.0, color, true)
	sprite.position = Vector2(0, -6)
	holder.add_child(sprite)
	var light := PointLight2D.new()
	if ResourceLoader.exists("res://assets/sprites/light.png"):
		light.texture = load("res://assets/sprites/light.png")
	light.texture_scale = 2.35
	light.color = color
	light.energy = energy
	light.shadow_enabled = false
	light.set_meta("base_energy", energy)
	light.set_meta("phase", randf() * TAU)
	light.add_to_group("torches")
	holder.add_child(light)
