class_name AmmoPickup
extends Area2D
## Ammo box on the floor. Kaia takes it by walking over it, unless her pistol is already full.
## With respawn_time > 0 (boss arenas) it comes back after that many seconds instead of
## disappearing, so the player can never run out of bullets there.

const SOUND: AudioStream = preload("res://assets/audio/sfx/ammo_pickup.wav")

@export var amount: int = 6
@export var respawn_time: float = 0.0

var _wait: float = 0.0


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			show()
		return
	for body: Node2D in get_overlapping_bodies():
		var kaia: Kaia = body as Kaia
		if kaia and kaia.ammo < kaia.max_ammo:
			kaia.add_ammo(amount)
			Sfx.play_at(SOUND, global_position, 1.0, -4.0)
			if respawn_time > 0.0:
				_wait = respawn_time
				hide()
			else:
				queue_free()
			return
