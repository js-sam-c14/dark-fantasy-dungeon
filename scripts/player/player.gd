extends CharacterBody2D
class_name Player

signal health_changed(current: float, maximum: float)
signal spirit_changed(current: float, maximum: float)
signal inventory_changed
signal died
signal hurt
signal interact_prompt(text: String)

const BASE_HP := 100.0
const BASE_SPIRIT := 100.0
const BASE_SPEED := 230.0

var health := BASE_HP
var max_health := BASE_HP
var spirit := BASE_SPIRIT
var max_spirit := BASE_SPIRIT
var speed_mult := 1.0
var damage_mult := 1.0
var reduction := 0.0
var crit_chance := 0.05
var spirit_on_kill := 5.0

var weapons: Array = [null, null, null]
var current_weapon_slot := 0
var consumables := {"stimpack": 2, "spirit_vial": 1}
var selected_item := "stimpack"
var talismans: Array = [null, null]
var active_talisman := 0

var dead := false
var attack_cd := 0.0
var dodge_left := 0.0
var dodge_cd := 0.0
var invuln := 0.0
var hit_flash := 0.0
var shake := 0.0
var lunge := Vector2.ZERO
var last_prompt := ""

var sprite: Sprite2D
var camera: Camera2D
var base_scale := Vector2.ONE
var foot := -30.0

func _ready() -> void:
	InputSetup.install()
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = 13.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	_add_shadow()
	sprite = Sprite2D.new()
	add_child(sprite)
	Art.apply(sprite, "res://assets/sprites/player.png", 100.0, Color(0.3, 0.45, 0.8), true)
	base_scale = sprite.scale
	foot = 4.0 - 100.0 * 0.42
	camera = Camera2D.new()
	camera.zoom = Vector2(1.5, 1.5)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)
	camera.make_current()
	_add_player_light()
	_add_dust()
	weapons[0] = ItemDB.weapon_by_id("rusty_sword")
	health = BASE_HP
	spirit = BASE_SPIRIT
	_recompute()
	inventory_changed.emit()


func _add_shadow() -> void:
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 6.0 + 8.0))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.45)
	shadow.z_index = -2
	add_child(shadow)


func _add_player_light() -> void:
	var light := PointLight2D.new()
	if ResourceLoader.exists("res://assets/sprites/light.png"):
		light.texture = load("res://assets/sprites/light.png")
	light.texture_scale = 1.45
	light.color = Color(0.72, 0.82, 1.0)
	light.energy = 0.62
	add_child(light)


func _add_dust() -> void:
	var dust := CPUParticles2D.new()
	dust.amount = 26
	dust.lifetime = 4.5
	dust.preprocess = 1.5
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(480, 300)
	dust.direction = Vector2(0, -1)
	dust.spread = 50.0
	dust.gravity = Vector2(0, -2)
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 10.0
	dust.scale_amount_min = 1.4
	dust.scale_amount_max = 2.8
	dust.color = Color(1, 1, 1, 0.14)
	dust.z_index = -8
	camera.add_child(dust)


func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_cd = maxf(attack_cd - delta, 0.0)
	dodge_cd = maxf(dodge_cd - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0)
	hit_flash = maxf(hit_flash - delta, 0.0)
	lunge = lunge.move_toward(Vector2.ZERO, delta * 140.0)
	if dodge_left > 0.0:
		dodge_left -= delta
		move_and_slide()
		_animate()
		_shake(delta)
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input * BASE_SPEED * speed_mult
	if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0 and input.length() > 0.1:
		velocity = input.normalized() * 700.0
		dodge_left = 0.13
		dodge_cd = 0.46
		invuln = 0.2
	if Input.is_action_just_pressed("quick_attack"):
		_attack(false)
	elif Input.is_action_just_pressed("heavy_attack"):
		_attack(true)
	if Input.is_action_just_pressed("weapon_1"):
		_switch_slot(0)
	elif Input.is_action_just_pressed("weapon_2"):
		_switch_slot(1)
	elif Input.is_action_just_pressed("weapon_3"):
		_switch_slot(2)
	if Input.is_action_just_pressed("use_consumable"):
		_use_item()
	if Input.is_action_just_pressed("switch_talisman"):
		switch_talisman()
	if Input.is_action_just_pressed("cycle_consumable"):
		selected_item = "spirit_vial" if selected_item == "stimpack" else "stimpack"
		inventory_changed.emit()
	if Input.is_action_just_pressed("drop_weapon"):
		drop_weapon()
	if Input.is_action_just_pressed("interact"):
		_interact()
	move_and_slide()
	_update_prompt()
	_animate()
	_shake(delta)


