extends Node2D
class_name DungeonGenerator

const ROOM_W := 560.0
const ROOM_H := 380.0
const DIRS := {
	"n": Vector2i(0, -1),
	"s": Vector2i(0, 1),
	"w": Vector2i(-1, 0),
	"e": Vector2i(1, 0),
}

var depth := 1
var mood := "dark"
var player: Player
var hud: GameHUD
var actors: Node2D
var rooms_root: Node2D
var atmosphere_done := false
var ambient: CanvasModulate
var boss_node: Enemy
var stairs_node: Stairway
var room_by: Dictionary = {}
var links: Dictionary = {}
var in_lobby := false
var traveling := false
var world := "crypt"
var world_layer := 0
var world_index := 0
var unlocked := 0
var debug_worlds := false
var campaign_snap: Dictionary = {}
var run_open := true
var accept_saves := false
var cleared: Array[bool] = [false, false, false, false]
var chest_rooms: Array[Vector2i] = []
var fx: WorldFx
var needs_lever := false
var lever_open := false

const WORLD_LEN := 15
const WORLD_IDS: Array[String] = ["crypt", "tombs", "basements", "pit"]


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
	if not player.inventory_changed.is_connected(_save_kit):
		player.inventory_changed.connect(_save_kit)
	if not player.diamonds_changed.is_connected(_save_kit_gems):
		player.diamonds_changed.connect(_save_kit_gems)
	_atmosphere()


func generate(which: int) -> void:
	in_lobby = false
	if rooms_root != null and rooms_root.get_child_count() > 0:
		_wipe()
	depth = which
	_build()


func descend() -> void:
	generate(depth + 1)


func is_boss_floor() -> bool:
	return depth > 0 and depth % 5 == 0


func _wipe() -> void:
	boss_node = null
	stairs_node = null
	room_by.clear()
	links.clear()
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
	var ambient_node := CanvasModulate.new()
	ambient_node.color = Color(0.16, 0.145, 0.2)
	ambient_node.name = "AmbientDark"
	ambient = ambient_node
	add_child(ambient_node)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 0.95
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 0.78
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 0.35)
	env.set_glow_level(3, 0.16)
	world.environment = env
	add_child(world)


func _process(_delta: float) -> void:
	var t := float(Time.get_ticks_msec()) / 1000.0
	for light in get_tree().get_nodes_in_group("torches"):
		if light is PointLight2D:
			var phase := float(light.get_meta("phase", 0.0))
			var base := float(light.get_meta("base_energy", 1.0))
			light.energy = base + sin(t * 5.5 + phase) * 0.08
	for flame in get_tree().get_nodes_in_group("flames"):
		if flame is Node2D:
			var phase := float(flame.get_meta("phase", 0.0))
			var s := 1.0 + sin(t * 8.0 + phase) * 0.1
			flame.scale = Vector2(0.92 + s * 0.08, s)
	if hud == null:
		return
	if boss_node and is_instance_valid(boss_node) and boss_node.alive and player:
		var near := player.global_position.distance_to(boss_node.global_position) < 420.0
		hud.reveal_boss(near)
	else:
		hud.reveal_boss(false)


