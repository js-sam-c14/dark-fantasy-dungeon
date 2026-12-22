extends CanvasLayer
class_name GameHUD

var player: Player
var hp_bar: SoulBar
var sp_bar: SoulBar
var st_bar: SoulBar
var hp_label: Label
var sp_label: Label
var st_label: Label
var depth_label: Label
var goal_label: Label
var prompt_label: Label
var toast_label: Label
var boss_box: Control
var boss_bar: SoulBar
var boss_title: Label
var boss_target := 0.0
var boss_max := 100.0
var boss_shown := 100.0
var hp_target := 100.0
var sp_target := 100.0
var st_target := 100.0
var hp_max := 100.0
var sp_max := 100.0
var st_max := 100.0
var hp_shown := 100.0
var sp_shown := 100.0
var st_shown := 100.0
var toast_time := 0.0
var pain: ColorRect
var slot_panels: Array = []
var slot_icons: Array = []
var tali_panels: Array = []
var tali_icons: Array = []
var consumable_icon: TextureRect
var consumable_label: Label
var chest_root: Panel
var chest_buttons: Array = []
var pending_chest = null
var pause_root: Panel
var death_root: Control
var death_floor: Label
var death_title: Label
var death_rule: ColorRect
var title_root: Control
var inventory_root: Panel
var inv_weapon_panels: Array = []
var inv_weapon_icons: Array = []
var inv_weapon_names: Array = []
var inv_pips: Array = []
var inv_magic: Array = []
var inv_cost_labels: Array = []
var inv_cost_pips: Array = []
var inv_pierce_labels: Array = []
var inv_pierce_pips: Array = []
var inv_tali_panels: Array = []
var inv_tali_icons: Array = []
var inv_tali_names: Array = []
var stim_panel: Panel
var vial_panel: Panel
var stim_label: Label
var vial_label: Label
var gem_label: Label
var armor_panels: Array = []
var armor_icons: Array = []
var armor_labels: Array = []
var drag_label: Label
var drag_ghost: Panel
var drag_ghost_label: Label
var drag_from: Control
var drag_kind := ""
var drag_index := -1
var drag_flying := false
var mode := "play"
var return_mode := "play"
var controls_root: Control
var veil: ColorRect
var veil_mat: ShaderMaterial
var iris := 0.0
var iris_phase := ""
var iris_t := 0.0
var iris_out := 0.7
var iris_in := 0.9
var iris_mid: Callable = Callable()
var iris_done: Callable = Callable()
var shop_root: Panel
var shop_gems: Label
var shop_weapon_buttons: Array = []
var shop_armor_buttons: Array = []
var shop_hp_button: Button
var shop_sp_button: Button
var oath_root: Panel
var oath_buttons: Array = []
var world_root: Panel
var world_buttons: Array[Button] = []
var world_hint: Label
var world_announce := false
var guide_root: Panel
var confirm_root: Panel
var floor_map: FloorMap
var wares_root: Panel
var ware_buttons: Array = []
var ware_gems: Label
var sell_root: Panel
var sell_list: VBoxContainer
var sell_gems: Label
var settings_root: Panel
var online_root: Panel
var online_name: LineEdit
var online_password: LineEdit
var online_address: LineEdit
var online_port: LineEdit
var online_status: Label
var online_roster: Label
var online_label: Label
var gate_root: Control
var gate_count: Label
var gate_sub: Label
var spectate_root: ColorRect
var spectate_title: Label
var spectate_sub: Label
var spectate_banner: Label
var spectate_hold := 0.0
var ending_root: Control
var saves_root: Panel
var save_labels: Array = []
var save_play: Array = []
var save_erase: Array = []
var erase_arm := -1
var title_save: Label
var vol_sliders: Dictionary = {}
var card_root: Control
var card_hand: Control
var card_title: Label
var card_sub: Label
var card_note: Label
var card_faces: Array = []
var card_can_pick := false
var card_busy := false
var card_chip: Label
var held_card_id := ""
var banner: Label
var banner_time := 0.0
var boss_announced := false
var goal_was := ""
var taught := false
var pause_reset: Button
var pause_reset_arm := false
var ending_title: Label
var ending_body: Label
var ending_reset: Button
var ending_reset_arm := false

const STATS := ["sweep", "range", "strength", "speed"]
const STAT_NAMES := ["Sweep", "Range", "Strength", "Speed"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()


func setup(p: Player) -> void:
	player = p
	if not player.health_changed.is_connected(_on_health):
		player.health_changed.connect(_on_health)
		player.spirit_changed.connect(_on_spirit)
		player.stamina_changed.connect(_on_stamina)
		player.inventory_changed.connect(_refresh_inventory)
		player.died.connect(_on_died)
		player.hurt.connect(_on_hurt)
		player.interact_prompt.connect(_on_prompt)
		player.diamonds_changed.connect(_on_diamonds)
	_on_health(player.health, player.max_health)
	_on_spirit(player.spirit, player.max_spirit)
	_on_stamina(player.stamina, player.max_stamina)
	_on_diamonds(player.diamonds)
	_refresh_inventory()


func show_title() -> void:
	_set_mode("title")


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
	pain.color = Color(0.45, 0.0, 0.0, 0.0)
	add_child(pain)

	hp_bar = _soul(Color(0.5, 0.07, 0.09), Color(0.95, 0.38, 0.32), Vector2(22, 18), Vector2(220, 8))
	sp_bar = _soul(Color(0.12, 0.26, 0.58), Color(0.55, 0.78, 1.0), Vector2(22, 32), Vector2(176, 7))
	st_bar = _soul(Color(0.1, 0.38, 0.2), Color(0.58, 0.92, 0.48), Vector2(22, 45), Vector2(140, 7))
	hp_label = _label(Vector2(250, 14), 11, Color(0.95, 0.86, 0.84))
	sp_label = _label(Vector2(206, 28), 11, Color(0.8, 0.88, 1.0))
	st_label = _label(Vector2(170, 41), 11, Color(0.78, 0.95, 0.78))
	var gem_mark := Polygon2D.new()
	gem_mark.polygon = PackedVector2Array([
		Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0)
	])
	gem_mark.color = Color(0.72, 0.9, 1.0)
	gem_mark.position = Vector2(30, 66)
	add_child(gem_mark)
	gem_label = _label(Vector2(40, 56), 13, Color(0.78, 0.92, 1.0))
	gem_label.text = "0"
	online_label = _label(Vector2(22, 78), 12, Color(0.78, 0.86, 0.72))
	online_label.text = ""
	card_chip = _label(Vector2(22, 98), 12, Color(0.9, 0.78, 0.48))
	card_chip.text = ""
	card_chip.size = Vector2(280, 18)
	card_chip.clip_text = true
	card_chip.visible = false
	depth_label = _anchored_label(Control.PRESET_CENTER_TOP, Vector2(-180, 10), Vector2(180, 32), 15)
	depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	depth_label.add_theme_color_override("font_color", Color(0.72, 0.64, 0.5))
	depth_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.45))
	depth_label.add_theme_constant_override("outline_size", 2)
	depth_label.modulate = Color(1, 1, 1, 0.72)
	depth_label.text = "LEVEL 1"
	goal_label = _anchored_label(Control.PRESET_CENTER_TOP, Vector2(-220, 36), Vector2(220, 96), 13)
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.55))
	goal_label.visible = false
	banner = _anchored_label(Control.PRESET_CENTER, Vector2(-340, -40), Vector2(340, 24), 32)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", Color(0.95, 0.84, 0.62))
	banner.add_theme_constant_override("outline_size", 8)
	banner.modulate.a = 0.0
	banner.text = ""
	var depth_rule := ColorRect.new()
	depth_rule.set_anchors_preset(Control.PRESET_CENTER_TOP)
	depth_rule.offset_left = -28
	depth_rule.offset_top = 30
	depth_rule.offset_right = 28
	depth_rule.offset_bottom = 31
	depth_rule.color = Color(0.62, 0.5, 0.28, 0.35)
	depth_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(depth_rule)
	floor_map = FloorMap.new()
	floor_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	floor_map.offset_left = -206.0
	floor_map.offset_top = 12.0
	floor_map.offset_right = -12.0
	floor_map.offset_bottom = 156.0
	floor_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_map.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(floor_map)

	_build_hotbar()
	_build_consumable()
	prompt_label = _anchored_label(Control.PRESET_CENTER_BOTTOM, Vector2(-180, -36), Vector2(180, -12), 15)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label = _anchored_label(Control.PRESET_CENTER_BOTTOM, Vector2(-280, -96), Vector2(280, -54), 18)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	_build_boss()
	_build_chest()
	_build_pause()
	_build_online()
	_build_gate()
	_build_spectate()
	_build_death()
	_build_title()
	_build_controls()
	_build_inventory()
	_build_shop()
	_build_wares()
	_build_sell()
	_build_oath()
	_build_worlds()
	_build_guide()
	_build_confirm()
	_build_settings()
	_build_ending()
	_build_saves()
	_build_cards()
	_build_veil()


func _soul(fill: Color, hi: Color, pos: Vector2, sz: Vector2) -> SoulBar:
	var bar := SoulBar.new()
	bar.fill = fill
	bar.hi = hi
	bar.position = pos
	bar.size = sz
	bar.custom_minimum_size = sz
	add_child(bar)
	return bar


func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.42, 0.3, 0.08, 0.45)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _trim(panel: Control) -> void:
	var gold := Color(0.9, 0.74, 0.38, 0.95)
	_corner(panel, Control.PRESET_TOP_LEFT, 8.0, 8.0, 18.0, 14.0, gold)
	_corner(panel, Control.PRESET_TOP_RIGHT, -8.0, 8.0, -18.0, 14.0, gold)
	_corner(panel, Control.PRESET_BOTTOM_LEFT, 8.0, -8.0, 18.0, -14.0, gold)
	_corner(panel, Control.PRESET_BOTTOM_RIGHT, -8.0, -8.0, -18.0, -14.0, gold)


func _corner(panel: Control, preset: Control.LayoutPreset, ax: float, ay: float, bx: float, by: float, color: Color) -> void:
	var h := ColorRect.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.color = color
	h.set_anchors_preset(preset)
	h.offset_left = minf(ax, bx)
	h.offset_right = maxf(ax, bx)
	h.offset_top = ay - 1.0
	h.offset_bottom = ay + 1.0
	panel.add_child(h)
	var v := ColorRect.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.color = color
	v.set_anchors_preset(preset)
	v.offset_left = ax - 1.0
	v.offset_right = ax + 1.0
	v.offset_top = minf(ay, by)
	v.offset_bottom = maxf(ay, by)
	panel.add_child(v)


func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(Color(0.1, 0.09, 0.12), Color(0.55, 0.44, 0.26), 1))
	button.add_theme_stylebox_override("hover", _box(Color(0.18, 0.14, 0.16), Color(0.82, 0.68, 0.38), 1))
	button.add_theme_stylebox_override("pressed", _box(Color(0.08, 0.07, 0.09), Color(0.7, 0.56, 0.3), 1))
	button.add_theme_stylebox_override("disabled", _box(Color(0.07, 0.06, 0.07), Color(0.28, 0.26, 0.24), 1))
	button.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82))
	button.add_theme_color_override("font_hover_color", Color(1, 0.96, 0.88))
	button.add_theme_color_override("font_disabled_color", Color(0.5, 0.48, 0.46))


func _label(pos: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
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
	label.add_theme_color_override("font_color", Color(0.93, 0.88, 0.78))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _build_hotbar() -> void:
	var slots := HBoxContainer.new()
	slots.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	slots.offset_left = -230
	slots.offset_top = -78
	slots.offset_right = -18
	slots.offset_bottom = -16
	slots.add_theme_constant_override("separation", 8)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slots)
	for i in 3:
		var panel := Panel.new()
		panel.custom_minimum_size = Vector2(64, 64)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots.add_child(panel)
		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 8
		icon.offset_top = 8
		icon.offset_right = -8
		icon.offset_bottom = -8
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		var num := Label.new()
		num.text = str(i + 1)
		num.position = Vector2(4, 0)
		num.add_theme_font_size_override("font_size", 11)
		num.add_theme_color_override("font_color", Color(0.9, 0.84, 0.7))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(num)
		slot_panels.append(panel)
		slot_icons.append(icon)
	var tali := Control.new()
	tali.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tali.offset_left = -230
	tali.offset_top = -162
	tali.offset_right = -18
	tali.offset_bottom = -84
	tali.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tali)
	var big := _icon_panel(Vector2(0, 8), Vector2(70, 70))
	var small := _icon_panel(Vector2(112, 28), Vector2(44, 44))
	tali.add_child(big)
	tali.add_child(small)
	_mini(big, "T")
	_mini(small, "")
	tali_panels = [big, small]
	tali_icons = [big.get_child(0), small.get_child(0)]


func _icon_panel(pos: Vector2, sz: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.custom_minimum_size = sz
	panel.size = sz
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 6
	icon.offset_top = 6
	icon.offset_right = -6
	icon.offset_bottom = -6
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)
	return panel


func _mini(panel: Control, text: String) -> void:
	var num := Label.new()
	num.text = text
	num.position = Vector2(4, 0)
	num.add_theme_font_size_override("font_size", 11)
	num.add_theme_color_override("font_color", Color(0.9, 0.84, 0.7))
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(num)


func _build_consumable() -> void:
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 18
	panel.offset_top = -70
	panel.offset_right = 168
	panel.offset_bottom = -16
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.9), Color(0.42, 0.34, 0.22), 1))
	add_child(panel)
	consumable_icon = TextureRect.new()
	consumable_icon.position = Vector2(8, 6)
	consumable_icon.custom_minimum_size = Vector2(36, 36)
	consumable_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	consumable_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	consumable_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(consumable_icon)
	consumable_label = Label.new()
	consumable_label.position = Vector2(50, 14)
	consumable_label.add_theme_font_size_override("font_size", 14)
	consumable_label.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82))
	consumable_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(consumable_label)


func _build_boss() -> void:
	boss_box = Control.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.offset_left = -180
	boss_box.offset_top = 108
	boss_box.offset_right = 180
	boss_box.offset_bottom = 150
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_box)
	boss_title = Label.new()
	boss_title.text = "Grave Warden"
	boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	boss_title.offset_bottom = 18
	boss_title.add_theme_font_size_override("font_size", 13)
	boss_title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.7))
	boss_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_title)
	boss_bar = SoulBar.new()
	boss_bar.fill = Color(0.55, 0.08, 0.1)
	boss_bar.hi = Color(1.0, 0.4, 0.32)
	boss_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	boss_bar.offset_top = -8
	boss_bar.offset_bottom = 0
	boss_box.add_child(boss_bar)


func _build_chest() -> void:
	chest_root = Panel.new()
	chest_root.set_anchors_preset(Control.PRESET_CENTER)
	chest_root.offset_left = -450
	chest_root.offset_top = -150
	chest_root.offset_right = 450
	chest_root.offset_bottom = 160
	chest_root.visible = false
	chest_root.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.97), Color(0.82, 0.66, 0.32), 2))
	add_child(chest_root)
	var title := Label.new()
	title.text = "Choose one"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 14)
	title.size = Vector2(900, 28)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
	chest_root.add_child(title)
	for i in 3:
		var button := Button.new()
		button.position = Vector2(18 + i * 294, 52)
		button.custom_minimum_size = Vector2(276, 168)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_pick_reward.bind(i))
		_style_button(button)
		chest_root.add_child(button)
		chest_buttons.append(button)
	_trim(chest_root)


func _menu_panel(wide: float, tall: float) -> Panel:
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -wide * 0.5
	panel.offset_top = -tall * 0.5
	panel.offset_right = wide * 0.5
	panel.offset_bottom = tall * 0.5
	panel.add_theme_stylebox_override("panel", _box(Color(0.04, 0.035, 0.05, 0.96), Color(0.82, 0.66, 0.32), 2))
	panel.visible = false
	add_child(panel)
	return panel