func _attack(heavy: bool) -> void:
	if attack_cd > 0.0 or dead:
		return
	var w := _weapon()
	if w.is_empty():
		return
	var cost := float(w.get("spirit", 0.0))
	if heavy:
		cost *= 1.65
	if cost > 0.0 and spirit < cost:
		return
	if cost > 0.0:
		spirit = maxf(0.0, spirit - cost)
		spirit_changed.emit(spirit, max_spirit)
	var spd := maxf(0.25, float(w.get("speed", 1.0)))
	attack_cd = (0.5 if heavy else 0.26) / spd
	var dmg := float(w.get("damage", 10.0)) * damage_mult * (float(w.get("heavy", 1.6)) if heavy else 1.0)
	var crit := randf() < crit_chance
	if crit:
		dmg *= 1.85
	var aim := _aim_dir()
	lunge = aim * (26.0 if heavy else 14.0)
	if w.get("attack", "melee") == "magic":
		var radius := 8.0 * (1.55 if heavy else 1.0)
		var shot_spd := float(w.get("shot_speed", 360.0)) * (0.82 if heavy else 1.0)
		var col := Color(0.65, 0.9, 2.3) if not heavy else Color(1.2, 0.75, 2.4)
		Projectile.spawn(get_parent(), global_position + aim * 22.0, aim, dmg, true, shot_spd, radius, col)
		add_shake(4.0 if not heavy else 7.0)
	else:
		var reach := float(w.get("range", 80.0)) * (1.12 if heavy else 1.0)
		var arc := float(w.get("arc", 0.3))
		if heavy:
			arc = maxf(-0.15, arc - 0.18)
		Vfx.slash(get_tree().current_scene, global_position, aim, reach, heavy)
		add_shake(3.5 if not heavy else 7.5)
		for node in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(node) or not node.alive:
				continue
			var to: Vector2 = node.global_position - global_position
			var dist := to.length()
			if dist > reach + 14.0:
				continue
			if dist > 1.0 and to.normalized().dot(aim) < arc:
				continue
			node.take_damage(dmg, to.normalized(), float(w.get("knock", 90.0)) * (1.35 if heavy else 1.0), crit)


func _aim_dir() -> Vector2:
	var d := get_global_mouse_position() - global_position
	if d.length() < 2.0:
		return Vector2.DOWN
	return d.normalized()


func _weapon() -> Dictionary:
	var w = weapons[current_weapon_slot]
	if w == null:
		return {}
	return w


func _switch_slot(index: int) -> void:
	current_weapon_slot = index
	inventory_changed.emit()


func _use_item() -> void:
	var count := int(consumables.get(selected_item, 0))
	if count <= 0 or dead:
		return
	consumables[selected_item] = count - 1
	if selected_item == "stimpack":
		heal(36.0)
		Vfx.number(get_tree().current_scene, global_position + Vector2(0, -40), 36.0, Color(0.5, 1.0, 0.55))
	else:
		spirit = minf(max_spirit, spirit + 42.0)
		spirit_changed.emit(spirit, max_spirit)
		Vfx.number(get_tree().current_scene, global_position + Vector2(0, -40), 42.0, Color(0.45, 0.7, 1.0))
	inventory_changed.emit()


func switch_talisman() -> void:
	active_talisman = 1 - active_talisman
	_recompute()
	inventory_changed.emit()


func drop_weapon() -> void:
	var w = weapons[current_weapon_slot]
	if w == null:
		return
	weapons[current_weapon_slot] = null
	WorldPickup.spawn(get_parent(), global_position + Vector2(28, 12), "weapon", w)
	inventory_changed.emit()


func equip_weapon(item: Dictionary):
	var copy := item.duplicate(true)
	for i in 3:
		if weapons[i] == null:
			weapons[i] = copy
			if _weapon().is_empty():
				current_weapon_slot = i
			inventory_changed.emit()
			return null
	var old = weapons[current_weapon_slot]
	weapons[current_weapon_slot] = copy
	inventory_changed.emit()
	return old


func equip_talisman(item: Dictionary):
	var copy := item.duplicate(true)
	if talismans[0] == null:
		talismans[0] = copy
		active_talisman = 0
		_recompute()
		inventory_changed.emit()
		return null
	if talismans[1] == null:
		talismans[1] = copy
		_recompute()
		inventory_changed.emit()
		return null
	var old = talismans[active_talisman]
	talismans[active_talisman] = copy
	_recompute()
	inventory_changed.emit()
	return old


