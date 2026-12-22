extends Enemy
class_name BossEnemy

var pattern := 0
var phase_state := "chase"
var state_time := 0.8
var aim := Vector2.DOWN
var halo: Line2D
var inner_ring: Line2D
var crown: Polygon2D
var spinner: Node2D
var boss_kind := 0
var charge_speed := 270.0
var drop_on_recover := false
var drop_style := "orb"
var world_id := "crypt"
var boss_id := "grave_knight"
var pending_move := "slam_short"
var kit: Array[String] = []
var leap_at := Vector2.ZERO
var landing: Node2D
var intro := false
var intro_t := 0.0
var heart_phase := 1
var heart_step := 0
var heart_hold := 0.0
var heart_veil: Node2D
const HeartFx = preload("res://scripts/enemies/heart_fx.gd")


func _init() -> void:
	archetype = "boss"


func _load_stats() -> void:
	is_boss = true
	is_ranged = false
	var wid := "crypt"
	var local := 5
	var node := get_tree().get_first_node_in_group("dungeon")
	if node != null:
		wid = str(node.get("world"))
		local = int(node.get("depth"))
	world_id = wid
	world_seen = wid
	var tier := 0
	if local >= 15:
		tier = 2
	elif local >= 10:
		tier = 1
	var row := _profile(wid, tier)
	boss_id = str(row["id"])
	display_name = str(row["name"])
	boss_kind = int(row["kind"])
	shape_kind = str(row["shape"])
	tint = row["tint"] as Color
	shot_color = row["shot"] as Color
	drop_style = str(row["drop"])
	max_health = float(row["hp"])
	damage = float(row["dmg"])
	speed = float(row["speed"])
	attack_range = float(row["range"])
	sprite_height = float(row["height"])
	body_radius = float(row["radius"])
	kit.clear()
	var moves: Variant = row["kit"]
	if moves is Array:
		for item in moves:
			kit.append(str(item))
	if kit.is_empty():
		kit.append("slam_short")
	var bite := 1.0
	if wid == "tombs":
		bite = 1.16
	elif wid == "basements":
		bite = 1.34
	elif wid == "pit":
		bite = 1.52
	elif wid == "heart":
		bite = 1.7
	damage *= bite
	var mood_m := _mood_scale()
	max_health *= mood_m
	damage *= mood_m
	var bump := _party_bump()
	max_health *= bump.x
	damage *= bump.y
	var friends := int(get_meta("party_extra", 0))
	max_health *= 1.0 + float(friends) * 0.5
	health = max_health
	attack_cooldown = 0.95
	spirit_drop = 28.0 + float(tier) * 8.0
	shot_speed = 280.0
	shot_radius = 7.0
	if intro:
		hit_scale = 0.18


func _profile(wid: String, tier: int) -> Dictionary:
	var crypt: Array = [
		{"id": "grave_knight", "name": "Grave Knight", "kind": 0, "shape": "square", "tint": Color(0.55, 0.2, 0.18), "shot": Color(0.92, 0.78, 0.55), "drop": "bone", "hp": 390.0, "dmg": 16.0, "speed": 92.0, "range": 78.0, "height": 84.0, "radius": 16.0, "kit": ["leap", "bone_javelin", "slam_short"]},
		{"id": "ossuary_choir", "name": "Ossuary Choir", "kind": 0, "shape": "diamond", "tint": Color(0.72, 0.62, 0.48), "shot": Color(0.9, 0.8, 0.58), "drop": "bone", "hp": 590.0, "dmg": 18.0, "speed": 64.0, "range": 120.0, "height": 88.0, "radius": 16.0, "kit": ["gap_ring", "bone_fan", "summon", "bone_ring"]},
		{"id": "grave_warden", "name": "Grave Warden", "kind": 0, "shape": "hex", "tint": Color(0.72, 0.16, 0.14), "shot": Color(1.2, 0.32, 0.18), "drop": "bone", "hp": 860.0, "dmg": 22.0, "speed": 74.0, "range": 96.0, "height": 96.0, "radius": 18.0, "kit": ["leap", "heavy_charge", "bone_fan", "slam_wide"]},
	]
	var tombs: Array = [
		{"id": "scarab_matron", "name": "Scarab Matron", "kind": 1, "shape": "circle", "tint": Color(0.62, 0.42, 0.16), "shot": Color(0.9, 0.62, 0.22), "drop": "orb", "hp": 540.0, "dmg": 18.0, "speed": 104.0, "range": 90.0, "height": 80.0, "radius": 15.0, "kit": ["spill", "sand_fan", "leap"]},
		{"id": "tomb_guardian", "name": "Tomb Guardian", "kind": 1, "shape": "square", "tint": Color(0.78, 0.58, 0.28), "shot": Color(0.95, 0.7, 0.28), "drop": "orb", "hp": 810.0, "dmg": 22.0, "speed": 58.0, "range": 100.0, "height": 98.0, "radius": 19.0, "kit": ["summon", "sand_ball", "slam_wide", "drop_charge"]},
		{"id": "dust_pharaoh", "name": "Dust Pharaoh", "kind": 1, "shape": "circle", "tint": Color(0.92, 0.72, 0.32), "shot": Color(1.05, 0.74, 0.24), "drop": "orb", "hp": 1440.0, "dmg": 28.0, "speed": 68.0, "range": 112.0, "height": 96.0, "radius": 18.0, "kit": ["gap_ring", "sun_lance", "spill", "heavy_charge"]},
	]
	var works: Array = [
		{"id": "valve_fiend", "name": "Valve Fiend", "kind": 2, "shape": "shard", "tint": Color(0.32, 0.55, 0.36), "shot": Color(0.5, 0.95, 0.55), "drop": "cinder", "hp": 740.0, "dmg": 22.0, "speed": 98.0, "range": 86.0, "height": 78.0, "radius": 15.0, "kit": ["spill", "steam_jet", "leap"]},
		{"id": "pipe_warden", "name": "Pipe Warden", "kind": 2, "shape": "square", "tint": Color(0.38, 0.48, 0.4), "shot": Color(0.55, 0.85, 0.5), "drop": "cinder", "hp": 1100.0, "dmg": 26.0, "speed": 52.0, "range": 100.0, "height": 102.0, "radius": 20.0, "kit": ["rivet_line", "gap_ring", "slam_wide"]},
		{"id": "boiler_king", "name": "Boiler King", "kind": 2, "shape": "star", "tint": Color(0.42, 0.5, 0.32), "shot": Color(0.45, 0.95, 0.4), "drop": "cinder", "hp": 1900.0, "dmg": 34.0, "speed": 46.0, "range": 108.0, "height": 112.0, "radius": 23.0, "kit": ["pressure", "spill", "heavy_charge", "steam_ring"]},
	]
	var pit: Array = [
		{"id": "the_gaoler", "name": "The Gaoler", "kind": 0, "shape": "square", "tint": Color(0.34, 0.38, 0.44), "shot": Color(0.55, 0.68, 0.82), "drop": "shard", "hp": 1440.0, "dmg": 28.0, "speed": 84.0, "range": 88.0, "height": 90.0, "radius": 17.0, "kit": ["leap", "iron_bolt", "summon"]},
		{"id": "the_rack", "name": "The Rack", "kind": 2, "shape": "square", "tint": Color(0.28, 0.32, 0.36), "shot": Color(0.5, 0.62, 0.74), "drop": "shard", "hp": 2120.0, "dmg": 34.0, "speed": 48.0, "range": 108.0, "height": 108.0, "radius": 22.0, "kit": ["grate_slam", "gap_ring", "chain_fan", "drip"]},
		{"id": "pit_warden", "name": "Pit Warden", "kind": 2, "shape": "hex", "tint": Color(0.22, 0.26, 0.32), "shot": Color(0.4, 0.58, 0.78), "drop": "orb", "hp": 3020.0, "dmg": 40.0, "speed": 58.0, "range": 112.0, "height": 112.0, "radius": 22.0, "kit": ["iron_ring", "spill", "heavy_charge", "summon"]},
	]
	var book: Array = crypt
	if wid == "tombs":
		book = tombs
	elif wid == "basements":
		book = works
	elif wid == "pit":
		book = pit
	elif wid == "heart":
		return {
			"id": "dungeon_heart",
			"name": "The Heart",
			"kind": 2,
			"shape": "circle",
			"tint": Color(0.62, 0.08, 0.1),
			"shot": Color(0.95, 0.18, 0.14),
			"drop": "orb",
			"hp": 5100.0,
			"dmg": 44.0,
			"speed": 62.0,
			"range": 130.0,
			"height": 130.0,
			"radius": 28.0,
			"kit": ["heart_pulse", "gap_ring", "leap", "sand_ring", "iron_ring", "bone_fan", "heavy_charge", "spill"],
		}
	return book[clampi(tier, 0, 2)] as Dictionary


