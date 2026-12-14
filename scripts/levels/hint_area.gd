class_name HintArea
extends Area2D
## Shows a tutorial hint on the HUD while Kaia stands inside.
## text_key is a translation key; "{action}" placeholders become the current device's
## label for that input action, e.g. "{jump}" or "{interact}".

signal entered
signal exited

@export var text_key: String = ""
@export var actions: Array[StringName] = []


func _ready() -> void:
	add_to_group(&"hint")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body is Kaia:
		entered.emit()


func _on_body_exited(body: Node2D) -> void:
	if body is Kaia:
		exited.emit()


func text() -> String:
	var labels: Dictionary = {}
	for action: StringName in actions:
		labels[String(action)] = InputDevice.label(action)
	return tr(text_key).format(labels)
