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
var sprite: Sprite2D

static func spawn(parent: Node, pos: Vector2, dir: Vector2, dmg: float, friendly: bool, spd: float, radius: float, color: Color) -> Projectile:
	var shot := Projectile.new()
	shot.direction = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	shot.damage = dmg
	shot.from_player = friendly
	shot.speed = spd
	shot.hit_radius = radius
	shot.tint = color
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
	sprite = Sprite2D.new()
	add_child(sprite)
	Art.apply(sprite, "res://assets/sprites/bolt.png", 22.0 if from_player else 16.0, tint, true)
	sprite.modulate = tint
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	for body in get_overlapping_bodies():
		_on_body_entered(body)
		if spent:
			return
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if spent:
		return
	if body.is_in_group("walls") or body is StaticBody2D:
		_pop()
		return
	if from_player and body.is_in_group("enemies") and body.has_method("take_damage"):
		body.take_damage(damage, direction, 60.0, false)
		_pop()
	elif (not from_player) and body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage)
		_pop()


func _pop() -> void:
	spent = true
	Vfx.burst(get_tree().current_scene, global_position, tint)
	queue_free()
