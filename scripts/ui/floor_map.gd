extends Control
class_name FloorMap

var dungeon = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var show := false
	if dungeon != null and not bool(dungeon.in_lobby):
		var hud := get_parent()
		show = hud != null and str(hud.get("mode")) == "play"
	visible = show
	if show:
		queue_redraw()


func _draw() -> void:
	if dungeon == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.014, 0.018, 0.78))
	var rooms: Array = dungeon.room_by.values()
	if rooms.is_empty():
		return
	var min_p := Vector2(100000, 100000)
	var max_p := Vector2(-100000, -100000)
	for item in rooms:
		var room: Room = item
		if room.room_type == "lobby" or room.room_type == "training":
			continue
		min_p.x = minf(min_p.x, room.global_position.x)
		min_p.y = minf(min_p.y, room.global_position.y)
		max_p.x = maxf(max_p.x, room.global_position.x + room.size.x)
		max_p.y = maxf(max_p.y, room.global_position.y + room.size.y)
	var span := max_p - min_p
	if span.x < 8.0 or span.y < 8.0:
		return
	var pad := 8.0
	var draw_size := size - Vector2(pad * 2.0, pad * 2.0)
	for item in rooms:
		var room: Room = item
		if room.room_type == "lobby" or room.room_type == "training":
			continue
		var local := room.global_position - min_p
		var at := Vector2(pad, pad) + Vector2(local.x / span.x, local.y / span.y) * draw_size
		var extent := Vector2(room.size.x / span.x, room.size.y / span.y) * draw_size
		var rect := Rect2(at + Vector2(1.5, 1.5), extent - Vector2(3.0, 3.0))
		draw_rect(rect, _room_color(room.room_type))
	_marks(min_p, span, pad, draw_size)
	var player: Node2D = dungeon.player
	if player == null:
		return
	var spot := _map_point(player.global_position, min_p, span, pad, draw_size)
	var pulse := 2.2 + sin(float(Time.get_ticks_msec()) / 180.0) * 0.7
	draw_circle(spot, pulse, Color(0.95, 0.86, 0.55, 0.95))


func _map_point(world: Vector2, min_p: Vector2, span: Vector2, pad: float, draw_size: Vector2) -> Vector2:
	var local := world - min_p
	return Vector2(pad, pad) + Vector2(local.x / span.x, local.y / span.y) * draw_size


func _marks(min_p: Vector2, span: Vector2, pad: float, draw_size: Vector2) -> void:
	var actors: Node = dungeon.actors
	if actors == null:
		return
	for node in actors.get_children():
		if not node is Node2D:
			continue
		var mark: Node2D = node
		var col := Color(0, 0, 0, 0)
		if node is Stairway:
			col = Color(0.9, 0.82, 0.45)
		elif node is TreasureChest:
			col = Color(0.95, 0.72, 0.28)
		elif node is FloorLever:
			col = Color(0.85, 0.35, 0.22)
		elif node is FloorPuzzle:
			col = Color(0.55, 0.75, 0.95)
		elif node is Portcullis:
			col = Color(0.7, 0.72, 0.78)
		elif node is BossEnemy:
			col = Color(0.9, 0.15, 0.12)
		if col.a <= 0.0:
			continue
		draw_rect(Rect2(_map_point(mark.global_position, min_p, span, pad, draw_size) - Vector2(2, 2), Vector2(4, 4)), col)


func _room_color(kind: String) -> Color:
	match kind:
		"start":
			return Color(0.28, 0.24, 0.16)
		"elite":
			return Color(0.32, 0.12, 0.12)
		"treasure":
			return Color(0.32, 0.24, 0.1)
		"exit":
			return Color(0.16, 0.2, 0.26)
		"boss":
			return Color(0.36, 0.08, 0.08)
		_:
			return Color(0.14, 0.13, 0.15)
