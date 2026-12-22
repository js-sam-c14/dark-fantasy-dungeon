extends CharacterBody2D
class_name Player

signal health_changed(current: float, maximum: float)
signal spirit_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal inventory_changed
signal died
signal hurt
signal interact_prompt(text: String)
signal diamonds_changed(amount: int)

const BASE_HP := 100.0
const BASE_SPIRIT := 100.0
const BASE_STAMINA := 100.0
const BASE_SPEED := 210.0
const UPGRADE_CAP := 5
const HP_PRICE := 36
const SPIRIT_PRICE := 30
const HP_CLIMB := 22
const SPIRIT_CLIMB := 18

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
var haste := 1.0
var life_on_kill := 0.0
var gem_on_kill := 0
var life_regen := 0.0
var regen_bank := 0.0
var crit_power := 0.85
var reach_mult := 1.0
var spirit_on_hit := 0.0
var diamonds := 0
var bonus_hp := 0.0
var bonus_spirit := 0.0

var weapons: Array = [null, null, null]
var current_weapon_slot := 0
var consumables := {"stimpack": 2, "spirit_vial": 1}
var selected_item := "stimpack"
var talismans: Array = [null, null]
var active_talisman := 0
var armor: Array = [null, null]
var melee_resist := 0.0
var magic_resist := 0.0
var gear: Node2D
var gear_sig := ""

var dead := false
var attack_cd := 0.0
var dry_notice := 0.0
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
var traveling := false
var oath := ""
var card_id := ""
var card_low_bonus := 0.0
var card_gem_mult := 1.0
var net_role := "solo"
var net_id := 1
var net_aim := Vector2.DOWN
var net_tag: Label
var _was_training := false
var weapon_shown := 1.0
var weapon_shown_target := 1.0
var held_scale := Vector2.ONE
var weapon_glow_on := false


func _ready() -> void:
	InputSetup.install()
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | 4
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
	held.z_index = 0
	figure.add_child(held)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.72, 1.72)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)
	if net_role == "ghost":
		camera.enabled = false
	else:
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
	if net_role == "ghost":
		remove_from_group("player")
		add_to_group("net_body")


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
	if net_role == "ghost":
		attack_cd = maxf(attack_cd - delta, 0.0)
		invuln = maxf(invuln - delta, 0.0)
		dodge_left = maxf(dodge_left - delta, 0.0)
		velocity = Vector2.ZERO
		if not dead:
			_animate()
		return
	if dead:
		return
	if _controls_locked():
		sprinting = false
		velocity = Vector2.ZERO
		_animate()
		_shake(delta)
		return
	attack_cd = maxf(attack_cd - delta, 0.0)
	dry_notice = maxf(dry_notice - delta, 0.0)
	dodge_cd = maxf(dodge_cd - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0)
	hit_flash = maxf(hit_flash - delta, 0.0)
	lunge = lunge.move_toward(Vector2.ZERO, delta * 120.0)
	if dodge_left > 0.0:
		dodge_left -= delta
		move_and_slide()
		_animate()
		_shake(delta)
		_tick_draw(delta)
		_watch_training()
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var sprint: bool = Input.is_action_pressed("sprint") and oath != "lead" and input.length() > 0.1 and stamina > 4.0
	sprinting = sprint
	velocity = input * BASE_SPEED * speed_mult * (1.55 if sprint else 1.0)
	if sprint:
		stamina = maxf(0.0, stamina - 16.0 * delta)
		stamina_delay = 0.4
	else:
		stamina_delay = maxf(0.0, stamina_delay - delta)
		if stamina_delay <= 0.0:
			stamina = minf(max_stamina, stamina + 24.0 * delta)
	stamina_changed.emit(stamina, max_stamina)
	if life_regen > 0.0 and health < max_health:
		regen_bank += life_regen * delta
		if regen_bank >= 1.0:
			var tick := floorf(regen_bank)
			regen_bank -= tick
			heal(tick)
	if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0 and input.length() > 0.1 and stamina >= 12.0:
		stamina = maxf(0.0, stamina - 12.0)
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
	_tick_draw(delta)
	_animate()
	_shake(delta)
	_watch_training()


