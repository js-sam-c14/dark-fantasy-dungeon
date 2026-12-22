extends CharacterBody2D
class_name Enemy

signal died
signal health_changed(current: float, maximum: float)

var archetype := "skeleton"
var variant_id := "normal"
var floor_index := 1
var elite := false
var alive := true
var display_name := "Enemy"
var max_health := 30.0
var health := 30.0
var damage := 8.0
var speed := 90.0
var attack_range := 46.0
var attack_cooldown := 1.0
var windup := 0.32
var spirit_drop := 4.0
var sprite_height := 64.0
var body_radius := 12.0
var is_ranged := false
var is_boss := false
var shot_speed := 280.0
var shot_radius := 7.0
var shot_color := Color(0.9, 0.75, 0.4)
var shot_style := "bolt"
var shot_life := 1.15
var shot_pierce := 1
var shape_kind := "square"
var tint := Color(0.78, 0.74, 0.66)
var world_seen := ""
var net_puppet := false

var sprite: Sprite2D
var telegraph: Line2D
var base_scale := Vector2.ONE
var foot := -6.0
var flash := 0.0
var hit_scale := 1.0
var hit_cd := 0.0
var knockback_time := 0.0
var knockback_velocity := Vector2.ZERO
var windup_left := 0.0
var attack_wait := 0.35
var wants_separate := true
var warning := false
var alert := false
var alert_left := 0.0
var hp_root: Node2D
var hp_fill: Polygon2D
var bar_half := 11.0
var step_wait := 0.0
var chill_left := 0.0
var burn_left := 0.0
var burn_tick := 0.0
var burn_dmg := 0.0


func _ready() -> void:
	_load_stats()
	_build()
	health_changed.emit(health, max_health)


func _load_stats() -> void:
	var row := _row(archetype)
	display_name = row["name"]
	shape_kind = str(row["shape"])
	tint = row["tint"] as Color
	_apply_world()
	var scale := _world_scale()
	var hp_m := scale.x
	var dmg_m := scale.y
	if elite:
		hp_m *= 1.28
		dmg_m *= 1.12
		display_name = "Elite " + display_name
	var mood_m := _mood_scale()
	hp_m *= mood_m
	dmg_m *= mood_m
	max_health = float(row["hp"]) * hp_m
	health = max_health
	damage = float(row["dmg"]) * dmg_m
	var bump := _party_bump()
	max_health *= bump.x
	damage *= bump.y
	health = max_health
	speed = float(row["speed"])
	attack_range = float(row["range"])
	attack_cooldown = float(row["cd"]) * 0.9
	windup = float(row["windup"])
	spirit_drop = float(row["spirit"])
	sprite_height = float(row["height"])
	body_radius = float(row["radius"])
	is_ranged = bool(row["ranged"])
	shot_speed = float(row["shot"])
	shot_radius = float(row["shot_r"])
	shot_color = row["shot_c"] as Color
	_tint_world_shot()
	_world_shot()
	_flavor_stats()
	_apply_variant()


func _party_bump() -> Vector2:
	var extra := 0
	var tree := get_tree()
	if tree != null:
		var coop := tree.get_first_node_in_group("coop")
		if coop and coop.has_method("party_extra"):
			extra = int(coop.party_extra())
	set_meta("party_extra", extra)
	return Vector2(1.0 + float(extra) * 0.12, 1.0 + float(extra) * 0.08)


func _world_scale() -> Vector2:
	var world_i := 0
	var local := 1
	var tree := get_tree()
	if tree != null:
		var node := tree.get_first_node_in_group("dungeon")
		if node != null:
			world_i = clampi(int(node.get("world_index")), 0, 3)
			local = maxi(1, int(node.get("depth")))
	var hp_powers: Array[float] = [1.0, 1.34, 1.68, 2.02]
	var dmg_powers: Array[float] = [1.0, 1.42, 1.95, 2.55]
	var hp := hp_powers[world_i] * (1.0 + float(local - 1) * 0.03)
	var dmg := dmg_powers[world_i] * (1.0 + float(local - 1) * 0.038)
	return Vector2(hp, dmg)


