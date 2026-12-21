extends Node2D
class_name HearthDoor

var dungeon = null


func setup(generator) -> void:
	dungeon = generator


func _ready() -> void:
	add_to_group("interactable")
	z_index = 4
	var mat := Polygon2D.new()
	mat.polygon = PackedVector2Array([
		Vector2(-26, 10), Vector2(26, 10), Vector2(22, 22), Vector2(-22, 22)
	])
	mat.color = Color(0.48, 0.16, 0.14)
	mat.z_index = 0
	add_child(mat)
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([
		Vector2(-20, -36), Vector2(20, -36), Vector2(20, 16), Vector2(-20, 16)
	])
	frame.color = Color(0.4, 0.24, 0.13)
	add_child(frame)
	var door := Polygon2D.new()
	door.polygon = PackedVector2Array([
		Vector2(-14, -30), Vector2(14, -30), Vector2(14, 12), Vector2(-14, 12)
	])
	door.color = Color(0.55, 0.34, 0.18)
	door.z_index = 1
	add_child(door)
	var seam := Polygon2D.new()
	seam.polygon = PackedVector2Array([
		Vector2(-1, -28), Vector2(1, -28), Vector2(1, 10), Vector2(-1, 10)
	])
	seam.color = Color(0.32, 0.18, 0.1)
	seam.z_index = 2
	add_child(seam)
	var knob := Polygon2D.new()
	knob.polygon = PackedVector2Array([
		Vector2(6, -2), Vector2(9, -2), Vector2(9, 2), Vector2(6, 2)
	])
	knob.color = Color(0.92, 0.78, 0.32)
	knob.z_index = 3
	add_child(knob)
	var sign := Label.new()
	sign.text = "ONWARD"
	sign.position = Vector2(-26, -52)
	sign.add_theme_font_size_override("font_size", 10)
	sign.add_theme_color_override("font_color", Color(0.96, 0.9, 0.72))
	sign.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	sign.add_theme_constant_override("outline_size", 3)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.z_index = 4
	add_child(sign)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.82, 0.48), 0.9, 1.05)
	light.position = Vector2(0, -8)
	light.set_meta("base_energy", 0.9)
	light.set_meta("phase", 1.2)
	light.add_to_group("torches")
	add_child(light)


func can_interact() -> bool:
	return dungeon != null


func prompt_text() -> String:
	return "Leave the hearth"


func interact(_player) -> void:
	if dungeon:
		dungeon.leave_lobby()
