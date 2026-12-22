extends RefCounted
class_name Campaign

const SLOT_COUNT := 3
const INDEX_PATH := "user://saves.cfg"
const LEGACY_PATH := "user://campaign.cfg"
static var active := 0
static var booted := false


static func boot() -> void:
	if booted:
		return
	booted = true
	var cfg := ConfigFile.new()
	if cfg.load(INDEX_PATH) == OK:
		active = clampi(int(cfg.get_value("meta", "active", 0)), 0, SLOT_COUNT - 1)
		return
	active = 0
	var legacy := ProjectSettings.globalize_path(LEGACY_PATH)
	var first := ProjectSettings.globalize_path(slot_path(0))
	if FileAccess.file_exists(LEGACY_PATH) and not FileAccess.file_exists(slot_path(0)):
		DirAccess.copy_absolute(legacy, first)
	_write_index()


static func slot_path(slot: int) -> String:
	return "user://campaign_%d.cfg" % clampi(slot, 0, SLOT_COUNT - 1)


static func current_path() -> String:
	boot()
	return slot_path(active)


static func set_active(slot: int) -> void:
	boot()
	active = clampi(slot, 0, SLOT_COUNT - 1)
	_write_index()


static func _write_index() -> void:
	var cfg := ConfigFile.new()
	cfg.load(INDEX_PATH)
	cfg.set_value("meta", "active", active)
	cfg.save(INDEX_PATH)


static func save_run(dungeon, player: Player) -> void:
	if dungeon == null:
		return
	boot()
	var cfg := ConfigFile.new()
	var path := current_path()
	cfg.load(path)
	var world_n: int = int(dungeon.world_index)
	var unlocked_n: int = int(dungeon.unlocked)
	var depth_n: int = int(dungeon.depth)
	var open_n: bool = bool(dungeon.run_open)
	var cleared_src: Array = dungeon.cleared
	var finale_open_n: bool = bool(dungeon.finale_open)
	var finale_done_n: bool = bool(dungeon.finale_done)
	if dungeon.has_method("campaign_for_save"):
		var snap: Dictionary = dungeon.campaign_for_save()
		if not snap.is_empty():
			world_n = int(snap.get("world", world_n))
			unlocked_n = int(snap.get("unlocked", unlocked_n))
			depth_n = int(snap.get("depth", depth_n))
			open_n = bool(snap.get("open", open_n))
			var held: Variant = snap.get("cleared", [])
			if held is Array:
				cleared_src = held
			finale_open_n = bool(snap.get("finale_open", finale_open_n))
			finale_done_n = bool(snap.get("finale_done", finale_done_n))
	cfg.set_value("run", "world", world_n)
	cfg.set_value("run", "unlocked", unlocked_n)
	cfg.set_value("run", "depth", depth_n)
	cfg.set_value("run", "open", 1 if open_n else 0)
	cfg.set_value("run", "finale_open", 1 if finale_open_n else 0)
	cfg.set_value("run", "finale_done", 1 if finale_done_n else 0)
	var flags := PackedByteArray()
	for i in 4:
		var bit := 0
		if i < cleared_src.size() and bool(cleared_src[i]):
			bit = 1
		flags.append(bit)
	cfg.set_value("run", "cleared", flags)
	if player:
		cfg.set_value("run", "kit", JSON.stringify(player.export_kit()))
	var held_card := ""
	var offer := ""
	var card_then := 0
	if dungeon.get("card_id") != null:
		held_card = str(dungeon.card_id)
	if bool(dungeon.get("pending_cards")) and dungeon.get("offered") is Array:
		var parts: Array = dungeon.offered
		var bits: PackedStringArray = PackedStringArray()
		for bit in parts:
			bits.append(str(bit))
		offer = ",".join(bits)
	if bool(dungeon.get("cards_then_worlds")):
		card_then = 1
	cfg.set_value("run", "card", held_card)
	cfg.set_value("run", "card_offer", offer)
	cfg.set_value("run", "card_then", card_then)
	cfg.save(path)


static func save_kit(player: Player) -> void:
	if player == null:
		return
	boot()
	var cfg := ConfigFile.new()
	var path := current_path()
	if cfg.load(path) != OK:
		return
	cfg.set_value("run", "kit", JSON.stringify(player.export_kit()))
	cfg.save(path)


static func load_run() -> Dictionary:
	boot()
	return _read_path(current_path())


static func peek(slot: int) -> Dictionary:
	boot()
	var loaded := _read_path(slot_path(slot))
	if not bool(loaded.get("ok", false)):
		return {"empty": true, "text": "Empty\nA new campaign"}
	var names: Array[String] = ["Crypt", "Tombs", "Basements", "Pit"]
	var world_i: int = clampi(int(loaded.get("world", 0)), 0, 3)
	var depth_n: int = int(loaded.get("depth", 0))
	var kit: Dictionary = loaded.get("kit", {})
	var gems: int = int(kit.get("diamonds", 0))
	var place := names[world_i]
	var line := "%s · hall" % place
	if bool(loaded.get("finale_done", false)):
		line = "%s · Heart stilled" % place
	elif depth_n > 0:
		line = "%s · next level %d" % [place, depth_n + 1]
	return {"empty": false, "text": "%s\n%d diamonds" % [line, gems]}


static func wipe() -> void:
	boot()
	_remove(current_path())


static func wipe_slot(slot: int) -> void:
	boot()
	_remove(slot_path(slot))


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func _read_path(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var cleared: Array[bool] = [false, false, false, false]
	var raw: Variant = cfg.get_value("run", "cleared", PackedByteArray())
	if raw is PackedByteArray:
		var flags: PackedByteArray = raw
		for i in mini(4, flags.size()):
			cleared[i] = int(flags[i]) != 0
	return {
		"ok": true,
		"world": int(cfg.get_value("run", "world", 0)),
		"unlocked": int(cfg.get_value("run", "unlocked", 0)),
		"depth": int(cfg.get_value("run", "depth", 0)),
		"open": int(cfg.get_value("run", "open", 1)) != 0,
		"finale_open": int(cfg.get_value("run", "finale_open", 0)) != 0,
		"finale_done": int(cfg.get_value("run", "finale_done", 0)) != 0,
		"cleared": cleared,
		"kit": _kit_from(str(cfg.get_value("run", "kit", ""))),
		"card": str(cfg.get_value("run", "card", "")),
		"card_offer": str(cfg.get_value("run", "card_offer", "")),
		"card_then": int(cfg.get_value("run", "card_then", 0)) != 0,
	}


static func _kit_from(raw: String) -> Dictionary:
	if raw == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