func _world_shot() -> void:
	shot_style = "bolt"
	shot_life = 1.15
	shot_pierce = 1
	if world_seen == "tombs":
		if archetype == "archer":
			shot_style = "orb"
			shot_speed *= 0.58
			shot_radius *= 2.15
			shot_life = 1.5
			shot_color = Color(0.9, 0.66, 0.26)
		elif archetype == "mage":
			shot_style = "star"
			shot_speed *= 0.78
			shot_life = 1.25
			shot_color = Color(1.0, 0.74, 0.28)
		elif archetype == "wraith":
			shot_style = "shard"
			shot_speed *= 1.05
			shot_radius *= 0.8
			shot_color = Color(0.82, 0.62, 0.32)
		elif archetype == "hexer":
			shot_style = "hex"
			shot_color = Color(0.95, 0.55, 0.2)
	elif world_seen == "basements":
		if archetype == "archer":
			shot_style = "shard"
			shot_speed *= 1.35
			shot_radius *= 0.62
			shot_life = 0.85
			shot_color = Color(0.72, 0.8, 0.68)
		elif archetype == "mage":
			shot_style = "orb"
			shot_speed *= 0.7
			shot_radius *= 1.7
			shot_life = 1.35
			shot_color = Color(0.45, 0.9, 0.55)
		elif archetype == "wraith":
			shot_style = "frost"
			shot_color = Color(0.62, 0.95, 0.78)
		elif archetype == "hexer":
			shot_style = "cinder"
			shot_speed *= 0.85
			shot_color = Color(0.55, 0.95, 0.4)
	elif world_seen == "pit":
		if archetype == "archer":
			shot_style = "shard"
			shot_speed *= 1.22
			shot_radius *= 0.7
			shot_life = 0.8
			shot_color = Color(0.68, 0.74, 0.82)
		elif archetype == "mage":
			shot_style = "orb"
			shot_speed *= 0.62
			shot_radius *= 1.8
			shot_life = 1.45
			shot_color = Color(0.22, 0.36, 0.5)
		elif archetype == "wraith":
			shot_style = "frost"
			shot_color = Color(0.55, 0.72, 0.9)
		elif archetype == "hexer":
			shot_style = "hex"
			shot_color = Color(0.5, 0.28, 0.2)
	else:
		if archetype == "archer":
			shot_style = "bone"
			shot_color = Color(0.9, 0.82, 0.64)
		elif archetype == "mage":
			shot_style = "cinder"
			shot_color = Color(0.85, 0.42, 0.22)
		elif archetype == "wraith":
			shot_style = "frost"
			shot_color = Color(0.7, 0.82, 1.0)
		elif archetype == "hexer":
			shot_style = "hex"


func _apply_world() -> void:
	var node := get_tree().get_first_node_in_group("dungeon")
	if node == null:
		return
	var wid := str(node.get("world"))
	world_seen = wid
	display_name = _world_creature(wid, archetype)
	if wid == "tombs":
		tint = tint.lerp(Color(0.86, 0.66, 0.32), 0.55)
		if archetype == "skeleton" or archetype == "mage" or archetype == "knight":
			shape_kind = "circle"
		elif archetype == "demon":
			shape_kind = "diamond"
		elif archetype == "crawler":
			shape_kind = "triangle"
	elif wid == "basements":
		tint = tint.lerp(Color(0.32, 0.48, 0.4), 0.5)
		if archetype == "brute" or archetype == "sentinel" or archetype == "knight":
			shape_kind = "square"
		elif archetype == "imp" or archetype == "lurker":
			shape_kind = "shard"
	elif wid == "pit":
		tint = tint.lerp(Color(0.42, 0.5, 0.58), 0.5)
		if archetype == "skeleton" or archetype == "knight" or archetype == "brute":
			shape_kind = "square"
		elif archetype == "crawler" or archetype == "imp":
			shape_kind = "triangle"
		elif archetype == "wraith":
			shape_kind = "crescent"
	else:
		tint = tint.lerp(Color(0.74, 0.68, 0.6), 0.2)


func _flavor_stats() -> void:
	if world_seen == "tombs":
		if archetype == "crawler":
			speed *= 1.12
		elif archetype == "wraith":
			speed *= 1.06
	elif world_seen == "basements":
		speed *= 0.96
		if archetype == "brute" or archetype == "knight" or archetype == "sentinel":
			max_health *= 1.06
			health = max_health
	elif world_seen == "pit":
		if archetype == "knight" or archetype == "brute" or archetype == "sentinel":
			speed *= 0.92
			max_health *= 1.08
			health = max_health
		elif archetype == "crawler" or archetype == "lurker":
			speed *= 1.1


func _world_creature(wid: String, id: String) -> String:
	if wid == "tombs":
		match id:
			"archer":
				return "Sand Archer"
			"crawler":
				return "Scarab"
			"demon":
				return "Jackal"
			"mage":
				return "Tomb Priest"
			"brute":
				return "Wrap Golem"
			"wraith":
				return "Dust Wraith"
			"knight":
				return "Anubite"
			"imp":
				return "Sand Imp"
			"sentinel":
				return "Obelisk"
			"hexer":
				return "Sun Hexer"
			"revenant":
				return "Cursed Pharaoh"
			"lurker":
				return "Dune Stalker"
			"colossus":
				return "Sand Colossus"
			_:
				return "Mummy"
	if wid == "basements":
		match id:
			"archer":
				return "Riveter"
			"crawler":
				return "Pipe Rat"
			"demon":
				return "Leak"
			"mage":
				return "Boiler Mage"
			"brute":
				return "Boiler Brute"
			"wraith":
				return "Steam Wraith"
			"knight":
				return "Valve Knight"
			"imp":
				return "Spark"
			"sentinel":
				return "Cistern"
			"hexer":
				return "Gauge Hexer"
			"revenant":
				return "Rust Revenant"
			"lurker":
				return "Sump Lurker"
			"colossus":
				return "Furnace"
			_:
				return "Pipe Slave"
	if wid == "pit":
		match id:
			"archer":
				return "Grate Bowman"
			"crawler":
				return "Pit Leech"
			"demon":
				return "Gaoler"
			"mage":
				return "Drip Witch"
			"brute":
				return "Iron Brute"
			"wraith":
				return "Damp Wraith"
			"knight":
				return "Cell Knight"
			"imp":
				return "Gutter Imp"
			"sentinel":
				return "The Gate"
			"hexer":
				return "Iron Hexer"
			"revenant":
				return "Pit Revenant"
			"lurker":
				return "Grate Lurker"
			"colossus":
				return "Oubliette"
			_:
				return "Chain Slave"
	match id:
		"archer":
			return "Crypt Archer"
		"crawler":
			return "Grave Crawler"
		"demon":
			return "Chapel Demon"
		"mage":
			return "Ash Mage"
		"brute":
			return "Ossuary Brute"
		"wraith":
			return "Crypt Wraith"
		"knight":
			return "Crypt Knight"
		"imp":
			return "Bone Imp"
		"sentinel":
			return "Ossuary Sentinel"
		"hexer":
			return "Grave Hexer"
		"revenant":
			return "Crypt Revenant"
		"lurker":
			return "Chapel Lurker"
		"colossus":
			return "Bone Colossus"
		_:
			return "Bone Slave"


