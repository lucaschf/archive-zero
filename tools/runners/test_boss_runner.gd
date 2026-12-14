extends Node
## Act I level 3 and the Hauler fight. Started by tools/test_boss.gd.

const LEVEL: String = "res://scenes/levels/act1/act1_level3.tscn"

var _level: Level
var _kaia: Kaia
var _hauler: Hauler
var _arena: BossArena
var _fails: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Level.clear_progress()
	await _load_level()
	_test_start()
	await _test_level_chain()
	await _test_fight_starts()
	await _test_armour()
	await _test_winch_and_core()
	await _test_crane_reload()
	await _test_ammo_respawn()
	await _test_slam()
	await _test_defence()
	await _test_phases_and_win()
	print("TESTS %s (%d failed)" % ["PASSED" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)


func _test_start() -> void:
	print("level 3 start")
	_check(_kaia.is_on_floor(), "Kaia starts on the ground")
	_check(_level.hud.toast_label.text == tr("ACT1_LEVEL3_TITLE"), "level title shown")
	_check(_hauler != null and _hauler.state == Hauler.State.DORMANT, "the Hauler waits in its arena")
	_check(get_tree().get_nodes_in_group(&"crane").size() == 3, "three cranes")
	var exit: Area2D = _arena.get_node(^"Exit")
	_check(not exit.monitoring and not exit.visible, "the exit is closed until the Hauler is down")
	_check(not _level.hud.is_boss_shown(), "no boss bar before the fight")


func _test_level_chain() -> void:
	print("level 2 leads to level 3")
	var level2: PackedScene = load("res://scenes/levels/act1/act1_level2.tscn")
	var state: SceneState = level2.get_state()
	var next: String = ""
	for i: int in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == &"next_scene":
			next = state.get_node_property_value(0, i)
	_check(next == LEVEL, "level 2 exit loads level 3 (%s)" % next)


func _test_fight_starts() -> void:
	print("walking into the arena starts the fight")
	_teleport(_arena.global_position.x + 20.0)
	await _ticks(4)
	await _skip_radio()
	await _ticks(2)
	_check(_hauler.state != Hauler.State.DORMANT, "the Hauler wakes up")
	_check(_level.hud.is_boss_shown(), "boss bar shown")
	var gate_shape: CollisionShape2D = _arena.get_node(^"Gate/Shape")
	_check(not gate_shape.disabled, "the gate closes behind Kaia")
	await get_tree().create_timer(1.4).timeout
	var camera: Camera2D = _kaia.get_node(^"Camera")
	_check(camera.zoom.x < 0.9, "the camera pulls back to show the arena (zoom %.2f)" % camera.zoom.x)


func _test_armour() -> void:
	print("armour ignores bullets and punches")
	_freeze_hauler(8600.0)
	_hauler.take_damage(2, 8000.0)
	_hauler.take_melee_hit(1, _hauler.global_position.x - 100.0)
	_check(_hauler.cores_left == Hauler.CORES, "no core lost to an armoured hit")


func _test_winch_and_core() -> void:
	print("shooting a winch drops its container on the Hauler, then a punch breaks the core")
	var crane: Crane = _crane_with_drop_near(8125.0)
	_freeze_hauler(crane.drop_x())
	# Shoot from beside the tower, on the side away from the jib: no other winch in between.
	var winch_x: float = crane.winch.global_position.x
	var side: float = -1.0 if crane.flipped else 1.0
	_teleport(winch_x - side * 180.0)
	_kaia.ammo = 6
	_kaia._set_facing(int(side))
	await _ticks(2)
	await _press(&"shoot")
	await _ticks(40)
	_check(not crane.is_loaded(), "the shot released the container")
	_check(_hauler.state == Hauler.State.STUNNED, "the container stunned the Hauler")
	_check(_hauler.is_core_exposed(), "the core is exposed")
	# Punch the core from in front of it.
	var core_x: float = _hauler.global_position.x + Hauler.CORE_POINT.x * _hauler.facing
	_teleport(core_x + 110.0 * _hauler.facing)
	_kaia._set_facing(-_hauler.facing)
	await _ticks(2)
	await _press(&"punch")
	await _ticks(25)
	_check(_hauler.cores_left == Hauler.CORES - 1, "the punch broke a core (%d left)" % _hauler.cores_left)
	_check(_level.hud._boss_cells[Hauler.CORES - 1].texture == LevelHud.BOSS_CELL_EMPTY, "the boss bar lost a cell")
	await get_tree().create_timer(Hauler.CORE_HIT_TIME + 0.2).timeout
	_check(_hauler.phase == 2, "phase 2 after the first core")


func _test_crane_reload() -> void:
	print("a used crane gets a new container")
	_hauler.set_physics_process(false)  # keep it out of the way while we wait
	var crane: Crane = _crane_with_drop_near(8125.0)
	_check(not crane.is_loaded(), "still empty right after the drop")
	await get_tree().create_timer(crane.reload_time + Crane.LOWER_TIME).timeout
	_check(crane.is_loaded(), "loaded again after reload_time")


func _test_ammo_respawn() -> void:
	print("arena ammo comes back")
	var box: AmmoPickup = _level.get_node(^"Props/ArenaAmmoL")
	_kaia.ammo = 0
	_teleport(box.global_position.x)
	await _ticks(4)
	_check(_kaia.ammo > 0 and not box.visible, "picked up")
	_teleport(box.global_position.x + 400.0)
	await get_tree().create_timer(box.respawn_time + 0.3).timeout
	_check(box.visible and is_instance_valid(box), "the box is back")


func _test_slam() -> void:
	print("the slam hurts Kaia on the ground")
	_hauler.set_physics_process(true)
	_kaia.max_health = 5
	_hauler.global_position.x = 8400.0
	_teleport(8400.0 - 200.0)
	_kaia.health = _kaia.max_health
	_hauler.facing = -1
	_hauler._enter(Hauler.State.SLAM, 2.0)
	await get_tree().create_timer(1.0).timeout
	_check(_kaia.health < _kaia.max_health, "slam shockwave hit (%d/%d)" % [_kaia.health, _kaia.max_health])
	_kaia.max_health = 99
	_kaia.health = 99


func _test_defence() -> void:
	print("Kaia's defence: readable, short charges, tower crashes, high ground")
	var phase: int = _hauler.phase
	_hauler.phase = 1  # phase 1 always charges at mid range: no random throw
	# Open floor: the charge stops near where Kaia stood instead of running far past her.
	_freeze_hauler(9000.0)
	_teleport(8300.0)
	_kaia.max_health = 99
	_kaia.health = 99
	_hauler._choose_attack()
	_check(_hauler.state == Hauler.State.CHARGE_WINDUP, "winds up a charge")
	await _ticks(30)
	_check(_hauler.sprite.modulate != Color.WHITE, "flashes red while winding up")
	_check(absf(_hauler._charge_target - (8300.0 - Hauler.CHARGE_OVERRUN)) < 1.0, "aims at where Kaia stands")
	var guard: int = 0
	while _kaia.health == 99 and guard < 150:
		await _ticks(1)
		guard += 1
	var first_hit: int = 99 - _kaia.health
	await get_tree().create_timer(2.2 - guard / 60.0).timeout
	_check(_hauler.state != Hauler.State.CHARGE
		and absf(_hauler.global_position.x - (8300.0 - Hauler.CHARGE_OVERRUN)) < 120.0,
		"stops right past her (x %.0f)" % _hauler.global_position.x)
	_check(first_hit == Hauler.CHARGE_DAMAGE and Hauler.CHARGE_DAMAGE == 1, "a charge hit costs 1 health (%d)" % first_hit)
	# Bait in front of a tower: the charge runs on into it.
	var crane: Crane = _crane_with_drop_near(8125.0)  # CraneB, tower at x 7285
	await get_tree().create_timer(maxf(0.0, crane.reload_time)).timeout
	_check(crane.is_loaded(), "crane loaded before the crash")
	_freeze_hauler(8500.0)
	_teleport(crane.tower_rect().end.x + 70.0)
	_kaia.health = 99
	_hauler._choose_attack()
	await get_tree().create_timer(Hauler.CHARGE_WINDUP[0] + 1.4).timeout
	_check(_hauler.state == Hauler.State.STUNNED and _hauler.is_core_exposed(),
		"crashes into the tower and is stunned (%s)" % Hauler.State.keys()[_hauler.state])
	_check(not crane.is_loaded(), "the crash drops that crane's container")
	# A tower between them: no charge.
	var charged: bool = false
	for i: int in 12:
		_freeze_hauler(8500.0)
		_teleport(6600.0)
		_hauler._choose_attack()
		charged = charged or _hauler.state == Hauler.State.CHARGE_WINDUP
	_check(not charged, "never charges with a tower in the way")
	# On the high catwalk: no charge or slam, it throws or waits under her.
	var catwalk: Node2D = _level.get_node(^"Geometry/ArenaCatwalkR")
	var reachable: bool = false
	for i: int in 12:
		_freeze_hauler(8600.0)
		_kaia.global_position = catwalk.global_position + Vector2(0.0, -1.0)
		_hauler._choose_attack()
		reachable = reachable or _hauler.state in [Hauler.State.CHARGE_WINDUP, Hauler.State.SLAM]
	_check(not reachable, "no charge or slam at Kaia on the catwalk")
	_teleport(8000.0)
	await _ticks(10)
	_check(_kaia.is_on_floor(), "back on the floor")
	_hauler.phase = phase
	_freeze_hauler(8300.0)


func _test_phases_and_win() -> void:
	print("third core: reinforcements, then the Hauler goes down and the exit opens")
	var soldiers_before: int = get_tree().get_nodes_in_group(&"enemies").size()
	for i: int in 2:
		_freeze_hauler(8300.0)
		_hauler.set_physics_process(true)
		_hauler.stun()
		var core_x: float = _hauler.global_position.x + Hauler.CORE_POINT.x * _hauler.facing
		_hauler.take_melee_hit(1, core_x)
		await get_tree().create_timer(Hauler.CORE_HIT_TIME + 0.2).timeout
		if i == 0:
			_check(_hauler.phase == 3, "phase 3")
			var soldiers_after: int = get_tree().get_nodes_in_group(&"enemies").size()
			_check(soldiers_after == soldiers_before + 2, "two soldiers called in (%d -> %d)" % [soldiers_before, soldiers_after])
	_check(_hauler.state == Hauler.State.DEAD, "the Hauler is down")
	await get_tree().create_timer(BossArena.WIN_DELAY + 0.3).timeout
	await _skip_radio()
	var exit: Area2D = _arena.get_node(^"Exit")
	_check(exit.monitoring and exit.visible, "the exit opens")
	_check(not _level.hud.is_boss_shown(), "boss bar gone")
	_check((_arena.get_node(^"Gate/Shape") as CollisionShape2D).disabled, "the gate opens")


# --- helpers ---------------------------------------------------------------------------

func _load_level() -> void:
	var tree: SceneTree = get_tree()
	var level: Node = (load(LEVEL) as PackedScene).instantiate()
	tree.root.add_child(level)
	tree.current_scene = level
	_level = level as Level
	_kaia = _level.kaia
	_hauler = tree.get_first_node_in_group(&"boss") as Hauler
	_arena = _level.get_node(^"Flow/Arena") as BossArena
	await _ticks(10)
	# Long waits (crane reload, ammo respawn) must not end in a death and a scene reload.
	_kaia.max_health = 99
	_kaia.health = 99


## Parks the Hauler at x, idle, so a test can line things up.
func _freeze_hauler(x: float) -> void:
	_hauler.set_physics_process(false)
	_hauler.global_position = Vector2(x, 900.0)
	_hauler.velocity = Vector2.ZERO
	_hauler._enter(Hauler.State.IDLE, 999.0)
	_hauler.set_physics_process(true)


func _crane_with_drop_near(x: float) -> Crane:
	var best: Crane = null
	for node: Node in get_tree().get_nodes_in_group(&"crane"):
		var crane: Crane = node as Crane
		if best == null or absf(crane.drop_x() - x) < absf(best.drop_x() - x):
			best = crane
	return best


func _teleport(x: float) -> void:
	_kaia.global_position = Vector2(x, 899.0)
	_kaia.velocity = Vector2.ZERO
	_kaia.reset_physics_interpolation()


func _skip_radio() -> void:
	var radio: RadioBox = _level.hud.radio
	var guard: int = 0
	while radio.is_playing() and guard < 60:
		await _press(&"interact")
		await _ticks(3)
		guard += 1


func _press(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await _ticks(2)
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)
	await _ticks(1)


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1