func _build_pause() -> void:
	pause_root = _menu_panel(580, 340)
	var title := _center_title(pause_root, "Paused", 22, 16)
	title.size = Vector2(580, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body := Label.new()
	body.text = "The dark holds."
	body.position = Vector2(0, 48)
	body.size = Vector2(580, 22)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_root.add_child(body)
	var resume := _menu_button(pause_root, "Resume", Vector2(160, 78), _resume)
	resume.custom_minimum_size = Vector2(260, 42)
	resume.add_theme_font_size_override("font_size", 18)
	resume.add_theme_stylebox_override("normal", _box(Color(0.16, 0.11, 0.07), Color(0.9, 0.74, 0.38), 2))
	var labels: Array[String] = ["Saves", "Worlds", "Guide", "Controls", "Settings", "Online"]
	var calls: Array[Callable] = [_open_saves, _open_worlds_from_here, _open_guide, _open_controls, _open_settings, _open_online]
	for i in labels.size():
		var button := _menu_button(pause_root, labels[i], Vector2(24 + (i % 3) * 184, 136 + int(i / 3.0) * 46), calls[i])
		button.custom_minimum_size = Vector2(172, 36)
	pause_reset = _menu_button(pause_root, "Reset world", Vector2(24, 244), _reset_world)
	pause_reset.custom_minimum_size = Vector2(260, 36)
	var quit := _menu_button(pause_root, "Quit", Vector2(296, 244), _quit_game)
	quit.custom_minimum_size = Vector2(260, 36)
	_trim(pause_root)


func _build_online() -> void:
	online_root = _menu_panel(560, 560)
	var title := Label.new()
	title.text = "ONLINE"
	title.position = Vector2(0, 16)
	title.size = Vector2(560, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.55))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_root.add_child(title)
	var note := Label.new()
	note.text = "Your user name is only what friends see.\nIt does not have to match the host.\nOnly the password has to match."
	note.position = Vector2(40, 52)
	note.size = Vector2(480, 72)
	note.custom_minimum_size = Vector2(480, 72)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.clip_text = true
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_root.add_child(note)
	online_root.clip_contents = true
	online_name = _online_edit("User name", Vector2(28, 136))
	online_password = _online_edit("Server password", Vector2(28, 184))
	online_name.text = "Adventurer"
	online_name.placeholder_text = "friends see this. it is not checked"
	online_password.placeholder_text = "this is the only thing that must match"
	_menu_button(online_root, "Host server", Vector2(28, 228), _host_online)
	_menu_button(online_root, "Join server", Vector2(220, 228), _join_online)
	_menu_button(online_root, "Copy", Vector2(28, 276), _copy_server_line)
	online_status = Label.new()
	online_status.position = Vector2(40, 332)
	online_status.size = Vector2(480, 64)
	online_status.custom_minimum_size = Vector2(480, 64)
	online_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	online_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	online_status.clip_text = true
	online_status.add_theme_font_size_override("font_size", 13)
	online_status.add_theme_color_override("font_color", Color(0.9, 0.82, 0.62))
	online_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_root.add_child(online_status)
	online_roster = Label.new()
	online_roster.position = Vector2(40, 400)
	online_roster.size = Vector2(480, 80)
	online_roster.custom_minimum_size = Vector2(480, 80)
	online_roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	online_roster.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	online_roster.clip_text = true
	online_roster.add_theme_font_size_override("font_size", 14)
	online_roster.add_theme_color_override("font_color", Color(0.82, 0.86, 0.78))
	online_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_root.add_child(online_roster)
	_menu_button(online_root, "Leave", Vector2(28, 492), _leave_online)
	_menu_button(online_root, "Back", Vector2(220, 492), _close_online)
	_trim(online_root)


func _online_edit(caption: String, at: Vector2) -> LineEdit:
	var lab := Label.new()
	lab.text = caption
	lab.position = at
	lab.size = Vector2(140, 36)
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color(0.8, 0.74, 0.62))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_root.add_child(lab)
	var edit := LineEdit.new()
	edit.position = at + Vector2(148, 0)
	edit.size = Vector2(348, 36)
	edit.custom_minimum_size = Vector2(348, 36)
	edit.add_theme_font_size_override("font_size", 14)
	edit.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82))
	edit.add_theme_stylebox_override("normal", _box(Color(0.08, 0.07, 0.09), Color(0.55, 0.44, 0.26), 1))
	edit.add_theme_stylebox_override("focus", _box(Color(0.1, 0.09, 0.08), Color(0.82, 0.66, 0.32), 1))
	online_root.add_child(edit)
	return edit


func _open_online() -> void:
	if mode != "online":
		return_mode = mode
	if online_name and online_name.text.strip_edges() == "":
		online_name.text = "Adventurer"
	refresh_online()
	_set_mode("online")


func _close_online() -> void:
	var back := return_mode
	if _coop_live() or back == "" or back == "online":
		back = "play"
	_set_mode(back)


func _host_online() -> void:
	var coop = _coop()
	if coop == null or online_password == null:
		return
	var err := str(coop.host_game(24567, online_name.text, online_password.text))
	refresh_online()
	if err != "":
		toast(err)
		return
	toast("Server open. Send your friends the password.")


func _join_online() -> void:
	var coop = _coop()
	if coop == null or online_password == null:
		return
	var err := str(coop.begin_join(online_password.text, online_name.text))
	refresh_online()
	if err != "":
		toast(err)


func _copy_server_line() -> void:
	var coop = _coop()
	var line := ""
	if coop:
		line = str(coop.get("share_line"))
	if line == "":
		toast("Host a server first.")
		return
	DisplayServer.clipboard_set(line)
	toast("Copied. Send that to your friends.")


func _leave_online() -> void:
	var coop = _coop()
	if coop and coop.has_method("leave_session"):
		coop.leave_session()
	refresh_online()


func refresh_online() -> void:
	var coop = _coop()
	var text := "Not connected"
	var roster := "No one else is here."
	var corner := ""
	if coop:
		text = str(coop.get("status_text"))
		if coop.has_method("roster_lines"):
			roster = str(coop.roster_lines())
		if bool(coop.get("hosting")):
			corner = "Server · %d/3" % maxi(1, book_count(coop))
		elif bool(coop.get("active")):
			corner = "Online · %d/3" % maxi(1, book_count(coop))
	if online_status:
		online_status.text = text
	if online_roster:
		online_roster.text = roster
	if online_label:
		online_label.text = corner


func book_count(coop) -> int:
	var book: Variant = coop.get("names")
	if book is Dictionary:
		return (book as Dictionary).size()
	return 1


func _coop():
	return get_tree().get_first_node_in_group("coop")


func _coop_live() -> bool:
	var coop = _coop()
	return coop != null and bool(coop.get("active"))


func _build_gate() -> void:
	gate_root = ColorRect.new()
	gate_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	gate_root.color = Color(0.02, 0.015, 0.02, 0.94)
	gate_root.visible = false
	gate_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(gate_root)
	var title := Label.new()
	title.text = "ENTERING THE DUNGEON"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -320
	title.offset_top = -120
	title.offset_right = 320
	title.offset_bottom = -70
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.55))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_root.add_child(title)
	gate_count = Label.new()
	gate_count.text = "0/0"
	gate_count.set_anchors_preset(Control.PRESET_CENTER)
	gate_count.offset_left = -200
	gate_count.offset_top = -60
	gate_count.offset_right = 200
	gate_count.offset_bottom = 20
	gate_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate_count.add_theme_font_size_override("font_size", 64)
	gate_count.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	gate_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_root.add_child(gate_count)
	gate_sub = Label.new()
	gate_sub.text = "Waiting for the party"
	gate_sub.set_anchors_preset(Control.PRESET_CENTER)
	gate_sub.offset_left = -280
	gate_sub.offset_top = 28
	gate_sub.offset_right = 280
	gate_sub.offset_bottom = 70
	gate_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate_sub.add_theme_font_size_override("font_size", 16)
	gate_sub.add_theme_color_override("font_color", Color(0.78, 0.72, 0.62))
	gate_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_root.add_child(gate_sub)
	var back := Button.new()
	back.text = "Step back"
	back.set_anchors_preset(Control.PRESET_CENTER)
	back.offset_left = -90
	back.offset_top = 90
	back.offset_right = 90
	back.offset_bottom = 130
	back.pressed.connect(_step_back_gate)
	_style_button(back)
	gate_root.add_child(back)


func show_gate(ready: int, total: int) -> void:
	if gate_count:
		gate_count.text = "%d/%d" % [ready, total]
	if gate_sub:
		if ready >= total and total > 0:
			gate_sub.text = "The floor is opening"
		else:
			gate_sub.text = "Everyone in the hall has to step in"
	if mode != "gate":
		_set_mode("gate")


func hide_gate() -> void:
	if mode == "gate":
		_set_mode("play")
	elif gate_root:
		gate_root.visible = false


func _step_back_gate() -> void:
	var coop = _coop()
	if coop and coop.has_method("cancel_depart"):
		coop.cancel_depart()
	else:
		hide_gate()


func _build_spectate() -> void:
	spectate_root = ColorRect.new()
	spectate_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	spectate_root.color = Color(0.05, 0.0, 0.0, 0.92)
	spectate_root.visible = false
	spectate_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(spectate_root)
	spectate_title = Label.new()
	spectate_title.text = "YOU DIED"
	spectate_title.set_anchors_preset(Control.PRESET_CENTER)
	spectate_title.offset_left = -280
	spectate_title.offset_top = -80
	spectate_title.offset_right = 280
	spectate_title.offset_bottom = -16
	spectate_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spectate_title.add_theme_font_size_override("font_size", 52)
	spectate_title.add_theme_color_override("font_color", Color(0.82, 0.08, 0.08))
	spectate_title.add_theme_color_override("font_outline_color", Color(0.2, 0.0, 0.0))
	spectate_title.add_theme_constant_override("outline_size", 8)
	spectate_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spectate_root.add_child(spectate_title)
	spectate_sub = Label.new()
	spectate_sub.text = "You are watching the host.\nA friend can raise your gravestone for 10 diamonds."
	spectate_sub.set_anchors_preset(Control.PRESET_CENTER)
	spectate_sub.offset_left = -320
	spectate_sub.offset_top = -4
	spectate_sub.offset_right = 320
	spectate_sub.offset_bottom = 64
	spectate_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spectate_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spectate_sub.add_theme_font_size_override("font_size", 16)
	spectate_sub.add_theme_color_override("font_color", Color(0.9, 0.82, 0.76))
	spectate_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spectate_root.add_child(spectate_sub)
	spectate_banner = Label.new()
	spectate_banner.text = "Watching the host    ·    10 diamonds raises your gravestone"
	spectate_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	spectate_banner.offset_left = -360
	spectate_banner.offset_top = -78
	spectate_banner.offset_right = 360
	spectate_banner.offset_bottom = -36
	spectate_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spectate_banner.visible = false
	spectate_banner.add_theme_font_size_override("font_size", 15)
	spectate_banner.add_theme_color_override("font_color", Color(0.93, 0.84, 0.7))
	spectate_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	spectate_banner.add_theme_constant_override("outline_size", 4)
	spectate_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spectate_root.add_child(spectate_banner)


func show_downed() -> void:
	spectate_hold = 1.8
	if spectate_root:
		spectate_root.color = Color(0.05, 0.0, 0.0, 0.92)
		spectate_root.mouse_filter = Control.MOUSE_FILTER_STOP
	if spectate_title:
		spectate_title.visible = true
	if spectate_sub:
		spectate_sub.visible = true
	if spectate_banner:
		spectate_banner.visible = false
	if mode != "spectate":
		_set_mode("spectate")


func hide_downed() -> void:
	spectate_hold = 0.0
	if mode == "spectate":
		_set_mode("play")
	elif spectate_root:
		spectate_root.visible = false


func _build_death() -> void:
	death_root = ColorRect.new()
	death_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_root.color = Color(0.03, 0.0, 0.0, 0.9)
	death_root.visible = false
	death_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(death_root)
	death_title = Label.new()
	death_title.text = "YOU DIED"
	death_title.set_anchors_preset(Control.PRESET_CENTER)
	death_title.offset_left = -220
	death_title.offset_top = -188
	death_title.offset_right = 220
	death_title.offset_bottom = -118
	death_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_title.add_theme_font_size_override("font_size", 52)
	death_title.add_theme_color_override("font_color", Color(0.82, 0.08, 0.08))
	death_title.add_theme_color_override("font_outline_color", Color(0.2, 0.0, 0.0))
	death_title.add_theme_constant_override("outline_size", 8)
	death_title.pivot_offset = Vector2(220, 35)
	death_root.add_child(death_title)
	death_rule = ColorRect.new()
	death_rule.color = Color(0.75, 0.18, 0.12, 0.95)
	death_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_rule.set_anchors_preset(Control.PRESET_CENTER)
	death_rule.offset_left = -110
	death_rule.offset_right = 110
	death_rule.offset_top = -86
	death_rule.offset_bottom = -82
	death_rule.pivot_offset = Vector2(110, 2)
	death_root.add_child(death_rule)
	death_floor = Label.new()
	death_floor.set_anchors_preset(Control.PRESET_CENTER)
	death_floor.offset_left = -340
	death_floor.offset_top = -70
	death_floor.offset_right = 340
	death_floor.offset_bottom = 36
	death_floor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_floor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_floor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	death_floor.add_theme_font_size_override("font_size", 16)
	death_floor.add_theme_color_override("font_color", Color(0.9, 0.82, 0.76))
	death_root.add_child(death_floor)
	_death_btn("Back to hall", -330, 52, -70, 96, _resume, true)
	_death_btn("Controls", -58, 52, 118, 96, _open_controls, false)
	_death_btn("Guide", 130, 52, 250, 96, _open_guide, false)
	_death_btn("Quit", 262, 52, 382, 96, _quit_game, false)


func _death_btn(text: String, left: float, top: float, right: float, bottom: float, callback: Callable, primary: bool) -> void:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(Control.PRESET_CENTER)
	button.offset_left = left
	button.offset_top = top
	button.offset_right = right
	button.offset_bottom = bottom
	button.pressed.connect(callback)
	_style_button(button)
	if primary:
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_stylebox_override("normal", _box(Color(0.22, 0.08, 0.07), Color(0.82, 0.28, 0.2), 2))
	death_root.add_child(button)


func _build_title() -> void:
	title_root = ColorRect.new()
	title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_root.color = Color(0.02, 0.015, 0.02, 0.94)
	title_root.visible = false
	title_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(title_root)
	var title := Label.new()
	title.text = "DUNGEONS AND SHAPES"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -460
	title.offset_top = -268
	title.offset_right = 460
	title.offset_bottom = -210
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.55))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 6)
	title_root.add_child(title)
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = Color(0.82, 0.66, 0.32, 0.95)
	rule.set_anchors_preset(Control.PRESET_CENTER)
	rule.offset_left = -36
	rule.offset_right = 36
	rule.offset_top = -204
	rule.offset_bottom = -201
	title_root.add_child(rule)
	var bio := Label.new()
	bio.text = "Gear stays. Diamonds do not."
	bio.set_anchors_preset(Control.PRESET_CENTER)
	bio.offset_left = -280
	bio.offset_top = -192
	bio.offset_right = 280
	bio.offset_bottom = -160
	bio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bio.add_theme_font_size_override("font_size", 15)
	bio.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
	title_root.add_child(bio)
	title_save = Label.new()
	title_save.set_anchors_preset(Control.PRESET_CENTER)
	title_save.offset_left = -320
	title_save.offset_top = -154
	title_save.offset_right = 320
	title_save.offset_bottom = -122
	title_save.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_save.clip_text = true
	title_save.add_theme_font_size_override("font_size", 14)
	title_save.add_theme_color_override("font_color", Color(0.9, 0.78, 0.48))
	title_root.add_child(title_save)
	_title_btn("Descend", -150, -96, 150, -40, _begin, true)
	_title_btn("Online", -246, -8, -86, 36, _open_online, false)
	_title_btn("Worlds", -80, -8, 80, 36, _open_worlds_from_here, false)
	_title_btn("Saves", 86, -8, 246, 36, _open_saves, false)
	_title_btn("Guide", -252, 56, -132, 96, _open_guide, false)
	_title_btn("Controls", -122, 56, -2, 96, _open_controls, false)
	_title_btn("Settings", 2, 56, 122, 96, _open_settings, false)
	_title_btn("Quit", 132, 56, 252, 96, _quit_game, false)


