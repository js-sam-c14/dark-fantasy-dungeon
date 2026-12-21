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
var title_root: Control
var inventory_root: Panel
var inv_weapon_panels: Array = []
var inv_weapon_icons: Array = []
var inv_weapon_names: Array = []
var inv_pips: Array = []
var inv_tali_panels: Array = []
var inv_tali_icons: Array = []
var inv_tali_names: Array = []
var stim_panel: Panel
var vial_panel: Panel
var stim_label: Label
var vial_label: Label
var drag_label: Label
var drag_kind := ""
var drag_index := -1
var mode := "play"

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
	_on_health(player.health, player.max_health)
	_on_spirit(player.spirit, player.max_spirit)
	_on_stamina(player.stamina, player.max_stamina)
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
	depth_label = _label(Vector2(22, 60), 13, Color(0.86, 0.8, 0.66))
	depth_label.text = "FLOOR 1"

	_build_hotbar()
	_build_consumable()
	prompt_label = _anchored_label(Control.PRESET_CENTER_BOTTOM, Vector2(-180, -36), Vector2(180, -12), 15)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label = _anchored_label(Control.PRESET_CENTER_TOP, Vector2(-220, 18), Vector2(220, 48), 16)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	_build_boss()
	_build_chest()
	_build_pause()
	_build_death()
	_build_title()
	_build_inventory()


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
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(Color(0.1, 0.09, 0.12), Color(0.55, 0.44, 0.26), 1))
	button.add_theme_stylebox_override("hover", _box(Color(0.18, 0.14, 0.16), Color(0.82, 0.68, 0.38), 1))
	button.add_theme_stylebox_override("pressed", _box(Color(0.08, 0.07, 0.09), Color(0.7, 0.56, 0.3), 1))
	button.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82))
	button.add_theme_color_override("font_hover_color", Color(1, 0.96, 0.88))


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
	boss_box.offset_top = 14
	boss_box.offset_right = 180
	boss_box.offset_bottom = 48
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
	chest_root.offset_left = -300
	chest_root.offset_top = -140
	chest_root.offset_right = 300
	chest_root.offset_bottom = 140
	chest_root.visible = false
	chest_root.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.97), Color(0.7, 0.56, 0.28), 1))
	add_child(chest_root)
	var title := Label.new()
	title.text = "Choose one"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 14)
	title.size = Vector2(600, 28)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
	chest_root.add_child(title)
	for i in 2:
		var button := Button.new()
		button.position = Vector2(24 + i * 286, 54)
		button.custom_minimum_size = Vector2(266, 150)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_pick_reward.bind(i))
		_style_button(button)
		chest_root.add_child(button)
		chest_buttons.append(button)


func _menu_panel(wide: float, tall: float) -> Panel:
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -wide * 0.5
	panel.offset_top = -tall * 0.5
	panel.offset_right = wide * 0.5
	panel.offset_bottom = tall * 0.5
	panel.add_theme_stylebox_override("panel", _box(Color(0.04, 0.035, 0.05, 0.96), Color(0.55, 0.44, 0.26), 1))
	panel.visible = false
	add_child(panel)
	return panel


func _build_pause() -> void:
	pause_root = _menu_panel(360, 280)
	var title := _center_title(pause_root, "Paused", 22, 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body := Label.new()
	body.text = "WASD move   Shift sprint   Space dodge\nLMB / RMB attack   Wheel weapons\nE use   F inventory   Q item   T talisman"
	body.position = Vector2(28, 58)
	body.size = Vector2(304, 70)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", Color(0.8, 0.76, 0.68))
	pause_root.add_child(body)
	var resume := Button.new()
	resume.text = "Resume"
	resume.position = Vector2(90, 150)
	resume.custom_minimum_size = Vector2(180, 36)
	resume.pressed.connect(_resume)
	_style_button(resume)
	pause_root.add_child(resume)
	var restart := Button.new()
	restart.text = "New run"
	restart.position = Vector2(90, 198)
	restart.custom_minimum_size = Vector2(180, 36)
	restart.pressed.connect(_restart)
	_style_button(restart)
	pause_root.add_child(restart)


func _build_death() -> void:
	death_root = ColorRect.new()
	death_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_root.color = Color(0.03, 0.0, 0.0, 0.9)
	death_root.visible = false
	death_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(death_root)
	var title := Label.new()
	title.text = "YOU DIED"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -220
	title.offset_top = -170
	title.offset_right = 220
	title.offset_bottom = -110
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.72, 0.08, 0.08))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 6)
	death_root.add_child(title)
	death_floor = Label.new()
	death_floor.set_anchors_preset(Control.PRESET_CENTER)
	death_floor.offset_left = -260
	death_floor.offset_top = -100
	death_floor.offset_right = 260
	death_floor.offset_bottom = -40
	death_floor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_floor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	death_floor.add_theme_font_size_override("font_size", 16)
	death_floor.add_theme_color_override("font_color", Color(0.9, 0.82, 0.76))
	death_root.add_child(death_floor)
	var controls := _controls_label()
	controls.set_anchors_preset(Control.PRESET_CENTER)
	controls.offset_left = -250
	controls.offset_top = -20
	controls.offset_right = 250
	controls.offset_bottom = 90
	death_root.add_child(controls)
	var again := Button.new()
	again.text = "New run"
	again.set_anchors_preset(Control.PRESET_CENTER)
	again.offset_left = -80
	again.offset_top = 110
	again.offset_right = 80
	again.offset_bottom = 148
	again.pressed.connect(_restart)
	_style_button(again)
	death_root.add_child(again)


