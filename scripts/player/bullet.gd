class_name Bullet
extends Node2D
## Pistol round: moves in a straight line, stops at the first world/enemy hit.
## Placeholder visual (a short tracer) until the muzzle flash / impact FX arrive.

const SPEED: float = 2600.0
const LIFETIME: float = 0.8
const LENGTH: float = 36.0
const COLOR: Color = Color(1.0, 0.85, 0.45)

var direction: float = 1.0
var _age: float = 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	var step := Vector2(SPEED * direction * delta, 0.0)
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1 | 4)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() or _age > LIFETIME:
		if not hit.is_empty() and hit["collider"].has_method(&"take_damage"):
			hit["collider"].take_damage(1, global_position.x)
		queue_free()
		return
	global_position += step


func _draw() -> void:
	draw_line(Vector2(-LENGTH * direction, 0.0), Vector2.ZERO, COLOR, 4.0)