func _build() -> void:
	super._build()
	if boss_kind == 1:
		_build_saint()
	elif boss_kind == 2:
		_build_colossus()
	else:
		_build_warden()
	_world_marks()
	_boss_sigil()
	if boss_id == "dungeon_heart":
		_heart_rings()


func _boss_title(wid: String, tier: int) -> String:
	return str(_profile(wid, tier)["name"])


func _boss_sigil() -> void:
	var mark := Polygon2D.new()
	mark.z_index = 3
	mark.position = Vector2(0, -body_radius * 0.15)
	if boss_id == "grave_knight":
		mark.color = Color(0.85, 0.82, 0.7)
		mark.polygon = PackedVector2Array([Vector2(-3, -16), Vector2(3, -16), Vector2(3, 10), Vector2(-3, 10)])
	elif boss_id == "ossuary_choir":
		mark.color = Color(0.9, 0.84, 0.62)
		mark.polygon = PackedVector2Array([Vector2(-10, 4), Vector2(0, -12), Vector2(10, 4), Vector2(0, 0)])
	elif boss_id == "scarab_matron":
		mark.color = Color(0.15, 0.1, 0.06)
		mark.polygon = PackedVector2Array([Vector2(-8, -2), Vector2(0, -8), Vector2(8, -2), Vector2(0, 6)])
	elif boss_id == "tomb_guardian":
		mark.color = Color(0.95, 0.86, 0.62)
		mark.polygon = PackedVector2Array([Vector2(-14, -2), Vector2(14, -3), Vector2(12, 2), Vector2(-12, 2)])
	elif boss_id == "dust_pharaoh":
		mark.color = Color(0.95, 0.78, 0.28)
		mark.polygon = PackedVector2Array([Vector2(-12, 2), Vector2(-6, -12), Vector2(0, 2), Vector2(6, -12), Vector2(12, 2)])
	elif boss_id == "valve_fiend":
		mark.color = Color(0.7, 0.78, 0.62)
		mark.polygon = PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)])
	elif boss_id == "pipe_warden":
		mark.color = Color(0.45, 0.62, 0.48)
		mark.polygon = PackedVector2Array([Vector2(-18, -2), Vector2(18, -2), Vector2(18, 3), Vector2(-18, 3)])
	elif boss_id == "boiler_king":
		mark.color = Color(0.85, 0.45, 0.18)
		mark.polygon = PackedVector2Array([Vector2(0, -12), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)])
	elif boss_id == "the_gaoler":
		mark.color = Color(0.72, 0.76, 0.8)
		mark.polygon = PackedVector2Array([Vector2(-2, -14), Vector2(2, -14), Vector2(2, 6), Vector2(8, 6), Vector2(8, 9), Vector2(-2, 9)])
	elif boss_id == "the_rack":
		mark.color = Color(0.55, 0.58, 0.62)
		mark.polygon = PackedVector2Array([Vector2(-16, -2), Vector2(16, -2), Vector2(16, 2), Vector2(-16, 2)])
	elif boss_id == "pit_warden":
		mark.color = Color(0.45, 0.62, 0.82)
		mark.polygon = PackedVector2Array([Vector2(-10, 4), Vector2(0, -14), Vector2(10, 4), Vector2(0, 0)])
	elif boss_id == "dungeon_heart":
		mark.color = Color(0.95, 0.16, 0.12)
		mark.polygon = PackedVector2Array([Vector2(0, -16), Vector2(10, -4), Vector2(6, 10), Vector2(-6, 10), Vector2(-10, -4)])
	else:
		mark.color = Color(0.95, 0.3, 0.16)
		mark.polygon = PackedVector2Array([Vector2(0, -10), Vector2(8, 6), Vector2(-8, 6)])
	add_child(mark)


