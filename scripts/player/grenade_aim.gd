class_name GrenadeAim
extends Node2D
## Drawn while Kaia aims a grenade: the power meter (an arc over her head) and the
## predicted flight (dots up to the first thing the grenade would hit, plus a ring there).
## Lives as a top-level child of Kaia, drawing in world coordinates.

const STEP: float = 1.0 / 30.0
const MAX_TIME: float = 2.5
const DOT_EVERY: int = 2
const DOT_RADIUS: float = 5.0
const METER_OFFSET: Vector2 = Vector2(0.0, -320.0)
const METER_RADIUS: float = 34.0
const METER_WIDTH: float = 9.0
const DOT: Color = Color(1.0, 0.9, 0.6, 0.85)
const RING: Color = Color(1.0, 0.45, 0.25, 0.9)
const OUTLINE: Color = Color(0.1, 0.06, 0.04, 0.8)
const METER_EMPTY: Color = Color(0.15, 0.12, 0.1, 0.7)
const METER_LOW: Color = Color(0.95, 0.8, 0.35)
const METER_HIGH: Color = Color(1.0, 0.35, 0.2)

var _kaia: Kaia
var _points: PackedVector2Array = PackedVector2Array()
var _landing: Vector2 = Vector2.INF
## Invisible body with the grenade's shape, used for motion tests: unlike rays, they
## treat one-way platforms the way the grenade does (solid only from above).
var _probe: CharacterBody2D


func _ready() -> void:
	_kaia = get_parent() as Kaia
	top_level = true
	z_index = 10
	global_position = Vector2.ZERO
	_probe = CharacterBody2D.new()
	_probe.collision_layer = 0
	_probe.collision_mask = 1
	_probe.top_level = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = Grenade.BODY_RADIUS
	shape.shape = circle
	_probe.add_child(shape)
	add_child(_probe)


func _physics_process(_delta: float) -> void:
	visible = _kaia != null and _kaia.is_aiming()
	if visible:
		_predict()
		queue_redraw()


## Predicted path for the current charge; public for tests.
func predict(origin: Vector2, velocity: Vector2) -> Vector2:
	_points.clear()
	_landing = Vector2.INF
	var pos: Vector2 = origin
	var vel: Vector2 = velocity
	var t: float = 0.0
	while t < MAX_TIME:
		var next_vel: Vector2 = vel + Vector2(0.0, Grenade.GRAVITY * STEP)
		var next: Vector2 = pos + (vel + next_vel) * 0.5 * STEP
		_points.append(pos)
		var hit := KinematicCollision2D.new()
		if _probe.test_move(Transform2D(0.0, pos), next - pos, hit):
			_landing = pos + hit.get_travel()
			return _landing
		pos = next
		vel = next_vel
		t += STEP
	return _landing


func _predict() -> void:
	predict(_kaia.throw_origin(), _kaia.throw_velocity())


func _draw() -> void:
	if _kaia == null:
		return
	for i: int in range(0, _points.size(), DOT_EVERY):
		draw_circle(_points[i], DOT_RADIUS + 2.0, OUTLINE)
		draw_circle(_points[i], DOT_RADIUS, DOT)
	if _landing != Vector2.INF:
		draw_arc(_landing, 26.0, 0.0, TAU, 24, OUTLINE, 8.0)
		draw_arc(_landing, 26.0, 0.0, TAU, 24, RING, 4.0)
	var center: Vector2 = _kaia.global_position + METER_OFFSET
	var start: float = PI * 0.75
	var sweep: float = PI * 1.5
	draw_arc(center, METER_RADIUS, start, start + sweep, 32, OUTLINE, METER_WIDTH + 6.0)
	draw_arc(center, METER_RADIUS, start, start + sweep, 32, METER_EMPTY, METER_WIDTH)
	var charge: float = _kaia.grenade_charge
	if charge > 0.0:
		draw_arc(center, METER_RADIUS, start, start + sweep * charge, 32,
			METER_LOW.lerp(METER_HIGH, charge), METER_WIDTH)