func receive_reward(reward: Dictionary) -> void:
	var kind := str(reward.get("kind", ""))
	var item: Dictionary = reward.get("item", {})
	if kind == "weapon":
		var old = equip_weapon(item)
		if old != null:
			WorldPickup.spawn(get_parent(), global_position + Vector2(32, 14), "weapon", old)
	elif kind == "talisman":
		var old = equip_talisman(item)
		if old != null:
			WorldPickup.spawn(get_parent(), global_position + Vector2(-32, 14), "talisman", old)
	elif kind == "consumable":
		var id := str(item.get("id", "stimpack"))
		var amt := int(item.get("amount", 1))
		consumables[id] = int(consumables.get(id, 0)) + amt
		inventory_changed.emit()
	Vfx.burst(get_parent(), global_position, ItemDB.rarity_color(str(reward.get("rarity", "common"))))


func _recompute() -> void:
	var old_max := max_health
	damage_mult = 1.0
	speed_mult = 1.0
	reduction = 0.0
	crit_chance = 0.05
	spirit_on_kill = 5.0
	max_health = BASE_HP
	var t = talismans[active_talisman]
	if t != null:
		var v := float(t.get("value", 0.0))
		match str(t.get("effect", "")):
			"damage":
				damage_mult += v
			"health":
				max_health += v
			"spirit_kill":
				spirit_on_kill += v
			"speed":
				speed_mult += v
			"reduction":
				reduction += v
			"crit":
				crit_chance += v
	reduction = clampf(reduction, 0.0, 0.6)
	if max_health > old_max:
		health += max_health - old_max
	health = minf(health, max_health)
	health_changed.emit(health, max_health)


func add_spirit_from_kill(amount: float) -> void:
	if dead:
		return
	var bonus := maxf(0.0, spirit_on_kill - 5.0)
	spirit = minf(max_spirit, spirit + amount + bonus)
	spirit_changed.emit(spirit, max_spirit)


func heal(amount: float) -> void:
	if dead:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func take_damage(amount: float) -> void:
	if dead or invuln > 0.0:
		return
	var dealt := maxf(1.0, amount * (1.0 - reduction))
	health = maxf(0.0, health - dealt)
	hit_flash = 0.12
	add_shake(8.0)
	health_changed.emit(health, max_health)
	hurt.emit()
	Vfx.number(get_tree().current_scene, global_position + Vector2(0, -48), dealt, Color(1.0, 0.35, 0.3))
	if health <= 0.0:
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2.ZERO
	died.emit()
	set_physics_process(false)


func _interact() -> void:
	var target = _nearest()
	if target and target.has_method("interact"):
		target.interact(self)


func _update_prompt() -> void:
	var target = _nearest()
	var text := ""
	if target and target.has_method("prompt_text"):
		text = "E   " + str(target.prompt_text())
	if text != last_prompt:
		last_prompt = text
		interact_prompt.emit(text)


func _nearest():
	var best = null
	var best_d := 72.0
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(node):
			continue
		if node.has_method("can_interact") and not node.can_interact():
			continue
		var dist := global_position.distance_to(node.global_position)
		if dist < best_d:
			best = node
			best_d = dist
	return best


func _animate() -> void:
	if sprite == null:
		return
	var aim := _aim_dir()
	sprite.flip_h = aim.x < 0.0
	var moving := velocity.length() > 20.0 and dodge_left <= 0.0
	var bob := sin(float(Time.get_ticks_msec()) / (120.0 if moving else 420.0)) * (2.4 if moving else 1.0)
	sprite.position = Vector2(lunge.x, foot + bob + lunge.y * 0.2)
	if hit_flash > 0.0:
		sprite.modulate = Color(2.4, 2.4, 2.4, 1)
	elif invuln > 0.0:
		var a := 0.4 if int(Time.get_ticks_msec() / 45.0) % 2 == 0 else 0.85
		sprite.modulate = Color(0.8, 0.9, 1.0, a)
	elif _weapon().get("attack", "") == "magic":
		sprite.modulate = Color(0.82, 0.9, 1.25)
	else:
		sprite.modulate = Color.WHITE


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func _shake(delta: float) -> void:
	if camera == null:
		return
	if shake > 0.0:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
		shake = move_toward(shake, 0.0, delta * 30.0)
	else:
		camera.offset = Vector2.ZERO


func snap_camera() -> void:
	if camera:
		camera.offset = Vector2.ZERO
		camera.reset_smoothing()
