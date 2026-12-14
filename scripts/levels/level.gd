class_name Level
extends Node2D
## Base for playable levels: HUD, bullets, hints, checkpoints, death and respawn, level exit.
##
## Expected children: Kaia (with a Camera child) and Hud (scenes/ui/level_hud.tscn).
## Everything else is found by group, so a level is just pieces placed in a scene:
##   "checkpoint"  Checkpoint areas; the last one touched survives the reload after death
##   "hint"        HintArea nodes; their text shows on the HUD while Kaia is inside
##   "level_exit"  LevelExit areas; touching one ends the level
##   "radio_trigger" RadioTrigger areas; each conversation plays once per run of the level

const BULLET_SCRIPT: Script = preload("res://scripts/player/bullet.gd")
const GRENADE_SCRIPT: Script = preload("res://scripts/player/grenade.gd")
const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"
const RESTART_DELAY: float = 2.5
const TOAST_TIME: float = 2.5
const EXIT_DELAY: float = 3.5

## Checkpoint progress. Static, so it survives the scene reload that follows Kaia's death.
static var _saved_scene: String = ""
static var _saved_order: int = 0
static var _saved_position: Vector2 = Vector2.ZERO
static var _saved_ammo: int = 0
static var _saved_grenades: int = 0
## Grenades Kaia had when she finished the previous level (she keeps them for the next).
static var carried_grenades: int = 0
## Radio triggers already played ("<scene>::<node path>"), so a respawn does not replay them.
static var _radio_played: Dictionary = {}

## Scene loaded when Kaia reaches the exit; empty returns to the main menu.
@export_file("*.tscn") var next_scene: String = ""
## Translation key shown when the level starts (not when respawning at a checkpoint).
@export var title_key: String = ""
## Background track, kept very low so it never tires; null for silence.
@export var music: AudioStream
@export var music_db: float = -24.0

var _hint: HintArea = null
var _finished: bool = false

@onready var kaia: Kaia = $Kaia
@onready var hud: LevelHud = $Hud


## New game: no checkpoint and no grenades.
static func new_game() -> void:
	clear_progress()
	carried_grenades = 0


## Forget checkpoint progress (new game, level finished).
static func clear_progress() -> void:
	_saved_scene = ""
	_saved_order = 0
	_radio_played.clear()


func _ready() -> void:
	if music:
		Music.play(music, music_db)
	else:
		Music.stop()
	Alarm.reset()
	kaia.shot_fired.connect(_on_shot_fired)
	kaia.grenade_thrown.connect(_on_grenade_thrown)
	kaia.ammo_changed.connect(func(_a: int) -> void: _refresh_hud())
	kaia.grenades_changed.connect(func(_g: int) -> void: _refresh_hud())
	kaia.grenades = mini(carried_grenades, kaia.max_grenades)
	kaia.health_changed.connect(func(_h: int) -> void: _refresh_hud())
	kaia.died.connect(_on_kaia_died)
	Settings.locale_changed.connect(func(_l: String) -> void: _refresh_hud())
	InputDevice.device_changed.connect(func(_pad: bool) -> void: _refresh_hud())
	for node: Node in get_tree().get_nodes_in_group(&"checkpoint"):
		(node as Checkpoint).reached.connect(_on_checkpoint_reached)
	for node: Node in get_tree().get_nodes_in_group(&"hint"):
		var hint: HintArea = node as HintArea
		hint.entered.connect(func() -> void: _set_hint(hint))
		hint.exited.connect(_on_hint_exited.bind(hint))
	for node: Node in get_tree().get_nodes_in_group(&"radio_trigger"):
		(node as RadioTrigger).triggered.connect(_on_radio_triggered)
	for node: Node in get_tree().get_nodes_in_group(&"level_exit"):
		(node as LevelExit).reached.connect(_on_exit_reached)
	if _saved_scene == scene_file_path and _saved_scene != "":
		_respawn_at_checkpoint()
	elif title_key != "":
		hud.toast(tr(title_key), TOAST_TIME * 1.5)
	_refresh_hud()


func _process(_delta: float) -> void:
	hud.alert_label.visible = Alarm.active and not _finished
	hud.takedown_prompt.visible = kaia.takedown_target() != null and not _finished


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_tree().change_scene_to_file(MAIN_MENU)


func _respawn_at_checkpoint() -> void:
	kaia.global_position = _saved_position
	kaia.reset_physics_interpolation()
	kaia.ammo = _saved_ammo
	kaia.grenades = _saved_grenades
	var camera: Camera2D = kaia.get_node_or_null("Camera") as Camera2D
	if camera:
		camera.reset_smoothing()


func _on_checkpoint_reached(checkpoint: Checkpoint) -> void:
	if _saved_scene == scene_file_path and checkpoint.order <= _saved_order:
		return  # already saved here or further on
	_saved_scene = scene_file_path
	_saved_order = checkpoint.order
	_saved_position = checkpoint.global_position + Vector2(0.0, -1.0)
	_saved_ammo = kaia.ammo
	_saved_grenades = kaia.grenades
	hud.toast(tr("HUD_CHECKPOINT"), TOAST_TIME)


func _on_radio_triggered(trigger: RadioTrigger) -> void:
	var id: String = "%s::%s" % [scene_file_path, get_path_to(trigger)]
	if _radio_played.has(id) or trigger.conversation == null:
		return
	_radio_played[id] = true
	var touch: CanvasLayer = get_node_or_null(^"TouchControls") as CanvasLayer
	if touch and not hud.radio.is_playing():
		# Restore whatever the controls showed before: they stay hidden on desktop.
		var was_visible: bool = touch.visible
		touch.hide()
		hud.radio.finished.connect(func() -> void: touch.visible = was_visible, CONNECT_ONE_SHOT)
	hud.radio.play(trigger.conversation)


func _on_exit_reached() -> void:
	if _finished:
		return
	_finished = true
	kaia.input_enabled = false
	clear_progress()
	carried_grenades = kaia.grenades
	_set_hint(null)
	hud.show_banner(tr("HUD_LEVEL_COMPLETE"))
	await get_tree().create_timer(EXIT_DELAY).timeout
	get_tree().change_scene_to_file(next_scene if next_scene != "" else MAIN_MENU)


func _on_hint_exited(hint: HintArea) -> void:
	if _hint == hint:
		_set_hint(null)


func _set_hint(hint: HintArea) -> void:
	_hint = hint
	_refresh_hud()


func _on_shot_fired(origin: Vector2, direction: float) -> void:
	var bullet: Node2D = BULLET_SCRIPT.new()
	bullet.direction = direction
	bullet.global_position = origin
	bullet.fired_from = Vector2(kaia.global_position.x, origin.y)
	add_child(bullet)


func _on_grenade_thrown(origin: Vector2, velocity: Vector2) -> void:
	var grenade: RigidBody2D = GRENADE_SCRIPT.new()
	grenade.linear_velocity = velocity
	grenade.angular_velocity = 12.0 * signf(velocity.x)
	add_child(grenade)
	grenade.global_position = origin
	grenade.reset_physics_interpolation()


func _on_kaia_died() -> void:
	await get_tree().create_timer(RESTART_DELAY).timeout
	get_tree().reload_current_scene()


func _refresh_hud() -> void:
	hud.status.set_ammo(kaia.ammo, kaia.max_ammo)
	hud.status.set_grenades(kaia.grenades, kaia.max_grenades)
	hud.status.set_health(kaia.health, kaia.max_health)
	hud.takedown_prompt.text = tr("PROMPT_TAKEDOWN").format({"key": InputDevice.label(&"interact")})
	hud.set_hint(_hint.text() if _hint else "")
