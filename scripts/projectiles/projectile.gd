extends Area2D
class_name Projectile

var direction := Vector2.RIGHT
var damage := 8.0
var from_player := false
var speed := 320.0
var hit_radius := 7.0
var tint := Color(0.7, 0.85, 2.0)
var life := 1.5
var spent := false
var style := "bolt"
var pierce_left := 1
var hit_ids: Dictionary = {}
var hit_kind := "magic"
var child_shot := false
var visual: Node2D

static func spawn(parent: Node, pos: Vector2, dir: Vector2, dmg: float, friendly: bool, spd: float, radius: float, color: Color, shot_style: String = "bolt", lifetime: float = 1.35, pierce_hits: int = 1, kind: String = "magic") -> Projectile:
	var shot := Projectile.new()
	shot.direction = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	shot.damage = dmg
	shot.from_player = friendly
	shot.speed = spd
	shot.hit_radius = radius
	shot.tint = color
	shot.style = shot_style
	shot.life = lifetime
	shot.pierce_left = maxi(1, pierce_hits)
	shot.hit_kind = kind
	parent.add_child(shot)
	shot.global_position = pos
	return shot


func _ready() -> void:
	collision_layer = 8 if from_player else 16
	collision_mask = 5 if from_player else 3
	monitoring = true
	monitorable = false
	var shape := CircleShape2D.new()
	shape.radius = hit_radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	add_to_group("net_shot")
	_build_visual()
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	if from_player or style == "flames" or style == "cinder" or style == "star" or style == "hex":
		var light := PointLight2D.new()
		var energy := 0.45
		var scale := 0.5
		if style == "orb" or style == "star":
			energy = 0.7
			scale = 0.8
		Art.configure_light(light, tint, energy, scale)
		add_child(light)


func _build_visual() -> void:
	visual = Node2D.new()
	add_child(visual)
	if style == "flames" or style == "cinder":
		_poly(PackedVector2Array([Vector2(8, 0), Vector2(-2, 4), Vector2(-2, -4)]), tint)
		_poly(PackedVector2Array([Vector2(4, 0), Vector2(-6, 3), Vector2(-6, -3)]), tint.lightened(0.25))
	elif style == "shard" or style == "frost":
		_poly(PackedVector2Array([Vector2(14, 0), Vector2(-10, 1.4), Vector2(-10, -1.4)]), tint)
		_poly(PackedVector2Array([Vector2(6, 0), Vector2(2, 2.6), Vector2(2, -2.6)]), tint.lightened(0.28))
	elif style == "bone":
		_poly(PackedVector2Array([Vector2(9, 1.3), Vector2(-7, 1.3), Vector2(-7, -1.3), Vector2(9, -1.3)]), tint)
		_poly(PackedVector2Array([Vector2(11, 0), Vector2(7, 3.2), Vector2(5, 0), Vector2(7, -3.2)]), tint.lightened(0.18))
		_poly(PackedVector2Array([Vector2(-5, 0), Vector2(-9, 2.6), Vector2(-12, 0), Vector2(-9, -2.6)]), tint.darkened(0.1))
	elif style == "hex":
		_poly(PackedVector2Array([Vector2(10, 0), Vector2(3, 4), Vector2(-7, 2.2), Vector2(-3, 0), Vector2(-7, -2.2), Vector2(3, -4)]), tint)
		_poly(PackedVector2Array([Vector2(3, 0), Vector2(1, 1.6), Vector2(-1.2, 0), Vector2(1, -1.6)]), Color(0.95, 0.75, 1.0))
	elif style == "star":
		_poly(PackedVector2Array([
			Vector2(8, 0), Vector2(1.4, 1.4), Vector2(0, 8), Vector2(-1.4, 1.4),
			Vector2(-8, 0), Vector2(-1.4, -1.4), Vector2(0, -8), Vector2(1.4, -1.4)
		]), tint)
		_poly(PackedVector2Array([Vector2(3, 0), Vector2(0, 3), Vector2(-3, 0), Vector2(0, -3)]), tint.lightened(0.25))
	elif style == "orb":
		_poly(_ngon(8, hit_radius), tint.darkened(0.15))
		_poly(_ngon(8, hit_radius * 0.55), tint.lightened(0.2))
	else:
		_poly(PackedVector2Array([Vector2(9, 0), Vector2(0, 4), Vector2(-7, 0), Vector2(0, -4)]), tint)


func _poly(pts: PackedVector2Array, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = color
	visual.add_child(poly)


func _ngon(n: int, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2.from_angle(a) * radius)
	return pts


func _physics_process(delta: float) -> void:
	if spent:
		return
	_steer_hex()
	var motion := direction * speed * delta
	var space := get_world_2d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters2D.create(global_position, global_position + motion)
		query.collision_mask = 1
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			global_position = hit.position as Vector2
			Sfx.world("tick", global_position, 0.0, randf_range(0.9, 1.12))
			_pop()
			return
	global_position += motion
	for body in get_overlapping_bodies():
		_on_body_entered(body)
		if spent:
			return
	life -= delta
	if life <= 0.0:
		_pop()


func _on_body_entered(body: Node) -> void:
	if spent or body == null:
		return
	if body.is_in_group("walls") or body is StaticBody2D:
		Sfx.world("tick", global_position, 0.0, randf_range(0.9, 1.12))
		_pop()
		return
	if from_player and body.is_in_group("enemies") and body.has_method("take_damage"):
		var id := body.get_instance_id()
		if hit_ids.has(id):
			return
		hit_ids[id] = true
		body.take_damage(damage, direction, 50.0, false)
		if style == "cinder" and body.has_method("apply_burn"):
			body.apply_burn(damage * 0.45)
		elif style == "frost" and body.has_method("apply_chill"):
			body.apply_chill(1.8)
		elif style == "bone":
			_splinter()
		pierce_left -= 1
		if pierce_left <= 0:
			_pop()
		else:
			Vfx.burst(get_tree().current_scene, global_position, tint)
	elif (not from_player) and (body.is_in_group("player") or body.is_in_group("net_body")) and body.has_method("take_damage"):
		body.take_damage(damage, hit_kind)
		_pop()


func _steer_hex() -> void:
	if style != "hex" or not from_player:
		return
	var best: Node2D = null
	var best_d := 210.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not bool(node.get("alive")):
			continue
		var body := node as Node2D
		if body == null:
			continue
		var dist: float = global_position.distance_to(body.global_position)
		if dist < best_d:
			best_d = dist
			best = body
	if best == null:
		return
	var want := best.global_position - global_position
	if want.length() < 1.0:
		return
	direction = direction.lerp(want.normalized(), 0.14).normalized()
	rotation = direction.angle()


func _splinter() -> void:
	if child_shot or get_parent() == null:
		return
	var sides: Array[float] = [-0.5, 0.5]
	for side in sides:
		var ang: float = direction.angle() + side
		var dir := Vector2.from_angle(ang)
		var chip := Projectile.spawn(get_parent(), global_position + dir * 8.0, dir, damage * 0.42, true, speed * 0.7, 3.4, Color(0.92, 0.84, 0.66), "bone", 0.28, 1)
		chip.child_shot = true


func _pop() -> void:
	if spent:
		return
	spent = true
	Vfx.burst(get_tree().current_scene, global_position, tint)
	queue_free()
