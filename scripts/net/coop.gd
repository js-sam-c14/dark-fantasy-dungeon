extends Node

const DEFAULT_PORT := 24567
const MAX_CLIENTS := 3

var active := false
var hosting := false
var guest := false
var joining := false
var port := DEFAULT_PORT
var world_token := 0
var seen_token := 0
var my_name := "Adventurer"
var status_text := "Not connected"
var names := {}
var ghosts := {}
var dolls := {}
var puppets := {}
var shot_dolls := {}
var hazard_dolls := {}
var fx_dolls := {}
var pose_t := 0.0
var world_t := 0.0
var down := {}
var suppress_kit := false

const TINTS: Array[Color] = [
	Color(0.95, 0.9, 0.82),
	Color(0.55, 0.78, 1.0),
	Color(0.55, 0.92, 0.64),
	Color(0.98, 0.64, 0.42),
]


func _ready() -> void:
	add_to_group("coop")
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)


func tint_for(peer_id: int) -> Color:
	var i := absi(peer_id) % TINTS.size()
	return TINTS[i]


func local_addresses() -> String:
	var bits: PackedStringArray = PackedStringArray()
	for raw in IP.get_local_addresses():
		var addr := str(raw)
		if addr.contains(":") or addr.begins_with("127."):
			continue
		if bits.has(addr):
			continue
		bits.append(addr)
	if bits.is_empty():
		return "this machine"
	return ", ".join(bits)


func roster_lines() -> String:
	if not active:
		return "No one else is here."
	var lines: PackedStringArray = PackedStringArray()
	var mine := str(multiplayer.get_unique_id()) if multiplayer.multiplayer_peer != null else "1"
	lines.append("You — %s" % my_name)
	for key in names.keys():
		if str(key) == mine:
			continue
		lines.append(str(names[key]))
	if lines.size() == 1:
		return "You — %s\nWaiting for friends." % my_name
	return "\n".join(lines)


func host_game(listen_port: int, who: String) -> String:
	if active:
		return "Already in a session."
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(listen_port, MAX_CLIENTS)
	if err != OK:
		return "Could not open port %d." % listen_port
	multiplayer.multiplayer_peer = peer
	port = listen_port
	my_name = _clean_name(who)
	names = {1: my_name}
	hosting = true
	guest = false
	joining = false
	active = true
	world_token = 0
	status_text = "Hosting on port %d. %s" % [listen_port, local_addresses()]
	_toast("Friends join %s port %d." % [local_addresses(), listen_port])
	_refresh_ui()
	return ""


func join_game(address: String, listen_port: int, who: String) -> String:
	if active:
		return "Already in a session."
	var host_ip := address.strip_edges()
	if host_ip == "":
		return "Type the host's address."
	if host_ip.contains(":"):
		var bits := host_ip.split(":")
		host_ip = bits[0]
		listen_port = int(bits[1])
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host_ip, listen_port)
	if err != OK:
		return "Could not reach the host."
	multiplayer.multiplayer_peer = peer
	port = listen_port
	my_name = _clean_name(who)
	joining = true
	hosting = false
	guest = false
	active = true
	status_text = "Reaching %s:%d..." % [host_ip, listen_port]
	_refresh_ui()
	return ""


func leave_session() -> void:
	var was_guest := guest
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	hosting = false
	guest = false
	joining = false
	active = false
	names.clear()
	down.clear()
	_free_ghosts()
	_free_views()
	status_text = "Not connected"
	if was_guest:
		_restore_home()
		_toast("Back in your own hall.")
	else:
		_toast("The session is closed.")
	_refresh_ui()


func on_world_ready() -> void:
	if not hosting:
		return
	world_token += 1
	_place_ghosts()
	var packet := _pack_world()
	if multiplayer.multiplayer_peer == null:
		return
	push_world.rpc(packet)


func _process(delta: float) -> void:
	if not active or multiplayer.multiplayer_peer == null:
		return
	pose_t += delta
	world_t += delta
	if hosting:
		_revive_ghosts(delta)
		if pose_t >= 0.05:
			pose_t = 0.0
			_broadcast_poses()
		if world_t >= 0.1:
			world_t = 0.0
			_broadcast_actors()
			_broadcast_vitals()
	elif guest:
		if pose_t >= 0.05:
			pose_t = 0.0
			_send_pose()
		_glide_dolls(delta)