func _world_marks() -> void:
	if world_id == "tombs":
		for i in 3:
			var band := Polygon2D.new()
			var y := -6.0 + float(i) * 7.0
			band.polygon = PackedVector2Array([
				Vector2(-16, y), Vector2(16, y - 1), Vector2(14, y + 2), Vector2(-14, y + 2.4)
			])
			band.color = Color(0.9, 0.82, 0.62, 0.9)
			band.z_index = 2
			add_child(band)
	elif world_id == "basements":
		var pipe := Polygon2D.new()
		pipe.polygon = PackedVector2Array([
			Vector2(-24, -2), Vector2(24, -2), Vector2(24, 3), Vector2(-24, 3)
		])
		pipe.color = Color(0.45, 0.58, 0.48)
		pipe.z_index = 2
		add_child(pipe)
	elif world_id == "pit":
		var chain := Polygon2D.new()
		chain.polygon = PackedVector2Array([
			Vector2(-18, 2), Vector2(18, 2), Vector2(18, 5), Vector2(-18, 5)
		])
		chain.color = Color(0.5, 0.55, 0.6)
		chain.z_index = 2
		add_child(chain)
	elif world_id == "heart":
		for i in 3:
			var vein := Polygon2D.new()
			var y := -10.0 + float(i) * 9.0
			vein.polygon = PackedVector2Array([
				Vector2(-20, y), Vector2(18, y - 2), Vector2(16, y + 2), Vector2(-18, y + 3)
			])
			vein.color = Color(0.55, 0.08, 0.08, 0.9)
			vein.z_index = 2
			add_child(vein)


func _build_warden() -> void:
	halo = Line2D.new()
	halo.width = 2.4
	halo.default_color = Color(0.95, 0.22, 0.12, 0.9)
	halo.closed = true
	halo.joint_mode = Line2D.LINE_JOINT_ROUND
	halo.z_index = -1
	var outer := PackedVector2Array()
	for i in 6:
		var a: float = -PI * 0.5 + TAU * float(i) / 6.0
		outer.append(Vector2.from_angle(a) * (body_radius + 12.0))
	halo.points = outer
	add_child(halo)
	var inner := Line2D.new()
	inner_ring = inner
	inner.width = 1.5
	inner.default_color = Color(0.95, 0.72, 0.28, 0.85)
	inner.closed = true
	inner.z_index = -1
	var pts := PackedVector2Array()
	for i in 6:
		var a: float = TAU * float(i) / 6.0
		pts.append(Vector2.from_angle(a) * (body_radius + 4.0))
	inner.points = pts
	add_child(inner)
	crown = Polygon2D.new()
	crown.color = Color(0.95, 0.74, 0.28)
	crown.z_index = 0
	crown.polygon = PackedVector2Array([
		Vector2(-18, -4), Vector2(-12, -20), Vector2(-6, -4),
		Vector2(0, -26), Vector2(6, -4), Vector2(12, -20), Vector2(18, -4)
	])
	crown.position = Vector2(0, -body_radius * 0.85)
	add_child(crown)
	_boss_light(Color(1.15, 0.28, 0.14), 1.05, 1.55)


func _build_saint() -> void:
	var gold := Color(0.98, 0.9, 0.55, 0.9)
	var orb := Color(1.15, 0.92, 0.5)
	var light := Color(1.15, 0.9, 0.45)
	if world_id == "pit":
		gold = Color(0.55, 0.64, 0.74, 0.92)
		orb = Color(0.45, 0.62, 0.82)
		light = Color(0.4, 0.6, 0.9)
	elif world_id == "tombs":
		gold = Color(0.95, 0.68, 0.28, 0.92)
		orb = Color(1.05, 0.62, 0.22)
		light = Color(1.1, 0.62, 0.2)
	halo = _ring(28, body_radius + 16.0, 1.8, gold)
	add_child(halo)
	inner_ring = _ring(20, body_radius + 6.0, 1.2, gold.darkened(0.08))
	add_child(inner_ring)
	crown = Polygon2D.new()
	crown.color = gold
	crown.z_index = 0
	crown.polygon = PackedVector2Array([
		Vector2(-10, -2), Vector2(-6, -14), Vector2(0, -4), Vector2(6, -14), Vector2(10, -2)
	])
	crown.position = Vector2(0, -body_radius * 0.7)
	add_child(crown)
	spinner = Node2D.new()
	add_child(spinner)
	for i in 4:
		var bit := Polygon2D.new()
		bit.color = orb
		bit.polygon = PackedVector2Array([
			Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)
		])
		var ang: float = TAU * float(i) / 4.0
		bit.position = Vector2.from_angle(ang) * (body_radius + 18.0)
		spinner.add_child(bit)
	_boss_light(light, 0.95, 1.7)


func _build_colossus() -> void:
	var bone := Color(0.86, 0.78, 0.58)
	var light := Color(0.75, 0.28, 0.14)
	if world_id == "basements":
		bone = Color(0.55, 0.62, 0.48)
		light = Color(0.4, 0.9, 0.45)
	elif world_id == "heart":
		bone = Color(0.93, 0.8, 0.62)
		light = Color(1.0, 0.55, 0.32)
	halo = _ring(8, body_radius + 14.0, 3.0, Color(bone.r, bone.g, bone.b, 0.85))
	add_child(halo)
	for i in 6:
		var spike := Polygon2D.new()
		spike.color = bone
		spike.polygon = PackedVector2Array([
			Vector2(-5, 0), Vector2(0, -22), Vector2(5, 0)
		])
		var ang: float = TAU * float(i) / 6.0
		spike.position = Vector2.from_angle(ang) * (body_radius + 2.0)
		spike.rotation = ang + PI * 0.5
		spike.z_index = 0
		add_child(spike)
	if world_id == "heart":
		_boss_light(light, 0.38, 0.72)
	else:
		_boss_light(light, 0.7, 1.8)


