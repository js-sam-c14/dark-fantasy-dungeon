extends Node2D
class_name Stairway

var dungeon = null
var unlocked := false
var silenced := false
var locked_reason := "Sealed"
var steps: Array = []
var net_replica := false


func setup(generator) -> void:
	dungeon = generator


func _ready() -> void:
	add_to_group("interactable")
	for i in 4:
		var step := Polygon2D.new()
		var w := 36.0 - float(i) * 6.0
		step.polygon = PackedVector2Array([
			Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5, 7), Vector2(-w * 0.5, 7)
		])
		step.position = Vector2(0, 12 - float(i) * 8)
		step.color = Color(0.28, 0.27, 0.32)
		add_child(step)
		steps.append(step)
	modulate = Color(0.45, 0.45, 0.5)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	var col := CollisionShape2D.new()
	col.shape = shape
	blocker.add_child(col)
	add_child(blocker)


func unlock() -> void:
	if unlocked:
		return
	unlocked = true
	modulate = Color(1.15, 1.05, 0.82)
	scale = Vector2(0.72, 0.72)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)
	for step in steps:
		if step is Polygon2D:
			step.color = Color(0.55, 0.5, 0.42)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.88, 0.55), 0.85, 1.15)
	light.set_meta("base_energy", 0.85)
	light.set_meta("phase", 0.0)
	light.add_to_group("torches")
	add_child(light)
	Sfx.world("unlock", global_position, 0.0, 1.0)
	Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.86, 0.45), 0.5)


func can_interact() -> bool:
	return not silenced


func prompt_text() -> String:
	if silenced:
		return ""
	if net_replica and unlocked:
		return "The host leads the way"
	return "Descend" if unlocked else locked_reason


func apply_net(open: bool, reason: String) -> void:
	if reason != "":
		locked_reason = reason
	if open and not unlocked:
		unlock()


func interact(_player) -> void:
	if net_replica:
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("toast"):
			hud.toast("The host leads the way.")
		return
	if not unlocked or silenced or dungeon == null:
		return
	dungeon.descend()


func silence() -> void:
	silenced = true