func _on_connected() -> void:
	joining = false
	var kit := {}
	var body := _main_player()
	if body:
		kit = _kit_packet(body)
	hello.rpc_id(1, my_name, kit)
	status_text = "Connected. Waiting for the hall."
	_refresh_ui()


func _on_failed() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	active = false
	joining = false
	hosting = false
	guest = false
	status_text = "Could not reach the host."
	_toast(status_text)
	_refresh_ui()


func _on_server_gone() -> void:
	if not guest and not joining:
		return
	var was_live := guest
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	active = false
	guest = false
	joining = false
	hosting = false
	_free_views()
	status_text = "The host left."
	if was_live:
		_restore_home()
	_toast("The host left.")
	_refresh_ui()


func _on_peer_connected(id: int) -> void:
	if not hosting:
		return
	status_text = "Someone is connecting..."
	_refresh_ui()
	if id <= 0:
		return


func _on_peer_disconnected(id: int) -> void:
	if ghosts.has(id) and is_instance_valid(ghosts[id]):
		ghosts[id].queue_free()
	ghosts.erase(id)
	names.erase(id)
	down.erase(id)
	_drop_doll(id)
	if hosting:
		status_text = "Hosting on port %d. %s" % [port, local_addresses()]
		roster.rpc(_roster_packet())
	_refresh_ui()


@rpc("any_peer", "reliable")
func hello(who: String, kit: Dictionary) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if id <= 0:
		return
	names[id] = _clean_name(who)
	_spawn_ghost(id, kit)
	welcome.rpc_id(id, _roster_packet(), _pack_world(), id)
	roster.rpc(_roster_packet())
	_toast("%s joined." % names[id])
	_refresh_ui()


@rpc("authority", "reliable")
func welcome(roster_packet: Array, world_packet: Dictionary, _your_id: int) -> void:
	guest = true
	joining = false
	active = true
	_apply_roster(roster_packet)
	var body := _main_player()
	if body:
		body.net_role = "guest"
		if body.has_signal("inventory_changed") and not body.inventory_changed.is_connected(_on_guest_kit):
			body.inventory_changed.connect(_on_guest_kit)
		if body.has_signal("diamonds_changed") and not body.diamonds_changed.is_connected(_on_guest_kit):
			body.diamonds_changed.connect(_on_guest_kit)
	_apply_world(world_packet)
	if body:
		body.snap_camera()
	status_text = "In the host's world."
	_toast("You are in. The host leads the doors.")
	var hud := _hud()
	if hud and hud.has_method("_set_mode"):
		hud._set_mode("play")
	_refresh_ui()


@rpc("authority", "reliable")
func roster(packet: Array) -> void:
	_apply_roster(packet)
	_refresh_ui()


@rpc("authority", "reliable")
func push_world(packet: Dictionary) -> void:
	if hosting or not guest:
		return
	_apply_world(packet)


@rpc("any_peer", "unreliable")
func pose(x: float, y: float, ax: float, ay: float, flags: int) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost) or ghost.dead:
		return
	ghost.global_position = Vector2(x, y)
	ghost.net_aim = Vector2(ax, ay)
	var dodging := (flags & 2) != 0
	if dodging and not bool(ghost.get_meta("was_dodge", false)):
		ghost.invuln = 0.18
		ghost.dodge_left = 0.12
	ghost.set_meta("was_dodge", dodging)
	ghost.sprinting = (flags & 1) != 0


@rpc("authority", "unreliable")
func poses(packet: Array) -> void:
	if hosting:
		return
	var mine := multiplayer.get_unique_id()
	var seen := {}
	for row in packet:
		if not (row is Array) or (row as Array).size() < 6:
			continue
		var data: Array = row
		var id := int(data[0])
		seen[id] = true
		if id == mine:
			continue
		var doll := _ensure_doll(id)
		doll.set_meta("goal", Vector2(float(data[1]), float(data[2])))
		doll.set_meta("aim", Vector2(float(data[3]), float(data[4])))
		_aim_doll(doll, Vector2(float(data[3]), float(data[4])))
	var stale: Array = []
	for key in dolls.keys():
		if not seen.has(int(key)):
			stale.append(key)
	for key in stale:
		_drop_doll(int(key))


