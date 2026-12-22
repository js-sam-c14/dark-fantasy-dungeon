extends Node

const DEFAULT_PORT := 24567
const FIND_PORT := 24568
const PARTY_CAP := 3
const MAX_CLIENTS := 4
const REVIVE_COST := 10

var active := false
var hosting := false
var guest := false
var joining := false
var seeking := false
var port := DEFAULT_PORT
var world_token := 0
var seen_token := 0
var my_name := "Adventurer"
var password := ""
var share_line := ""
var public_ip := ""
var status_text := "Not connected"
var names := {}
var ghosts := {}
var dolls := {}
var puppets := {}
var shot_dolls := {}
var hazard_dolls := {}
var fx_dolls := {}
var prop_nodes := {}
var tombs := {}
var offered_hand: Array = []
var spectating := false
var pose_t := 0.0
var world_t := 0.0
var beacon_t := 0.0
var down := {}
var delve_ready := {}
var delve_arming := false
var waiting_delve := false
var prop_block := 0
var suppress_kit := false
var seek_udp: PacketPeerUDP
var seek_until := 0
var seek_who := ""
var refuse_reason := ""
var gateway: UPNP
var beacon: PacketPeerUDP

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
		return "You — %s\nWaiting for friends. %d/3." % [my_name, names.size()]
	return "%s\n%d/3" % ["\n".join(lines), names.size()]


func host_game(listen_port: int, who: String, secret: String = "") -> String:
	if active:
		return "Already in a session."
	var shown := secret.strip_edges()
	if shown.contains("@"):
		return "Don't put @ in the password."
	var clean := _norm_pass(shown)
	if clean.length() < 3:
		return "Pick a password of at least 3 letters."
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(listen_port, MAX_CLIENTS)
	if err != OK:
		return "Could not open the server."
	multiplayer.multiplayer_peer = peer
	port = listen_port
	password = clean
	my_name = _clean_name(who)
	names = {1: my_name}
	hosting = true
	guest = false
	joining = false
	seeking = false
	active = true
	world_token = 0
	public_ip = _map_router(listen_port)
	_open_beacon()
	if public_ip != "":
		share_line = "%s@%s" % [shown, public_ip]
		status_text = "Server open. Friends on your Wi-Fi join with the password %s.\nFriends elsewhere join with %s." % [shown, share_line]
	else:
		share_line = shown
		status_text = "Server open. Friends on your Wi-Fi join with the password %s.\nPeople outside your Wi-Fi cannot see this server yet." % shown
	_toast("Server open. Send your friends the password.")
	_refresh_ui()
	return ""


func begin_join(line: String, who: String) -> String:
	if hosting or guest:
		return "Already in a session."
	if active or seeking:
		_abort_attempt()
	var parsed := _parse_join(line)
	if str(parsed.get("secret", "")) == "":
		return "Type the host's password."
	password = str(parsed["secret"])
	my_name = _clean_name(who)
	if str(parsed.get("addr", "")) != "":
		return join_game(str(parsed["addr"]), int(parsed["port"]), who, password)
	_close_seek()
	seek_udp = PacketPeerUDP.new()
	if seek_udp.bind(FIND_PORT) != OK:
		seek_udp = null
		return "Could not look for a server on this Wi-Fi. Paste the longer line the host sees."
	seeking = true
	seek_who = my_name
	seek_until = Time.get_ticks_msec() + 1600
	status_text = "Looking for that server..."
	_refresh_ui()
	return ""


func join_game(address: String, listen_port: int, who: String, secret: String = "") -> String:
	if active:
		return "Already in a session."
	var host_ip := address.strip_edges()
	if host_ip == "":
		seeking = false
		return "Type the host's password."
	if host_ip.contains(":"):
		var bits := host_ip.split(":")
		host_ip = bits[0]
		listen_port = int(bits[1])
	if secret.strip_edges() != "":
		password = _norm_pass(secret)
	if password == "":
		seeking = false
		return "Type the host's password."
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host_ip, listen_port)
	if err != OK:
		seeking = false
		return "Could not reach the host."
	multiplayer.multiplayer_peer = peer
	port = listen_port
	my_name = _clean_name(who)
	joining = true
	seeking = false
	hosting = false
	guest = false
	active = true
	status_text = "Joining the server as %s..." % my_name
	_refresh_ui()
	return ""


