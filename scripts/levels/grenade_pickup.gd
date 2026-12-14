class_name GrenadePickup
extends Area2D
## Pouch of grenades on the floor. Kaia takes it by walking over it, unless she already
## carries max_grenades. Until the Gemini art (grenade_items: pouch) is in, the Sprite
## child has no texture and the pouch is drawn in code.

const SOUND: AudioStream = preload("res://assets/audio/sfx/grenade_pickup.wav")
const BODY_COLOR: Color = Color(0.36, 0.38, 0.27)
const POUCH_COLOR: Color = Color(0.42, 0.33, 0.22)
const OUTLINE: Color = Color(0.17, 0.11, 0.07)

@export var amount: int = 1

@onready var sprite: Sprite2D = $Sprite


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		var kaia: Kaia = body as Kaia
		if kaia and kaia.grenades < kaia.max_grenades:
			kaia.add_grenades(amount)
			Sfx.play_at(SOUND, global_position, 1.0, -4.0)
			queue_free()
			return


func _draw() -> void:
	if sprite.texture != null:
		return
	# Placeholder: a pouch with grenade tops showing, sitting on the floor.
	var shown: int = clampi(amount, 1, 2)
	for i: int in shown:
		var c: Vector2 = Vector2((i - (shown - 1) * 0.5) * 28.0, -46.0)
		draw_circle(c, 17.0, OUTLINE)
		draw_circle(c, 14.0, BODY_COLOR)
		draw_line(c + Vector2(-4.0, -14.0), c + Vector2(6.0, -22.0), OUTLINE, 4.0)
	draw_rect(Rect2(-36.0, -44.0, 72.0, 44.0), OUTLINE)
	draw_rect(Rect2(-32.0, -40.0, 64.0, 38.0), POUCH_COLOR)
	draw_line(Vector2(-32.0, -28.0), Vector2(32.0, -28.0), OUTLINE, 3.0)
