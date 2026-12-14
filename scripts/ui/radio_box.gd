class_name RadioBox
extends Control
## Radio dialogue as a cutscene: the game pauses, black bars slide in, and the line is
## typed out in the bottom bar between the two speakers' portraits (Kaia on the left,
## Echo on the right; whoever is silent is dimmed). The player advances: the first press
## finishes the line, the next one goes to the following line.
## Keys: interact, jump or ui_accept; on touch, a tap anywhere.
## Kaia's portrait comes from her portrait sheet; Echo's is static (a shader) until Act IV.

signal started
signal finished

const PORTRAITS: Texture2D = preload("res://assets/sprites/characters/kaia/kaia_portraits/kaia_portraits_sheet.png")
const PORTRAIT_CELL: Vector2 = Vector2(243, 272)
const SOUND_OPEN: AudioStream = preload("res://assets/audio/sfx/radio_open.wav")
const SOUND_CLOSE: AudioStream = preload("res://assets/audio/sfx/radio_close.wav")
const SOUND_BEEP: AudioStream = preload("res://assets/audio/sfx/radio_beep.wav")
const SOUND_STATIC: AudioStream = preload("res://assets/audio/sfx/radio_static_loop.wav")
## Static under the talk: Echo comes through a weak signal, Kaia's own mic is clean.
const STATIC_ECHO_DB: float = -26.0
const STATIC_KAIA_DB: float = -40.0
const STATIC_FADE: float = 0.25
const CHARS_PER_SECOND: float = 45.0
const SLIDE: float = 0.3
## How far the camera looks down while the bars are in, so Kaia stays above the bottom bar.
const CAMERA_LIFT: float = 190.0
const TOP_BAR: float = 110.0
const BOTTOM_BAR: float = 260.0
## Wait after the last line before the game resumes, so the press that closed the radio
## is not also read by Kaia as a jump.
const RESUME_DELAY: float = 0.15
const SILENT: Color = Color(0.45, 0.45, 0.45, 1.0)
const KAIA_TEXT: Color = Color(0.95, 0.88, 0.74)
const ECHO_TEXT: Color = Color(0.72, 0.9, 0.88)
const ADVANCE_ACTIONS: Array[StringName] = [&"interact", &"jump", &"ui_accept"]

var _queue: Array[RadioLine] = []
var _line: RadioLine = null
var _typed: float = 0.0
var _camera: Camera2D = null
var _static_player: AudioStreamPlayer = null
var _camera_mode: Node.ProcessMode = Node.PROCESS_MODE_INHERIT

@onready var _top: ColorRect = %TopBar
@onready var _bottom: ColorRect = %BottomBar
@onready var _kaia: Control = %KaiaSide
@onready var _kaia_portrait: TextureRect = %KaiaPortrait
@onready var _echo: Control = %EchoSide
@onready var _name: Label = %Name
@onready var _text: Label = %Text
@onready var _prompt: Label = %Prompt


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # runs while the game is paused
	visible = false
	var atlas := AtlasTexture.new()
	atlas.atlas = PORTRAITS
	atlas.region = Rect2(Vector2.ZERO, Vector2(PORTRAIT_CELL.x, PORTRAIT_CELL.x))  # neutral
	_kaia_portrait.texture = atlas
	_static_player = AudioStreamPlayer.new()
	_static_player.stream = SOUND_STATIC
	_static_player.volume_db = -80.0
	add_child(_static_player)  # inherits PROCESS_MODE_ALWAYS from this node


func is_playing() -> bool:
	return _line != null


## Queues a conversation; if the radio is idle it pauses the game and starts it.
func play(conversation: RadioConversation) -> void:
	_queue.append_array(conversation.lines)
	if _line == null and not _queue.is_empty():
		_open()
		_next()