func _unhandled_input(event: InputEvent) -> void:
	if dead or _controls_locked():
		return
	if event.is_action_pressed("weapon_next"):
		_cycle_weapon(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("weapon_prev"):
		_cycle_weapon(-1)
		get_viewport().set_input_as_handled()


func _attack(heavy: bool) -> void:
	if attack_cd > 0.0 or dead or (_in_hall() and not _in_training()):
		return
	if net_role == "guest":
		_guest_swing(heavy)
		return
	var w := _weapon()
	if w.is_empty():
		return
	var cost := float(w.get("spirit", 0.0))
	if heavy:
		cost *= 1.65
	var training: bool = _in_training()
	var magic_cast: bool = str(w.get("attack", "melee")) == "magic"
	if cost > 0.0 and not training and spirit < cost:
		if magic_cast:
			_dry_strike(w, heavy)
		return
	if cost > 0.0 and not training:
		if spirit < cost:
			return
		spirit = maxf(0.0, spirit - cost)
		spirit_changed.emit(spirit, max_spirit)
	var spd := maxf(0.35, float(w.get("speed", 1.0)))
	var attack_cd_scale := (0.66 if heavy else 0.38) / spd
	attack_cd = attack_cd_scale / maxf(0.7, haste)
	var dmg := float(w.get("damage", 10.0)) * damage_mult * randf_range(0.92, 1.08)
	var magic: bool = str(w.get("attack", "melee")) == "magic"
	if magic:
		dmg *= 1.12
	if heavy:
		dmg *= float(w.get("heavy", 1.6))
	var crit := randf() < crit_chance
	if crit:
		dmg *= 1.0 + crit_power
	if card_low_bonus > 0.0 and max_health > 0.0 and health / max_health <= 0.4:
		dmg *= 1.0 + card_low_bonus
	var aim := _aim_dir()
	lunge = aim * (8.0 if heavy else 5.0)
	if magic:
		_cast_magic(w, aim, dmg, heavy)
	else:
		_melee(w, aim, dmg, heavy, crit)


func _dry_strike(w: Dictionary, heavy: bool) -> void:
	var raw := float(w.get("damage", 10.0)) * damage_mult * 0.22
	var dmg := clampf(raw, 4.0, 11.0) * randf_range(0.92, 1.06)
	if heavy:
		dmg *= 1.15
	attack_cd = 0.52
	var aim := _aim_dir()
	lunge = aim * 3.0
	var bash := {
		"range": 66.0 if heavy else 54.0,
		"arc": 0.32,
		"knock": 42.0,
		"style": "bash",
	}
	_melee(bash, aim, dmg, false, false)
	if dry_notice > 0.0:
		return
	dry_notice = 2.6
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("toast"):
		hud.toast("No spirit. A weak strike.")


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
	if style == "bone" or style == "cinder" or style == "frost" or style == "hex" or style == "star":
		_cast_wand(style, aim, dmg, heavy, base_spd, pierce)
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


func _cast_wand(style: String, aim: Vector2, dmg: float, heavy: bool, base_spd: float, pierce: int) -> void:
	if style == "bone":
		var count: int = 2 if heavy else 1
		var spread: float = 0.16
		for i in count:
			var t: float = 0.5 if count <= 1 else float(i) / float(count - 1)
			var ang: float = aim.angle() + lerpf(-spread, spread, t)
			var dir := Vector2.from_angle(ang)
			Projectile.spawn(get_parent(), global_position + dir * 14.0, dir, dmg, true, base_spd, 4.5, Color(0.93, 0.86, 0.68), "bone", 0.9, pierce)
	elif style == "cinder":
		var count: int = 5 if heavy else 3
		var spread: float = 0.58 if heavy else 0.36
		var each := dmg * (0.42 if heavy else 0.38)
		for i in count:
			var t: float = 0.5 if count <= 1 else float(i) / float(count - 1)
			var ang: float = aim.angle() + lerpf(-spread, spread, t)
			var dir := Vector2.from_angle(ang)
			Projectile.spawn(get_parent(), global_position + dir * 14.0, dir, each, true, base_spd, 5.2, Color(1.25, 0.42, 0.1), "cinder", 0.32, pierce)
	elif style == "frost":
		Projectile.spawn(get_parent(), global_position + aim * 16.0, aim, dmg, true, base_spd * 1.15, 3.6, Color(0.62, 0.92, 1.35), "frost", 0.9, pierce)
		if heavy:
			var side := aim.rotated(0.12)
			Projectile.spawn(get_parent(), global_position + side * 14.0, side, dmg * 0.55, true, base_spd, 3.2, Color(0.75, 0.95, 1.2), "frost", 0.7, pierce)
	elif style == "hex":
		Projectile.spawn(get_parent(), global_position + aim * 16.0, aim, dmg, true, base_spd, 6.5, Color(0.7, 0.32, 1.15), "hex", 1.4, pierce)
		if heavy:
			var off := aim.rotated(-0.28)
			Projectile.spawn(get_parent(), global_position + off * 14.0, off, dmg * 0.6, true, base_spd * 0.9, 5.5, Color(0.55, 0.22, 0.95), "hex", 1.2, pierce)
	else:
		Projectile.spawn(get_parent(), global_position + aim * 18.0, aim, dmg * 0.7, true, base_spd * 0.85, 6.0, Color(1.05, 0.86, 0.42), "star", 1.05, pierce)
		var extra: int = 4 if heavy else 2
		var side := Vector2(-aim.y, aim.x)
		for i in extra:
			var sign: float = -1.0 if i % 2 == 0 else 1.0
			var slot: float = float(int(i / 2) + 1)
			var origin := global_position + side * (22.0 * slot * sign) + aim * 6.0
			var dir := (aim + side * sign * 0.22).normalized()
			Projectile.spawn(get_parent(), origin, dir, dmg * 0.38, true, base_spd * 0.72, 4.0, Color(1.0, 0.78, 0.32), "star", 0.95, 1)
	add_shake(3.2 if not heavy else 5.5)


func _melee(w: Dictionary, aim: Vector2, dmg: float, heavy: bool, crit: bool) -> void:
	var reach := float(w.get("range", 80.0)) * reach_mult * (1.08 if heavy else 1.0)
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
	var connected := false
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
		connected = true
	if connected and spirit_on_hit > 0.0 and not dead:
		spirit = minf(max_spirit, spirit + spirit_on_hit)
		spirit_changed.emit(spirit, max_spirit)


func _wall_blocks(point: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, point)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_ray(query).is_empty()


func _guest_swing(heavy: bool) -> void:
	var w := _weapon()
	if w.is_empty():
		return
	var aim := _aim_dir()
	attack_cd = 0.36
	lunge = aim * (8.0 if heavy else 5.0)
	var reach := float(w.get("range", 80.0))
	Sfx.world("swing_heavy" if heavy else "swing", global_position, 0.0, 1.0)
	Vfx.slash(get_tree().current_scene, global_position, aim, reach * 0.85, heavy, Color(0.9, 0.94, 1.0))
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("request_swing"):
		coop.request_swing(heavy)


func force_attack(heavy: bool) -> void:
	_attack(heavy)


func show_net_tag(who: String, col: Color) -> void:
	if figure:
		figure.modulate = col
	if net_tag == null:
		net_tag = Label.new()
		net_tag.position = Vector2(-46, -38)
		net_tag.size = Vector2(92, 16)
		net_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		net_tag.add_theme_font_size_override("font_size", 11)
		net_tag.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		net_tag.add_theme_constant_override("outline_size", 3)
		net_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		net_tag.z_index = 10
		add_child(net_tag)
	net_tag.text = who
	net_tag.add_theme_color_override("font_color", col)


static func living_bodies(tree: SceneTree) -> Array:
	var out: Array = []
	if tree == null:
		return out
	for group_name in ["player", "net_body"]:
		for node in tree.get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node):
				continue
			if bool(node.get("dead")):
				continue
			out.append(node)
	return out


