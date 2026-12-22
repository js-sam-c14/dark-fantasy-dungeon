extends RefCounted
class_name Campaign

const PATH := "user://campaign.cfg"


static func save_run(dungeon, player: Player) -> void:
	if dungeon == null:
		return
	var cfg := ConfigFile.new()
	cfg.load(PATH)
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
	cfg.save(PATH)


static func save_kit(player: Player) -> void:
	if player == null:
		return
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	cfg.set_value("run", "kit", JSON.stringify(player.export_kit()))
	cfg.save(PATH)


static func load_run() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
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
	}


static func wipe() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


static func _kit_from(raw: String) -> Dictionary:
	if raw == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