## Same as pressing the advance button: finish typing, or go to the next line.
func advance() -> void:
	if _line == null:
		return
	if _typed < _text.text.length():
		_typed = _text.text.length()
		_text.visible_ratio = 1.0
		_refresh_prompt()
	else:
		_next()


func _process(delta: float) -> void:
	if _line == null:
		return
	var total: float = float(_text.text.length())
	if _typed < total:
		_typed = minf(_typed + CHARS_PER_SECOND * delta, total)
		_text.visible_ratio = _typed / total
		_refresh_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _line == null:
		return
	var pressed: bool = false
	for action: StringName in ADVANCE_ACTIONS:
		if event.is_action_pressed(action, false):
			pressed = true
	# Touch arrives as an emulated mouse click too; reading only the click avoids a double advance.
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if pressed:
		get_viewport().set_input_as_handled()
		advance()


func _next() -> void:
	if _queue.is_empty():
		_close()
		return
	_line = _queue.pop_front()
	var echo: bool = _line.speaker == RadioLine.Speaker.ECHO
	Sfx.play_ui(SOUND_BEEP, -18.0)
	create_tween().tween_property(_static_player, "volume_db", STATIC_ECHO_DB if echo else STATIC_KAIA_DB, STATIC_FADE)
	_kaia.modulate = SILENT if echo else Color.WHITE
	_echo.modulate = Color.WHITE if echo else SILENT
	if not echo:
		var side: float = PORTRAIT_CELL.x  # square crop of the head from the bust portrait
		(_kaia_portrait.texture as AtlasTexture).region = Rect2(int(_line.mood) * PORTRAIT_CELL.x, 0.0, side, side)
	_name.text = tr(_line.name_key).to_upper()
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if echo else HORIZONTAL_ALIGNMENT_LEFT
	_text.text = tr(_line.text_key)
	_text.add_theme_color_override(&"font_color", ECHO_TEXT if echo else KAIA_TEXT)
	_text.visible_ratio = 0.0
	_typed = 0.0
	_refresh_prompt()


func _refresh_prompt() -> void:
	var done: bool = _line != null and _typed >= _text.text.length()
	_prompt.visible = done
	if done:
		_prompt.text = tr("PROMPT_CONTINUE_TOUCH") if InputDevice.using_touch \
			else tr("PROMPT_CONTINUE").format({"key": InputDevice.label(&"interact")})


func _open() -> void:
	get_tree().paused = true
	visible = true
	Sfx.play_ui(SOUND_OPEN, -16.0)
	Music.duck(true)
	_static_player.volume_db = -80.0
	_static_player.play()
	started.emit()
	_top.size.y = 0.0
	_bottom.position.y = size.y
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_top, "size:y", TOP_BAR, SLIDE)
	tween.tween_property(_bottom, "position:y", size.y - BOTTOM_BAR, SLIDE)
	# The camera keeps updating while paused so it can make room above the bottom bar.
	_camera = get_viewport().get_camera_2d()
	if _camera:
		_camera_mode = _camera.process_mode
		_camera.process_mode = Node.PROCESS_MODE_ALWAYS
		tween.tween_property(_camera, "offset:y", _camera.offset.y + CAMERA_LIFT, SLIDE)


func _close() -> void:
	_line = null
	Sfx.play_ui(SOUND_CLOSE, -16.0)
	Music.duck(false)
	create_tween().tween_property(_static_player, "volume_db", -80.0, SLIDE)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_top, "size:y", 0.0, SLIDE)
	tween.tween_property(_bottom, "position:y", size.y, SLIDE)
	if _camera:
		tween.tween_property(_camera, "offset:y", _camera.offset.y - CAMERA_LIFT, SLIDE)
	tween.chain().tween_interval(RESUME_DELAY)
	tween.chain().tween_callback(_resume)


func _resume() -> void:
	visible = false
	_static_player.stop()
	if _camera:
		_camera.process_mode = _camera_mode
		_camera = null
	get_tree().paused = false
	finished.emit()
