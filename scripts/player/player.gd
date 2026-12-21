extends CharacterBody2D
class_name Player

signal health_changed(current: float, maximum: float)
signal spirit_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal inventory_changed
signal died
signal hurt
signal interact_prompt(text: String)

const BASE_HP := 100.0
const BASE_SPIRIT := 100.0
const BASE_STAMINA := 100.0
const BASE_SPEED := 210.0

var health := BASE_HP
var max_health := BASE_HP
var spirit := BASE_SPIRIT
var max_spirit := BASE_SPIRIT
var stamina := BASE_STAMINA
var max_stamina := BASE_STAMINA
var speed_mult := 1.0
var damage_mult := 1.0
var reduction := 0.0
var crit_chance := 0.05
var spirit_on_kill := 8.0

var weapons: Array = [null, null, null]
var current_weapon_slot := 0
var consumables := {"stimpack": 2, "spirit_vial": 1}
var selected_item := "stimpack"
var talismans: Array = [null, null]
var active_talisman := 0
var armor: Array = [null, null]
var melee_resist := 0.0
var magic_resist := 0.0

var dead := false
var attack_cd := 0.0
var dodge_left := 0.0
var dodge_cd := 0.0
var invuln := 0.0
var hit_flash := 0.0
var shake := 0.0
var lunge := Vector2.ZERO
var last_prompt := ""
var stamina_delay := 0.0
var sprinting := false

var figure: Node2D
var held: Sprite2D
var weapon_glow: PointLight2D
var helm_mark: Polygon2D
var plate_mark: Polygon2D
var camera: Camera2D
var body_light: PointLight2D
var aim_light: PointLight2D
var step_t := 0.0
var shown_aim := Vector2.DOWN
var held_len := 22.0


func _ready() -> void:
	InputSetup.install()
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	_add_shadow()
	figure = Node2D.new()
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.62, 0.62)
	figure.add_child(body)
	held = Sprite2D.new()
	held.z_index = 2
	figure.add_child(held)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.72, 1.72)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)
	camera.make_current()
	_add_player_light()
	weapons[0] = ItemDB.weapon_by_id("rusty_sword")
	health = BASE_HP
	spirit = BASE_SPIRIT
	stamina = BASE_STAMINA
	_recompute()
	_sync_held()
	inventory_changed.emit()
	stamina_changed.emit(stamina, max_stamina)


func _add_shadow() -> void:
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-6, 5), Vector2(6, 5), Vector2(4, 8), Vector2(-4, 8)
	])
	shadow.color = Color(0, 0, 0, 0.4)
	shadow.z_index = -2
	add_child(shadow)


func _add_player_light() -> void:
	var light := PointLight2D.new()
	body_light = light
	Art.configure_light(light, Color(0.86, 0.9, 1.0), 0.86, 1.22)
	add_child(light)
	aim_light = PointLight2D.new()
	aim_light.texture = Art.cone_texture()
	aim_light.texture_scale = 0.88
	aim_light.color = Color(1.0, 0.84, 0.55)
	aim_light.energy = 1.25
	aim_light.shadow_enabled = true
	aim_light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	aim_light.shadow_color = Color(0, 0, 0, 1)
	add_child(aim_light)