func _title_btn(text: String, left: float, top: float, right: float, bottom: float, callback: Callable, primary: bool) -> void:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(Control.PRESET_CENTER)
	button.offset_left = left
	button.offset_top = top
	button.offset_right = right
	button.offset_bottom = bottom
	button.pressed.connect(callback)
	_style_button(button)
	if primary:
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_stylebox_override("normal", _box(Color(0.16, 0.11, 0.07), Color(0.9, 0.74, 0.38), 2))
		button.add_theme_stylebox_override("hover", _box(Color(0.24, 0.16, 0.09), Color(1.0, 0.86, 0.5), 2))
		button.add_theme_stylebox_override("pressed", _box(Color(0.1, 0.07, 0.05), Color(0.72, 0.56, 0.26), 2))
	title_root.add_child(button)


func _center_title(parent: Control, text: String, size: int, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0, y)
	label.size = Vector2(360, 32)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
	parent.add_child(label)
	return label


func _menu_button(parent: Control, text: String, at: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.custom_minimum_size = Vector2(180, 36)
	button.pressed.connect(callback)
	_style_button(button)
	parent.add_child(button)
	return button


func _build_controls() -> void:
	controls_root = Panel.new()
	controls_root.set_anchors_preset(Control.PRESET_CENTER)
	controls_root.offset_left = -370
	controls_root.offset_top = -250
	controls_root.offset_right = 370
	controls_root.offset_bottom = 250
	controls_root.visible = false
	controls_root.mouse_filter = Control.MOUSE_FILTER_STOP
	controls_root.add_theme_stylebox_override("panel", _box(Color(0.035, 0.028, 0.04, 0.98), Color(0.82, 0.66, 0.32), 2))
	add_child(controls_root)
	var title := Label.new()
	title.text = "CONTROLS"
	title.position = Vector2(0, 18)
	title.size = Vector2(740, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.55))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_root.add_child(title)
	var rule := ColorRect.new()
	rule.position = Vector2(180, 54)
	rule.size = Vector2(380, 1)
	rule.color = Color(0.62, 0.5, 0.28, 0.9)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_root.add_child(rule)
	var quote := Label.new()
	quote.text = "Learn the dark. Then put the page down."
	quote.position = Vector2(0, 62)
	quote.size = Vector2(740, 22)
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.add_theme_font_size_override("font_size", 12)
	quote.add_theme_color_override("font_color", Color(0.62, 0.56, 0.48))
	quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_root.add_child(quote)
	_control_head(Vector2(36, 96), "Move")
	_control_head(Vector2(268, 96), "Fight")
	_control_head(Vector2(500, 96), "Gear")
	_chip(Vector2(36, 128), "WASD / Arrows", "Move")
	_chip(Vector2(36, 168), "Shift", "Sprint")
	_chip(Vector2(36, 208), "Space", "Dodge")
	_chip(Vector2(268, 128), "LMB", "Attack")
	_chip(Vector2(268, 168), "Wheel Click", "Heavy")
	_chip(Vector2(268, 208), "Wheel", "Swap weapon")
	_chip(Vector2(268, 248), "1 2 3", "Weapon slot")
	_chip(Vector2(268, 328), "Esc", "Pause / close")
	_chip(Vector2(500, 128), "RMB", "Use item")
	_chip(Vector2(500, 168), "R", "Switch item")
	_chip(Vector2(500, 208), "F", "Inventory")
	_chip(Vector2(500, 248), "T", "Talisman")
	_chip(Vector2(500, 288), "G", "Drop")
	_chip(Vector2(500, 328), "E", "Interact")
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(280, 400)
	back.custom_minimum_size = Vector2(180, 36)
	back.pressed.connect(_close_controls)
	_style_button(back)
	controls_root.add_child(back)
	_trim(controls_root)


func _control_head(at: Vector2, text: String) -> void:
	var label := Label.new()
	label.text = text.to_upper()
	label.position = at
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.78, 0.64, 0.38))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_root.add_child(label)


func _chip(at: Vector2, key: String, desc: String) -> void:
	var wide := 64.0
	var font := 12
	if key.length() > 10:
		wide = 158.0
		font = 11
	elif key.length() > 6:
		wide = 132.0
		font = 11
	var chip := Panel.new()
	chip.position = at
	chip.size = Vector2(wide, 26)
	chip.custom_minimum_size = Vector2(wide, 26)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _box(Color(0.12, 0.09, 0.07), Color(0.78, 0.64, 0.36), 1))
	controls_root.add_child(chip)
	var k := Label.new()
	k.text = key
	k.set_anchors_preset(Control.PRESET_FULL_RECT)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k.add_theme_font_size_override("font_size", font)
	k.add_theme_color_override("font_color", Color(0.96, 0.9, 0.74))
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(k)
	var d := Label.new()
	d.text = desc
	d.position = at + Vector2(wide + 8.0, 3)
	d.add_theme_font_size_override("font_size", 14)
	d.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_root.add_child(d)


func _build_inventory() -> void:
	inventory_root = Panel.new()
	inventory_root.set_anchors_preset(Control.PRESET_CENTER)
	inventory_root.offset_left = -450
	inventory_root.offset_top = -270
	inventory_root.offset_right = 450
	inventory_root.offset_bottom = 270
	inventory_root.visible = false
	inventory_root.add_theme_stylebox_override("panel", _box(Color(0.045, 0.04, 0.055, 0.98), Color(0.82, 0.66, 0.32), 2))
	add_child(inventory_root)
	var title := Label.new()
	title.text = "Inventory"
	title.position = Vector2(24, 12)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.93, 0.86, 0.7))
	inventory_root.add_child(title)
	var hint := Label.new()
	hint.text = "Drag to swap    F or Esc closes"
	hint.position = Vector2(150, 16)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
	inventory_root.add_child(hint)
	for i in 3:
		var y := 44 + i * 158
		var panel := Panel.new()
		panel.position = Vector2(24, y)
		panel.size = Vector2(72, 72)
		panel.custom_minimum_size = Vector2(72, 72)
		inventory_root.add_child(panel)
		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 8
		icon.offset_top = 8
		icon.offset_right = -8
		icon.offset_bottom = -8
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		var title_label := Label.new()
		title_label.position = Vector2(108, y)
		title_label.size = Vector2(210, 22)
		title_label.add_theme_font_size_override("font_size", 15)
		title_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
		inventory_root.add_child(title_label)
		var magic := Label.new()
		magic.text = "MAGIC"
		magic.position = Vector2(320, y + 2)
		magic.visible = false
		magic.add_theme_font_size_override("font_size", 11)
		magic.add_theme_color_override("font_color", Color(0.75, 0.6, 1.0))
		magic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inventory_root.add_child(magic)
		var pip_rows: Array = []
		for s in 4:
			var lab := Label.new()
			lab.text = STAT_NAMES[s]
			lab.position = Vector2(108, y + 24 + s * 15)
			lab.add_theme_font_size_override("font_size", 11)
			lab.add_theme_color_override("font_color", Color(0.62, 0.58, 0.52))
			inventory_root.add_child(lab)
			var row: Array = []
			for p in 10:
				var pip := ColorRect.new()
				pip.position = Vector2(188 + p * 14, y + 27 + s * 15)
				pip.size = Vector2(10, 8)
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pip.color = Color(0.16, 0.14, 0.14)
				inventory_root.add_child(pip)
				row.append(pip)
			pip_rows.append(row)
		var cost_y := y + 24 + 4 * 15
		var cost_lab := Label.new()
		cost_lab.text = "Cost"
		cost_lab.position = Vector2(108, cost_y)
		cost_lab.visible = false
		cost_lab.add_theme_font_size_override("font_size", 11)
		cost_lab.add_theme_color_override("font_color", Color(0.55, 0.7, 0.95))
		inventory_root.add_child(cost_lab)
		var cost_row: Array = []
		for p in 10:
			var pip := ColorRect.new()
			pip.position = Vector2(188 + p * 14, cost_y + 3)
			pip.size = Vector2(10, 8)
			pip.visible = false
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pip.color = Color(0.16, 0.14, 0.18)
			inventory_root.add_child(pip)
			cost_row.append(pip)
		var pierce_y := cost_y + 15
		var pierce_lab := Label.new()
		pierce_lab.text = "Pierce"
		pierce_lab.position = Vector2(108, pierce_y)
		pierce_lab.visible = false
		pierce_lab.add_theme_font_size_override("font_size", 11)
		pierce_lab.add_theme_color_override("font_color", Color(0.78, 0.62, 0.95))
		inventory_root.add_child(pierce_lab)
		var pierce_row: Array = []
		for p in 4:
			var pip := ColorRect.new()
			pip.position = Vector2(188 + p * 16, pierce_y + 3)
			pip.size = Vector2(12, 8)
			pip.visible = false
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pip.color = Color(0.16, 0.14, 0.18)
			inventory_root.add_child(pip)
			pierce_row.append(pip)
		inv_weapon_panels.append(panel)
		inv_weapon_icons.append(icon)
		inv_weapon_names.append(title_label)
		inv_pips.append(pip_rows)
		inv_magic.append(magic)
		inv_cost_labels.append(cost_lab)
		inv_cost_pips.append(cost_row)
		inv_pierce_labels.append(pierce_lab)
		inv_pierce_pips.append(pierce_row)
	var active_l := Label.new()
	active_l.text = "Talisman"
	active_l.position = Vector2(620, 56)
	active_l.add_theme_font_size_override("font_size", 13)
	active_l.add_theme_color_override("font_color", Color(0.8, 0.74, 0.9))
	inventory_root.add_child(active_l)
	var big := _icon_panel(Vector2(620, 78), Vector2(84, 84))
	big.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_root.add_child(big)
	var back_l := Label.new()
	back_l.text = "Backup"
	back_l.position = Vector2(716, 78)
	back_l.add_theme_font_size_override("font_size", 12)
	back_l.add_theme_color_override("font_color", Color(0.7, 0.66, 0.78))
	inventory_root.add_child(back_l)
	var small := _icon_panel(Vector2(716, 100), Vector2(56, 56))
	small.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_root.add_child(small)
	inv_tali_panels = [big, small]
	inv_tali_icons = [big.get_child(0), small.get_child(0)]
	var an := Label.new()
	an.position = Vector2(620, 168)
	an.size = Vector2(250, 40)
	an.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	an.add_theme_font_size_override("font_size", 12)
	an.add_theme_color_override("font_color", Color(0.9, 0.86, 0.76))
	inventory_root.add_child(an)
	var bn := Label.new()
	bn.position = Vector2(620, 210)
	bn.size = Vector2(250, 40)
	bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bn.add_theme_font_size_override("font_size", 12)
	bn.add_theme_color_override("font_color", Color(0.7, 0.68, 0.64))
	inventory_root.add_child(bn)
	inv_tali_names = [an, bn]
	stim_panel = _item_card(Vector2(620, 270), "Stimpack", "Raises health")
	vial_panel = _item_card(Vector2(760, 270), "Vial", "Raises spirit")
	stim_label = stim_panel.get_child(1)
	vial_label = vial_panel.get_child(1)
	var armor_head := Label.new()
	armor_head.text = "Armour"
	armor_head.position = Vector2(620, 364)
	armor_head.add_theme_font_size_override("font_size", 13)
	armor_head.add_theme_color_override("font_color", Color(0.86, 0.74, 0.46))
	armor_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_root.add_child(armor_head)
	for i in 2:
		var slot_name := "Helmet" if i == 0 else "Chest"
		var px := 620 + i * 130
		var slot_l := Label.new()
		slot_l.text = slot_name
		slot_l.position = Vector2(px, 386)
		slot_l.add_theme_font_size_override("font_size", 11)
		slot_l.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
		slot_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inventory_root.add_child(slot_l)
		var panel := _icon_panel(Vector2(px, 404), Vector2(72, 72))
		inventory_root.add_child(panel)
		var blurb := Label.new()
		blurb.text = "Empty"
		blurb.position = Vector2(px, 480)
		blurb.size = Vector2(120, 52)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.add_theme_font_size_override("font_size", 11)
		blurb.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
		blurb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inventory_root.add_child(blurb)
		armor_panels.append(panel)
		armor_icons.append(panel.get_child(0))
		armor_labels.append(blurb)
	drag_label = Label.new()
	drag_label.visible = false
	drag_label.add_theme_font_size_override("font_size", 13)
	drag_label.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	drag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(drag_label)
	drag_ghost = Panel.new()
	drag_ghost.visible = false
	drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost.z_index = 40
	drag_ghost.size = Vector2(72, 72)
	drag_ghost.add_theme_stylebox_override("panel", _box(Color(0.12, 0.09, 0.07, 0.94), Color(0.9, 0.74, 0.38), 2))
	add_child(drag_ghost)
	drag_ghost_label = Label.new()
	drag_ghost_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_ghost_label.offset_left = 4
	drag_ghost_label.offset_top = 4
	drag_ghost_label.offset_right = -4
	drag_ghost_label.offset_bottom = -4
	drag_ghost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drag_ghost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	drag_ghost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drag_ghost_label.add_theme_font_size_override("font_size", 11)
	drag_ghost_label.add_theme_color_override("font_color", Color(1, 0.94, 0.78))
	drag_ghost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_ghost.add_child(drag_ghost_label)
	var rare_names: Array[String] = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Relic"]
	var rare_ids: Array[String] = ["common", "uncommon", "rare", "epic", "legendary", "relic"]
	var legend := Panel.new()
	legend.position = Vector2(18, 494)
	legend.size = Vector2(552, 30)
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_theme_stylebox_override("panel", _box(Color(0.08, 0.06, 0.05, 0.92), Color(0.42, 0.34, 0.22), 1))
	inventory_root.add_child(legend)
	var chip_w := 86.0
	for i in rare_names.size():
		var swatch := ColorRect.new()
		swatch.position = Vector2(8 + i * 90, 10)
		swatch.size = Vector2(8, 10)
		swatch.color = ItemDB.rarity_color(rare_ids[i])
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		legend.add_child(swatch)
		var rare := Label.new()
		rare.text = rare_names[i]
		rare.position = Vector2(18 + i * 90, 5)
		rare.size = Vector2(chip_w - 10.0, 20)
		rare.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rare.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rare.clip_text = true
		rare.add_theme_font_size_override("font_size", 11)
		rare.add_theme_color_override("font_color", ItemDB.rarity_color(rare_ids[i]))
		rare.mouse_filter = Control.MOUSE_FILTER_IGNORE
		legend.add_child(rare)
	_trim(inventory_root)


func _item_card(pos: Vector2, title: String, hint: String) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = Vector2(128, 76)
	panel.custom_minimum_size = Vector2(128, 76)
	inventory_root.add_child(panel)
	var card_title := Label.new()
	card_title.text = title
	card_title.position = Vector2(8, 4)
	card_title.add_theme_font_size_override("font_size", 12)
	card_title.add_theme_color_override("font_color", Color(0.9, 0.86, 0.76))
	card_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(card_title)
	var count := Label.new()
	count.position = Vector2(8, 22)
	count.add_theme_font_size_override("font_size", 16)
	count.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(count)
	var note := Label.new()
	note.text = hint
	note.position = Vector2(8, 50)
	note.size = Vector2(112, 18)
	note.add_theme_font_size_override("font_size", 11)
	var note_col := Color(0.62, 0.86, 0.62)
	if hint.contains("spirit"):
		note_col = Color(0.62, 0.78, 1.0)
	note.add_theme_color_override("font_color", note_col)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(note)
	return panel


