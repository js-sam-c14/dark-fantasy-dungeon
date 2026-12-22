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
var world_id := "crypt"


func _init() -> void:
	archetype = "boss"


func _load_stats() -> void:
	is_boss = true
	is_ranged = false
	var rank := maxi(1, int(floor_index / 5.0))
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
	var hp_m := 1.0 + float(rank - 1) * 0.22
	var dmg_m := 1.0 + float(rank - 1) * 0.1
	if tier == 2:
		hp_m *= 1.18
		dmg_m *= 1.08
	elif tier == 1:
		hp_m *= 1.08
	var mood_m := _mood_scale()
	hp_m *= mood_m
	dmg_m *= mood_m
	boss_kind = 0
	display_name = _boss_title(wid, tier)
	shape_kind = "hex"
	tint = Color(0.72, 0.16, 0.14)
	max_health = 260.0 * hp_m
	damage = 17.0 * dmg_m
	speed = 76.0
	attack_range = 86.0
	sprite_height = 92.0
	body_radius = 18.0
	shot_color = Color(1.3, 0.32, 0.2)
	if wid == "tombs":
		boss_kind = 1
		shape_kind = "circle"
		tint = Color(0.9, 0.7, 0.32)
		max_health = 250.0 * hp_m
		damage = 16.0 * dmg_m
		speed = 70.0
		attack_range = 104.0
		sprite_height = 90.0
		body_radius = 17.0
		shot_color = Color(1.1, 0.78, 0.28)
	elif wid == "basements":
		boss_kind = 2
		shape_kind = "star"
		tint = Color(0.42, 0.5, 0.38)
		max_health = 340.0 * hp_m
		damage = 21.0 * dmg_m
		speed = 48.0
		attack_range = 96.0
		sprite_height = 108.0
		body_radius = 22.0
		shot_color = Color(0.45, 0.9, 0.5)
	elif wid == "choir":
		boss_kind = 1
		shape_kind = "circle"
		tint = Color(0.7, 0.56, 0.95)
		max_health = 280.0 * hp_m
		damage = 16.0 * dmg_m
		speed = 64.0
		attack_range = 108.0
		sprite_height = 92.0
		body_radius = 17.0
		shot_color = Color(0.78, 0.55, 1.15)
	health = max_health
	attack_cooldown = 0.95
	spirit_drop = 34.0
	shot_speed = 280.0
	shot_radius = 7.0


func _build() -> void:
	super._build()
	if boss_kind == 1:
		_build_saint()
	elif boss_kind == 2:
		_build_colossus()
	else:
		_build_warden()
	_world_marks()


func _boss_title(wid: String, tier: int) -> String:
	var names: Array[String] = ["Grave Knight", "Crypt Lord", "Grave Warden"]
	if wid == "tombs":
		names = ["Sand Acolyte", "Tomb Guardian", "Dust Pharaoh"]
	elif wid == "basements":
		names = ["Valve Fiend", "Pipe Warden", "Boiler King"]
	elif wid == "choir":
		names = ["Glass Acolyte", "Hymn Saint", "Pale Cantor"]
	return names[clampi(tier, 0, 2)]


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
	elif world_id == "choir":
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([
			Vector2(10, -8), Vector2(18, 0), Vector2(10, 8), Vector2(6, 0)
		])
		shard.color = Color(0.72, 0.55, 1.0, 0.85)
		shard.z_index = 2
		add_child(shard)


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
	if world_id == "choir":
		gold = Color(0.74, 0.58, 1.0, 0.9)
		orb = Color(0.7, 0.5, 1.05)
		light = Color(0.68, 0.48, 1.1)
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
	_boss_light(light, 0.7, 1.8)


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


func _ai(delta: float) -> void:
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
			velocity = _goal_velocity(p.global_position, speed * (1.15 if phase2 else 1.0))
			if state_time <= 0.0 and dist < 480.0:
				aim = dir
				phase_state = "windup"
				state_time = 0.62 if pattern == 0 else 0.4
				var tele: float = 140.0 if pattern == 0 else 76.0
				if boss_kind == 2 and pattern == 0:
					tele = 170.0
				_show_telegraph(tele)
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
					Projectile.spawn(get_parent(), global_position + aim * 18.0, aim, damage * 0.8, false, 240.0, 8.0, shot_color, "orb", 1.5, 1, "magic")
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
				pattern = (pattern + 1) % (4 if phase2 else 3)


func _resolve(dir: Vector2, phase2: bool) -> void:
	_hide_telegraph()
	warning = false
	if boss_kind == 1:
		_resolve_saint(dir, phase2)
	elif boss_kind == 2:
		_resolve_colossus(dir, phase2)
	else:
		_resolve_warden(dir, phase2)


