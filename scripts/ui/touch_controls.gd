extends CanvasLayer
## On-screen controls for phones and touch browsers. Shown only on devices with a
## touchscreen, and hidden while a gamepad is the last device used.


var _web_touch: bool = false


func _ready() -> void:
	if OS.has_feature("web"):
		# The browser knows better than the engine whether a finger can reach the page.
		_web_touch = bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || 'ontouchstart' in window", true))
	InputDevice.device_changed.connect(func(_pad: bool) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	var touch_device: bool = DisplayServer.is_touchscreen_available() or InputDevice.using_touch \
		or OS.has_feature("mobile") or _web_touch
	visible = touch_device and not InputDevice.using_gamepad
