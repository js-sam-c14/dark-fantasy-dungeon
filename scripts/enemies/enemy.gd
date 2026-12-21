extends CharacterBody2D
class_name Enemy

signal died
signal health_changed(current: float, maximum: float)

var archetype := "skeleton"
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
var sprite_file := "skeleton.png"
var sprite_height := 90.0
var body_radius := 14.0
var is_ranged := false
var is_boss := false
var shot_speed := 280.0
var shot_radius := 7.0
var shot_color := Color(0.9, 0.75, 0.4)

var sprite: Sprite2D
var telegraph: Polygon2D
var base_scale := Vector2.ONE
var foot := -20.0
var flash := 0.0
var hit_scale := 1.0
var hit_cd := 0.0
var knockback_time := 0.0
var knockback_velocity := Vector2.ZERO
var windup_left := 0.0
var attack_wait := 0.3
var wants_separate := true
var warning := false

func _ready() -> void:
	_load_stats()
	_build()
	health_changed.emit(health, max_health)


func _load_stats() -> void:
	var row := _row(archetype)
	display_name = row["name"]
	var hp_m := 1.0 + float(floor_index - 1) * 0.26
	var dmg_m := 1.0 + float(floor_index - 1) * 0.16
	if elite:
		hp_m *= 1.45
		dmg_m *= 1.22
		display_name = "Elite " + display_name
	max_health = float(row["hp"]) * hp_m
	health = max_health
	damage = float(row["dmg"]) * dmg_m
	speed = float(row["speed"])
	attack_range = float(row["range"])
	attack_cooldown = float(row["cd"])
	windup = float(row["windup"])
	spirit_drop = float(row["spirit"])
	sprite_file = row["sprite"]
	sprite_height = float(row["height"])
	body_radius = float(row["radius"])
	is_ranged = bool(row["ranged"])
	shot_speed = 260.0 if archetype == "archer" else 320.0
	shot_radius = 6.0 if archetype == "archer" else 8.0
	if archetype == "mage":
		shot_color = Color(0.55, 0.8, 2.1)
	elif archetype == "archer":
		shot_color = Color(1.3, 1.05, 0.55)
	else:
		shot_color = Color(1.2, 0.4, 0.3)


func _row(id: String) -> Dictionary:
	match id:
		"archer":
			return {"name": "Skeleton Archer", "hp": 30.0, "dmg": 8.0, "speed": 82.0, "range": 250.0, "cd": 1.3, "windup": 0.32, "spirit": 5.0, "sprite": "archer.png", "height": 92.0, "radius": 13.0, "ranged": true}
		"demon":
			return {"name": "Demon", "hp": 54.0, "dmg": 13.0, "speed": 145.0, "range": 46.0, "cd": 0.72, "windup": 0.2, "spirit": 6.0, "sprite": "demon.png", "height": 96.0, "radius": 15.0, "ranged": false}
		"mage":
			return {"name": "Dark Mage", "hp": 34.0, "dmg": 11.0, "speed": 76.0, "range": 240.0, "cd": 1.45, "windup": 0.42, "spirit": 6.0, "sprite": "mage.png", "height": 94.0, "radius": 13.0, "ranged": true}
		"brute":
			return {"name": "Brute", "hp": 110.0, "dmg": 18.0, "speed": 62.0, "range": 60.0, "cd": 1.55, "windup": 0.62, "spirit": 8.0, "sprite": "brute.png", "height": 112.0, "radius": 20.0, "ranged": false}
		_:
			return {"name": "Skeleton", "hp": 40.0, "dmg": 9.0, "speed": 105.0, "range": 48.0, "cd": 0.95, "windup": 0.3, "spirit": 4.0, "sprite": "skeleton.png", "height": 92.0, "radius": 14.0, "ranged": false}


func _build() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = body_radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	_add_shadow()
	sprite = Sprite2D.new()
	add_child(sprite)
	Art.apply(sprite, "res://assets/sprites/%s" % sprite_file, sprite_height, Color.WHITE, true)
	base_scale = sprite.scale
	foot = 6.0 - sprite_height * 0.42
	sprite.position = Vector2(0, foot)
	telegraph = Polygon2D.new()
	telegraph.polygon = _unit_circle(20)
	telegraph.color = Color(1, 0.15, 0.1, 0.0)
	telegraph.visible = false
	telegraph.z_index = -1
	add_child(telegraph)
	add_to_group("enemies")


func _unit_circle(n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2(cos(a), sin(a)))
	return pts


func _add_shadow() -> void:
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pts.append(Vector2(cos(a) * body_radius * 1.15, sin(a) * body_radius * 0.42 + body_radius * 0.35))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.45)
	shadow.z_index = -2
	add_child(shadow)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	flash = maxf(flash - delta, 0.0)
	hit_cd = maxf(hit_cd - delta, 0.0)
	_ai(delta)
	if knockback_time > 0.0:
		velocity = knockback_velocity
		knockback_time -= delta
	elif wants_separate:
		_separate()
	move_and_slide()
	_animate(delta)