func _controls_locked() -> bool:
	if net_role == "ghost":
		return false
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return false
	return str(hud.get("mode")) != "play"


func _aim_dir() -> Vector2:
	if net_role == "ghost" and net_aim.length() > 0.05:
		return net_aim.normalized()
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
	if net_role == "guest":
		var coop := get_tree().get_first_node_in_group("coop")
		if coop and coop.has_method("request_drink"):
			coop.request_drink()
		return
	if dead or _in_hall():
		return
	var count := int(consumables.get(selected_item, 0))
	if count <= 0:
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


func owned_talisman_ids() -> Array[String]:
	var ids: Array[String] = []
	for item in talismans:
		if item == null:
			continue
		var id := str(item.get("id", ""))
		if id != "" and not ids.has(id):
			ids.append(id)
	return ids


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
	var old_spirit_max := max_spirit
	damage_mult = 1.0
	speed_mult = 1.0
	reduction = 0.0
	crit_chance = 0.05
	spirit_on_kill = 8.0
	haste = 1.0
	life_on_kill = 0.0
	gem_on_kill = 0
	life_regen = 0.0
	crit_power = 0.85
	reach_mult = 1.0
	spirit_on_hit = 0.0
	max_health = BASE_HP + bonus_hp
	var spirit_from_charm := 0.0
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
			"haste":
				haste += v
			"lifesteal":
				life_on_kill += v
			"spirit":
				spirit_from_charm += v
			"gems":
				gem_on_kill += int(v)
			"regen":
				life_regen += v
			"crit_power":
				crit_power += v
			"reach":
				reach_mult += v
			"spirit_hit":
				spirit_on_hit += v
			_:
				pass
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
	max_spirit = BASE_SPIRIT + bonus_spirit + spirit_from_charm
	if oath == "well":
		max_spirit = maxf(20.0, max_spirit - 35.0)
	_apply_card()
	if max_health > old_max:
		health += max_health - old_max
	health = minf(health, max_health)
	if max_spirit > old_spirit_max:
		spirit += max_spirit - old_spirit_max
	spirit = minf(spirit, max_spirit)
	health_changed.emit(health, max_health)
	spirit_changed.emit(spirit, max_spirit)
	_sync_armor()


func _apply_card() -> void:
	card_low_bonus = 0.0
	card_gem_mult = 1.0
	var mods := BoonCards.player_mods(card_id)
	if mods.is_empty():
		return
	damage_mult += float(mods.get("dmg", 0.0))
	speed_mult = maxf(0.7, speed_mult + float(mods.get("speed", 0.0)))
	haste = maxf(0.45, haste + float(mods.get("haste", 0.0)))
	reach_mult += float(mods.get("reach", 0.0))
	crit_chance += float(mods.get("crit", 0.0))
	reduction = clampf(reduction + float(mods.get("reduction", 0.0)), -0.4, 0.72)
	max_health = maxf(48.0, max_health + float(mods.get("hp", 0.0)))
	max_spirit = maxf(20.0, max_spirit + float(mods.get("spirit", 0.0)))
	spirit_on_kill += float(mods.get("spirit_kill", 0.0))
	spirit_on_hit += float(mods.get("spirit_hit", 0.0))
	life_on_kill += float(mods.get("life", 0.0))
	life_regen += float(mods.get("regen", 0.0))
	gem_on_kill += int(mods.get("gems", 0))
	melee_resist = clampf(melee_resist + float(mods.get("melee", 0.0)), 0.0, 0.75)
	magic_resist = clampf(magic_resist + float(mods.get("magic", 0.0)), 0.0, 0.75)
	card_low_bonus = float(mods.get("low", 0.0))
	if float(mods.get("gem_mult", 0.0)) > 0.0:
		card_gem_mult = float(mods.get("gem_mult", 1.0))


