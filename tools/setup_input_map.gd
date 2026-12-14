extends SceneTree
## Writes the game's input actions into project.godot (keyboard + gamepad).
## Run: godot --headless --path . --script res://tools/setup_input_map.gd
## Idempotent: running it again rewrites the same actions.

const DEADZONE: float = 0.3


func _init() -> void:
	var actions: Dictionary = {
		"move_left": [_key(KEY_LEFT), _key(KEY_A), _joy_button(JOY_BUTTON_DPAD_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_key(KEY_RIGHT), _key(KEY_D), _joy_button(JOY_BUTTON_DPAD_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0)],
		"move_up": [_key(KEY_UP), _key(KEY_W), _joy_button(JOY_BUTTON_DPAD_UP), _joy_axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_down": [_key(KEY_DOWN), _key(KEY_S), _joy_button(JOY_BUTTON_DPAD_DOWN), _joy_axis(JOY_AXIS_LEFT_Y, 1.0)],
		"jump": [_key(KEY_SPACE), _joy_button(JOY_BUTTON_A)],
		"crouch": [_key(KEY_C), _joy_button(JOY_BUTTON_B)],
		"roll": [_key(KEY_SHIFT), _key(KEY_I), _joy_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)],
		"punch": [_key(KEY_J), _joy_button(JOY_BUTTON_X)],
		"kick": [_key(KEY_K), _joy_button(JOY_BUTTON_Y)],
		"shoot": [_key(KEY_L), _joy_button(JOY_BUTTON_RIGHT_SHOULDER), _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		"grenade": [_key(KEY_O), _key(KEY_G), _joy_button(JOY_BUTTON_RIGHT_STICK)],
		"interact": [_key(KEY_E), _joy_button(JOY_BUTTON_LEFT_SHOULDER)],
		"pause": [_key(KEY_ESCAPE), _joy_button(JOY_BUTTON_START)],
	}
	for action: String in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": DEADZONE, "events": actions[action]})
	var err: Error = ProjectSettings.save()
	print("input map saved: ", error_string(err))
	quit(0 if err == OK else 1)


func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.device = -1  # any device
	ev.physical_keycode = code
	return ev


func _joy_button(button: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = -1
	ev.button_index = button
	return ev


func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.device = -1
	ev.axis = axis
	ev.axis_value = value
	return ev
