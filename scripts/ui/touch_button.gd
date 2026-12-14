class_name TouchButton
extends Node2D
## One on-screen button for touchscreens. Holds its input action pressed while a
## finger is on it (multi-touch: each button tracks its own finger), and lets a
## finger slide from one button to another (useful for the d-pad).
## Round buttons show an icon with a translated caption under it; d-pad buttons
## (arrow set) draw a metal arrow pad turned to face their direction.

@export var action: StringName = &""
@export var radius: float = 70.0
## Translation key of the caption under the button, or empty for none.
@export var label_key: String = ""
## Icon drawn on a round button.
@export var icon: Texture2D
## Arrow direction for a d-pad button (Vector2.LEFT, UP...). Zero = round button.
@export var arrow: Vector2 = Vector2.ZERO

const BUTTON: Texture2D = preload("res://assets/ui/button.png")
const BUTTON_PRESSED: Texture2D = preload("res://assets/ui/button_pressed.png")
const ARROW_PAD: Texture2D = preload("res://assets/ui/dpad_arrow.png")
const ARROW_PAD_PRESSED: Texture2D = preload("res://assets/ui/dpad_arrow_pressed.png")
const ICON_SCALE: float = 0.62
const CAPTION_SIZE: int = 24
const TEXT: Color = Color(0.95, 0.88, 0.74)
const OUTLINE: Color = Color(0.1, 0.06, 0.04)

var _finger: int = -1


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and _finger == -1 and _hit(touch.position):
			_press(touch.index)
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _finger:
			_release()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _finger and not _hit(drag.position):
			_release()
		elif _finger == -1 and _hit(drag.position) and not _finger_taken(drag.index):
			_press(drag.index)


func _hit(screen_pos: Vector2) -> bool:
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_pos
	return local.length() <= radius * 1.15


## True if another button of the same group already holds this finger.
func _finger_taken(index: int) -> bool:
	for other: Node in get_tree().get_nodes_in_group(&"touch_button"):
		if other != self and (other as TouchButton)._finger == index:
			return true
	return false


func _press(index: int) -> void:
	_finger = index
	Input.action_press(action)
	queue_redraw()


func _release() -> void:
	_finger = -1
	Input.action_release(action)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE and _finger != -1:
		Input.action_release(action)
	elif what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _ready() -> void:
	add_to_group(&"touch_button")


func _draw() -> void:
	var pressed: bool = _finger != -1
	if arrow != Vector2.ZERO:
		# The pad art points up; turn it to face its direction.
		var pad: Texture2D = ARROW_PAD_PRESSED if pressed else ARROW_PAD
		var h: float = radius * 1.5
		var w: float = pad.get_width() * h / pad.get_height()
		draw_set_transform(Vector2.ZERO, arrow.angle() + PI / 2.0)
		draw_texture_rect(pad, Rect2(-w / 2.0, -h / 2.0, w, h), false)
		draw_set_transform(Vector2.ZERO)
		return
	var d: float = radius * 2.2
	draw_texture_rect(BUTTON_PRESSED if pressed else BUTTON, Rect2(-d / 2.0, -d / 2.0, d, d), false)
	if icon != null:
		var box: float = d * ICON_SCALE * 0.5
		var k: float = box * 2.0 / maxf(icon.get_width(), icon.get_height())
		var size: Vector2 = icon.get_size() * k
		draw_texture_rect(icon, Rect2(-size / 2.0, size), false)
	if label_key != "":
		var font: Font = ThemeDB.fallback_font
		var text: String = tr(label_key).to_upper()
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE).x
		var at: Vector2 = Vector2(-w / 2.0, d / 2.0 + CAPTION_SIZE * 0.9)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, 6, OUTLINE)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, TEXT)