func add_diamonds(n: int) -> void:
	if dead:
		return
	var gain: int = maxi(0, n)
	if gain <= 0:
		return
	var scaled: int = int(round(float(gain) * oath_rate()))
	if scaled < gain:
		scaled = gain
	scaled = maxi(0, int(round(float(scaled) * card_gem_mult)))
	diamonds += scaled
	diamonds_changed.emit(diamonds)


func set_oath(id: String) -> void:
	oath = id
	_recompute()


func oath_rate() -> float:
	if oath == "lead":
		return 1.5
	if oath == "well":
		return 1.4
	if oath == "vein":
		return 1.6
	return 1.0


func weapon_level(w) -> int:
	if w == null:
		return 1
	return clampi(int(w.get("level", 1)), 1, UPGRADE_CAP)


func upgrade_cost(level: int) -> int:
	match level:
		1:
			return 16
		2:
			return 34
		3:
			return 62
		4:
			return 110
		_:
			return 180


func try_upgrade(slot: int) -> bool:
	if slot < 0 or slot > 2:
		return false
	var raw = weapons[slot]
	if raw == null:
		return false
	var w: Dictionary = raw
	var lv: int = weapon_level(w)
	if lv >= UPGRADE_CAP:
		return false
	var cost: int = upgrade_cost(lv)
	if diamonds < cost:
		return false
	diamonds -= cost
	w["level"] = lv + 1
	w["damage"] = float(w.get("damage", 8.0)) * 1.25
	weapons[slot] = w
	diamonds_changed.emit(diamonds)
	inventory_changed.emit()
	_sync_held()
	return true


func try_upgrade_armor(slot: int) -> bool:
	if slot < 0 or slot > 1:
		return false
	var raw = armor[slot]
	if raw == null:
		return false
	var piece: Dictionary = raw
	var lv: int = armor_level(piece)
	if lv >= UPGRADE_CAP:
		return false
	var cost: int = upgrade_cost(lv)
	if diamonds < cost:
		return false
	diamonds -= cost
	piece["level"] = lv + 1
	var melee: float = float(piece.get("melee", 0.0))
	if melee > 0.0:
		piece["melee"] = minf(0.62, melee * 1.1)
	var magic: float = float(piece.get("magic", 0.0))
	if magic > 0.0:
		piece["magic"] = minf(0.62, magic * 1.1)
	var extra: float = float(piece.get("hp", 0.0))
	if extra > 0.0:
		piece["hp"] = extra * 1.18
	armor[slot] = piece
	diamonds_changed.emit(diamonds)
	inventory_changed.emit()
	_recompute()
	return true


func armor_level(piece) -> int:
	if piece == null:
		return 1
	return clampi(int(piece.get("level", 1)), 1, UPGRADE_CAP)


func forfeit_diamonds() -> void:
	diamonds = 0
	diamonds_changed.emit(diamonds)


func list_sales() -> Array:
	var out: Array = []
	var last := _weapon_count() <= 1
	for i in weapons.size():
		if weapons[i] == null:
			continue
		var w: Dictionary = weapons[i]
		out.append(_sale_row("weapon", i, w, weapon_level(w), last))
	for i in armor.size():
		if armor[i] == null:
			continue
		var piece: Dictionary = armor[i]
		out.append(_sale_row("armor", i, piece, armor_level(piece), false))
	for i in talismans.size():
		if talismans[i] == null:
			continue
		var charm: Dictionary = talismans[i]
		out.append(_sale_row("talisman", i, charm, 1, false))
	return out


func sell_gear(kind: String, index: int) -> bool:
	var item: Dictionary = {}
	var level := 1
	if kind == "weapon":
		if index < 0 or index >= weapons.size() or weapons[index] == null:
			return false
		if _weapon_count() <= 1:
			return false
		item = weapons[index]
		level = weapon_level(item)
	elif kind == "armor":
		if index < 0 or index >= armor.size() or armor[index] == null:
			return false
		item = armor[index]
		level = armor_level(item)
	elif kind == "talisman":
		if index < 0 or index >= talismans.size() or talismans[index] == null:
			return false
		item = talismans[index]
	else:
		return false
	var price: int = ItemDB.sell_price(item, level)
	if kind == "weapon":
		weapons[index] = null
		if weapons[current_weapon_slot] == null:
			for i in weapons.size():
				if weapons[i] != null:
					current_weapon_slot = i
					break
		_sync_held()
	elif kind == "armor":
		armor[index] = null
		_recompute()
	else:
		talismans[index] = null
		if active_talisman == index:
			active_talisman = 1 - index
		_recompute()
	diamonds += price
	diamonds_changed.emit(diamonds)
	inventory_changed.emit()
	return true


func _weapon_count() -> int:
	var n := 0
	for entry in weapons:
		if entry != null:
			n += 1
	return n


func _sale_row(kind: String, index: int, item: Dictionary, level: int, last_weapon: bool) -> Dictionary:
	return {
		"kind": kind,
		"index": index,
		"name": str(item.get("name", "Gear")),
		"rarity": str(item.get("rarity", "common")),
		"level": level,
		"price": ItemDB.sell_price(item, level),
		"last_weapon": last_weapon,
	}


func health_price() -> int:
	var bought := int(round(bonus_hp / 25.0))
	return HP_PRICE + maxi(0, bought) * HP_CLIMB


func spirit_price() -> int:
	var bought := int(round(bonus_spirit / 20.0))
	return SPIRIT_PRICE + maxi(0, bought) * SPIRIT_CLIMB


