class_name RadioTrigger
extends Area2D
## Starts a radio conversation the first time Kaia walks in. Level makes sure it plays
## once per run of the level, even across respawns.

signal triggered(trigger: RadioTrigger)

@export var conversation: RadioConversation


func _ready() -> void:
	add_to_group(&"radio_trigger")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Kaia:
		triggered.emit(self)