func _process(delta: float) -> void:
	_advance_iris(delta)
	hp_shown = lerpf(hp_shown, hp_target, 1.0 - exp(-8.0 * delta))
	sp_shown = lerpf(sp_shown, sp_target, 1.0 - exp(-8.0 * delta))
	st_shown = lerpf(st_shown, st_target, 1.0 - exp(-8.0 * delta))
	boss_shown = lerpf(boss_shown, boss_target, 1.0 - exp(-7.0 * delta))
	if hp_bar:
		hp_bar.set_ratio(hp_shown / maxf(hp_max, 1.0))
	if sp_bar:
		sp_bar.set_ratio(sp_shown / maxf(sp_max, 1.0))
	if st_bar:
		st_bar.set_ratio(st_shown / maxf(st_max, 1.0))
	if boss_bar:
		boss_bar.set_ratio(boss_shown / maxf(boss_max, 1.0))
	if toast_time > 0.0:
		toast_time -= delta
		toast_label.modulate.a = 1.0 if toast_time > 0.35 else toast_time / 0.35
	if banner_time > 0.0 and banner:
		banner_time = maxf(0.0, banner_time - delta)
		banner.modulate.a = 1.0 if banner_time > 0.55 else banner_time / 0.55
	if mode == "spectate" and spectate_hold > 0.0:
		spectate_hold = maxf(0.0, spectate_hold - delta)
		if spectate_hold <= 0.0 and spectate_root:
			spectate_root.color = Color(0, 0, 0, 0)
			spectate_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if spectate_title:
				spectate_title.visible = false
			if spectate_sub:
				spectate_sub.visible = false
			if spectate_banner:
				spectate_banner.visible = true
	if pain:
		var floor_a := 0.0
		if mode == "play" and hp_max > 0.0 and hp_target > 0.0 and hp_target / hp_max < 0.35:
			floor_a = 0.08 + 0.05 * sin(float(Time.get_ticks_msec()) / 170.0)
		var c := pain.color
		if c.a > floor_a:
			c.a = move_toward(c.a, floor_a, delta * 0.7)
		else:
			c.a = floor_a
		pain.color = c
	if drag_ghost and drag_ghost.visible and drag_kind != "" and not drag_flying:
		var want: Vector2 = get_viewport().get_mouse_position() - drag_ghost.size * 0.5
		drag_ghost.global_position = drag_ghost.global_position.lerp(want, 1.0 - exp(-18.0 * delta))
	if drag_label:
		drag_label.visible = false


func _input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SLASH:
		var dungeon := _dungeon()
		if dungeon:
			var open: bool = dungeon.toggle_debug_worlds()
			if open:
				toast("Debug: every world is open")
			else:
				toast("Debug: worlds follow the campaign")
			if mode == "world":
				_refresh_worlds()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and mode == "inventory":
		if drag_flying:
			return
		if event.pressed:
			var hit := _ui_hit(event.position)
			var kind := str(hit.get("kind", ""))
			var index := int(hit.get("index", -1))
			if kind == "item":
				if player:
					player.selected_item = "stimpack" if index == 0 else "spirit_vial"
					player.inventory_changed.emit()
				_cancel_drag()
			elif kind == "weapon" or kind == "talisman":
				if not _can_drag(kind, index):
					_cancel_drag()
				else:
					if kind == "weapon" and player:
						player.select_weapon(index)
					_begin_drag(kind, index)
		elif drag_kind != "":
			var hit2 := _ui_hit(event.position)
			var kind2 := str(hit2.get("kind", ""))
			var index2 := int(hit2.get("index", -1))
			var swapped := false
			var dest: Control = null
			if player and kind2 == drag_kind and index2 >= 0 and index2 != drag_index:
				swapped = true
				dest = _slot_panel(kind2, index2)
				if drag_kind == "weapon":
					player.swap_weapons(drag_index, index2)
				else:
					player.swap_talismans(_tali_real(drag_index), _tali_real(index2))
			_finish_drag(swapped, dest)
		return
	if event.is_action_pressed("inventory"):
		if mode == "play":
			_set_mode("inventory")
		elif mode == "inventory":
			_set_mode("play")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		_on_escape()
		get_viewport().set_input_as_handled()
		return


func _ui_hit(mp: Vector2) -> Dictionary:
	for i in inv_weapon_panels.size():
		var panel: Control = inv_weapon_panels[i]
		if panel.get_global_rect().has_point(mp):
			return {"kind": "weapon", "index": i}
	for i in inv_tali_panels.size():
		var panel: Control = inv_tali_panels[i]
		if panel.get_global_rect().has_point(mp):
			return {"kind": "talisman", "index": i}
	if stim_panel and stim_panel.get_global_rect().has_point(mp):
		return {"kind": "item", "index": 0}
	if vial_panel and vial_panel.get_global_rect().has_point(mp):
		return {"kind": "item", "index": 1}
	return {"kind": "", "index": -1}


func _slot_panel(kind: String, index: int) -> Control:
	if kind == "weapon":
		if index >= 0 and index < inv_weapon_panels.size():
			return inv_weapon_panels[index] as Control
		return null
	if index >= 0 and index < inv_tali_panels.size():
		return inv_tali_panels[index] as Control
	return null


func _slot_title(kind: String, index: int) -> String:
	if player == null:
		return "Item"
	if kind == "weapon":
		var w = player.weapons[index]
		if w == null:
			return "Empty"
		return str(w.get("name", "Weapon"))
	var real := _tali_real(index)
	if real < 0 or real >= player.talismans.size():
		return "Empty"
	var talisman = player.talismans[real]
	if talisman == null:
		return "Empty"
	return str(talisman.get("name", "Talisman"))


func _begin_drag(kind: String, index: int) -> void:
	_restore_slot(drag_from)
	drag_kind = kind
	drag_index = index
	drag_flying = false
	var source := _slot_panel(kind, index)
	drag_from = source
	var title := _slot_title(kind, index)
	if drag_label:
		drag_label.text = title
		drag_label.visible = false
	if drag_ghost == null or source == null:
		return
	var rect := source.get_global_rect()
	drag_ghost.size = rect.size
	drag_ghost.global_position = rect.position
	drag_ghost.scale = Vector2(0.86, 0.86)
	_set_pivot(drag_ghost)
	if drag_ghost_label:
		drag_ghost_label.text = title
	drag_ghost.visible = true
	source.modulate = Color(1, 1, 1, 0.35)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(drag_ghost, "scale", Vector2(1.04, 1.04), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _finish_drag(swapped: bool, dest: Control) -> void:
	var from_panel: Control = drag_from
	var ghost_target := Vector2.ZERO
	if drag_ghost:
		ghost_target = drag_ghost.global_position
	if not swapped and from_panel:
		ghost_target = from_panel.global_position
	elif swapped and dest:
		ghost_target = dest.global_position
	drag_kind = ""
	drag_index = -1
	drag_flying = true
	if drag_label:
		drag_label.visible = false
	if drag_ghost == null or not drag_ghost.visible:
		_land_drag(from_panel, dest, swapped)
		return
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(drag_ghost, "global_position", ghost_target, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_land_drag.bind(from_panel, dest, swapped))


func _land_drag(from_panel: Control, dest: Control, swapped: bool) -> void:
	drag_flying = false
	if drag_ghost:
		drag_ghost.visible = false
		drag_ghost.scale = Vector2.ONE
	_restore_slot(from_panel)
	if swapped:
		_punch_slot(from_panel)
		_punch_slot(dest)


func _cancel_drag() -> void:
	drag_kind = ""
	drag_index = -1
	drag_flying = false
	if drag_label:
		drag_label.visible = false
	if drag_ghost:
		drag_ghost.visible = false
		drag_ghost.scale = Vector2.ONE
	_restore_slot(drag_from)
	drag_from = null


func _restore_slot(panel: Control) -> void:
	if panel and is_instance_valid(panel):
		panel.modulate = Color.WHITE


func _punch_slot(panel: Control) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	_set_pivot(panel)
	panel.scale = Vector2(1.08, 1.08)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _can_drag(kind: String, index: int) -> bool:
	if player == null:
		return false
	if kind == "weapon":
		return index >= 0 and index < player.weapons.size() and player.weapons[index] != null
	if kind == "talisman":
		var real := _tali_real(index)
		return real >= 0 and real < player.talismans.size() and player.talismans[real] != null
	return false


func _tali_real(ui_index: int) -> int:
	if player == null:
		return ui_index
	if ui_index == 0:
		return player.active_talisman
	return 1 - player.active_talisman


func _on_escape() -> void:
	match mode:
		"play":
			_set_mode("pause")
		"pause", "inventory", "shop", "oath", "wares", "sell":
			_set_mode("play")
		"controls":
			_close_controls()
		"settings":
			_close_settings()
		"saves":
			_close_saves()
		"online":
			_close_online()
		"gate":
			_step_back_gate()
		"cards":
			toast("Choose a card.")
		"spectate":
			toast("You are down. A friend can raise your gravestone for 10 diamonds.")
		"guide":
			_close_guide()
		"world":
			_close_worlds()
		"confirm":
			_cancel_erase()
		"ending":
			_set_mode("play")
		"dead":
			_resume()
		_:
			pass


func _set_mode(next: String) -> void:
	if next != mode and next != "dead":
		if mode == "chest" and next == "play":
			pass
		elif next == "play":
			Sfx.ui("ui")
		else:
			Sfx.ui("ui_open")
	var panels: Array = [title_root, pause_root, death_root, chest_root, inventory_root, controls_root, shop_root, wares_root, oath_root, world_root, guide_root, confirm_root, sell_root, settings_root, ending_root, saves_root, online_root, gate_root, spectate_root, card_root]
	var names: Array[String] = ["title", "pause", "dead", "chest", "inventory", "controls", "shop", "wares", "oath", "world", "guide", "confirm", "sell", "settings", "ending", "saves", "online", "gate", "spectate", "cards"]
	mode = next
	if next != "pause":
		pause_reset_arm = false
		if pause_reset:
			pause_reset.text = "Reset world"
	if next != "ending":
		ending_reset_arm = false
		if ending_reset:
			ending_reset.text = "New campaign"
	for i in panels.size():
		var node: Control = panels[i]
		if node == null:
			continue
		_animate_panel(node, names[i] == next)
	if next == "title":
		_refresh_title_save()
	if next == "online":
		refresh_online()
	if next != "inventory":
		_cancel_drag()
	get_tree().paused = next != "play" and not _coop_live()


func _animate_panel(node: Control, opening: bool) -> void:
	if node.has_meta("pop"):
		var old: Tween = node.get_meta("pop")
		if old != null and is_instance_valid(old):
			old.kill()
	var fullscreen: bool = node == title_root or node == death_root or node == ending_root or node == gate_root or node == spectate_root or node == card_root
	if opening:
		node.visible = true
		node.modulate = Color(1, 1, 1, 0)
		if not fullscreen:
			_set_pivot(node)
			node.scale = Vector2(0.94, 0.94)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(node, "modulate:a", 1.0, 0.18)
		if not fullscreen:
			tw.tween_property(node, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		node.set_meta("pop", tw)
		if node == death_root:
			_play_death()
		return
	if not node.visible:
		node.scale = Vector2.ONE
		node.modulate = Color.WHITE
		return
	if not fullscreen:
		_set_pivot(node)
	var close := create_tween()
	close.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	close.set_parallel(true)
	close.tween_property(node, "modulate:a", 0.0, 0.14)
	if not fullscreen:
		close.tween_property(node, "scale", Vector2(0.96, 0.96), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	close.chain().tween_callback(_hide_panel.bind(node))
	node.set_meta("pop", close)


func _play_death() -> void:
	if death_title == null:
		return
	death_title.pivot_offset = Vector2(220, 35)
	death_title.scale = Vector2(2.35, 2.35)
	death_title.rotation_degrees = -7.0
	death_title.modulate = Color(2.4, 0.45, 0.35, 1.0)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(death_title, "scale", Vector2.ONE, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(death_title, "modulate", Color(1, 1, 1, 1), 0.45)
	var spin := create_tween()
	spin.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	spin.tween_property(death_title, "rotation_degrees", 4.0, 0.14).set_trans(Tween.TRANS_SINE)
	spin.tween_property(death_title, "rotation_degrees", -2.0, 0.12)
	spin.tween_property(death_title, "rotation_degrees", 0.0, 0.16)
	if death_rule:
		death_rule.pivot_offset = Vector2(110, 1.5)
		death_rule.scale = Vector2(0.05, 1.0)
		var bar := create_tween()
		bar.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		bar.tween_property(death_rule, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var flash := pain.color
	flash.a = 0.55
	pain.color = flash


func _hide_panel(node: Control) -> void:
	node.visible = false
	node.scale = Vector2.ONE
	node.modulate = Color.WHITE


func _set_pivot(node: Control) -> void:
	var sz := node.size
	if sz.x < 2.0:
		sz = Vector2(absf(node.offset_right - node.offset_left), absf(node.offset_bottom - node.offset_top))
	node.pivot_offset = sz * 0.5


func _open_controls() -> void:
	if mode != "controls":
		return_mode = mode
	_set_mode("controls")


func _close_controls() -> void:
	_set_mode(return_mode)


func _on_health(current: float, maximum: float) -> void:
	hp_max = maximum
	hp_target = current
	hp_label.text = "%d" % int(current)


func _on_spirit(current: float, maximum: float) -> void:
	sp_max = maximum
	sp_target = current
	sp_label.text = "%d" % int(current)


func _on_stamina(current: float, maximum: float) -> void:
	st_max = maximum
	st_target = current
	st_label.text = "%d" % int(current)


func _on_prompt(text: String) -> void:
	prompt_label.text = text


func _on_hurt() -> void:
	var c := pain.color
	c.a = 0.28
	pain.color = c


func _on_died() -> void:
	var dungeon := get_tree().get_first_node_in_group("dungeon")
	if dungeon and dungeon.has_method("fail_world"):
		dungeon.fail_world()
		return
	death_floor.text = "The hall is lit again."
	_set_mode("dead")


func show_world_death(place: String, resume: int = 1) -> void:
	if resume <= 1:
		death_floor.text = "The %s starts over at level 1.\nYour other worlds stay open.\nGear stays. Diamonds are lost.\nHealth and spirit are full." % place
	else:
		death_floor.text = "The %s sends you back to level %d.\nThe boss on level %d stays beaten.\nGear stays. Diamonds are lost.\nHealth and spirit are full." % [place, resume, resume - 1]
	_set_mode("dead")


func show_heart_death() -> void:
	death_floor.text = "The Heart spits you out.\nThe Pit stays cleared.\nGear stays. Diamonds are lost.\nHealth and spirit are full."
	_set_mode("dead")


func _refresh_inventory() -> void:
	if player == null:
		return
	for i in 3:
		var panel: Panel = slot_panels[i]
		var icon: TextureRect = slot_icons[i]
		var w = player.weapons[i]
		var selected := i == player.current_weapon_slot
		_paint_weapon(panel, icon, w, selected, 2)
		var ipanel: Panel = inv_weapon_panels[i]
		var iicon: TextureRect = inv_weapon_icons[i]
		var iname: Label = inv_weapon_names[i]
		_paint_weapon(ipanel, iicon, w, selected, 2)
		if w != null:
			var lv: int = int(w.get("level", 1))
			iname.text = "%s  Lv %d" % [str(w.get("name", "Weapon")), lv]
			iname.add_theme_color_override("font_color", ItemDB.rarity_color(str(w.get("rarity", "common"))))
			var stats: Dictionary = ItemDB.weapon_stats(w)
			for s in 4:
				var score: int = int(round(float(stats.get(STATS[s], 0.0))))
				var row: Array = inv_pips[i][s]
				for p in 10:
					var pip: ColorRect = row[p]
					pip.color = Color(0.78, 0.62, 0.32) if p < score else Color(0.16, 0.14, 0.15)
			var magic_l: Label = inv_magic[i]
			magic_l.visible = ItemDB.is_magic(w)
			var show_cost: bool = float(w.get("spirit", 0.0)) > 0.0
			var cost_l: Label = inv_cost_labels[i]
			cost_l.visible = show_cost
			var cost_score: int = int(round(float(stats.get("cost", 0.0))))
			var cost_row: Array = inv_cost_pips[i]
			for p in 10:
				var cp: ColorRect = cost_row[p]
				cp.visible = show_cost
				cp.color = Color(0.45, 0.72, 1.0) if p < cost_score else Color(0.14, 0.16, 0.22)
			var show_pierce: bool = str(w.get("attack", "")) == "magic"
			var pierce_n: int = int(w.get("pierce", 1))
			var pierce_l: Label = inv_pierce_labels[i]
			pierce_l.visible = show_pierce
			pierce_l.text = "Pierce %d" % pierce_n
			var pierce_row: Array = inv_pierce_pips[i]
			for p in 4:
				var pp: ColorRect = pierce_row[p]
				pp.visible = show_pierce and p < pierce_n
				pp.color = Color(0.74, 0.52, 1.0)
		else:
			iname.text = "Empty"
			iname.add_theme_color_override("font_color", Color(0.55, 0.52, 0.48))
			for s in 4:
				var row: Array = inv_pips[i][s]
				for p in 10:
					var pip: ColorRect = row[p]
					pip.color = Color(0.16, 0.14, 0.15)
			var magic_l: Label = inv_magic[i]
			magic_l.visible = false
			var cost_l: Label = inv_cost_labels[i]
			cost_l.visible = false
			var pierce_l: Label = inv_pierce_labels[i]
			pierce_l.visible = false
			var cost_row: Array = inv_cost_pips[i]
			for p in 10:
				var cp: ColorRect = cost_row[p]
				cp.visible = false
			var pierce_row: Array = inv_pierce_pips[i]
			for p in 4:
				var pp: ColorRect = pierce_row[p]
				pp.visible = false
	_paint_talisman(0, true)
	_paint_talisman(1, false)
	var item_id := player.selected_item
	var count := int(player.consumables.get(item_id, 0))
	var icon_key := "stim" if item_id == "stimpack" else "vial"
	var ipath := ItemDB.icon_path(icon_key)
	consumable_icon.texture = load(ipath) if ResourceLoader.exists(ipath) else null
	var pretty := "Stim" if item_id == "stimpack" else "Vial"
	consumable_label.text = "%s  x%d" % [pretty, count]
	if stim_label:
		stim_label.text = "x%d" % int(player.consumables.get("stimpack", 0))
	if vial_label:
		vial_label.text = "x%d" % int(player.consumables.get("spirit_vial", 0))
	var sel_stim := item_id == "stimpack"
	if stim_panel:
		stim_panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.07, 0.06), Color(0.8, 0.66, 0.34) if sel_stim else Color(0.35, 0.3, 0.24), 2 if sel_stim else 1))
	if vial_panel:
		vial_panel.add_theme_stylebox_override("panel", _box(Color(0.06, 0.07, 0.1), Color(0.55, 0.7, 0.95) if not sel_stim else Color(0.35, 0.32, 0.28), 2 if not sel_stim else 1))
	_paint_armor()


func _paint_weapon(panel: Panel, icon: TextureRect, w, selected: bool, base_w: int) -> void:
	var rarity := "common"
	if w != null:
		rarity = str(w.get("rarity", "common"))
		var key := str(w.get("icon", "sword"))
		var path := ItemDB.icon_path(key)
		if ResourceLoader.exists(path):
			icon.texture = load(path)
		else:
			icon.texture = Art._weapon_mark(key)
		var tint := ItemDB.rarity_color(rarity)
		if str(w.get("style", "")) == "blaze":
			tint = tint.lerp(Color(1.0, 0.42, 0.12), 0.45)
		elif ItemDB.is_magic(w):
			tint = tint.lerp(Color(0.62, 0.48, 1.0), 0.35)
		icon.modulate = tint
	else:
		icon.texture = null
	var border := ItemDB.rarity_color(rarity) if w != null else Color(0.28, 0.26, 0.24)
	border = border.lerp(Color(0.86, 0.68, 0.28), 0.28)
	if selected:
		border = border.lightened(0.28)
	panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.94), border, base_w + 1 + (1 if selected else 0)))
	_engrave(panel)