func _tint_world_shot() -> void:
	var node := get_tree().get_first_node_in_group("dungeon")
	if node == null:
		return
	var wid := str(node.get("world"))
	if wid == "tombs":
		shot_color = shot_color.lerp(Color(1.0, 0.74, 0.32), 0.45)
	elif wid == "basements":
		shot_color = shot_color.lerp(Color(0.45, 0.95, 0.55), 0.4)
	elif wid == "pit":
		shot_color = shot_color.lerp(Color(0.45, 0.62, 0.8), 0.4)


func _apply_variant() -> void:
	match variant_id:
		"swift":
			speed *= 1.22
			max_health *= 0.86
			tint = tint.lerp(Color(0.35, 0.9, 0.5), 0.7)
			display_name = "Swift " + display_name
		"brutal":
			damage *= 1.22
			speed *= 0.9
			tint = tint.lerp(Color(0.9, 0.18, 0.16), 0.72)
			display_name = "Brutal " + display_name
		"warded":
			max_health *= 1.3
			speed *= 0.88
			tint = tint.lerp(Color(0.4, 0.58, 1.0), 0.7)
			display_name = "Warded " + display_name
		"hexed":
			damage *= 1.12
			speed *= 1.08
			tint = tint.lerp(Color(0.7, 0.35, 0.95), 0.72)
			display_name = "Hexed " + display_name
		"normal", _:
			pass
	health = max_health


