extends Node2D
class_name FloorLever

var dungeon = null
var thrown := false
var arm: Polygon2D
var net_replica := false


func setup(host) -> void:
	dungeon = host


func _ready() -> void:
	add_to_group("interactable")
	z_index = 2
	var base := Polygon2D.new()
	base.polygon = PackedVector2Array([
		Vector2(-14, 4), Vector2(14, 4), Vector2(10, 12), Vector2(-10, 12)
	])
	base.color = Color(0.28, 0.22, 0.16)
	add_child(base)
	var plate := Polygon2D.new()
	plate.polygon = PackedVector2Array([
		Vector2(-8, -2), Vector2(8, -2), Vector2(8, 6), Vector2(-8, 6)
	])
	plate.color = Color(0.45, 0.34, 0.22)
	add_child(plate)
	arm = Polygon2D.new()
	arm.polygon = PackedVector2Array([
		Vector2(-2.2, -18), Vector2(2.2, -18), Vector2(2.2, 2), Vector2(-2.2, 2)
	])
	arm.color = Color(0.72, 0.58, 0.32)
	arm.position = Vector2(6, 0)
	arm.rotation = -0.7
	add_child(arm)
	var knob := Polygon2D.new()
	knob.polygon = PackedVector2Array([
		Vector2(-3.5, -22), Vector2(3.5, -22), Vector2(3.5, -16), Vector2(-3.5, -16)
	])
	knob.color = Color(0.85, 0.28, 0.18)
	knob.position = arm.position
	knob.rotation = arm.rotation
	knob.name = "Knob"
	add_child(knob)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(0.9, 0.62, 0.28), 0.35, 0.55)
	light.set_meta("base_energy", 0.35)
	light.set_meta("phase", 0.4)
	light.add_to_group("torches")
	add_child(light)


func can_interact() -> bool:
	return not thrown


func prompt_text() -> String:
	if thrown:
		return "Lever thrown"
	return "Throw the lever"


func interact(_player) -> void:
	if net_replica:
		_ask_host()
		return
	if thrown:
		return
	_snap_thrown()
	Sfx.world("unlock", global_position, -2.0, 0.8)
	if dungeon and dungeon.has_method("throw_lever"):
		dungeon.throw_lever()


func show_thrown() -> void:
	if thrown:
		return
	_snap_thrown()


func _snap_thrown() -> void:
	thrown = true
	if arm:
		arm.position = Vector2(-6, 0)
		arm.rotation = 0.7
		arm.color = Color(0.45, 0.7, 0.4)
	var knob := get_node_or_null("Knob")
	if knob is Polygon2D:
		knob.position = Vector2(-6, 0)
		knob.rotation = 0.7
		knob.color = Color(0.45, 0.85, 0.4)


func _ask_host() -> void:
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("request_prop"):
		coop.request_prop(int(get_meta("net_uid", 0)))
