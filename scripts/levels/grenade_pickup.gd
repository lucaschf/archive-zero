class_name GrenadePickup
extends Area2D
## Pouch of grenades on the floor. Kaia takes it by walking over it, unless she already
## carries max_grenades.

const SOUND: AudioStream = preload("res://assets/audio/sfx/grenade_pickup.wav")

@export var amount: int = 1


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		var kaia: Kaia = body as Kaia
		if kaia and kaia.grenades < kaia.max_grenades:
			kaia.add_grenades(amount)
			Sfx.play_at(SOUND, global_position, 1.0, -4.0)
			queue_free()
			return