func buy_max_health() -> bool:
	var cost := health_price()
	if diamonds < cost:
		return false
	diamonds -= cost
	bonus_hp += 25.0
	diamonds_changed.emit(diamonds)
	_recompute()
	return true


func buy_max_spirit() -> bool:
	var cost := spirit_price()
	if diamonds < cost:
		return false
	diamonds -= cost
	bonus_spirit += 20.0
	diamonds_changed.emit(diamonds)
	_recompute()
	return true


func add_spirit_from_kill(amount: float) -> void:
	if dead:
		return
	var bonus := maxf(0.0, spirit_on_kill - 8.0)
	spirit = minf(max_spirit, spirit + amount + bonus)
	spirit_changed.emit(spirit, max_spirit)
	if life_on_kill > 0.0:
		heal(life_on_kill)
	if gem_on_kill > 0:
		add_diamonds(gem_on_kill)


func heal(amount: float) -> void:
	if dead:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func take_damage(amount: float, kind: String = "melee") -> void:
	if net_role == "guest":
		return
	if dead or invuln > 0.0:
		return
	var resist := 0.0
	if kind == "melee":
		resist = melee_resist
	elif kind == "magic":
		resist = magic_resist
	var dealt := maxf(1.0, amount * (1.0 - reduction) * (1.0 - resist))
	if oath == "vein":
		dealt *= 1.25
	health = maxf(0.0, health - dealt)
	hit_flash = 0.12
	add_shake(7.0)
	health_changed.emit(health, max_health)
	hurt.emit()
	Vfx.number(get_tree().current_scene, global_position + Vector2(0, -36), dealt, Color(1.0, 0.35, 0.3))
	Sfx.world("hurt", global_position, 0.0, randf_range(0.94, 1.06))
	if health <= 0.0:
		_die()


func set_corpse(down: bool) -> void:
	if figure:
		figure.visible = not down
	if net_tag:
		net_tag.visible = not down
	if body_light:
		body_light.enabled = not down
	if aim_light:
		aim_light.enabled = not down
	for child in get_children():
		if child is Polygon2D:
			child.visible = not down
	collision_layer = 0 if down else 2
	collision_mask = 0 if down else (1 | 4)
	if down:
		if is_in_group("net_body"):
			remove_from_group("net_body")
	elif net_role == "ghost" and not is_in_group("net_body"):
		add_to_group("net_body")


func _die() -> void:
	if dead:
		return
	dead = true
	velocity = Vector2.ZERO
	if net_role == "ghost":
		set_corpse(true)
		set_physics_process(false)
		var coop := get_tree().get_first_node_in_group("coop")
		if coop and coop.has_method("note_down"):
			coop.note_down(net_id)
		return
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
	if _in_hall() and not _in_training():
		if weapon_shown_target <= 0.0 and weapon_shown > 0.02:
			return
		held.visible = false
		weapon_shown = 0.0
		weapon_shown_target = 0.0
		weapon_glow_on = false
		if weapon_glow:
			weapon_glow.visible = false
		return
	var w := _weapon()
	if w.is_empty():
		held.visible = false
		weapon_glow_on = false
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
	elif str(w.get("style", "")) == "bone":
		tint = Color(0.93, 0.86, 0.7)
	elif str(w.get("style", "")) == "cinder":
		tint = Color(1.15, 0.48, 0.16)
	elif str(w.get("style", "")) == "frost":
		tint = Color(0.72, 0.92, 1.15)
	elif str(w.get("style", "")) == "hex":
		tint = Color(0.72, 0.38, 1.05)
	elif str(w.get("style", "")) == "star":
		tint = Color(1.05, 0.84, 0.38)
	elif ItemDB.is_magic(w):
		tint = tint.lerp(Color(0.62, 0.5, 1.0), 0.35)
	Art.apply_weapon(held, key, 32.0, tint)
	held_scale = held.scale
	held_len = 15.0
	_sync_glow(w)
	if weapon_shown_target <= weapon_shown + 0.01 and not _in_training():
		weapon_shown = 1.0
		weapon_shown_target = 1.0


func _tick_draw(delta: float) -> void:
	if absf(weapon_shown - weapon_shown_target) > 0.001:
		weapon_shown = move_toward(weapon_shown, weapon_shown_target, delta / 0.2)
	else:
		weapon_shown = weapon_shown_target
	if weapon_shown <= 0.02 and weapon_shown_target <= 0.0 and held:
		held.visible = false
		if weapon_glow:
			weapon_glow.visible = false


func _sync_glow(w: Dictionary) -> void:
	if weapon_glow == null:
		weapon_glow = PointLight2D.new()
		weapon_glow.z_index = 1
		held.add_child(weapon_glow)
	var glow := ItemDB.is_magic(w) or str(w.get("style", "")) == "void" or str(w.get("style", "")) == "hook"
	weapon_glow_on = glow
	weapon_glow.visible = glow and weapon_shown > 0.55
	if not glow:
		return
	var col := Color(0.62, 0.48, 1.25)
	if str(w.get("style", "")) == "blaze":
		col = Color(1.25, 0.42, 0.12)
	elif str(w.get("style", "")) == "void":
		col = Color(0.55, 0.22, 1.35)
	elif str(w.get("style", "")) == "hook":
		col = Color(1.0, 0.62, 0.22)
	elif str(w.get("style", "")) == "nova" or str(w.get("style", "")) == "star":
		col = Color(1.05, 0.78, 0.32)
	elif str(w.get("style", "")) == "cinder":
		col = Color(1.25, 0.42, 0.12)
	elif str(w.get("style", "")) == "frost":
		col = Color(0.55, 0.85, 1.2)
	elif str(w.get("style", "")) == "hex":
		col = Color(0.62, 0.28, 1.15)
	elif str(w.get("style", "")) == "bone":
		col = Color(0.9, 0.78, 0.5)
	Art.configure_light(weapon_glow, col, 0.48, 0.38)


