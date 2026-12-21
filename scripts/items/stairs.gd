extends Node2D
class_name Stairway

var dungeon = null
var unlocked := false
var silenced := false
var sprite: Sprite2D

func setup(generator) -> void:
	dungeon = generator


func _ready() -> void:
	add_to_group("interactable")
	sprite = Sprite2D.new()
	add_child(sprite)
	Art.apply(sprite, "res://assets/sprites/stairs.png", 70.0, Color(0.6, 0.6, 0.7), true)
	modulate = Color(0.45, 0.45, 0.5)


func unlock() -> void:
	unlocked = true
	modulate = Color(1.2, 1.05, 0.75)
	var light := PointLight2D.new()
	if ResourceLoader.exists("res://assets/sprites/light.png"):
		light.texture = load("res://assets/sprites/light.png")
	light.texture_scale = 1.4
	light.color = Color(1.0, 0.9, 0.6)
	light.energy = 0.9
	light.set_meta("base_energy", 0.9)
	light.set_meta("phase", 0.0)
	light.add_to_group("torches")
	add_child(light)


func can_interact() -> bool:
	return not silenced


func prompt_text() -> String:
	if silenced:
		return ""
	return "Descend" if unlocked else "Sealed — kill the warden"


func interact(_player) -> void:
	if not unlocked or silenced or dungeon == null:
		return
	dungeon.descend()


func silence() -> void:
	silenced = true
