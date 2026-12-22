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
var puzzle := "none"
var puzzle_need := 0
var puzzle_have := 0
var puzzle_hint := "clear the level"
var rune_next := 0
var bars: Array = []
var grid_size := Vector2i(2, 2)
var in_finale := false
var finale_open := false
var finale_done := false
var death_from_heart := false
var death_resume := 1
var wares: Array = []
var ware_sold: Array[bool] = [false, false, false]
var net_guest := false
var net_sigils := false
var card_id := ""
var pending_cards := false
var cards_then_worlds := false
var offered: Array[String] = []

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
	if hud and hud.get("floor_map") != null:
		hud.floor_map.dungeon = self


func generate(which: int) -> void:
	if net_guest:
		if hud:
			hud.toast("The host leads the way.")
		return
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
	net_sigils = false
	chest_rooms.clear()
	room_by.clear()
	links.clear()
	var doomed: Array = []
	for n in actors.get_children():
		if n == player:
			continue
		if str(n.get("net_role")) == "ghost":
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
	if in_finale:
		_build_finale()
		return
	chest_rooms.clear()
	needs_lever = false
	lever_open = false
	puzzle = "none"
	puzzle_need = 0
	puzzle_have = 0
	puzzle_hint = "clear the level"
	rune_next = 0
	bars.clear()
	_roll_mood()
	_apply_mood()
	Sfx.set_world(world)
	var cols := 2
	var rows := 2
	if world_index == 1:
		cols = 3
	elif world_index == 2:
		cols = 3
		rows = 3
	elif world_index >= 3:
		cols = 4
		rows = 3
	grid_size = Vector2i(cols, rows)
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
	var extra := 1 + world_index
	while added < extra and guard < 40:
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
		if rest.size() > 1 and world_index >= 2:
			var second: Vector2i = rest[1] as Vector2i
			if str(types[special]) == "treasure":
				types[second] = "elite"
			else:
				types[second] = "treasure"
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
	_card_extras()
	_place_contraptions()
	_paint_sigils()
	hud.set_depth(depth, world_title())
	hud.reveal_boss(false)
	Sfx.set_tension(is_boss_floor())
	if depth == 6 or depth == 11:
		hud.toast("Checkpoint. You pick up after the last boss.")
	elif depth == 1 and hud:
		hud.toast(_world_line())
	_sync_fx()
	if player:
		player._sync_held()
	if depth > 1:
		Sfx.world("descend", player.global_position, 0.0, 1.0)
		Sfx.world("level", player.global_position, 0.0, 1.0)
	if stairs_node and not is_boss_floor():
		_try_open_stairs(false)
	_refresh_goal()
	_net_touch()


func _build_finale() -> void:
	chest_rooms.clear()
	needs_lever = false
	lever_open = true
	puzzle = "none"
	puzzle_need = 0
	puzzle_have = 0
	bars.clear()
	grid_size = Vector2i(1, 1)
	mood = "dark"
	world = "heart"
	_apply_mood()
	Sfx.set_world("heart")
	Sfx.set_tension(true)
	var room := Room.new()
	room.room_type = "boss"
	room.size = Vector2(1100, 700)
	room.cell = Vector2i.ZERO
	room.world_id = "heart"
	room.tint = Color(0.85, 0.28, 0.24)
	room.doors = {}
	rooms_root.add_child(room)
	room.position = Vector2.ZERO
	room.build()
	_lift_sorted(room)
	room_by[Vector2i.ZERO] = room
	player.global_position = room.center() + Vector2(0, 230)
	player.snap_camera()
	player.heal(player.max_health)
	player.spirit = player.max_spirit
	player.spirit_changed.emit(player.spirit, player.max_spirit)
	var boss := BossEnemy.new()
	boss.floor_index = 48
	boss.intro = true
	actors.add_child(boss)
	boss.global_position = room.center()
	boss_node = boss
	boss.health_changed.connect(hud.on_boss_health)
	boss.died.connect(_on_boss_died)
	hud.on_boss_health(boss.health, boss.max_health)
	hud.set_boss_name(boss.display_name)
	hud.set_depth(1, "Heart")
	hud.reveal_boss(false)
	hud.toast("The Heart. Everything the dungeon kept.")
	Sfx.world("roar", boss.global_position, -3.0, 0.55)
	Sfx.world("heartbeat", boss.global_position, -8.0, 0.66)
	_sync_fx()
	if player:
		player._sync_held()
	_refresh_goal()
	_net_touch()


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
				room.set_meta("party_adds", party_size_extra())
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
				for _j in party_size_extra():
					_spawn_enemy(_random_enemy(), room, false)
				room.set_meta("party_adds", party_size_extra())
			"treasure":
				_chest(room, 2)
			"boss":
				_spawn_boss(room)
				_spawn_stairs(room, true)
			"exit":
				_spawn_stairs(room, false)
			_:
				pass