func _row(id: String) -> Dictionary:
	match id:
		"archer":
			return {"name": "Archer", "hp": 32.0, "dmg": 10.0, "speed": 76.0, "range": 255.0, "cd": 1.2, "windup": 0.32, "spirit": 8.0, "height": 58.0, "radius": 11.0, "ranged": true, "shape": "triangle", "tint": Color(0.72, 0.66, 0.5), "shot": 310.0, "shot_r": 4.5, "shot_c": Color(0.95, 0.78, 0.4)}
		"demon":
			return {"name": "Demon", "hp": 58.0, "dmg": 16.0, "speed": 136.0, "range": 54.0, "cd": 0.68, "windup": 0.2, "spirit": 9.0, "height": 62.0, "radius": 13.0, "ranged": false, "shape": "diamond", "tint": Color(0.78, 0.22, 0.18), "shot": 280.0, "shot_r": 6.0, "shot_c": Color(1.0, 0.3, 0.2)}
		"mage":
			return {"name": "Mage", "hp": 36.0, "dmg": 13.0, "speed": 70.0, "range": 245.0, "cd": 1.3, "windup": 0.4, "spirit": 9.0, "height": 60.0, "radius": 12.0, "ranged": true, "shape": "circle", "tint": Color(0.5, 0.38, 0.82), "shot": 290.0, "shot_r": 7.0, "shot_c": Color(0.6, 0.45, 1.2)}
		"brute":
			return {"name": "Brute", "hp": 118.0, "dmg": 22.0, "speed": 56.0, "range": 68.0, "cd": 1.4, "windup": 0.58, "spirit": 12.0, "height": 78.0, "radius": 18.0, "ranged": false, "shape": "square", "tint": Color(0.45, 0.32, 0.28), "shot": 240.0, "shot_r": 6.0, "shot_c": Color(1, 0.4, 0.3)}
		"crawler":
			return {"name": "Crawler", "hp": 24.0, "dmg": 9.0, "speed": 168.0, "range": 44.0, "cd": 0.58, "windup": 0.16, "spirit": 7.0, "height": 42.0, "radius": 9.0, "ranged": false, "shape": "triangle", "tint": Color(0.55, 0.62, 0.38), "shot": 240.0, "shot_r": 4.0, "shot_c": Color(0.7, 0.8, 0.4)}
		"wraith":
			return {"name": "Wraith", "hp": 30.0, "dmg": 12.0, "speed": 120.0, "range": 225.0, "cd": 1.05, "windup": 0.28, "spirit": 9.0, "height": 56.0, "radius": 11.0, "ranged": true, "shape": "diamond", "tint": Color(0.62, 0.72, 0.9), "shot": 350.0, "shot_r": 5.0, "shot_c": Color(0.7, 0.85, 1.3)}
		"knight":
			return {"name": "Knight", "hp": 90.0, "dmg": 17.0, "speed": 62.0, "range": 64.0, "cd": 1.1, "windup": 0.42, "spirit": 11.0, "height": 70.0, "radius": 15.0, "ranged": false, "shape": "square", "tint": Color(0.35, 0.4, 0.5), "shot": 240.0, "shot_r": 5.0, "shot_c": Color(0.7, 0.75, 0.9)}
		"imp":
			return {"name": "Imp", "hp": 34.0, "dmg": 12.0, "speed": 186.0, "range": 42.0, "cd": 0.48, "windup": 0.12, "spirit": 8.0, "height": 40.0, "radius": 8.0, "ranged": false, "shape": "shard", "tint": Color(0.86, 0.32, 0.16), "shot": 240.0, "shot_r": 4.0, "shot_c": Color(1.0, 0.4, 0.2)}
		"sentinel":
			return {"name": "Sentinel", "hp": 168.0, "dmg": 22.0, "speed": 40.0, "range": 72.0, "cd": 1.28, "windup": 0.52, "spirit": 13.0, "height": 88.0, "radius": 16.0, "ranged": false, "shape": "pillar", "tint": Color(0.42, 0.48, 0.58), "shot": 220.0, "shot_r": 5.0, "shot_c": Color(0.7, 0.75, 0.85)}
		"hexer":
			return {"name": "Hexer", "hp": 52.0, "dmg": 17.0, "speed": 62.0, "range": 248.0, "cd": 1.12, "windup": 0.36, "spirit": 11.0, "height": 58.0, "radius": 11.0, "ranged": true, "shape": "eye", "tint": Color(0.48, 0.22, 0.62), "shot": 300.0, "shot_r": 6.5, "shot_c": Color(0.72, 0.32, 1.15)}
		"revenant":
			return {"name": "Revenant", "hp": 142.0, "dmg": 26.0, "speed": 74.0, "range": 64.0, "cd": 0.92, "windup": 0.34, "spirit": 14.0, "height": 74.0, "radius": 15.0, "ranged": false, "shape": "star", "tint": Color(0.78, 0.68, 0.42), "shot": 240.0, "shot_r": 5.0, "shot_c": Color(0.95, 0.8, 0.4)}
		"lurker":
			return {"name": "Lurker", "hp": 78.0, "dmg": 24.0, "speed": 164.0, "range": 46.0, "cd": 0.58, "windup": 0.14, "spirit": 12.0, "height": 50.0, "radius": 10.0, "ranged": false, "shape": "crescent", "tint": Color(0.18, 0.42, 0.4), "shot": 260.0, "shot_r": 4.0, "shot_c": Color(0.3, 0.8, 0.7)}
		"colossus":
			return {"name": "Colossus", "hp": 240.0, "dmg": 32.0, "speed": 38.0, "range": 82.0, "cd": 1.55, "windup": 0.7, "spirit": 16.0, "height": 100.0, "radius": 20.0, "ranged": false, "shape": "pillar", "tint": Color(0.32, 0.28, 0.3), "shot": 200.0, "shot_r": 7.0, "shot_c": Color(0.8, 0.4, 0.3)}
		_:
			return {"name": "Skeleton", "hp": 42.0, "dmg": 11.0, "speed": 98.0, "range": 56.0, "cd": 0.9, "windup": 0.28, "spirit": 7.0, "height": 60.0, "radius": 12.0, "ranged": false, "shape": "square", "tint": Color(0.78, 0.74, 0.64), "shot": 260.0, "shot_r": 5.0, "shot_c": Color(0.9, 0.8, 0.5)}


func _build() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var shape := CircleShape2D.new()
	shape.radius = body_radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	_add_shadow()
	sprite = Sprite2D.new()
	sprite.texture = Art.shape_texture(shape_kind, tint)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.scale = Vector2.ONE * (sprite_height / 48.0)
	add_child(sprite)
	base_scale = sprite.scale
	foot = 4.0
	sprite.position = Vector2(0, foot)
	telegraph = Line2D.new()
	telegraph.width = 2.0
	telegraph.default_color = Color(1.0, 0.28, 0.18, 0.9)
	telegraph.joint_mode = Line2D.LINE_JOINT_ROUND
	telegraph.begin_cap_mode = Line2D.LINE_CAP_ROUND
	telegraph.end_cap_mode = Line2D.LINE_CAP_ROUND
	telegraph.visible = false
	telegraph.z_index = -1
	add_child(telegraph)
	add_to_group("enemies")
	_add_hp_bar()
	_dress_world()


func _dress_world() -> void:
	if is_boss or world_seen == "":
		return
	var dress := Node2D.new()
	dress.name = "Dress"
	dress.z_index = 2
	dress.position = Vector2(0, 2)
	add_child(dress)
	if world_seen == "tombs":
		_bandages(dress)
		if archetype == "crawler":
			_scarab(dress)
		elif archetype == "demon":
			_snout(dress)
	elif world_seen == "basements":
		_pipes(dress)
	elif world_seen == "pit":
		_chains(dress)
	else:
		_ribs(dress)