@rpc("any_peer", "reliable")
func swing(heavy: bool, ax: float, ay: float, weapon: Dictionary, spirit_now: float, power: float) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost) or ghost.dead:
		return
	if not weapon.is_empty():
		ghost.weapons[ghost.current_weapon_slot] = weapon.duplicate(true)
	ghost.spirit = spirit_now
	ghost.damage_mult = power
	ghost.net_aim = Vector2(ax, ay)
	ghost.force_attack(heavy)


@rpc("any_peer", "reliable")
func kit(data: Dictionary) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost):
		return
	var hp := ghost.health
	var sp := ghost.spirit
	var old_max := ghost.max_health
	var old_sp := ghost.max_spirit
	ghost.set_meta("net_gems", int(data.get("diamonds", ghost.diamonds)))
	ghost.import_kit(data)
	var extra := maxf(0.0, ghost.max_health - old_max)
	var extra_sp := maxf(0.0, ghost.max_spirit - old_sp)
	ghost.health = minf(ghost.max_health, hp + extra)
	ghost.spirit = minf(ghost.max_spirit, sp + extra_sp)
	ghost.health_changed.emit(ghost.health, ghost.max_health)
	ghost.spirit_changed.emit(ghost.spirit, ghost.max_spirit)
	ghost.set_meta("net_gems", ghost.diamonds)


@rpc("any_peer", "reliable")
func drink() -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost):
		return
	ghost._use_item()


@rpc("authority", "reliable")
func vitals(hp: float, max_hp: float, sp: float, max_sp: float) -> void:
	if hosting:
		return
	var body := _main_player()
	if body == null:
		return
	var was := body.health
	body.health = clampf(hp, 0.0, max_hp)
	body.max_health = max_hp
	body.spirit = clampf(sp, 0.0, max_sp)
	body.max_spirit = max_sp
	body.health_changed.emit(body.health, body.max_health)
	body.spirit_changed.emit(body.spirit, body.max_spirit)
	if was > 0.0 and body.health <= 0.0:
		body.dead = true
		body.velocity = Vector2.ZERO
		_toast("You fell. The party pulls you up.")
	elif body.health > 0.0 and body.dead and body.net_role == "guest":
		body.dead = false
		body.set_physics_process(true)


@rpc("authority", "reliable")
func grant_gems(amount: int) -> void:
	if hosting or amount == 0:
		return
	var body := _main_player()
	if body == null:
		return
	body.diamonds = maxi(0, body.diamonds + amount)
	body.diamonds_changed.emit(body.diamonds)


@rpc("authority", "reliable")
func supplies(stims: int, vials: int, item: String) -> void:
	if hosting:
		return
	var body := _main_player()
	if body == null:
		return
	var before := int(body.consumables.get("stimpack", 0)) + int(body.consumables.get("spirit_vial", 0))
	body.consumables["stimpack"] = maxi(0, stims)
	body.consumables["spirit_vial"] = maxi(0, vials)
	if item == "stimpack" or item == "spirit_vial":
		body.selected_item = item
	var after := int(body.consumables["stimpack"]) + int(body.consumables["spirit_vial"])
	suppress_kit = true
	body.inventory_changed.emit()
	suppress_kit = false
	if after < before:
		Sfx.world("drink", body.global_position, 0.0, 1.0)


@rpc("authority", "reliable")
func pulled(x: float, y: float) -> void:
	if hosting:
		return
	var body := _main_player()
	if body == null:
		return
	body.dead = false
	body.velocity = Vector2.ZERO
	body.set_physics_process(true)
	body.global_position = Vector2(x, y)
	body.snap_camera()


@rpc("authority", "reliable")
func party_down(from_heart: bool, place: String, resume: int) -> void:
	if hosting or not guest:
		return
	var hud := _hud()
	if hud == null:
		_toast("The host fell. The run is over.")
		return
	if from_heart and hud.has_method("show_heart_death"):
		hud.show_heart_death()
	elif hud.has_method("show_world_death"):
		hud.show_world_death(place, resume)
	else:
		_toast("The host fell. The run is over.")


func announce_failure(from_heart: bool, place: String, resume: int) -> void:
	if not hosting or multiplayer.multiplayer_peer == null:
		return
	party_down.rpc(from_heart, place, resume)


@rpc("authority", "unreliable")
func actors(enemies: Array, shots: Array, hazards: Array, rings: Array) -> void:
	if hosting or not guest:
		return
	_apply_enemies(enemies)
	_apply_shots(shots)
	_apply_hazards(hazards)
	_apply_rings(rings)