func _heart_rings() -> void:
	spinner = Node2D.new()
	add_child(spinner)
	var cols: Array[Color] = [
		Color(0.92, 0.78, 0.48),
		Color(0.95, 0.58, 0.18),
		Color(0.4, 0.85, 0.48),
		Color(0.42, 0.58, 0.82),
	]
	for i in 4:
		var ring := _ring(8, body_radius + 16.0 + float(i) * 10.0, 1.7, cols[i])
		ring.rotation = float(i) * 0.35
		spinner.add_child(ring)
	var core := Polygon2D.new()
	core.color = Color(1.05, 0.22, 0.16, 0.9)
	core.polygon = PackedVector2Array([
		Vector2(0, -12), Vector2(8, 0), Vector2(0, 12), Vector2(-8, 0)
	])
	core.z_index = 3
	add_child(core)


func _ring(count: int, radius: float, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.closed = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.z_index = -1
	var pts := PackedVector2Array()
	for i in count:
		var a: float = TAU * float(i) / float(count)
		pts.append(Vector2.from_angle(a) * radius)
	line.points = pts
	return line


func _boss_light(color: Color, energy: float, scale: float) -> void:
	var light := PointLight2D.new()
	Art.configure_light(light, color, energy, scale)
	light.set_meta("base_energy", energy)
	light.set_meta("phase", 1.2)
	light.add_to_group("torches")
	add_child(light)


func _process(delta: float) -> void:
	if not alive:
		return
	var spin := 0.55
	if boss_kind == 1:
		spin = 0.32
	elif boss_kind == 2:
		spin = 0.16
	if halo:
		halo.rotation += delta * spin
	if inner_ring:
		inner_ring.rotation -= delta * (spin + 0.25)
	if spinner:
		spinner.rotation += delta * 0.7
	if crown:
		crown.position = Vector2(0, -body_radius * 0.78 + sin(float(Time.get_ticks_msec()) / 280.0) * 1.5)


func _die() -> void:
	_clear_landing()
	_clear_heart()
	Sfx.world("die_boss", global_position, 0.0, 1.0)
	Sfx.duck(-8.0)
	Sfx.set_tension(false)
	var flash := Color(1.0, 0.22, 0.12)
	if boss_kind == 1:
		flash = Color(1.0, 0.86, 0.4)
	elif boss_kind == 2:
		flash = Color(0.9, 0.72, 0.4)
	Vfx.pulse(get_tree().current_scene, global_position, flash, 0.5)
	Vfx.pulse(get_tree().current_scene, global_position, Color(0.95, 0.74, 0.28), 0.8)
	super._die()


func _animate(delta: float) -> void:
	if intro:
		intro_t += delta
		var u := clampf(intro_t / 2.4, 0.0, 1.0)
		hit_scale = lerpf(0.18, 1.0, u)
		if u >= 1.0:
			intro = false
			hit_scale = 1.0
	super._animate(delta)


func _ai(delta: float) -> void:
	if intro:
		velocity = Vector2.ZERO
		wants_separate = false
		warning = false
		_hide_telegraph()
		return
	if boss_id == "dungeon_heart":
		_heart_ai(delta)
		return
	var p = _player()
	if p == null or p.dead:
		velocity = Vector2.ZERO
		wants_separate = false
		warning = false
		_hide_telegraph()
		return
	var to: Vector2 = p.global_position - global_position
	var dist := to.length()
	var dir := to.normalized() if dist > 1.0 else aim
	var phase2 := health <= max_health * 0.5
	state_time -= delta
	match phase_state:
		"chase":
			wants_separate = true
			warning = false
			_hide_telegraph()
			_clear_landing()
			velocity = _goal_velocity(p.global_position, speed * (1.15 if phase2 else 1.0))
			if state_time <= 0.0 and dist < 480.0:
				aim = dir
				pending_move = _next_move()
				phase_state = "windup"
				state_time = _windup_for(pending_move)
				_show_telegraph(_tele_for(pending_move))
				if pending_move == "leap" or pending_move == "spill":
					leap_at = _landing_point(p.global_position)
					_mark_landing(leap_at, pending_move)
		"windup":
			wants_separate = false
			warning = true
			velocity = Vector2.ZERO
			if state_time <= 0.0:
				_resolve(dir, phase2)
		"charge":
			wants_separate = false
			warning = true
			velocity = aim * charge_speed
			if dist < 56.0:
				_hurt_player(damage * (1.25 if boss_kind == 2 else 1.1))
			if state_time <= 0.0:
				if drop_on_recover:
					drop_on_recover = false
					Projectile.spawn(get_parent(), global_position + aim * 18.0, aim, damage * 0.8, false, 220.0, 8.0, shot_color, drop_style, 1.35, 1, "magic")
				phase_state = "recover"
				state_time = 0.55 if boss_kind == 2 else 0.42
				warning = false
				_hide_telegraph()
		"recover":
			wants_separate = false
			warning = false
			velocity = Vector2.ZERO
			_hide_telegraph()
			if state_time <= 0.0:
				phase_state = "chase"
				state_time = 0.32 if phase2 else 0.55
				pattern = (pattern + 1) % maxi(1, kit.size())
		_:
			phase_state = "chase"
			state_time = 0.4
			velocity = Vector2.ZERO
			warning = false
			_hide_telegraph()


func _resolve(dir: Vector2, phase2: bool) -> void:
	_hide_telegraph()
	warning = false
	_play_move(pending_move, dir, phase2)


func _next_move() -> String:
	if kit.is_empty():
		return "slam_short"
	return kit[pattern % kit.size()]


func _windup_for(move: String) -> float:
	if move.ends_with("charge"):
		return 0.48
	if move == "leap":
		return 0.72
	if move == "gap_ring" or move == "spill" or move == "summon":
		return 0.55
	if move == "pressure" or move == "slam_wide" or move == "sand_ring" or move == "iron_ring" or move == "grate_slam":
		return 0.7
	if move == "heart_pulse":
		return 0.78
	return 0.42


func _tele_for(move: String) -> float:
	if move.ends_with("charge"):
		return 150.0
	if move == "leap" or move == "gap_ring":
		return 124.0
	if move == "spill" or move == "summon":
		return 96.0
	if move == "slam_wide" or move == "pressure" or move == "grate_slam" or move == "heart_pulse":
		return 130.0
	return 78.0


func _play_move(move: String, dir: Vector2, phase2: bool) -> void:
	match move:
		"slam_short":
			_slam(90.0, 1.15, shot_color)
		"slam_wide":
			_slam(132.0, 1.35, shot_color)
		"bone_javelin":
			_one_shot(dir, 0.9, 340.0, 6.0, Color(0.92, 0.82, 0.62), "bone", 1.05, 1)
		"bone_fan":
			_fan(dir, 5 if phase2 else 3, 0.62, 0.68, 300.0, 5.5, Color(0.9, 0.8, 0.58), "bone", 1.0, 1)
		"bone_ring":
			_nova(8 if phase2 else 6, 0.52, 155.0, 6.0, Color(0.88, 0.78, 0.56), "bone", 1.25, 1)
		"hex_bolt":
			_one_shot(dir, 0.95, 280.0, 8.0, shot_color, "hex", 1.2, 1)
		"sand_ball":
			_one_shot(dir, 0.88, 170.0, 14.0, Color(0.92, 0.66, 0.24), "orb", 1.6, 1)
		"sand_fan":
			_fan(dir, 4 if phase2 else 3, 0.42, 0.6, 165.0, 11.0, Color(0.88, 0.6, 0.22), "orb", 1.45, 1)
		"sand_ring":
			_nova(7 if phase2 else 5, 0.5, 125.0, 11.0, Color(0.95, 0.72, 0.28), "orb", 1.7, 1)
		"sun_lance":
			_fan(dir, 3, 0.1, 0.72, 540.0, 4.0, Color(1.05, 0.82, 0.32), "shard", 0.7, 2)
		"steam_jet":
			_fan(dir, 3, 0.3, 0.55, 210.0, 8.0, Color(0.65, 0.95, 0.7), "cinder", 0.5, 1)
		"rivet":
			_one_shot(dir, 0.68, 480.0, 3.4, Color(0.75, 0.82, 0.68), "shard", 0.75, 1)
		"rivet_line":
			_fan(dir, 5 if phase2 else 4, 0.07, 0.52, 440.0, 3.2, Color(0.7, 0.8, 0.66), "shard", 0.7, 1)
		"steam_ring":
			_nova(8, 0.46, 145.0, 7.5, Color(0.5, 0.92, 0.58), "orb", 1.45, 1)
		"pressure":
			_nova(10 if phase2 else 8, 0.58, 190.0, 8.0, Color(0.4, 0.88, 0.42), "cinder", 1.05, 1)
			_slam(108.0, 1.1, Color(0.55, 0.95, 0.45))
		"glass_fan":
			_fan(dir, 5 if phase2 else 3, 0.55, 0.55, 390.0, 3.8, Color(0.78, 0.62, 1.05), "shard", 0.85, 2)
		"drip":
			_one_shot(dir, 0.82, 160.0, 13.0, Color(0.28, 0.42, 0.58), "orb", 1.55, 1)
		"chain_fan":
			_fan(dir, 5 if phase2 else 3, 0.5, 0.64, 320.0, 4.4, Color(0.68, 0.72, 0.78), "bone", 0.95, 1)
		"iron_bolt":
			_one_shot(dir, 0.7, 500.0, 3.2, Color(0.72, 0.78, 0.84), "shard", 0.7, 1)
		"iron_ring":
			_nova(8 if phase2 else 6, 0.5, 170.0, 5.5, Color(0.5, 0.64, 0.8), "shard", 1.2, 1)
		"grate_slam":
			_slam(136.0, 1.4, Color(0.45, 0.58, 0.72))
		"heart_pulse":
			_heart_pulse(dir)
		"leap":
			_leap()
		"gap_ring":
			_gap_ring(dir, phase2)
		"summon":
			_summon(phase2)
		"spill":
			_spill(phase2)
		"glass_line":
			_fan(dir, 4, 0.04, 0.6, 560.0, 3.0, Color(0.86, 0.74, 1.08), "shard", 0.62, 3)
		"hymn_ring":
			_nova(8 if phase2 else 6, 0.46, 140.0, 7.2, Color(0.72, 0.52, 1.08), "star", 1.55, 1)
		"note_bolt":
			_one_shot(dir, 0.8, 300.0, 8.0, Color(0.8, 0.58, 1.1), "star", 1.2, 1)
		"charge":
			_begin_charge(dir, 290.0, 0.32, false)
		"heavy_charge":
			_begin_charge(dir, 370.0 if phase2 else 320.0, 0.46, false)
		"drop_charge":
			_begin_charge(dir, 250.0, 0.36, true)
		_:
			_slam(100.0, 1.2, shot_color)


func _heart_pulse(dir: Vector2) -> void:
	Sfx.world("heartbeat", global_position, -4.0, 0.72)
	var dirs: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, dir]
	var cols: Array[Color] = [
		Color(0.92, 0.82, 0.55),
		Color(0.95, 0.64, 0.22),
		Color(0.5, 0.92, 0.55),
		Color(0.62, 0.74, 0.86),
	]
	var styles: Array[String] = ["bone", "orb", "cinder", "shard"]
	var speeds: Array[float] = [230.0, 150.0, 190.0, 460.0]
	var radii: Array[float] = [6.0, 13.0, 7.0, 3.6]
	for i in 4:
		var shot_dir: Vector2 = dirs[i]
		if shot_dir.length() < 0.2:
			shot_dir = Vector2.DOWN
		var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 26.0, shot_dir, damage * 0.55, false, speeds[i], radii[i], cols[i], styles[i], 1.15, 1, "magic")
		shot.hit_kind = "magic"
	_slam(118.0, 1.15, Color(0.9, 0.12, 0.1))


