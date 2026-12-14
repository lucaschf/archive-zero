extends Node
## Autoload "Sfx": fire-and-forget positional sound effects.

const PISTOL_SHOT: AudioStream = preload("res://assets/audio/sfx/pistol_shot.mp3")
## Small random pitch spread so repeated shots do not sound identical.
const PITCH_JITTER: float = 0.04


## Plays stream at a world position; the player frees itself when done.
func play_at(stream: AudioStream, world_position: Vector2, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.pitch_scale = pitch * randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	player.volume_db = volume_db
	player.max_distance = 3000.0
	add_child(player)
	player.global_position = world_position
	player.finished.connect(player.queue_free)
	player.play()
