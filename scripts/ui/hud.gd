extends CanvasLayer
class_name GameHUD

var player: Player
var health_bar: ProgressBar
var spirit_bar: ProgressBar
var health_label: Label
var spirit_label: Label
var depth_label: Label
var talisman_label: Label
var prompt_label: Label
var weapon_name: Label
var consumable_icon: TextureRect
var consumable_label: Label
var toast_label: Label
var boss_box: Control
var boss_bar: ProgressBar
var boss_title: Label
var boss_target := 0.0
var hp_target := 100.0
var sp_target := 100.0
var toast_time := 0.0
var pain: ColorRect
var slot_panels: Array = []
var slot_icons: Array = []
var slot_nums: Array = []
var chest_root: Panel
var chest_buttons: Array = []
var pending_chest = null
var pause_root: Panel
var death_root: Panel
var death_floor: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()


func setup(p: Player) -> void:
	player = p
	player.health_changed.connect(_on_health)
	player.spirit_changed.connect(_on_spirit)
	player.inventory_changed.connect(_refresh_inventory)
	player.died.connect(_on_died)
	player.hurt.connect(_on_hurt)
	player.interact_prompt.connect(_on_prompt)
	_on_health(player.health, player.max_health)
	_on_spirit(player.spirit, player.max_spirit)
	_refresh_inventory()


func _build() -> void:
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.color = Color.WHITE
	var mat := ShaderMaterial.new()
	if ResourceLoader.exists("res://assets/shaders/vignette.gdshader"):
		mat.shader = load("res://assets/shaders/vignette.gdshader")
		vig.material = mat
	add_child(vig)

	pain = ColorRect.new()
	pain.set_anchors_preset(Control.PRESET_FULL_RECT)
	pain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pain.color = Color(0.55, 0.0, 0.0, 0.0)
	add_child(pain)

	health_bar = _bar(Color(0.62, 0.08, 0.1), Vector2(24, 22), Vector2(300, 22))
	spirit_bar = _bar(Color(0.22, 0.42, 0.86), Vector2(24, 52), Vector2(230, 16))
	health_label = _label(Vector2(32, 22), 14, Color(1, 0.92, 0.9))
	spirit_label = _label(Vector2(32, 50), 12, Color(0.85, 0.92, 1))
	depth_label = _label(Vector2(24, 78), 18, Color(0.9, 0.84, 0.7))
	depth_label.text = "DEPTH 1"
	talisman_label = _label(Vector2(24, 104), 14, Color(0.78, 0.7, 0.9))
	talisman_label.text = "No talisman"

	var slots := HBoxContainer.new()
	slots.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	slots.offset_left = -292
	slots.offset_top = -108
	slots.offset_right = -24
	slots.offset_bottom = -24
	slots.add_theme_constant_override("separation", 10)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slots)
	for i in 3:
		var panel := Panel.new()
		panel.custom_minimum_size = Vector2(82, 82)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots.add_child(panel)
		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 10
		icon.offset_top = 10
		icon.offset_right = -10
		icon.offset_bottom = -10
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		var num := Label.new()
		num.text = str(i + 1)
		num.position = Vector2(6, 2)
		num.add_theme_font_size_override("font_size", 13)
		num.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(num)
		slot_panels.append(panel)
		slot_icons.append(icon)
		slot_nums.append(num)
	weapon_name = _anchored_label(Control.PRESET_BOTTOM_RIGHT, Vector2(-292, -128), Vector2(-24, -108), 14)

	var cpanel := Panel.new()
	cpanel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	cpanel.offset_left = 24
	cpanel.offset_top = -92
	cpanel.offset_right = 200
	cpanel.offset_bottom = -24
	cpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cpanel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.9), Color(0.45, 0.36, 0.22), 2))
	add_child(cpanel)
	consumable_icon = TextureRect.new()
	consumable_icon.position = Vector2(8, 8)
	consumable_icon.custom_minimum_size = Vector2(48, 48)
	consumable_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	consumable_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	consumable_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cpanel.add_child(consumable_icon)
	consumable_label = Label.new()
	consumable_label.position = Vector2(62, 18)
	consumable_label.add_theme_font_size_override("font_size", 15)
	consumable_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	consumable_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	consumable_label.add_theme_constant_override("outline_size", 4)
	cpanel.add_child(consumable_label)

	prompt_label = _anchored_label(Control.PRESET_CENTER_BOTTOM, Vector2(-220, -150), Vector2(220, -120), 18)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	toast_label = _anchored_label(Control.PRESET_CENTER_TOP, Vector2(-260, 78), Vector2(260, 116), 20)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0

	boss_box = Control.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.offset_left = -240
	boss_box.offset_top = 16
	boss_box.offset_right = 240
	boss_box.offset_bottom = 62
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_box)
	boss_title = Label.new()
	boss_title.text = "Grave Warden"
	boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_title.offset_bottom = -22
	boss_title.add_theme_font_size_override("font_size", 16)
	boss_title.add_theme_color_override("font_color", Color(1, 0.82, 0.75))
	boss_title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	boss_title.add_theme_constant_override("outline_size", 4)
	boss_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_title)
	boss_bar = ProgressBar.new()
	boss_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	boss_bar.offset_top = -16
	boss_bar.offset_bottom = 0
	boss_bar.max_value = 100
	boss_bar.value = 100
	boss_bar.show_percentage = false
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_bar(boss_bar, Color(0.72, 0.08, 0.1))
	boss_box.add_child(boss_bar)

	_build_chest()
	_build_pause()
	_build_death()