func _one_shot(dir: Vector2, mul: float, spd: float, radius: float, color: Color, style: String, life: float, pierce: int) -> void:
	Sfx.world("magic", global_position, -2.0, randf_range(0.9, 1.08))
	var shot := Projectile.spawn(get_parent(), global_position + dir * 22.0, dir, damage * mul * randf_range(0.92, 1.08), false, spd, radius, color, style, life, pierce, "magic")
	shot.hit_kind = "magic"
	phase_state = "recover"
	state_time = 0.34


func _fan(dir: Vector2, count: int, spread: float, mul: float, spd: float, radius: float, color: Color, style: String, life: float, pierce: int) -> void:
	Sfx.world("magic", global_position, -1.0, 0.9)
	var n: int = maxi(1, count)
	for i in n:
		var t: float = 0.5 if n <= 1 else float(i) / float(n - 1)
		var ang: float = dir.angle() + lerpf(-spread, spread, t)
		var shot_dir := Vector2.from_angle(ang)
		var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 20.0, shot_dir, damage * mul * randf_range(0.92, 1.08), false, spd, radius, color, style, life, pierce, "magic")
		shot.hit_kind = "magic"
	phase_state = "recover"
	state_time = 0.42


func _nova(count: int, mul: float, spd: float, radius: float, color: Color, style: String, life: float, pierce: int) -> void:
	Sfx.world("magic", global_position, -2.0, 0.82)
	var n: int = maxi(3, count)
	for i in n:
		var ang: float = TAU * float(i) / float(n)
		var shot_dir := Vector2.from_angle(ang)
		var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 18.0, shot_dir, damage * mul * randf_range(0.92, 1.08), false, spd, radius, color, style, life, pierce, "magic")
		shot.hit_kind = "magic"
	Vfx.pulse(get_tree().current_scene, global_position, color, 0.4)
	phase_state = "recover"
	state_time = 0.5