func _build_title() -> void:
	title_root = ColorRect.new()
	title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_root.color = Color(0.02, 0.015, 0.02, 0.94)
	title_root.visible = false
	title_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(title_root)
	var title := Label.new()
	title.text = "GRAVE LIGHT"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -280
	title.offset_top = -230
	title.offset_right = 280
	title.offset_bottom = -170
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.9, 0.78, 0.55))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 6)
	title_root.add_child(title)
	var bio := Label.new()
	bio.text = "Under a dead chapel, the crypt keeps no maps. Take a weapon, spend spirit on magic, and keep a talisman close. Floors get meaner as you descend. Every fifth floor, a warden guards the stair."
	bio.set_anchors_preset(Control.PRESET_CENTER)
	bio.offset_left = -280
	bio.offset_top = -160
	bio.offset_right = 280
	bio.offset_bottom = -70
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bio.add_theme_font_size_override("font_size", 15)
	bio.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))
	title_root.add_child(bio)
	var controls := _controls_label()
	controls.set_anchors_preset(Control.PRESET_CENTER)
	controls.offset_left = -280
	controls.offset_top = -60
	controls.offset_right = 280
	controls.offset_bottom = 70
	title_root.add_child(controls)
	var begin := Button.new()
	begin.text = "Descend"
	begin.set_anchors_preset(Control.PRESET_CENTER)
	begin.offset_left = -90
	begin.offset_top = 90
	begin.offset_right = 90
	begin.offset_bottom = 132
	begin.pressed.connect(_begin)
	_style_button(begin)
	title_root.add_child(begin)


func _controls_label() -> Label:
	var label := Label.new()
	label.text = "WASD move    Shift sprint    Space dodge\nMouse aim    LMB quick    RMB heavy\nWheel or 1 2 3 weapons    E interact\nF inventory    Q item    R switch item\nT talisman    G drop    Esc pause"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
	return label


func _center_title(parent: Control, text: String, size: int, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0, y)
	label.size = Vector2(360, 32)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
	parent.add_child(label)
	return label