func leave_session() -> void:
	var was_guest := guest
	seeking = false
	_close_seek()
	_close_beacon()
	_unmap_router()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	hosting = false
	guest = false
	joining = false
	active = false
	password = ""
	share_line = ""
	public_ip = ""
	names.clear()
	down.clear()
	delve_ready.clear()
	delve_arming = false
	waiting_delve = false
	spectating = false
	_free_ghosts()
	_free_views()
	status_text = "Not connected"
	if was_guest:
		_restore_home()
		_toast("Back in your own hall.")
	else:
		_toast("The server is closed.")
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
	_push_props()
	_sync_tombs()


func _process(delta: float) -> void:
	if seeking:
		_poll_seek()
	if not active or multiplayer.multiplayer_peer == null:
		return
	pose_t += delta
	world_t += delta
	if hosting:
		_watch_downed()
		_pulse_beacon(delta)
		if pose_t >= 0.05:
			pose_t = 0.0
			_broadcast_poses()
		if world_t >= 0.1:
			world_t = 0.0
			_broadcast_actors()
			_push_props()
			_broadcast_vitals()
	elif guest:
		if pose_t >= 0.05:
			pose_t = 0.0
			_send_pose()
		_glide_dolls(delta)
		_watch_spectate()


func _on_connected() -> void:
	joining = false
	var kit := {}
	var body := _main_player()
	if body:
		kit = _kit_packet(body)
	hello.rpc_id(1, my_name, kit, password)
	status_text = "Connected. Waiting for the hall."
	_refresh_ui()


func _on_failed() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	seeking = false
	active = false
	joining = false
	hosting = false
	guest = false
	status_text = "Could not reach the host."
	_toast(status_text)
	_refresh_ui()


func _on_server_gone() -> void:
	if not active and refuse_reason == "":
		return
	var why := refuse_reason
	refuse_reason = ""
	var was_live := guest
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	active = false
	guest = false
	joining = false
	seeking = false
	hosting = false
	_free_views()
	if why != "":
		status_text = why
		_toast(why)
	elif was_live:
		status_text = "The host left."
		_restore_home()
		_toast("The host left.")
	else:
		status_text = "Could not join that server."
		_toast(status_text)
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
	delve_ready.erase(id)
	_clear_tomb(id)
	_drop_doll(id)
	if hosting:
		status_text = "Hosting on port %d. %s" % [port, local_addresses()]
		roster.rpc(_roster_packet())
		_sync_delve()
		_sync_tombs()
		retune_party()
	_refresh_ui()


@rpc("any_peer", "reliable")
func hello(who: String, kit: Dictionary, secret: String) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if id <= 0:
		return
	if ghosts.has(id):
		return
	if _norm_pass(secret) != password:
		refuse.rpc_id(id, "Wrong password.")
		_kick_soon(id)
		return
	if names.size() >= PARTY_CAP:
		refuse.rpc_id(id, "That server already has 3 players.")
		_kick_soon(id)
		return
	names[id] = _clean_name(who)
	_spawn_ghost(id, kit)
	welcome.rpc_id(id, _roster_packet(), _pack_world(), id)
	if not offered_hand.is_empty():
		card_hand.rpc_id(id, offered_hand)
	roster.rpc(_roster_packet())
	_toast("%s joined." % names[id])
	retune_party()
	_refresh_ui()


@rpc("authority", "reliable")
func refuse(reason: String) -> void:
	refuse_reason = reason
	status_text = reason
	_toast(reason)
	if not guest:
		seeking = false
		joining = false
		active = false
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
			multiplayer.multiplayer_peer = null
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
	status_text = "In as %s. Host is %s. Only the password has to match." % [my_name, str(names.get(1, "the host"))]
	_toast("You are in as %s." % my_name)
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
		if not spectating:
			body.dead = true
			body.velocity = Vector2.ZERO
			body.set_corpse(true)
			body.set_physics_process(false)
			_begin_spectate()
	elif body.health > 0.0 and body.dead and body.net_role == "guest":
		if spectating:
			return
		body.dead = false
		body.set_corpse(false)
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


@rpc("any_peer", "reliable")
func request_raise(id: int) -> void:
	if not hosting or id <= 0:
		return
	var sender := multiplayer.get_remote_sender_id()
	var reviver: Player = ghosts.get(sender, null)
	if reviver == null or not is_instance_valid(reviver):
		return
	_finish_raise(id, reviver, sender)