func _enemy_count() -> int:
	var n := 3 if world_index >= 2 else 2
	n += int(BoonCards.floor_mods(card_id).get("foes", 0))
	n += party_size_extra()
	return maxi(1, n)


func party_size_extra() -> int:
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("party_extra"):
		return int(coop.party_extra())
	return 0


func reinforce_party(extra: int) -> void:
	if in_lobby or in_finale or extra <= 0:
		return
	for key in room_by.keys():
		var room: Room = room_by[key]
		if room.room_type != "combat" and room.room_type != "elite":
			continue
		var already := int(room.get_meta("party_adds", 0))
		var need := extra - already
		for _i in need:
			_spawn_enemy(_random_enemy(), room, false)
		if need > 0:
			room.set_meta("party_adds", extra)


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
	_apply_card_foe(enemy)
	enemy.died.connect(_on_minion_died)


func spawn_aide(kind: String, at: Vector2) -> void:
	if actors == null or _living_count() >= 8:
		return
	var enemy := Enemy.new()
	enemy.archetype = kind
	enemy.variant_id = "normal"
	enemy.floor_index = threat_level()
	actors.add_child(enemy)
	enemy.global_position = at
	_apply_card_foe(enemy)
	enemy.died.connect(_on_minion_died)


func _spawn_boss(room: Room) -> void:
	var boss := BossEnemy.new()
	boss.floor_index = threat_level()
	actors.add_child(boss)
	boss.global_position = room.center() + Vector2(0, -16)
	_apply_card_foe(boss)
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
	var bonus: int = luck + int(BoonCards.floor_mods(card_id).get("luck", 0))
	if mood == "rich":
		bonus += 2
	var owned: Array = []
	if player and player.has_method("owned_talisman_ids"):
		owned = player.owned_talisman_ids()
	chest.setup(depth, bonus, world_index, owned)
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
	_restore_vitals(true)
	var heart := in_finale
	var worlds_after := (not heart) and depth >= WORLD_LEN
	clear_card()
	if heart:
		finish_finale()
		return
	pending_cards = true
	cards_then_worlds = worlds_after
	offered = BoonCards.deal(3)
	if worlds_after:
		finish_world()
	else:
		travel_to_lobby()


func _restore_vitals(announce: bool) -> void:
	if player and player.has_method("fill_vitals"):
		player.fill_vitals()
	if announce and hud:
		hud.toast("Health and spirit restored.")
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("fill_party"):
		coop.fill_party(announce)


func clear_card() -> void:
	accept_card("", false, true)
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("sync_card") and bool(coop.get("hosting")):
		coop.sync_card("")


func accept_card(id: String, grant: bool = false, quiet: bool = false) -> void:
	if not BoonCards.has_card(id):
		id = ""
	var changed := id != card_id or (player != null and player.card_id != id)
	card_id = id
	if player and changed:
		player.card_id = id
		player._recompute()
	if grant and id != "":
		_grant_card_goods()
	if hud and hud.has_method("show_held_card"):
		hud.show_held_card(id)
		if not quiet and str(hud.mode) == "cards" and hud.has_method("hide_cards"):
			hud.hide_cards()
		if not quiet and id != "":
			var card := BoonCards.get_card(id)
			hud.toast("%s. It holds until the next boss." % str(card.get("name", "Card")))
	if not quiet and id != "":
		var coop := get_tree().get_first_node_in_group("coop")
		if coop and coop.has_method("sync_card") and bool(coop.get("hosting")):
			coop.sync_card(id)