func _paint_talisman(ui_index: int, active: bool) -> void:
	if player == null or tali_panels.size() < 2:
		return
	var real := _tali_real(ui_index)
	var item = player.talismans[real]
	var hud_panel: Panel = tali_panels[ui_index]
	var hud_icon: TextureRect = tali_icons[ui_index]
	var inv_panel: Panel = inv_tali_panels[ui_index]
	var inv_icon: TextureRect = inv_tali_icons[ui_index]
	var border := Color(0.28, 0.26, 0.24)
	if item != null:
		border = ItemDB.rarity_color(str(item.get("rarity", "common")))
		var tex := Art.talisman_texture(str(item.get("effect", "damage")), border)
		hud_icon.texture = tex
		inv_icon.texture = tex
		hud_icon.modulate = Color.WHITE
		inv_icon.modulate = Color.WHITE
		var name: String = str(item.get("name", "Talisman"))
		var blurb: String = str(item.get("blurb", ""))
		if blurb == "":
			inv_tali_names[ui_index].text = name
		else:
			inv_tali_names[ui_index].text = "%s\n%s" % [name, blurb]
	else:
		hud_icon.texture = null
		inv_icon.texture = null
		inv_tali_names[ui_index].text = "Empty"
	if active:
		border = border.lightened(0.2)
	var thickness := 3 if active else 2
	hud_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.94), border.lerp(Color(0.9, 0.74, 0.32), 0.35), thickness))
	inv_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.94), border.lerp(Color(0.9, 0.74, 0.32), 0.35), thickness))
	_engrave(hud_panel)
	_engrave(inv_panel)


func _paint_armor() -> void:
	if player == null or armor_panels.size() < 2:
		return
	for i in 2:
		var item = player.armor[i]
		var panel: Panel = armor_panels[i]
		var icon: TextureRect = armor_icons[i]
		var lab: Label = armor_labels[i]
		var border := Color(0.42, 0.34, 0.2)
		if item != null:
			border = ItemDB.rarity_color(str(item.get("rarity", "common")))
			icon.texture = Art.armor_texture(str(item.get("slot", "helm")), border, str(item.get("id", "")))
			icon.modulate = Color.WHITE
			var lv: int = player.armor_level(item)
			var melee_n: int = int(round(float(item.get("melee", 0.0)) * 100.0))
			var magic_n: int = int(round(float(item.get("magic", 0.0)) * 100.0))
			var hp_n: int = int(round(float(item.get("hp", 0.0))))
			var line := "Lv %d" % lv
			if melee_n > 0:
				line += "  Melee %d%%" % melee_n
			if magic_n > 0:
				line += "  Magic %d%%" % magic_n
			if hp_n > 0:
				line += "  HP %d" % hp_n
			lab.text = "%s\n%s" % [str(item.get("name", "Armour")), line]
			lab.add_theme_color_override("font_color", border)
		else:
			icon.texture = null
			lab.text = "Empty"
			lab.add_theme_color_override("font_color", Color(0.55, 0.52, 0.48))
		panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.94), border.lerp(Color(0.9, 0.74, 0.32), 0.4), 2))
		_engrave(panel)


func _engrave(panel: Control) -> void:
	if bool(panel.get_meta("gilt", false)):
		return
	panel.set_meta("gilt", true)
	var gold := Color(0.96, 0.78, 0.34, 0.96)
	var dim := Color(0.62, 0.46, 0.16, 0.9)
	_tick(panel, Control.PRESET_TOP_LEFT, 2, 2, 14, 2, gold)
	_tick(panel, Control.PRESET_TOP_LEFT, 2, 2, 2, 12, gold)
	_tick(panel, Control.PRESET_TOP_LEFT, 5, 5, 8, 1, dim)
	_tick(panel, Control.PRESET_TOP_RIGHT, -16, 2, 14, 2, gold)
	_tick(panel, Control.PRESET_TOP_RIGHT, -4, 2, 2, 12, gold)
	_tick(panel, Control.PRESET_TOP_RIGHT, -13, 5, 8, 1, dim)
	_tick(panel, Control.PRESET_BOTTOM_LEFT, 2, -4, 14, 2, gold)
	_tick(panel, Control.PRESET_BOTTOM_LEFT, 2, -14, 2, 12, gold)
	_tick(panel, Control.PRESET_BOTTOM_RIGHT, -16, -4, 14, 2, gold)
	_tick(panel, Control.PRESET_BOTTOM_RIGHT, -4, -14, 2, 12, gold)


func _tick(panel: Control, preset: int, ox: float, oy: float, w: float, h: float, color: Color) -> void:
	var mark := ColorRect.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.color = color
	mark.z_index = 4
	mark.set_anchors_preset(preset)
	mark.offset_left = ox
	mark.offset_top = oy
	mark.offset_right = ox + w
	mark.offset_bottom = oy + h
	panel.add_child(mark)


func set_depth(value: int, world_name: String = "") -> void:
	if world_name == "":
		depth_label.text = "LEVEL %d" % value
	elif world_name.to_lower() == "heart":
		depth_label.text = "THE HEART"
	else:
		depth_label.text = "%s  %d / 15" % [world_name.to_upper(), value]


func set_hall(world_name: String = "") -> void:
	if world_name == "":
		depth_label.text = "HALL"
	else:
		depth_label.text = "%s  HALL" % world_name.to_upper()
	set_goal("")


func set_goal(text: String) -> void:
	if goal_label == null:
		return
	var opened := text == "The stairs are open" and goal_was != "" and goal_was != text
	goal_was = text
	goal_label.text = text
	goal_label.visible = text != ""
	if opened:
		Sfx.ui("unlock", -2.0, 0.94)
		toast("The stairs are open")


func announce(text: String) -> void:
	if banner == null or text == "":
		return
	banner.text = text
	banner.modulate.a = 1.0
	banner.pivot_offset = Vector2(340, 32)
	banner.scale = Vector2(1.28, 1.28)
	banner_time = 2.3
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_time = 2.2


func set_boss_name(value: String) -> void:
	boss_title.text = value
	boss_announced = false


func on_boss_health(current: float, maximum: float) -> void:
	boss_max = maximum
	boss_target = current


func reveal_boss(show: bool) -> void:
	if mode == "dead" or mode == "title" or mode == "cards":
		show = false
	boss_box.visible = show
	if show and not boss_announced and boss_title and boss_title.text != "":
		boss_announced = true
		announce(boss_title.text)
		Sfx.ui("roar", -3.0, 0.72)
		Sfx.ui("level", -10.0, 0.82)


func open_chest(chest, rewards: Array) -> void:
	if mode != "play" or rewards.size() < 3:
		return
	pending_chest = chest
	for i in 3:
		var reward: Dictionary = rewards[i]
		var button: Button = chest_buttons[i]
		button.text = ItemDB.describe(reward)
		button.add_theme_color_override("font_color", ItemDB.rarity_color(str(reward.get("rarity", "common"))))
		var item: Dictionary = reward.get("item", {})
		var magic := false
		if str(reward.get("kind", "")) == "weapon" and ItemDB.is_magic(item):
			magic = true
		if magic:
			_style_magic_button(button)
		else:
			_style_button(button)
	_set_mode("chest")


func _style_magic_button(button: Button) -> void:
	var blue := Color(0.38, 0.66, 1.0)
	button.add_theme_stylebox_override("normal", _box(Color(0.05, 0.07, 0.14), blue, 3))
	button.add_theme_stylebox_override("hover", _box(Color(0.08, 0.12, 0.2), blue.lightened(0.12), 3))
	button.add_theme_stylebox_override("pressed", _box(Color(0.04, 0.06, 0.12), blue.darkened(0.12), 3))
	button.add_theme_color_override("font_hover_color", Color(0.9, 0.94, 1.0))


func _pick_reward(index: int) -> void:
	if pending_chest and is_instance_valid(pending_chest):
		pending_chest.resolve(index)
	pending_chest = null
	if mode == "chest":
		_set_mode("play")


func _build_cards() -> void:
	card_root = Control.new()
	card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_root.visible = false
	card_root.mouse_filter = Control.MOUSE_FILTER_STOP
	card_root.z_index = 30
	card_root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(card_root)
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.02, 0.012, 0.03, 0.82)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(veil)
	card_title = Label.new()
	card_title.text = "CHOOSE ONE"
	card_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card_title.offset_left = -260
	card_title.offset_top = 28
	card_title.offset_right = 260
	card_title.offset_bottom = 72
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_title.add_theme_font_size_override("font_size", 28)
	card_title.add_theme_color_override("font_color", Color(0.95, 0.86, 0.66))
	card_title.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02))
	card_title.add_theme_constant_override("outline_size", 6)
	card_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(card_title)
	card_sub = Label.new()
	card_sub.text = "Three are dealt. One stays, until the next boss falls."
	card_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card_sub.offset_left = -320
	card_sub.offset_top = 70
	card_sub.offset_right = 320
	card_sub.offset_bottom = 96
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub.add_theme_font_size_override("font_size", 14)
	card_sub.add_theme_color_override("font_color", Color(0.78, 0.7, 0.58))
	card_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(card_sub)
	card_note = Label.new()
	card_note.text = "The host chooses."
	card_note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card_note.offset_left = -220
	card_note.offset_top = -36
	card_note.offset_right = 220
	card_note.offset_bottom = -12
	card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_note.add_theme_font_size_override("font_size", 14)
	card_note.add_theme_color_override("font_color", Color(0.86, 0.78, 0.62))
	card_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_note.visible = false
	card_root.add_child(card_note)
	card_hand = Control.new()
	card_hand.set_anchors_preset(Control.PRESET_CENTER)
	card_hand.offset_left = -360
	card_hand.offset_top = -130
	card_hand.offset_right = 360
	card_hand.offset_bottom = 200
	card_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(card_hand)


func show_cards(hand: Array, can_pick: bool) -> void:
	if card_hand == null:
		return
	card_can_pick = can_pick
	card_busy = false
	for child in card_hand.get_children():
		child.queue_free()
	card_faces.clear()
	if card_note:
		card_note.visible = not can_pick
	var rests := [Vector2(8, 36), Vector2(248, 18), Vector2(488, 36)]
	var rots := [-0.09, 0.012, 0.085]
	var step := 0
	for raw in hand:
		if not (raw is String) and not (raw is StringName):
			continue
		var data := BoonCards.get_card(str(raw))
		if data.is_empty():
			continue
		var face := BoonCard.new()
		card_hand.add_child(face)
		face.setup(data, can_pick)
		var i := mini(step, rests.size() - 1)
		face.set_rest(rests[i], rots[i])
		face.picked.connect(_on_card_picked)
		face.play_deal(step)
		card_faces.append(face)
		step += 1
	Sfx.ui("magic", -8.0, 0.64)
	_set_mode("cards")


func hide_cards() -> void:
	card_busy = false
	card_can_pick = false
	if mode == "cards":
		_set_mode("play")


func show_held_card(id: String) -> void:
	held_card_id = id
	if card_chip == null:
		return
	if not BoonCards.has_card(id):
		card_chip.visible = false
		card_chip.text = ""
		return
	var card := BoonCards.get_card(id)
	card_chip.text = str(card.get("name", "")).to_upper()
	var kind := str(card.get("kind", "Boon"))
	var col := Color(0.9, 0.78, 0.48)
	if kind == "Pact":
		col = Color(0.78, 0.66, 0.96)
	elif kind == "Omen":
		col = Color(0.92, 0.55, 0.42)
	card_chip.add_theme_color_override("font_color", col)
	card_chip.visible = true


func _on_card_picked(id: String) -> void:
	if card_busy:
		return
	if not card_can_pick:
		toast("The host chooses.")
		Sfx.ui("tick", -6.0, 0.72)
		return
	card_busy = true
	Sfx.ui("unlock", -2.0, 0.88)
	Sfx.ui("chest", -8.0, 1.22)
	Sfx.ui("magic", -4.0, 0.74)
	Sfx.ui("level", -7.0, 1.08)
	Sfx.ui("tick", -1.0, 0.58)
	for face in card_faces:
		if face == null or not is_instance_valid(face):
			continue
		if str(face.card_id) == id:
			face.take()
		else:
			face.discard()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(0.42)
	tw.tween_callback(_commit_card.bind(id))