@rpc("authority", "reliable")
func notice(text: String) -> void:
	if hosting:
		return
	_toast(text)


@rpc("authority", "reliable")
func raised(x: float, y: float, hp: float, max_hp: float) -> void:
	if hosting:
		return
	_end_spectate(Vector2(x, y), hp, max_hp)


@rpc("authority", "reliable")
func tomb_state(rows: Array) -> void:
	if hosting:
		return
	_apply_tombs(rows)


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


func offer_cards(hand: Array) -> void:
	if not hosting:
		return
	offered_hand = hand.duplicate()
	var hud := _hud()
	if hud and hud.has_method("show_cards"):
		hud.show_cards(hand, true)
	if multiplayer.multiplayer_peer != null:
		card_hand.rpc(hand)


@rpc("authority", "reliable")
func card_hand(hand: Array) -> void:
	if hosting:
		return
	offered_hand = hand.duplicate()
	var hud := _hud()
	if hud and hud.has_method("show_cards"):
		hud.show_cards(hand, false)


func sync_card(id: String) -> void:
	if not hosting:
		return
	offered_hand = []
	for gid in ghosts.keys():
		var ghost: Player = ghosts[gid]
		if ghost == null or not is_instance_valid(ghost):
			continue
		ghost.card_id = id
		ghost._recompute()
	if multiplayer.multiplayer_peer != null:
		card_set.rpc(id)


@rpc("authority", "reliable")
func card_set(id: String) -> void:
	if hosting:
		return
	offered_hand = []
	var dungeon := _dungeon()
	if dungeon and dungeon.has_method("accept_card"):
		dungeon.accept_card(str(id), false, false)


func grant_goods(stims: int, vials: int) -> void:
	if not hosting:
		return
	for gid in ghosts.keys():
		var ghost: Player = ghosts[gid]
		if ghost == null or not is_instance_valid(ghost):
			continue
		ghost.consumables["stimpack"] = int(ghost.consumables.get("stimpack", 0)) + stims
		ghost.consumables["spirit_vial"] = int(ghost.consumables.get("spirit_vial", 0)) + vials
		if multiplayer.multiplayer_peer != null:
			supplies.rpc_id(int(gid), int(ghost.consumables["stimpack"]), int(ghost.consumables["spirit_vial"]), str(ghost.selected_item))


func fill_party(announce: bool) -> void:
	if not hosting:
		return
	var gone: Array = tombs.keys()
	for id in gone:
		_clear_tomb(int(id))
	for id in ghosts.keys():
		var ghost: Player = ghosts[id]
		if ghost == null or not is_instance_valid(ghost):
			continue
		ghost.set_corpse(false)
		ghost.dead = false
		ghost.invuln = 1.2
		ghost.velocity = Vector2.ZERO
		ghost.set_physics_process(true)
		if ghost.has_method("fill_vitals"):
			ghost.fill_vitals()
	if multiplayer.multiplayer_peer != null:
		refilled.rpc(announce)


@rpc("authority", "reliable")
func refilled(announce: bool) -> void:
	if hosting:
		return
	_apply_refill(announce)


func _apply_refill(announce: bool) -> void:
	spectating = false
	var gone: Array = tombs.keys()
	for id in gone:
		_clear_tomb(int(id))
	var body := _main_player()
	if body:
		body.set_corpse(false)
		body.dead = false
		body.velocity = Vector2.ZERO
		body.set_physics_process(true)
		if body.has_method("fill_vitals"):
			body.fill_vitals()
		if body.camera:
			body.camera.position = Vector2.ZERO
			body.camera.position_smoothing_enabled = true
			body.snap_camera()
	var hud := _hud()
	if hud and hud.has_method("hide_downed"):
		hud.hide_downed()
	if announce and hud and hud.has_method("toast"):
		hud.toast("Health and spirit restored.")


@rpc("authority", "reliable")
func party_down(from_heart: bool, place: String, resume: int) -> void:
	if hosting or not guest:
		return
	_apply_refill(false)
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


@rpc("any_peer", "reliable")
func use_prop(id: int) -> void:
	if not hosting or id <= 0:
		return
	var node := _prop_by_id(id)
	if node == null:
		return
	if node is TreasureChest or node is Stairway:
		return
	var dungeon := _dungeon()
	if node is FloorPuzzle and str(node.get("kind")) == "rune":
		if dungeon:
			dungeon.press_rune(node)
	elif node.has_method("interact"):
		node.interact(_main_player())
	_push_props()


