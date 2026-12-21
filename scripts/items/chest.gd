extends Node2D
class_name TreasureChest

var rewards: Array = []
var opened := false
var silenced := false
var opener = null
var sprite: Sprite2D

func setup(depth: int, luck: int) -> void:
	rewards = [ItemDB.roll_reward(depth, luck), ItemDB.roll_reward(depth, luck)]
	if rewards[0].get("title", "") == rewards[1].get("title", ""):
		rewards[1] = ItemDB.roll_reward(depth, luck + 1)


func _ready() -> void:
	add_to_group("interactable")
	sprite = Sprite2D.new()
	add_child(sprite)
	Art.apply(sprite, "res://assets/sprites/chest.png", 62.0, Color(0.6, 0.4, 0.2), true)
	var light := PointLight2D.new()
	if ResourceLoader.exists("res://assets/sprites/light.png"):
		light.texture = load("res://assets/sprites/light.png")
	light.texture_scale = 1.1
	light.color = Color(1.0, 0.82, 0.45)
	light.energy = 0.55
	light.set_meta("base_energy", 0.55)
	light.set_meta("phase", randf() * TAU)
	light.add_to_group("torches")
	add_child(light)


func can_interact() -> bool:
	return not opened and not silenced


func prompt_text() -> String:
	return "Open Chest"


func interact(player) -> void:
	if opened or silenced:
		return
	if rewards.size() < 2:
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
	Art.apply(sprite, "res://assets/sprites/chest_open.png", 62.0, Color(0.8, 0.6, 0.3), true)
	Vfx.burst(get_tree().current_scene, global_position, Color(1.0, 0.85, 0.4))


func silence() -> void:
	silenced = true
