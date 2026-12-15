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
	await _test_hears_running()
	await _test_sneak_is_silent()
	await _test_calls_allies()
	await _test_finds_body()
	await _test_burst_fire()
	await _test_feels_kaia_behind()
	await _test_melee()
	await _test_chases_heading()
	await _test_hiding()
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
	await _ticks(200)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "loses sight, chases, then searches")
	await _ticks(420)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "keeps searching while the alarm is on")
	Alarm.reset()
	await _ticks(420)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "after a fight he keeps searching longer")
	await _ticks(800)
	_check(_soldier.state in [ConcordSoldier.State.RETURN, ConcordSoldier.State.PATROL], "finally gives up and returns to patrol")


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
	_soldier.set(&"_melee_cooldown", 99.0)  # this test is about Kaia's hits, not his strike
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


func _test_hears_running() -> void:
	print("hears Kaia running behind him")
	await _load_room()
	var f: int = _soldier.facing
	_place_kaia(_soldier.global_position.x - 300.0 * f)
	_kaia.health = 99
	var run: StringName = &"move_right" if f > 0 else &"move_left"  # run toward his back
	Input.action_press(run)
	await _ticks(8)
	Input.action_release(run)
	await _ticks(4)
	_check(_soldier.facing == -f, "turns around toward the footsteps")
	_check(_soldier.state in [ConcordSoldier.State.SUSPICIOUS, ConcordSoldier.State.COMBAT], "becomes suspicious")


func _test_sneak_is_silent() -> void:
	print("crouch-walking behind him is silent")
	await _load_room()
	_soldier.patrol_left = 0.0  # guard in place, so only hearing could turn him
	_soldier.patrol_right = 0.0
	var f: int = _soldier.facing
	_place_kaia(_soldier.global_position.x - 300.0 * f)
	var sneak: StringName = &"move_right" if f > 0 else &"move_left"
	Input.action_press(&"crouch")
	Input.action_press(sneak)
	await _ticks(66)
	Input.action_release(sneak)
	_check(_soldier.facing == f and _soldier.state == ConcordSoldier.State.PATROL, "does not notice")
	_check(_kaia.takedown_target() == _soldier, "takedown available after sneaking up")
	Input.action_release(&"crouch")


func _test_calls_allies() -> void:
	print("calls the soldiers nearby when a fight starts")
	await _load_room()
	var f: int = _soldier.facing
	var ally: ConcordSoldier = _add_soldier(_soldier.global_position.x - 700.0 * f, -f)
	await _ticks(5)
	_place_kaia(_soldier.global_position.x + 420.0 * f)
	_kaia.health = 99
	await _ticks(60)
	_check(_soldier.state == ConcordSoldier.State.COMBAT, "first soldier fights")
	_check(ally.state in [ConcordSoldier.State.SEARCH, ConcordSoldier.State.COMBAT], "the ally comes to help")


func _test_finds_body() -> void:
	print("finds a downed comrade")
	await _load_room()
	var f: int = _soldier.facing
	_place_kaia(_soldier.global_position.x - 1500.0 * f)  # far away and out of sight
	var x: float = _soldier.global_position.x
	_soldier.knock_out()
	var finder: ConcordSoldier = _add_soldier(x + 450.0 * f, -f)  # facing the body
	var far: ConcordSoldier = _add_soldier(x + 1200.0 * f, f)  # facing away, within call range
	await _ticks(30)
	_check(_soldier.has_meta(&"discovered"), "the body is spotted")
	_check(finder.state == ConcordSoldier.State.SEARCH and finder.get(&"_alerted"), "he searches, now on edge")
	_check(far.state == ConcordSoldier.State.SEARCH, "and calls the others")


func _test_burst_fire() -> void:
	print("fires in bursts")
	await _load_room()
	var shots: Array[int] = [0]
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Bullet and (n as Bullet).style == &"enemy":
			shots[0] += 1)
	_place_kaia(_soldier.global_position.x + 420.0 * _soldier.facing)
	_kaia.health = 99
	await _ticks(90)  # ~1.5 s: detect, aim, one burst
	_check(shots[0] >= 3, "three rounds in the first burst (%d)" % shots[0])
	_check(_kaia.health >= 97, "Kaia's hurt time keeps one burst from landing every round")


func _test_feels_kaia_behind() -> void:
	print("in a fight, slipping behind him does not lose him")
	await _load_room()
	var f: int = _soldier.facing
	_place_kaia(_soldier.global_position.x + 400.0 * f)
	_kaia.health = 99
	await _ticks(60)
	_check(_soldier.state == ConcordSoldier.State.COMBAT, "fighting")
	_place_kaia(_soldier.global_position.x - 260.0 * f)  # right behind his back
	await _ticks(5)
	_check(_soldier.facing == -f and _soldier.sees_player, "turns to face her")
	await _ticks(120)
	_check(_soldier.state in [ConcordSoldier.State.COMBAT, ConcordSoldier.State.MELEE], "keeps fighting")