@rpc("authority", "unreliable")
func props(token: int, rows: Array, goal: String) -> void:
	if hosting or not guest:
		return
	if token != seen_token:
		return
	_apply_props(rows)
	var hud := _hud()
	if hud and hud.has_method("set_goal"):
		hud.set_goal(goal)


@rpc("any_peer", "reliable")
func delve_ready_rpc(want: bool) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if id <= 0:
		return
	if want:
		delve_ready[id] = true
	else:
		delve_ready.erase(id)
	_sync_delve()


@rpc("authority", "reliable")
func delve_state(ready_n: int, total: int) -> void:
	if hosting:
		return
	_show_delve(ready_n, total)


func queue_depart() -> void:
	var dungeon := _dungeon()
	if dungeon == null or not dungeon.in_lobby or dungeon.traveling:
		return
	if hosting:
		delve_ready[1] = true
		_sync_delve()
		return
	waiting_delve = true
	delve_ready_rpc.rpc_id(1, true)
	var hud := _hud()
	if hud and hud.has_method("show_gate"):
		hud.show_gate(1, maxi(1, names.size()))


func cancel_depart() -> void:
	if hosting:
		delve_ready.erase(1)
		delve_arming = false
		_sync_delve()
		return
	waiting_delve = false
	if guest:
		delve_ready_rpc.rpc_id(1, false)
	var hud := _hud()
	if hud and hud.has_method("hide_gate"):
		hud.hide_gate()


func request_prop(id: int) -> void:
	if not guest or id <= 0:
		return
	var now := Time.get_ticks_msec()
	if now < prop_block:
		return
	prop_block = now + 180
	use_prop.rpc_id(1, id)


func _sync_delve() -> void:
	if not hosting:
		return
	var total := _delve_total()
	var ready_n := _delve_count()
	if multiplayer.multiplayer_peer != null:
		delve_state.rpc(ready_n, total)
	_show_delve(ready_n, total)
	if ready_n >= total and total > 0:
		if not delve_arming:
			delve_arming = true
			get_tree().create_timer(0.45, true).timeout.connect(_launch_delve)
	else:
		delve_arming = false


func _launch_delve() -> void:
	if not delve_arming:
		return
	if _delve_count() < _delve_total():
		delve_arming = false
		_sync_delve()
		return
	delve_arming = false
	delve_ready.clear()
	var hud := _hud()
	if hud and hud.has_method("hide_gate"):
		hud.hide_gate()
	var dungeon := _dungeon()
	if dungeon:
		dungeon._leave_lobby_now()


func _show_delve(ready_n: int, total: int) -> void:
	var mine := false
	if hosting:
		mine = bool(delve_ready.get(1, false))
	else:
		mine = waiting_delve
	var hud := _hud()
	if hud == null:
		return
	if mine and hud.has_method("show_gate"):
		hud.show_gate(ready_n, total)
	elif hud.has_method("hide_gate"):
		hud.hide_gate()


func _delve_total() -> int:
	return maxi(1, names.size())


func _delve_count() -> int:
	var n := 0
	for key in names.keys():
		if bool(delve_ready.get(int(key), false)):
			n += 1
	return n


func _push_props() -> void:
	if not hosting or multiplayer.multiplayer_peer == null:
		return
	var goal := ""
	var dungeon := _dungeon()
	if dungeon:
		goal = dungeon.floor_goal()
	props.rpc(world_token, _pack_props(), goal)


func _pack_props() -> Array:
	var out: Array = []
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return out
	for raw in dungeon.actors.get_children():
		var node := raw as Node2D
		if node == null or not _is_prop(node):
			continue
		var id := _uid(node)
		var kind := _prop_kind(node)
		var text := ""
		var n0 := 0
		var n1 := 0
		var n2 := 0
		if node is TreasureChest:
			n0 = int(node.roll_depth)
			n1 = int(node.roll_luck)
			n2 = int(node.roll_world)
		elif node is Stairway:
			n0 = 1 if node.unlocked else 0
			text = str(node.locked_reason)
		elif node is FloorLever:
			n0 = 1 if node.thrown else 0
		elif node is FloorPuzzle:
			if str(node.kind) == "rune":
				kind = "rune"
				n0 = int(node.index)
				n1 = 1 if node.lit else 0
			else:
				kind = "brazier"
				n0 = 1 if node.lit else 0
		elif node is Portcullis:
			n0 = 1 if node.raised else 0
			text = "x" if node.lift.x != 0.0 else "y"
		out.append([id, kind, node.global_position.x, node.global_position.y, n0, n1, n2, text])
	return out


