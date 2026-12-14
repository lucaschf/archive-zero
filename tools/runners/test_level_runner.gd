extends Node
## Act I level 1 test. Started by tools/test_level.gd.

const LEVEL: String = "res://scenes/levels/act1/act1_level1.tscn"
const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"

var _level: Level
var _kaia: Kaia
var _fails: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_start()
	await _test_radio()
	await _test_ledge_climb()
	await _test_ladder()
	await _test_ammo_pickup()
	await _test_checkpoint_and_respawn()
	await _test_exit()
	print("TESTS %s (%d failed)" % ["PASSED" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)


func _test_start() -> void:
	print("start")
	Level.clear_progress()
	await _load_level()
	_check(_kaia.is_on_floor(), "Kaia starts on the ground")
	_check(_level.hud.toast_label.visible and _level.hud.toast_label.text == tr("ACT1_LEVEL1_TITLE"), "level title shown")
	_check(_level.hud.hint_label.visible, "movement hint shown at the start")
	_check(not Alarm.active, "no alarm at the start")


func _test_radio() -> void:
	print("Echo's first contact on the radio")
	Level.clear_progress()
	await _load_level()
	_freeze_enemies()
	var radio: RadioBox = _level.hud.radio
	_check(not radio.visible, "radio silent at the start")
	var trigger_x: float = (_level.get_node("Flow/RadioFirstContact") as Node2D).global_position.x
	_place(Vector2(trigger_x - 120.0, 899.0))
	Input.action_press(&"move_right")
	await _ticks(30)
	Input.action_release(&"move_right")
	_check(radio.visible and radio.is_playing(), "radio plays when Kaia walks in")
	_check(radio.get_node("%Static").visible and not radio.get_node("%Portrait").visible, "first line is Echo, shown as static")
	_check((radio.get_node("%Name") as Label).text == tr("DLG_NAME_UNKNOWN").to_upper(), "Echo is still an unknown signal")
	var done: Array[bool] = [false]  # lambdas capture locals by value: use a container
	radio.finished.connect(func() -> void: done[0] = true)
	await get_tree().create_timer(40.0).timeout
	_check(done[0] and not radio.is_playing(), "conversation runs to the end on its own")
	await _ticks(30)
	_check(not radio.visible, "radio box hides afterwards")
	# Walking back in does not replay it, and neither does a respawn.
	_place(Vector2(trigger_x - 300.0, 899.0))
	await _ticks(5)
	_place(Vector2(trigger_x, 899.0))
	await _ticks(10)
	_check(not radio.is_playing(), "does not replay when walking back in")
	_kaia.take_damage(99, _kaia.global_position.x + 10.0)
	await get_tree().create_timer(Level.RESTART_DELAY + 0.3).timeout
	await _ticks(5)
	_bind_current()
	_place(Vector2(trigger_x, 899.0))
	await _ticks(10)
	_check(not _level.hud.radio.is_playing(), "does not replay after a respawn")


func _test_ledge_climb() -> void:
	print("street column: hang and climb")
	await _load_level()
	_freeze_enemies()
	var column: Node2D = _level.get_node("Geometry/ClimbColumn")
	_place(Vector2(column.global_position.x - 260.0, 899.0))
	Input.action_press(&"move_right")
	await _ticks(20)
	Input.action_press(&"jump")
	await _ticks(60)
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	_check(_kaia.state == Kaia.State.LEDGE_HANG, "grabs the column's top corner (state %s)" % Kaia.State.keys()[_kaia.state])
	Input.action_press(&"move_up")
	await _ticks(90)
	Input.action_release(&"move_up")
	_check(_kaia.is_on_floor() and absf(_kaia.global_position.y - column.global_position.y) < 4.0,
		"climbs onto the column top (y %.0f)" % _kaia.global_position.y)


func _test_ladder() -> void:
	print("building ladder")
	await _load_level()
	_freeze_enemies()
	var ladder: Node2D = _level.get_node("Ladder")
	var hatch: Node2D = _level.get_node("Geometry/UpperHatch")
	_place(Vector2(ladder.global_position.x, 899.0))
	Input.action_press(&"move_up")
	await _ticks(200)
	Input.action_release(&"move_up")
	await _ticks(10)
	_check(_kaia.is_on_floor() and absf(_kaia.global_position.y - hatch.global_position.y) < 4.0,
		"climbs to the upper floor (y %.0f)" % _kaia.global_position.y)
	_check(_kaia.state != Kaia.State.CLIMB, "steps off the ladder")


func _test_ammo_pickup() -> void:
	print("ammo pickup")
	await _load_level()
	_freeze_enemies()
	var box: Node2D = _level.get_node("Props/Ammo2")
	_kaia.ammo = 2
	_place(box.global_position + Vector2(-200.0, -1.0))
	Input.action_press(&"move_right")
	await _ticks(40)
	Input.action_release(&"move_right")
	_check(_kaia.ammo == 8, "picks up 6 rounds (ammo %d)" % _kaia.ammo)
	_check(not is_instance_valid(box), "box is gone")


func _test_checkpoint_and_respawn() -> void:
	print("checkpoint and respawn")
	await _load_level()
	_freeze_enemies()
	var checkpoint_x: float = (_level.get_node("Flow/Checkpoint1") as Node2D).global_position.x
	_kaia.ammo = 5
	_place(Vector2(checkpoint_x - 150.0, 899.0))
	Input.action_press(&"move_right")
	await _ticks(30)
	Input.action_release(&"move_right")
	_check(_level.hud.toast_label.text == tr("HUD_CHECKPOINT"), "checkpoint toast shown")
	_kaia.ammo = 1  # spent after the checkpoint: respawn restores the saved 5
	var old_level: Node = _level
	_kaia.take_damage(99, _kaia.global_position.x + 10.0)
	await get_tree().create_timer(Level.RESTART_DELAY + 0.3).timeout
	await _ticks(5)
	_bind_current()
	_check(_level != old_level, "level reloaded after death")
	_check(absf(_kaia.global_position.x - checkpoint_x) < 2.0, "respawns at the checkpoint (x %.0f)" % _kaia.global_position.x)
	_check(_kaia.health == _kaia.max_health, "full health after respawn")
	_check(_kaia.ammo == 5, "ammo as it was at the checkpoint (ammo %d)" % _kaia.ammo)
	_check(not _level.hud.toast_label.visible or _level.hud.toast_label.text != tr("ACT1_LEVEL1_TITLE"),
		"no level title on respawn")


func _test_exit() -> void:
	print("level exit")
	await _load_level()
	_freeze_enemies()
	var exit: Node2D = _level.get_node("Flow/Exit")
	_place(exit.global_position + Vector2(-200.0, -1.0))
	Input.action_press(&"move_right")
	await _ticks(40)
	Input.action_release(&"move_right")
	_check(_level.hud.banner.visible, "end banner shown")
	_check(not _kaia.input_enabled, "control taken away at the exit")
	await get_tree().create_timer(Level.EXIT_DELAY + 0.3).timeout
	await _ticks(5)
	_check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == MAIN_MENU,
		"returns to the main menu")


# --- helpers ------------------------------------------------------------------------

func _load_level() -> void:
	var tree: SceneTree = get_tree()
	if tree.current_scene and tree.current_scene != self:
		tree.current_scene.queue_free()
	await _ticks(1)
	var level: Node = (load(LEVEL) as PackedScene).instantiate()
	tree.root.add_child(level)
	tree.current_scene = level
	_bind_current()
	await _ticks(10)


func _bind_current() -> void:
	_level = get_tree().current_scene as Level
	_kaia = _level.get_node("Kaia") as Kaia


## Soldiers would interfere with movement checks: stop them for the route tests.
func _freeze_enemies() -> void:
	var enemies: Node = _level.get_node("Enemies")
	enemies.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in enemies.get_children():
		node.remove_from_group(&"enemies")


func _place(pos: Vector2) -> void:
	_kaia.global_position = pos
	_kaia.velocity = Vector2.ZERO
	_kaia.reset_physics_interpolation()


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1