func _grant_card_goods() -> void:
	if player == null:
		return
	var mods := BoonCards.floor_mods(card_id)
	var stims := int(mods.get("stims", 0))
	var vials := int(mods.get("vials", 0))
	if stims <= 0 and vials <= 0:
		return
	player.consumables["stimpack"] = int(player.consumables.get("stimpack", 0)) + stims
	player.consumables["spirit_vial"] = int(player.consumables.get("spirit_vial", 0)) + vials
	player.inventory_changed.emit()
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("grant_goods") and bool(coop.get("hosting")):
		coop.grant_goods(stims, vials)


func choose_card(id: String) -> void:
	if net_guest or not pending_cards or not BoonCards.has_card(id):
		return
	var then_worlds := cards_then_worlds
	pending_cards = false
	cards_then_worlds = false
	offered = []
	accept_card(id, true, false)
	Campaign.save_run(self, player)
	if then_worlds and hud and hud.has_method("open_worlds"):
		hud.open_worlds(true)


func resume_cards() -> void:
	if not pending_cards or net_guest:
		return
	if hud and str(hud.mode) == "cards":
		return
	_begin_card_offer()


func _begin_card_offer() -> void:
	_finish_travel()
	if net_guest or not pending_cards:
		return
	if offered.size() != 3:
		offered = BoonCards.deal(3)
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and bool(coop.get("active")) and coop.has_method("offer_cards"):
		coop.offer_cards(offered)
		return
	if hud and hud.has_method("show_cards"):
		hud.show_cards(offered, true)


func _apply_card_foe(node: Enemy) -> void:
	if node == null:
		return
	var mods := BoonCards.floor_mods(card_id)
	var hp := float(mods.get("foe_hp", 1.0))
	var dmg := float(mods.get("foe_dmg", 1.0))
	if is_equal_approx(hp, 1.0) and is_equal_approx(dmg, 1.0):
		return
	node.max_health *= hp
	node.health = node.max_health
	node.damage *= dmg
	if node.has_signal("health_changed"):
		node.health_changed.emit(node.health, node.max_health)


func _card_extras() -> void:
	var mods := BoonCards.floor_mods(card_id)
	if bool(mods.get("elite", false)):
		var room := _any_room(["combat", "start"])
		if room == null:
			room = _any_room(["boss", "exit"])
		if room:
			_spawn_enemy(_elite_kind(), room, true)
	var extra := int(mods.get("chests", 0))
	for _i in extra:
		var spot := _any_room(["combat", "start", "exit"])
		if spot:
			_chest(spot, 1)


func _elite_kind() -> String:
	var threat := threat_level()
	if threat >= 28:
		return "colossus"
	if threat >= 22:
		return "revenant"
	if threat >= 16:
		return "knight"
	if threat >= 12:
		return "brute"
	return "demon"


func _any_room(kinds: Array) -> Room:
	var found: Array = []
	for key in room_by.keys():
		var room: Room = room_by[key]
		if kinds.has(room.room_type):
			found.append(room)
	if found.is_empty():
		return null
	return found[randi() % found.size()]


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
	if pending_cards:
		_begin_card_offer()
		return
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
	Sfx.set_place("hall")
	_wipe()
	_roll_wares()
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
	accept_saves = not net_guest
	if not net_guest:
		Campaign.save_run(self, player)
	_net_touch()


func leave_lobby() -> void:
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and bool(coop.get("active")) and coop.has_method("queue_depart"):
		coop.queue_depart()
		return
	_leave_lobby_now()


func _leave_lobby_now() -> void:
	if net_guest:
		return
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
	_hall_actors(hall, yard)


