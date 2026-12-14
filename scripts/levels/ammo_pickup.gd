class_name AmmoPickup
extends Area2D
## Ammo box on the floor. Kaia takes it by walking over it, unless her pistol is already full.

const SOUND: AudioStream = preload("res://assets/audio/sfx/ammo_pickup.wav")

@export var amount: int = 6


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		var kaia: Kaia = body as Kaia
		if kaia and kaia.ammo < kaia.max_ammo:
			kaia.add_ammo(amount)
			Sfx.play_at(SOUND, global_position, 1.0, -4.0)
			queue_free()
			return
