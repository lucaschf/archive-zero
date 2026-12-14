extends Node
## Autoload "Music": one background track at a time, with fades. Asking for the track
## that is already playing does nothing, so a level reloaded after a death keeps its
## music going instead of restarting it. Keeps playing while the game is paused.

const SILENT_DB: float = -60.0
const FADE: float = 1.5
## How far the track drops while something talks over it (the radio).
const DUCK_DB: float = -8.0

var _player: AudioStreamPlayer
var _volume_db: float = 0.0
var _ducked: bool = false
var _tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	add_child(_player)


func current() -> AudioStream:
	return _player.stream if _player.playing else null


## Starts stream at volume_db (fading in), or keeps it going if it is already on.
func play(stream: AudioStream, volume_db: float) -> void:
	_volume_db = volume_db
	if stream == current():
		_fade_to(_target_db())
		return
	_player.stream = stream
	_player.volume_db = SILENT_DB
	_player.play()
	_fade_to(_target_db())


func stop(fade: float = FADE) -> void:
	if not _player.playing:
		return
	_fade_to(SILENT_DB, fade, true)


## Lowers the music under dialogue; false brings it back.
func duck(on: bool) -> void:
	_ducked = on
	if _player.playing:
		_fade_to(_target_db(), 0.4)


func _target_db() -> float:
	return _volume_db + (DUCK_DB if _ducked else 0.0)


func _fade_to(db: float, seconds: float = FADE, then_stop: bool = false) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", db, seconds)
	if then_stop:
		_tween.tween_callback(_player.stop)