func _build_inventory() -> void:
	inventory_root = Panel.new()
	inventory_root.set_anchors_preset(Control.PRESET_CENTER)
	inventory_root.offset_left = -450
	inventory_root.offset_top = -270
	inventory_root.offset_right = 450
	inventory_root.offset_bottom = 270
	inventory_root.visible = false
	inventory_root.add_theme_stylebox_override("panel", _box(Color(0.045, 0.04, 0.055, 0.98), Color(0.58, 0.46, 0.26), 1))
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
		var y := 56 + i * 128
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
		var name := Label.new()
		name.position = Vector2(108, y)
		name.size = Vector2(360, 22)
		name.add_theme_font_size_override("font_size", 15)
		name.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
		inventory_root.add_child(name)
		var pip_rows: Array = []
		for s in 4:
			var lab := Label.new()
			lab.text = STAT_NAMES[s]
			lab.position = Vector2(108, y + 24 + s * 16)
			lab.add_theme_font_size_override("font_size", 11)
			lab.add_theme_color_override("font_color", Color(0.62, 0.58, 0.52))
			inventory_root.add_child(lab)
			var row: Array = []
			for p in 10:
				var pip := ColorRect.new()
				pip.position = Vector2(188 + p * 14, y + 28 + s * 16)
				pip.size = Vector2(10, 8)
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pip.color = Color(0.16, 0.14, 0.14)
				inventory_root.add_child(pip)
				row.append(pip)
			pip_rows.append(row)
		inv_weapon_panels.append(panel)
		inv_weapon_icons.append(icon)
		inv_weapon_names.append(name)
		inv_pips.append(pip_rows)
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
	an.size = Vector2(180, 36)
	an.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	an.add_theme_font_size_override("font_size", 12)
	an.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
	inventory_root.add_child(an)
	var bn := Label.new()
	bn.position = Vector2(620, 206)
	bn.size = Vector2(180, 36)
	bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bn.add_theme_font_size_override("font_size", 12)
	bn.add_theme_color_override("font_color", Color(0.7, 0.68, 0.64))
	inventory_root.add_child(bn)
	inv_tali_names = [an, bn]
	stim_panel = _item_card(Vector2(620, 270), "Stimpack")
	vial_panel = _item_card(Vector2(760, 270), "Vial")
	stim_label = stim_panel.get_child(1)
	vial_label = vial_panel.get_child(1)
	drag_label = Label.new()
	drag_label.visible = false
	drag_label.add_theme_font_size_override("font_size", 13)
	drag_label.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	drag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(drag_label)


func _item_card(pos: Vector2, title: String) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = Vector2(120, 64)
	panel.custom_minimum_size = Vector2(120, 64)
	inventory_root.add_child(panel)
	var name := Label.new()
	name.text = title
	name.position = Vector2(8, 6)
	name.add_theme_font_size_override("font_size", 12)
	name.add_theme_color_override("font_color", Color(0.9, 0.86, 0.76))
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(name)
	var count := Label.new()
	count.position = Vector2(8, 28)
	count.add_theme_font_size_override("font_size", 16)
	count.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(count)
	return panel


func _process(delta: float) -> void:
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
	if pain and pain.color.a > 0.0:
		var c := pain.color
		c.a = move_toward(c.a, 0.0, delta * 0.7)
		pain.color = c
	if drag_label and drag_kind != "":
		drag_label.visible = true
		drag_label.global_position = get_viewport().get_mouse_position() + Vector2(14, 12)
	elif drag_label:
		drag_label.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and mode == "inventory":
		if event.pressed:
			var hit := _ui_hit()
			var kind := str(hit.get("kind", ""))
			var index := int(hit.get("index", -1))
			if kind == "item":
				if player:
					player.selected_item = "stimpack" if index == 0 else "spirit_vial"
					player.inventory_changed.emit()
				drag_kind = ""
			elif kind == "weapon":
				drag_kind = kind
				drag_index = index
				drag_label.text = "Swap"
				if player:
					player.select_weapon(index)
			elif kind == "talisman":
				drag_kind = kind
				drag_index = index
				drag_label.text = "Swap"
		elif drag_kind != "":
			var hit2 := _ui_hit()
			var kind2 := str(hit2.get("kind", ""))
			var index2 := int(hit2.get("index", -1))
			if player and kind2 == drag_kind and index2 >= 0 and index2 != drag_index:
				if drag_kind == "weapon":
					player.swap_weapons(drag_index, index2)
				else:
					player.swap_talismans(_tali_real(drag_index), _tali_real(index2))
			drag_kind = ""
			drag_index = -1
		return
	if event.is_action_pressed("inventory"):
		if mode == "play":
			_set_mode("inventory")
		elif mode == "inventory":
			_set_mode("play")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if mode == "inventory":
			_set_mode("play")
		elif mode == "play":
			_set_mode("pause")
		elif mode == "pause":
			_set_mode("play")
		get_viewport().set_input_as_handled()


func _ui_hit() -> Dictionary:
	var mp := get_viewport().get_mouse_position()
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


func _tali_real(ui_index: int) -> int:
	if player == null:
		return ui_index
	if ui_index == 0:
		return player.active_talisman
	return 1 - player.active_talisman