func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_cd = maxf(attack_cd - delta, 0.0)
	dodge_cd = maxf(dodge_cd - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0)
	hit_flash = maxf(hit_flash - delta, 0.0)
	lunge = lunge.move_toward(Vector2.ZERO, delta * 120.0)
	if dodge_left > 0.0:
		dodge_left -= delta
		move_and_slide()
		_animate()
		_shake(delta)
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var sprint: bool = Input.is_action_pressed("sprint") and input.length() > 0.1 and stamina > 4.0
	sprinting = sprint
	velocity = input * BASE_SPEED * speed_mult * (1.55 if sprint else 1.0)
	if sprint:
		stamina = maxf(0.0, stamina - 32.0 * delta)
		stamina_delay = 0.4
	else:
		stamina_delay = maxf(0.0, stamina_delay - delta)
		if stamina_delay <= 0.0:
			stamina = minf(max_stamina, stamina + 24.0 * delta)
	stamina_changed.emit(stamina, max_stamina)
	if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0 and input.length() > 0.1 and stamina >= 18.0:
		stamina = maxf(0.0, stamina - 18.0)
		stamina_delay = 0.45
		stamina_changed.emit(stamina, max_stamina)
		velocity = input.normalized() * 640.0
		dodge_left = 0.12
		dodge_cd = 0.48
		invuln = 0.18
		Vfx.afterimage(get_tree().current_scene, global_position, Color(0.78, 0.86, 1.0))
		Sfx.world("dodge", global_position, 0.0, randf_range(0.94, 1.08))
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
	_steps(delta)
	move_and_slide()
	_update_prompt()
	_animate()
	_shake(delta)


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event.is_action_pressed("weapon_next"):
		_cycle_weapon(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("weapon_prev"):
		_cycle_weapon(-1)
		get_viewport().set_input_as_handled()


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
	var spd := maxf(0.35, float(w.get("speed", 1.0)))
	attack_cd = (0.66 if heavy else 0.38) / spd
	var dmg := float(w.get("damage", 10.0)) * damage_mult
	var magic: bool = str(w.get("attack", "melee")) == "magic"
	if magic:
		dmg *= 1.12
	if heavy:
		dmg *= float(w.get("heavy", 1.6))
	var crit := randf() < crit_chance
	if crit:
		dmg *= 1.85
	var aim := _aim_dir()
	lunge = aim * (8.0 if heavy else 5.0)
	if magic:
		_cast_magic(w, aim, dmg, heavy)
	else:
		_melee(w, aim, dmg, heavy, crit)


func _cast_magic(w: Dictionary, aim: Vector2, dmg: float, heavy: bool) -> void:
	var style := str(w.get("style", "bolt"))
	var cast_id := "fire" if style == "flames" else "magic"
	Sfx.world(cast_id, global_position, 0.0, randf_range(0.92, 1.08))
	Vfx.burst(get_tree().current_scene, global_position + aim * 12.0, Color(0.62, 0.78, 1.35))
	Vfx.pulse(get_tree().current_scene, global_position, Color(0.5, 0.68, 1.2), 0.24)
	var base_spd := float(w.get("shot_speed", 360.0))
	var pierce := int(w.get("pierce", 1))
	if style == "flames":
		var count: int = 5 if heavy else 3
		var spread: float = 0.58 if heavy else 0.34
		var each := dmg * (0.42 if heavy else 0.38)
		for i in count:
			var t: float = 0.5 if count <= 1 else float(i) / float(count - 1)
			var ang: float = aim.angle() + lerpf(-spread, spread, t)
			var dir := Vector2.from_angle(ang)
			Projectile.spawn(get_parent(), global_position + dir * 14.0, dir, each, true, base_spd, 5.2, Color(1.3, 0.46, 0.12), "flames", 0.32, pierce)
		add_shake(3.0 if not heavy else 5.0)
		return
	if style == "nova":
		var core := Color(1.05, 0.72, 0.28)
		Projectile.spawn(get_parent(), global_position + aim * 16.0, aim, dmg * 0.7, true, base_spd * 0.72, 10.0, core, "orb", 1.25, pierce)
		var fan: int = 4 if heavy else 2
		var fan_spread: float = 0.7 if heavy else 0.46
		for i in fan:
			var t: float = 0.5 if fan <= 1 else float(i) / float(fan - 1)
			var ang: float = aim.angle() + lerpf(-fan_spread, fan_spread, t)
			var dir := Vector2.from_angle(ang)
			Projectile.spawn(get_parent(), global_position + dir * 14.0, dir, dmg * 0.42, true, base_spd, 4.2, Color(0.7, 0.9, 1.3), "shard", 0.85, pierce)
		add_shake(4.0 if not heavy else 6.0)
		return
	var radius := 6.5
	var life := 1.15
	var col := Color(0.62, 0.82, 1.5)
	var spd := base_spd
	if style == "shard":
		radius = 4.0
		life = 0.95
		col = Color(0.62, 0.92, 1.4)
		spd *= 1.12
	elif style == "orb":
		radius = 12.0
		life = 1.55
		col = Color(0.7, 0.42, 1.2)
		spd *= 0.82
	if heavy:
		radius *= 1.3
		spd *= 0.84
	Projectile.spawn(get_parent(), global_position + aim * 16.0, aim, dmg, true, spd, radius, col, style, life, pierce)
	add_shake(3.5 if not heavy else 6.0)


func _melee(w: Dictionary, aim: Vector2, dmg: float, heavy: bool, crit: bool) -> void:
	var reach := float(w.get("range", 80.0)) * (1.08 if heavy else 1.0)
	var arc := float(w.get("arc", 0.3))
	if heavy:
		arc = maxf(-0.2, arc - 0.16)
	var style := str(w.get("style", ""))
	var swing_id := "swing_heavy" if heavy else "swing"
	Sfx.world(swing_id, global_position, 0.0, randf_range(0.94, 1.06))
	if style == "blaze":
		Sfx.world("fire", global_position, -3.0, randf_range(0.9, 1.08))
	var tint := Color(0.9, 0.94, 1.0)
	if crit:
		Vfx.burst(get_tree().current_scene, global_position + aim * 16.0, Color(1.2, 0.92, 0.4))
	if style == "blaze":
		tint = Color(1.45, 0.46, 0.14)
		Vfx.slash(get_tree().current_scene, global_position, aim, reach, heavy, tint)
		Vfx.slash(get_tree().current_scene, global_position, aim, reach * 0.62, heavy, Color(1.6, 0.9, 0.45))
	elif style == "void":
		tint = Color(0.72, 0.32, 1.45)
		Vfx.slash(get_tree().current_scene, global_position, aim, reach, heavy, tint)
		var side_aim := aim.rotated(0.4)
		Vfx.slash(get_tree().current_scene, global_position, side_aim, reach * 0.74, heavy, Color(0.42, 0.16, 0.95))
		Sfx.world("magic", global_position, -6.0, randf_range(0.78, 0.94))
	elif style == "hook":
		tint = Color(0.95, 0.74, 0.3)
		Vfx.slash(get_tree().current_scene, global_position, aim, reach * 0.95, heavy, tint)
		Vfx.pulse(get_tree().current_scene, global_position + aim * 18.0, Color(0.95, 0.62, 0.2), 0.22)
	else:
		Vfx.slash(get_tree().current_scene, global_position, aim, reach * 0.85, heavy, tint)
	add_shake(2.4 if not heavy else 5.0)
	var knock := float(w.get("knock", 90.0)) * (1.25 if heavy else 1.0)
	if style == "hook":
		knock *= 1.65
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not node.alive:
			continue
		var to: Vector2 = node.global_position - global_position
		var dist := to.length()
		if dist > reach + 10.0 or dist < 0.01:
			continue
		if to.normalized().dot(aim) < arc:
			continue
		if _wall_blocks(node.global_position):
			continue
		node.take_damage(dmg, to.normalized(), knock, crit)


func _wall_blocks(point: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, point)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_ray(query).is_empty()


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
	if index == current_weapon_slot:
		return
	current_weapon_slot = index
	_sync_held()
	inventory_changed.emit()
	Sfx.ui("ui", -6.0)


func select_weapon(index: int) -> void:
	_switch_slot(clampi(index, 0, 2))


func _cycle_weapon(step: int) -> void:
	var i: int = current_weapon_slot
	for _n in 3:
		i = posmod(i + step, 3)
		if weapons[i] != null:
			_switch_slot(i)
			return
	_switch_slot(posmod(current_weapon_slot + step, 3))


func _use_item() -> void:
	var count := int(consumables.get(selected_item, 0))
	if count <= 0 or dead:
		return
	consumables[selected_item] = count - 1
	if selected_item == "stimpack":
		heal(34.0)
		Vfx.number(get_tree().current_scene, global_position + Vector2(0, -36), 34.0, Color(0.5, 1.0, 0.55))
	else:
		spirit = minf(max_spirit, spirit + 40.0)
		spirit_changed.emit(spirit, max_spirit)
		Vfx.number(get_tree().current_scene, global_position + Vector2(0, -36), 40.0, Color(0.45, 0.7, 1.0))
	inventory_changed.emit()
	Sfx.world("drink", global_position, 0.0, randf_range(0.94, 1.06))


func switch_talisman() -> void:
	active_talisman = 1 - active_talisman
	_recompute()
	inventory_changed.emit()
	Sfx.ui("ui", -4.0)


func drop_weapon() -> void:
	var w = weapons[current_weapon_slot]
	if w == null:
		return
	weapons[current_weapon_slot] = null
	WorldPickup.spawn(get_parent(), global_position + Vector2(22, 10), "weapon", w)
	_sync_held()
	inventory_changed.emit()
	Sfx.ui("ui", -2.0)


func swap_weapons(a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or a > 2 or b > 2:
		return
	var tmp = weapons[a]
	weapons[a] = weapons[b]
	weapons[b] = tmp
	_sync_held()
	inventory_changed.emit()


func swap_talismans(a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or a > 1 or b > 1:
		return
	var tmp = talismans[a]
	talismans[a] = talismans[b]
	talismans[b] = tmp
	_recompute()
	inventory_changed.emit()


func equip_weapon(item: Dictionary):
	var copy := item.duplicate(true)
	for i in 3:
		if weapons[i] == null:
			weapons[i] = copy
			if _weapon().is_empty():
				current_weapon_slot = i
			_sync_held()
			inventory_changed.emit()
			return null
	var old = weapons[current_weapon_slot]
	weapons[current_weapon_slot] = copy
	_sync_held()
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


func equip_armor(item: Dictionary):
	var copy := item.duplicate(true)
	var slot := 0
	if str(copy.get("slot", "helm")) == "chest":
		slot = 1
	var old = armor[slot]
	armor[slot] = copy
	_recompute()
	inventory_changed.emit()
	return old


func receive_reward(reward: Dictionary) -> void:
	var kind := str(reward.get("kind", ""))
	var item: Dictionary = reward.get("item", {})
	if kind == "weapon":
		var old = equip_weapon(item)
		if old != null:
			WorldPickup.spawn(get_parent(), global_position + Vector2(26, 12), "weapon", old)
	elif kind == "talisman":
		var old = equip_talisman(item)
		if old != null:
			WorldPickup.spawn(get_parent(), global_position + Vector2(-26, 12), "talisman", old)
	elif kind == "consumable":
		var id := str(item.get("id", "stimpack"))
		var amt := int(item.get("amount", 1))
		consumables[id] = int(consumables.get(id, 0)) + amt
		inventory_changed.emit()
	elif kind == "armor":
		var old = equip_armor(item)
		if old != null:
			WorldPickup.spawn(get_parent(), global_position + Vector2(0, 18), "armor", old)
	Vfx.burst(get_parent(), global_position, ItemDB.rarity_color(str(reward.get("rarity", "common"))))
	Sfx.world("pickup", global_position, 0.0, randf_range(0.96, 1.05))


func _recompute() -> void:
	var old_max := max_health
	damage_mult = 1.0
	speed_mult = 1.0
	reduction = 0.0
	crit_chance = 0.05
	spirit_on_kill = 8.0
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
	melee_resist = 0.0
	magic_resist = 0.0
	for piece in armor:
		if piece == null:
			continue
		melee_resist += float(piece.get("melee", 0.0))
		magic_resist += float(piece.get("magic", 0.0))
		max_health += float(piece.get("hp", 0.0))
	melee_resist = clampf(melee_resist, 0.0, 0.65)
	magic_resist = clampf(magic_resist, 0.0, 0.65)
	if max_health > old_max:
		health += max_health - old_max
	health = minf(health, max_health)
	health_changed.emit(health, max_health)
	_sync_armor()


func add_spirit_from_kill(amount: float) -> void:
	if dead:
		return
	var bonus := maxf(0.0, spirit_on_kill - 8.0)
	spirit = minf(max_spirit, spirit + amount + bonus)
	spirit_changed.emit(spirit, max_spirit)


func heal(amount: float) -> void:
	if dead:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func take_damage(amount: float, kind: String = "melee") -> void:
	if dead or invuln > 0.0:
		return
	var resist := 0.0
	if kind == "melee":
		resist = melee_resist
	elif kind == "magic":
		resist = magic_resist
	var dealt := maxf(1.0, amount * (1.0 - reduction) * (1.0 - resist))
	health = maxf(0.0, health - dealt)
	hit_flash = 0.12
	add_shake(7.0)
	health_changed.emit(health, max_health)
	hurt.emit()
	Vfx.number(get_tree().current_scene, global_position + Vector2(0, -36), dealt, Color(1.0, 0.35, 0.3))
	Sfx.world("hurt", global_position, 0.0, randf_range(0.94, 1.06))
	if health <= 0.0:
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2.ZERO
	Sfx.world("die", global_position, 0.0, 1.0)
	Sfx.duck(-10.0)
	Sfx.set_tension(false)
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
		text = "E  " + str(target.prompt_text())
	if text != last_prompt:
		last_prompt = text
		interact_prompt.emit(text)


func _nearest():
	var best = null
	var best_d := 64.0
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


func _sync_held() -> void:
	if held == null:
		return
	var w := _weapon()
	if w.is_empty():
		held.visible = false
		if weapon_glow:
			weapon_glow.visible = false
		return
	held.visible = true
	var key := str(w.get("icon", "sword"))
	var tint := ItemDB.rarity_color(str(w.get("rarity", "common")))
	if str(w.get("style", "")) == "blaze":
		tint = tint.lerp(Color(1.0, 0.42, 0.12), 0.5)
	elif str(w.get("style", "")) == "void":
		tint = tint.lerp(Color(0.55, 0.28, 1.0), 0.55)
	elif str(w.get("style", "")) == "hook":
		tint = tint.lerp(Color(0.9, 0.66, 0.28), 0.4)
	elif ItemDB.is_magic(w):
		tint = tint.lerp(Color(0.62, 0.5, 1.0), 0.35)
	Art.apply_weapon(held, key, 32.0, tint)
	held_len = 15.0
	_sync_glow(w)


func _sync_glow(w: Dictionary) -> void:
	if weapon_glow == null:
		weapon_glow = PointLight2D.new()
		weapon_glow.z_index = 1
		held.add_child(weapon_glow)
	var glow := ItemDB.is_magic(w) or str(w.get("style", "")) == "void" or str(w.get("style", "")) == "hook"
	weapon_glow.visible = glow
	if not glow:
		return
	var col := Color(0.62, 0.48, 1.25)
	if str(w.get("style", "")) == "blaze":
		col = Color(1.25, 0.42, 0.12)
	elif str(w.get("style", "")) == "void":
		col = Color(0.55, 0.22, 1.35)
	elif str(w.get("style", "")) == "hook":
		col = Color(1.0, 0.62, 0.22)
	elif str(w.get("style", "")) == "nova":
		col = Color(1.05, 0.78, 0.32)
	Art.configure_light(weapon_glow, col, 0.48, 0.38)


func _sync_armor() -> void:
	if figure == null:
		return
	if helm_mark == null:
		helm_mark = Polygon2D.new()
		helm_mark.z_index = 3
		helm_mark.polygon = PackedVector2Array([
			Vector2(-7, -11), Vector2(-3, -18), Vector2(3, -18), Vector2(7, -11), Vector2(5, -8), Vector2(-5, -8)
		])
		figure.add_child(helm_mark)
	if plate_mark == null:
		plate_mark = Polygon2D.new()
		plate_mark.z_index = 1
		plate_mark.polygon = PackedVector2Array([
			Vector2(-8, -1), Vector2(8, -1), Vector2(7, 8), Vector2(-7, 8)
		])
		figure.add_child(plate_mark)
	var helm = armor[0]
	helm_mark.visible = helm != null
	if helm != null:
		helm_mark.color = ItemDB.rarity_color(str(helm.get("rarity", "common")))
	var plate = armor[1]
	plate_mark.visible = plate != null
	if plate != null:
		plate_mark.color = ItemDB.rarity_color(str(plate.get("rarity", "common"))).darkened(0.2)


func _animate() -> void:
	if figure == null:
		return
	var aim := _aim_dir()
	shown_aim = shown_aim.lerp(aim, 0.42)
	if shown_aim.length() > 0.01:
		shown_aim = shown_aim.normalized()
	else:
		shown_aim = aim
	if aim_light:
		aim_light.rotation = shown_aim.angle()
		aim_light.position = Vector2.ZERO
	var moving := velocity.length() > 20.0 and dodge_left <= 0.0
	var rate := 90.0 if sprinting else (140.0 if moving else 420.0)
	var bob := sin(float(Time.get_ticks_msec()) / rate) * (1.2 if moving else 0.4)
	figure.position = Vector2(lunge.x * 0.25, bob + lunge.y * 0.12)
	if held and held.visible:
		var side := Vector2(-shown_aim.y, shown_aim.x)
		var grip := side * 9.0 + shown_aim * 3.0
		held.position = grip + shown_aim * held_len
		held.rotation = shown_aim.angle() + PI * 0.5
		held.flip_h = false
		held.flip_v = false
	if hit_flash > 0.0:
		figure.modulate = Color(2.2, 2.2, 2.2, 1)
	elif invuln > 0.0:
		var a := 0.45 if int(Time.get_ticks_msec() / 50.0) % 2 == 0 else 0.9
		figure.modulate = Color(0.85, 0.9, 1.0, a)
	else:
		figure.modulate = Color.WHITE


func _steps(delta: float) -> void:
	if velocity.length() < 30.0:
		step_t = 0.08
		return
	step_t -= delta
	if step_t > 0.0:
		return
	step_t = 0.28 if sprinting else 0.46
	Sfx.step(global_position, false, -1.0 if sprinting else -4.0, randf_range(0.94, 1.08))


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func _shake(delta: float) -> void:
	if camera == null:
		return
	if shake > 0.0:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.45
		shake = move_toward(shake, 0.0, delta * 28.0)
	else:
		camera.offset = Vector2.ZERO


func snap_camera() -> void:
	if camera:
		camera.offset = Vector2.ZERO
		camera.reset_smoothing()