func _on_guest_kit(_amount = null) -> void:
	_push_kit()


func _push_kit() -> void:
	if suppress_kit or not guest:
		return
	var body := _main_player()
	if body == null:
		return
	kit.rpc_id(1, _kit_packet(body))


func _kit_packet(body: Player) -> Dictionary:
	var data := body.export_kit()
	data["stimpack"] = int(body.consumables.get("stimpack", 0))
	data["spirit_vial"] = int(body.consumables.get("spirit_vial", 0))
	return data


func _send_pose() -> void:
	var body := _main_player()
	if body == null or body.dead:
		return
	var aim := body._aim_dir()
	var flags := 0
	if body.sprinting:
		flags |= 1
	if body.invuln > 0.0:
		flags |= 2
	pose.rpc_id(1, body.global_position.x, body.global_position.y, aim.x, aim.y, flags)


func request_swing(heavy: bool) -> void:
	if not guest:
		return
	var body := _main_player()
	if body == null:
		return
	var aim := body._aim_dir()
	var weapon: Dictionary = body._weapon()
	swing.rpc_id(1, heavy, aim.x, aim.y, weapon.duplicate(true), body.spirit, body.damage_mult)


func request_drink() -> void:
	if guest:
		drink.rpc_id(1)


func _broadcast_poses() -> void:
	var packet: Array = []
	var host_body := _main_player()
	if host_body:
		var aim := host_body._aim_dir()
		packet.append([1, host_body.global_position.x, host_body.global_position.y, aim.x, aim.y, 0])
	for id in ghosts.keys():
		var ghost: Player = ghosts[id]
		if ghost == null or not is_instance_valid(ghost):
			continue
		var aim2 := ghost.net_aim
		packet.append([int(id), ghost.global_position.x, ghost.global_position.y, aim2.x, aim2.y, 0])
	if packet.is_empty():
		return
	poses.rpc(packet)


func _broadcast_actors() -> void:
	actors.rpc(_pack_enemies(), _pack_shots(), _pack_hazards(), _pack_rings())


func _broadcast_vitals() -> void:
	for id in ghosts.keys():
		var ghost: Player = ghosts[id]
		if ghost == null or not is_instance_valid(ghost):
			continue
		vitals.rpc_id(int(id), ghost.health, ghost.max_health, ghost.spirit, ghost.max_spirit)


func _spawn_ghost(id: int, kit_data: Dictionary) -> void:
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return
	if ghosts.has(id) and is_instance_valid(ghosts[id]):
		ghosts[id].queue_free()
	var ghost := Player.new()
	ghost.net_role = "ghost"
	ghost.net_id = id
	ghost.name = "Ghost%d" % id
	dungeon.actors.add_child(ghost)
	if not kit_data.is_empty():
		ghost.import_kit(kit_data)
	ghost.remove_from_group("player")
	ghost.add_to_group("net_body")
	ghost.show_net_tag(str(names.get(id, "Friend")), tint_for(id))
	ghost.set_meta("net_gems", ghost.diamonds)
	ghost.diamonds_changed.connect(_ghost_gems.bind(id))
	ghost.inventory_changed.connect(_ghost_bag.bind(id))
	var host_body := _main_player()
	if host_body:
		ghost.global_position = host_body.global_position + Vector2(36.0 * float(ghosts.size() + 1), 8.0)
	ghosts[id] = ghost


func _ghost_gems(amount: int, id: int) -> void:
	var ghost: Player = ghosts.get(id, null)
	if ghost == null:
		return
	var prev := int(ghost.get_meta("net_gems", amount))
	ghost.set_meta("net_gems", amount)
	var delta := amount - prev
	if delta != 0 and hosting:
		grant_gems.rpc_id(id, delta)


func _ghost_bag(id: int) -> void:
	if not hosting:
		return
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost):
		return
	supplies.rpc_id(id, int(ghost.consumables.get("stimpack", 0)), int(ghost.consumables.get("spirit_vial", 0)), str(ghost.selected_item))