func _slam(reach: float, mul: float, color: Color) -> void:
	Sfx.world("slam", global_position, 0.0, randf_range(0.86, 1.05))
	var p = _player()
	if p and global_position.distance_to(p.global_position) <= reach and not _wall_between(p.global_position):
		_hurt_player(damage * mul)
	Vfx.burst(get_tree().current_scene, global_position, color)
	Vfx.pulse(get_tree().current_scene, global_position, color, 0.45)
	Vfx.slash(get_tree().current_scene, global_position, aim, reach, true, color)
	phase_state = "recover"
	state_time = 0.46


func _begin_charge(dir: Vector2, spd: float, time: float, drop_shot: bool) -> void:
	Sfx.world("roar", global_position, -2.0, 0.7)
	aim = dir
	charge_speed = spd
	drop_on_recover = drop_shot
	phase_state = "charge"
	state_time = time
	_show_telegraph(48.0)
	Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.35, 0.16), 0.28)


func _hurt_player(amount: float) -> void:
	if hit_cd > 0.0:
		return
	var p = _player()
	if p == null or p.dead or _wall_between(p.global_position):
		return
	p.take_damage(amount * randf_range(0.92, 1.08), "melee")
	hit_cd = 0.55


func _landing_point(want: Vector2) -> Vector2:
	var host = get_tree().get_first_node_in_group("dungeon")
	if host == null or not host.has_method("blocked"):
		return want
	if not host.blocked(global_position, want):
		return want
	var delta: Vector2 = want - global_position
	var dist := delta.length()
	if dist < 12.0:
		return global_position
	var step := delta / dist
	var safe := global_position
	var walked := 0.0
	while walked + 18.0 < dist:
		var nxt: Vector2 = safe + step * 18.0
		if host.blocked(safe, nxt):
			break
		safe = nxt
		walked += 18.0
	return safe


func _mark_landing(at: Vector2, move: String) -> void:
	_clear_landing()
	var parent := get_parent()
	if parent == null:
		return
	var root := Node2D.new()
	root.z_index = 6
	parent.add_child(root)
	root.global_position = at
	var line := Line2D.new()
	line.width = 2.2
	line.default_color = shot_color
	line.closed = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	var n := 16
	var radius := 40.0 if move == "leap" else 30.0
	var pts := PackedVector2Array()
	for i in n:
		pts.append(Vector2.from_angle(TAU * float(i) / float(n)) * radius)
	line.points = pts
	root.add_child(line)
	landing = root
	Vfx.pulse(get_tree().current_scene, at, shot_color, 0.42)


func _clear_landing() -> void:
	if landing != null and is_instance_valid(landing):
		landing.queue_free()
	landing = null


func _leap() -> void:
	_clear_landing()
	var from := global_position
	global_position = leap_at
	Vfx.afterimage(get_parent(), from, shot_color)
	Sfx.world("gust", leap_at, -6.0, 0.78)
	_slam(78.0, 1.3, shot_color)


func _gap_ring(dir: Vector2, phase2: bool) -> void:
	Sfx.world("magic", global_position, -2.0, 0.84)
	var n := 12 if phase2 else 9
	var safe := wrapf(dir.angle() + PI * 0.5, -PI, PI)
	var gap := 0.62
	var parent := get_parent()
	if parent != null:
		for i in n:
			var ang := TAU * float(i) / float(n)
			if absf(wrapf(ang - safe, -PI, PI)) < gap:
				continue
			var shot_dir := Vector2.from_angle(ang)
			var shot := Projectile.spawn(parent, global_position + shot_dir * 18.0, shot_dir, damage * 0.5 * randf_range(0.92, 1.08), false, 168.0, 6.0, shot_color, drop_style, 1.25, 1, "magic")
			shot.hit_kind = "magic"
	Vfx.pulse(get_tree().current_scene, global_position, shot_color, 0.4)
	phase_state = "recover"
	state_time = 0.5


