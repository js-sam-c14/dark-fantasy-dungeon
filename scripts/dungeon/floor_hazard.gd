extends Node2D
class_name FloorHazard

var kind := "bone"
var damage := 14.0
var armed := false
var spent := false
var phase := 0.0
var radius := 30.0
var hit_kind := "melee"
var body: Polygon2D
var warn: Polygon2D
var hit_cd := 0.0
var life := -1.0
var visual_only := false


func setup(hazard_kind: String, amount: float, seconds: float = -1.0) -> void:
	kind = hazard_kind
	damage = amount
	life = seconds


func _ready() -> void:
	z_index = 1
	add_to_group("net_hazard")
	_paint()


func _paint() -> void:
	var ink := Color(0.72, 0.66, 0.55, 0.9)
	var hot := Color(0.9, 0.3, 0.18, 0.0)
	hit_kind = "melee"
	radius = 30.0
	match kind:
		"scarab":
			ink = Color(0.72, 0.48, 0.18, 0.95)
			hot = Color(0.95, 0.62, 0.2, 0.0)
		"valve":
			ink = Color(0.35, 0.62, 0.4, 0.95)
			hot = Color(0.4, 0.9, 0.45, 0.0)
			hit_kind = "magic"
		"snare":
			ink = Color(0.48, 0.52, 0.56, 0.95)
			hot = Color(0.4, 0.58, 0.75, 0.0)
		"glass":
			ink = Color(0.62, 0.5, 0.9, 0.9)
			hot = Color(0.75, 0.55, 1.0, 0.0)
			hit_kind = "magic"
			radius = 26.0
		"drip":
			ink = Color(0.4, 0.55, 0.7, 0.85)
			hot = Color(0.45, 0.65, 0.85, 0.0)
			hit_kind = "magic"
			radius = 34.0
		"ribs":
			ink = Color(0.78, 0.72, 0.6, 0.85)
			radius = 34.0
		"geyser":
			ink = Color(0.8, 0.58, 0.24, 0.85)
			hot = Color(0.95, 0.7, 0.28, 0.0)
			radius = 36.0
		"steam":
			ink = Color(0.45, 0.75, 0.55, 0.8)
			hot = Color(0.55, 0.95, 0.6, 0.0)
			hit_kind = "magic"
			radius = 38.0
		"shard":
			ink = Color(0.7, 0.58, 1.0, 0.85)
			hot = Color(0.8, 0.6, 1.05, 0.0)
			hit_kind = "magic"
			radius = 32.0
		"blood":
			ink = Color(0.78, 0.08, 0.1, 0.92)
			hot = Color(0.95, 0.14, 0.1, 0.0)
			hit_kind = "magic"
			radius = 28.0
		"corrupt":
			ink = Color(0.46, 0.05, 0.12, 0.92)
			hot = Color(0.72, 0.08, 0.16, 0.0)
			hit_kind = "magic"
			radius = 36.0
		"bone", _:
			pass
	warn = Polygon2D.new()
	warn.color = hot
	warn.polygon = _ngon(10, radius)
	add_child(warn)
	body = Polygon2D.new()
	body.color = ink
	if _is_mine():
		body.polygon = _ngon(6, 8.0)
	elif kind == "ribs":
		body.polygon = PackedVector2Array([
			Vector2(-10, 4), Vector2(-6, -8), Vector2(-2, 4),
			Vector2(2, -8), Vector2(6, 4), Vector2(10, -6), Vector2(12, 5), Vector2(-12, 5)
		])
	elif kind == "geyser":
		body.polygon = PackedVector2Array([Vector2(-8, 4), Vector2(0, -10), Vector2(8, 4)])
	elif kind == "drip":
		body.polygon = PackedVector2Array([Vector2(-2, -8), Vector2(2, -8), Vector2(1, 6), Vector2(-1, 6)])
	elif kind == "steam":
		body.polygon = _ngon(8, 10.0)
	else:
		body.polygon = PackedVector2Array([Vector2(0, -10), Vector2(5, 0), Vector2(0, 10), Vector2(-5, 0)])
	add_child(body)


func _is_mine() -> bool:
	return kind == "bone" or kind == "scarab" or kind == "valve" or kind == "glass" or kind == "snare"


func _process(delta: float) -> void:
	if spent:
		return
	phase += delta
	if life >= 0.0:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
	hit_cd = maxf(0.0, hit_cd - delta)
	var bodies: Array = Player.living_bodies(get_tree())
	if bodies.is_empty():
		return
	if _is_mine():
		if not armed:
			if phase >= 0.65:
				armed = true
				if warn:
					var c := warn.color
					c.a = 0.28
					warn.color = c
			return
		if warn:
			var pulse := 0.18 + 0.12 * sin(phase * 7.0)
			var c2 := warn.color
			c2.a = pulse
			warn.color = c2
		if visual_only:
			return
		for victim in bodies:
			if global_position.distance_to(victim.global_position) <= radius:
				_explode(victim)
				return
		return
	var cycle := fmod(phase, 2.35)
	var rising := cycle > 1.55
	if body:
		body.scale = Vector2.ONE * (1.0 if rising else 0.35)
	if warn:
		var c3 := warn.color
		c3.a = 0.34 if cycle > 1.2 else 0.0
		warn.color = c3
	if visual_only or not rising or hit_cd > 0.0:
		return
	for victim in bodies:
		if global_position.distance_to(victim.global_position) <= radius:
			victim.call("take_damage", damage, hit_kind)
			hit_cd = 0.7
			Sfx.world("tick", global_position, 0.0, 0.9)
			return


func _explode(player: Node) -> void:
	spent = true
	player.call("take_damage", damage, hit_kind)
	var flash := Color(0.95, 0.55, 0.25)
	if kind == "valve":
		flash = Color(0.45, 0.95, 0.5)
	elif kind == "glass":
		flash = Color(0.7, 0.5, 1.0)
	elif kind == "bone":
		flash = Color(0.9, 0.82, 0.6)
	Vfx.burst(get_tree().current_scene, global_position, flash)
	Vfx.pulse(get_tree().current_scene, global_position, flash, 0.4)
	Sfx.world("slam", global_position, 2.0, 1.25)
	if body:
		body.visible = false
	if warn:
		warn.visible = false
	queue_free()


func _ngon(n: int, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var ang: float = TAU * float(i) / float(n)
		pts.append(Vector2.from_angle(ang) * radius)
	return pts