func _build() -> void:
	sync_world()
	chest_rooms.clear()
	needs_lever = false
	lever_open = false
	_roll_mood()
	_apply_mood()
	Sfx.set_world(world)
	var cols := 2
	var rows := 2
	links = {}
	room_by = {}
	var cells: Array = []
	for y in rows:
		for x in cols:
			var c := Vector2i(x, y)
			cells.append(c)
			links[c] = []
	_carve(links, Vector2i.ZERO, cols, rows)
	var dist := _distances(links, Vector2i.ZERO)
	var far := Vector2i.ZERO
	var best := -1
	for c in cells:
		var d := int(dist.get(c, 0))
		if d > best:
			best = d
			far = c
	var added := 0
	var guard := 0
	while added < 1 and guard < 20:
		guard += 1
		var a: Vector2i = cells[randi() % cells.size()]
		var nbs := _grid_neighbors(a, cols, rows)
		if nbs.is_empty():
			continue
		var b: Vector2i = nbs[randi() % nbs.size()]
		if (links[a] as Array).has(b):
			continue
		(links[a] as Array).append(b)
		(links[b] as Array).append(a)
		added += 1
	var types := {}
	for c in cells:
		types[c] = "combat"
	types[Vector2i.ZERO] = "start"
	types[far] = "boss" if is_boss_floor() else "exit"
	var rest: Array = []
	for c in cells:
		if str(types[c]) == "combat":
			rest.append(c)
	if not rest.is_empty():
		var special: Vector2i = rest[0] as Vector2i
		if depth > 1 and depth % 2 == 0:
			types[special] = "treasure"
		elif depth >= 5 and depth % 2 == 1:
			types[special] = "elite"
	for c in cells:
		var room := Room.new()
		room.room_type = str(types[c])
		room.size = Vector2(ROOM_W, ROOM_H)
		room.cell = c
		room.world_id = world
		room.tint = _mood_tint(_tint(room.room_type))
		room.doors = {}
		for dir in DIRS.keys():
			var nb: Vector2i = c + DIRS[dir]
			if (links[c] as Array).has(nb):
				room.doors[dir] = 96.0
		rooms_root.add_child(room)
		room.position = Vector2(c.x * ROOM_W, c.y * ROOM_H)
		room.build()
		_lift_sorted(room)
		room_by[c] = room
	var start_room: Room = room_by[Vector2i.ZERO]
	player.global_position = start_room.center()
	player.snap_camera()
	_mark_spawn(start_room)
	if is_boss_floor():
		player.heal(player.max_health)
	elif depth > 1:
		player.heal(10.0)
	_populate(room_by)
	_ensure_chest()
	_place_contraptions()
	_paint_sigils()
	hud.set_depth(depth, world_title())
	hud.reveal_boss(false)
	Sfx.set_tension(is_boss_floor())
	if depth == 1 and hud:
		hud.toast(_world_line())
	_sync_fx()
	if player:
		player._sync_held()
	if depth > 1:
		Sfx.world("descend", player.global_position, 0.0, 1.0)
		Sfx.world("level", player.global_position, 0.0, 1.0)
	if not is_boss_floor() and stairs_node:
		_try_open_stairs(false)


func _populate(built: Dictionary) -> void:
	for c in built.keys():
		var room: Room = built[c]
		match room.room_type:
			"start":
				if depth == 1:
					var chest := _chest(room, 0)
					chest.global_position = room.center() + Vector2(90, 40)
			"combat":
				for _i in _enemy_count():
					_spawn_enemy(_random_enemy(), room, false)
			"elite":
				var big := "demon"
				var threat := threat_level()
				if threat >= 28:
					big = "colossus"
				elif threat >= 22:
					big = "revenant"
				elif threat >= 16:
					big = "knight"
				elif threat >= 12:
					big = "brute"
				_spawn_enemy(big, room, true)
				if depth < 10:
					_spawn_enemy(_random_enemy(), room, false)
			"treasure":
				_chest(room, 2)
			"boss":
				_spawn_boss(room)
				_spawn_stairs(room, true)
			"exit":
				_spawn_stairs(room, false)


func _enemy_count() -> int:
	if world_index >= 2:
		return 3
	return 2


func _random_enemy() -> String:
	var rank := threat_level()
	var pool: Array[String] = ["skeleton"]
	if rank < 12:
		pool.append("skeleton")
	if rank >= 3:
		pool.append("archer")
	if rank >= 5:
		pool.append("crawler")
		pool.append("demon")
	if rank >= 6:
		pool.append("mage")
	if rank >= 8:
		pool.append("brute")
	if rank >= 9:
		pool.append("wraith")
	if rank >= 11:
		pool.append("imp")
	if rank >= 12:
		pool.append("knight")
	if rank >= 13:
		pool.append("sentinel")
	if rank >= 15:
		pool.append("hexer")
	if rank >= 18:
		pool.append("revenant")
	if rank >= 20:
		pool.append("lurker")
	if rank >= 22:
		pool.append("colossus")
	if world == "tombs":
		pool.append("crawler")
		pool.append("wraith")
	elif world == "basements":
		pool.append("brute")
		pool.append("knight")
	elif world == "pit":
		pool.append("knight")
		pool.append("lurker")
		if rank >= 12:
			pool.append("brute")
	var pick: int = randi() % pool.size()
	return pool[pick]


func _roll_variant() -> String:
	var options: Array[String] = ["normal"]
	if depth >= 5:
		options.append("swift")
	if depth >= 8:
		options.append("brutal")
	if depth >= 11:
		options.append("warded")
	if depth >= 14:
		options.append("hexed")
	if options.size() == 1 or randf() < 0.22:
		return "normal"
	var pick: int = randi() % options.size()
	return options[pick]