func _apply_props(rows: Array) -> void:
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return
	var seen := {}
	for row in rows:
		if not (row is Array):
			continue
		var data: Array = row
		if data.size() < 8:
			continue
		var id := int(data[0])
		seen[id] = true
		var node: Node2D = prop_nodes.get(id, null)
		if node == null or not is_instance_valid(node):
			node = _make_prop(data)
			if node == null:
				continue
			prop_nodes[id] = node
		node.global_position = Vector2(float(data[2]), float(data[3]))
		_touch_prop(node, data)
	var stale: Array = []
	for key in prop_nodes.keys():
		if not seen.has(int(key)):
			stale.append(key)
	for key in stale:
		var gone: Node = prop_nodes[key]
		if is_instance_valid(gone):
			gone.queue_free()
		prop_nodes.erase(key)
	if rows.is_empty() or dungeon.net_sigils:
		return
	dungeon.chest_rooms.clear()
	for key in prop_nodes.keys():
		var prop: Node = prop_nodes[key]
		if prop is TreasureChest:
			var room := dungeon.room_at(prop.global_position)
			if room:
				dungeon.chest_rooms.append(room.cell)
	dungeon._paint_sigils()
	dungeon.net_sigils = true


func _make_prop(data: Array) -> Node2D:
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return null
	var kind := str(data[1])
	var node: Node2D = null
	if kind == "chest":
		var chest := TreasureChest.new()
		var owned: Array = []
		var body := _main_player()
		if body and body.has_method("owned_talisman_ids"):
			owned = body.owned_talisman_ids()
		chest.setup(int(data[4]), int(data[5]), int(data[6]), owned)
		node = chest
	elif kind == "stairs":
		var stairs := Stairway.new()
		stairs.net_replica = true
		stairs.setup(dungeon)
		node = stairs
	elif kind == "lever":
		var lever := FloorLever.new()
		lever.net_replica = true
		lever.setup(dungeon)
		node = lever
	elif kind == "brazier" or kind == "rune":
		var plate := FloorPuzzle.new()
		plate.net_replica = true
		plate.setup(dungeon, "rune" if kind == "rune" else "brazier", int(data[4]))
		node = plate
	elif kind == "gate":
		var gate := Portcullis.new()
		gate.setup("e" if str(data[7]) == "x" else "s")
		node = gate
	if node == null:
		return null
	node.set_meta("net_uid", int(data[0]))
	dungeon.actors.add_child(node)
	return node


func _touch_prop(node: Node2D, data: Array) -> void:
	var kind := str(data[1])
	if kind == "stairs" and node is Stairway:
		node.apply_net(int(data[4]) == 1, str(data[7]))
	elif kind == "lever" and node is FloorLever:
		if int(data[4]) == 1:
			node.show_thrown()
	elif kind == "brazier" and node is FloorPuzzle:
		if int(data[4]) == 1:
			node.show_lit()
	elif kind == "rune" and node is FloorPuzzle:
		node.show_rune(int(data[5]) == 1)
	elif kind == "gate" and node is Portcullis:
		if int(data[4]) == 1 and node.has_method("raise"):
			node.raise()


func _prop_by_id(id: int) -> Node:
	var dungeon := _dungeon()
	if dungeon == null or dungeon.actors == null:
		return null
	for node in dungeon.actors.get_children():
		if _is_prop(node) and _uid(node) == id:
			return node
	return null


func _is_prop(node: Node) -> bool:
	return node is TreasureChest or node is Stairway or node is FloorLever or node is FloorPuzzle or node is Portcullis


func _prop_kind(node: Node) -> String:
	if node is TreasureChest:
		return "chest"
	if node is Stairway:
		return "stairs"
	if node is FloorLever:
		return "lever"
	if node is Portcullis:
		return "gate"
	if node is FloorPuzzle:
		return "rune" if str(node.get("kind")) == "rune" else "brazier"
	return ""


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
		if ghost.dead:
			continue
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
	var dungeon_card := ""
	if dungeon.get("card_id") != null:
		dungeon_card = str(dungeon.card_id)
	if dungeon_card != "":
		ghost.card_id = dungeon_card
		ghost._recompute()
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


