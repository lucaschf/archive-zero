extends Node2D
## A chunk of concrete thrown by the Hauler. Flies on an arc, hurts Kaia on contact and
## breaks on the first solid surface.

const GRAVITY: float = 2200.0
const RADIUS: float = 46.0
const LIFETIME: float = 3.0
const TEXTURE: Texture2D = preload("res://assets/environments/ruins/ruins_props/rubble.png")
const SCALE: float = 0.45
const BREAK_TIME: float = 0.25

var velocity: Vector2 = Vector2.ZERO
var damage: int = 1
var _age: float = 0.0
var _broken: bool = false


func _ready() -> void:
	var sprite := Sprite2D.new()
	sprite.texture = TEXTURE
	sprite.scale = Vector2.ONE * SCALE
	add_child(sprite)


func _physics_process(delta: float) -> void:
	if _broken:
		return
	_age += delta
	velocity.y += GRAVITY * delta
	var step: Vector2 = velocity * delta
	rotation += 4.0 * delta * signf(velocity.x)
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1 | 2)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() or _age > LIFETIME:
		var kaia: Kaia = hit.get("collider") as Kaia
		if kaia:
			kaia.take_damage(damage, global_position.x)
		_break()
		return
	global_position += step
	# Kaia is thin: also check a radius around the chunk, not only its path.
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var target: Kaia = node as Kaia
		if target and Rect2(target.global_position + Vector2(-40.0, -230.0), Vector2(80.0, 230.0)) \
				.grow(RADIUS).has_point(global_position):
			target.take_damage(damage, global_position.x)
			_break()
			return


func _break() -> void:
	_broken = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self, ^"scale", Vector2(1.4, 0.5), BREAK_TIME)
	tween.tween_property(self, ^"modulate:a", 0.0, BREAK_TIME)
	tween.chain().tween_callback(queue_free)
