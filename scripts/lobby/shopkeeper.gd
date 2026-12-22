extends Node2D
class_name Shopkeeper

var hud: GameHUD
var figure: Node2D


func setup(h: GameHUD) -> void:
	hud = h


func _ready() -> void:
	add_to_group("interactable")
	z_index = 0
	y_sort_enabled = false
	_stall()
	figure = Node2D.new()
	figure.position = Vector2(0, -58)
	figure.z_index = 0
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.64, 0.64)
	body.modulate = Color(0.58, 0.48, 0.4)
	figure.add_child(body)
	var apron := Polygon2D.new()
	apron.polygon = PackedVector2Array([
		Vector2(-7, 2), Vector2(7, 2), Vector2(6, 10), Vector2(-6, 10)
	])
	apron.color = Color(0.55, 0.16, 0.14)
	apron.z_index = 2
	figure.add_child(apron)
	var brim := Polygon2D.new()
	brim.polygon = _circle(10.0)
	brim.color = Color(0.32, 0.2, 0.12)
	brim.position = Vector2(0, -8)
	brim.z_index = 2
	figure.add_child(brim)
	var crown := Polygon2D.new()
	crown.polygon = _circle(5.0)
	crown.color = Color(0.22, 0.13, 0.08)
	crown.position = Vector2(0, -8)
	crown.z_index = 3
	figure.add_child(crown)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(176, 36)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -22)
	blocker.add_child(col)
	add_child(blocker)
	_pin_feet(Vector2(0, 6))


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


func _stall() -> void:
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(-96, -92), Vector2(96, -92), Vector2(96, -48), Vector2(-96, -48)
	])
	cloth.color = Color(0.28, 0.1, 0.1)
	cloth.z_index = 0
	add_child(cloth)
	var stripe := Polygon2D.new()
	stripe.polygon = PackedVector2Array([
		Vector2(-96, -78), Vector2(96, -78), Vector2(96, -70), Vector2(-96, -70)
	])
	stripe.color = Color(0.48, 0.36, 0.16)
	stripe.z_index = 0
	add_child(stripe)
	var counter := Polygon2D.new()
	counter.polygon = PackedVector2Array([
		Vector2(-88, -40), Vector2(88, -40), Vector2(88, -6), Vector2(-88, -6)
	])
	counter.color = Color(0.28, 0.18, 0.1)
	counter.z_index = 1
	add_child(counter)
	var front := Polygon2D.new()
	front.polygon = PackedVector2Array([
		Vector2(-88, -10), Vector2(88, -10), Vector2(84, 4), Vector2(-84, 4)
	])
	front.color = Color(0.28, 0.36, 0.48)
	front.z_index = 2
	add_child(front)
	_good(Vector2(-48, -24), Color(0.78, 0.8, 0.84))
	_good(Vector2(-18, -26), Color(0.86, 0.42, 0.24))
	_good(Vector2(12, -24), Color(0.45, 0.75, 0.9))
	_good(Vector2(42, -25), Color(0.92, 0.78, 0.32))
	var sign := Label.new()
	sign.text = "GUILD"
	sign.position = Vector2(-22, -108)
	sign.add_theme_font_size_override("font_size", 11)
	sign.add_theme_color_override("font_color", Color(0.98, 0.92, 0.75))
	sign.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.04))
	sign.add_theme_constant_override("outline_size", 3)
	sign.z_index = 3
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sign)
	var lamp := PointLight2D.new()
	Art.configure_light(lamp, Color(1.0, 0.62, 0.28), 0.55, 0.95)
	lamp.position = Vector2(0, -24)
	lamp.set_meta("base_energy", 0.55)
	lamp.set_meta("phase", 0.4)
	lamp.add_to_group("torches")
	add_child(lamp)


func _good(at: Vector2, color: Color) -> void:
	var gem := Polygon2D.new()
	gem.polygon = _circle(6.0)
	gem.color = color
	gem.position = at
	gem.z_index = 3
	add_child(gem)


func _circle(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 12:
		var ang: float = TAU * float(i) / 12.0
		pts.append(Vector2.from_angle(ang) * radius)
	return pts


func _process(_delta: float) -> void:
	if figure == null:
		return
	figure.position.y = -58.0 + sin(float(Time.get_ticks_msec()) / 480.0) * 1.8


func can_interact() -> bool:
	return true


func prompt_text() -> String:
	return "Shop"


func interact(_player) -> void:
	if hud:
		hud.open_shop()
