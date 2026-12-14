extends Node
## Concord soldier behaviour test in the test room. Started by tools/test_soldier.gd.

const ROOM: String = "res://scenes/levels/test_room.tscn"

var _room: Node
var _kaia: Kaia
var _soldier: ConcordSoldier
var _fails: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_patrol_detect_alarm_search()
	await _test_takedown()
	await _test_no_takedown_from_front()
	await _test_damage()
	await _test_noise()
	print("TESTS %s (%d failed)" % ["PASSED" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)


func _test_patrol_detect_alarm_search() -> void:
	print("patrol / detection / alarm / search")
	await _load_room()
	var x0: float = _soldier.global_position.x
	await _ticks(60)
	_check(_soldier.state == ConcordSoldier.State.PATROL and _soldier.global_position.x < x0 - 100.0, "patrols left")
	await _ticks(220)
	_check(_soldier.facing == 1, "turns around at the end of the route")

	var seen: Array[ConcordSoldier.State] = []
	_soldier.state_changed.connect(func(s: ConcordSoldier.State) -> void: seen.append(s))
	_place_kaia(_soldier.global_position.x + 420.0 * _soldier.facing)
	_kaia.health = 99
	await _ticks(60)
	_check(_soldier.state == ConcordSoldier.State.COMBAT, "sees Kaia in front and enters combat within 1 s")
	_check(ConcordSoldier.State.SUSPICIOUS in seen, "goes through suspicious first")
	await _ticks(150)
	_check(not Alarm.active, "no alarm before 5 s")
	_check(_kaia.health < 99, "shoots at Kaia")
	await _ticks(160)
	_check(Alarm.active, "raises the alarm after ~5 s of combat")
	_check(get_tree().get_nodes_in_group(&"enemies").size() == 2, "reinforcement spawned")

	_place_kaia(200.0)
	await _ticks(130)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "loses sight and searches")
	await _ticks(420)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "keeps searching while the alarm is on")
	Alarm.reset()
	await _ticks(420)
	_check(_soldier.state in [ConcordSoldier.State.RETURN, ConcordSoldier.State.PATROL], "gives up and returns to patrol")


func _test_takedown() -> void:
	print("takedown from behind")
	await _load_room()
	await _ticks(5)
	_place_kaia(_soldier.global_position.x - 90.0 * _soldier.facing)
	await _ticks(2)
	_check(_kaia.takedown_target() == _soldier, "takedown available behind him")
	await _tap(&"interact")
	_check(_soldier.state == ConcordSoldier.State.KNOCKED_OUT, "soldier knocked out")
	_check(_kaia.state == Kaia.State.TAKEDOWN, "Kaia plays takedown")
	await _ticks(60)
	_check(not Alarm.active and _kaia.state == Kaia.State.IDLE, "silent: no alarm, back to idle")


func _test_no_takedown_from_front() -> void:
	print("no takedown from the front")
	await _load_room()
	await _ticks(5)
	_place_kaia(_soldier.global_position.x + 90.0 * _soldier.facing)
	await _ticks(2)
	_check(_kaia.takedown_target() == null, "no takedown in front of him")


func _test_damage() -> void:
	print("melee and pistol damage")
	await _load_room()
	await _ticks(5)
	_place_kaia(_soldier.global_position.x + 120.0 * _soldier.facing)
	_kaia._set_facing(-_soldier.facing)
	await _ticks(2)
	await _tap(&"punch")
	await _ticks(10)
	_check(_soldier.health == 2, "punch hits (3 -> 2)")
	await _ticks(30)
	_place_kaia(_soldier.global_position.x + 120.0 * _soldier.facing)
	await _ticks(1)
	await _tap(&"kick")
	await _ticks(12)
	_check(_soldier.health == 1, "kick hits (2 -> 1)")
	await _ticks(30)
	_place_kaia(_soldier.global_position.x + 60.0 * _soldier.facing)  # point blank
	await _ticks(1)
	await _tap(&"shoot")
	await _ticks(10)
	_check(_soldier.state == ConcordSoldier.State.DEAD and _soldier.collision_layer == 0, "pistol kills (2 damage)")


func _test_noise() -> void:
	print("gunshot noise")
	await _load_room()
	await _ticks(5)
	var behind: float = -float(_soldier.facing)
	_place_kaia(_soldier.global_position.x + 950.0 * behind)  # out of sight range, within hearing
	_kaia._set_facing(int(behind))  # shoot away from him
	await _ticks(2)
	await _tap(&"shoot")
	await _ticks(3)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "hears the shot and searches")


# --- helpers -----------------------------------------------------------------

func _load_room() -> void:
	if _room:
		_room.queue_free()
		await _ticks(2)
	for b: Node in get_tree().root.get_children():
		if b is Bullet:
			b.queue_free()
	_room = (load(ROOM) as PackedScene).instantiate()
	get_tree().root.add_child(_room)
	_kaia = _room.get_node("Kaia")
	_soldier = _room.get_node("Enemies/SoldierFloor")
	for other: Node in _room.get_node("Enemies").get_children():  # isolate one soldier
		if other is ConcordSoldier and other != _soldier:
			other.queue_free()
	await _ticks(30)


func _place_kaia(x: float) -> void:
	_kaia.global_position = Vector2(x, 899.0)
	_kaia.velocity = Vector2.ZERO


func _check(ok: bool, what: String) -> void:
	var extra: String = "" if ok else "  [soldier=%s kaia=%s alarm=%s]" % [
		ConcordSoldier.State.keys()[_soldier.state], Kaia.State.keys()[_kaia.state], Alarm.active]
	print(("  ok    " if ok else "  FAIL  ") + what + extra)
	if not ok:
		_fails += 1


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _ticks(2)
	Input.action_release(action)


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
