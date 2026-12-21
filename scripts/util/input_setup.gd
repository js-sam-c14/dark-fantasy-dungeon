extends RefCounted
class_name InputSetup

static func install() -> void:
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("move_up", KEY_W)
	_key("move_down", KEY_S)
	_add_key("move_left", KEY_LEFT)
	_add_key("move_right", KEY_RIGHT)
	_add_key("move_up", KEY_UP)
	_add_key("move_down", KEY_DOWN)
	_key("dodge", KEY_SPACE)
	_key("interact", KEY_E)
	_key("weapon_1", KEY_1)
	_key("weapon_2", KEY_2)
	_key("weapon_3", KEY_3)
	_key("use_consumable", KEY_Q)
	_key("switch_talisman", KEY_T)
	_key("cycle_consumable", KEY_R)
	_key("drop_weapon", KEY_G)
	_key("pause", KEY_ESCAPE)
	_key("sprint", KEY_SHIFT)
	_key("inventory", KEY_F)
	_mouse("heavy_attack", MOUSE_BUTTON_MIDDLE)
	_mouse("quick_attack", MOUSE_BUTTON_LEFT)
	_mouse("use_consumable", MOUSE_BUTTON_RIGHT)
	_mouse("weapon_next", MOUSE_BUTTON_WHEEL_UP)
	_mouse("weapon_prev", MOUSE_BUTTON_WHEEL_DOWN)


static func _add_key(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)


static func _key(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	else:
		InputMap.action_erase_events(action)
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)


static func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	else:
		InputMap.action_erase_events(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)
