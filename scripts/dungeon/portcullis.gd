extends Node2D
class_name Portcullis

var gate: Node2D
var blocker: StaticBody2D
var raised := false
var lift := Vector2(0, -78)


func setup(dir: String) -> void:
	var along_x := dir == "n" or dir == "s"
	lift = Vector2(0, -78) if along_x else Vector2(-78, 0)
	blocker = StaticBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(92, 18) if along_x else Vector2(18, 92)
	var col := CollisionShape2D.new()
	col.shape = shape
	blocker.add_child(col)
	add_child(blocker)
	gate = Node2D.new()
	add_child(gate)
	var bars := 5
	for i in bars:
		var bar := Polygon2D.new()
		if along_x:
			var x := -36.0 + float(i) * 18.0
			bar.polygon = PackedVector2Array([
				Vector2(x, -28), Vector2(x + 4.0, -28), Vector2(x + 4.0, 28), Vector2(x, 28)
			])
		else:
			var y := -36.0 + float(i) * 18.0
			bar.polygon = PackedVector2Array([
				Vector2(-28, y), Vector2(28, y), Vector2(28, y + 4.0), Vector2(-28, y + 4.0)
			])
		bar.color = Color(0.45, 0.48, 0.52)
		gate.add_child(bar)
	var brace := Polygon2D.new()
	if along_x:
		brace.polygon = PackedVector2Array([
			Vector2(-40, -6), Vector2(40, -6), Vector2(40, -1), Vector2(-40, -1)
		])
	else:
		brace.polygon = PackedVector2Array([
			Vector2(-6, -40), Vector2(-1, -40), Vector2(-1, 40), Vector2(-6, 40)
		])
	brace.color = Color(0.32, 0.34, 0.38)
	gate.add_child(brace)


func raise() -> void:
	if raised or gate == null:
		return
	raised = true
	var tw := create_tween()
	tw.tween_property(gate, "position", lift, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.finished.connect(_clear)
	Sfx.world("unlock", global_position, -3.0, 0.7)


func _clear() -> void:
	if blocker:
		blocker.collision_layer = 0
		blocker.visible = false
