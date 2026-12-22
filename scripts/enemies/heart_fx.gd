extends Node2D

var kind := "wave"
var damage := 16.0
var speed := 210.0
var radius := 16.0
var thick := 34.0
var life := 3.2
var age := 0.0
var delay := 0.0
var chase := 0.65
var locked := false
var struck := false
var hit_ids := {}
var gap_y := 0.0
var span := 1100.0
var tall := 700.0
var from_left := true
var started := false
var ring: Line2D
var body: Polygon2D
var hole: Polygon2D


const Hazard = preload("res://scripts/dungeon/floor_hazard.gd")


func boot_wave(dmg: float, spd: float, band: float, wait: float) -> void:
	kind = "wave"
	damage = dmg
	speed = spd
	thick = band
	delay = wait
	life = 3.6


func boot_tendril(dmg: float, chase_for: float, hunt: float) -> void:
	kind = "tendril"
	damage = dmg
	chase = chase_for
	speed = hunt
	life = chase_for + 0.85


func boot_sweep(dmg: float, left: bool, gap_at: float, wide: float, high: float, fast: float) -> void:
	kind = "sweep"
	damage = dmg
	from_left = left
	gap_y = gap_at
	span = wide
	tall = high
	speed = fast
	life = 4.6


func boot_orb(dmg: float, fast: float) -> void:
	kind = "orb"
	damage = dmg
	speed = fast
	life = 3.6


func _ready() -> void:
	add_to_group("heart_fx")
	z_index = 6
	if kind == "wave":
		ring = Line2D.new()
		ring.width = 7.0
		ring.default_color = Color(0.95, 0.16, 0.12, 0.0)
		ring.closed = true
		ring.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(ring)
	elif kind == "tendril":
		body = Polygon2D.new()
		body.polygon = PackedVector2Array([
			Vector2(0, -14), Vector2(8, 0), Vector2(0, 10), Vector2(-8, 0)
		])
		body.color = Color(0.72, 0.08, 0.1, 0.9)
		add_child(body)
	elif kind == "sweep":
		body = Polygon2D.new()
		body.color = Color(0.62, 0.05, 0.08, 0.28)
		add_child(body)
		hole = Polygon2D.new()
		hole.color = Color(0.95, 0.78, 0.4, 0.55)
		add_child(hole)
	else:
		body = Polygon2D.new()
		body.polygon = _ngon(8, 9.0)
		body.color = Color(0.85, 0.08, 0.1, 0.95)
		add_child(body)


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		if ring:
			ring.default_color.a = 0.0
		return
	age += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if kind == "wave":
		_wave(delta)
	elif kind == "tendril":
		_tendril(delta)
	elif kind == "sweep":
		_sweep(delta)
	else:
		_orb(delta)


func _player() -> Node:
	var best: Node = null
	var best_d := 100000.0
	for node in _bodies():
		var d := global_position.distance_to(node.global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func _bodies() -> Array:
	return Player.living_bodies(get_tree())


func _hurt(p: Node, amount: float) -> bool:
	if p == null or not p.has_method("take_damage"):
		return false
	if bool(p.get("dead")):
		return false
	var id := p.get_instance_id()
	if hit_ids.has(id):
		return false
	if float(p.get("invuln")) > 0.0:
		hit_ids[id] = true
		return false
	p.call("take_damage", amount, "magic")
	hit_ids[id] = true
	struck = true
	return true


func _wave(_delta: float) -> void:
	radius += speed * _delta
	if ring:
		ring.points = _ring_pts(radius)
		var a := 0.9 if age < 0.15 else 0.62
		ring.default_color = Color(0.98, 0.18, 0.12, a)
		ring.width = maxf(9.0, thick * 0.32)
	if radius > 760.0:
		queue_free()
		return
	for p in _bodies():
		var dist := global_position.distance_to(p.global_position)
		if absf(dist - radius) <= thick * 0.5:
			_hurt(p, damage)


func _tendril(delta: float) -> void:
	var p := _player()
	if not locked:
		if p != null:
			var to: Vector2 = p.global_position - global_position
			var step := speed * delta
			if to.length() <= step or age >= chase:
				global_position = p.global_position if age < chase else global_position
				if age >= chase:
					locked = true
					age = chase
			else:
				global_position += to.normalized() * step
		if age >= chase:
			locked = true
		if body:
			body.color = Color(0.85, 0.1, 0.12, 0.75)
		return
	var wind := age - chase
	if body:
		var pulse := 1.0 + sin(wind * 28.0) * 0.18
		body.scale = Vector2.ONE * pulse
		body.color = Color(0.95, 0.2, 0.12, 0.95)
	if wind < 0.28:
		return
	if not started:
		started = true
		if p != null and global_position.distance_to(p.global_position) <= 30.0:
			_hurt(p, damage)
		_leave_patch()
		if body:
			body.scale = Vector2(1.4, 0.35)
			body.color = Color(0.45, 0.02, 0.04, 0.9)
		life = 0.18


func _leave_patch() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var hazard := Hazard.new()
	hazard.setup("blood", damage * 0.42, 6.5)
	parent.add_child(hazard)
	hazard.global_position = global_position


func _sweep(_delta: float) -> void:
	var telegraph := 0.5
	var x := 80.0 if from_left else span - 80.0
	if age >= telegraph:
		var travel := (age - telegraph) * speed
		x = (80.0 + travel) if from_left else (span - 80.0 - travel)
		if (from_left and x > span + 30.0) or (not from_left and x < -30.0):
			queue_free()
			return
	var open := 54.0
	if body:
		body.polygon = PackedVector2Array([
			Vector2(x - 22, 36), Vector2(x + 22, 36),
			Vector2(x + 22, gap_y - open), Vector2(x - 22, gap_y - open)
		])
		body.color = Color(0.78, 0.06, 0.08, 0.28 if age < telegraph else 0.82)
	if hole:
		hole.polygon = PackedVector2Array([
			Vector2(x - 22, gap_y + open), Vector2(x + 22, gap_y + open),
			Vector2(x + 22, tall - 36), Vector2(x - 22, tall - 36)
		])
		hole.color = body.color if body else Color(0.78, 0.06, 0.08, 0.8)
	if age < telegraph:
		return
	for p in _bodies():
		var at: Vector2 = p.global_position - global_position
		if absf(at.x - x) > 28.0:
			continue
		if absf(at.y - gap_y) <= open:
			continue
		_hurt(p, damage)


func _orb(delta: float) -> void:
	var p := _player()
	if p == null:
		return
	var to: Vector2 = p.global_position - global_position
	if to.length() <= 16.0:
		_hurt(p, damage)
		queue_free()
		return
	global_position += to.normalized() * speed * delta
	if body:
		body.rotation += delta * 3.0


func _ring_pts(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 40
	for i in n:
		pts.append(Vector2.from_angle(TAU * float(i) / float(n)) * r)
	return pts


func _ngon(n: int, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(Vector2.from_angle(TAU * float(i) / float(n)) * r)
	return pts