func _spawn_enemy(kind: String, room: Room, elite: bool) -> void:
	var enemy := Enemy.new()
	enemy.archetype = kind
	enemy.variant_id = _roll_variant()
	enemy.floor_index = threat_level()
	enemy.elite = elite
	actors.add_child(enemy)
	enemy.global_position = room.random_point(96.0)
	enemy.died.connect(_on_minion_died)


func _spawn_boss(room: Room) -> void:
	var boss := BossEnemy.new()
	boss.floor_index = threat_level()
	actors.add_child(boss)
	boss.global_position = room.center() + Vector2(0, -16)
	boss_node = boss
	boss.health_changed.connect(hud.on_boss_health)
	boss.died.connect(_on_boss_died)
	hud.on_boss_health(boss.health, boss.max_health)
	hud.set_boss_name(boss.display_name)
	Sfx.world("roar", boss.global_position, -1.0, 0.66)


func _spawn_stairs(room: Room, boss_floor: bool) -> void:
	var stairs := Stairway.new()
	stairs.locked_reason = "Sealed — clear the level"
	if boss_floor and boss_node != null:
		stairs.locked_reason = "Sealed — kill the " + boss_node.display_name
	stairs.setup(self)
	actors.add_child(stairs)
	stairs.global_position = room.center() + Vector2(0, 70)
	stairs_node = stairs


func _mark_spawn(room: Room) -> void:
	var mark := Node2D.new()
	mark.name = "SpawnMark"
	mark.z_index = 1
	room.add_child(mark)
	mark.global_position = room.center()
	var ring := Color(0.86, 0.68, 0.32, 0.95)
	var core := Color(0.95, 0.84, 0.5, 0.75)
	var gem := Color(0.96, 0.84, 0.48, 0.92)
	var glow := Color(1.0, 0.82, 0.46)
	if world == "tombs":
		ring = Color(0.9, 0.7, 0.32, 0.95)
		core = Color(0.95, 0.78, 0.4, 0.75)
		gem = Color(0.95, 0.72, 0.28, 0.92)
		glow = Color(1.0, 0.72, 0.32)
	elif world == "basements":
		ring = Color(0.42, 0.72, 0.5, 0.95)
		core = Color(0.55, 0.86, 0.62, 0.75)
		gem = Color(0.45, 0.8, 0.55, 0.92)
		glow = Color(0.45, 0.9, 0.55)
	elif world == "pit":
		ring = Color(0.45, 0.58, 0.72, 0.95)
		core = Color(0.62, 0.74, 0.86, 0.75)
		gem = Color(0.55, 0.68, 0.8, 0.92)
		glow = Color(0.5, 0.7, 0.95)
	mark.add_child(_circle_line(22.0, ring, 2.0))
	mark.add_child(_circle_line(9.0, core, 1.4))
	var diamond := Line2D.new()
	diamond.width = 1.6
	diamond.default_color = gem
	diamond.closed = true
	diamond.joint_mode = Line2D.LINE_JOINT_ROUND
	diamond.points = PackedVector2Array([
		Vector2(0, -15), Vector2(15, 0), Vector2(0, 15), Vector2(-15, 0)
	])
	mark.add_child(diamond)
	var light := PointLight2D.new()
	Art.configure_light(light, glow, 0.48, 0.7)
	light.set_meta("base_energy", 0.48)
	light.set_meta("phase", 0.6)
	light.add_to_group("torches")
	mark.add_child(light)
	Vfx.pulse(room.get_tree().current_scene, room.center(), Color(1.0, 0.82, 0.42), 0.72)


func _circle_line(radius: float, color: Color, width: float) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.closed = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var pts := PackedVector2Array()
	for i in 18:
		var ang: float = TAU * float(i) / 18.0
		pts.append(Vector2.from_angle(ang) * radius)
	line.points = pts
	return line


func _chest(room: Room, luck: int) -> TreasureChest:
	var chest := TreasureChest.new()
	var bonus: int = luck
	if mood == "rich":
		bonus += 2
	chest.setup(depth, bonus, world_index)
	actors.add_child(chest)
	chest.global_position = room.random_point(90.0)
	chest_rooms.append(room.cell)
	return chest


func _ensure_chest() -> void:
	if not chest_rooms.is_empty():
		return
	var start_room: Room = room_by.get(Vector2i.ZERO, null)
	if start_room == null:
		return
	var chest := _chest(start_room, 0)
	chest.global_position = start_room.center() + Vector2(-78, 28)


