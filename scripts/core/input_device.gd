extends Node
## Autoload "InputDevice": remembers whether the player last used the keyboard or a
## gamepad (and which family), so on-screen prompts name the right button, and
## drives gamepad rumble.
##
## Godot maps Xbox, PlayStation and most other controllers to the same SDL layout
## (JOY_BUTTON_A = Xbox A = PlayStation Cross), so the input map needs one binding
## per action; only the label shown to the player changes.

signal device_changed(using_gamepad: bool)

enum Family { XBOX, PLAYSTATION, NINTENDO }

const XBOX_NAMES: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View", JOY_BUTTON_RIGHT_STICK: "RS",
}
const PLAYSTATION_NAMES: Dictionary = {
	JOY_BUTTON_A: "✕", JOY_BUTTON_B: "○", JOY_BUTTON_X: "□", JOY_BUTTON_Y: "△",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Share", JOY_BUTTON_RIGHT_STICK: "R3",
}
const NINTENDO_NAMES: Dictionary = {
	JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X",
	JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
	JOY_BUTTON_START: "+", JOY_BUTTON_BACK: "-", JOY_BUTTON_RIGHT_STICK: "R3",
}
## D-pad buttons have no glyph in every font: they get translated names.
const DPAD_KEYS: Dictionary = {
	JOY_BUTTON_DPAD_UP: "PAD_DPAD_UP", JOY_BUTTON_DPAD_DOWN: "PAD_DPAD_DOWN",
	JOY_BUTTON_DPAD_LEFT: "PAD_DPAD_LEFT", JOY_BUTTON_DPAD_RIGHT: "PAD_DPAD_RIGHT",
}
## Virtual actions for hints: a pair of directions shown as one label.
## On a gamepad they read "stick or D-pad"; on a keyboard, both keys.
const PAIRS: Dictionary = {
	&"move": [&"move_left", &"move_right"],
	&"climb": [&"move_up", &"move_down"],
}
const STICK_THRESHOLD: float = 0.5

var using_gamepad: bool = false
## True when the last input came from a touchscreen (on-screen buttons).
var using_touch: bool = false
var family: Family = Family.XBOX
var _device: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Input.get_connected_joypads().is_empty():
		_device = Input.get_connected_joypads()[0]
		family = family_of(_device)


func _input(event: InputEvent) -> void:
	var pad: bool
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) < STICK_THRESHOLD:
			return
		pad = true
	elif event is InputEventScreenTouch:
		if not using_touch or using_gamepad:
			using_touch = true
			using_gamepad = false
			device_changed.emit(false)
		return
	elif event is InputEventKey or event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return  # mouse events synthesized from touches
		pad = false
		if using_touch:
			using_touch = false
			if not using_gamepad:
				device_changed.emit(false)
	else:
		return
	if pad:
		_device = event.device
		family = family_of(_device)
	if pad != using_gamepad:
		using_gamepad = pad
		device_changed.emit(pad)


static func family_of(device: int) -> Family:
	var name: String = Input.get_joy_name(device).to_lower()
	for hint: String in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if hint in name:
			return Family.PLAYSTATION
	for hint: String in ["nintendo", "switch", "joy-con", "pro controller"]:
		if hint in name:
			return Family.NINTENDO
	return Family.XBOX


## Label of the first binding of `action` for the device in use ("E", "X", "□"...).
func label(action: StringName) -> String:
	if PAIRS.has(action):
		var pair: Array = PAIRS[action]
		if using_gamepad and not using_touch:
			return tr("PAD_STICK_OR_DPAD")
		return "%s %s" % [label(pair[0]), label(pair[1])]
	if using_touch:
		var key: String = "TOUCH_" + String(action).to_upper()
		if TranslationServer.translate(key) != key:
			return tr(key)
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	if using_gamepad:
		for ev: InputEvent in events:
			var button: InputEventJoypadButton = ev as InputEventJoypadButton
			if button:
				var names: Dictionary = XBOX_NAMES
				if family == Family.PLAYSTATION:
					names = PLAYSTATION_NAMES
				elif family == Family.NINTENDO:
					names = NINTENDO_NAMES
				if names.has(button.button_index):
					return str(names[button.button_index])
				if DPAD_KEYS.has(button.button_index):
					return tr(DPAD_KEYS[button.button_index])
	for ev: InputEvent in events:
		var key: InputEventKey = ev as InputEventKey
		if key:
			var code: Key = KEY_NONE
			if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):  # unsupported there
				code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			return OS.get_keycode_string(code if code != KEY_NONE else key.physical_keycode)
	return "?"


## Short rumble on the active gamepad; no-op on keyboard.
func rumble(weak: float, strong: float, seconds: float) -> void:
	if using_gamepad:
		Input.start_joy_vibration(_device, weak, strong, seconds)