func _bandages(host: Node2D) -> void:
	var cloth := Color(0.9, 0.82, 0.64, 0.96)
	var shade := Color(0.62, 0.5, 0.34, 0.96)
	for i in 3:
		var band := Polygon2D.new()
		var y := -8.0 + float(i) * 6.0
		var reach := body_radius * 0.92
		band.polygon = PackedVector2Array([
			Vector2(-reach, y - 1.3),
			Vector2(reach, y - 1.7),
			Vector2(reach * 0.82, y + 1.2),
			Vector2(-reach * 0.78, y + 1.4),
		])
		band.color = cloth if i != 1 else shade
		host.add_child(band)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([
		Vector2(body_radius * 0.15, 2),
		Vector2(body_radius * 1.45, 7),
		Vector2(body_radius * 1.2, 10),
		Vector2(0, 6),
	])
	tail.color = cloth
	host.add_child(tail)


func _scarab(host: Node2D) -> void:
	var shell := Polygon2D.new()
	shell.polygon = PackedVector2Array([
		Vector2(-9, -1), Vector2(0, -11), Vector2(9, -1), Vector2(6, 5), Vector2(-6, 5)
	])
	shell.color = Color(0.48, 0.32, 0.14, 0.96)
	host.add_child(shell)
	var stripe := Polygon2D.new()
	stripe.polygon = PackedVector2Array([
		Vector2(-1.1, -9), Vector2(1.1, -9), Vector2(1.1, 4), Vector2(-1.1, 4)
	])
	stripe.color = Color(0.16, 0.1, 0.06)
	host.add_child(stripe)


func _snout(host: Node2D) -> void:
	var snout := Polygon2D.new()
	snout.polygon = PackedVector2Array([
		Vector2(-3, -8), Vector2(3, -8), Vector2(0, -16)
	])
	snout.color = Color(0.42, 0.28, 0.14)
	host.add_child(snout)


func _pipes(host: Node2D) -> void:
	var pipe := Polygon2D.new()
	var reach := body_radius + 2.0
	pipe.polygon = PackedVector2Array([
		Vector2(-reach, -2.2), Vector2(reach, -2.2), Vector2(reach, 2.2), Vector2(-reach, 2.2)
	])
	pipe.color = Color(0.42, 0.55, 0.46)
	host.add_child(pipe)
	var valve := Polygon2D.new()
	valve.polygon = PackedVector2Array([
		Vector2(-5, -11), Vector2(5, -11), Vector2(5, -5), Vector2(-5, -5)
	])
	valve.color = Color(0.62, 0.46, 0.22)
	host.add_child(valve)
	var wheel := Polygon2D.new()
	wheel.polygon = PackedVector2Array([
		Vector2(-1, -14), Vector2(1, -14), Vector2(1, -2), Vector2(-1, -2)
	])
	wheel.color = Color(0.75, 0.62, 0.32)
	host.add_child(wheel)
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var rivet := Polygon2D.new()
		rivet.polygon = PackedVector2Array([
			Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(1.3, 1.3), Vector2(-1.3, 1.3)
		])
		rivet.position = Vector2(side * body_radius * 0.45, 0)
		rivet.color = Color(0.82, 0.76, 0.55)
		host.add_child(rivet)


func _chains(host: Node2D) -> void:
	var iron := Color(0.62, 0.66, 0.7, 0.95)
	for i in 3:
		var link := Polygon2D.new()
		var y := -9.0 + float(i) * 7.0
		link.polygon = PackedVector2Array([
			Vector2(-3.4, y - 2.1), Vector2(3.4, y - 2.1), Vector2(3.4, y + 2.1), Vector2(-3.4, y + 2.1)
		])
		link.color = iron
		host.add_child(link)
	var cuff := Polygon2D.new()
	var reach := body_radius * 0.85
	cuff.polygon = PackedVector2Array([
		Vector2(-reach, 4), Vector2(-reach + 6.0, 4), Vector2(-reach + 6.0, 8), Vector2(-reach, 8)
	])
	cuff.color = Color(0.35, 0.38, 0.42)
	host.add_child(cuff)


func _ribs(host: Node2D) -> void:
	for i in 2:
		var rib := Polygon2D.new()
		var y := -3.0 + float(i) * 6.0
		var reach := body_radius * 0.62
		rib.polygon = PackedVector2Array([
			Vector2(-reach, y), Vector2(reach, y), Vector2(reach * 0.9, y + 1.5), Vector2(-reach * 0.9, y + 1.5)
		])
		rib.color = Color(0.92, 0.88, 0.78, 0.92)
		host.add_child(rib)
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var eye := Polygon2D.new()
		eye.polygon = PackedVector2Array([
			Vector2(-1.6, -1.4), Vector2(1.6, -1.4), Vector2(1.6, 1.4), Vector2(-1.6, 1.4)
		])
		eye.position = Vector2(side * 3.2, -9)
		eye.color = Color(0.12, 0.08, 0.08)
		host.add_child(eye)