func _on_boss_died() -> void:
	boss_node = null
	if hud:
		hud.reveal_boss(false)
	if depth >= WORLD_LEN:
		finish_world()
	else:
		travel_to_lobby()


func travel_to_lobby() -> void:
	if traveling:
		return
	traveling = true
	if player and player.has_method("begin_travel"):
		player.begin_travel()
	if player:
		Sfx.world("descend", player.global_position, -4.0, 0.68)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.72, 0.98, _arrive_lobby, _opened_hearth)
	else:
		_arrive_lobby()
		_opened_hearth()


func _opened_hearth() -> void:
	if hud:
		hud.toast("The hearth is open")
	_finish_travel()


func _finish_travel() -> void:
	traveling = false
	if player and player.has_method("end_travel"):
		player.end_travel()


func enter_lobby() -> void:
	_arrive_lobby()


func _arrive_lobby() -> void:
	in_lobby = true
	sync_world()
	Sfx.set_world(world)
	Sfx.set_tension(false)
	_wipe()
	_apply_mood()
	if ambient:
		ambient.color = _hall_ambient()
	_build_lobby()
	_sync_fx()
	if hud:
		hud.reveal_boss(false)
		hud.set_hall(world_title())
	if player:
		Sfx.world("level", player.global_position, -6.0, 0.82)
		Sfx.world("unlock", player.global_position, -8.0, 0.74)
	accept_saves = true
	Campaign.save_run(self, player)


func leave_lobby() -> void:
	if traveling:
		return
	traveling = true
	if player and player.has_method("begin_travel"):
		player.begin_travel()
	if player:
		Sfx.world("descend", player.global_position, -5.0, 0.9)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.5, 0.72, _depart_lobby, _finish_travel)
	else:
		_depart_lobby()
		_finish_travel()


func _depart_lobby() -> void:
	in_lobby = false
	var next: int = depth + 1
	generate(next)


func _build_lobby() -> void:
	var hall_size := Vector2(700, 460)
	var yard_size := Vector2(480, 460)
	var hall := Room.new()
	hall.room_type = "lobby"
	hall.size = hall_size
	hall.cell = Vector2i.ZERO
	hall.tint = Color(1, 0.97, 0.9)
	hall.doors = {"e": 96.0}
	hall.world_id = world
	var yard := Room.new()
	yard.room_type = "training"
	yard.size = yard_size
	yard.cell = Vector2i(1, 0)
	yard.tint = Color(1, 0.97, 0.9)
	yard.doors = {"w": 96.0}
	yard.world_id = world
	_crypt_skirt(Vector2(hall_size.x + yard_size.x, hall_size.y))
	rooms_root.add_child(hall)
	hall.position = Vector2.ZERO
	hall.build()
	rooms_root.add_child(yard)
	yard.position = Vector2(hall_size.x, 0)
	yard.build()
	_lift_sorted(hall)
	_lift_sorted(yard)
	room_by[Vector2i.ZERO] = hall
	room_by[Vector2i(1, 0)] = yard
	player.global_position = hall.global_position + Vector2(340, 360)
	player.snap_camera()
	player._sync_held()
	if hud:
		hud.set_hall(world_title())
	var keeper := Shopkeeper.new()
	keeper.setup(hud)
	actors.add_child(keeper)
	keeper.global_position = hall.global_position + Vector2(578, 140)
	var oath := Oathkeeper.new()
	oath.setup(hud, true)
	actors.add_child(oath)
	oath.global_position = hall.global_position + Vector2(624, 358)
	var board := WorldBoard.new()
	board.setup(hud)
	actors.add_child(board)
	board.global_position = hall.global_position + Vector2(430, 96)
	var door := HearthDoor.new()
	door.setup(self)
	actors.add_child(door)
	door.global_position = hall.global_position + Vector2(350, hall_size.y - 26.0)
	var spots: Array[Vector2] = [Vector2(150, 310), Vector2(250, 360), Vector2(320, 110)]
	var colors: Array[Color] = [Color(0.46, 0.48, 0.54), Color(0.52, 0.42, 0.34), Color(0.4, 0.46, 0.4)]
	for i in 3:
		var guest := HearthGuest.new()
		guest.setup(colors[i], hall.global_position + spots[i])
		actors.add_child(guest)
		guest.global_position = hall.global_position + spots[i]
	var posts: Array[Vector2] = [Vector2(150, 130), Vector2(150, 250), Vector2(300, 190)]
	for spot in posts:
		var dummy := TrainingDummy.new()
		actors.add_child(dummy)
		dummy.global_position = yard.global_position + spot


