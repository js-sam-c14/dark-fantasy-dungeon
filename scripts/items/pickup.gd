extends Node2D
class_name WorldPickup

var kind := "weapon"
var data: Dictionary = {}
var sprite: Sprite2D
var bob := 0.0
var silenced := false

static func spawn(parent: Node, pos: Vector2, item_kind: String, item_data: Dictionary) -> WorldPickup:
	if parent == null:
		return null
	var pickup := WorldPickup.new()
	pickup.kind = item_kind
	pickup.data = item_data.duplicate(true)
	parent.add_child(pickup)
	pickup.global_position = pos
	return pickup


func _ready() -> void:
	add_to_group("interactable")
	sprite = Sprite2D.new()
	add_child(sprite)
	_refresh_visual()
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * float(i) / 10.0
		pts.append(Vector2(cos(a) * 12.0, sin(a) * 5.0 + 10.0))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.4)
	shadow.z_index = -1
	add_child(shadow)


func _refresh_visual() -> void:
	var tint := ItemDB.rarity_color(str(data.get("rarity", "common")))
	if kind == "talisman":
		sprite.texture = Art.talisman_texture(str(data.get("effect", "damage")), tint)
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2.ONE * (40.0 / 48.0)
		sprite.modulate = Color.WHITE
		return
	if kind == "armor":
		sprite.texture = Art.armor_texture(str(data.get("slot", "helm")), tint)
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2.ONE * (40.0 / 48.0)
		sprite.modulate = Color.WHITE
		return
	var key := str(data.get("icon", "sword"))
	Art.apply_weapon(sprite, key, 40.0, tint)


func _process(delta: float) -> void:
	if silenced:
		return
	bob += delta
	if sprite:
		sprite.position.y = sin(bob * 3.0) * 3.0
	if kind == "consumable":
		var player := get_tree().get_first_node_in_group("player")
		if player and not player.dead and global_position.distance_to(player.global_position) < 34.0:
			player.receive_reward({"kind": "consumable", "rarity": data.get("rarity", "common"), "item": data})
			queue_free()


func can_interact() -> bool:
	return not silenced and kind != "consumable"


func prompt_text() -> String:
	return "Take " + str(data.get("name", "Item"))


func interact(player) -> void:
	if silenced:
		return
	var displaced = null
	if kind == "weapon":
		displaced = player.equip_weapon(data)
	elif kind == "talisman":
		displaced = player.equip_talisman(data)
	elif kind == "armor":
		displaced = player.equip_armor(data)
	else:
		player.receive_reward({"kind": kind, "rarity": data.get("rarity", "common"), "item": data})
		queue_free()
		return
	Sfx.world("pickup", global_position, -2.0, randf_range(0.96, 1.06))
	if displaced == null:
		queue_free()
		return
	data = displaced
	kind = _kind_of(displaced)
	_refresh_visual()


func _kind_of(item: Dictionary) -> String:
	if item.has("attack"):
		return "weapon"
	var slot := str(item.get("slot", ""))
	if slot == "helm" or slot == "chest":
		return "armor"
	return "talisman"


func silence() -> void:
	silenced = true