func _hall_actors(hall: Room, yard: Room) -> void:
	if hall == null:
		return
	var keeper := Shopkeeper.new()
	keeper.setup(hud)
	actors.add_child(keeper)
	keeper.global_position = hall.global_position + Vector2(578, 140)
	var stall := GearStall.new()
	stall.setup(hud)
	actors.add_child(stall)
	stall.global_position = hall.global_position + Vector2(118, 206)
	var buyer := GearBuyer.new()
	buyer.setup(hud)
	actors.add_child(buyer)
	buyer.global_position = hall.global_position + Vector2(68, 422)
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
	door.global_position = hall.global_position + Vector2(350, hall.size.y - 26.0)
	var spots: Array[Vector2] = [Vector2(150, 310), Vector2(250, 360), Vector2(320, 110)]
	var colors: Array[Color] = [Color(0.46, 0.48, 0.54), Color(0.52, 0.42, 0.34), Color(0.4, 0.46, 0.4)]
	for i in 3:
		var guest := HearthGuest.new()
		guest.setup(colors[i], hall.global_position + spots[i])
		actors.add_child(guest)
		guest.global_position = hall.global_position + spots[i]
	var posts: Array[Vector2] = [Vector2(150, 130), Vector2(150, 250), Vector2(300, 190)]
	if yard == null:
		return
	for spot in posts:
		var dummy := TrainingDummy.new()
		actors.add_child(dummy)
		dummy.global_position = yard.global_position + spot


func _net_touch() -> void:
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("on_world_ready"):
		coop.on_world_ready()


func player_in_training() -> bool:
	return body_in_training(player)


func body_in_training(body: Node2D) -> bool:
	if not in_lobby or body == null:
		return false
	var room: Room = room_at(body.global_position)
	if room != null and room.room_type == "training":
		return true
	var hall: Room = room_by.get(Vector2i.ZERO, null)
	if hall == null or hall.room_type != "lobby":
		return false
	var local: Vector2 = body.global_position - hall.global_position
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
	elif world == "heart":
		base_col = Color(0.04, 0.015, 0.016)
		alt_col = Color(0.08, 0.025, 0.024)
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
	puzzle_ping()


func puzzle_ping() -> void:
	puzzle_have += 1
	_refresh_goal()
	if puzzle_have < puzzle_need:
		if hud:
			hud.toast("%d still sealed" % (puzzle_need - puzzle_have))
		return
	lever_open = true
	for gate in bars:
		if is_instance_valid(gate) and gate.has_method("raise"):
			gate.raise()
	if hud:
		var line := "The lever clacks"
		if puzzle == "brazier":
			line = "The braziers catch"
		elif puzzle == "bars":
			line = "The gate lifts"
		elif puzzle == "runes":
			line = "The runes agree"
		elif puzzle_need > 1:
			line = "Both levers throw"
		hud.toast(line)
	_try_open_stairs(false)


func press_rune(plate: FloorPuzzle) -> void:
	if plate == null or plate.lit:
		return
	if plate.index != rune_next:
		rune_next = 0
		puzzle_have = 0
		if actors:
			for node in actors.get_children():
				if node is FloorPuzzle and str(node.kind) == "rune":
					node.reset_rune()
		_refresh_goal()
		if hud:
			hud.toast("The seals snap back")
		return
	plate.sink()
	rune_next += 1
	puzzle_ping()


func _try_open_stairs(from_kill: bool) -> void:
	if is_boss_floor() or stairs_node == null or not is_instance_valid(stairs_node):
		_refresh_goal()
		return
	if stairs_node.unlocked:
		_refresh_goal()
		return
	if needs_lever and not lever_open:
		if from_kill and _living_count() <= 0 and hud:
			hud.toast("Still sealed — " + puzzle_hint)
		_refresh_goal()
		return
	if _living_count() > 0:
		_refresh_goal()
		return
	stairs_node.unlock()
	if hud:
		hud.toast("The stairway opens")
	_refresh_goal()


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
	_place_puzzles(rooms)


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


func _place_puzzles(rooms: Array) -> void:
	if rooms.is_empty():
		return
	var kind := "none"
	var slot := depth % 4
	if slot == 2:
		kind = "lever"
	elif slot == 3:
		kind = "brazier"
	elif slot == 0:
		if world_index <= 0:
			kind = "lever"
		elif world == "pit":
			kind = "runes"
		else:
			kind = "bars"
	puzzle = kind
	if kind == "lever":
		_place_levers(rooms, 2 if world_index >= 2 else 1)
	elif kind == "brazier":
		_place_braziers(rooms, 3 if world_index >= 2 else 2)
	elif kind == "bars":
		_place_bars(rooms)
	elif kind == "runes":
		_place_runes(rooms)