func _set_mode(next: String) -> void:
	mode = next
	if title_root:
		title_root.visible = next == "title"
	if pause_root:
		pause_root.visible = next == "pause"
	if death_root:
		death_root.visible = next == "dead"
	if chest_root:
		chest_root.visible = next == "chest"
	if inventory_root:
		inventory_root.visible = next == "inventory"
	if next != "inventory":
		drag_kind = ""
	get_tree().paused = next != "play"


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
	var reached := 1
	var dungeon := get_tree().get_first_node_in_group("dungeon")
	if dungeon:
		reached = dungeon.depth
	death_floor.text = "Floor %d\nA crypt with no map. Death ends the run.\nThe crypt resets. Every foe is waiting again." % reached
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
			iname.text = str(w.get("name", "Weapon"))
			iname.add_theme_color_override("font_color", ItemDB.rarity_color(str(w.get("rarity", "common"))))
			var stats: Dictionary = ItemDB.weapon_stats(w)
			for s in 4:
				var score := int(round(float(stats.get(STATS[s], 0.0))))
				var row: Array = inv_pips[i][s]
				for p in 10:
					var pip: ColorRect = row[p]
					pip.color = Color(0.78, 0.62, 0.32) if p < score else Color(0.16, 0.14, 0.15)
		else:
			iname.text = "Empty"
			iname.add_theme_color_override("font_color", Color(0.55, 0.52, 0.48))
			for s in 4:
				var row: Array = inv_pips[i][s]
				for p in 10:
					var pip: ColorRect = row[p]
					pip.color = Color(0.16, 0.14, 0.15)
	_paint_talisman(0, true)
	_paint_talisman(1, false)
	var item_id := player.selected_item
	var count := int(player.consumables.get(item_id, 0))
	var icon_key := "stim" if item_id == "stimpack" else "vial"
	var ipath := ItemDB.icon_path(icon_key)
	consumable_icon.texture = load(ipath) if ResourceLoader.exists(ipath) else null
	var pretty := "Stim" if item_id == "stimpack" else "Vial"
	consumable_label.text = "Q  %s  x%d" % [pretty, count]
	if stim_label:
		stim_label.text = "x%d" % int(player.consumables.get("stimpack", 0))
	if vial_label:
		vial_label.text = "x%d" % int(player.consumables.get("spirit_vial", 0))
	var sel_stim := item_id == "stimpack"
	if stim_panel:
		stim_panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.07, 0.06), Color(0.8, 0.66, 0.34) if sel_stim else Color(0.35, 0.3, 0.24), 2 if sel_stim else 1))
	if vial_panel:
		vial_panel.add_theme_stylebox_override("panel", _box(Color(0.06, 0.07, 0.1), Color(0.55, 0.7, 0.95) if not sel_stim else Color(0.35, 0.32, 0.28), 2 if not sel_stim else 1))


func _paint_weapon(panel: Panel, icon: TextureRect, w, selected: bool, base_w: int) -> void:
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
		border = border.lightened(0.28)
	panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.06, 0.94), border, base_w + (1 if selected else 0)))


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
		var path := ItemDB.icon_path("talisman")
		var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
		hud_icon.texture = tex
		inv_icon.texture = tex
		hud_icon.modulate = border
		inv_icon.modulate = border
		inv_tali_names[ui_index].text = str(item.get("name", "Talisman"))
	else:
		hud_icon.texture = null
		inv_icon.texture = null
		inv_tali_names[ui_index].text = "Empty"
	if active:
		border = border.lightened(0.2)
	var thickness := 3 if active else 1
	hud_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.94), border, thickness))
	inv_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.07, 0.94), border, thickness))


func set_depth(value: int) -> void:
	depth_label.text = "FLOOR %d" % value


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_time = 2.2


func set_boss_name(value: String) -> void:
	boss_title.text = value


func on_boss_health(current: float, maximum: float) -> void:
	boss_max = maximum
	boss_target = current


func reveal_boss(show: bool) -> void:
	if mode == "dead" or mode == "title":
		show = false
	boss_box.visible = show


func open_chest(chest, rewards: Array) -> void:
	if mode != "play" or rewards.size() < 2:
		return
	pending_chest = chest
	for i in 2:
		var reward: Dictionary = rewards[i]
		var button: Button = chest_buttons[i]
		button.text = ItemDB.describe(reward)
		button.add_theme_color_override("font_color", ItemDB.rarity_color(str(reward.get("rarity", "common"))))
	_set_mode("chest")


func _pick_reward(index: int) -> void:
	if pending_chest and is_instance_valid(pending_chest):
		pending_chest.resolve(index)
	pending_chest = null
	if mode == "chest":
		_set_mode("play")


func _begin() -> void:
	_set_mode("play")


func _resume() -> void:
	_set_mode("play")


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