func _commit_card(id: String) -> void:
	var dungeon := _dungeon()
	if dungeon and dungeon.has_method("choose_card"):
		dungeon.choose_card(id)
	elif mode == "cards":
		hide_cards()


func _build_veil() -> void:
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(0.012, 0.008, 0.012, 0.0)
	veil.z_index = 40
	if ResourceLoader.exists("res://assets/shaders/iris.gdshader"):
		veil_mat = ShaderMaterial.new()
		veil_mat.shader = load("res://assets/shaders/iris.gdshader")
		veil_mat.set_shader_parameter("progress", 0.0)
		veil.material = veil_mat
	add_child(veil)


func fade_through(out_s: float, in_s: float, mid: Callable, done: Callable = Callable()) -> void:
	iris_out = maxf(0.05, out_s)
	iris_in = maxf(0.05, in_s)
	iris_mid = mid
	iris_done = done
	iris_t = 0.0
	iris_phase = "out"
	if veil:
		veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_iris(0.0)


func _advance_iris(delta: float) -> void:
	if iris_phase == "":
		return
	iris_t += delta
	if iris_phase == "out":
		var u: float = clampf(iris_t / iris_out, 0.0, 1.0)
		var eased: float = u * u * u
		_set_iris(eased * 1.25)
		if u >= 1.0:
			iris_phase = "hold"
			iris_t = 0.0
			if iris_mid.is_valid():
				iris_mid.call()
	elif iris_phase == "hold":
		_set_iris(1.25)
		if iris_t >= 0.18:
			iris_phase = "in"
			iris_t = 0.0
	elif iris_phase == "in":
		var u2: float = clampf(iris_t / iris_in, 0.0, 1.0)
		var eased2: float = 1.0 - (1.0 - u2) * (1.0 - u2)
		_set_iris((1.0 - eased2) * 1.25)
		if u2 >= 1.0:
			iris_phase = ""
			_set_iris(0.0)
			_fade_done(iris_done)


func _set_iris(value: float) -> void:
	iris = value
	if veil_mat:
		veil_mat.set_shader_parameter("progress", value)
	elif veil:
		var c := Color(0.012, 0.008, 0.012, clampf(value / 1.25, 0.0, 1.0))
		veil.color = c


func _fade_done(done: Callable) -> void:
	if veil:
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if done.is_valid():
		done.call()


func _build_shop() -> void:
	shop_root = Panel.new()
	shop_root.set_anchors_preset(Control.PRESET_CENTER)
	shop_root.offset_left = -300
	shop_root.offset_top = -310
	shop_root.offset_right = 300
	shop_root.offset_bottom = 310
	shop_root.visible = false
	shop_root.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_root.add_theme_stylebox_override("panel", _box(Color(0.06, 0.045, 0.035, 0.98), Color(0.82, 0.66, 0.32), 2))
	add_child(shop_root)
	var title := Label.new()
	title.text = "Hearth Merchant"
	title.position = Vector2(0, 12)
	title.size = Vector2(600, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_root.add_child(title)
	shop_gems = Label.new()
	shop_gems.position = Vector2(0, 42)
	shop_gems.size = Vector2(600, 22)
	shop_gems.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_gems.add_theme_font_size_override("font_size", 14)
	shop_gems.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	shop_gems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_root.add_child(shop_gems)
	var weapon_head := Label.new()
	weapon_head.text = "Weapons"
	weapon_head.position = Vector2(32, 70)
	weapon_head.size = Vector2(220, 16)
	weapon_head.custom_minimum_size = Vector2(220, 16)
	weapon_head.add_theme_font_size_override("font_size", 12)
	weapon_head.add_theme_color_override("font_color", Color(0.78, 0.66, 0.42))
	weapon_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_root.add_child(weapon_head)
	for i in 3:
		var button := Button.new()
		button.position = Vector2(28, 92 + i * 52)
		button.size = Vector2(544, 46)
		button.custom_minimum_size = Vector2(544, 46)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_buy_upgrade.bind(i))
		_style_button(button)
		shop_root.add_child(button)
		shop_weapon_buttons.append(button)
	var armor_head := Label.new()
	armor_head.text = "Armour"
	armor_head.position = Vector2(32, 252)
	armor_head.size = Vector2(220, 16)
	armor_head.custom_minimum_size = Vector2(220, 16)
	armor_head.add_theme_font_size_override("font_size", 12)
	armor_head.add_theme_color_override("font_color", Color(0.78, 0.66, 0.42))
	armor_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_root.add_child(armor_head)
	for i in 2:
		var armor_button := Button.new()
		armor_button.position = Vector2(28, 274 + i * 52)
		armor_button.size = Vector2(544, 46)
		armor_button.custom_minimum_size = Vector2(544, 46)
		armor_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		armor_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		armor_button.pressed.connect(_buy_armor.bind(i))
		_style_button(armor_button)
		shop_root.add_child(armor_button)
		shop_armor_buttons.append(armor_button)
	shop_hp_button = Button.new()
	shop_hp_button.position = Vector2(28, 388)
	shop_hp_button.size = Vector2(264, 52)
	shop_hp_button.custom_minimum_size = Vector2(264, 52)
	shop_hp_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_hp_button.pressed.connect(_buy_health)
	_style_button(shop_hp_button)
	shop_root.add_child(shop_hp_button)
	shop_sp_button = Button.new()
	shop_sp_button.position = Vector2(308, 388)
	shop_sp_button.size = Vector2(264, 52)
	shop_sp_button.custom_minimum_size = Vector2(264, 52)
	shop_sp_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_sp_button.pressed.connect(_buy_spirit)
	_style_button(shop_sp_button)
	shop_root.add_child(shop_sp_button)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(210, 454)
	close.size = Vector2(180, 36)
	close.custom_minimum_size = Vector2(180, 36)
	close.pressed.connect(_close_shop)
	_style_button(close)
	shop_root.add_child(close)
	var note := Label.new()
	note.text = "Level 1 to 5. Health and spirit cost more each time you buy them."
	note.position = Vector2(0, 496)
	note.size = Vector2(600, 22)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.7, 0.64, 0.54))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_root.add_child(note)
	_trim(shop_root)


func _build_wares() -> void:
	wares_root = Panel.new()
	wares_root.set_anchors_preset(Control.PRESET_CENTER)
	wares_root.offset_left = -280
	wares_root.offset_top = -230
	wares_root.offset_right = 280
	wares_root.offset_bottom = 230
	wares_root.visible = false
	wares_root.mouse_filter = Control.MOUSE_FILTER_STOP
	wares_root.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.035, 0.98), Color(0.72, 0.58, 0.32), 2))
	add_child(wares_root)
	var title := Label.new()
	title.text = "Gear Stall"
	title.position = Vector2(0, 14)
	title.size = Vector2(560, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.95, 0.86, 0.66))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wares_root.add_child(title)
	ware_gems = Label.new()
	ware_gems.position = Vector2(0, 46)
	ware_gems.size = Vector2(560, 22)
	ware_gems.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ware_gems.add_theme_font_size_override("font_size", 14)
	ware_gems.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	ware_gems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wares_root.add_child(ware_gems)
	for i in 3:
		var button := Button.new()
		button.position = Vector2(28, 82 + i * 86)
		button.size = Vector2(504, 76)
		button.custom_minimum_size = Vector2(504, 76)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_buy_ware.bind(i))
		_style_button(button)
		wares_root.add_child(button)
		ware_buttons.append(button)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(190, 352)
	close.size = Vector2(180, 36)
	close.custom_minimum_size = Vector2(180, 36)
	close.pressed.connect(_close_wares)
	_style_button(close)
	wares_root.add_child(close)
	var note := Label.new()
	note.text = "Weapons and armour from this world. The rack changes when you return."
	note.position = Vector2(16, 396)
	note.size = Vector2(528, 36)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.7, 0.64, 0.54))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wares_root.add_child(note)
	_trim(wares_root)


func open_wares() -> void:
	if mode != "play" or player == null:
		return
	_refresh_wares()
	_set_mode("wares")


func _close_wares() -> void:
	if mode == "wares":
		_set_mode("play")


func _refresh_wares() -> void:
	if player == null or ware_gems == null:
		return
	ware_gems.text = "Diamonds  %d" % player.diamonds
	var dungeon := _dungeon()
	for i in ware_buttons.size():
		var button: Button = ware_buttons[i]
		if dungeon == null or i >= dungeon.wares.size():
			button.visible = false
			button.disabled = true
			continue
		button.visible = true
		var reward: Dictionary = dungeon.wares[i]
		var sold := false
		if i < dungeon.ware_sold.size():
			sold = bool(dungeon.ware_sold[i])
		var cost: int = dungeon.ware_cost(reward)
		var kind := str(reward.get("kind", "gear"))
		var title := str(reward.get("title", "Gear"))
		var blurb := str(reward.get("blurb", "")).replace("\n", "  ")
		if sold:
			button.text = "%s\nSold" % title
			button.disabled = true
		else:
			button.text = "%s   %s\n%s\n%d diamonds" % [title, kind, blurb, cost]
			button.disabled = player.diamonds < cost
		button.add_theme_color_override("font_color", ItemDB.rarity_color(str(reward.get("rarity", "common"))))


func _buy_ware(index: int) -> void:
	var dungeon := _dungeon()
	if dungeon == null or player == null:
		return
	if index < 0 or index >= dungeon.wares.size():
		return
	if index < dungeon.ware_sold.size() and bool(dungeon.ware_sold[index]):
		return
	var reward: Dictionary = dungeon.wares[index]
	var cost: int = dungeon.ware_cost(reward)
	if player.diamonds < cost:
		toast("Not enough diamonds")
		return
	player.diamonds -= cost
	player.diamonds_changed.emit(player.diamonds)
	player.receive_reward(reward)
	dungeon.ware_sold[index] = true
	Sfx.ui("ui")
	toast("Bought %s" % str(reward.get("title", "gear")))
	_refresh_wares()


func _build_sell() -> void:
	sell_root = Panel.new()
	sell_root.set_anchors_preset(Control.PRESET_CENTER)
	sell_root.offset_left = -300
	sell_root.offset_top = -280
	sell_root.offset_right = 300
	sell_root.offset_bottom = 280
	sell_root.visible = false
	sell_root.mouse_filter = Control.MOUSE_FILTER_STOP
	sell_root.add_theme_stylebox_override("panel", _box(Color(0.04, 0.055, 0.05, 0.98), Color(0.55, 0.72, 0.52), 2))
	add_child(sell_root)
	var title := Label.new()
	title.text = "The Buyer"
	title.position = Vector2(0, 12)
	title.size = Vector2(600, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.78, 0.9, 0.72))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_root.add_child(title)
	var note := Label.new()
	note.text = "Fair coin. Your last weapon stays with you."
	note.position = Vector2(24, 40)
	note.size = Vector2(552, 20)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.7, 0.78, 0.68))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_root.add_child(note)
	sell_gems = Label.new()
	sell_gems.position = Vector2(0, 62)
	sell_gems.size = Vector2(600, 20)
	sell_gems.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sell_gems.add_theme_font_size_override("font_size", 14)
	sell_gems.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	sell_gems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_root.add_child(sell_gems)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 90)
	scroll.size = Vector2(552, 390)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sell_root.add_child(scroll)
	sell_list = VBoxContainer.new()
	sell_list.custom_minimum_size = Vector2(530, 0)
	sell_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_list.add_theme_constant_override("separation", 8)
	scroll.add_child(sell_list)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(210, 494)
	close.size = Vector2(180, 36)
	close.custom_minimum_size = Vector2(180, 36)
	close.pressed.connect(_close_sell)
	_style_button(close)
	sell_root.add_child(close)
	_trim(sell_root)


func open_sell() -> void:
	_refresh_sell()
	_set_mode("sell")


func _close_sell() -> void:
	if mode == "sell":
		_set_mode("play")


func _refresh_sell() -> void:
	if player == null or sell_list == null:
		return
	if sell_gems:
		sell_gems.text = "Diamonds  %d" % player.diamonds
	for child in sell_list.get_children():
		sell_list.remove_child(child)
		child.queue_free()
	var offers: Array = player.list_sales()
	if offers.is_empty():
		var empty := Label.new()
		empty.text = "Nothing to sell."
		empty.add_theme_font_size_override("font_size", 14)
		empty.add_theme_color_override("font_color", Color(0.7, 0.74, 0.68))
		sell_list.add_child(empty)
		return
	for offer in offers:
		var row: Dictionary = offer
		var button := Button.new()
		button.custom_minimum_size = Vector2(510, 52)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var locked := bool(row.get("last_weapon", false))
		var gear_name := str(row.get("name", "Gear"))
		var kind := str(row.get("kind", "gear"))
		var lv: int = int(row.get("level", 1))
		var price: int = int(row.get("price", 0))
		if locked:
			button.text = "%s   Lv %d\nYou need a weapon" % [gear_name, lv]
			button.disabled = true
		else:
			var tag := kind
			if kind == "weapon" or kind == "armor":
				tag = "%s  Lv %d" % [kind, lv]
			button.text = "%s\nSell the %s for %d diamonds" % [gear_name, tag, price]
			button.disabled = false
		button.add_theme_color_override("font_color", ItemDB.rarity_color(str(row.get("rarity", "common"))))
		var sell_kind := kind
		var sell_index: int = int(row.get("index", -1))
		button.pressed.connect(_sell_pressed.bind(sell_kind, sell_index))
		_style_button(button)
		sell_list.add_child(button)


func _sell_pressed(kind: String, index: int) -> void:
	if player == null:
		return
	if not player.sell_gear(kind, index):
		toast("That stays with you")
		call_deferred("_refresh_sell")
		return
	Sfx.ui("ui")
	toast("Sold")
	call_deferred("_refresh_sell")


func _build_oath() -> void:
	oath_root = Panel.new()
	oath_root.set_anchors_preset(Control.PRESET_CENTER)
	oath_root.offset_left = -300
	oath_root.offset_top = -250
	oath_root.offset_right = 300
	oath_root.offset_bottom = 250
	oath_root.visible = false
	oath_root.mouse_filter = Control.MOUSE_FILTER_STOP
	oath_root.add_theme_stylebox_override("panel", _box(Color(0.05, 0.045, 0.06, 0.98), Color(0.62, 0.5, 0.78), 2))
	add_child(oath_root)
	var title := Label.new()
	title.text = "Swear an Oath"
	title.position = Vector2(0, 14)
	title.size = Vector2(600, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.9, 0.82, 0.96))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oath_root.add_child(title)
	var hint := Label.new()
	hint.text = "One oath at a time. Kills drop more diamonds."
	hint.position = Vector2(0, 46)
	hint.size = Vector2(600, 22)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.72, 0.68, 0.78))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oath_root.add_child(hint)
	var ids: Array[String] = ["lead", "well", "vein"]
	var titles: Array[String] = ["Lead Boots", "Shallow Well", "Open Vein"]
	var blurbs: Array[String] = [
		"Sprint is sealed. Dodge stays. Kills drop 50% more diamonds.",
		"Max spirit -35. Kills drop 40% more diamonds.",
		"Hits hurt 25% more. Kills drop 60% more diamonds.",
	]
	for i in 3:
		var button := Button.new()
		button.position = Vector2(28, 78 + i * 72)
		button.size = Vector2(544, 64)
		button.custom_minimum_size = Vector2(544, 64)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.set_meta("oath_id", ids[i])
		button.set_meta("oath_title", titles[i])
		button.set_meta("oath_blurb", blurbs[i])
		button.pressed.connect(_pick_oath.bind(ids[i]))
		_style_button(button)
		oath_root.add_child(button)
		oath_buttons.append(button)
	var break_button := Button.new()
	break_button.text = "Break oath"
	break_button.position = Vector2(28, 302)
	break_button.size = Vector2(260, 40)
	break_button.custom_minimum_size = Vector2(260, 40)
	break_button.pressed.connect(_break_oath)
	_style_button(break_button)
	oath_root.add_child(break_button)
	oath_buttons.append(break_button)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(312, 302)
	close.size = Vector2(260, 40)
	close.custom_minimum_size = Vector2(260, 40)
	close.pressed.connect(_close_oath)
	_style_button(close)
	oath_root.add_child(close)
	var note := Label.new()
	note.text = "The oath holds until you break it."
	note.position = Vector2(0, 356)
	note.size = Vector2(600, 22)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.62, 0.58, 0.68))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oath_root.add_child(note)
	_trim(oath_root)


