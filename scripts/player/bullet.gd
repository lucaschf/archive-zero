class_name Bullet
extends Node2D
## Straight-line round. Stops at the first hit on collision_mask; calls take_damage on it.
## Placeholder visual (a short tracer) until the muzzle flash / impact FX arrive.

const SPEED: float = 2600.0
const LIFETIME: float = 0.8
const LENGTH: float = 36.0

var direction: float = 1.0
## Vertical drift per unit of horizontal travel (0 = flat). Lets a shooter aim slightly up or down.
var slope: float = 0.0
## Kaia's rounds hit world + enemies; soldiers' rounds hit world + player.
var collision_mask: int = 1 | 4
var damage: int = 2
var color: Color = Color(1.0, 0.85, 0.45)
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
		if not hit.is_empty() and hit["collider"].has_method(&"take_damage"):
			hit["collider"].take_damage(damage, global_position.x - direction * 10.0)
		queue_free()
		return
	global_position += step


func _draw() -> void:
	var back := Vector2(-direction, -slope).normalized() * LENGTH
	draw_line(back, Vector2.ZERO, color, 4.0)
