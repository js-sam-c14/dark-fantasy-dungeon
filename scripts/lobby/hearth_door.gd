extends Node2D
class_name HearthDoor

var dungeon = null


func setup(generator) -> void:
	dungeon = generator


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	var mat := Polygon2D.new()
	mat.polygon = PackedVector2Array([
		Vector2(-22, -36), Vector2(22, -36), Vector2(18, -16), Vector2(-18, -16)
	])
	mat.color = Color(0.46, 0.16, 0.14)
	mat.z_index = 0
	add_child(mat)
	var opening := Polygon2D.new()
	opening.polygon = PackedVector2Array([
		Vector2(-18, -2), Vector2(18, -2), Vector2(18, 24), Vector2(-18, 24)
	])
	opening.color = Color(0.03, 0.028, 0.04)
	add_child(opening)
	var door := Polygon2D.new()
	door.polygon = PackedVector2Array([
		Vector2(0, -3), Vector2(30, -3), Vector2(30, 16), Vector2(0, 16)
	])
	door.position = Vector2(-16, -8)
	door.rotation = -0.55
	door.color = Color(0.5, 0.32, 0.16)
	door.z_index = 1
	add_child(door)
	var knob := Polygon2D.new()
	knob.polygon = PackedVector2Array([
		Vector2(22, 4), Vector2(26, 4), Vector2(26, 8), Vector2(22, 8)
	])
	knob.position = door.position
	knob.rotation = door.rotation
	knob.color = Color(0.92, 0.78, 0.32)
	knob.z_index = 2
	add_child(knob)
	var sign := Label.new()
	sign.text = "ONWARD"
	sign.position = Vector2(-28, -52)
	sign.add_theme_font_size_override("font_size", 10)
	sign.add_theme_color_override("font_color", Color(0.96, 0.9, 0.72))
	sign.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	sign.add_theme_constant_override("outline_size", 3)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.z_index = 4
	add_child(sign)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.78, 0.46), 0.55, 0.7)
	light.position = Vector2(0, -20)
	light.set_meta("base_energy", 0.55)
	light.set_meta("phase", 1.2)
	light.add_to_group("torches")
	add_child(light)
	_pin_feet(Vector2(0, -36))


func _pin_feet(foot: Vector2) -> void:
	var kids: Array[Node] = []
	for c in get_children():
		kids.append(c)
	for c in kids:
		if c is Node2D:
			(c as Node2D).position -= foot
		elif c is Control:
			(c as Control).position -= foot
		_flatten_draw(c)
	position += foot


func _flatten_draw(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).z_index = 0
		(n as CanvasItem).z_as_relative = true
	for c in n.get_children():
		_flatten_draw(c)


func can_interact() -> bool:
	return dungeon != null


func prompt_text() -> String:
	var floor_n: int = 0
	if dungeon != null:
		floor_n = int(dungeon.depth)
	if dungeon != null and dungeon.get("run_open") == false:
		return "Open the world map"
	var coop := get_tree().get_first_node_in_group("coop")
	if coop != null and bool(coop.get("active")):
		return "Step in with the party"
	var name := "crypt"
	if dungeon != null and dungeon.has_method("world_title"):
		name = str(dungeon.world_title()).to_lower()
	if floor_n < 1:
		return "Enter the " + name
	return "Leave the hall"


func interact(_player) -> void:
	if dungeon == null:
		return
	if dungeon.get("run_open") == false:
		var node := get_tree().get_first_node_in_group("hud")
		if node and node.has_method("open_worlds"):
			node.open_worlds(true)
		return
	dungeon.leave_lobby()