func _quiet_rooms(rooms: Array) -> Array:
	var spots: Array = []
	for item in rooms:
		var room: Room = item as Room
		if room.room_type == "exit":
			continue
		spots.append(room)
	if spots.is_empty():
		return rooms
	return spots


func _place_levers(rooms: Array, count: int) -> void:
	needs_lever = true
	var spots: Array = _quiet_rooms(rooms)
	var n: int = mini(count, spots.size())
	puzzle_need = n
	puzzle_have = 0
	puzzle_hint = "throw both levers" if n > 1 else "throw the lever"
	for i in n:
		var room: Room = spots[i] as Room
		var lever := FloorLever.new()
		lever.setup(self)
		actors.add_child(lever)
		var shift := -80.0 if i == 0 else 74.0
		lever.global_position = room.center() + Vector2(shift, 42)
	if stairs_node:
		stairs_node.locked_reason = "Sealed — " + puzzle_hint


func _place_braziers(rooms: Array, count: int) -> void:
	needs_lever = true
	var spots: Array = _quiet_rooms(rooms)
	var n: int = mini(count, spots.size())
	puzzle_need = n
	puzzle_have = 0
	puzzle_hint = "light %d braziers" % n if n > 1 else "light the brazier"
	for i in n:
		var room: Room = spots[i] as Room
		var flame := FloorPuzzle.new()
		flame.setup(self, "brazier", i)
		actors.add_child(flame)
		flame.global_position = room.random_point(84.0)
	if stairs_node:
		stairs_node.locked_reason = "Sealed — " + puzzle_hint


func _place_runes(rooms: Array) -> void:
	needs_lever = true
	var spots: Array = _quiet_rooms(rooms)
	var n: int = mini(3, spots.size())
	puzzle_need = n
	puzzle_have = 0
	rune_next = 0
	puzzle_hint = "step the runes in order"
	for i in n:
		var room: Room = spots[i] as Room
		var plate := FloorPuzzle.new()
		plate.setup(self, "rune", i)
		actors.add_child(plate)
		plate.global_position = room.center() + Vector2(-36, 28)
	if stairs_node:
		stairs_node.locked_reason = "Sealed — " + puzzle_hint


func _place_bars(rooms: Array) -> void:
	needs_lever = true
	puzzle_need = 1
	puzzle_have = 0
	puzzle_hint = "turn the wheel to lift the gate"
	var dist := _distances(links, Vector2i.ZERO)
	var placed := false
	for key in room_by.keys():
		var cell: Vector2i = key
		var room: Room = room_by[cell]
		for dir_name in ["e", "s"]:
			if not room.doors.has(dir_name):
				continue
			var nb: Vector2i = cell + DIRS[dir_name]
			if not room_by.has(nb):
				continue
			if int(dist.get(nb, 0)) <= int(dist.get(cell, 0)):
				continue
			var gate := Portcullis.new()
			gate.setup(dir_name)
			actors.add_child(gate)
			gate.global_position = room.doorway_center(dir_name)
			bars.append(gate)
			placed = true
			break
		if placed:
			break
	if not placed:
		_place_levers(rooms, 1)
		return
	var spots: Array = _quiet_rooms(rooms)
	var wheel_room: Room = spots[0] as Room
	var lever := FloorLever.new()
	lever.setup(self)
	actors.add_child(lever)
	lever.global_position = wheel_room.center() + Vector2(0, 30)
	if stairs_node:
		stairs_node.locked_reason = "Sealed — " + puzzle_hint


func _place_lever(rooms: Array) -> void:
	_place_levers(rooms, 1)


func _checkpoint_level(from_level: int) -> int:
	var level := maxi(1, from_level)
	return int((level - 1) / 5) * 5 + 1