func player_in_training() -> bool:
	if not in_lobby or player == null:
		return false
	var room: Room = room_at(player.global_position)
	if room != null and room.room_type == "training":
		return true
	var hall: Room = room_by.get(Vector2i.ZERO, null)
	if hall == null or hall.room_type != "lobby":
		return false
	var local: Vector2 = player.global_position - hall.global_position
	return local.x > hall.size.x - hall.wall_t - 6.0 and local.y > 170.0 and local.y < 292.0


func _paint_sigils() -> void:
	for key in room_by.keys():
		var cell: Vector2i = key
		var room: Room = room_by[cell]
		if room == null:
			continue
		if room.room_type == "lobby" or room.room_type == "training":
			continue
		for dir in room.doors.keys():
			var dir_name := str(dir)
			if not DIRS.has(dir_name):
				continue
			var step: Vector2i = DIRS[dir_name]
			var nb: Vector2i = cell + step
			if not room_by.has(nb):
				continue
			var other: Room = room_by[nb]
			var has_chest := chest_rooms.has(nb)
			var kind := ""
			if other.room_type == "exit" or other.room_type == "boss":
				kind = "stairs"
			elif other.room_type == "elite":
				kind = "elite"
			elif has_chest or other.room_type == "treasure":
				kind = "chest"
			elif other.room_type == "combat":
				kind = "foes"
			if kind == "":
				continue
			var local: Vector2 = room.doorway_center(dir_name) - room.global_position
			room.add_sigil(local, kind)


func _lift_sorted(root: Node) -> void:
	var pending: Array[Node2D] = []
	_gather_sorted(root, pending)
	for node in pending:
		var parked: Vector2 = node.global_position
		var parent := node.get_parent()
		if parent:
			parent.remove_child(node)
		actors.add_child(node)
		node.global_position = parked
		node.z_index = 0
		node.z_as_relative = true


func _gather_sorted(n: Node, out: Array[Node2D]) -> void:
	for c in n.get_children():
		if c.is_in_group("sort_props") and c is Node2D:
			out.append(c as Node2D)
		else:
			_gather_sorted(c, out)


func _crypt_skirt(room_size: Vector2) -> void:
	var skirt := Node2D.new()
	skirt.name = "CryptOutside"
	skirt.z_index = -8
	rooms_root.add_child(skirt)
	var pad := 700.0
	var origin := Vector2(-pad, -pad)
	var wide := room_size.x + pad * 2.0
	var tall := room_size.y + pad * 2.0
	var base := ColorRect.new()
	base.position = origin
	base.size = Vector2(wide, tall)
	var base_col := Color(0.045, 0.04, 0.05)
	var alt_col := Color(0.07, 0.064, 0.078)
	if world == "tombs":
		base_col = Color(0.11, 0.07, 0.04)
		alt_col = Color(0.15, 0.1, 0.05)
	elif world == "basements":
		base_col = Color(0.035, 0.055, 0.045)
		alt_col = Color(0.05, 0.08, 0.06)
	elif world == "pit":
		base_col = Color(0.03, 0.04, 0.05)
		alt_col = Color(0.05, 0.06, 0.08)
	base.color = base_col
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skirt.add_child(base)
	var step := 96.0
	var y := origin.y
	var row := 0
	while y < origin.y + tall - 1.0:
		var x := origin.x
		var col := 0
		while x < origin.x + wide - 1.0:
			if (row + col) % 2 == 0:
				var tile := ColorRect.new()
				tile.position = Vector2(x + 3.0, y + 3.0)
				tile.size = Vector2(step - 6.0, step - 6.0)
				tile.color = alt_col
				tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
				skirt.add_child(tile)
			x += step
			col += 1
		y += step
		row += 1


func _on_minion_died() -> void:
	if is_boss_floor():
		return
	_try_open_stairs(true)


func throw_lever() -> void:
	lever_open = true
	if hud:
		hud.toast("The lever clacks")
	_try_open_stairs(false)


