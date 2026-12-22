extends Control
class_name BoonCard

signal picked(id: String)

const CARD_W := 206.0
const CARD_H := 312.0

var card_id := ""
var card_name := ""
var kind := "Boon"
var mark := "sword"
var line := ""
var gain := ""
var toll := ""
var pickable := true
var armed := false
var rest_pos := Vector2.ZERO
var rest_rot := 0.0
var shine := 0.0
var lifted := false


func _ready() -> void:
	custom_minimum_size = Vector2(CARD_W, CARD_H)
	size = Vector2(CARD_W, CARD_H)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = Vector2(CARD_W * 0.5, CARD_H * 0.72)
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(data: Dictionary, can_pick: bool) -> void:
	card_id = str(data.get("id", ""))
	card_name = str(data.get("name", "Card"))
	kind = str(data.get("kind", "Boon"))
	mark = str(data.get("mark", "sword"))
	line = str(data.get("line", ""))
	gain = str(data.get("gain", ""))
	toll = str(data.get("toll", ""))
	pickable = can_pick
	var ink: Color = _palette()["ink"]
	var gain_col: Color = _palette()["gain"]
	var toll_col: Color = _palette()["toll"]
	var inset := 30.0
	var col_w := CARD_W - inset * 2.0
	_label(kind.to_upper(), inset, 18, col_w, 16, 11, ink, HORIZONTAL_ALIGNMENT_CENTER)
	var title := _label(card_name, inset, 148, col_w, 40, 18, ink, HORIZONTAL_ALIGNMENT_CENTER)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var flavor := _label(line, inset, 192, col_w, 36, 11, Color(ink.r, ink.g, ink.b, 0.78), HORIZONTAL_ALIGNMENT_CENTER)
	var gift := _label(gain, inset, 230, col_w, 28, 13, gain_col, HORIZONTAL_ALIGNMENT_CENTER)
	if toll != "":
		_label(toll, inset, 258, col_w, 26, 11, toll_col, HORIZONTAL_ALIGNMENT_CENTER)
	queue_redraw()


func set_rest(pos: Vector2, rot: float) -> void:
	rest_pos = pos
	rest_rot = rot
	position = pos + Vector2(0, 460)
	rotation = rot + 0.35
	modulate.a = 0.0