func open_oath() -> void:
	if mode != "play" or player == null:
		return
	_refresh_oath()
	_set_mode("oath")


func _close_oath() -> void:
	if mode == "oath":
		_set_mode("play")


func _refresh_oath() -> void:
	if player == null:
		return
	for i in 3:
		if i >= oath_buttons.size():
			break
		var button: Button = oath_buttons[i]
		var id := str(button.get_meta("oath_id", ""))
		var title := str(button.get_meta("oath_title", ""))
		var blurb := str(button.get_meta("oath_blurb", ""))
		var sworn: bool = player.oath == id
		button.text = "%s\n%s%s" % [title, blurb, "\nSworn" if sworn else ""]
		button.disabled = sworn
	if oath_buttons.size() > 3:
		var break_button: Button = oath_buttons[3]
		break_button.disabled = player.oath == ""


func _pick_oath(id: String) -> void:
	if player == null:
		return
	player.set_oath(id)
	Sfx.ui("ui")
	var spoken := "Lead Boots"
	if id == "well":
		spoken = "Shallow Well"
	elif id == "vein":
		spoken = "Open Vein"
	toast("Sworn: %s" % spoken)
	_refresh_oath()


func _break_oath() -> void:
	if player == null or player.oath == "":
		return
	player.set_oath("")
	Sfx.ui("ui")
	toast("The oath is broken")
	_refresh_oath()


func open_shop() -> void:
	if mode != "play" or player == null:
		return
	_refresh_shop()
	_set_mode("shop")


func _close_shop() -> void:
	if mode == "shop":
		_set_mode("play")


func _refresh_shop() -> void:
	if player == null or shop_gems == null:
		return
	shop_gems.text = "Diamonds  %d" % player.diamonds
	for i in shop_weapon_buttons.size():
		var button: Button = shop_weapon_buttons[i]
		var w = player.weapons[i]
		if w == null:
			button.visible = false
			button.disabled = true
			continue
		button.visible = true
		var lv: int = player.weapon_level(w)
		var weapon_name := str(w.get("name", "Weapon"))
		if lv >= Player.UPGRADE_CAP:
			button.text = "%s\nLv %d   maxed" % [weapon_name, lv]
			button.disabled = true
		else:
			var cost: int = player.upgrade_cost(lv)
			var nxt: int = lv + 1
			button.text = "%s\nLv %d → %d     %d diamonds" % [weapon_name, lv, nxt, cost]
			button.disabled = player.diamonds < cost
	for i in shop_armor_buttons.size():
		var armor_button: Button = shop_armor_buttons[i]
		var piece = player.armor[i]
		if piece == null:
			armor_button.visible = false
			armor_button.disabled = true
			continue
		armor_button.visible = true
		var armor_lv: int = player.armor_level(piece)
		var piece_name := str(piece.get("name", "Armour"))
		if armor_lv >= Player.UPGRADE_CAP:
			armor_button.text = "%s\nLv %d   maxed" % [piece_name, armor_lv]
			armor_button.disabled = true
		else:
			var armor_cost: int = player.upgrade_cost(armor_lv)
			var armor_next: int = armor_lv + 1
			armor_button.text = "%s\nLv %d → %d     %d diamonds" % [piece_name, armor_lv, armor_next, armor_cost]
			armor_button.disabled = player.diamonds < armor_cost
	if shop_hp_button:
		var hp_cost: int = player.health_price()
		shop_hp_button.text = "Max health +25\n%d diamonds" % hp_cost
		shop_hp_button.disabled = player.diamonds < hp_cost
	if shop_sp_button:
		var sp_cost: int = player.spirit_price()
		shop_sp_button.text = "Max spirit +20\n%d diamonds" % sp_cost
		shop_sp_button.disabled = player.diamonds < sp_cost


func _buy_upgrade(slot: int) -> void:
	if player and player.try_upgrade(slot):
		Sfx.ui("ui")
		toast("The weapon deepens")
	_refresh_shop()


func _buy_armor(slot: int) -> void:
	if player and player.try_upgrade_armor(slot):
		Sfx.ui("ui")
		toast("The armour hardens")
	_refresh_shop()


func _buy_health() -> void:
	if player and player.buy_max_health():
		Sfx.ui("ui")
		toast("Your blood runs deeper")
	_refresh_shop()


func _buy_spirit() -> void:
	if player and player.buy_max_spirit():
		Sfx.ui("ui")
		toast("Your spirit widens")
	_refresh_shop()


func _on_diamonds(amount: int) -> void:
	if gem_label:
		gem_label.text = "%d" % amount
	if mode == "shop":
		_refresh_shop()
	if mode == "wares":
		_refresh_wares()
	if mode == "sell":
		call_deferred("_refresh_sell")


func _begin() -> void:
	_set_mode("play")
	var dungeon := _dungeon()
	if dungeon and dungeon.has_method("resume_cards"):
		dungeon.resume_cards()
	if taught or dungeon == null or dungeon.pending_cards or dungeon.depth > 0 or dungeon.finale_open:
		return
	for flag in dungeon.cleared:
		if bool(flag):
			return
	taught = true
	toast("South door goes down. E talks. F opens your bag.")


func _dungeon() -> DungeonGenerator:
	var node := get_tree().get_first_node_in_group("dungeon")
	if node is DungeonGenerator:
		return node
	return null


func open_worlds(announce: bool) -> void:
	if mode != "world":
		return_mode = mode
	world_announce = announce
	_refresh_worlds()
	_set_mode("world")


func _refresh_worlds() -> void:
	var dungeon := _dungeon()
	var names: Array[String] = ["Crypt", "Tombs", "Basements", "Pit"]
	var blurbs: Array[String] = [
		"Brick, bone, and torchlight.",
		"Sand, linen, and buried kings.",
		"Pipes, steam, and green iron.",
		"Wet stone, chains, and iron grates.",
	]
	if world_hint:
		if OS.is_debug_build() and dungeon and dungeon.debug_worlds:
			world_hint.text = "Debug: every world is open. Press / to lock them again."
		elif world_announce and dungeon:
			world_hint.text = "The %s is finished. Continue on the map." % dungeon.world_title()
		elif dungeon and dungeon.finale_open:
			world_hint.text = "The Heart is open. One arena, after the Pit."
		else:
			world_hint.text = "Death drops you to level 1, 6, or 11 and takes your diamonds."
	for i in world_buttons.size():
		var button: Button = world_buttons[i]
		if i >= names.size():
			var open_heart := dungeon != null and (dungeon.finale_open or dungeon.debug_worlds)
			var done := dungeon != null and dungeon.finale_done
			var heart_state := "Locked — clear the Pit"
			if open_heart and done:
				heart_state = "Stilled — enter again"
			elif open_heart:
				heart_state = "The last door"
			button.text = "The Heart\nThree beats. Dash the waves.\n%s" % heart_state
			button.disabled = not open_heart
			continue
		var locked := true
		var here := false
		var cleared := false
		var open_run := true
		var depth_n := 0
		if dungeon:
			locked = dungeon.world_locked(i)
			here = i == dungeon.world_index
			cleared = i < dungeon.cleared.size() and bool(dungeon.cleared[i])
			open_run = bool(dungeon.run_open)
			depth_n = int(dungeon.depth)
		var state := "Locked"
		if not locked:
			if here and open_run and depth_n > 0:
				state = "Here — next is %d" % (depth_n + 1)
			elif here and open_run:
				state = "Here — enter level 1"
			elif cleared:
				state = "Cleared — replay"
			else:
				state = "Continue"
		button.text = "%s\n%s\n%s" % [names[i], blurbs[i], state]
		button.disabled = locked


func _pick_world(index: int) -> void:
	var dungeon := _dungeon()
	if dungeon == null:
		return
	if index >= 4:
		if not dungeon.in_lobby:
			toast("The Heart waits in the hall")
			return
		if dungeon.begin_finale():
			_set_mode("play")
		else:
			toast("The Heart is still shut")
		return
	if dungeon.world_locked(index):
		return
	if not dungeon.in_lobby:
		toast("The world map waits in the hall")
		return
	if dungeon.begin_world(index):
		var back := return_mode
		if back == "" or back == "world":
			back = "play"
		_set_mode(back)


func _ask_erase() -> void:
	var dungeon := _dungeon()
	if dungeon == null or not dungeon.in_lobby:
		toast("Erase the campaign from the hall")
		return
	if mode != "confirm":
		return_mode = mode
	_set_mode("confirm")


func _erase_campaign() -> void:
	var dungeon := _dungeon()
	if dungeon == null or not dungeon.in_lobby:
		toast("Erase the campaign from the hall")
		return
	dungeon.new_campaign()
	world_announce = false
	_refresh_worlds()
	_set_mode("world")
	toast("The campaign is blank")


func _build_worlds() -> void:
	world_root = Panel.new()
	world_root.set_anchors_preset(Control.PRESET_CENTER)
	world_root.offset_left = -320
	world_root.offset_top = -280
	world_root.offset_right = 320
	world_root.offset_bottom = 280
	world_root.visible = false
	world_root.mouse_filter = Control.MOUSE_FILTER_STOP
	world_root.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.98), Color(0.82, 0.66, 0.32), 2))
	add_child(world_root)
	var title := Label.new()
	title.text = "Worlds"
	title.position = Vector2(0, 16)
	title.size = Vector2(640, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.86, 0.66))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_root.add_child(title)
	world_hint = Label.new()
	world_hint.position = Vector2(24, 50)
	world_hint.size = Vector2(592, 36)
	world_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_hint.add_theme_font_size_override("font_size", 13)
	world_hint.add_theme_color_override("font_color", Color(0.74, 0.68, 0.58))
	world_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_root.add_child(world_hint)
	for i in 5:
		var button := Button.new()
		button.position = Vector2(28, 80 + i * 68)
		button.size = Vector2(584, 62)
		button.custom_minimum_size = Vector2(584, 62)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(_pick_world.bind(i))
		_style_button(button)
		world_root.add_child(button)
		world_buttons.append(button)
	var close := Button.new()
	close.text = "Close"
	close.position = Vector2(28, 428)
	close.size = Vector2(180, 36)
	close.custom_minimum_size = Vector2(180, 36)
	close.pressed.connect(_close_worlds)
	_style_button(close)
	world_root.add_child(close)
	var erase := Button.new()
	erase.text = "Erase campaign"
	erase.position = Vector2(360, 428)
	erase.size = Vector2(252, 36)
	erase.custom_minimum_size = Vector2(252, 36)
	erase.pressed.connect(_ask_erase)
	_style_button(erase)
	world_root.add_child(erase)
	_trim(world_root)


func _cancel_erase() -> void:
	var back := return_mode
	if back == "" or back == "confirm":
		back = "world"
	_set_mode(back)


func _open_guide() -> void:
	if mode != "guide":
		return_mode = mode
	_set_mode("guide")


func _close_guide() -> void:
	var back := return_mode
	if back == "" or back == "guide":
		back = "play"
	_set_mode(back)


func _build_confirm() -> void:
	confirm_root = Panel.new()
	confirm_root.set_anchors_preset(Control.PRESET_CENTER)
	confirm_root.offset_left = -250
	confirm_root.offset_top = -148
	confirm_root.offset_right = 250
	confirm_root.offset_bottom = 148
	confirm_root.visible = false
	confirm_root.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_root.clip_contents = true
	confirm_root.add_theme_stylebox_override("panel", _box(Color(0.07, 0.03, 0.03, 0.98), Color(0.72, 0.28, 0.22), 2))
	add_child(confirm_root)
	var title := Label.new()
	title.text = "Erase this save?"
	title.position = Vector2(24, 16)
	title.size = Vector2(452, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.95, 0.62, 0.48))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_root.add_child(title)
	var lines: Array[String] = [
		"This wipes this save only.",
		"The other saves stay.",
		"Weapons, armour, diamonds, and oaths in it go too.",
		"You start again in the Crypt.",
	]
	for i in lines.size():
		var line := Label.new()
		line.text = lines[i]
		line.position = Vector2(24, 56 + i * 26)
		line.size = Vector2(452, 24)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.clip_text = true
		line.add_theme_font_size_override("font_size", 15)
		line.add_theme_color_override("font_color", Color(0.9, 0.82, 0.76))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		confirm_root.add_child(line)
	var yes := Button.new()
	yes.text = "Erase everything"
	yes.position = Vector2(36, 176)
	yes.size = Vector2(200, 40)
	yes.custom_minimum_size = Vector2(200, 40)
	yes.pressed.connect(_erase_campaign)
	_style_button(yes)
	confirm_root.add_child(yes)
	var no := Button.new()
	no.text = "Keep my progress"
	no.position = Vector2(264, 176)
	no.size = Vector2(200, 40)
	no.custom_minimum_size = Vector2(200, 40)
	no.pressed.connect(_cancel_erase)
	_style_button(no)
	confirm_root.add_child(no)
	_trim(confirm_root)


