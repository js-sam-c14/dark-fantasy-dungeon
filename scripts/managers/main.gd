extends Node2D

@onready var player: Player = $Player
@onready var hud: GameHUD = $HUD
@onready var dungeon: DungeonGenerator = $DungeonGenerator

func _ready() -> void:
	var audio := Sfx.new()
	add_child(audio)
	randomize()
	player.add_to_group("player")
	hud.add_to_group("hud")
	dungeon.add_to_group("dungeon")
	hud.setup(player)
	dungeon.setup(player, hud)
	dungeon.generate(1)
	hud.show_title()