func play_deal(step: int) -> void:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(0.08 + float(step) * 0.12)
	tw.tween_callback(_snap_sound.bind(step))
	tw.set_parallel(true)
	tw.tween_property(self, "position", rest_pos, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", rest_rot, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.22)
	tw.chain().tween_callback(_arm)


func take() -> void:
	armed = false
	z_index = 12
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(self, "position", rest_pos + Vector2(0, -78), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", 0.0, 0.28)
	tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func discard() -> void:
	armed = false
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(self, "position", rest_pos + Vector2(0, 380), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation", rest_rot + 0.42, 0.36)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)


func _arm() -> void:
	armed = true


func _snap_sound(step: int) -> void:
	Sfx.ui("ui_open", -9.0, 0.56 + float(step) * 0.08)
	Sfx.ui("tick", -2.0, 1.22 + float(step) * 0.14)


func _process(delta: float) -> void:
	shine = fmod(shine + delta * 0.28, 1.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not armed:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(card_id)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER and armed:
		_lift(true)
	elif what == NOTIFICATION_MOUSE_EXIT:
		_lift(false)


func _lift(up: bool) -> void:
	if lifted == up or not armed:
		return
	lifted = up
	z_index = 8 if up else 1
	if up:
		Sfx.ui("tick", -10.0, 1.55)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	var dest := rest_pos + (Vector2(0, -36) if up else Vector2.ZERO)
	var rot := 0.0 if up else rest_rot
	var scl := Vector2(1.045, 1.045) if up else Vector2.ONE
	tw.tween_property(self, "position", dest, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", rot, 0.16)
	tw.tween_property(self, "scale", scl, 0.16)


func _palette() -> Dictionary:
	if kind == "Pact":
		return {
			"face": Color(0.93, 0.89, 0.98),
			"edge": Color(0.46, 0.3, 0.68),
			"ink": Color(0.24, 0.14, 0.34),
			"gain": Color(0.33, 0.18, 0.52),
			"toll": Color(0.58, 0.16, 0.18),
		}
	if kind == "Omen":
		return {
			"face": Color(0.9, 0.82, 0.74),
			"edge": Color(0.62, 0.22, 0.16),
			"ink": Color(0.32, 0.12, 0.1),
			"gain": Color(0.5, 0.2, 0.14),
			"toll": Color(0.42, 0.14, 0.12),
		}
	return {
		"face": Color(0.97, 0.93, 0.84),
		"edge": Color(0.64, 0.48, 0.22),
		"ink": Color(0.28, 0.18, 0.08),
		"gain": Color(0.22, 0.4, 0.2),
		"toll": Color(0.55, 0.18, 0.14),
	}


func _draw() -> void:
	var pal := _palette()
	var face: Color = pal["face"]
	var edge: Color = pal["edge"]
	var ink: Color = pal["ink"]
	var shadow := _chamfer(Rect2(7, 10, CARD_W - 8, CARD_H - 8), 14)
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.45))
	var outer := _chamfer(Rect2(0, 0, CARD_W, CARD_H), 16)
	draw_colored_polygon(outer, edge.darkened(0.45))
	var plate := _chamfer(Rect2(7, 7, CARD_W - 14, CARD_H - 14), 12)
	draw_colored_polygon(plate, face)
	var inner := _chamfer(Rect2(14, 14, CARD_W - 28, CARD_H - 28), 8)
	draw_polyline(inner, Color(edge.r, edge.g, edge.b, 0.85), 1.6, true)
	_draw_shine(plate)
	_sigil(Vector2(CARD_W * 0.5, 92), 28.0, edge.darkened(0.15))
	_sigil(Vector2(28, 34), 7.0, edge)
	_sigil(Vector2(CARD_W - 28, 34), 7.0, edge)
	draw_line(Vector2(36, 142), Vector2(CARD_W - 36, 142), Color(ink.r, ink.g, ink.b, 0.28), 1.0)
	if lifted:
		var glow := _chamfer(Rect2(3, 3, CARD_W - 6, CARD_H - 6), 15)
		draw_polyline(glow, Color(edge.r, edge.g, edge.b, 0.9), 2.4, true)


func _draw_shine(face: PackedVector2Array) -> void:
	var band := clampf(shine, 0.0, 1.0)
	var x := -30.0 + band * (CARD_W + 40.0)
	var a := Vector2(x, 22.0)
	var b := Vector2(x + 18.0, CARD_H - 22.0)
	var dir := b - a
	if dir.length_squared() < 1.0:
		return
	dir = dir.normalized()
	var perp := Vector2(-dir.y, dir.x) * 5.0
	var quad := PackedVector2Array([a + perp, b + perp, b - perp, a - perp])
	for piece in Geometry2D.intersect_polygons(quad, face):
		draw_colored_polygon(piece, Color(1, 1, 1, 0.14))


func _chamfer(rect: Rect2, cut: float) -> PackedVector2Array:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	return PackedVector2Array([
		Vector2(x + cut, y), Vector2(x + w - cut, y),
		Vector2(x + w, y + cut), Vector2(x + w, y + h - cut),
		Vector2(x + w - cut, y + h), Vector2(x + cut, y + h),
		Vector2(x, y + h - cut), Vector2(x, y + cut),
	])


func _sigil(at: Vector2, s: float, color: Color) -> void:
	var pts := PackedVector2Array()
	match mark:
		"sword":
			pts = PackedVector2Array([Vector2(0, -1), Vector2(0.08, -0.35), Vector2(0.08, 0.35), Vector2(0.28, 0.42), Vector2(0.08, 0.5), Vector2(0.08, 0.85), Vector2(-0.08, 0.85), Vector2(-0.08, 0.5), Vector2(-0.28, 0.42), Vector2(-0.08, 0.35), Vector2(-0.08, -0.35)])
		"spear":
			pts = PackedVector2Array([Vector2(0, -1), Vector2(0.22, -0.35), Vector2(0.06, -0.2), Vector2(0.06, 0.9), Vector2(-0.06, 0.9), Vector2(-0.06, -0.2), Vector2(-0.22, -0.35)])
		"wing":
			pts = PackedVector2Array([Vector2(-1, 0.1), Vector2(-0.2, -0.15), Vector2(0, -0.7), Vector2(0.2, -0.15), Vector2(1, 0.1), Vector2(0.15, 0.35), Vector2(0, 0.05), Vector2(-0.15, 0.35)])
		"hammer":
			pts = PackedVector2Array([Vector2(-0.7, -0.55), Vector2(0.7, -0.55), Vector2(0.55, -0.15), Vector2(0.12, -0.15), Vector2(0.12, 0.9), Vector2(-0.12, 0.9), Vector2(-0.12, -0.15), Vector2(-0.55, -0.15)])
		"glass":
			pts = PackedVector2Array([Vector2(0, -0.9), Vector2(0.55, -0.2), Vector2(0.35, 0.75), Vector2(-0.35, 0.75), Vector2(-0.55, -0.2)])
		"heart":
			pts = PackedVector2Array([Vector2(0, 0.85), Vector2(-0.85, -0.05), Vector2(-0.45, -0.7), Vector2(0, -0.28), Vector2(0.45, -0.7), Vector2(0.85, -0.05)])
		"eye":
			pts = PackedVector2Array([Vector2(-1, 0), Vector2(-0.45, -0.48), Vector2(0, -0.62), Vector2(0.45, -0.48), Vector2(1, 0), Vector2(0.45, 0.48), Vector2(0, 0.62), Vector2(-0.45, 0.48)])
		"shield":
			pts = PackedVector2Array([Vector2(-0.7, -0.8), Vector2(0.7, -0.8), Vector2(0.7, 0.1), Vector2(0, 0.95), Vector2(-0.7, 0.1)])
		"moon":
			pts = PackedVector2Array([Vector2(0.15, -0.9), Vector2(0.55, -0.45), Vector2(0.35, 0), Vector2(0.55, 0.5), Vector2(0.1, 0.9), Vector2(-0.15, 0.45), Vector2(-0.45, 0), Vector2(-0.15, -0.45)])
		"drop":
			pts = PackedVector2Array([Vector2(0, -1), Vector2(0.55, 0.15), Vector2(0.35, 0.7), Vector2(0, 0.95), Vector2(-0.35, 0.7), Vector2(-0.55, 0.15)])
		"star":
			pts = PackedVector2Array([Vector2(0, -1), Vector2(0.22, -0.28), Vector2(0.95, -0.28), Vector2(0.36, 0.12), Vector2(0.58, 0.9), Vector2(0, 0.42), Vector2(-0.58, 0.9), Vector2(-0.36, 0.12), Vector2(-0.95, -0.28), Vector2(-0.22, -0.28)])
		"boot":
			pts = PackedVector2Array([Vector2(-0.35, -0.9), Vector2(0.15, -0.9), Vector2(0.2, 0.15), Vector2(0.75, 0.35), Vector2(0.7, 0.7), Vector2(-0.4, 0.7), Vector2(-0.45, -0.2)])
		"gem":
			pts = PackedVector2Array([Vector2(0, -0.95), Vector2(0.7, -0.25), Vector2(0.45, 0.85), Vector2(-0.45, 0.85), Vector2(-0.7, -0.25)])
		"bell":
			pts = PackedVector2Array([Vector2(-0.15, -0.95), Vector2(0.15, -0.95), Vector2(0.12, -0.7), Vector2(0.7, 0.25), Vector2(0.55, 0.55), Vector2(-0.55, 0.55), Vector2(-0.7, 0.25), Vector2(-0.12, -0.7)])
		"skull":
			pts = PackedVector2Array([Vector2(0, -0.85), Vector2(0.62, -0.45), Vector2(0.62, 0.1), Vector2(0.28, 0.55), Vector2(0.18, 0.9), Vector2(-0.18, 0.9), Vector2(-0.28, 0.55), Vector2(-0.62, 0.1), Vector2(-0.62, -0.45)])
		"chest":
			pts = PackedVector2Array([Vector2(-0.8, -0.15), Vector2(0.8, -0.15), Vector2(0.7, 0.75), Vector2(-0.7, 0.75)])
			draw_colored_polygon(_scaled(pts, at, s), color)
			draw_colored_polygon(_scaled(PackedVector2Array([Vector2(-0.88, -0.55), Vector2(0.88, -0.55), Vector2(0.8, -0.12), Vector2(-0.8, -0.12)]), at, s), color.lightened(0.15))
			return
		"leaf":
			pts = PackedVector2Array([Vector2(0, -0.95), Vector2(0.7, -0.1), Vector2(0.15, 0.85), Vector2(0, 0.55), Vector2(-0.15, 0.85), Vector2(-0.7, -0.1)])
		_:
			pts = PackedVector2Array([Vector2(0, -0.8), Vector2(0.7, 0), Vector2(0, 0.8), Vector2(-0.7, 0)])
	draw_colored_polygon(_scaled(pts, at, s), color)


func _scaled(pts: PackedVector2Array, at: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + Vector2(p.x, p.y) * s)
	return out


func _label(text: String, x: float, y: float, w: float, h: float, font_size: int, color: Color, align: HorizontalAlignment) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.position = Vector2(x, y)
	lab.size = Vector2(w, h)
	lab.horizontal_alignment = align
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.clip_text = true
	lab.add_theme_font_size_override("font_size", font_size)
	lab.add_theme_color_override("font_color", color)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lab)
	return lab