func _try_open_stairs(from_kill: bool) -> void:
	if is_boss_floor() or stairs_node == null or not is_instance_valid(stairs_node):
		return
	if stairs_node.unlocked:
		return
	if needs_lever and not lever_open:
		stairs_node.locked_reason = "Sealed — throw the lever"
		if from_kill and _living_count() <= 0 and hud:
			hud.toast("A lever still seals the stairs")
		return
	if _living_count() > 0:
		stairs_node.locked_reason = "Sealed — clear the level"
		return
	stairs_node.unlock()
	if hud:
		hud.toast("The stairway opens")


func _place_contraptions() -> void:
	if is_boss_floor():
		return
	var rooms: Array = _side_rooms()
	if rooms.is_empty():
		return
	var mine_kind := "bone"
	var trap_kind := "ribs"
	if world == "tombs":
		mine_kind = "scarab"
		trap_kind = "geyser"
	elif world == "basements":
		mine_kind = "valve"
		trap_kind = "steam"
	elif world == "pit":
		mine_kind = "snare"
		trap_kind = "drip"
	var mine_n: int = 1 + world_index
	for i in mine_n:
		var mine_room: Room = rooms[i % rooms.size()] as Room
		_hazard(mine_kind, mine_room)
	var trap_n := 1
	if world_index >= 2:
		trap_n = 2
	if depth > 1:
		for j in trap_n:
			var trap_room: Room = rooms[(j + 1) % rooms.size()] as Room
			_hazard(trap_kind, trap_room)
	if depth % 3 == 2:
		_place_lever(rooms)


func _side_rooms() -> Array:
	var rooms: Array = []
	for key in room_by.keys():
		var room: Room = room_by[key] as Room
		if room.room_type == "start":
			continue
		rooms.append(room)
	return rooms


func _hazard(kind: String, room: Room) -> void:
	var hazard := FloorHazard.new()
	hazard.setup(kind, _hazard_damage())
	actors.add_child(hazard)
	hazard.global_position = room.random_point(78.0)


func _hazard_damage() -> float:
	var base: Array[float] = [12.0, 16.0, 21.0, 27.0]
	var power: float = base[clampi(world_index, 0, 3)]
	return power * (1.0 + float(maxi(0, depth - 1)) * 0.03)


func _place_lever(rooms: Array) -> void:
	needs_lever = true
	var room: Room = rooms[rooms.size() - 1] as Room
	for item in rooms:
		var candidate: Room = item as Room
		if candidate.room_type != "exit":
			room = candidate
			break
	var lever := FloorLever.new()
	lever.setup(self)
	actors.add_child(lever)
	lever.global_position = room.center() + Vector2(-70, 36)
	if stairs_node:
		stairs_node.locked_reason = "Sealed — throw the lever"


func _living_count() -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node.alive and not node.is_boss:
			n += 1
	return n


