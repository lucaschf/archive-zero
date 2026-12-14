class_name MedkitPickup
extends Area2D
## Field medkit on the floor. Kaia takes it by walking over it, unless she is unhurt.

const SOUND: AudioStream = preload("res://assets/audio/sfx/medkit_pickup.wav")

@export var amount: int = 2


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		var kaia: Kaia = body as Kaia
		if kaia and kaia.health < kaia.max_health and kaia.state != Kaia.State.DEATH:
			kaia.heal(amount)
			Sfx.play_at(SOUND, global_position, 1.0, -4.0)
			queue_free()
			return
