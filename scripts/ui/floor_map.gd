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
	var ink := _palette()
	draw_rect(Rect2(Vector2.ZERO, size), ink["well"])
	draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), ink["frame"], false, 1.5)
	draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), ink["frame_dim"], false, 1.0)
	_corners(ink["gold"])
	var rooms: Array = dungeon.room_by.values()
	if rooms.is_empty():
		return
	var min_p := Vector2(100000, 100000)
	var max_p := Vector2(-100000, -100000)
	var live: Array = []
	for item in rooms:
		var room: Room = item
		if room.room_type == "lobby" or room.room_type == "training":
			continue
		live.append(room)
		min_p.x = minf(min_p.x, room.global_position.x)
		min_p.y = minf(min_p.y, room.global_position.y)
		max_p.x = maxf(max_p.x, room.global_position.x + room.size.x)
		max_p.y = maxf(max_p.y, room.global_position.y + room.size.y)
	var span := max_p - min_p
	if span.x < 8.0 or span.y < 8.0:
		return
	var pad := 16.0
	var draw_size := size - Vector2(pad * 2.0, pad * 2.0)
	_links(live, min_p, span, pad, draw_size, ink["link"])
	for item in live:
		var room: Room = item
		var rect := _room_rect(room, min_p, span, pad, draw_size)
		draw_rect(rect, ink["stone"])
		var inset := Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4))
		if inset.size.x > 3.0 and inset.size.y > 3.0:
			draw_rect(inset, ink["stone_in"])
		draw_rect(rect, ink["mortar"], false, 1.0)
		if room.room_type == "boss" or room.room_type == "elite" or room.room_type == "treasure" or room.room_type == "exit":
			var mark := rect.position + Vector2(rect.size.x - 5.0, 4.0)
			draw_circle(mark, 1.6, _type_mark(room.room_type, ink))
	_marks(min_p, span, pad, draw_size, ink)
	var player: Node2D = dungeon.player
	if player == null:
		return
	var spot := _map_point(player.global_position, min_p, span, pad, draw_size)
	var pulse := 3.2 + sin(float(Time.get_ticks_msec()) / 220.0) * 0.45
	draw_arc(spot, pulse + 2.4, 0.0, TAU, 16, ink["gold_soft"], 1.0)
	_diamond(spot, 3.1, ink["you"])


func _room_rect(room: Room, min_p: Vector2, span: Vector2, pad: float, draw_size: Vector2) -> Rect2:
	var local := room.global_position - min_p
	var at := Vector2(pad, pad) + Vector2(local.x / span.x, local.y / span.y) * draw_size
	var extent := Vector2(room.size.x / span.x, room.size.y / span.y) * draw_size
	return Rect2(at + Vector2(3.0, 3.0), extent - Vector2(6.0, 6.0))


func _links(rooms: Array, min_p: Vector2, span: Vector2, pad: float, draw_size: Vector2, color: Color) -> void:
	var links: Variant = dungeon.get("links")
	if not (links is Dictionary):
		return
	var book: Dictionary = links
	var seen := {}
	for item in rooms:
		var room: Room = item
		if not book.has(room.cell):
			continue
		var nbs: Variant = book[room.cell]
		if not (nbs is Array):
			continue
		for nb in nbs:
			var other: Vector2i = nb
			var key := "%s:%s" % [mini(room.cell.x, other.x), mini(room.cell.y, other.y)]
			key += "|%s:%s" % [maxi(room.cell.x, other.x), maxi(room.cell.y, other.y)]
			if seen.has(key):
				continue
			seen[key] = true
			var there: Variant = dungeon.room_by.get(other, null)
			if there == null or not (there is Room):
				continue
			var a := _map_point(room.center(), min_p, span, pad, draw_size)
			var b := _map_point((there as Room).center(), min_p, span, pad, draw_size)
			draw_line(a, b, color, 2.0)


func _map_point(world: Vector2, min_p: Vector2, span: Vector2, pad: float, draw_size: Vector2) -> Vector2:
	var local := world - min_p
	return Vector2(pad, pad) + Vector2(local.x / span.x, local.y / span.y) * draw_size


