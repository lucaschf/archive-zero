class_name HidingSpot
extends Area2D
## A dark niche (an open doorway, an alcove) Kaia can step into with move_up. Inside she
## is out of every soldier's sight while she keeps still, unless one was watching her go in.
## The "Shape" child (a RectangleShape2D) is where she must stand; she steps to its center.


func _ready() -> void:
	add_to_group(&"hiding_spot")


## The box Kaia's feet must be in, in world coordinates.
func area() -> Rect2:
	var shape_node: CollisionShape2D = get_node_or_null(^"Shape") as CollisionShape2D
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return Rect2()
	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	return Rect2(shape_node.global_position - size / 2.0, size)
