extends Node2D
class_name Gravestone

var peer_id := 0
var who := "Friend"
var cost := 10


func setup(id: int, name: String, price: int) -> void:
	peer_id = id
	who = name if name != "" else "Friend"
	cost = maxi(1, price)
	var label := get_node_or_null("Name") as Label
	if label:
		label.text = who


func _ready() -> void:
	add_to_group("interactable")
	z_index = 6
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([
		Vector2(-16, 8), Vector2(16, 8), Vector2(12, 14), Vector2(-12, 14)
	])
	shadow.color = Color(0, 0, 0, 0.45)
	add_child(shadow)
	var slab := Polygon2D.new()
	slab.polygon = PackedVector2Array([
		Vector2(-13, -18), Vector2(13, -18), Vector2(13, 10), Vector2(-13, 10)
	])
	slab.color = Color(0.32, 0.3, 0.34)
	add_child(slab)
	var cap := Polygon2D.new()
	cap.polygon = PackedVector2Array([
		Vector2(-15, -22), Vector2(15, -22), Vector2(13, -16), Vector2(-13, -16)
	])
	cap.color = Color(0.42, 0.4, 0.44)
	add_child(cap)
	var mark := Polygon2D.new()
	mark.polygon = PackedVector2Array([
		Vector2(-2, -14), Vector2(2, -14), Vector2(2, 2), Vector2(-2, 2)
	])
	mark.color = Color(0.72, 0.66, 0.58)
	add_child(mark)
	var arm := Polygon2D.new()
	arm.polygon = PackedVector2Array([
		Vector2(-7, -9), Vector2(7, -9), Vector2(7, -6), Vector2(-7, -6)
	])
	arm.color = Color(0.72, 0.66, 0.58)
	add_child(arm)
	var label := Label.new()
	label.name = "Name"
	label.text = who
	label.position = Vector2(-48, -42)
	label.size = Vector2(96, 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.9, 0.86, 0.78))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func can_interact() -> bool:
	return peer_id > 0


func prompt_text() -> String:
	return "Raise %s — %d diamonds" % [who, cost]


func interact(player) -> void:
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("raise_tomb"):
		coop.raise_tomb(peer_id, player)
