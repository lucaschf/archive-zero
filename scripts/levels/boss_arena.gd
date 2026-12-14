class_name BossArena
extends Area2D
## The Hauler's arena. When Kaia walks in, a gate closes behind her, the boss bar shows
## and the Hauler wakes up. Beating it opens the way to the level exit.
##
## Children: Shape (the trigger), Gate (StaticBody2D, disabled until the fight starts),
## Exit (LevelExit, disabled until the Hauler is down). The Hauler is found by group "boss".

signal fight_started
signal fight_won

const GATE_DROP_TIME: float = 0.4
const WIN_DELAY: float = 2.5

## Optional radio conversations: as the fight starts, and after it.
@export var intro_conversation: Resource
@export var outro_conversation: Resource
@export var name_key: String = "BOSS_HAULER"
## During the fight the camera pulls back to show the whole arena, held inside these x limits.
@export var camera_zoom: float = 0.75
@export var camera_left: float = 0.0
@export var camera_right: float = 0.0

const CAMERA_TIME: float = 1.2

var _started: bool = false
var _hauler: Hauler = null

@onready var gate: StaticBody2D = $Gate


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	_set_gate(false)
	_hauler = get_tree().get_first_node_in_group(&"boss") as Hauler
	var exit: Node = get_node_or_null(^"Exit")
	if exit:
		exit.set_deferred(&"monitoring", false)
		(exit as CanvasItem).hide()


func _on_body_entered(body: Node2D) -> void:
	var kaia: Kaia = body as Kaia
	if kaia == null or _started or _hauler == null:
		return
	_started = true
	_set_gate(true)
	_frame_camera(kaia)
	var level: Level = owner as Level
	if level:
		level.hud.show_boss(tr(name_key), Hauler.CORES)
		if intro_conversation:
			level.hud.radio.play(intro_conversation)
	_hauler.core_broken.connect(_on_core_broken)
	_hauler.defeated.connect(_on_defeated)
	_hauler.activate(kaia)
	fight_started.emit()


func _on_core_broken(cores_left: int) -> void:
	var level: Level = owner as Level
	if level:
		level.hud.set_boss_cores(cores_left)


func _on_defeated() -> void:
	await get_tree().create_timer(WIN_DELAY).timeout
	var level: Level = owner as Level
	if level:
		level.hud.hide_boss()
		if outro_conversation:
			level.hud.radio.play(outro_conversation)
	_set_gate(false)
	var exit: Node = get_node_or_null(^"Exit")
	if exit:
		exit.set_deferred(&"monitoring", true)
		(exit as CanvasItem).show()
	fight_won.emit()


func _set_gate(closed: bool) -> void:
	var shape: CollisionShape2D = gate.get_node(^"Shape") as CollisionShape2D
	shape.set_deferred(&"disabled", not closed)
	var visual: CanvasItem = gate.get_node_or_null(^"Visual") as CanvasItem
	if visual == null:
		return
	if closed:
		visual.show()
		visual.modulate.a = 0.0
		create_tween().tween_property(visual, ^"modulate:a", 1.0, GATE_DROP_TIME)
	else:
		visual.hide()


func _frame_camera(kaia: Kaia) -> void:
	var camera: Camera2D = kaia.get_node_or_null(^"Camera") as Camera2D
	if camera == null:
		return
	if camera_right > camera_left:
		camera.limit_left = int(camera_left)
		camera.limit_right = int(camera_right)
	camera.limit_top = mini(camera.limit_top, -600)  # room for the crane jibs when zoomed out
	create_tween().tween_property(camera, ^"zoom", Vector2.ONE * camera_zoom, CAMERA_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