func _add_shadow() -> void:
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-body_radius, 6), Vector2(body_radius, 6), Vector2(body_radius * 0.7, 12), Vector2(-body_radius * 0.7, 12)
	])
	shadow.color = Color(0, 0, 0, 0.4)
	shadow.z_index = -2
	add_child(shadow)


func _physics_process(delta: float) -> void:
	if net_puppet:
		flash = maxf(flash - delta, 0.0)
		_animate(delta)
		return
	if not alive:
		return
	flash = maxf(flash - delta, 0.0)
	hit_cd = maxf(hit_cd - delta, 0.0)
	chill_left = maxf(chill_left - delta, 0.0)
	if burn_left > 0.0:
		burn_left = maxf(burn_left - delta, 0.0)
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.42
			_tick_burn()
	_ai(delta)
	if knockback_time > 0.0:
		velocity = knockback_velocity
		knockback_time -= delta
	elif wants_separate:
		_separate()
	if chill_left > 0.0 and knockback_time <= 0.0:
		velocity *= 0.45
	move_and_slide()
	_footsteps(delta)
	_animate(delta)


func _ai(delta: float) -> void:
	if is_ranged:
		_ranged_ai(delta)
	else:
		_melee_ai(delta)


func _player():
	var best = null
	var best_d := 100000.0
	var tree := get_tree()
	if tree == null:
		return null
	for node in Player.living_bodies(tree):
		var d := global_position.distance_to(node.global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func _melee_ai(delta: float) -> void:
	wants_separate = true
	warning = false
	var p = _player()
	if p == null or p.dead:
		velocity = Vector2.ZERO
		_hide_telegraph()
		return
	var to: Vector2 = p.global_position - global_position
	var dist := to.length()
	var dir := to.normalized() if dist > 1.0 else Vector2.RIGHT
	var see: bool = dist < 520.0 and not _wall_between(p.global_position)
	_update_alert(delta, see)
	if windup_left > 0.0:
		windup_left -= delta
		wants_separate = false
		warning = true
		velocity = Vector2.ZERO
		_show_telegraph(attack_range + 4.0)
		if windup_left <= 0.0:
			_hide_telegraph()
			warning = false
			if dist <= attack_range + 8.0 and not p.dead and not _wall_between(p.global_position):
				p.take_damage(damage * randf_range(0.92, 1.08), "melee")
				Vfx.slash(get_tree().current_scene, global_position, dir, attack_range, false)
			_swing_sound(false)
			attack_wait = attack_cooldown
		return
	attack_wait = maxf(attack_wait - delta, 0.0)
	if not alert:
		velocity = Vector2.ZERO
		_hide_telegraph()
		return
	if dist > attack_range * 0.8 or _wall_between(p.global_position):
		velocity = _goal_velocity(p.global_position, speed)
		_hide_telegraph()
	else:
		velocity = dir * speed * 0.12
		if attack_wait <= 0.0:
			windup_left = windup
			_show_telegraph(attack_range + 4.0)
			_voice(-8.0)


func _ranged_ai(delta: float) -> void:
	wants_separate = true
	warning = false
	var p = _player()
	if p == null or p.dead:
		velocity = Vector2.ZERO
		_hide_telegraph()
		return
	var to: Vector2 = p.global_position - global_position
	var dist := to.length()
	var dir := to.normalized() if dist > 1.0 else Vector2.RIGHT
	var notice: bool = dist < 480.0 and not _wall_between(p.global_position)
	var can_shoot: bool = notice and dist <= attack_range + 12.0
	_update_alert(delta, notice)
	if windup_left > 0.0:
		windup_left -= delta
		warning = true
		velocity = Vector2.ZERO
		wants_separate = false
		_show_telegraph(36.0)
		if windup_left <= 0.0:
			warning = false
			_hide_telegraph()
			if can_shoot and not p.dead:
				var shot := Projectile.spawn(get_parent(), global_position + dir * 16.0, dir, damage * randf_range(0.92, 1.08), false, shot_speed, shot_radius, shot_color, shot_style, shot_life, shot_pierce)
				if archetype == "mage" or archetype == "wraith" or archetype == "hexer":
					shot.hit_kind = "magic"
				else:
					shot.hit_kind = "arrow"
				var shot_id := "magic" if shot.hit_kind == "magic" else "arrow"
				Sfx.world(shot_id, global_position, -2.0, randf_range(0.92, 1.08))
			attack_wait = attack_cooldown
		return
	attack_wait = maxf(attack_wait - delta, 0.0)
	if not alert:
		velocity = Vector2.ZERO
		return
	if not can_shoot:
		velocity = _goal_velocity(p.global_position, speed)
	elif dist < 110.0:
		velocity = -dir * speed
	else:
		velocity = Vector2.ZERO
		if attack_wait <= 0.0:
			windup_left = windup
			_voice(-8.0)


func _update_alert(delta: float, see: bool) -> void:
	if see:
		if not alert:
			_voice(-2.0)
		alert = true
		alert_left = 6.0
	elif alert:
		alert_left -= delta
		if alert_left <= 0.0:
			alert = false


func _voice(volume_db: float) -> void:
	var id := "hiss"
	var pitch := randf_range(0.9, 1.12)
	match archetype:
		"skeleton", "crawler":
			id = "bone"
		"demon", "brute", "knight":
			id = "roar"
			pitch = randf_range(0.78, 1.0)
		"wraith", "mage", "hexer":
			id = "ghost"
			pitch = randf_range(0.92, 1.18)
		"imp", "lurker":
			id = "hiss"
			pitch = randf_range(1.05, 1.28)
		"sentinel", "revenant", "colossus":
			id = "roar"
			pitch = randf_range(0.62, 0.86)
		"boss":
			id = "roar"
			pitch = randf_range(0.64, 0.8)
		_:
			id = "hiss"
	Sfx.world(id, global_position, volume_db, pitch)


func _swing_sound(heavy: bool) -> void:
	var id := "swing"
	if heavy or archetype == "brute" or archetype == "knight" or archetype == "colossus" or archetype == "sentinel" or archetype == "revenant":
		id = "swing_heavy"
	Sfx.world(id, global_position, -2.0, randf_range(0.9, 1.08))


func _footsteps(delta: float) -> void:
	if not alert or velocity.length() < 18.0:
		return
	var p = _player()
	if p == null or p.global_position.distance_to(global_position) > 400.0:
		return
	step_wait -= delta
	if step_wait > 0.0:
		return
	var heavy: bool = is_boss or body_radius >= 16.0
	step_wait = 0.5 if heavy else 0.38
	var pitch: float = randf_range(0.76, 0.92) if heavy else randf_range(0.92, 1.12)
	Sfx.step(global_position, heavy, -8.0, pitch)


func _add_hp_bar() -> void:
	bar_half = 16.0 if is_boss else 11.0
	hp_root = Node2D.new()
	hp_root.z_index = 12
	hp_root.position = Vector2(0.0, foot - sprite_height * 0.5 - 8.0)
	add_child(hp_root)
	var bg := Polygon2D.new()
	bg.color = Color(0.02, 0.015, 0.02, 0.92)
	bg.polygon = _bar_rect(-bar_half - 1.0, bar_half + 1.0, 3.0)
	_unlit(bg)
	hp_root.add_child(bg)
	hp_fill = Polygon2D.new()
	if is_boss:
		hp_fill.color = Color(0.9, 0.14, 0.12, 1.0)
	elif elite:
		hp_fill.color = Color(0.95, 0.62, 0.22, 1.0)
	else:
		hp_fill.color = Color(0.82, 0.2, 0.16, 1.0)
	_unlit(hp_fill)
	hp_root.add_child(hp_fill)
	_sync_hp_bar()


func _unlit(item: CanvasItem) -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	item.material = mat


func _bar_rect(left: float, right: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(left, -h), Vector2(right, -h), Vector2(right, h), Vector2(left, h)
	])