func _sync_armor() -> void:
	if figure == null:
		return
	var helm_id := ""
	var plate_id := ""
	if armor[0] != null:
		helm_id = str(armor[0].get("id", ""))
	if armor[1] != null:
		plate_id = str(armor[1].get("id", ""))
	var sig := helm_id + "|" + plate_id
	if gear != null and sig == gear_sig:
		return
	gear_sig = sig
	if gear != null:
		gear.queue_free()
		gear = null
	if helm_id == "" and plate_id == "":
		return
	gear = Node2D.new()
	gear.z_index = 0
	figure.add_child(gear)
	if plate_id != "":
		_paint_plate(plate_id)
	if helm_id != "":
		_paint_helm(helm_id)


func _bit(pts: PackedVector2Array, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = color
	gear.add_child(poly)


func _paint_helm(id: String) -> void:
	if id == "iron_cap":
		_bit(PackedVector2Array([Vector2(-7, -6), Vector2(-5, -14), Vector2(5, -14), Vector2(7, -6), Vector2(5, -3), Vector2(-5, -3)]), Color(0.62, 0.64, 0.68))
		_bit(PackedVector2Array([Vector2(-8, -6), Vector2(8, -6), Vector2(7, -4), Vector2(-7, -4)]), Color(0.42, 0.44, 0.48))
		_bit(PackedVector2Array([Vector2(-2, -12), Vector2(2, -12), Vector2(2, -10), Vector2(-2, -10)]), Color(0.85, 0.78, 0.45))
	elif id == "warden_helm":
		_bit(PackedVector2Array([Vector2(-8, -5), Vector2(-4, -15), Vector2(4, -15), Vector2(8, -5)]), Color(0.45, 0.48, 0.52))
		_bit(PackedVector2Array([Vector2(-1.2, -13), Vector2(1.2, -13), Vector2(1.2, -1), Vector2(-1.2, -1)]), Color(0.78, 0.66, 0.32))
		_bit(PackedVector2Array([Vector2(-8, -6), Vector2(-5, -6), Vector2(-6, 1), Vector2(-9, 0)]), Color(0.32, 0.34, 0.38))
		_bit(PackedVector2Array([Vector2(8, -6), Vector2(5, -6), Vector2(6, 1), Vector2(9, 0)]), Color(0.32, 0.34, 0.38))
	elif id == "hex_visor":
		_bit(PackedVector2Array([Vector2(-8, -2), Vector2(-6, -15), Vector2(6, -15), Vector2(8, -2), Vector2(5, 2), Vector2(-5, 2)]), Color(0.22, 0.14, 0.28))
		_bit(PackedVector2Array([Vector2(-5, -8), Vector2(5, -8), Vector2(4, -6), Vector2(-4, -6)]), Color(0.72, 0.32, 1.0))
		_bit(PackedVector2Array([Vector2(0, -14), Vector2(2, -11), Vector2(0, -9), Vector2(-2, -11)]), Color(0.85, 0.55, 1.0))
	elif id == "crown_ash":
		_bit(PackedVector2Array([Vector2(-7, -6), Vector2(7, -6), Vector2(6, -4), Vector2(-6, -4)]), Color(0.28, 0.16, 0.12))
		_bit(PackedVector2Array([Vector2(-6, -6), Vector2(-4, -16), Vector2(-1, -7)]), Color(0.82, 0.62, 0.28))
		_bit(PackedVector2Array([Vector2(-1, -7), Vector2(0, -18), Vector2(1, -7)]), Color(0.95, 0.78, 0.36))
		_bit(PackedVector2Array([Vector2(1, -7), Vector2(4, -16), Vector2(6, -6)]), Color(0.82, 0.62, 0.28))
		_bit(PackedVector2Array([Vector2(-1.4, -8), Vector2(1.4, -8), Vector2(0, -5)]), Color(1.0, 0.42, 0.14))
	elif id == "grave_sallet":
		_bit(PackedVector2Array([Vector2(-7, -4), Vector2(0, -16), Vector2(7, -4), Vector2(6, 1), Vector2(-6, 1)]), Color(0.72, 0.7, 0.64))
		_bit(PackedVector2Array([Vector2(-5, -2), Vector2(5, -2), Vector2(6, 4), Vector2(-6, 4)]), Color(0.48, 0.46, 0.42))
		_bit(PackedVector2Array([Vector2(-3, -8), Vector2(3, -8), Vector2(2, -5), Vector2(-2, -5)]), Color(0.12, 0.1, 0.1))
	else:
		_bit(PackedVector2Array([Vector2(-9, -3), Vector2(-5, -15), Vector2(0, -17), Vector2(5, -15), Vector2(9, -3), Vector2(6, 3), Vector2(-6, 3)]), Color(0.32, 0.24, 0.2))
		_bit(PackedVector2Array([Vector2(-3, 1), Vector2(-1, 6), Vector2(-4, 7)]), Color(0.24, 0.16, 0.14))
		_bit(PackedVector2Array([Vector2(3, 1), Vector2(1, 6), Vector2(4, 7)]), Color(0.24, 0.16, 0.14))
		_bit(PackedVector2Array([Vector2(-3, -8), Vector2(3, -8), Vector2(2, -5), Vector2(-2, -5)]), Color(0.16, 0.12, 0.1))


func _paint_plate(id: String) -> void:
	if id == "bone_mail":
		_bit(PackedVector2Array([Vector2(-7, -2), Vector2(7, -2), Vector2(6, 8), Vector2(-6, 8)]), Color(0.86, 0.8, 0.66))
		_bit(PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(6, 1.2), Vector2(-6, 1.2)]), Color(0.62, 0.56, 0.44))
		_bit(PackedVector2Array([Vector2(-6, 3), Vector2(6, 3), Vector2(6, 4.2), Vector2(-6, 4.2)]), Color(0.62, 0.56, 0.44))
		_bit(PackedVector2Array([Vector2(-6, 6), Vector2(6, 6), Vector2(6, 7.2), Vector2(-6, 7.2)]), Color(0.62, 0.56, 0.44))
		_bit(PackedVector2Array([Vector2(-9, -3), Vector2(-5, -3), Vector2(-6, 1), Vector2(-10, 0)]), Color(0.9, 0.84, 0.7))
		_bit(PackedVector2Array([Vector2(9, -3), Vector2(5, -3), Vector2(6, 1), Vector2(10, 0)]), Color(0.9, 0.84, 0.7))
	elif id == "spellward":
		_bit(PackedVector2Array([Vector2(-8, -2), Vector2(8, -2), Vector2(7, 8), Vector2(-7, 8)]), Color(0.28, 0.36, 0.5))
		_bit(PackedVector2Array([Vector2(-3, 1), Vector2(0, -1), Vector2(3, 1), Vector2(2, 4), Vector2(0, 6), Vector2(-2, 4)]), Color(0.45, 0.72, 1.05))
		_bit(PackedVector2Array([Vector2(-1, 2), Vector2(1, 2), Vector2(1, 4), Vector2(-1, 4)]), Color(0.85, 0.95, 1.0))
	elif id == "crypt_cuirass":
		_bit(PackedVector2Array([Vector2(-9, -3), Vector2(9, -3), Vector2(7, 9), Vector2(-7, 9)]), Color(0.28, 0.26, 0.3))
		_bit(PackedVector2Array([Vector2(-1.2, -2), Vector2(1.2, -2), Vector2(1.2, 8), Vector2(-1.2, 8)]), Color(0.82, 0.66, 0.28))
		_bit(PackedVector2Array([Vector2(-4, 0), Vector2(-2, 0), Vector2(-2, 2), Vector2(-4, 2)]), Color(0.7, 0.58, 0.28))
		_bit(PackedVector2Array([Vector2(4, 0), Vector2(2, 0), Vector2(2, 2), Vector2(4, 2)]), Color(0.7, 0.58, 0.28))
	elif id == "void_harness":
		_bit(PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(7, 8), Vector2(4, 8)]), Color(0.18, 0.1, 0.22))
		_bit(PackedVector2Array([Vector2(2, -2), Vector2(-2, -2), Vector2(-7, 8), Vector2(-4, 8)]), Color(0.18, 0.1, 0.22))
		_bit(PackedVector2Array([Vector2(-2, 2), Vector2(2, 2), Vector2(2, 5), Vector2(-2, 5)]), Color(0.55, 0.22, 0.9))
	elif id == "titan_shell":
		_bit(PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(7, 9), Vector2(-7, 9)]), Color(0.4, 0.42, 0.46))
		_bit(PackedVector2Array([Vector2(-12, -4), Vector2(-6, -4), Vector2(-5, 2), Vector2(-11, 2)]), Color(0.55, 0.56, 0.6))
		_bit(PackedVector2Array([Vector2(12, -4), Vector2(6, -4), Vector2(5, 2), Vector2(11, 2)]), Color(0.55, 0.56, 0.6))
		_bit(PackedVector2Array([Vector2(-1, 1), Vector2(1, 1), Vector2(1, 7), Vector2(-1, 7)]), Color(0.25, 0.26, 0.28))
	else:
		_bit(PackedVector2Array([Vector2(-8, -1), Vector2(-2, -3), Vector2(3, -1), Vector2(8, 1), Vector2(6, 8), Vector2(-7, 7)]), Color(0.36, 0.26, 0.2))
		_bit(PackedVector2Array([Vector2(-2, -1), Vector2(2, -1), Vector2(2, 7), Vector2(-2, 7)]), Color(0.28, 0.18, 0.12))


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
		var drawn_pos := grip + shown_aim * held_len
		var tucked := Vector2(-3.0, 5.0)
		held.position = tucked.lerp(drawn_pos, weapon_shown)
		var drawn_rot := shown_aim.angle() + PI * 0.5
		held.rotation = lerpf(drawn_rot + 1.25, drawn_rot, weapon_shown)
		held.flip_h = false
		held.flip_v = false
		var shown_scale: float = lerpf(0.18, 1.0, weapon_shown)
		held.scale = held_scale * shown_scale
		var ink := held.modulate
		ink.a = clampf(weapon_shown, 0.0, 1.0)
		held.modulate = ink
		if weapon_glow:
			weapon_glow.visible = weapon_glow_on and weapon_shown > 0.55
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