func _bar(fill: Color, pos: Vector2, sz: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = sz
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_bar(bar, fill)
	add_child(bar)
	return bar


func _style_bar(bar: ProgressBar, fill: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.03, 0.04, 0.92)
	bg.border_color = Color(0.55, 0.42, 0.24)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(4)
	return sb


func _label(pos: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _anchored_label(preset: int, off_a: Vector2, off_b: Vector2, size: int) -> Label:
	var label := Label.new()
	label.set_anchors_preset(preset)
	label.offset_left = off_a.x
	label.offset_top = off_a.y
	label.offset_right = off_b.x
	label.offset_bottom = off_b.y
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _build_chest() -> void:
	chest_root = Panel.new()
	chest_root.set_anchors_preset(Control.PRESET_CENTER)
	chest_root.offset_left = -320
	chest_root.offset_top = -150
	chest_root.offset_right = 320
	chest_root.offset_bottom = 150
	chest_root.visible = false
	chest_root.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.96), Color(0.72, 0.58, 0.28), 2))
	add_child(chest_root)
	var title := Label.new()
	title.text = "Choose one reward"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 16)
	title.size = Vector2(640, 32)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	chest_root.add_child(title)
	for i in 2:
		var button := Button.new()
		button.position = Vector2(30 + i * 300, 64)
		button.custom_minimum_size = Vector2(270, 160)
		button.pressed.connect(_pick_reward.bind(i))
		chest_root.add_child(button)
		chest_buttons.append(button)


func _build_pause() -> void:
	pause_root = Panel.new()
	pause_root.set_anchors_preset(Control.PRESET_CENTER)
	pause_root.offset_left = -160
	pause_root.offset_top = -110
	pause_root.offset_right = 160
	pause_root.offset_bottom = 110
	pause_root.visible = false
	pause_root.add_theme_stylebox_override("panel", _box(Color(0.04, 0.04, 0.06, 0.95), Color(0.5, 0.42, 0.28), 2))
	add_child(pause_root)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 18)
	title.size = Vector2(320, 36)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	pause_root.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.position = Vector2(70, 70)
	resume.custom_minimum_size = Vector2(180, 36)
	resume.pressed.connect(_resume)
	pause_root.add_child(resume)
	var restart := Button.new()
	restart.text = "New run"
	restart.position = Vector2(70, 116)
	restart.custom_minimum_size = Vector2(180, 36)
	restart.pressed.connect(_restart)
	pause_root.add_child(restart)


func _build_death() -> void:
	death_root = Panel.new()
	death_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_root.visible = false
	death_root.add_theme_stylebox_override("panel", _box(Color(0.02, 0.0, 0.0, 0.82), Color(0, 0, 0, 0), 0))
	add_child(death_root)
	var title := Label.new()
	title.text = "YOU DIED"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -200
	title.offset_top = -80
	title.offset_right = 200
	title.offset_bottom = -20
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.75, 0.08, 0.08))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 8)
	death_root.add_child(title)
	death_floor = Label.new()
	death_floor.set_anchors_preset(Control.PRESET_CENTER)
	death_floor.offset_left = -200
	death_floor.offset_top = -10
	death_floor.offset_right = 200
	death_floor.offset_bottom = 30
	death_floor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_floor.add_theme_font_size_override("font_size", 20)
	death_floor.add_theme_color_override("font_color", Color(0.9, 0.82, 0.75))
	death_root.add_child(death_floor)
	var again := Button.new()
	again.text = "New run"
	again.set_anchors_preset(Control.PRESET_CENTER)
	again.offset_left = -80
	again.offset_top = 50
	again.offset_right = 80
	again.offset_bottom = 92
	again.pressed.connect(_restart)
	death_root.add_child(again)


