class_name RadioBox
extends Control
## Radio dialogue in the HUD: speaker portrait, name and the line typed out letter by
## letter. Lines advance on their own so play never stops. Kaia's portrait comes from
## her portrait sheet; Echo's is static (a shader) until Act IV.

signal finished

const PORTRAITS: Texture2D = preload("res://assets/sprites/characters/kaia/kaia_portraits/kaia_portraits_sheet.png")
const PORTRAIT_CELL: Vector2 = Vector2(243, 272)
const CHARS_PER_SECOND: float = 40.0
const HOLD_BASE: float = 1.4  # seconds a fully typed line stays up...
const HOLD_PER_CHAR: float = 0.025  # ...plus this per character, so long lines can be read
const FADE: float = 0.25
const KAIA_TEXT: Color = Color(0.95, 0.88, 0.74)
const ECHO_TEXT: Color = Color(0.72, 0.9, 0.88)

var _queue: Array[RadioLine] = []
var _line: RadioLine = null
var _typed: float = 0.0
var _hold: float = 0.0

@onready var _portrait: TextureRect = %Portrait
@onready var _static: ColorRect = %Static
@onready var _name: Label = %Name
@onready var _text: Label = %Text


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_portrait.texture = AtlasTexture.new()
	(_portrait.texture as AtlasTexture).atlas = PORTRAITS


func is_playing() -> bool:
	return _line != null


## Queues a conversation; it starts at once if the radio is idle.
func play(conversation: RadioConversation) -> void:
	_queue.append_array(conversation.lines)
	if _line == null:
		_show()
		_next()


func _process(delta: float) -> void:
	if _line == null:
		return
	var total: float = float(_text.text.length())
	if _typed < total:
		_typed = minf(_typed + CHARS_PER_SECOND * delta, total)
		_text.visible_ratio = _typed / total
		return
	_hold -= delta
	if _hold <= 0.0:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_line = null
		var tween: Tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, FADE)
		tween.tween_callback(hide)
		finished.emit()
		return
	_line = _queue.pop_front()
	var echo: bool = _line.speaker == RadioLine.Speaker.ECHO
	_static.visible = echo
	_portrait.visible = not echo
	if not echo:
		var side: float = PORTRAIT_CELL.x  # square crop of the head from the bust portrait
		(_portrait.texture as AtlasTexture).region = Rect2(int(_line.mood) * PORTRAIT_CELL.x, 0.0, side, side)
	_name.text = tr(_line.name_key).to_upper()
	_text.text = tr(_line.text_key)
	_text.add_theme_color_override(&"font_color", ECHO_TEXT if echo else KAIA_TEXT)
	_text.visible_ratio = 0.0
	_typed = 0.0
	_hold = HOLD_BASE + HOLD_PER_CHAR * _text.text.length()


func _show() -> void:
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)