func floor_goal() -> String:
	if in_lobby:
		return ""
	if in_finale:
		return "Kill the Heart"
	if is_boss_floor():
		return "Kill the boss"
	var foes := _living_count() > 0
	var seal := needs_lever and not lever_open
	if not foes and not seal:
		return "The stairs are open"
	if foes and not seal:
		return "Kill every enemy to open the stairs"
	var job := _puzzle_job()
	if not foes and seal:
		return job + " to open the stairs"
	return "Kill every enemy. " + job + "."


func _puzzle_job() -> String:
	var left := maxi(0, puzzle_need - puzzle_have)
	if puzzle == "brazier":
		if puzzle_need <= 1:
			return "Light the brazier"
		if left < puzzle_need and left > 0:
			return "Light the braziers — %d left" % left
		return "Light %d braziers" % puzzle_need
	if puzzle == "lever":
		if puzzle_need > 1:
			if left < puzzle_need and left > 0:
				return "Throw both levers — %d left" % left
			return "Throw both levers"
		return "Throw the lever"
	if puzzle == "bars":
		return "Turn the wheel to lift the gate"
	if puzzle == "runes":
		if left < puzzle_need and left > 0:
			return "Step the runes in order — %d left" % left
		return "Step the runes in order"
	if puzzle_hint != "":
		return puzzle_hint
	return "Finish the seal"


func _refresh_goal() -> void:
	var line := floor_goal()
	if stairs_node != null and is_instance_valid(stairs_node) and not stairs_node.unlocked:
		if line != "" and line != "The stairs are open":
			stairs_node.locked_reason = line
	if hud and hud.has_method("set_goal"):
		hud.set_goal(line)


func _living_count() -> int:
	var tree := get_tree()
	if tree == null:
		return 0
	var n := 0
	for node in tree.get_nodes_in_group("enemies"):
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
	if in_finale:
		world = "heart"
		world_layer = 0
		return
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
	if not debug_worlds and not campaign_snap.is_empty():
		finale_open = bool(campaign_snap.get("finale_open", finale_open))
		finale_done = bool(campaign_snap.get("finale_done", finale_done))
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
		"finale_open": finale_open,
		"finale_done": finale_done,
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
	finale_open = bool(save.get("finale_open", false))
	finale_done = bool(save.get("finale_done", false))
	in_finale = false
	if depth == 0 and world_index < cleared.size() and cleared[world_index]:
		run_open = bool(save.get("open", false))
	sync_world()
	var saved_card := str(save.get("card", ""))
	accept_card(saved_card, false, true)
	offered = []
	pending_cards = false
	cards_then_worlds = false
	if saved_card == "":
		var raw := str(save.get("card_offer", ""))
		var clean: Array[String] = []
		for part in raw.split(",", false):
			var bit := str(part).strip_edges()
			if BoonCards.has_card(bit):
				clean.append(bit)
		if clean.size() == 3:
			offered = clean
			pending_cards = true
			cards_then_worlds = bool(save.get("card_then", false))


func mark_world_cleared() -> void:
	if world_index == 3:
		finale_open = true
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
	if pending_cards:
		_begin_card_offer()
		return
	if hud and hud.has_method("open_worlds"):
		hud.open_worlds(true)


func finish_finale() -> void:
	if traveling:
		return
	traveling = true
	in_finale = false
	finale_done = true
	if player and player.has_method("begin_travel"):
		player.begin_travel()
	if player:
		player.add_diamonds(48)
		Sfx.world("level", player.global_position, -2.0, 0.7)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.8, 1.05, _arrive_lobby, _after_heart)
	else:
		_arrive_lobby()
		_after_heart()


func _after_heart() -> void:
	_finish_travel()
	if hud and hud.has_method("show_ending"):
		hud.show_ending()
	elif hud:
		hud.toast("The heart stills.")


func fail_world() -> void:
	if traveling:
		return
	traveling = true
	death_from_heart = in_finale
	in_finale = false
	var resume := 1
	if death_from_heart:
		if not debug_worlds:
			world_index = 3
			depth = 0
			run_open = false
	else:
		resume = _checkpoint_level(depth)
		depth = resume - 1
		run_open = true
	death_resume = resume
	if player:
		player.forfeit_diamonds()
		player.revive_for_world()
		player.begin_travel()
	_restore_vitals(false)
	Campaign.save_run(self, player)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.72, 0.98, _arrive_lobby, _after_death)
	else:
		_arrive_lobby()
		_after_death()


