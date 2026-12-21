extends Node2D
class_name DungeonGenerator

const ROOM_W := 768.0
const ROOM_H := 512.0
const DIRS := {
	"n": Vector2i(0, -1),
	"s": Vector2i(0, 1),
	"w": Vector2i(-1, 0),
	"e": Vector2i(1, 0),
}

var depth := 1
var player: Player
var hud: GameHUD
var actors: Node2D
var rooms_root: Node2D
var atmosphere_done := false
var boss_node: Enemy
var stairs_node: Stairway

func setup(p: Player, h: GameHUD) -> void:
	player = p
	hud = h
	if rooms_root == null:
		rooms_root = Node2D.new()
		rooms_root.name = "Rooms"
		rooms_root.z_index = 0
		add_child(rooms_root)
	if actors == null:
		actors = Node2D.new()
		actors.name = "Actors"
		actors.z_index = 5
		actors.y_sort_enabled = true
		add_child(actors)
	if player.get_parent() != actors:
		player.reparent(actors)
	_atmosphere()


func generate(which: int) -> void:
	if rooms_root != null and rooms_root.get_child_count() > 0:
		_wipe()
	depth = which
	_build()


func descend() -> void:
	generate(depth + 1)


func _wipe() -> void:
	boss_node = null
	stairs_node = null
	var doomed: Array = []
	for n in actors.get_children():
		if n == player:
			continue
		doomed.append(n)
	for n in doomed:
		_shut(n)
		n.queue_free()
	var rooms: Array = []
	for r in rooms_root.get_children():
		rooms.append(r)
	for r in rooms:
		_shut(r)
		r.queue_free()


func _shut(n: Node) -> void:
	n.set_physics_process(false)
	n.set_process(false)
	if n.has_method("silence"):
		n.silence()
	_zero_collision(n)
	n.visible = false


func _zero_collision(n: Node) -> void:
	if n is CollisionObject2D:
		n.collision_layer = 0
		n.collision_mask = 0
	for c in n.get_children():
		_zero_collision(c)


func _atmosphere() -> void:
	if atmosphere_done:
		return
	atmosphere_done = true
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.17, 0.15, 0.22)
	ambient.name = "AmbientDark"
	add_child(ambient)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_strength = 1.1
	env.glow_bloom = 0.22
	env.glow_hdr_threshold = 0.72
	env.set_glow_level(1, 0.75)
	env.set_glow_level(2, 0.45)
	env.set_glow_level(3, 0.25)
	world.environment = env
	add_child(world)


func _process(_delta: float) -> void:
	var t := float(Time.get_ticks_msec()) / 1000.0
	for light in get_tree().get_nodes_in_group("torches"):
		if light is PointLight2D:
			var phase := float(light.get_meta("phase", 0.0))
			var base := float(light.get_meta("base_energy", 1.0))
			light.energy = base + sin(t * 6.5 + phase) * 0.16
	if hud == null:
		return
	if boss_node and is_instance_valid(boss_node) and boss_node.alive and player:
		var near := player.global_position.distance_to(boss_node.global_position) < 560.0
		hud.reveal_boss(near)
	else:
		hud.reveal_boss(false)


func _build() -> void:
	var cols := 3
	var rows := 3
	var links := {}
	var cells: Array = []
	for y in rows:
		for x in cols:
			var c := Vector2i(x, y)
			cells.append(c)
			links[c] = []
	_carve(links, Vector2i.ZERO, cols, rows)
	var dist := _distances(links, Vector2i.ZERO)
	var boss_cell := Vector2i.ZERO
	var best := -1
	for c in cells:
		var d := int(dist.get(c, 0))
		if d > best:
			best = d
			boss_cell = c
	var secret_cell := Vector2i(-1, -1)
	var secret_deg := 99
	for c in cells:
		if c == Vector2i.ZERO or c == boss_cell:
			continue
		var deg := (links[c] as Array).size()
		if deg < secret_deg:
			secret_deg = deg
			secret_cell = c
	var added := 0
	var guard := 0
	while added < 2 and guard < 40:
		guard += 1
		var a: Vector2i = cells[randi() % cells.size()]
		var nbs := _grid_neighbors(a, cols, rows)
		if nbs.is_empty():
			continue
		var b: Vector2i = nbs[randi() % nbs.size()]
		if a == secret_cell or b == secret_cell:
			continue
		if (links[a] as Array).has(b):
			continue
		(links[a] as Array).append(b)
		(links[b] as Array).append(a)
		added += 1
	var types := {}
	for c in cells:
		types[c] = "combat"
	types[Vector2i.ZERO] = "start"
	types[boss_cell] = "boss"
	if secret_cell.x >= 0:
		types[secret_cell] = "secret"
	var pool: Array = []
	for c in cells:
		if types[c] == "combat":
			pool.append(c)
	if not pool.is_empty():
		var elite_cell = pool[randi() % pool.size()]
		types[elite_cell] = "elite"
		pool.erase(elite_cell)
	if not pool.is_empty():
		types[pool[randi() % pool.size()]] = "treasure"
	var room_by := {}
	for c in cells:
		var room := Room.new()
		room.room_type = types[c]
		room.size = Vector2(ROOM_W, ROOM_H)
		room.cell = c
		room.tint = _tint(types[c])
		room.doors = {}
		for dir in DIRS.keys():
			var nb: Vector2i = c + DIRS[dir]
			if (links[c] as Array).has(nb):
				var narrow: bool = str(types.get(c, "")) == "secret" or str(types.get(nb, "")) == "secret"
				room.doors[dir] = 64.0 if narrow else 128.0
		rooms_root.add_child(room)
		room.position = Vector2(c.x * ROOM_W, c.y * ROOM_H)
		room.build()
		room_by[c] = room
	var start_room: Room = room_by[Vector2i.ZERO]
	player.global_position = start_room.center()
	player.snap_camera()
	if depth > 1:
		player.heal(12.0)
	_populate(room_by)
	hud.set_depth(depth)
	hud.reveal_boss(false)
	if depth == 1:
		_hint(start_room)