func _sync_hp_bar() -> void:
	if hp_fill == null:
		return
	var ratio: float = clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
	var right: float = -bar_half + bar_half * 2.0 * ratio
	if right < -bar_half + 0.8:
		right = -bar_half + 0.8
	hp_fill.polygon = _bar_rect(-bar_half, right, 2.0)


func _mood_scale() -> float:
	var tree := get_tree()
	if tree == null:
		return 1.0
	var dungeon := tree.get_first_node_in_group("dungeon")
	if dungeon != null and str(dungeon.get("mood")) == "cursed":
		return 1.1
	return 1.0


func _goal_velocity(target_pos: Vector2, spd: float) -> Vector2:
	var goal := target_pos
	var dungeon := get_tree().get_first_node_in_group("dungeon")
	if dungeon and dungeon.has_method("waypoint"):
		goal = dungeon.waypoint(global_position, target_pos)
	var to: Vector2 = goal - global_position
	if to.length() < 6.0:
		return Vector2.ZERO
	return to.normalized() * spd


func _wall_between(point: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, point)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_ray(query).is_empty()


func _separate() -> void:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not is_instance_valid(node) or not node.alive:
			continue
		var away: Vector2 = global_position - node.global_position
		var dist := away.length()
		if dist < 46.0 and dist > 0.01:
			push += away.normalized() * (46.0 - dist)
	if push.length() > 70.0:
		push = push.normalized() * 70.0
	velocity += push * 1.7


func _show_telegraph(radius: float) -> void:
	if telegraph == null:
		return
	var facing := Vector2.RIGHT
	var p = _player()
	if p:
		var to: Vector2 = p.global_position - global_position
		if to.length() > 1.0:
			facing = to.normalized()
	var ang := facing.angle()
	var spread := 0.85
	var pts := PackedVector2Array()
	for i in 8:
		var t: float = float(i) / 7.0
		var a: float = ang + lerpf(-spread, spread, t)
		pts.append(Vector2.from_angle(a) * radius)
	telegraph.points = pts
	telegraph.visible = true


func _hide_telegraph() -> void:
	if telegraph:
		telegraph.visible = false