func _after_death() -> void:
	_finish_travel()
	if hud and hud.has_method("show_world_death"):
		if death_from_heart:
			hud.show_heart_death()
		else:
			hud.show_world_death(world_title(), death_resume)
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("announce_failure"):
		coop.announce_failure(death_from_heart, world_title(), death_resume)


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
	in_finale = false
	finale_open = false
	finale_done = false
	world_index = 0
	unlocked = 0
	depth = 0
	run_open = true
	for i in cleared.size():
		cleared[i] = false
	card_id = ""
	pending_cards = false
	cards_then_worlds = false
	offered = []
	sync_world()
	if player:
		player.card_id = ""
		player.wipe_campaign()
	Campaign.wipe()
	accept_saves = true
	_arrive_lobby()


func begin_world(index: int) -> bool:
	if net_guest:
		if hud:
			hud.toast("The host leads the way.")
		return false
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


func begin_finale() -> bool:
	if net_guest:
		if hud:
			hud.toast("The host leads the way.")
		return false
	if not in_lobby or traveling:
		return false
	if not finale_open and not debug_worlds:
		return false
	in_finale = true
	traveling = true
	if player and player.has_method("begin_travel"):
		player.begin_travel()
	if player:
		Sfx.world("descend", player.global_position, -6.0, 0.62)
	if hud and hud.has_method("fade_through"):
		hud.fade_through(0.6, 0.85, _enter_finale, _finish_travel)
	else:
		_enter_finale()
		_finish_travel()
	return true


func _enter_finale() -> void:
	in_lobby = false
	generate(1)


func _roll_wares() -> void:
	wares.clear()
	ware_sold = [false, false, false]
	var seen: Array[String] = []
	var guard := 0
	while wares.size() < 3 and guard < 24:
		guard += 1
		var reward: Dictionary = ItemDB.roll_stall(world_index)
		var item: Dictionary = reward.get("item", {})
		var id := str(item.get("id", ""))
		if id != "" and seen.has(id):
			continue
		seen.append(id)
		wares.append(reward)
	while wares.size() < 3:
		wares.append(ItemDB.roll_stall(world_index))


func ware_cost(reward: Dictionary) -> int:
	return ItemDB.buy_price(str(reward.get("rarity", "common")), world_index)


func _save_kit() -> void:
	if player == null:
		return
	if net_guest:
		Campaign.save_kit(player)
		return
	if not accept_saves:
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
	elif world == "heart":
		col = Color(0.14, 0.04, 0.045)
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
	if in_finale:
		return Rect2(-50, -50, 1200, 800)
	return Rect2(-30, -30, ROOM_W * float(grid_size.x) + 60.0, ROOM_H * float(grid_size.y) + 60.0)


func world_title() -> String:
	if world == "tombs":
		return "Tombs"
	if world == "basements":
		return "Basements"
	if world == "pit":
		return "Pit"
	if world == "heart":
		return "Heart"
	return "Crypt"


func _world_line() -> String:
	var line := "The Crypt. Brick, bone, and torchlight."
	if world == "tombs":
		line = "The Tombs. Sand swallows the dead."
	elif world == "basements":
		line = "The Basements. Pipes tick under the stone."
	elif world == "pit":
		line = "The Pit. Wet stone, iron, and what was locked below."
	elif world == "heart":
		line = "The Heart. Every world, in one body."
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
	elif world == "heart":
		col = Color(0.11, 0.035, 0.04)
	if mood == "cursed":
		col = col.lerp(Color(0.18, 0.08, 0.2), 0.28)
	elif mood == "rich":
		col = col.lerp(Color(0.26, 0.18, 0.08), 0.22)
	if world_layer > 0:
		var sink := clampf(float(world_layer) * 0.16, 0.0, 0.4)
		col = col.lerp(Color(0.05, 0.04, 0.06), sink)
	if bool(BoonCards.floor_mods(card_id).get("dark", false)) and not in_lobby:
		col = col.lerp(Color(0.012, 0.008, 0.02), 0.58)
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