func begin_travel() -> void:
	traveling = true
	velocity = Vector2.ZERO
	set_physics_process(false)


func end_travel() -> void:
	traveling = false
	velocity = Vector2.ZERO
	if not dead:
		set_physics_process(true)
	_sync_held()


func _in_hall() -> bool:
	var node := get_tree().get_first_node_in_group("dungeon")
	if node == null:
		return false
	return bool(node.get("in_lobby"))


func _in_training() -> bool:
	var node := get_tree().get_first_node_in_group("dungeon")
	if node == null:
		return false
	if node.has_method("body_in_training"):
		return bool(node.body_in_training(self))
	if node.has_method("player_in_training"):
		return bool(node.player_in_training())
	return false


func _watch_training() -> void:
	var now: bool = _in_training()
	if now == _was_training:
		return
	_was_training = now
	if held == null:
		return
	if now:
		weapon_shown = 0.0
		weapon_shown_target = 1.0
		_sync_held()
		Sfx.world("swing", global_position, -4.0, 1.48)
		Sfx.world("unlock", global_position, -1.0, 1.2)
	else:
		weapon_shown_target = 0.0
		held.visible = true
		Sfx.world("swing", global_position, -6.0, 0.56)
		Sfx.world("tick", global_position, 1.0, 0.72)