func _process(delta: float) -> void:
	if health_bar:
		health_bar.value = lerpf(health_bar.value, hp_target, 1.0 - exp(-8.0 * delta))
	if spirit_bar:
		spirit_bar.value = lerpf(spirit_bar.value, sp_target, 1.0 - exp(-8.0 * delta))
	if boss_bar:
		boss_bar.value = lerpf(boss_bar.value, boss_target, 1.0 - exp(-7.0 * delta))
	if toast_time > 0.0:
		toast_time -= delta
		toast_label.modulate.a = 1.0 if toast_time > 0.4 else toast_time / 0.4
	if pain and pain.color.a > 0.0:
		var c := pain.color
		c.a = move_toward(c.a, 0.0, delta * 0.7)
		pain.color = c


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if death_root and death_root.visible:
		return
	if chest_root and chest_root.visible:
		return
	var pausing := not get_tree().paused
	get_tree().paused = pausing
	pause_root.visible = pausing
	get_viewport().set_input_as_handled()


func _on_health(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	hp_target = current
	health_label.text = "%d / %d" % [int(current), int(maximum)]


func _on_spirit(current: float, maximum: float) -> void:
	spirit_bar.max_value = maximum
	sp_target = current
	spirit_label.text = "%d / %d" % [int(current), int(maximum)]


func _on_prompt(text: String) -> void:
	prompt_label.text = text


func _on_hurt() -> void:
	var c := pain.color
	c.a = 0.32
	pain.color = c


func _on_died() -> void:
	var reached := 1
	var dungeon := get_tree().get_first_node_in_group("dungeon")
	if dungeon:
		reached = dungeon.depth
	death_floor.text = "You reached depth %d" % reached
	death_root.visible = true
	pause_root.visible = false
	chest_root.visible = false
	get_tree().paused = true


func _refresh_inventory() -> void:
	if player == null:
		return
	for i in 3:
		var panel: Panel = slot_panels[i]
		var icon: TextureRect = slot_icons[i]
		var w = player.weapons[i]
		var selected := i == player.current_weapon_slot
		var rarity := "common"
		if w != null:
			rarity = str(w.get("rarity", "common"))
			var path := ItemDB.icon_path(str(w.get("icon", "sword")))
			icon.texture = load(path) if ResourceLoader.exists(path) else null
			icon.modulate = ItemDB.rarity_color(rarity)
		else:
			icon.texture = null
		var border := ItemDB.rarity_color(rarity) if w != null else Color(0.28, 0.26, 0.24)
		if selected:
			border = border.lightened(0.25)
		panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.92), border, 3 if selected else 2))
	var current = player._weapon()
	weapon_name.text = str(current.get("name", "Empty slot"))
	var item_id := player.selected_item
	var count := int(player.consumables.get(item_id, 0))
	var icon_key := "stim" if item_id == "stimpack" else "vial"
	var ipath := ItemDB.icon_path(icon_key)
	consumable_icon.texture = load(ipath) if ResourceLoader.exists(ipath) else null
	var pretty := "Stimpack" if item_id == "stimpack" else "Spirit Vial"
	consumable_label.text = "Q  %s\nx%d" % [pretty, count]
	var active = player.talismans[player.active_talisman]
	var backup = player.talismans[1 - player.active_talisman]
	var a := str(active.get("name", "None")) if active != null else "None"
	var b := str(backup.get("name", "None")) if backup != null else "None"
	talisman_label.text = "Talisman  %s\nBackup  %s    T swap" % [a, b]


func set_depth(value: int) -> void:
	depth_label.text = "DEPTH %d" % value


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_time = 2.6


func set_boss_name(value: String) -> void:
	boss_title.text = value


func on_boss_health(current: float, maximum: float) -> void:
	boss_bar.max_value = maximum
	boss_target = current


func reveal_boss(show: bool) -> void:
	if death_root and death_root.visible:
		show = false
	boss_box.visible = show


func open_chest(chest, rewards: Array) -> void:
	if get_tree().paused or rewards.size() < 2:
		return
	pending_chest = chest
	for i in 2:
		var reward: Dictionary = rewards[i]
		var button: Button = chest_buttons[i]
		button.text = ItemDB.describe(reward)
		button.add_theme_color_override("font_color", ItemDB.rarity_color(str(reward.get("rarity", "common"))))
	chest_root.visible = true
	get_tree().paused = true


func _pick_reward(index: int) -> void:
	if pending_chest and is_instance_valid(pending_chest):
		pending_chest.resolve(index)
	pending_chest = null
	chest_root.visible = false
	if death_root == null or not death_root.visible:
		get_tree().paused = false


func _resume() -> void:
	get_tree().paused = false
	pause_root.visible = false


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
