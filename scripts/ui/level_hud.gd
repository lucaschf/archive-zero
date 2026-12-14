class_name LevelHud
extends CanvasLayer
## In-level HUD: status block, alarm warning, takedown prompt, tutorial hint, short
## toasts (level title, checkpoint), radio dialogue and the end-of-level banner.
## Texts arrive translated.

@onready var status: HudStatus = $Status
@onready var alert_label: Label = $AlertLabel
@onready var takedown_prompt: Label = $TakedownPrompt
@onready var hint_label: Label = $HintLabel
@onready var toast_label: Label = $ToastLabel
@onready var banner: Label = $Banner
@onready var radio: RadioBox = $RadioBox

var _toast_tween: Tween = null


func set_hint(text: String) -> void:
	hint_label.text = text
	hint_label.visible = text != ""


## Shows a line under the alarm warning for a few seconds, then fades it out.
func toast(text: String, seconds: float) -> void:
	if _toast_tween:
		_toast_tween.kill()
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_label.visible = true
	_toast_tween = create_tween()
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)
	_toast_tween.tween_callback(toast_label.hide)


func show_banner(text: String) -> void:
	banner.text = text
	banner.modulate.a = 0.0
	banner.visible = true
	create_tween().tween_property(banner, "modulate:a", 1.0, 0.5)
