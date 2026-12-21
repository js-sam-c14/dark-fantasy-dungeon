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
	_build_visual()
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	if from_player or style == "flames":
		var light := PointLight2D.new()
		Art.configure_light(light, tint, 0.45 if style != "orb" else 0.7, 0.55 if style != "orb" else 0.85)
		add_child(light)


func _build_visual() -> void:
	visual = Node2D.new()
	add_child(visual)
	if style == "flames":
		_poly(PackedVector2Array([Vector2(8, 0), Vector2(-2, 4), Vector2(-2, -4)]), tint)
		_poly(PackedVector2Array([Vector2(4, 0), Vector2(-6, 3), Vector2(-6, -3)]), tint.lightened(0.25))
	elif style == "shard":
		_poly(PackedVector2Array([Vector2(12, 0), Vector2(-8, 2.2), Vector2(-8, -2.2)]), tint)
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
		pierce_left -= 1
		if pierce_left <= 0:
			_pop()
		else:
			Vfx.burst(get_tree().current_scene, global_position, tint)
	elif (not from_player) and body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, hit_kind)
		_pop()


func _pop() -> void:
	if spent:
		return
	spent = true
	Vfx.burst(get_tree().current_scene, global_position, tint)
	queue_free()