func _revive_ghosts(delta: float) -> void:
	var host_body := _main_player()
	for id in ghosts.keys():
		var ghost: Player = ghosts[id]
		if ghost == null or not is_instance_valid(ghost):
			continue
		if not ghost.dead:
			down.erase(id)
			continue
		down[id] = float(down.get(id, 0.0)) + delta
		if float(down[id]) < 2.4 or host_body == null or host_body.dead:
			continue
		ghost.dead = false
		ghost.health = maxf(1.0, ghost.max_health * 0.6)
		ghost.invuln = 1.2
		ghost.velocity = Vector2.ZERO
		ghost.set_physics_process(true)
		ghost.global_position = host_body.global_position + Vector2(28.0, 6.0)
		ghost.health_changed.emit(ghost.health, ghost.max_health)
		down.erase(id)
		pulled.rpc_id(int(id), ghost.global_position.x, ghost.global_position.y)


func _place_ghosts() -> void:
	var host_body := _main_player()
	if host_body == null:
		return
	var n := 1
	for id in ghosts.keys():
		var ghost: Player = ghosts[id]
		if ghost == null or not is_instance_valid(ghost):
			continue
		if ghost.dead:
			ghost.dead = false
			ghost.health = ghost.max_health
			ghost.set_physics_process(true)
		ghost.global_position = host_body.global_position + Vector2(30.0 * float(n), 8.0)
		n += 1
		if hosting and multiplayer.multiplayer_peer != null:
			pulled.rpc_id(int(id), ghost.global_position.x, ghost.global_position.y)


func _pack_world() -> Dictionary:
	var dungeon := _dungeon()
	var rooms: Array = []
	var link_book: Array = []
	if dungeon:
		for key in dungeon.room_by.keys():
			var room: Room = dungeon.room_by[key]
			var cell := key as Vector2i
			var door_s := ""
			for dir in room.doors.keys():
				door_s += str(dir)
			rooms.append([
				cell.x, cell.y, room.position.x, room.position.y,
				room.size.x, room.size.y, room.room_type, room.world_id, door_s,
			])
		for key in dungeon.links.keys():
			var cell2 := key as Vector2i
			var nbs: Array = dungeon.links[key]
			var packed: Array = []
			for nb in nbs:
				var v := nb as Vector2i
				packed.append([v.x, v.y])
			link_book.append([cell2.x, cell2.y, packed])
	var body := _main_player()
	var sx := 340.0
	var sy := 360.0
	if body:
		sx = body.global_position.x
		sy = body.global_position.y
	return {
		"token": world_token,
		"lobby": dungeon.in_lobby if dungeon else true,
		"finale": dungeon.in_finale if dungeon else false,
		"world": dungeon.world if dungeon else "crypt",
		"world_index": dungeon.world_index if dungeon else 0,
		"depth": dungeon.depth if dungeon else 0,
		"title": dungeon.world_title() if dungeon else "Crypt",
		"mood": dungeon.mood if dungeon else "dark",
		"rooms": rooms,
		"links": link_book,
		"sx": sx,
		"sy": sy,
		"goal": dungeon.floor_goal() if dungeon else "",
	}


func _apply_world(packet: Dictionary) -> void:
	var token := int(packet.get("token", 0))
	if token != 0 and token == seen_token:
		return
	seen_token = token
	var dungeon := _dungeon()
	if dungeon == null:
		return
	_drop_missing(shot_dolls, {})
	_drop_missing(fx_dolls, {})
	puppets.clear()
	hazard_dolls.clear()
	dungeon.net_guest = true
	dungeon.accept_saves = false
	dungeon.in_lobby = bool(packet.get("lobby", false))
	dungeon.in_finale = bool(packet.get("finale", false))
	dungeon.world = str(packet.get("world", "crypt"))
	dungeon.world_index = int(packet.get("world_index", 0))
	dungeon.depth = int(packet.get("depth", 0))
	dungeon.mood = str(packet.get("mood", "dark"))
	dungeon.sync_world()
	dungeon._wipe()
	dungeon.links = {}
	for row in packet.get("links", []):
		if not (row is Array):
			continue
		var link: Array = row
		if link.size() < 3:
			continue
		var cell := Vector2i(int(link[0]), int(link[1]))
		var nbs: Array = []
		for nb in link[2]:
			if nb is Array and (nb as Array).size() >= 2:
				nbs.append(Vector2i(int(nb[0]), int(nb[1])))
		dungeon.links[cell] = nbs
	var hall: Room = null
	var yard: Room = null
	for row in packet.get("rooms", []):
		if not (row is Array):
			continue
		var data: Array = row
		if data.size() < 9:
			continue
		var room := Room.new()
		room.cell = Vector2i(int(data[0]), int(data[1]))
		room.room_type = str(data[6])
		room.world_id = str(data[7])
		room.size = Vector2(float(data[4]), float(data[5]))
		var door_s := str(data[8])
		if door_s.contains("n"):
			room.doors["n"] = 96.0
		if door_s.contains("s"):
			room.doors["s"] = 96.0
		if door_s.contains("e"):
			room.doors["e"] = 96.0
		if door_s.contains("w"):
			room.doors["w"] = 96.0
		dungeon.rooms_root.add_child(room)
		room.position = Vector2(float(data[2]), float(data[3]))
		room.build()
		dungeon._lift_sorted(room)
		dungeon.room_by[room.cell] = room
		if room.room_type == "lobby":
			hall = room
		elif room.room_type == "training":
			yard = room
	if dungeon.in_lobby and hall != null:
		dungeon._hall_actors(hall, yard)
	Sfx.set_world(dungeon.world)
	Sfx.set_place("hall" if dungeon.in_lobby else ("boss" if dungeon.is_boss_floor() or dungeon.in_finale else "delve"))
	var hud := _hud()
	if hud:
		if dungeon.in_lobby:
			hud.set_hall(dungeon.world_title())
		else:
			hud.set_depth(dungeon.depth, str(packet.get("title", dungeon.world_title())))
		hud.set_goal(str(packet.get("goal", "")))
		hud.reveal_boss(false)
	var body := _main_player()
	if body:
		var slot := _slot_of(multiplayer.get_unique_id())
		body.global_position = Vector2(float(packet.get("sx", 340.0)), float(packet.get("sy", 360.0)))
		body.global_position += Vector2(34.0 * float(slot), 10.0)
		body.snap_camera()
		body._sync_held()


