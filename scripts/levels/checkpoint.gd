class_name Checkpoint
extends Area2D
## Saves progress when Kaia walks through it. The origin sits on the floor where she respawns.
## Higher "order" means further into the level; walking back through an earlier one does nothing.

signal reached(checkpoint: Checkpoint)

@export var order: int = 1


func _ready() -> void:
	add_to_group(&"checkpoint")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Kaia:
		reached.emit(self)
