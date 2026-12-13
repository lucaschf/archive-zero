extends Node2D
## Draws the parent soldier's vision cone, clipped by world geometry, tinted by state.

const RAYS: int = 16
const COLORS: Dictionary = {
	ConcordSoldier.State.PATROL: Color(1.0, 0.95, 0.6, 0.16),
	ConcordSoldier.State.RETURN: Color(1.0, 0.95, 0.6, 0.16),
	ConcordSoldier.State.SUSPICIOUS: Color(1.0, 0.8, 0.2, 0.26),
	ConcordSoldier.State.SEARCH: Color(1.0, 0.55, 0.15, 0.24),
	ConcordSoldier.State.COMBAT: Color(1.0, 0.15, 0.1, 0.28),
	ConcordSoldier.State.HURT: Color(1.0, 0.15, 0.1, 0.28),
}

@onready var soldier: ConcordSoldier = get_parent()


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not soldier.is_alive() or not COLORS.has(soldier.state):
		return
	var eye: Vector2 = ConcordSoldier.EYE
	var origin: Vector2 = soldier.global_position + eye
	var space: PhysicsDirectSpaceState2D = soldier.get_world_2d().direct_space_state
	var points := PackedVector2Array([eye])
	for i: int in RAYS + 1:
		var a: float = lerpf(-ConcordSoldier.VIEW_HALF_ANGLE, ConcordSoldier.VIEW_HALF_ANGLE, float(i) / RAYS)
		var dir := Vector2(cos(a) * soldier.facing, sin(a))
		var end: Vector2 = origin + dir * ConcordSoldier.VIEW_RANGE
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(origin, end, 1))
		if not hit.is_empty():
			end = hit["position"]
		points.append(end - soldier.global_position)
	draw_colored_polygon(points, COLORS[soldier.state])
