extends Enemy
class_name BossEnemy

var pattern := 0
var phase_state := "chase"
var state_time := 0.8
var aim := Vector2.DOWN

func _init() -> void:
	archetype = "boss"


func _load_stats() -> void:
	display_name = "Grave Warden"
	is_boss = true
	is_ranged = false
	shape_kind = "hex"
	tint = Color(0.72, 0.16, 0.14)
	var rank := maxi(1, int(floor_index / 5.0))
	var hp_m := 1.0 + float(rank - 1) * 0.42
	var dmg_m := 1.0 + float(rank - 1) * 0.2
	max_health = 260.0 * hp_m
	health = max_health
	damage = 17.0 * dmg_m
	speed = 76.0
	attack_range = 86.0
	attack_cooldown = 0.95
	spirit_drop = 34.0
	sprite_height = 92.0
	body_radius = 18.0
	shot_speed = 280.0
	shot_radius = 7.0
	shot_color = Color(1.3, 0.32, 0.2)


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
				state_time = 0.5 if pattern == 0 else 0.38
				_show_telegraph(120.0 if pattern == 0 else 70.0)
		"windup":
			wants_separate = false
			warning = true
			velocity = Vector2.ZERO
			if state_time <= 0.0:
				_resolve(dir, phase2)
		"charge":
			wants_separate = false
			warning = true
			velocity = aim * (340.0 if phase2 else 270.0)
			if dist < 52.0:
				_hurt_player(damage * 1.1)
			if state_time <= 0.0:
				phase_state = "recover"
				state_time = 0.42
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
	var p = _player()
	if pattern == 0:
		if p and global_position.distance_to(p.global_position) <= 100.0 and not _wall_between(p.global_position):
			_hurt_player(damage * 1.3)
		Vfx.burst(get_tree().current_scene, global_position, Color(0.85, 0.1, 0.08))
		Vfx.slash(get_tree().current_scene, global_position, dir, 110.0, true)
		phase_state = "recover"
		state_time = 0.45
	elif pattern == 1:
		Projectile.spawn(get_parent(), global_position + dir * 24.0, dir, damage * 0.9, false, shot_speed, 9.0, shot_color)
		phase_state = "recover"
		state_time = 0.32
	elif pattern == 2:
		var count: int = 5 if phase2 else 3
		var spread := 0.55
		for i in count:
			var t: float = 0.5 if count <= 1 else float(i) / float(count - 1)
			var ang: float = aim.angle() + lerpf(-spread, spread, t)
			var shot_dir := Vector2.from_angle(ang)
			Projectile.spawn(get_parent(), global_position + shot_dir * 22.0, shot_dir, damage * 0.72, false, shot_speed, 7.0, shot_color)
		phase_state = "recover"
		state_time = 0.48
	else:
		aim = dir
		phase_state = "charge"
		state_time = 0.36
		_show_telegraph(48.0)


func _hurt_player(amount: float) -> void:
	if hit_cd > 0.0:
		return
	var p = _player()
	if p == null or p.dead or _wall_between(p.global_position):
		return
	p.take_damage(amount)
	hit_cd = 0.55