func _build_guide() -> void:
	guide_root = Panel.new()
	guide_root.set_anchors_preset(Control.PRESET_CENTER)
	guide_root.offset_left = -460
	guide_root.offset_top = -310
	guide_root.offset_right = 460
	guide_root.offset_bottom = 310
	guide_root.visible = false
	guide_root.mouse_filter = Control.MOUSE_FILTER_STOP
	guide_root.add_theme_stylebox_override("panel", _box(Color(0.035, 0.028, 0.04, 0.98), Color(0.82, 0.66, 0.32), 2))
	add_child(guide_root)
	var title := Label.new()
	title.text = "GUIDE"
	title.position = Vector2(0, 14)
	title.size = Vector2(920, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.55))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_root.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(28, 52)
	scroll.size = Vector2(864, 490)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	guide_root.add_child(scroll)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(840, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)
	_guide_card(box, "The Guild Hall", [
		"You start in the hall. Your weapon stays sheathed. Items do not work here.",
		"North-east, the red stall: upgrade gear to level 5. Health starts at 36 diamonds, spirit at 30, and each buy costs more.",
		"West wall: buy a weapon or a piece of armour from this world.",
		"Bottom-left, against the wall, the stall marked SELL: sell a weapon, armour, or talisman. Your last weapon stays.",
		"South-east: the oath lectern. Lead Boots seals sprint. Shallow Well cuts spirit. Open Vein takes harder hits.",
		"Settings, on the title and the pause menu, sets master, music, background, effects, and interface. Erasing the campaign leaves the mix.",
		"North: the Worlds map. South door goes down. East door is the training yard.",
	], "hall")
	_guide_card(box, "Together", [
		"Online is on the title screen and the pause menu.",
		"Your user name is what friends see. It does not have to match the host, or anyone else.",
		"Host a server, type a password, and press Host server. Friends join with that password. On your Wi-Fi, that is enough.",
		"If a friend is somewhere else, send the longer line the server shows, like ember@1.2.3.4.",
		"The hall door waits. The screen shows how many have stepped in, out of the party. The floor starts when everyone has.",
		"Chests, levers, braziers, gates, and stairs are on every screen. A chest you open stays open for you and closed for everyone else.",
		"A lever, a brazier, a rune, or a gate is shared. The host still takes the stairs down.",
		"The host picks the card after a boss. The whole party shares it.",
		"Each extra friend adds one enemy to every fight room, and half again to the boss's health. Cards still apply. Bosses do not learn new attacks.",
		"If you fall and the host lives, your body becomes a gravestone and you watch the host. A friend stands at the stone and presses E. Raising you costs 10 diamonds, and you get up with full health and spirit. Enemies leave the stone alone. If the host falls, the run ends together.",
	], "together")
	_guide_card(box, "Worlds", [
		"Crypt, Tombs, Basements, Pit. Fifteen levels each. Each world hits harder.",
		"Gear and oaths carry over. Diamonds do not survive a death.",
		"Health and spirit refill after a boss, when you die, and when you enter a world.",
		"Stims return to 2, and vials to 1, only if you have fewer.",
		"Bosses are on levels 5, 10, and 15. After each one, three cards are dealt. Choose one. It lasts until the next boss falls. The Heart does not deal.",
		"Die on 1-5 and you restart at 1. Die on 6-10 and you restart at 6. Die on 11-15 and you restart at 11.",
		"Three saves. Saves, on the title and the pause menu, holds a separate campaign. Erase campaign wipes only the one you are in.",
	], "worlds")
	_guide_card(box, "The Floor", [
		"The line under the level name says what opens the stairs. When it opens, you hear the lock.",
		"A boss's name comes up, with a roar, the first time you see it.",
		"Kill every enemy, or also light braziers, throw levers, turn a wheel, or step runes in order.",
		"The corner map is the floor. You are the bright mark. Gold is the stairs. Blue is a brazier.",
		"Press E on a brazier, lever, wheel, or rune. Door etchings: FOES, ELITE, CHEST, STAIRS.",
		"Every level has at least one chest.",
	], "floor")
	_guide_card(box, "Fighting", [
		"WASD moves. Shift sprints, unless you swore Lead Boots. Space always dodges.",
		"Left click attacks. Wheel-click is the heavy swing. Wheel or 1 2 3 swaps weapons.",
		"Right click uses the item. R swaps stim and vial. E interacts.",
		"F inventory. T talisman. G drops the held weapon. Esc pauses, or closes the menu you are in.",
		"Out of spirit, a magic weapon still makes a weak swing.",
		"Later weapons hit much harder. A maxed crypt sword will not keep up with the Pit.",
		"The guild keeps its quiet melody. A floor uses a quicker tune. A boss swaps in a heavier, tense piece.",
	], "fight")
	_guide_card(box, "Gear", [
		"Chests lean toward ordinary weapons, and a few magical ones.",
		"Early floors are mostly common. Later floors lean rare, epic, legendary, and relic.",
		"Rarities, in order: grey, green, blue, purple, gold, rose.",
		"Rose is relic, above legendary. A talisman you already carry will not show up in a chest.",
		"Selling pays a fair share of the stall price, plus part of what you spent upgrading.",
		"In a boss fight, diamonds from the other enemies land less often. The boss still pays when it dies.",
	], "gear")
	_guide_card(box, "The Heart", [
		"Clear the Pit and the last door opens.",
		"One arena. Awakening throws bolts, one shockwave you dash through, tendrils, and a blink.",
		"Agitation sends several tendrils, a blood hunt, sweeping veins with a gap, and corrupted floor. The shockwave does not speed up, and only one ring is out.",
		"The final beat darkens the room. Sometimes it stops, then sends one wave at that same speed. Dash through it.",
		"Dying there does not reset the Pit. Diamonds are still lost if you die.",
		"When it dies you can return to the hall, erase the campaign, or quit.",
	], "heart")
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(370, 554)
	back.custom_minimum_size = Vector2(180, 36)
	back.pressed.connect(_close_guide)
	_style_button(back)
	guide_root.add_child(back)
	_trim(guide_root)


func _guide_card(box: VBoxContainer, title: String, lines: Array, picture: String = "") -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plate := _box(Color(0.09, 0.07, 0.06, 0.94), Color(0.55, 0.4, 0.2, 0.9), 1)
	plate.content_margin_left = 14
	plate.content_margin_right = 14
	plate.content_margin_top = 12
	plate.content_margin_bottom = 12
	plate.shadow_size = 0
	card.add_theme_stylebox_override("panel", plate)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	card.add_child(inner)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_color", Color(0.95, 0.8, 0.46))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(head)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.62, 0.46, 0.22, 0.85)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(row)
	var text_w := 760
	if picture != "":
		text_w = 600
		var frame := Panel.new()
		frame.custom_minimum_size = Vector2(176, 112)
		frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		frame.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.035), Color(0.7, 0.54, 0.28), 1))
		row.add_child(frame)
		var shot := TextureRect.new()
		shot.texture = Art.guide_plate(picture)
		shot.set_anchors_preset(Control.PRESET_FULL_RECT)
		shot.offset_left = 4
		shot.offset_top = 4
		shot.offset_right = -4
		shot.offset_bottom = -4
		shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(shot)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	row.add_child(words)
	for item in lines:
		var lab := Label.new()
		lab.text = str(item)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size = Vector2(text_w, 0)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.add_theme_font_size_override("font_size", 14)
		lab.add_theme_color_override("font_color", Color(0.84, 0.78, 0.68))
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(lab)
	box.add_child(card)


func _close_worlds() -> void:
	var back := return_mode
	if back == "" or back == "world":
		back = "play"
	_set_mode(back)


func _resume() -> void:
	_set_mode("play")


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _reset_world() -> void:
	if not pause_reset_arm:
		pause_reset_arm = true
		if pause_reset:
			pause_reset.text = "Reset this world?"
		toast("Gear stays. This world starts again at the hall.")
		return
	pause_reset_arm = false
	if pause_reset:
		pause_reset.text = "Reset world"
	var dungeon := _dungeon()
	if dungeon and dungeon.has_method("reset_progress"):
		dungeon.reset_progress()
	_set_mode("play")


func _open_worlds_from_here() -> void:
	open_worlds(false)


func _build_settings() -> void:
	settings_root = _menu_panel(480, 460)
	var title := _center_title(settings_root, "Settings", 22, 16)
	title.size = Vector2(480, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rows: Array[String] = ["master", "music", "ambient", "effects", "ui"]
	var labels: Array[String] = ["Master", "Music", "Background", "Effects", "Interface"]
	Sfx.ensure_mix()
	for i in rows.size():
		var y := 64 + i * 62
		var label := Label.new()
		label.text = labels[i]
		label.position = Vector2(36, y)
		label.size = Vector2(160, 22)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color(0.9, 0.84, 0.7))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		settings_root.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = Sfx.mix_linear(rows[i]) * 100.0
		slider.position = Vector2(36, y + 26)
		slider.size = Vector2(408, 22)
		slider.custom_minimum_size = Vector2(408, 22)
		_style_slider(slider)
		slider.value_changed.connect(_on_volume.bind(rows[i]))
		settings_root.add_child(slider)
		vol_sliders[rows[i]] = slider
	var note := Label.new()
	note.text = "The mix is kept on this machine, even if you erase the campaign."
	note.position = Vector2(28, 380)
	note.size = Vector2(424, 32)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.68, 0.62, 0.54))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_root.add_child(note)
	_menu_button(settings_root, "Back", Vector2(150, 412), _close_settings)
	_trim(settings_root)


func _style_slider(slider: HSlider) -> void:
	var track := _box(Color(0.12, 0.1, 0.09), Color(0.4, 0.32, 0.2), 1)
	track.content_margin_left = 0
	track.content_margin_right = 0
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := _box(Color(0.78, 0.6, 0.28), Color(0.9, 0.74, 0.38), 0)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)


func _open_settings() -> void:
	if mode != "settings":
		return_mode = mode
	_seed_volumes()
	_set_mode("settings")


func _close_settings() -> void:
	var back := return_mode
	if back == "" or back == "settings":
		back = "play"
	_set_mode(back)


func _seed_volumes() -> void:
	for key in vol_sliders.keys():
		var slider: HSlider = vol_sliders[key]
		if slider == null:
			continue
		slider.set_value_no_signal(Sfx.mix_linear(str(key)) * 100.0)


func _on_volume(value: float, key: String) -> void:
	Sfx.set_volume(key, value / 100.0)


func _build_ending() -> void:
	ending_root = ColorRect.new()
	ending_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_root.color = Color(0.03, 0.0, 0.02, 0.94)
	ending_root.visible = false
	ending_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ending_root)
	var title := Label.new()
	title.text = "THE HEART STILLS"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -360
	title.offset_top = -210
	title.offset_right = 360
	title.offset_bottom = -150
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.86, 0.18, 0.14))
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.0, 0.0))
	title.add_theme_constant_override("outline_size", 6)
	ending_root.add_child(title)
	ending_title = title
	ending_body = Label.new()
	ending_body.text = "You walked every world.\nThe Heart is still.\nWhat you earned is waiting in the hall."
	ending_body.set_anchors_preset(Control.PRESET_CENTER)
	ending_body.offset_left = -380
	ending_body.offset_top = -120
	ending_body.offset_right = 380
	ending_body.offset_bottom = -20
	ending_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ending_body.add_theme_font_size_override("font_size", 18)
	ending_body.add_theme_color_override("font_color", Color(0.9, 0.82, 0.74))
	ending_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_root.add_child(ending_body)
	var hall := Button.new()
	hall.text = "Return to the hall"
	hall.set_anchors_preset(Control.PRESET_CENTER)
	hall.offset_left = -360
	hall.offset_top = 24
	hall.offset_right = -80
	hall.offset_bottom = 72
	hall.pressed.connect(_ending_hall)
	_style_button(hall)
	hall.add_theme_font_size_override("font_size", 16)
	hall.add_theme_stylebox_override("normal", _box(Color(0.2, 0.07, 0.07), Color(0.82, 0.28, 0.2), 2))
	ending_root.add_child(hall)
	ending_reset = Button.new()
	ending_reset.text = "New campaign"
	ending_reset.set_anchors_preset(Control.PRESET_CENTER)
	ending_reset.offset_left = -70
	ending_reset.offset_top = 24
	ending_reset.offset_right = 150
	ending_reset.offset_bottom = 72
	ending_reset.pressed.connect(_ending_reset)
	_style_button(ending_reset)
	ending_root.add_child(ending_reset)
	var quit := Button.new()
	quit.text = "Quit"
	quit.set_anchors_preset(Control.PRESET_CENTER)
	quit.offset_left = 162
	quit.offset_top = 24
	quit.offset_right = 320
	quit.offset_bottom = 72
	quit.pressed.connect(_quit_game)
	_style_button(quit)
	ending_root.add_child(quit)


func show_ending() -> void:
	ending_reset_arm = false
	if ending_reset:
		ending_reset.text = "New campaign"
	if ending_body:
		ending_body.text = "You walked every world.\nThe Heart is still.\nWhat you earned is waiting in the hall."
	_set_mode("ending")
	Sfx.ui("magic", -6.0, 0.58)
	Sfx.ui("level", -8.0, 0.78)
	Sfx.ui("unlock", -4.0, 0.7)
	if ending_title:
		ending_title.pivot_offset = Vector2(360, 30)
		ending_title.scale = Vector2(1.4, 1.4)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(ending_title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _ending_hall() -> void:
	_set_mode("play")


func _ending_reset() -> void:
	if not ending_reset_arm:
		ending_reset_arm = true
		if ending_reset:
			ending_reset.text = "Erase this save?"
		toast("This wipes the campaign in this save.")
		return
	var dungeon := _dungeon()
	if dungeon:
		dungeon.new_campaign()
	show_title()


func _build_saves() -> void:
	saves_root = _menu_panel(520, 500)
	var title := _center_title(saves_root, "Saves", 22, 16)
	title.size = Vector2(520, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var note := Label.new()
	note.text = "Three campaigns. Sound is shared."
	note.position = Vector2(20, 52)
	note.size = Vector2(480, 22)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.7, 0.66, 0.56))
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	saves_root.add_child(note)
	for i in 3:
		var lab := Label.new()
		lab.position = Vector2(28, 86 + i * 112)
		lab.size = Vector2(464, 40)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_font_size_override("font_size", 14)
		lab.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		saves_root.add_child(lab)
		save_labels.append(lab)
		var play := Button.new()
		play.position = Vector2(28, 132 + i * 112)
		play.custom_minimum_size = Vector2(210, 36)
		play.pressed.connect(_pick_save.bind(i))
		_style_button(play)
		saves_root.add_child(play)
		save_play.append(play)
		var erase := Button.new()
		erase.position = Vector2(262, 132 + i * 112)
		erase.custom_minimum_size = Vector2(210, 36)
		erase.pressed.connect(_erase_save.bind(i))
		_style_button(erase)
		saves_root.add_child(erase)
		save_erase.append(erase)
	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(170, 436)
	back.custom_minimum_size = Vector2(180, 36)
	back.pressed.connect(_close_saves)
	_style_button(back)
	saves_root.add_child(back)
	_trim(saves_root)


func _open_saves() -> void:
	if mode != "saves":
		return_mode = mode
	erase_arm = -1
	_refresh_saves()
	_set_mode("saves")


func _close_saves() -> void:
	erase_arm = -1
	var back := return_mode
	if back == "" or back == "saves":
		back = "play"
	_set_mode(back)


func _refresh_title_save() -> void:
	if title_save == null:
		return
	var info: Dictionary = Campaign.peek(Campaign.active)
	title_save.text = "Save %d — %s" % [Campaign.active + 1, str(info.get("text", "Empty")).replace("\n", " · ")]


func _refresh_saves() -> void:
	for i in save_labels.size():
		var info: Dictionary = Campaign.peek(i)
		var empty := bool(info.get("empty", true))
		var here := i == Campaign.active
		var lab: Label = save_labels[i]
		lab.text = "Save %d%s\n%s" % [i + 1, "  ·  in use" if here else "", str(info.get("text", "Empty"))]
		var play: Button = save_play[i]
		play.text = "Begin" if empty else "Play"
		var erase: Button = save_erase[i]
		erase.text = "Erase?" if erase_arm == i else "Erase"
		erase.disabled = empty


func _store_current() -> void:
	var dungeon := _dungeon()
	if dungeon == null or player == null:
		return
	var info: Dictionary = Campaign.peek(Campaign.active)
	var dirty := not bool(info.get("empty", true))
	if player.diamonds > 0 or dungeon.depth > 0 or dungeon.finale_open or dungeon.finale_done:
		dirty = true
	for flag in dungeon.cleared:
		if bool(flag):
			dirty = true
	var rewind := false
	var remembered := int(dungeon.depth)
	if not dungeon.in_lobby and not bool(dungeon.in_finale):
		dungeon.depth = maxi(0, remembered - 1)
		rewind = true
		dirty = true
	if dirty:
		Campaign.save_run(dungeon, player)
	if rewind:
		dungeon.depth = remembered


func _pick_save(slot: int) -> void:
	var dungeon := _dungeon()
	if dungeon == null or player == null:
		return
	if slot == Campaign.active and not bool(Campaign.peek(slot).get("empty", true)):
		erase_arm = -1
		if return_mode == "title":
			_set_mode("title")
		else:
			_set_mode("play")
		toast("Save %d" % (slot + 1))
		return
	_store_current()
	Campaign.set_active(slot)
	var info: Dictionary = Campaign.peek(slot)
	if bool(info.get("empty", true)):
		dungeon.new_campaign()
	else:
		var save := Campaign.load_run()
		dungeon.apply_campaign(save)
		var kit: Variant = save.get("kit", {})
		if kit is Dictionary and not (kit as Dictionary).is_empty():
			player.import_kit(kit)
		else:
			player.wipe_campaign()
		dungeon.enter_lobby()
	erase_arm = -1
	var back := return_mode
	if back == "pause" or back == "play" or back == "":
		_set_mode("play")
	else:
		_set_mode("title")
	toast("Save %d" % (slot + 1))


func _erase_save(slot: int) -> void:
	if erase_arm != slot:
		erase_arm = slot
		_refresh_saves()
		return
	erase_arm = -1
	var dungeon := _dungeon()
	var killing := slot == Campaign.active
	Campaign.wipe_slot(slot)
	if killing and dungeon:
		dungeon.new_campaign()
	_refresh_saves()
	_refresh_title_save()
	toast("Save %d is clear" % (slot + 1))


func _quit_game() -> void:
	get_tree().quit()
