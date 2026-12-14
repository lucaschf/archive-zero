class_name LookDownArea
extends Area2D
## Near a hole in a building floor: while Kaia stands inside, her camera eases down and out
## a little, so the floor she would land on is on screen before she drops.
## The camera is Kaia's "Camera" child; overlapping areas count, the last one out restores it.

const DOWN: float = 300.0  # camera offset, px below Kaia's usual framing
const ZOOM: float = 0.85
const EASE_TIME: float = 0.45

static var _inside: int = 0
static var _tween: Tween


func _ready() -> void:
	add_to_group(&"look_down")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	_inside = 0


func _on_body_entered(body: Node2D) -> void:
	if body is Kaia:
		_inside += 1
		_ease(body, Vector2(0.0, DOWN), Vector2(ZOOM, ZOOM))


func _on_body_exited(body: Node2D) -> void:
	if body is Kaia:
		_inside = maxi(_inside - 1, 0)
		if _inside == 0:
			_ease(body, Vector2.ZERO, Vector2.ONE)


func _ease(kaia: Node2D, offset: Vector2, zoom: Vector2) -> void:
	var camera: Camera2D = kaia.get_node_or_null("Camera") as Camera2D
	if camera == null or not is_inside_tree():
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = camera.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(camera, ^"offset", offset, EASE_TIME)
	_tween.tween_property(camera, ^"zoom", zoom, EASE_TIME)