func _ai(delta: float) -> void:
	if is_ranged:
		_ranged_ai(delta)
	else:
		_melee_ai(delta)


func _player():
	return get_tree().get_first_node_in_group("player")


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
	if windup_left > 0.0:
		windup_left -= delta
		wants_separate = false
		warning = true
		velocity = Vector2.ZERO
		_show_telegraph(attack_range + 6.0)
		if windup_left <= 0.0:
			_hide_telegraph()
			warning = false
			if dist <= attack_range + 10.0 and not p.dead:
				p.take_damage(damage)
				Vfx.slash(get_tree().current_scene, global_position, dir, attack_range, false)
			attack_wait = attack_cooldown
		return
	attack_wait = maxf(attack_wait - delta, 0.0)
	if dist > attack_range * 0.82:
		velocity = dir * speed
		_hide_telegraph()
	else:
		velocity = dir * speed * 0.15
		if attack_wait <= 0.0:
			windup_left = windup
			_show_telegraph(attack_range + 6.0)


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
	var los := _has_los(p)
	if windup_left > 0.0:
		windup_left -= delta
		warning = true
		velocity = Vector2.ZERO
		wants_separate = false
		if windup_left <= 0.0:
			warning = false
			if los and dist <= attack_range + 20.0 and not p.dead:
				Projectile.spawn(get_parent(), global_position + dir * 18.0, dir, damage, false, shot_speed, shot_radius, shot_color)
			attack_wait = attack_cooldown
		return
	attack_wait = maxf(attack_wait - delta, 0.0)
	if dist > attack_range * 0.92 or not los:
		velocity = dir * speed
	elif dist < 120.0:
		velocity = -dir * speed
	else:
		velocity = Vector2.ZERO
		if attack_wait <= 0.0 and los:
			windup_left = windup


func _has_los(target: Node2D) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return true
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query).is_empty()


func _separate() -> void:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not is_instance_valid(node) or not node.alive:
			continue
		var away: Vector2 = global_position - node.global_position
		var dist := away.length()
		if dist < 30.0 and dist > 0.01:
			push += away.normalized() * (30.0 - dist)
	velocity += push * 2.2


func _show_telegraph(radius: float) -> void:
	if telegraph == null:
		return
	telegraph.visible = true
	telegraph.scale = Vector2(radius, radius)
	telegraph.color = Color(1.0, 0.18, 0.1, 0.32)


func _hide_telegraph() -> void:
	if telegraph:
		telegraph.visible = false


func _animate(_delta: float) -> void:
	if sprite == null:
		return
	if flash > 0.0:
		sprite.modulate = Color(2.6, 2.6, 2.6)
	elif warning:
		sprite.modulate = Color(1.55, 0.62, 0.5)
	else:
		sprite.modulate = Color.WHITE
	var p = _player()
	if p:
		sprite.flip_h = p.global_position.x < global_position.x
	var moving := velocity.length() > 12.0
	var bob := sin(float(Time.get_ticks_msec()) / (130.0 if moving else 360.0)) * (2.6 if moving else 1.0)
	sprite.position = Vector2(0, foot + bob)
	if hit_scale > 1.0:
		hit_scale = move_toward(hit_scale, 1.0, _delta * 2.4)
	sprite.scale = base_scale * hit_scale


func take_damage(amount: float, hit_dir: Vector2 = Vector2.ZERO, knock: float = 70.0, crit: bool = false) -> void:
	if not alive:
		return
	health -= amount
	flash = 0.08
	hit_scale = 1.16 if not crit else 1.28
	if hit_dir.length() > 0.01:
		knockback_velocity = hit_dir.normalized() * knock
		knockback_time = 0.1
	health_changed.emit(health, max_health)
	var root := get_tree().current_scene
	var col := Color(1.0, 0.82, 0.25) if crit else Color(1.0, 0.92, 0.86)
	Vfx.number(root, global_position + Vector2(0, -sprite_height * 0.55), amount, col)
	Vfx.burst(root, global_position, Color(0.75, 0.05, 0.05, 0.9))
	if health <= 0.0:
		_die()


func _die() -> void:
	if not alive:
		return
	alive = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	_hide_telegraph()
	var p = _player()
	if p and p.has_method("add_spirit_from_kill"):
		p.add_spirit_from_kill(spirit_drop)
	if not is_boss and randf() < 0.16 and get_parent():
		var cid := "stimpack" if randf() < 0.62 else "spirit_vial"
		WorldPickup.spawn(get_parent(), global_position + Vector2(randf_range(-10, 10), 6), "consumable", ItemDB.consumable(cid, 1))
	died.emit()
	Vfx.burst(get_tree().current_scene, global_position, Color(0.55, 0.02, 0.02))
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_property(sprite, "position:y", foot - 10.0, 0.35)
	tw.finished.connect(queue_free)


func silence() -> void:
	alive = false
	set_physics_process(false)