func _summon(phase2: bool) -> void:
	Sfx.world("bone", global_position, -3.0, 0.74)
	var kind := _aide_kind()
	if boss_id == "the_gaoler" and phase2:
		kind = "lurker"
	var count := 2 if phase2 else 1
	var host = get_tree().get_first_node_in_group("dungeon")
	if host != null and host.has_method("spawn_aide"):
		for i in count:
			var ang := TAU * float(i) / float(maxi(1, count)) + 0.6
			host.spawn_aide(kind, global_position + Vector2.from_angle(ang) * 78.0)
	Vfx.pulse(get_tree().current_scene, global_position, shot_color, 0.36)
	phase_state = "recover"
	state_time = 0.5


func _aide_kind() -> String:
	if boss_id == "tomb_guardian":
		return "crawler"
	if boss_id == "the_gaoler":
		return "knight"
	if boss_id == "pit_warden" or world_id == "heart":
		return "lurker"
	if world_id == "tombs":
		return "crawler"
	return "skeleton"


func _spill(phase2: bool) -> void:
	_clear_landing()
	var kind := _spill_kind(phase2)
	var parent := get_parent()
	var count := 3 if phase2 else 2
	if parent != null:
		for i in count:
			var ang := TAU * float(i) / float(count) + randf_range(-0.25, 0.25)
			var spot := leap_at + Vector2.from_angle(ang) * randf_range(16.0, 52.0)
			var hazard := FloorHazard.new()
			hazard.setup(kind, damage * 0.55, 7.5)
			parent.add_child(hazard)
			hazard.global_position = spot
	Sfx.world("hiss", global_position, -2.0, 0.88)
	Vfx.pulse(get_tree().current_scene, leap_at, shot_color, 0.34)
	phase_state = "recover"
	state_time = 0.46


func _spill_kind(phase2: bool) -> String:
	if world_id == "tombs":
		return "geyser" if phase2 else "scarab"
	if world_id == "basements":
		return "steam" if phase2 else "valve"
	if world_id == "pit":
		return "drip" if phase2 else "snare"
	if world_id == "heart":
		var mix: Array[String] = ["bone", "geyser", "steam", "drip"]
		return mix[randi() % mix.size()]
	return "ribs" if phase2 else "bone"


func _heart_ai(delta: float) -> void:
	var p = _player()
	wants_separate = false
	velocity = Vector2.ZERO
	if p == null or p.dead:
		warning = false
		_hide_telegraph()
		return
	var ratio := health / maxf(max_health, 1.0)
	var next_phase := 1
	if ratio <= 0.35:
		next_phase = 3
	elif ratio <= 0.70:
		next_phase = 2
	if next_phase != heart_phase:
		heart_phase = next_phase
		_heart_phase_in()
	if heart_hold > 0.0:
		heart_hold -= delta
		warning = true
		if heart_hold <= 0.0:
			_heart_stop_blast()
			state_time = 1.05
		return
	warning = false
	_hide_telegraph()
	state_time -= delta
	if state_time > 0.0:
		return
	if _heart_busy():
		state_time = 0.2
		return
	_heart_act(p)


func _heart_phase_in() -> void:
	if heart_phase == 2:
		_heart_toast("The Heart agitates.")
		Sfx.world("roar", global_position, -2.0, 0.7)
		state_time = 0.9
	elif heart_phase == 3:
		_heart_toast("The final beat.")
		Sfx.world("roar", global_position, 0.0, 0.55)
		_heart_dark()
		state_time = 1.1


func _heart_act(p: Node) -> void:
	var book: Array[String] = ["bolt", "beat", "tendril", "blink"]
	if heart_phase == 2:
		book = ["beat", "tendril", "hunt", "sweep", "corrupt", "blink"]
	elif heart_phase == 3:
		book = ["beat", "tendril", "hunt", "sweep", "veins", "still"]
	var move := book[heart_step % book.size()]
	heart_step += 1
	match move:
		"bolt":
			_heart_bolts(p, 2)
		"beat":
			_heart_beats()
		"tendril":
			_heart_tendrils(1 if heart_phase < 3 else 2)
		"hunt":
			_heart_hunt(3)
		"sweep":
			_heart_sweep(p)
		"corrupt":
			_heart_corrupt(2, 6.0)
		"veins":
			_heart_veins(3)
		"blink":
			_heart_blink(p)
		"still":
			_heart_stillness()
		_:
			_heart_bolts(p, 2)
	if move != "still":
		state_time = _heart_gap()


func _heart_gap() -> float:
	if heart_phase <= 1:
		return 1.45
	if heart_phase == 2:
		return 1.15
	return 0.95


func _heart_bolts(p: Node, count: int) -> void:
	var to: Vector2 = p.global_position - global_position
	var dir := to.normalized() if to.length() > 4.0 else Vector2.DOWN
	var spd := 230.0
	if heart_phase == 2:
		spd = 300.0
	elif heart_phase >= 3:
		spd = 360.0
	Sfx.world("magic", global_position, -2.0, 0.86)
	var n := maxi(1, count)
	var parent := get_parent()
	for i in n:
		var t := 0.5 if n <= 1 else float(i) / float(n - 1)
		var ang := dir.angle() + lerpf(-0.32, 0.32, t)
		var shot_dir := Vector2.from_angle(ang)
		var shot := Projectile.spawn(parent, global_position + shot_dir * 30.0, shot_dir, damage * 0.62, false, spd, 5.0, Color(1.0, 0.86, 0.42), "star", 1.35, 1, "magic")
		if shot:
			shot.hit_kind = "magic"


func _heart_beats() -> void:
	if _heart_wave_live():
		return
	Sfx.world("heartbeat", global_position, -3.0, 0.74)
	Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.82, 0.42), 0.28)
	_heart_wave(damage * 0.82, 190.0, 28.0, 0.42)


