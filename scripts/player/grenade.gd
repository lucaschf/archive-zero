class_name Grenade
extends RigidBody2D
## Kaia's thrown grenade: bounces on the world and explodes FUSE seconds after the throw.
##
## The blast hurts soldiers (full damage near the centre, less at the edge), and Kaia
## herself, if nothing solid stands between them and the blast. It does not touch the
## Hauler (its armour ignores everything but the containers). It is loud: soldiers within
## NOISE_RADIUS come to look at the blast point, not at Kaia.

const FUSE: float = 1.5
const RADIUS: float = 260.0
const INNER_RADIUS: float = 130.0
const INNER_DAMAGE: int = 3
const OUTER_DAMAGE: int = 1
const KAIA_DAMAGE: int = 2
const NOISE_RADIUS: float = 1400.0
## Gravity on the grenade, in px/s². Kaia's throw speeds assume this value.
const GRAVITY: float = 2000.0
const BODY_RADIUS: float = 12.0
## Blast line-of-sight rays aim at this height above a target's feet (the torso).
const TORSO: float = 120.0
## A bounce is a change of velocity bigger than gravity alone would make in one tick.
const BOUNCE_SOUND_SPEED: float = 220.0
## After the first bounce it drags and stops rolling quickly, so it ends up close to
## where the aim ring showed instead of rolling off ledges.
const SETTLE_DAMP: float = 3.5
const SETTLE_ANGULAR_DAMP: float = 10.0

const BOUNCE: AudioStream = preload("res://assets/audio/sfx/grenade_bounce.wav")
const EXPLOSION: AudioStream = preload("res://assets/audio/sfx/grenade_explosion.wav")
const EXPLOSION_SCRIPT: Script = preload("res://scripts/player/grenade_explosion.gd")
const TEXTURE: Texture2D = preload("res://assets/vfx/grenade.png")
## Drawn height in px; the art's round body sits on the collision circle.
const DRAW_HEIGHT: float = 38.0

signal exploded(position: Vector2)
signal bounced(position: Vector2)

var _fuse_left: float = FUSE
var _last_velocity: Vector2 = Vector2.ZERO


func _init() -> void:
	collision_layer = 0
	collision_mask = 1  # world only: it flies past soldiers and Kaia
	gravity_scale = GRAVITY / float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var material := PhysicsMaterial.new()
	material.bounce = 0.25
	material.friction = 1.0
	physics_material_override = material
	linear_damp = 0.0
	angular_damp = 2.0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = BODY_RADIUS
	shape.shape = circle
	add_child(shape)


func _physics_process(delta: float) -> void:
	_fuse_left -= delta
	if _fuse_left <= 0.0:
		explode()
		return
	var change: Vector2 = linear_velocity - _last_velocity - Vector2(0.0, GRAVITY * delta)
	if change.length() > BOUNCE_SOUND_SPEED and _last_velocity != Vector2.ZERO:
		bounced.emit(global_position)
		linear_damp = SETTLE_DAMP
		angular_damp = SETTLE_ANGULAR_DAMP
		Sfx.play_at(BOUNCE, global_position, 1.0, -6.0)
	_last_velocity = linear_velocity
	queue_redraw()


## Public so tests (and later, other hazards) can set it off early.
func explode() -> void:
	if is_queued_for_deletion():
		return
	var at: Vector2 = global_position
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var soldier: ConcordSoldier = node as ConcordSoldier
		if soldier == null or not soldier.is_alive():
			continue
		var distance: float = _distance_to(soldier.global_position)
		if distance <= RADIUS and _clear_line(at, soldier.global_position):
			soldier.take_damage(INNER_DAMAGE if distance <= INNER_RADIUS else OUTER_DAMAGE, at.x)
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var kaia: Kaia = node as Kaia
		if kaia and _distance_to(kaia.global_position) <= RADIUS and _clear_line(at, kaia.global_position):
			kaia.take_damage(KAIA_DAMAGE, at.x)
	Alarm.make_noise(at, NOISE_RADIUS)
	Sfx.play_at(EXPLOSION, at)
	InputDevice.rumble(0.5, 0.7, 0.35)
	var blast: Node2D = EXPLOSION_SCRIPT.new()
	get_parent().add_child(blast)
	blast.global_position = at
	exploded.emit(at)
	queue_free()


## Distance from the blast to the nearest point of a standing body (feet to torso).
func _distance_to(feet: Vector2) -> float:
	var top: Vector2 = feet + Vector2(0.0, -TORSO * 2.0)
	var y: float = clampf(global_position.y, top.y, feet.y)
	return global_position.distance_to(Vector2(feet.x, y))


## True if no solid world geometry blocks the blast between the grenade and a body.
## One-way platforms do not count: the blast goes through them like Kaia does.
func _clear_line(from: Vector2, feet: Vector2) -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var start: Vector2 = from + Vector2(0.0, -BODY_RADIUS)
	for height: float in [TORSO, 30.0]:
		var query := PhysicsRayQueryParameters2D.create(start, feet + Vector2(0.0, -height), 1)
		var skipped: Array[RID] = [get_rid()]
		for _i: int in 4:
			query.exclude = skipped
			var hit: Dictionary = space.intersect_ray(query)
			if hit.is_empty():
				return true
			if not _is_one_way(hit):
				break
			skipped.append(hit.rid)
	return false


func _is_one_way(hit: Dictionary) -> bool:
	var body := hit.collider as CollisionObject2D
	return body != null and body.is_shape_owner_one_way_collision_enabled(body.shape_find_owner(hit.shape))


func _draw() -> void:
	var size: Vector2 = TEXTURE.get_size() * (DRAW_HEIGHT / TEXTURE.get_height())
	# The body is the lower two thirds of the art: centre it on the collision circle.
	draw_texture_rect(TEXTURE, Rect2(Vector2(-size.x / 2.0, -size.y * 0.62), size), false)
	# Fuse light on the lever, blinking faster as the fuse runs out.
	var blink: float = 0.5 + 0.5 * sin((FUSE - _fuse_left) * TAU * lerpf(2.0, 8.0, 1.0 - _fuse_left / FUSE))
	draw_circle(Vector2(size.x * 0.1, -size.y * 0.5), 3.0, Color(1.0, 0.3, 0.15, blink))