func _marks(min_p: Vector2, span: Vector2, pad: float, draw_size: Vector2, ink: Dictionary) -> void:
	var actors: Node = dungeon.actors
	if actors == null:
		return
	for node in actors.get_children():
		if not node is Node2D:
			continue
		var mark: Node2D = node
		var spot := _map_point(mark.global_position, min_p, span, pad, draw_size)
		if node is Stairway:
			_diamond(spot, 3.2, ink["gold"])
		elif node is TreasureChest:
			draw_rect(Rect2(spot - Vector2(2.2, 2.2), Vector2(4.4, 3.2)), ink["chest"])
		elif node is FloorPuzzle:
			draw_circle(spot, 2.4, ink["flame"])
		elif node is FloorLever:
			draw_line(spot + Vector2(0, 3), spot + Vector2(0, -3), ink["lever"], 1.4)
		elif node is Portcullis:
			draw_line(spot + Vector2(-3, 0), spot + Vector2(3, 0), ink["gate"], 1.4)
		elif node is BossEnemy:
			_diamond(spot, 3.6, ink["boss"])


func _diamond(at: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)
	]), color)


func _corners(color: Color) -> void:
	var s := 8.0
	var m := 3.0
	draw_line(Vector2(m, m), Vector2(m + s, m), color, 1.5)
	draw_line(Vector2(m, m), Vector2(m, m + s), color, 1.5)
	draw_line(Vector2(size.x - m, m), Vector2(size.x - m - s, m), color, 1.5)
	draw_line(Vector2(size.x - m, m), Vector2(size.x - m, m + s), color, 1.5)
	draw_line(Vector2(m, size.y - m), Vector2(m + s, size.y - m), color, 1.5)
	draw_line(Vector2(m, size.y - m), Vector2(m, size.y - m - s), color, 1.5)
	draw_line(Vector2(size.x - m, size.y - m), Vector2(size.x - m - s, size.y - m), color, 1.5)
	draw_line(Vector2(size.x - m, size.y - m), Vector2(size.x - m, size.y - m - s), color, 1.5)


func _type_mark(kind: String, ink: Dictionary) -> Color:
	match kind:
		"boss", "elite":
			return ink["boss"]
		"treasure":
			return ink["chest"]
		"exit":
			return ink["gold"]
		_:
			return ink["mortar"]


func _palette() -> Dictionary:
	var world := "crypt"
	if dungeon != null:
		world = str(dungeon.get("world"))
	var stone := Color(0.16, 0.14, 0.13, 0.95)
	var frame := Color(0.55, 0.42, 0.24, 0.9)
	var gold := Color(0.9, 0.74, 0.38, 0.95)
	if world == "tombs":
		stone = Color(0.24, 0.17, 0.1, 0.95)
		frame = Color(0.72, 0.5, 0.22, 0.9)
		gold = Color(0.95, 0.72, 0.32, 0.95)
	elif world == "basements":
		stone = Color(0.12, 0.16, 0.14, 0.95)
		frame = Color(0.32, 0.48, 0.36, 0.9)
		gold = Color(0.55, 0.78, 0.52, 0.95)
	elif world == "pit":
		stone = Color(0.12, 0.14, 0.18, 0.95)
		frame = Color(0.38, 0.46, 0.58, 0.9)
		gold = Color(0.62, 0.74, 0.86, 0.95)
	elif world == "heart":
		stone = Color(0.18, 0.08, 0.08, 0.95)
		frame = Color(0.62, 0.22, 0.18, 0.95)
		gold = Color(0.95, 0.45, 0.32, 0.95)
	return {
		"well": Color(0.03, 0.025, 0.022, 0.9),
		"frame": frame,
		"frame_dim": Color(frame.r, frame.g, frame.b, 0.35),
		"stone": stone,
		"stone_in": stone.lightened(0.08),
		"mortar": Color(frame.r, frame.g, frame.b, 0.55),
		"link": Color(frame.r, frame.g, frame.b, 0.45),
		"gold": gold,
		"gold_soft": Color(gold.r, gold.g, gold.b, 0.45),
		"you": Color(0.98, 0.94, 0.82, 1.0),
		"chest": Color(0.95, 0.72, 0.28, 0.95),
		"flame": Color(1.0, 0.55, 0.2, 0.95),
		"lever": Color(0.9, 0.38, 0.24, 0.95),
		"gate": Color(0.72, 0.74, 0.78, 0.9),
		"boss": Color(0.9, 0.22, 0.16, 0.95),
	}