func blocked(a: Vector2, b: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters2D.create(a, b)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_ray(query).is_empty()


func waypoint(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	if not blocked(from_pos, to_pos):
		return to_pos
	var a := room_at(from_pos)
	var b := room_at(to_pos)
	if a == null:
		return to_pos
	if b == null or a == b:
		var mid := a.center()
		if from_pos.distance_to(mid) > 28.0:
			return mid
		return to_pos
	var path := _room_path(a.cell, b.cell)
	if path.size() < 2:
		return b.center()
	var nxt: Vector2i = path[1] as Vector2i
	return a.door_inside(_dir_name(a.cell, nxt))


func room_at(pos: Vector2) -> Room:
	var best: Room = null
	var best_d := 999999.0
	for room in room_by.values():
		if room == null:
			continue
		var local: Vector2 = pos - room.global_position
		if local.x >= -8.0 and local.y >= -8.0 and local.x <= room.size.x + 8.0 and local.y <= room.size.y + 8.0:
			return room
		var d := pos.distance_to(room.center())
		if d < best_d:
			best_d = d
			best = room
	return best


func _room_path(start: Vector2i, goal: Vector2i) -> Array:
	var q: Array = [start]
	var prev := {start: start}
	var i := 0
	while i < q.size():
		var cur: Vector2i = q[i]
		i += 1
		if cur == goal:
			break
		for n in links.get(cur, []):
			var nv: Vector2i = n
			if not prev.has(nv):
				prev[nv] = cur
				q.append(nv)
	if not prev.has(goal):
		return [start]
	var path: Array = [goal]
	var walk: Vector2i = goal
	var guard := 0
	while walk != start and guard < 12:
		walk = prev[walk] as Vector2i
		path.append(walk)
		guard += 1
	path.reverse()
	return path


func _dir_name(a: Vector2i, b: Vector2i) -> String:
	var d: Vector2i = b - a
	if d == Vector2i(0, -1):
		return "n"
	if d == Vector2i(0, 1):
		return "s"
	if d == Vector2i(-1, 0):
		return "w"
	return "e"


func _world_key() -> String:
	return WORLD_IDS[clampi(world_index, 0, WORLD_IDS.size() - 1)]


func _world_depth() -> int:
	return 0


func threat_level() -> int:
	return maxi(1, depth) + world_index * 6


func sync_world() -> void:
	world_index = clampi(world_index, 0, WORLD_IDS.size() - 1)
	if not debug_worlds and world_index > unlocked:
		world_index = unlocked
	world = _world_key()
	world_layer = 0


func world_locked(index: int) -> bool:
	if debug_worlds:
		return false
	return index > unlocked


func toggle_debug_worlds() -> bool:
	if not debug_worlds and campaign_snap.is_empty():
		campaign_snap = _campaign_snap()
	debug_worlds = not debug_worlds
	return debug_worlds


func _campaign_snap() -> Dictionary:
	var flags: Array[bool] = [false, false, false, false]
	for i in mini(4, cleared.size()):
		flags[i] = cleared[i]
	return {
		"world": world_index,
		"unlocked": unlocked,
		"depth": depth,
		"open": run_open,
		"cleared": flags,
	}


func campaign_for_save() -> Dictionary:
	var freeze: bool = debug_worlds or (not campaign_snap.is_empty() and world_index > unlocked)
	if freeze:
		if campaign_snap.is_empty():
			campaign_snap = _campaign_snap()
		return campaign_snap
	campaign_snap = {}
	return {}


func apply_campaign(save: Dictionary) -> void:
	world_index = clampi(int(save.get("world", 0)), 0, 3)
	unlocked = clampi(int(save.get("unlocked", 0)), 0, 3)
	depth = clampi(int(save.get("depth", 0)), 0, WORLD_LEN - 1)
	var flags: Variant = save.get("cleared", [])
	if flags is Array:
		var list: Array = flags
		for i in mini(4, list.size()):
			cleared[i] = bool(list[i])
	run_open = bool(save.get("open", true))
	if depth == 0 and world_index < cleared.size() and cleared[world_index]:
		run_open = bool(save.get("open", false))
	sync_world()


func mark_world_cleared() -> void:
	if not debug_worlds:
		if world_index >= 0 and world_index < cleared.size():
			cleared[world_index] = true
		if world_index + 1 < WORLD_IDS.size():
			unlocked = maxi(unlocked, world_index + 1)
	depth = 0
	run_open = false
	if player:
		player.restock_world()
	Campaign.save_run(self, player)


func finish_world() -> void:
	if traveling:
		return
	traveling = true
	if player and player.has_method("begin_travel"):
		player.begin_travel()
	mark_world_cleared()
	if player:
		Sfx.world("level", player.global_position, -2.0, 0.84)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.72, 0.98, _arrive_lobby, _show_world_menu)
	else:
		_arrive_lobby()
		_show_world_menu()


func _show_world_menu() -> void:
	_finish_travel()
	if hud and hud.has_method("open_worlds"):
		hud.open_worlds(true)


func fail_world() -> void:
	if traveling:
		return
	traveling = true
	depth = 0
	run_open = true
	if player:
		player.revive_for_world()
		player.begin_travel()
	Campaign.save_run(self, player)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.72, 0.98, _arrive_lobby, _after_death)
	else:
		_arrive_lobby()
		_after_death()


func _after_death() -> void:
	_finish_travel()
	if hud and hud.has_method("show_world_death"):
		hud.show_world_death(world_title())


func reset_progress() -> void:
	depth = 0
	run_open = true
	if player:
		player.revive_for_world()
	Campaign.save_run(self, player)
	_arrive_lobby()


func new_campaign() -> void:
	debug_worlds = false
	campaign_snap = {}
	world_index = 0
	unlocked = 0
	depth = 0
	run_open = true
	for i in cleared.size():
		cleared[i] = false
	sync_world()
	if player:
		player.wipe_campaign()
	Campaign.wipe()
	accept_saves = true
	_arrive_lobby()


