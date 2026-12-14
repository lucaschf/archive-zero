extends StaticBody2D
## The winch on a Crane's tower: a bullet hit lets go of the container.


func take_damage(_amount: int, _from_x: float) -> void:
	(get_parent() as Crane).release()
