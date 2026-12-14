class_name TouchButton
extends Node2D
## One on-screen button for touchscreens. Holds its input action pressed while a
## finger is on it (multi-touch: each button tracks its own finger), and lets a
## finger slide from one button to another (useful for the d-pad).

@export var action: StringName = &""
@export var radius: float = 70.0
## Translation key shown in the middle, or empty to draw an arrow instead.
@export var label_key: String = ""
## Arrow direction when label_key is empty (Vector2.LEFT, UP...).
@export var arrow: Vector2 = Vector2.ZERO

const FILL: Color = Color(0.08, 0.05, 0.04, 0.55)
const FILL_PRESSED: Color = Color(0.85, 0.42, 0.16, 0.6)
const RING: Color = Color(1.0, 0.85, 0.7, 0.55)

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
	draw_circle(Vector2.ZERO, radius, FILL_PRESSED if _finger != -1 else FILL)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, RING, 3.0, true)
	if label_key != "":
		var font: Font = ThemeDB.fallback_font
		var size: int = 30
		var text: String = tr(label_key)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, Vector2(-w / 2.0, size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, RING)
	elif arrow != Vector2.ZERO:
		var d: Vector2 = arrow.normalized() * radius * 0.45
		var side: Vector2 = d.orthogonal() * 0.8
		draw_colored_polygon(PackedVector2Array([d, -d * 0.5 + side, -d * 0.5 - side]), RING)