func _animate(_delta: float) -> void:
	if sprite == null:
		return
	if flash > 0.0:
		sprite.modulate = Color(2.2, 2.2, 2.2)
	elif warning:
		sprite.modulate = Color(1.4, 0.55, 0.45)
	elif chill_left > 0.0:
		sprite.modulate = Color(0.62, 0.84, 1.25)
	elif burn_left > 0.0:
		sprite.modulate = Color(1.35, 0.52, 0.24)
	else:
		sprite.modulate = Color.WHITE
	var p = _player()
	if p:
		sprite.flip_h = p.global_position.x < global_position.x
	var moving := velocity.length() > 12.0
	var bob := sin(float(Time.get_ticks_msec()) / (140.0 if moving else 380.0)) * (1.6 if moving else 0.6)
	var lean := Vector2.ZERO
	if windup_left > 0.0:
		var foe = _player()
		if foe:
			var to: Vector2 = foe.global_position - global_position
			if to.length() > 1.0:
				lean = to.normalized() * 8.0
	sprite.position = Vector2(lean.x, foot + bob + lean.y * 0.25)
	if hit_scale > 1.0:
		hit_scale = move_toward(hit_scale, 1.0, _delta * 2.4)
	sprite.scale = base_scale * hit_scale


func apply_chill(seconds: float) -> void:
	chill_left = maxf(chill_left, seconds)


func apply_burn(amount: float) -> void:
	burn_dmg = maxf(1.0, amount)
	burn_left = 1.6
	if burn_tick <= 0.0:
		burn_tick = 0.32


func _tick_burn() -> void:
	if not alive:
		return
	health = maxf(0.0, health - burn_dmg)
	flash = 0.05
	health_changed.emit(health, max_health)
	Vfx.number(get_tree().current_scene, global_position + Vector2(0, -24), burn_dmg, Color(1.0, 0.46, 0.16))
	_sync_hp_bar()
	if health <= 0.0:
		_die()


func take_damage(amount: float, hit_dir: Vector2 = Vector2.ZERO, knock: float = 70.0, crit: bool = false) -> void:
	if net_puppet or not alive:
		return
	alert = true
	alert_left = 6.0
	health -= amount
	flash = 0.08
	hit_scale = 1.12 if not crit else 1.22
	if hit_dir.length() > 0.01:
		knockback_velocity = hit_dir.normalized() * knock
		knockback_time = 0.08
	health_changed.emit(health, max_health)
	var root := get_tree().current_scene
	var col := Color(1.0, 0.82, 0.25) if crit else Color(1.0, 0.92, 0.86)
	Vfx.number(root, global_position + Vector2(0, -28), amount, col)
	Vfx.burst(root, global_position, Color(0.7, 0.08, 0.08, 0.9))
	Sfx.world("hit", global_position, 0.0, randf_range(0.9, 1.12))
	if crit:
		Sfx.world("spark", global_position, 0.0, randf_range(0.92, 1.15))
	_sync_hp_bar()
	if health <= 0.0:
		_die()


func _die() -> void:
	if not alive:
		return
	alive = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	if hp_root:
		hp_root.visible = false
	if not is_boss:
		Sfx.world("die_enemy", global_position, 0.0, randf_range(0.88, 1.12))
	_hide_telegraph()
	var p = _player()
	if p and p.has_method("add_spirit_from_kill"):
		p.add_spirit_from_kill(spirit_drop)
	if p and p.has_method("add_diamonds"):
		var gems: int = _diamond_drop()
		if not is_boss and _boss_fight() and randf() > 0.34:
			gems = 0
		if gems > 0:
			p.add_diamonds(gems)
			Vfx.number(get_tree().current_scene, global_position + Vector2(16, -10), float(gems), Color(0.75, 0.92, 1.0))
	if not is_boss and randf() < 0.16 and get_parent():
		var cid := "stimpack" if randf() < 0.62 else "spirit_vial"
		WorldPickup.spawn(get_parent(), global_position + Vector2(randf_range(-8, 8), 6), "consumable", ItemDB.consumable(cid, 1))
	died.emit()
	Vfx.burst(get_tree().current_scene, global_position, Color(0.45, 0.04, 0.04))
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.28)
	tw.finished.connect(queue_free)


func _diamond_drop() -> int:
	if is_boss:
		var rank: int = maxi(1, int(floor_index / 5.0))
		return 10 + rank * 4
	var gems: int = 2
	if max_health >= 200.0:
		gems = 8
	elif max_health >= 120.0:
		gems = 6
	elif max_health >= 70.0:
		gems = 4
	elif max_health >= 40.0:
		gems = 3
	if elite:
		gems += 3
	return gems


func _boss_fight() -> bool:
	var host := get_tree().get_first_node_in_group("dungeon")
	if host == null:
		return false
	if bool(host.get("in_finale")):
		return true
	if host.has_method("is_boss_floor") and bool(host.call("is_boss_floor")):
		return true
	var boss: Variant = host.get("boss_node")
	return boss != null and is_instance_valid(boss) and bool(boss.get("alive"))


func silence() -> void:
	alive = false
	set_physics_process(false)
