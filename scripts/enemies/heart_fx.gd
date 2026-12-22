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
var ring_in: Line2D
var body: Polygon2D
var hole: Polygon2D
var lane: Polygon2D
var sparks: Array[Polygon2D] = []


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
	life = 4.2
	delay = 0.5


func _ready() -> void:
	add_to_group("heart_fx")
	z_index = 6
	if kind == "wave":
		ring = Line2D.new()
		ring.width = 8.0
		ring.default_color = Color(1.0, 0.82, 0.38, 0.0)
		ring.closed = true
		ring.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(ring)
		ring_in = Line2D.new()
		ring_in.width = 2.4
		ring_in.default_color = Color(1.0, 0.96, 0.82, 0.0)
		ring_in.closed = true
		ring_in.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(ring_in)
		for i in 8:
			var bit := Polygon2D.new()
			bit.polygon = PackedVector2Array([Vector2(0, -4), Vector2(2, 0), Vector2(0, 3), Vector2(-2, 0)])
			bit.color = Color(1.0, 0.72, 0.28, 0.0)
			add_child(bit)
			sparks.append(bit)
	elif kind == "tendril":
		ring = Line2D.new()
		ring.width = 2.0
		ring.default_color = Color(0.62, 0.38, 1.0, 0.7)
		ring.closed = true
		ring.points = _ring_pts(26.0)
		add_child(ring)
		body = Polygon2D.new()
		body.polygon = PackedVector2Array([
			Vector2(0, -16), Vector2(5, -4), Vector2(0, 12), Vector2(-5, -4)
		])
		body.color = Color(0.58, 0.28, 0.95, 0.95)
		add_child(body)
	elif kind == "sweep":
		lane = Polygon2D.new()
		lane.color = Color(1.0, 0.84, 0.38, 0.35)
		add_child(lane)
		body = Polygon2D.new()
		body.color = Color(0.18, 0.22, 0.55, 0.2)
		add_child(body)
		hole = Polygon2D.new()
		hole.color = Color(0.18, 0.22, 0.55, 0.2)
		add_child(hole)
	else:
		ring = Line2D.new()
		ring.width = 2.0
		ring.default_color = Color(0.45, 0.9, 1.0, 0.8)
		ring.closed = true
		ring.points = _ring_pts(16.0)
		add_child(ring)
		body = Polygon2D.new()
		body.polygon = _ngon(6, 7.0)
		body.color = Color(0.55, 0.95, 1.0, 0.95)
		add_child(body)


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		if kind == "wave" and ring:
			ring.points = _ring_pts(34.0)
			ring.default_color = Color(1.0, 0.84, 0.4, 0.55)
			ring.width = 3.0
			if ring_in:
				ring_in.points = _ring_pts(22.0)
				ring_in.default_color = Color(1.0, 0.96, 0.8, 0.35)
		if kind == "orb" and body:
			var p := 0.85 + sin(delay * 18.0) * 0.12
			body.scale = Vector2.ONE * p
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
		var a := 0.95 if age < 0.18 else 0.7
		ring.default_color = Color(1.0, 0.55, 0.18, a)
		ring.width = maxf(7.0, thick * 0.28)
	if ring_in:
		ring_in.points = _ring_pts(maxf(8.0, radius - 14.0))
		ring_in.default_color = Color(1.0, 0.95, 0.78, 0.85)
		ring_in.width = 2.2
	var i := 0
	for bit in sparks:
		var ang := TAU * float(i) / 8.0 + age * 2.4
		bit.position = Vector2.from_angle(ang) * radius
		bit.rotation = ang
		bit.color = Color(1.0, 0.78, 0.32, 0.9)
		i += 1
	if radius > 540.0:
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
			body.color = Color(0.7, 0.4, 1.0, 0.7)
		if ring:
			ring.default_color = Color(0.62, 0.38, 1.0, 0.45)
		return
	var wind := age - chase
	if body:
		var pulse := 1.0 + sin(wind * 22.0) * 0.16
		body.scale = Vector2.ONE * pulse
		body.color = Color(0.85, 0.55, 1.0, 0.95)
	if ring:
		ring.default_color = Color(1.0, 0.85, 0.45, 0.9)
		ring.width = 3.0
	if wind < 0.28:
		return
	if not started:
		started = true
		if p != null and global_position.distance_to(p.global_position) <= 30.0:
			_hurt(p, damage)
		_leave_patch()
		if body:
			body.scale = Vector2(1.4, 0.35)
			body.color = Color(0.35, 0.15, 0.55, 0.85)
		life = 0.18


func _leave_patch() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var hazard := Hazard.new()
	hazard.setup("glass", damage * 0.35, 3.2)
	parent.add_child(hazard)
	hazard.global_position = global_position


func _sweep(_delta: float) -> void:
	var telegraph := 0.85
	var x := 80.0 if from_left else span - 80.0
	if age >= telegraph:
		var travel := (age - telegraph) * speed
		x = (80.0 + travel) if from_left else (span - 80.0 - travel)
		if (from_left and x > span + 30.0) or (not from_left and x < -30.0):
			queue_free()
			return
	var open := 64.0
	var wall := Color(0.16, 0.2, 0.48, 0.22 if age < telegraph else 0.9)
	if lane:
		lane.polygon = PackedVector2Array([
			Vector2(40, gap_y - 6), Vector2(span - 40, gap_y - 6),
			Vector2(span - 40, gap_y + 6), Vector2(40, gap_y + 6)
		])
		lane.color = Color(1.0, 0.84, 0.36, 0.55 if age < telegraph else 0.15)
	if body:
		body.polygon = PackedVector2Array([
			Vector2(x - 18, 36), Vector2(x + 18, 36),
			Vector2(x + 18, gap_y - open), Vector2(x - 18, gap_y - open)
		])
		body.color = wall
	if hole:
		hole.polygon = PackedVector2Array([
			Vector2(x - 18, gap_y + open), Vector2(x + 18, gap_y + open),
			Vector2(x + 18, tall - 36), Vector2(x - 18, tall - 36)
		])
		hole.color = wall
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
