extends Node2D

@onready var player: Player = $Player
@onready var hud: GameHUD = $HUD
@onready var dungeon: DungeonGenerator = $DungeonGenerator

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var audio := Sfx.new()
	add_child(audio)
	var coop := preload("res://scripts/net/coop.gd").new()
	coop.name = "Coop"
	add_child(coop)
	randomize()
	player.add_to_group("player")
	hud.add_to_group("hud")
	dungeon.add_to_group("dungeon")
	hud.setup(player)
	dungeon.setup(player, hud)
	var save := Campaign.load_run()
	if bool(save.get("ok", false)):
		dungeon.apply_campaign(save)
		var kit: Variant = save.get("kit", {})
		if kit is Dictionary and not (kit as Dictionary).is_empty():
			player.import_kit(kit)
	else:
		dungeon.depth = 0
		dungeon.sync_world()
	dungeon.enter_lobby()
	hud.show_title()