func _apply_enemies(rows: Array) -> void:
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return
	var seen := {}
	var boss_puppet = null
	for row in rows:
		if not (row is Array):
			continue
		var data: Array = row
		if data.size() < 8:
			continue
		var id := int(data[0])
		seen[id] = true
		var node = puppets.get(id, null)
		var boss := int(data[5]) == 1
		if node == null or not is_instance_valid(node):
			if boss:
				node = BossEnemy.new()
			else:
				node = Enemy.new()
			node.net_puppet = true
			node.archetype = str(data[6])
			node.variant_id = str(data[7])
			node.elite = int(data[5]) == 2
			if boss:
				node.intro = false
				node.hit_scale = 1.0
			dungeon.actors.add_child(node)
			puppets[id] = node
		node.global_position = Vector2(float(data[1]), float(data[2]))
		node.max_health = float(data[4])
		node.health = float(data[3])
		if node.has_method("_sync_hp_bar"):
			node._sync_hp_bar()
		if boss:
			boss_puppet = node
	var hud := _hud()
	if boss_puppet != null and hud:
		dungeon.boss_node = boss_puppet
		hud.set_boss_name(str(boss_puppet.display_name))
		hud.on_boss_health(float(boss_puppet.health), float(boss_puppet.max_health))
	var stale: Array = []
	for key in puppets.keys():
		if not seen.has(int(key)):
			stale.append(key)
	for key in stale:
		var gone: Node = puppets[key]
		if is_instance_valid(gone):
			gone.queue_free()
		puppets.erase(key)


func _apply_shots(rows: Array) -> void:
	var seen := {}
	for row in rows:
		if not (row is Array):
			continue
		var data: Array = row
		if data.size() < 6:
			continue
		var id := int(data[0])
		seen[id] = true
		var doll: Node2D = shot_dolls.get(id, null)
		if doll == null or not is_instance_valid(doll):
			doll = _make_shot(Color(float(data[3]), float(data[4]), float(data[5])))
			add_child(doll)
			shot_dolls[id] = doll
		doll.global_position = Vector2(float(data[1]), float(data[2]))
	_drop_missing(shot_dolls, seen)


func _apply_hazards(rows: Array) -> void:
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return
	var seen := {}
	for row in rows:
		if not (row is Array):
			continue
		var data: Array = row
		if data.size() < 4:
			continue
		var id := int(data[0])
		seen[id] = true
		var node = hazard_dolls.get(id, null)
		if node == null or not is_instance_valid(node):
			var hazard := FloorHazard.new()
			hazard.visual_only = true
			hazard.setup(str(data[3]), 0.0, -1.0)
			dungeon.actors.add_child(hazard)
			hazard_dolls[id] = hazard
			node = hazard
		node.global_position = Vector2(float(data[1]), float(data[2]))
	_drop_missing(hazard_dolls, seen)


