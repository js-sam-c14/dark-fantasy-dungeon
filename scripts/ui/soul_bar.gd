extends Control
class_name SoulBar

var fill := Color(0.62, 0.1, 0.12)
var hi := Color(0.95, 0.42, 0.38)
var shown: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_ratio(v: float) -> void:
	shown = clampf(v, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.035, 0.94))
	var inner_h := maxf(size.y - 2.0, 1.0)
	var w := maxf((size.x - 2.0) * shown, 0.0)
	var steps := 4
	for i in steps:
		var t := float(i) / float(steps - 1)
		var c: Color = hi.lerp(fill, t)
		var y := 1.0 + inner_h * float(i) / float(steps)
		var h := inner_h / float(steps) + 0.5
		draw_rect(Rect2(1.0, y, w, h), c)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.62, 0.5, 0.28, 0.95), false, 1.0)
