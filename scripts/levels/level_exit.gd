class_name LevelExit
extends Area2D
## End of the level: emits once when Kaia reaches it.

signal reached


func _ready() -> void:
	add_to_group(&"level_exit")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Kaia:
		reached.emit()
