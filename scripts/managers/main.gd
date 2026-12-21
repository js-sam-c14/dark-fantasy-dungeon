extends Node2D

@onready var player: Player = $Player
@onready var hud: GameHUD = $HUD
@onready var dungeon: DungeonGenerator = $DungeonGenerator

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var audio := Sfx.new()
	add_child(audio)
	randomize()
	player.add_to_group("player")
	hud.add_to_group("hud")
	dungeon.add_to_group("dungeon")
	hud.setup(player)
	dungeon.setup(player, hud)
	dungeon.depth = 0
	dungeon.enter_lobby()
	hud.show_title()