func begin_world(index: int) -> bool:
	if not in_lobby:
		return false
	if index < 0 or index >= WORLD_IDS.size() or world_locked(index):
		return false
	if index == world_index and run_open:
		return true
	world_index = index
	sync_world()
	depth = 0
	run_open = true
	if player:
		player.restock_world()
	Campaign.save_run(self, player)
	_arrive_lobby()
	return true


func _save_kit() -> void:
	if not accept_saves or player == null:
		return
	Campaign.save_kit(player)


func _save_kit_gems(_amount: int) -> void:
	_save_kit()


func _hall_ambient() -> Color:
	var col := Color(0.16, 0.145, 0.2)
	if world == "tombs":
		col = Color(0.28, 0.18, 0.1)
	elif world == "basements":
		col = Color(0.1, 0.16, 0.13)
	elif world == "pit":
		col = Color(0.08, 0.1, 0.13)
	return col.lerp(Color(0.05, 0.045, 0.06), 0.42)


func _sync_fx() -> void:
	if fx == null:
		fx = WorldFx.new()
		fx.name = "WorldFx"
		fx.z_index = 3
		add_child(fx)
	fx.setup(world, _fx_field())


func _fx_field() -> Rect2:
	if in_lobby:
		return Rect2(-30, -30, 1240, 520)
	return Rect2(-30, -30, ROOM_W * 2.0 + 60.0, ROOM_H * 2.0 + 60.0)


func world_title() -> String:
	if world == "tombs":
		return "Tombs"
	if world == "basements":
		return "Basements"
	if world == "pit":
		return "Pit"
	return "Crypt"


func _world_line() -> String:
	var line := "The Crypt. Brick, bone, and torchlight."
	if world == "tombs":
		line = "The Tombs. Sand swallows the dead."
	elif world == "basements":
		line = "The Basements. Pipes tick under the stone."
	elif world == "pit":
		line = "The Pit. Wet stone, iron, and what was locked below."
	if world_layer > 0:
		line += " Deeper than before."
	return line


func _roll_mood() -> void:
	var options: Array[String] = ["dark", "cursed", "rich"]
	var pick: int = (depth - 1) % 3
	mood = options[pick]


func _apply_mood() -> void:
	if ambient == null:
		return
	var col := Color(0.16, 0.145, 0.2)
	if world == "tombs":
		col = Color(0.24, 0.16, 0.1)
	elif world == "basements":
		col = Color(0.1, 0.15, 0.13)
	elif world == "pit":
		col = Color(0.07, 0.09, 0.12)
	if mood == "cursed":
		col = col.lerp(Color(0.18, 0.08, 0.2), 0.28)
	elif mood == "rich":
		col = col.lerp(Color(0.26, 0.18, 0.08), 0.22)
	if world_layer > 0:
		var sink := clampf(float(world_layer) * 0.16, 0.0, 0.4)
		col = col.lerp(Color(0.05, 0.04, 0.06), sink)
	ambient.color = col


func _mood_tint(base: Color) -> Color:
	if mood == "cursed":
		return base.lerp(Color(0.72, 0.58, 0.86), 0.18)
	if mood == "rich":
		return base.lerp(Color(1.0, 0.88, 0.55), 0.12)
	return base


func _tint(kind: String) -> Color:
	match kind:
		"start":
			return Color(1.02, 0.98, 0.92)
		"elite":
			return Color(1.04, 0.86, 0.84)
		"treasure":
			return Color(1.05, 1.0, 0.86)
		"exit":
			return Color(0.9, 0.92, 1.02)
		"boss":
			return Color(1.06, 0.78, 0.74)
		_:
			return Color(0.94, 0.92, 0.98)


func _carve(graph: Dictionary, start: Vector2i, cols: int, rows: int) -> void:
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
			(graph[current] as Array).append(nxt)
			(graph[nxt] as Array).append(current)
			stack.append(nxt)


func _grid_neighbors(c: Vector2i, cols: int, rows: int) -> Array:
	var out: Array = []
	for d in DIRS.values():
		var n: Vector2i = c + d
		if n.x >= 0 and n.y >= 0 and n.x < cols and n.y < rows:
			out.append(n)
	return out


func _distances(graph: Dictionary, start: Vector2i) -> Dictionary:
	var dist := {start: 0}
	var q: Array = [start]
	var i := 0
	while i < q.size():
		var current: Vector2i = q[i]
		i += 1
		for n in graph[current]:
			if not dist.has(n):
				dist[n] = int(dist[current]) + 1
				q.append(n)
	return dist
