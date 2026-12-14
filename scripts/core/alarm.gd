extends Node
## Autoload "Alarm": level-wide alert state shared by every enemy.
##
## A soldier that keeps Kaia in combat for ConcordSoldier.ALARM_DELAY seconds calls
## raise(). The alarm sends every soldier to search the reported position and spawns
## reinforcements once, at the level's Marker2D nodes in group "reinforcement_spawn".
## It clears after DURATION seconds without a new sighting.
## Levels must call reset() in _ready (the autoload survives scene changes).

signal raised(position: Vector2)
signal cleared
signal noise_made(position: Vector2, radius: float, target: Vector2)

const DURATION: float = 25.0
const REINFORCEMENTS_PER_SPAWN: int = 1
const SOLDIER_SCENE: String = "res://scenes/enemies/concord_soldier.tscn"

var active: bool = false
var last_position: Vector2 = Vector2.ZERO
var _remaining: float = 0.0


func reset() -> void:
	active = false
	_remaining = 0.0


func raise(position: Vector2) -> void:
	last_position = position
	_remaining = DURATION
	if active:
		return
	active = true
	_spawn_reinforcements(position)
	raised.emit(position)


## Called by soldiers that currently see Kaia while the alarm is on.
func report_sighting(position: Vector2) -> void:
	if active:
		last_position = position
		_remaining = DURATION


## A sound at position heard within radius. Soldiers who hear it go to target, which is
## the position itself unless given (a soldier shouting where he saw Kaia).
func make_noise(position: Vector2, radius: float, target: Variant = null) -> void:
	noise_made.emit(position, radius, position if target == null else target)


func _process(delta: float) -> void:
	if not active:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		active = false
		cleared.emit()


func _spawn_reinforcements(position: Vector2) -> void:
	var scene: PackedScene = load(SOLDIER_SCENE)
	for marker: Node in get_tree().get_nodes_in_group(&"reinforcement_spawn"):
		var spawn: Marker2D = marker as Marker2D
		if spawn == null:
			continue
		for i: int in REINFORCEMENTS_PER_SPAWN:
			# Untyped on purpose: the soldier script depends on this autoload.
			var soldier: Node2D = scene.instantiate()
			soldier.set(&"is_reinforcement", true)
			spawn.get_parent().add_child(soldier)
			soldier.global_position = spawn.global_position + Vector2(60.0 * i, 0.0)
			soldier.call(&"start_search", position)
