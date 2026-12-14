class_name IllustrationScene
extends Control
## A still illustration with captions, between acts (opening, end of each act, ending).
## The picture slowly drifts and zooms; each caption is typed at the bottom and waits for
## the player. Interact, jump, Enter or a tap: the first press finishes the caption, the
## next one goes on. Pause or Escape skips to the next scene.

const CHARS_PER_SECOND: float = 38.0
const FADE: float = 0.8
const DRIFT_TIME: float = 40.0
const DRIFT_ZOOM: float = 1.08
const ADVANCE_ACTIONS: Array[StringName] = [&"interact", &"jump", &"ui_accept"]
const SKIP_ACTIONS: Array[StringName] = [&"pause", &"ui_cancel"]
## Music level once faded in; it fades from silence at the start and back out on leaving.
const MUSIC_DB: float = -12.0
const MUSIC_FADE_IN: float = 2.5

## Translation keys of the captions, in order.
@export var captions: Array[String] = []
@export_file("*.tscn") var next_scene: String = ""

var _index: int = -1
var _typed: float = 0.0
var _leaving: bool = false

@onready var _picture: TextureRect = %Picture
@onready var _caption: Label = %Caption
@onready var _prompt: Label = %Prompt
@onready var _skip: Label = %Skip
@onready var _fader: ColorRect = %Fader
@onready var _music: AudioStreamPlayer = get_node_or_null(^"%Music")


func _ready() -> void:
	_skip.text = tr("PROMPT_SKIP").format({"key": InputDevice.label(&"pause")})
	_picture.pivot_offset = _picture.size * Vector2(0.4, 0.5)
	_picture.clip_contents = true
	var drift: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	drift.tween_property(_picture, "scale", Vector2.ONE * DRIFT_ZOOM, DRIFT_TIME)
	drift.tween_property(_picture, "position:x", _picture.position.x - 60.0, DRIFT_TIME)
	_fader.color.a = 1.0
	create_tween().tween_property(_fader, "color:a", 0.0, FADE)
	Music.stop(0.5)
	if _music:
		_music.volume_db = -60.0
		_music.play()
		create_tween().tween_property(_music, "volume_db", MUSIC_DB, MUSIC_FADE_IN)
	_next()


func _process(delta: float) -> void:
	if _index < 0 or _index >= captions.size():
		return
	var total: float = float(_caption.text.length())
	if _typed < total:
		_typed = minf(_typed + CHARS_PER_SECOND * delta, total)
		_caption.visible_ratio = _typed / total
	_prompt.visible = _typed >= total


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	for action: StringName in SKIP_ACTIONS:
		if event.is_action_pressed(action, false):
			get_viewport().set_input_as_handled()
			_leave()
			return
	var pressed: bool = false
	for action: StringName in ADVANCE_ACTIONS:
		if event.is_action_pressed(action, false):
			pressed = true
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if pressed:
		get_viewport().set_input_as_handled()
		advance()


## Same as pressing the advance button.
func advance() -> void:
	if _typed < _caption.text.length():
		_typed = _caption.text.length()
		_caption.visible_ratio = 1.0
	else:
		_next()


func _next() -> void:
	_index += 1
	if _index >= captions.size():
		_leave()
		return
	_caption.text = tr(captions[_index])
	_caption.visible_ratio = 0.0
	_typed = 0.0
	_prompt.visible = false
	_prompt.text = tr("PROMPT_CONTINUE_TOUCH") if InputDevice.using_touch \
		else tr("PROMPT_CONTINUE").format({"key": InputDevice.label(&"interact")})


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_fader, "color:a", 1.0, FADE)
	if _music:
		tween.tween_property(_music, "volume_db", -60.0, FADE)
	tween = tween.chain()
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(next_scene))
