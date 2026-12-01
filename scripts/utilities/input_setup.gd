class_name InputSetup
extends RefCounted
## Registers the default input map (keyboard/mouse + controller) from the build bible.
## Registered in code so remapping can later rewrite events at runtime.


static func register_defaults() -> void:
	_key(&"move_up", [KEY_W, KEY_UP])
	_key(&"move_down", [KEY_S, KEY_DOWN])
	_key(&"move_left", [KEY_A, KEY_LEFT])
	_key(&"move_right", [KEY_D, KEY_RIGHT])
	_axis(&"move_up", JOY_AXIS_LEFT_Y, -1.0)
	_axis(&"move_down", JOY_AXIS_LEFT_Y, 1.0)
	_axis(&"move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis(&"move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis(&"aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis(&"aim_down", JOY_AXIS_RIGHT_Y, 1.0)
	_axis(&"aim_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis(&"aim_right", JOY_AXIS_RIGHT_X, 1.0)

	_mouse(&"throw", MOUSE_BUTTON_LEFT)
	_axis(&"throw", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_mouse(&"catch", MOUSE_BUTTON_RIGHT)
	_axis(&"catch", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_key(&"dodge", [KEY_SHIFT, KEY_CTRL])
	_joy(&"dodge", JOY_BUTTON_B)
	_key(&"jump", [KEY_SPACE])
	_joy(&"jump", JOY_BUTTON_A)
	_joy(&"sprint", JOY_BUTTON_LEFT_STICK)
	_key(&"pickup", [KEY_E])
	_joy(&"pickup", JOY_BUTTON_X)
	_key(&"pass", [KEY_Q])
	_joy(&"pass", JOY_BUTTON_RIGHT_SHOULDER)
	_key(&"rhythm", [KEY_F])
	_joy(&"rhythm", JOY_BUTTON_LEFT_SHOULDER)
	_key(&"super", [KEY_G])
	_joy(&"super", JOY_BUTTON_DPAD_UP)
	_key(&"switch", [KEY_TAB])
	_joy(&"switch", JOY_BUTTON_DPAD_LEFT)
	_joy(&"switch", JOY_BUTTON_DPAD_RIGHT)
	_key(&"taunt", [KEY_T])
	_joy(&"taunt", JOY_BUTTON_DPAD_DOWN)
	_key(&"pause", [KEY_ESCAPE])
	_joy(&"pause", JOY_BUTTON_START)
	_key(&"toggle_help", [KEY_F1])

	# Menu navigation: Godot's defaults have no controller button for accept/cancel.
	_joy(&"ui_accept", JOY_BUTTON_A)
	_joy(&"ui_cancel", JOY_BUTTON_B)
	_joy(&"ui_focus_next", JOY_BUTTON_RIGHT_SHOULDER)
	_joy(&"ui_focus_prev", JOY_BUTTON_LEFT_SHOULDER)


static func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)


static func _key(action: StringName, keys: Array) -> void:
	_ensure(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


static func _mouse(action: StringName, button: MouseButton) -> void:
	_ensure(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


static func _joy(action: StringName, button: JoyButton) -> void:
	_ensure(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


static func _axis(action: StringName, axis: JoyAxis, value: float) -> void:
	_ensure(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)