func _watch_downed() -> void:
	for id in ghosts.keys():
		var ghost: Player = ghosts[id]
		if ghost == null or not is_instance_valid(ghost):
			continue
		if ghost.health <= 0.0 and not ghost.dead:
			ghost._die()
		elif ghost.dead and not tombs.has(int(id)):
			note_down(int(id))


func note_down(id: int) -> void:
	if not hosting or id <= 0:
		return
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost):
		return
	ghost.dead = true
	ghost.set_corpse(true)
	var fresh := not tombs.has(id)
	_ensure_tomb(id, ghost.global_position)
	if not fresh:
		return
	var who := str(names.get(id, "Friend"))
	_toast("%s fell. Stand at the gravestone and press E. Raising them costs %d diamonds." % [who, REVIVE_COST])
	_sync_tombs()


func raise_tomb(id: int, reviver: Player) -> void:
	if not hosting:
		if guest and id > 0:
			request_raise.rpc_id(1, id)
		return
	_finish_raise(id, reviver, 0)


func _finish_raise(id: int, reviver: Player, sender: int) -> void:
	if reviver == null or not is_instance_valid(reviver) or reviver.dead:
		return
	if not tombs.has(id):
		return
	var ghost: Player = ghosts.get(id, null)
	if ghost == null or not is_instance_valid(ghost) or not ghost.dead:
		return
	if reviver.diamonds < REVIVE_COST:
		var line := "You need %d diamonds to raise them." % REVIVE_COST
		if sender > 0:
			notice.rpc_id(sender, line)
		else:
			_toast(line)
		return
	reviver.diamonds -= REVIVE_COST
	reviver.diamonds_changed.emit(reviver.diamonds)
	var spot: Vector2 = (tombs[id] as Node2D).global_position + Vector2(0, 16)
	_clear_tomb(id)
	ghost.set_corpse(false)
	ghost.dead = false
	ghost.invuln = 1.4
	ghost.velocity = Vector2.ZERO
	ghost.set_physics_process(true)
	ghost.global_position = spot
	if ghost.has_method("fill_vitals"):
		ghost.fill_vitals()
	else:
		ghost.health = ghost.max_health
		ghost.spirit = ghost.max_spirit
		ghost.health_changed.emit(ghost.health, ghost.max_health)
		ghost.spirit_changed.emit(ghost.spirit, ghost.max_spirit)
	var who := str(names.get(id, "Friend"))
	if sender > 0:
		_toast("%s raised %s." % [str(names.get(sender, "A friend")), who])
	else:
		_toast("You raised %s." % who)
	notice.rpc("%s is raised." % who)
	raised.rpc_id(id, spot.x, spot.y, ghost.health, ghost.max_health)
	_sync_tombs()


func _ensure_tomb(id: int, at: Vector2) -> void:
	var stone: Gravestone = tombs.get(id, null)
	if stone == null or not is_instance_valid(stone):
		stone = Gravestone.new()
		stone.setup(id, str(names.get(id, "Friend")), REVIVE_COST)
		add_child(stone)
		tombs[id] = stone
	else:
		stone.setup(id, str(names.get(id, "Friend")), REVIVE_COST)
	stone.global_position = at


func _clear_tomb(id: int) -> void:
	var stone: Gravestone = tombs.get(id, null)
	if stone != null and is_instance_valid(stone):
		stone.queue_free()
	tombs.erase(id)


func _sync_tombs() -> void:
	if not hosting or multiplayer.multiplayer_peer == null:
		return
	var rows: Array = []
	for id in tombs.keys():
		var stone: Gravestone = tombs[id]
		if stone == null or not is_instance_valid(stone):
			continue
		rows.append([int(id), stone.global_position.x, stone.global_position.y, stone.who])
	tomb_state.rpc(rows)


func _apply_tombs(rows: Array) -> void:
	var seen := {}
	for row in rows:
		if not (row is Array) or (row as Array).size() < 4:
			continue
		var data: Array = row
		var id := int(data[0])
		seen[id] = true
		var stone: Gravestone = tombs.get(id, null)
		if stone == null or not is_instance_valid(stone):
			stone = Gravestone.new()
			add_child(stone)
			tombs[id] = stone
		stone.setup(id, str(data[3]), REVIVE_COST)
		stone.global_position = Vector2(float(data[1]), float(data[2]))
		if id == multiplayer.get_unique_id():
			_begin_spectate()
	var stale: Array = []
	for key in tombs.keys():
		if not seen.has(int(key)):
			stale.append(key)
	for key in stale:
		_clear_tomb(int(key))