func _resolve_warden(dir: Vector2, phase2: bool) -> void:
	var p = _player()
	if pattern == 0:
		Sfx.world("slam", global_position, 0.0, randf_range(0.9, 1.05))
		if p and global_position.distance_to(p.global_position) <= 100.0 and not _wall_between(p.global_position):
			_hurt_player(damage * 1.3)
		Vfx.burst(get_tree().current_scene, global_position, Color(0.85, 0.1, 0.08))
		Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.18, 0.1), 0.42)
		Vfx.slash(get_tree().current_scene, global_position, dir, 110.0, true)
		phase_state = "recover"
		state_time = 0.45
	elif pattern == 1:
		Sfx.world("magic", global_position, -2.0, 0.82)
		var shot := Projectile.spawn(get_parent(), global_position + dir * 24.0, dir, damage * 0.9, false, shot_speed, 9.0, shot_color)
		shot.hit_kind = "magic"
		phase_state = "recover"
		state_time = 0.32
	elif pattern == 2:
		Sfx.world("magic", global_position, -1.0, 0.74)
		var count: int = 5 if phase2 else 3
		var spread := 0.55
		for i in count:
			var t: float = 0.5 if count <= 1 else float(i) / float(count - 1)
			var ang: float = aim.angle() + lerpf(-spread, spread, t)
			var shot_dir := Vector2.from_angle(ang)
			var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 22.0, shot_dir, damage * 0.72, false, shot_speed, 7.0, shot_color)
			shot.hit_kind = "magic"
		phase_state = "recover"
		state_time = 0.48
	else:
		_begin_charge(dir, 300.0 if phase2 else 270.0, 0.36, false)


func _resolve_saint(dir: Vector2, phase2: bool) -> void:
	var p = _player()
	if pattern == 0:
		Sfx.world("magic", global_position, -2.0, 0.9)
		var count: int = 8 if phase2 else 6
		for i in count:
			var ang: float = TAU * float(i) / float(count)
			var shot_dir := Vector2.from_angle(ang)
			var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 20.0, shot_dir, damage * 0.55, false, 140.0, 8.0, shot_color, "orb", 2.1, 1, "magic")
			shot.hit_kind = "magic"
		Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.86, 0.4), 0.4)
		phase_state = "recover"
		state_time = 0.5
	elif pattern == 1:
		Sfx.world("magic", global_position, -1.0, 1.05)
		var count: int = 4 if phase2 else 3
		for i in count:
			var shot_dir := aim
			var shot := Projectile.spawn(get_parent(), global_position + shot_dir * (16.0 + float(i) * 18.0), shot_dir, damage * 0.68, false, 520.0, 4.0, Color(0.85, 0.95, 1.25), "shard", 0.7, 2, "magic")
			shot.hit_kind = "magic"
		phase_state = "recover"
		state_time = 0.36
	elif pattern == 2:
		Sfx.world("slam", global_position, -1.0, 1.15)
		if p and global_position.distance_to(p.global_position) <= 120.0 and not _wall_between(p.global_position):
			_hurt_player(damage * 1.15)
		Vfx.pulse(get_tree().current_scene, global_position, Color(1.05, 0.9, 0.45), 0.48)
		Vfx.burst(get_tree().current_scene, global_position, Color(1.0, 0.82, 0.4))
		phase_state = "recover"
		state_time = 0.4
	else:
		_begin_charge(dir, 250.0, 0.34, true)


func _resolve_colossus(dir: Vector2, phase2: bool) -> void:
	var p = _player()
	if pattern == 0:
		Sfx.world("slam", global_position, 1.0, 0.72)
		if p and global_position.distance_to(p.global_position) <= 130.0 and not _wall_between(p.global_position):
			_hurt_player(damage * 1.45)
		Vfx.burst(get_tree().current_scene, global_position, Color(0.7, 0.55, 0.3))
		Vfx.pulse(get_tree().current_scene, global_position, Color(0.9, 0.6, 0.3), 0.62)
		Vfx.slash(get_tree().current_scene, global_position, dir, 140.0, true, Color(0.9, 0.75, 0.4))
		phase_state = "recover"
		state_time = 0.55
	elif pattern == 1:
		Sfx.world("bone", global_position, -2.0, 0.8)
		var count: int = 7 if phase2 else 5
		var spread := 0.85
		for i in count:
			var t: float = 0.5 if count <= 1 else float(i) / float(count - 1)
			var ang: float = aim.angle() + lerpf(-spread, spread, t)
			var shot_dir := Vector2.from_angle(ang)
			var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 24.0, shot_dir, damage * 0.62, false, 340.0, 5.5, Color(0.95, 0.84, 0.55), "shard", 1.1, 1, "magic")
			shot.hit_kind = "magic"
		phase_state = "recover"
		state_time = 0.46
	elif pattern == 2:
		Sfx.world("roar", global_position, -1.0, 0.58)
		_begin_charge(dir, 390.0 if phase2 else 330.0, 0.55, false)
	else:
		Sfx.world("slam", global_position, 0.0, 0.64)
		var count: int = 8
		for i in count:
			var ang: float = TAU * float(i) / float(count)
			var shot_dir := Vector2.from_angle(ang)
			var shot := Projectile.spawn(get_parent(), global_position + shot_dir * 26.0, shot_dir, damage * 0.7 * randf_range(0.92, 1.08), false, 260.0, 6.5, shot_color, "shard", 1.3, 1, "magic")
			shot.hit_kind = "magic"
		Vfx.pulse(get_tree().current_scene, global_position, Color(0.85, 0.55, 0.28), 0.55)
		phase_state = "recover"
		state_time = 0.58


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