func _test_melee() -> void:
	print("rifle butt when Kaia is in his face")
	await _load_room()
	var f: int = _soldier.facing
	_place_kaia(_soldier.global_position.x + 400.0 * f)
	_kaia.health = 99
	await _ticks(60)
	var seen: Array[bool] = [false]
	_soldier.state_changed.connect(func(s: ConcordSoldier.State) -> void:
		if s == ConcordSoldier.State.MELEE:
			seen[0] = true)
	_place_kaia(_soldier.global_position.x + 110.0 * f)
	var health: int = _kaia.health
	await _ticks(40)
	_check(seen[0], "strikes instead of backing off")
	_check(_kaia.health < health, "the strike hurts")
	_check(not _soldier.can_be_taken_down_by(_kaia), "no takedown while he strikes or fights")


func _test_chases_heading() -> void:
	print("chases where she was running to")
	await _load_room()
	_soldier.patrol_left = 0.0
	_soldier.patrol_right = 0.0
	var f: int = _soldier.facing
	_place_kaia(_soldier.global_position.x + 450.0 * f)
	_kaia.health = 99
	await _ticks(60)
	var x0: float = _soldier.global_position.x
	# She runs on, away from him, and vanishes (teleported far out of sight).
	_kaia.velocity = Vector2(520.0 * f, 0.0)
	await _ticks(1)
	_kaia.set(&"input_enabled", false)
	_place_kaia(_soldier.global_position.x + 3000.0 * f)
	await _ticks(150)
	_check((_soldier.global_position.x - x0) * f > 450.0 + 150.0, "runs on past where he last saw her")
	_kaia.set(&"input_enabled", true)


## Dark niches: hidden Kaia is not seen even in his face, unless he watched her go in.
func _test_hiding() -> void:
	print("hiding in a dark niche")
	await _load_room()
	var guard: ConcordSoldier = _add_soldier(_soldier.global_position.x, 1)
	_soldier.queue_free()
	_soldier = guard
	var niche_x: float = guard.global_position.x - 200.0  # behind him
	_add_niche(niche_x)
	_kaia.health = 99
	await _ticks(10)

	_place_kaia(niche_x + 30.0)
	await _ticks(5)
	await _tap(&"move_up")
	_check(_kaia.state == Kaia.State.HIDE and _kaia.is_hidden(), "up in a niche: hidden")
	_check(absf(_kaia.global_position.x - niche_x) < 1.0, "steps to the niche's center")
	await _ticks(20)
	_check(_kaia.sprite.modulate.v < 0.4, "fades into the shadow")
	guard.call(&"_set_facing", niche_x)  # he turns and looks straight at the niche
	await _ticks(90)
	_check(not guard.sees_player and guard.state == ConcordSoldier.State.PATROL, "he looks right at her and sees nothing")
	guard.start_search(_kaia.global_position)
	await _ticks(60)
	_check(guard.state == ConcordSoldier.State.SEARCH and not guard.sees_player, "searching close by, he does not feel her either")
	Input.action_press(&"move_right")
	await _ticks(3)
	Input.action_release(&"move_right")
	_check(_kaia.state != Kaia.State.HIDE and not _kaia.is_hidden(), "a move steps out")
	await _ticks(60)
	_check(guard.sees_player, "out of the shadow he sees her")
	await _ticks(20)
	_check(_kaia.sprite.modulate.v > 0.9, "back to full light")

	print("hiding in plain sight does not work")
	await _load_room()
	var watcher: ConcordSoldier = _add_soldier(_soldier.global_position.x, 1)
	_soldier.queue_free()
	_soldier = watcher
	_add_niche(watcher.global_position.x + 300.0)
	_kaia.health = 99
	_place_kaia(watcher.global_position.x + 300.0)
	await _ticks(20)
	_check(watcher.sees_player, "he sees her in front of the niche")
	await _tap(&"move_up")
	_check(_kaia.state == Kaia.State.HIDE and not _kaia.is_hidden(), "she steps in, but he saw it")
	await _ticks(60)
	_check(watcher.sees_player and watcher.state == ConcordSoldier.State.COMBAT, "he still sees her and fights")

	print("takedown straight from the niche")
	await _load_room()
	var walker: ConcordSoldier = _add_soldier(_soldier.global_position.x, 1)
	_soldier.queue_free()
	_soldier = walker
	_add_niche(walker.global_position.x - 90.0)
	_place_kaia(walker.global_position.x - 90.0)
	await _ticks(5)
	await _tap(&"move_up")
	_check(_kaia.is_hidden(), "hidden behind him")
	await _tap(&"interact")
	_check(walker.state == ConcordSoldier.State.KNOCKED_OUT and _kaia.state == Kaia.State.TAKEDOWN, "out of the shadow into a takedown")


func _add_niche(x: float) -> void:
	var spot: HidingSpot = HidingSpot.new()
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(120.0, 260.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -130.0)
	spot.add_child(shape)
	_room.add_child(spot)
	spot.global_position = Vector2(x, 900.0)


func _add_soldier(x: float, facing_dir: int) -> ConcordSoldier:
	var s: ConcordSoldier = (load("res://scenes/enemies/concord_soldier.tscn") as PackedScene).instantiate()
	s.patrol_left = 0.0
	s.patrol_right = 0.0
	s.start_facing = facing_dir
	_room.get_node("Enemies").add_child(s)
	s.global_position = Vector2(x, 899.0)
	s.set(&"_home_x", x)
	return s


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