func _begin_spectate() -> void:
	var body := _main_player()
	if body:
		body.dead = true
		body.velocity = Vector2.ZERO
		body.set_corpse(true)
		body.set_physics_process(false)
	if spectating:
		return
	spectating = true
	var hud := _hud()
	if hud and hud.has_method("show_downed"):
		hud.show_downed()


func _watch_spectate() -> void:
	if not spectating:
		return
	var body := _main_player()
	if body == null or body.camera == null:
		return
	var host_doll: Node2D = dolls.get(1, null)
	if host_doll == null or not is_instance_valid(host_doll):
		return
	body.camera.position_smoothing_enabled = false
	body.camera.global_position = host_doll.global_position


func _end_spectate(at: Vector2, hp: float, max_hp: float) -> void:
	spectating = false
	var body := _main_player()
	if body:
		body.set_corpse(false)
		body.dead = false
		body.invuln = 1.4
		body.velocity = Vector2.ZERO
		body.set_physics_process(true)
		body.global_position = at
		if body.has_method("fill_vitals"):
			body.fill_vitals()
		else:
			body.max_health = max_hp
			body.health = hp
			body.health_changed.emit(body.health, body.max_health)
		if body.camera:
			body.camera.position = Vector2.ZERO
			body.camera.position_smoothing_enabled = true
		body.snap_camera()
	var hud := _hud()
	if hud and hud.has_method("hide_downed"):
		hud.hide_downed()
	_toast("You are raised.")


func party_extra() -> int:
	if not active:
		return 0
	return maxi(0, names.size() - 1)


func retune_party() -> void:
	var extra := party_extra()
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("enemies"):
		if not (node is Enemy):
			continue
		var prev := int(node.get_meta("party_extra", 0))
		if prev == extra:
			continue
		var old_hp := 1.0 + float(prev) * 0.12
		var new_hp := 1.0 + float(extra) * 0.12
		var old_dmg := 1.0 + float(prev) * 0.08
		var new_dmg := 1.0 + float(extra) * 0.08
		node.max_health = float(node.max_health) / old_hp * new_hp
		node.health = minf(float(node.health) / old_hp * new_hp, node.max_health)
		node.damage = float(node.damage) / old_dmg * new_dmg
		if bool(node.get("is_boss")):
			var old_chunk := 1.0 + float(prev) * 0.5
			var new_chunk := 1.0 + float(extra) * 0.5
			node.max_health = float(node.max_health) / old_chunk * new_chunk
			node.health = minf(float(node.health) / old_chunk * new_chunk, node.max_health)
		node.set_meta("party_extra", extra)
		if node.has_signal("health_changed"):
			node.health_changed.emit(node.health, node.max_health)
	var dungeon := _dungeon()
	if dungeon and dungeon.has_method("reinforce_party"):
		dungeon.reinforce_party(extra)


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
			var spot := host_body.global_position + Vector2(30.0 * float(n), 8.0)
			ghost.global_position = spot
			if tombs.has(int(id)) and is_instance_valid(tombs[id]):
				(tombs[id] as Node2D).global_position = spot
			n += 1
			continue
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
		"props": _pack_props(),
		"card": dungeon.card_id if dungeon else "",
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
	prop_nodes.clear()
	dungeon.net_sigils = false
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
	_apply_props(packet.get("props", []))
	if dungeon.has_method("accept_card"):
		dungeon.accept_card(str(packet.get("card", "")), false, true)
	waiting_delve = false
	var gate := _hud()
	if gate and gate.has_method("hide_gate"):
		gate.hide_gate()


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
	for id in prop_nodes.keys():
		if is_instance_valid(prop_nodes[id]):
			prop_nodes[id].queue_free()
	prop_nodes.clear()
	for id in tombs.keys():
		if is_instance_valid(tombs[id]):
			tombs[id].queue_free()
	tombs.clear()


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


func _abort_attempt() -> void:
	if hosting or guest:
		return
	_close_seek()
	seeking = false
	joining = false
	active = false
	refuse_reason = ""
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null