func snap_camera() -> void:
	if camera:
		camera.offset = Vector2.ZERO
		camera.reset_smoothing()


func fill_vitals() -> void:
	_recompute()
	health = max_health
	spirit = max_spirit
	health_changed.emit(health, max_health)
	spirit_changed.emit(spirit, max_spirit)


func restock_world(force: bool = false) -> void:
	if force or int(consumables.get("stimpack", 0)) < 2:
		consumables["stimpack"] = 2
	if force or int(consumables.get("spirit_vial", 0)) < 1:
		consumables["spirit_vial"] = 1
	if selected_item != "stimpack" and selected_item != "spirit_vial":
		selected_item = "stimpack"
	stamina = max_stamina
	fill_vitals()
	stamina_changed.emit(stamina, max_stamina)
	inventory_changed.emit()


func revive_for_world() -> void:
	dead = false
	invuln = 2.0
	velocity = Vector2.ZERO
	restock_world()
	set_physics_process(true)


func wipe_campaign() -> void:
	weapons = [ItemDB.weapon_by_id("rusty_sword"), null, null]
	armor = [null, null]
	talismans = [null, null]
	current_weapon_slot = 0
	active_talisman = 0
	diamonds = 0
	bonus_hp = 0.0
	bonus_spirit = 0.0
	oath = ""
	dead = false
	consumables["stimpack"] = 0
	consumables["spirit_vial"] = 0
	diamonds_changed.emit(diamonds)
	restock_world(true)
	_sync_held()
	_sync_armor()


func export_kit() -> Dictionary:
	return {
		"diamonds": diamonds,
		"bonus_hp": bonus_hp,
		"bonus_spirit": bonus_spirit,
		"oath": oath,
		"slot": current_weapon_slot,
		"talisman": active_talisman,
		"item": selected_item,
		"weapons": _packed(weapons),
		"armor": _packed(armor),
		"talismans": _packed(talismans),
	}


func import_kit(data: Dictionary) -> void:
	if data.is_empty():
		return
	diamonds = int(data.get("diamonds", 0))
	bonus_hp = float(data.get("bonus_hp", 0.0))
	bonus_spirit = float(data.get("bonus_spirit", 0.0))
	oath = str(data.get("oath", ""))
	if oath == "still":
		oath = "lead"
	current_weapon_slot = clampi(int(data.get("slot", 0)), 0, 2)
	active_talisman = clampi(int(data.get("talisman", 0)), 0, 1)
	selected_item = str(data.get("item", "stimpack"))
	if selected_item != "stimpack" and selected_item != "spirit_vial":
		selected_item = "stimpack"
	if data.has("stimpack"):
		consumables["stimpack"] = maxi(0, int(data.get("stimpack", 0)))
	if data.has("spirit_vial"):
		consumables["spirit_vial"] = maxi(0, int(data.get("spirit_vial", 0)))
	_unpack_into(weapons, data.get("weapons", []))
	_unpack_into(armor, data.get("armor", []))
	_unpack_into(talismans, data.get("talismans", []))
	if weapons[0] == null and weapons[1] == null and weapons[2] == null:
		weapons[0] = ItemDB.weapon_by_id("rusty_sword")
	dead = false
	_recompute()
	health = max_health
	spirit = max_spirit
	_sync_held()
	_sync_armor()
	diamonds_changed.emit(diamonds)
	health_changed.emit(health, max_health)
	spirit_changed.emit(spirit, max_spirit)
	inventory_changed.emit()


func _packed(source: Array) -> Array:
	var out: Array = []
	for entry in source:
		if entry == null:
			out.append(null)
		else:
			out.append((entry as Dictionary).duplicate(true))
	return out


func _unpack_into(dest: Array, raw: Variant) -> void:
	var src: Array = []
	if raw is Array:
		src = raw
	for i in dest.size():
		dest[i] = null
		if i < src.size() and src[i] is Dictionary:
			dest[i] = (src[i] as Dictionary).duplicate(true)