func _apply_rings(rows: Array) -> void:
	var seen := {}
	for row in rows:
		if not (row is Array):
			continue
		var data: Array = row
		if data.size() < 5:
			continue
		var id := int(data[0])
		seen[id] = true
		var doll: Node2D = fx_dolls.get(id, null)
		if doll == null or not is_instance_valid(doll):
			doll = Node2D.new()
			doll.z_index = 6
			var line := Line2D.new()
			line.width = 8.0
			line.default_color = Color(0.95, 0.16, 0.12, 0.8)
			line.closed = true
			doll.add_child(line)
			add_child(doll)
			fx_dolls[id] = doll
		doll.global_position = Vector2(float(data[1]), float(data[2]))
		var line2 := doll.get_child(0) as Line2D
		if line2:
			var radius := float(data[4])
			var pts := PackedVector2Array()
			var n := 28
			for i in n:
				pts.append(Vector2.from_angle(TAU * float(i) / float(n)) * maxf(8.0, radius))
			line2.points = pts
	_drop_missing(fx_dolls, seen)


func _pack_enemies() -> Array:
	var out: Array = []
	var tree := get_tree()
	if tree == null:
		return out
	for node in tree.get_nodes_in_group("enemies"):
		if node == null or not is_instance_valid(node) or not (node is Enemy):
			continue
		if not _yes(node, "alive"):
			continue
		var id := _uid(node)
		var boss := 1 if _yes(node, "is_boss") else 0
		if _yes(node, "elite"):
			boss = 2
		out.append([
			id,
			node.global_position.x,
			node.global_position.y,
			float(node.get("health")),
			float(node.get("max_health")),
			boss,
			str(node.get("archetype")),
			str(node.get("variant_id")),
		])
	return out


func _pack_shots() -> Array:
	var out: Array = []
	var tree := get_tree()
	if tree == null:
		return out
	for node in tree.get_nodes_in_group("net_shot"):
		if node == null or not is_instance_valid(node):
			continue
		var id := _uid(node)
		var tint: Color = node.tint if "tint" in node else Color.WHITE
		out.append([id, node.global_position.x, node.global_position.y, tint.r, tint.g, tint.b])
	return out


func _pack_hazards() -> Array:
	var out: Array = []
	var tree := get_tree()
	if tree == null:
		return out
	for node in tree.get_nodes_in_group("net_hazard"):
		if node == null or not is_instance_valid(node):
			continue
		if _yes(node, "visual_only"):
			continue
		var id := _uid(node)
		out.append([id, node.global_position.x, node.global_position.y, str(node.get("kind"))])
	return out


func _pack_rings() -> Array:
	var out: Array = []
	var tree := get_tree()
	if tree == null:
		return out
	for node in tree.get_nodes_in_group("heart_fx"):
		if node == null or not is_instance_valid(node):
			continue
		if str(node.get("kind")) != "wave":
			continue
		var id := _uid(node)
		out.append([id, node.global_position.x, node.global_position.y, 0, float(node.get("radius"))])
	return out


func _slot_of(id: int) -> int:
	var ids: Array = names.keys()
	ids.sort()
	var at := ids.find(id)
	if at < 0:
		return 0
	return at


func _yes(node: Object, key: String) -> bool:
	var value: Variant = node.get(key)
	return value is bool and value


func _uid(node: Node) -> int:
	var have := int(node.get_meta("net_uid", 0))
	if have > 0:
		return have
	var fresh := int(node.get_instance_id() % 1000000000)
	if fresh <= 0:
		fresh = 1
	node.set_meta("net_uid", fresh)
	return fresh