func _poll_seek() -> void:
	if seek_udp == null:
		seeking = false
		return
	var want := _pass_hash(password)
	while seek_udp.get_available_packet_count() > 0:
		var raw := seek_udp.get_packet()
		var ip := str(seek_udp.get_packet_ip())
		var text := raw.get_string_from_utf8()
		var bits := text.split("|")
		if bits.size() < 3 or bits[0] != "DFD1" or bits[1] != want:
			continue
		if ip == "" or ip.contains(":"):
			continue
		var listen := int(bits[2])
		if listen < 1 or listen > 65535:
			listen = DEFAULT_PORT
		_close_seek()
		seeking = false
		var err := join_game(ip, listen, seek_who, password)
		if err != "":
			status_text = err
			_toast(err)
			_refresh_ui()
		return
	if Time.get_ticks_msec() < seek_until:
		return
	_close_seek()
	seeking = false
	status_text = "No server with that password on this Wi-Fi. If they are somewhere else, paste the longer line the host sees."
	_toast(status_text)
	_refresh_ui()


func _close_seek() -> void:
	if seek_udp != null:
		seek_udp.close()
		seek_udp = null


func _norm_pass(raw: String) -> String:
	return raw.strip_edges().to_lower()


func _pass_hash(raw: String) -> String:
	return _norm_pass(raw).sha256_text()


func _parse_join(line: String) -> Dictionary:
	var text := line.strip_edges()
	var secret := text
	var addr := ""
	var listen := DEFAULT_PORT
	var at := text.find("@")
	if at >= 0:
		secret = text.substr(0, at).strip_edges()
		var rest := text.substr(at + 1).strip_edges()
		if rest.contains(":"):
			var bits := rest.split(":")
			addr = bits[0]
			listen = int(bits[1])
		else:
			addr = rest
	if listen < 1 or listen > 65535:
		listen = DEFAULT_PORT
	return {"secret": _norm_pass(secret), "addr": addr, "port": listen}


func _open_beacon() -> void:
	_close_beacon()
	beacon = PacketPeerUDP.new()
	if beacon.bind(FIND_PORT) != OK:
		beacon = null
		return
	beacon.set_broadcast_enabled(true)


func _close_beacon() -> void:
	if beacon != null:
		beacon.close()
		beacon = null


func _pulse_beacon(delta: float) -> void:
	if beacon == null or password == "":
		return
	beacon_t += delta
	if beacon_t < 0.4:
		return
	beacon_t = 0.0
	var msg := "DFD1|%s|%d" % [_pass_hash(password), port]
	var bytes := msg.to_utf8_buffer()
	beacon.set_dest_address("255.255.255.255", FIND_PORT)
	beacon.put_packet(bytes)
	for raw in IP.get_local_addresses():
		var addr := str(raw)
		if addr.contains(":") or addr.begins_with("127."):
			continue
		var parts := addr.split(".")
		if parts.size() != 4:
			continue
		parts[3] = "255"
		beacon.set_dest_address(".".join(parts), FIND_PORT)
		beacon.put_packet(bytes)


func _map_router(listen_port: int) -> String:
	gateway = UPNP.new()
	var found := gateway.discover(1200, 2, "InternetGatewayDevice")
	if found != OK:
		gateway = null
		return ""
	if gateway.add_port_mapping(listen_port, listen_port, "Dungeons and Shapes", "UDP") != OK:
		gateway = null
		return ""
	var ip := str(gateway.query_external_address()).strip_edges()
	if not _routable(ip):
		return ""
	return ip


func _unmap_router() -> void:
	if gateway != null:
		gateway.delete_port_mapping(port, "UDP")
		gateway = null
	public_ip = ""


func _routable(ip: String) -> bool:
	if ip == "" or ip.contains(":") or ip.begins_with("0.") or ip.begins_with("127.") or ip.begins_with("10.") or ip.begins_with("192.168.") or ip.begins_with("169.254."):
		return false
	if ip.begins_with("172."):
		var parts := ip.split(".")
		if parts.size() > 1:
			var second := int(parts[1])
			if second >= 16 and second <= 31:
				return false
	return ip.split(".").size() == 4


func _kick_soon(id: int) -> void:
	get_tree().create_timer(0.35, true).timeout.connect(_kick_peer.bind(id))


func _kick_peer(id: int) -> void:
	if multiplayer.multiplayer_peer == null:
		return
	if not multiplayer.get_peers().has(id):
		return
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		(peer as ENetMultiplayerPeer).disconnect_peer(id)


func _clean_name(raw: String) -> String:
	var text := raw.strip_edges().replace("@", "")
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
