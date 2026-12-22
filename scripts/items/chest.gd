extends Node2D
class_name TreasureChest

var rewards: Array = []
var opened := false
var silenced := false
var opener = null
var lid: Polygon2D
var body: Polygon2D
var inside: Polygon2D
var glow: PointLight2D
var clasp: Polygon2D
var roll_depth := 1
var roll_luck := 0
var roll_world := 0


func setup(depth: int, luck: int, world_index: int = 0, owned: Array = []) -> void:
	roll_depth = depth
	roll_luck = luck
	roll_world = world_index
	rewards.clear()
	var seen: Array[String] = []
	var guard := 0
	while rewards.size() < 3 and guard < 16:
		guard += 1
		var bonus: int = luck + rewards.size()
		var reward: Dictionary = ItemDB.roll_reward(depth, bonus, world_index, owned)
		var title := str(reward.get("title", ""))
		if title != "" and seen.has(title) and guard < 14:
			continue
		if title != "":
			seen.append(title)
		rewards.append(reward)
	while rewards.size() < 3:
		var extra: Dictionary = ItemDB.roll_reward(depth, luck + rewards.size(), world_index, owned)
		rewards.append(extra)


func _ready() -> void:
	add_to_group("interactable")
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-16, 10), Vector2(16, 10), Vector2(12, 16), Vector2(-12, 16)
	])
	shadow.color = Color(0, 0, 0, 0.45)
	shadow.z_index = -1
	add_child(shadow)
	inside = Polygon2D.new()
	inside.polygon = PackedVector2Array([
		Vector2(-12, -2), Vector2(12, -2), Vector2(12, 8), Vector2(-12, 8)
	])
	inside.color = Color(0.08, 0.05, 0.04)
	inside.visible = false
	add_child(inside)
	body = Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-16, -2), Vector2(16, -2), Vector2(16, 12), Vector2(-16, 12)
	])
	body.color = Color(0.42, 0.26, 0.12)
	add_child(body)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([
		Vector2(-16, 2), Vector2(16, 2), Vector2(16, 6), Vector2(-16, 6)
	])
	band.color = Color(0.72, 0.58, 0.28)
	add_child(band)
	lid = Polygon2D.new()
	lid.polygon = PackedVector2Array([
		Vector2(-18, -12), Vector2(18, -12), Vector2(16, -1), Vector2(-16, -1)
	])
	lid.color = Color(0.58, 0.36, 0.16)
	add_child(lid)
	clasp = Polygon2D.new()
	clasp.polygon = PackedVector2Array([
		Vector2(-3, -6), Vector2(3, -6), Vector2(3, 2), Vector2(-3, 2)
	])
	clasp.color = Color(0.9, 0.78, 0.4)
	add_child(clasp)
	glow = PointLight2D.new()
	Art.configure_light(glow, Color(1.0, 0.78, 0.42), 0.5, 0.9)
	glow.set_meta("base_energy", 0.5)
	glow.set_meta("phase", randf() * TAU)
	glow.add_to_group("torches")
	add_child(glow)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	var col := CollisionShape2D.new()
	col.shape = shape
	blocker.add_child(col)
	add_child(blocker)


func can_interact() -> bool:
	return not opened and not silenced


func prompt_text() -> String:
	if opened:
		return "Empty"
	return "Open Chest"


func interact(player) -> void:
	if opened or silenced:
		return
	if rewards.size() < 3:
		return
	opener = player
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.open_chest(self, rewards)


func resolve(index: int) -> void:
	if opened:
		return
	opened = true
	if opener and index >= 0 and index < rewards.size():
		opener.receive_reward(rewards[index])
	inside.visible = true
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lid, "rotation", -1.05, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lid, "position", Vector2(-4, -8), 0.28)
	lid.color = Color(0.32, 0.2, 0.1)
	body.color = Color(0.24, 0.15, 0.09)
	if clasp:
		clasp.visible = false
	if glow:
		glow.energy = 0.08
		glow.set_meta("base_energy", 0.08)
		glow.color = Color(0.4, 0.3, 0.2)
	Vfx.burst(get_tree().current_scene, global_position, Color(1.0, 0.8, 0.35))
	Sfx.world("chest", global_position, 0.0, randf_range(0.94, 1.04))


func silence() -> void:
	silenced = true