func _heart_wave(dmg: float, spd: float, band: float, wait: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := HeartFx.new()
	fx.boot_wave(dmg, spd, band, wait)
	parent.add_child(fx)
	fx.global_position = global_position


func _heart_tendrils(count: int) -> void:
	var p = _player()
	var parent := get_parent()
	if p == null or parent == null:
		return
	var chase := 0.85
	var hunt := 150.0
	if heart_phase == 2:
		chase = 0.7
		hunt = 190.0
	elif heart_phase >= 3:
		chase = 0.55
		hunt = 230.0
	Sfx.world("hiss", global_position, -4.0, 0.8)
	var n := maxi(1, count)
	for i in n:
		var ang := TAU * float(i) / float(n) + randf_range(-0.25, 0.25)
		var fx := HeartFx.new()
		fx.boot_tendril(damage * 0.78, chase, hunt)
		parent.add_child(fx)
		fx.global_position = p.global_position + Vector2.from_angle(ang) * randf_range(78.0, 150.0)


func _heart_hunt(count: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	Sfx.world("magic", global_position, -1.0, 0.68)
	var spd := 155.0 if heart_phase < 3 else 205.0
	var n := maxi(1, count)
	for i in n:
		var ang := TAU * float(i) / float(n)
		var fx := HeartFx.new()
		fx.boot_orb(damage * 0.68, spd)
		parent.add_child(fx)
		fx.global_position = global_position + Vector2.from_angle(ang) * 40.0


func _heart_sweep(p: Node) -> void:
	var room := _heart_room()
	var parent := get_parent()
	if room == null or parent == null or p == null:
		return
	var local: Vector2 = p.global_position - room.global_position
	var gap := clampf(local.y, 110.0, room.size.y - 110.0)
	var fast := 270.0 if heart_phase < 3 else 380.0
	var fx := HeartFx.new()
	fx.boot_sweep(damage * 0.92, randf() < 0.5, gap, room.size.x, room.size.y, fast)
	parent.add_child(fx)
	fx.global_position = room.global_position
	Sfx.world("gust", global_position, -6.0, 0.72)


func _heart_corrupt(count: int, seconds: float) -> void:
	_heart_patch("corrupt", count, seconds, damage * 0.32)


func _heart_veins(count: int) -> void:
	_heart_patch("blood", count, 16.0, damage * 0.28)


func _heart_patch(kind: String, count: int, seconds: float, amount: float) -> void:
	var room := _heart_room()
	var parent := get_parent()
	if room == null or parent == null:
		return
	for _i in count:
		var spot := room.global_position + Vector2(
			randf_range(100.0, room.size.x - 100.0),
			randf_range(100.0, room.size.y - 100.0)
		)
		var hazard := FloorHazard.new()
		hazard.setup(kind, amount, seconds)
		parent.add_child(hazard)
		hazard.global_position = spot


func _heart_dark() -> void:
	if heart_veil != null and is_instance_valid(heart_veil):
		return
	var room := _heart_room()
	if room == null:
		return
	var host := Node2D.new()
	host.z_index = 0
	room.add_child(host)
	var ink := Color(0.18, 0.02, 0.05, 0.55)
	var band := 22.0
	var strips: Array[Rect2] = [
		Rect2(0, 0, room.size.x, band),
		Rect2(0, room.size.y - band, room.size.x, band),
		Rect2(0, 0, band, room.size.y),
		Rect2(room.size.x - band, 0, band, room.size.y),
	]
	for rect in strips:
		var veil := Polygon2D.new()
		veil.color = ink
		veil.polygon = PackedVector2Array([
			rect.position,
			rect.position + Vector2(rect.size.x, 0),
			rect.position + rect.size,
			rect.position + Vector2(0, rect.size.y),
		])
		host.add_child(veil)
	heart_veil = host


func _heart_busy() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	var n := 0
	for node in tree.get_nodes_in_group("heart_fx"):
		if is_instance_valid(node):
			n += 1
	return n > 0


func _heart_stillness() -> void:
	_heart_toast("It stops.")
	Sfx.world("heartbeat", global_position, -8.0, 0.48)
	heart_hold = 1.15
	warning = true


func _heart_stop_blast() -> void:
	Sfx.world("slam", global_position, 1.0, 0.6)
	Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.92, 0.7), 0.55)
	_clear_heart_waves()
	_heart_wave(damage * 1.7, 200.0, 30.0, 0.0)
	warning = false


func _heart_wave_live() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for node in tree.get_nodes_in_group("heart_fx"):
		if is_instance_valid(node) and str(node.get("kind")) == "wave":
			return true
	return false


func _clear_heart_waves() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("heart_fx"):
		if is_instance_valid(node) and str(node.get("kind")) == "wave":
			node.queue_free()


func _heart_blink(p: Node) -> void:
	var room := _heart_room()
	var from := global_position
	var landed := false
	if p != null:
		for _try in 8:
			var at: Vector2 = p.global_position + Vector2.from_angle(randf() * TAU) * randf_range(170.0, 260.0)
			if room != null:
				var local: Vector2 = at - room.global_position
				if local.x < 110.0 or local.y < 110.0 or local.x > room.size.x - 110.0 or local.y > room.size.y - 110.0:
					continue
			global_position = at
			landed = true
			break
	if not landed and room != null:
		global_position = room.global_position + room.size * 0.5
	Vfx.pulse(get_tree().current_scene, from, Color(0.45, 0.25, 0.85), 0.28)
	Vfx.pulse(get_tree().current_scene, global_position, Color(0.72, 0.9, 1.0), 0.34)
	Sfx.world("ghost", global_position, -4.0, 0.7)


func _heart_room() -> Room:
	var host := get_tree().get_first_node_in_group("dungeon")
	if host == null:
		return null
	var book: Variant = host.get("room_by")
	if book is Dictionary and (book as Dictionary).has(Vector2i.ZERO):
		var room: Variant = (book as Dictionary)[Vector2i.ZERO]
		if room is Room:
			return room
	return null


func _heart_toast(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)


func _clear_heart() -> void:
	var tree := get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("heart_fx"):
			if is_instance_valid(node):
				node.queue_free()
	if heart_veil != null and is_instance_valid(heart_veil):
		heart_veil.queue_free()
		heart_veil = null
