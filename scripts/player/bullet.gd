class_name Bullet
extends Node2D
## Straight-line round. Stops at the first hit on collision_mask; calls take_damage on it.
## Drawn as an energy round (cyan for Kaia, red for enemies); spawns an impact burst on hit.

const SPEED: float = 2600.0
const LIFETIME: float = 0.8
const LENGTH: float = 36.0
const TEXTURES: Dictionary = {
	&"kaia": preload("res://assets/vfx/bullet_kaia.png"),
	&"enemy": preload("res://assets/vfx/bullet_enemy.png"),
}
const IMPACTS: Dictionary = {
	&"kaia": preload("res://assets/vfx/impact_cyan.png"),
	&"enemy": preload("res://assets/vfx/impact_red.png"),
}
const IMPACT_TIME: float = 0.18

var direction: float = 1.0
## Vertical drift per unit of horizontal travel (0 = flat). Lets a shooter aim slightly up or down.
var slope: float = 0.0
## Kaia's rounds hit world + enemies; soldiers' rounds hit world + player.
var collision_mask: int = 1 | 4
var damage: int = 2
var color: Color = Color(1.0, 0.85, 0.45)
## Which art to use: &"kaia" or &"enemy".
var style: StringName = &"kaia"
## Shooter's body point: the first ray starts here so point-blank targets
## (closer than the muzzle) are still hit.
var fired_from: Vector2 = Vector2.INF
var _age: float = 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	var step := Vector2(direction, slope).normalized() * SPEED * delta
	var from: Vector2 = global_position if fired_from == Vector2.INF else fired_from
	fired_from = Vector2.INF
	var query := PhysicsRayQueryParameters2D.create(from, global_position + step, collision_mask)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() or _age > LIFETIME:
		if not hit.is_empty():
			if hit["collider"].has_method(&"take_damage"):
				hit["collider"].take_damage(damage, global_position.x - direction * 10.0)
			_spawn_impact(hit["position"])
		queue_free()
		return
	global_position += step


func _draw() -> void:
	var tex: Texture2D = TEXTURES.get(style)
	if tex == null:
		var back := Vector2(-direction, -slope).normalized() * LENGTH
		draw_line(back, Vector2.ZERO, color, 4.0)
		return
	# The art points right with its tip on the right edge: put the tip on the bullet's position.
	var heading := Vector2(direction, slope).normalized()
	draw_set_transform(Vector2.ZERO, heading.angle())
	var size: Vector2 = tex.get_size()
	draw_texture(tex, Vector2(-size.x, -size.y * 0.5))


func _spawn_impact(at: Vector2) -> void:
	var tex: Texture2D = IMPACTS.get(style)
	var parent: Node = get_parent()
	if tex == null or parent == null:
		return
	var burst := Sprite2D.new()
	burst.texture = tex
	# The art sprays back to the left from a hit on its right side: mirror for leftward rounds.
	burst.flip_h = direction < 0.0
	burst.offset = Vector2(-tex.get_width() * 0.3 * (1.0 if direction > 0.0 else -1.0), 0.0)
	burst.scale = Vector2(0.6, 0.6)
	parent.add_child(burst)
	burst.global_position = at
	var tween := burst.create_tween().set_parallel()
	tween.tween_property(burst, ^"scale", Vector2(1.1, 1.1), IMPACT_TIME).set_ease(Tween.EASE_OUT)
	tween.tween_property(burst, ^"modulate:a", 0.0, IMPACT_TIME).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(burst.queue_free)
