extends Node2D
class_name FloorPuzzle

var dungeon = null
var kind := "brazier"
var index := 0
var lit := false
var armed := true
var flame: Polygon2D
var plate: Polygon2D
var glow: PointLight2D
var net_replica := false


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
	var disc := Polygon2D.new()
	disc.polygon = _ring(22.0)
	disc.color = Color(0.55, 0.22, 0.06, 0.28)
	disc.z_index = 0
	add_child(disc)
	var foot := Polygon2D.new()
	foot.polygon = PackedVector2Array([
		Vector2(-14, 10), Vector2(14, 10), Vector2(11, 16), Vector2(-11, 16)
	])
	foot.color = Color(0.22, 0.18, 0.14)
	foot.z_index = 2
	add_child(foot)
	var stem := Polygon2D.new()
	stem.polygon = PackedVector2Array([
		Vector2(-4, 10), Vector2(4, 10), Vector2(5, -2), Vector2(-5, -2)
	])
	stem.color = Color(0.32, 0.26, 0.2)
	stem.z_index = 2
	add_child(stem)
	var bowl := Polygon2D.new()
	bowl.polygon = PackedVector2Array([
		Vector2(-16, -2), Vector2(16, -2), Vector2(12, 8), Vector2(-12, 8)
	])
	bowl.color = Color(0.4, 0.3, 0.18)
	bowl.z_index = 3
	add_child(bowl)
	var coal := Polygon2D.new()
	coal.polygon = PackedVector2Array([
		Vector2(-8, 0), Vector2(8, 0), Vector2(5, 4), Vector2(-5, 4)
	])
	coal.color = Color(0.85, 0.28, 0.08, 0.95)
	coal.position = Vector2(0, -2)
	coal.z_index = 4
	add_child(coal)
	flame = Polygon2D.new()
	flame.polygon = PackedVector2Array([
		Vector2(0, -28), Vector2(7, -8), Vector2(3, 0), Vector2(0, -4), Vector2(-3, 0), Vector2(-7, -8)
	])
	flame.color = Color(1.05, 0.46, 0.12, 0.88)
	flame.position = Vector2(0, -4)
	flame.z_index = 5
	flame.add_to_group("flames")
	flame.set_meta("phase", randf() * TAU)
	add_child(flame)
	glow = PointLight2D.new()
	Art.configure_light(glow, Color(1.0, 0.48, 0.16), 0.55, 1.7)
	glow.set_meta("base_energy", 0.55)
	glow.set_meta("phase", randf() * TAU)
	glow.add_to_group("torches")
	add_child(glow)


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
	if net_replica:
		_ask_host()
		return
	if kind != "brazier" or lit:
		return
	_light()
	if dungeon and dungeon.has_method("puzzle_ping"):
		dungeon.puzzle_ping()


func show_lit() -> void:
	if lit:
		return
	_light()


func show_rune(down: bool) -> void:
	if down:
		if not lit:
			sink()
		return
	if lit:
		reset_rune()


func _ask_host() -> void:
	var coop := get_tree().get_first_node_in_group("coop")
	if coop and coop.has_method("request_prop"):
		coop.request_prop(int(get_meta("net_uid", 0)))


func _light() -> void:
	lit = true
	if flame:
		flame.color = Color(1.25, 0.78, 0.28, 1.0)
		flame.scale = Vector2(1.25, 1.35)
	if glow:
		glow.color = Color(1.0, 0.72, 0.32)
		glow.set_meta("base_energy", 1.15)
		glow.energy = 1.15
	Sfx.world("unlock", global_position, -4.0, 1.15)
	Vfx.pulse(get_tree().current_scene, global_position, Color(1.0, 0.62, 0.2), 0.45)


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


func _ring(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 14:
		pts.append(Vector2.from_angle(TAU * float(i) / 14.0) * radius)
	return pts


func _process(_delta: float) -> void:
	if kind == "brazier" and lit and flame:
		var beat := 1.0 + sin(float(Time.get_ticks_msec()) / 90.0) * 0.16
		flame.scale = Vector2(beat, beat)
		return
	if kind != "rune" or lit:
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
	if net_replica:
		_ask_host()
		return
	if dungeon and dungeon.has_method("press_rune"):
		dungeon.press_rune(self)