func _ensure_doll(id: int) -> Node2D:
	var doll: Node2D = dolls.get(id, null)
	if doll != null and is_instance_valid(doll):
		return doll
	doll = Node2D.new()
	doll.z_index = 8
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", tint_for(id))
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.62, 0.62)
	doll.add_child(body)
	var held := Polygon2D.new()
	held.polygon = PackedVector2Array([
		Vector2(-2, -10), Vector2(2, -10), Vector2(2, 8), Vector2(-2, 8),
	])
	held.color = Color(0.82, 0.8, 0.74)
	held.position = Vector2(10, 0)
	doll.add_child(held)
	var label := Label.new()
	label.text = str(names.get(id, "Friend"))
	label.position = Vector2(-40, -36)
	label.size = Vector2(80, 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", tint_for(id))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(label)
	add_child(doll)
	dolls[id] = doll
	return doll


func _aim_doll(doll: Node2D, aim: Vector2) -> void:
	if doll.get_child_count() < 2:
		return
	var held := doll.get_child(1) as Node2D
	if held == null:
		return
	var dir := aim.normalized() if aim.length() > 0.1 else Vector2.DOWN
	held.position = dir * 14.0
	held.rotation = dir.angle() + PI * 0.5


func _glide_dolls(delta: float) -> void:
	var k := 1.0 - exp(-delta * 14.0)
	for id in dolls.keys():
		var doll: Node2D = dolls[id]
		if doll == null or not is_instance_valid(doll):
			continue
		var goal: Vector2 = doll.get_meta("goal", doll.global_position)
		doll.global_position = doll.global_position.lerp(goal, k)


func _make_shot(color: Color) -> Node2D:
	var doll := Node2D.new()
	doll.z_index = 6
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(8, 0), Vector2(-4, 3), Vector2(-4, -3),
	])
	poly.color = color
	doll.add_child(poly)
	return doll


func _drop_missing(book: Dictionary, seen: Dictionary) -> void:
	var stale: Array = []
	for key in book.keys():
		if not seen.has(int(key)):
			stale.append(key)
	for key in stale:
		var node: Node = book[key]
		if is_instance_valid(node):
			node.queue_free()
		book.erase(key)


func _drop_doll(id: int) -> void:
	if dolls.has(id) and is_instance_valid(dolls[id]):
		dolls[id].queue_free()
	dolls.erase(id)


func _free_ghosts() -> void:
	for id in ghosts.keys():
		if is_instance_valid(ghosts[id]):
			ghosts[id].queue_free()
	ghosts.clear()


func _free_views() -> void:
	for id in dolls.keys():
		if is_instance_valid(dolls[id]):
			dolls[id].queue_free()
	dolls.clear()
	_drop_missing(puppets, {})
	_drop_missing(shot_dolls, {})
	_drop_missing(hazard_dolls, {})
	_drop_missing(fx_dolls, {})


func _restore_home() -> void:
	var dungeon := _dungeon()
	var body := _main_player()
	if dungeon == null:
		return
	dungeon.net_guest = false
	dungeon.accept_saves = true
	if body:
		body.net_role = "solo"
	var save := Campaign.load_run()
	if bool(save.get("ok", false)):
		dungeon.apply_campaign(save)
		var kit_data: Variant = save.get("kit", {})
		if body and kit_data is Dictionary and not (kit_data as Dictionary).is_empty():
			body.import_kit(kit_data)
	dungeon.enter_lobby()
	var hud := _hud()
	if hud and hud.has_method("_set_mode"):
		hud._set_mode("play")


func _roster_packet() -> Array:
	var out: Array = []
	for key in names.keys():
		out.append([int(key), str(names[key])])
	return out


func _apply_roster(packet: Array) -> void:
	names.clear()
	for row in packet:
		if row is Array and (row as Array).size() >= 2:
			names[int(row[0])] = str(row[1])
	for id in dolls.keys():
		var doll: Node2D = dolls[id]
		if doll and is_instance_valid(doll) and doll.get_child_count() >= 3:
			var label := doll.get_child(2) as Label
			if label:
				label.text = str(names.get(id, "Friend"))


func _clean_name(raw: String) -> String:
	var text := raw.strip_edges()
	if text.length() > 16:
		text = text.substr(0, 16)
	if text == "":
		return "Adventurer"
	return text


func _toast(text: String) -> void:
	var hud := _hud()
	if hud and hud.has_method("toast"):
		hud.toast(text)


func _refresh_ui() -> void:
	var hud := _hud()
	if hud and hud.has_method("refresh_online"):
		hud.refresh_online()


func _main_player() -> Player:
	var dungeon := _dungeon()
	if dungeon and dungeon.player:
		return dungeon.player
	var node := get_tree().get_first_node_in_group("player")
	if node is Player:
		return node
	return null


func _dungeon() -> DungeonGenerator:
	var node := get_tree().get_first_node_in_group("dungeon")
	if node is DungeonGenerator:
		return node
	return null


func _hud() -> GameHUD:
	var node := get_tree().get_first_node_in_group("hud")
	if node is GameHUD:
		return node
	return null
