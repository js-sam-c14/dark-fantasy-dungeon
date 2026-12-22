extends RefCounted
class_name Campaign

const PATH := "user://campaign.cfg"


static func save_run(dungeon, player: Player) -> void:
	if dungeon == null:
		return
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("run", "world", int(dungeon.world_index))
	cfg.set_value("run", "unlocked", int(dungeon.unlocked))
	cfg.set_value("run", "depth", int(dungeon.depth))
	cfg.set_value("run", "open", 1 if bool(dungeon.run_open) else 0)
	var flags := PackedByteArray()
	for i in 4:
		var bit := 0
		if i < dungeon.cleared.size() and bool(dungeon.cleared[i]):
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