func _populate(room_by: Dictionary) -> void:
	for room in room_by.values():
		match room.room_type:
			"start":
				var chest := _chest(room, -1)
				chest.global_position = room.center() + Vector2(150, 70)
			"combat":
				for _i in _enemy_count():
					_spawn_enemy(_random_enemy(), room, false)
				if randf() < 0.38:
					_chest(room, 0)
			"elite":
				var big := "brute" if depth >= 4 else "demon"
				_spawn_enemy(big, room, true)
				_spawn_enemy(_random_enemy(), room, false)
				_chest(room, 1)
			"treasure":
				_chest(room, 1)
				_chest(room, 2)
			"secret":
				_chest(room, 3)
			"boss":
				_spawn_boss(room)
				_spawn_stairs(room)


func _enemy_count() -> int:
	return 2 + mini(depth - 1, 3)


func _random_enemy() -> String:
	var pool: Array = ["skeleton", "skeleton"]
	if depth >= 2:
		pool.append("archer")
	if depth >= 3:
		pool.append("demon")
	if depth >= 4:
		pool.append("mage")
	if depth >= 5:
		pool.append("brute")
	return pool[randi() % pool.size()]


func _spawn_enemy(kind: String, room: Room, elite: bool) -> void:
	var path := "res://scenes/enemies/%s.tscn" % kind
	if not ResourceLoader.exists(path):
		return
	var enemy = load(path).instantiate()
	enemy.floor_index = depth
	enemy.elite = elite
	actors.add_child(enemy)
	enemy.global_position = room.random_point(130.0)


func _spawn_boss(room: Room) -> void:
	var boss = load("res://scenes/enemies/boss.tscn").instantiate()
	boss.floor_index = depth
	actors.add_child(boss)
	boss.global_position = room.center() + Vector2(0, -30)
	boss_node = boss
	boss.health_changed.connect(hud.on_boss_health)
	boss.died.connect(_on_boss_died)
	hud.on_boss_health(boss.health, boss.max_health)
	hud.set_boss_name(boss.display_name)


func _spawn_stairs(room: Room) -> void:
	var stairs := Stairway.new()
	stairs.setup(self)
	actors.add_child(stairs)
	stairs.global_position = room.center() + Vector2(0, 130)
	stairs_node = stairs


func _chest(room: Room, luck: int) -> TreasureChest:
	var chest := TreasureChest.new()
	chest.setup(depth, luck)
	actors.add_child(chest)
	chest.global_position = room.random_point(140.0)
	return chest


func _on_boss_died() -> void:
	if stairs_node and is_instance_valid(stairs_node):
		stairs_node.unlock()
	if hud:
		hud.toast("The stairway opens")
		hud.reveal_boss(false)
	boss_node = null


func _hint(room: Room) -> void:
	var label := Label.new()
	label.text = "WASD move    Mouse aim\nLMB quick   RMB heavy   Space dodge\nE interact   1 2 3 weapons   Q item\nR switch item   T talisman   G drop   Esc pause"
	label.position = Vector2(78, 58)
	label.z_index = 4
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78, 0.92))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	room.add_child(label)


func _tint(kind: String) -> Color:
	match kind:
		"start":
			return Color(1.04, 0.99, 0.9)
		"elite":
			return Color(1.05, 0.8, 0.78)
		"treasure":
			return Color(1.08, 1.02, 0.78)
		"secret":
			return Color(0.75, 0.82, 1.08)
		"boss":
			return Color(1.08, 0.7, 0.66)
		_:
			return Color(0.9, 0.88, 0.98)


func _carve(links: Dictionary, start: Vector2i, cols: int, rows: int) -> void:
	var visited := {start: true}
	var stack: Array = [start]
	while not stack.is_empty():
		var current: Vector2i = stack[stack.size() - 1]
		var options: Array = []
		for n in _grid_neighbors(current, cols, rows):
			if not visited.has(n):
				options.append(n)
		if options.is_empty():
			stack.pop_back()
		else:
			var nxt: Vector2i = options[randi() % options.size()]
			visited[nxt] = true
			(links[current] as Array).append(nxt)
			(links[nxt] as Array).append(current)
			stack.append(nxt)


func _grid_neighbors(c: Vector2i, cols: int, rows: int) -> Array:
	var out: Array = []
	for d in DIRS.values():
		var n: Vector2i = c + d
		if n.x >= 0 and n.y >= 0 and n.x < cols and n.y < rows:
			out.append(n)
	return out


func _distances(links: Dictionary, start: Vector2i) -> Dictionary:
	var dist := {start: 0}
	var q: Array = [start]
	var i := 0
	while i < q.size():
		var current: Vector2i = q[i]
		i += 1
		for n in links[current]:
			if not dist.has(n):
				dist[n] = int(dist[current]) + 1
				q.append(n)
	return dist
