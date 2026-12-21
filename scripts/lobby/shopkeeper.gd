extends Node2D
class_name Shopkeeper

var hud: GameHUD


func setup(h: GameHUD) -> void:
	hud = h


func _ready() -> void:
	add_to_group("interactable")
	z_index = 6
	_stall()
	var figure := Node2D.new()
	figure.position = Vector2(0, -36)
	figure.z_index = 1
	add_child(figure)
	var body := Sprite2D.new()
	body.texture = Art.shape_texture("player", Color.WHITE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.centered = true
	body.scale = Vector2(0.64, 0.64)
	body.modulate = Color(0.93, 0.78, 0.58)
	figure.add_child(body)
	var apron := Polygon2D.new()
	apron.polygon = PackedVector2Array([
		Vector2(-8, 1), Vector2(8, 1), Vector2(9, 12), Vector2(0, 15), Vector2(-9, 12)
	])
	apron.color = Color(0.55, 0.16, 0.14)
	apron.z_index = 2
	figure.add_child(apron)
	var hat := Polygon2D.new()
	hat.polygon = PackedVector2Array([
		Vector2(-9, -11), Vector2(9, -11), Vector2(6, -18), Vector2(-6, -18)
	])
	hat.color = Color(0.28, 0.16, 0.1)
	hat.z_index = 2
	figure.add_child(hat)
	var brim := Polygon2D.new()
	brim.polygon = PackedVector2Array([
		Vector2(-12, -10), Vector2(12, -10), Vector2(12, -8), Vector2(-12, -8)
	])
	brim.color = Color(0.36, 0.22, 0.12)
	brim.z_index = 2
	figure.add_child(brim)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(188, 28)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -8)
	blocker.add_child(col)
	add_child(blocker)


func _stall() -> void:
	var awning := Polygon2D.new()
	awning.polygon = PackedVector2Array([
		Vector2(-108, -58), Vector2(108, -58), Vector2(96, -34), Vector2(-96, -34)
	])
	awning.color = Color(0.62, 0.18, 0.16)
	awning.z_index = 3
	add_child(awning)
	var stripe := Polygon2D.new()
	stripe.polygon = PackedVector2Array([
		Vector2(-108, -52), Vector2(108, -52), Vector2(104, -46), Vector2(-104, -46)
	])
	stripe.color = Color(0.93, 0.82, 0.42)
	stripe.z_index = 4
	add_child(stripe)
	var counter := Polygon2D.new()
	counter.polygon = PackedVector2Array([
		Vector2(-96, -20), Vector2(96, -20), Vector2(96, 6), Vector2(-96, 6)
	])
	counter.color = Color(0.45, 0.28, 0.16)
	counter.z_index = 4
	add_child(counter)
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(-96, -24), Vector2(96, -24), Vector2(96, -16), Vector2(-96, -16)
	])
	top.color = Color(0.62, 0.4, 0.22)
	top.z_index = 5
	add_child(top)
	var cloth := Polygon2D.new()
	cloth.polygon = PackedVector2Array([
		Vector2(-70, -16), Vector2(-28, -16), Vector2(-24, 6), Vector2(-74, 6)
	])
	cloth.color = Color(0.2, 0.32, 0.48)
	cloth.z_index = 5
	add_child(cloth)
	_good(Vector2(-48, -30), Color(0.75, 0.78, 0.84))
	_good(Vector2(-20, -32), Color(0.86, 0.45, 0.28))
	_good(Vector2(8, -30), Color(0.55, 0.82, 0.95))
	_good(Vector2(36, -31), Color(0.92, 0.78, 0.28))
	var sign := Label.new()
	sign.text = "STALL"
	sign.position = Vector2(-22, -78)
	sign.add_theme_font_size_override("font_size", 11)
	sign.add_theme_color_override("font_color", Color(0.98, 0.92, 0.75))
	sign.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.04))
	sign.add_theme_constant_override("outline_size", 3)
	sign.z_index = 6
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sign)
	var lamp := PointLight2D.new()
	Art.configure_light(lamp, Color(1.0, 0.78, 0.42), 1.15, 1.35)
	lamp.position = Vector2(0, -40)
	lamp.set_meta("base_energy", 1.15)
	lamp.set_meta("phase", 0.4)
	lamp.add_to_group("torches")
	add_child(lamp)


func _good(at: Vector2, color: Color) -> void:
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([
		Vector2(0, -7), Vector2(5, 0), Vector2(0, 7), Vector2(-5, 0)
	])
	gem.color = color
	gem.position = at
	gem.z_index = 6
	add_child(gem)


func can_interact() -> bool:
	return true


func prompt_text() -> String:
	return "Shop"


func interact(_player) -> void:
	if hud:
		hud.open_shop()
