extends Node2D
class_name FloorPuzzle

var dungeon = null
var kind := "brazier"
var index := 0
var lit := false
var armed := true
var flame: Polygon2D
var plate: Polygon2D


func setup(host, puzzle_kind: String, mark: int) -> void:
	dungeon = host
	kind = puzzle_kind
	index = mark


func _ready() -> void:
	z_index = 2
	if kind == "brazier":
		add_to_group("interactable")
		_build_brazier()
	else:
		_build_rune()


func _build_brazier() -> void:
	var bowl := Polygon2D.new()
	bowl.polygon = PackedVector2Array([
		Vector2(-10, 0), Vector2(10, 0), Vector2(7, 8), Vector2(-7, 8)
	])
	bowl.color = Color(0.28, 0.22, 0.16)
	add_child(bowl)
	flame = Polygon2D.new()
	flame.polygon = PackedVector2Array([
		Vector2(0, -16), Vector2(5, -2), Vector2(0, 2), Vector2(-5, -2)
	])
	flame.color = Color(0.25, 0.18, 0.12, 0.4)
	flame.position = Vector2(0, -2)
	add_child(flame)


func _build_rune() -> void:
	plate = Polygon2D.new()
	plate.polygon = PackedVector2Array([
		Vector2(-12, -12), Vector2(12, -12), Vector2(12, 12), Vector2(-12, 12)
	])
	plate.color = Color(0.22, 0.24, 0.3)
	add_child(plate)
	for i in index + 1:
		var pip := Polygon2D.new()
		pip.polygon = PackedVector2Array([
			Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)
		])
		pip.color = Color(0.75, 0.82, 0.9)
		pip.position = Vector2(-6.0 + float(i) * 6.0, 0)
		pip.z_index = 1
		add_child(pip)


func can_interact() -> bool:
	return kind == "brazier" and not lit


func prompt_text() -> String:
	if kind != "brazier":
		return ""
	return "Lit" if lit else "Light the brazier"


func interact(_player) -> void:
	if kind != "brazier" or lit:
		return
	_light()
	if dungeon and dungeon.has_method("puzzle_ping"):
		dungeon.puzzle_ping()


func _light() -> void:
	lit = true
	if flame:
		flame.color = Color(1.05, 0.62, 0.22, 0.95)
	Sfx.world("unlock", global_position, -4.0, 1.15)
	var light := PointLight2D.new()
	Art.configure_light(light, Color(1.0, 0.62, 0.28), 0.7, 0.8)
	light.set_meta("base_energy", 0.7)
	light.set_meta("phase", randf() * TAU)
	light.add_to_group("torches")
	add_child(light)


func sink() -> void:
	lit = true
	if plate:
		var tw := create_tween()
		tw.tween_property(plate, "scale", Vector2(0.82, 0.82), 0.18)
		plate.color = Color(0.45, 0.7, 0.55)
	Sfx.world("tick", global_position, -2.0, 0.8)


func reset_rune() -> void:
	lit = false
	if plate:
		plate.scale = Vector2.ONE
		plate.color = Color(0.55, 0.2, 0.16)
		var tw := create_tween()
		tw.tween_property(plate, "color", Color(0.22, 0.24, 0.3), 0.35)


func _process(_delta: float) -> void:
	if kind == "brazier" and lit and flame:
		var beat := 1.0 + sin(float(Time.get_ticks_msec()) / 90.0) * 0.16
		flame.scale = Vector2(beat, beat)
		return
	if kind != "rune" or lit or dungeon == null:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or bool(player.get("dead")):
		return
	var near := global_position.distance_to(player.global_position) <= 22.0
	if not near:
		armed = true
		return
	if not armed:
		return
	armed = false
	if dungeon.has_method("press_rune"):
		dungeon.press_rune(self)
