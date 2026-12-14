extends Node
## Grenade test in the test room: aim, meter, range, throw, blast, noise, pickup, carry-over.
## Started by tools/test_grenade.gd.

const ROOM: String = "res://scenes/levels/test_room.tscn"
const PICKUP: String = "res://scenes/levels/common/grenade_pickup.tscn"
const FLOOR_Y: float = 899.0

var _room: Level
var _kaia: Kaia
var _soldier: ConcordSoldier
var _fails: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_needs_grenades()
	await _test_aim_and_meter()
	await _test_throw_matches_prediction()
	await _test_cancel_keeps_grenade()
	await _test_blast_damage()
	await _test_blast_noise()
	await _test_blast_hurts_kaia()
	await _test_pickup()
	await _test_carry_over()
	print("TESTS %s (%d failed)" % ["PASSED" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)


func _test_needs_grenades() -> void:
	print("no grenades, no throw")
	await _load_room()
	_kaia.grenades = 0
	Input.action_press(&"grenade")
	await _ticks(10)
	_check(_kaia.state != Kaia.State.AIM, "cannot aim without grenades")
	Input.action_release(&"grenade")
	await _ticks(2)


func _test_aim_and_meter() -> void:
	print("aim and power meter")
	await _load_room()
	_kaia.grenades = 3
	_place_kaia(600.0)
	await _ticks(2)
	Input.action_press(&"grenade")
	await _ticks(3)
	_check(_kaia.state == Kaia.State.AIM, "holding the key aims")
	var aim: GrenadeAim = _aim_node()
	_check(aim != null and aim.visible, "trajectory and meter shown")
	var early: float = _kaia.grenade_charge
	_check(early > 0.0 and early < 0.2, "meter starts low (%.2f)" % early)
	await _ticks(30)
	var half: float = _kaia.grenade_charge
	_check(half > 0.4 and half < 0.65, "about half after 0.5 s (%.2f)" % half)
	await _ticks(40)
	_check(is_equal_approx(_kaia.grenade_charge, 1.0), "full after 1 s and stays there")
	_check(_kaia.grenades == 3, "nothing spent while aiming")
	# Range on open flat ground (the test room has platforms in the way: use the formula).
	var near: float = _flat_range(_kaia.throw_velocity(0.0))
	var far: float = _flat_range(_kaia.throw_velocity(1.0))
	print("    flat range: min %.0f px, max %.0f px" % [near, far])
	_check(near > 250.0 and near < 500.0, "weakest throw lands ~330 px away")
	_check(far > 1300.0 and far < 1700.0, "strongest throw lands ~1400 px away")
	Input.action_release(&"grenade")
	await _ticks(2)


func _test_throw_matches_prediction() -> void:
	print("throw follows the predicted arc")
	await _load_room()
	_kaia.grenades = 2
	_place_kaia(600.0)
	await _ticks(2)
	Input.action_press(&"grenade")
	await _ticks(30)
	var predicted: Vector2 = _aim_node().predict(_kaia.throw_origin(), _kaia.throw_velocity())
	Input.action_release(&"grenade")
	await _ticks(1)
	_check(_kaia.state == Kaia.State.THROW, "releasing throws")
	_check(_kaia.grenades == 1, "one grenade spent")
	var grenade: Grenade = _find_grenade()
	_check(grenade != null, "grenade in the level")
	if grenade == null:
		return
	var landed: Array[Vector2] = []
	grenade.bounced.connect(func(at: Vector2) -> void: landed.append(at))
	var blasts: Array[Vector2] = []
	grenade.exploded.connect(func(at: Vector2) -> void: blasts.append(at))
	await _ticks(84)
	_check(blasts.is_empty(), "no blast before the fuse")
	await _ticks(10)
	_check(blasts.size() == 1, "explodes after 1.5 s")
	_check(not landed.is_empty() and landed[0].distance_to(predicted) < 60.0,
		"first bounce near the predicted point %s (got %s)" % [predicted, landed])
	await _ticks(20)
	_check(_kaia.state == Kaia.State.IDLE, "back to idle after the throw")


func _test_cancel_keeps_grenade() -> void:
	print("cancel keeps the grenade")
	await _load_room()
	_kaia.grenades = 1
	_place_kaia(600.0)
	await _ticks(2)
	Input.action_press(&"grenade")
	await _ticks(15)
	await _tap(&"jump")
	_check(_kaia.state in [Kaia.State.JUMP_TAKEOFF, Kaia.State.AIR], "jump cancels the aim")
	Input.action_release(&"grenade")
	await _ticks(5)
	_check(_kaia.grenades == 1 and _find_grenade() == null, "grenade not thrown nor spent")
	await _ticks(60)


func _test_blast_damage() -> void:
	print("blast damage on soldiers")
	await _load_room()
	_place_kaia(200.0)
	_blast_at(_soldier.global_position + Vector2(0.0, -5.0))
	await _ticks(2)
	_check(_soldier.state == ConcordSoldier.State.DEAD, "point blank kills a full-health soldier")
	await _load_room()
	_place_kaia(200.0)
	_blast_at(_soldier.global_position + Vector2(200.0, -5.0))
	await _ticks(2)
	_check(_soldier.health == 2 and _soldier.is_alive(), "edge of the blast: 1 damage (3 -> 2)")
	await _load_room()
	_place_kaia(200.0)
	_blast_at(_soldier.global_position + Vector2(400.0, -5.0))
	await _ticks(2)
	_check(_soldier.health == 3, "out of range: no damage")


func _test_blast_noise() -> void:
	print("blast noise")
	await _load_room()
	_place_kaia(200.0)
	var at: Vector2 = _soldier.global_position + Vector2(900.0, -5.0)
	_blast_at(at)
	await _ticks(2)
	_check(_soldier.state == ConcordSoldier.State.SEARCH, "a soldier 900 px away comes to look")
	_check(absf(_soldier.last_known.x - at.x) < 60.0, "he goes to the blast, not to Kaia")
	_check(not Alarm.active, "the blast alone does not raise the alarm")


func _test_blast_hurts_kaia() -> void:
	print("blast hurts Kaia")
	await _load_room()
	_place_kaia(600.0)
	await _ticks(2)
	var before: int = _kaia.health
	_blast_at(Vector2(700.0, FLOOR_Y - 5.0))
	await _ticks(2)
	_check(_kaia.health == before - 2, "2 damage within the radius (%d -> %d)" % [before, _kaia.health])
	_check(_kaia.state == Kaia.State.HURT, "knocked back")


func _test_pickup() -> void:
	print("pickup")
	await _load_room()
	_kaia.grenades = 2
	_place_kaia(600.0)
	await _ticks(2)
	var pickup: GrenadePickup = (load(PICKUP) as PackedScene).instantiate()
	_room.add_child(pickup)
	pickup.global_position = Vector2(600.0, 900.0)
	await _ticks(4)
	_check(_kaia.grenades == 3, "walking over a pouch adds a grenade")
	_check(not is_instance_valid(pickup) or pickup.is_queued_for_deletion(), "pouch taken")
	var full: GrenadePickup = (load(PICKUP) as PackedScene).instantiate()
	_room.add_child(full)
	full.global_position = Vector2(600.0, 900.0)
	await _ticks(4)
	_check(_kaia.grenades == 3 and is_instance_valid(full), "at 3 she leaves it there")


func _test_carry_over() -> void:
	print("carried to the next level")
	Level.carried_grenades = 2
	await _load_room()
	_check(_kaia.grenades == 2, "starts the level with what she carried")
	_check(_room.hud.status.grenades == 2, "HUD shows them")
	Level.new_game()
	await _load_room()
	_check(_kaia.grenades == 0, "a new game starts with none")


# --- helpers ---------------------------------------------------------------------

func _load_room() -> void:
	if _room:
		_room.queue_free()
		await _ticks(2)
	for node: Node in get_tree().root.get_children():
		if node is Bullet or node is Grenade:
			node.queue_free()
	Alarm.reset()
	_room = (load(ROOM) as PackedScene).instantiate()
	get_tree().root.add_child(_room)
	_kaia = _room.get_node("Kaia")
	_soldier = _room.get_node("Enemies/SoldierFloor")
	for other: Node in _room.get_node("Enemies").get_children():  # isolate one soldier
		if other is ConcordSoldier and other != _soldier:
			other.queue_free()
	await _ticks(30)


func _blast_at(at: Vector2) -> void:
	var grenade := Grenade.new()
	_room.add_child(grenade)
	grenade.global_position = at
	grenade.explode()


## Horizontal distance from her feet to where a throw lands back at feet level.
func _flat_range(velocity: Vector2) -> float:
	var height: float = -Kaia.THROW_HAND.y  # hand above the feet
	var g: float = Grenade.GRAVITY
	var t: float = (-velocity.y + sqrt(velocity.y * velocity.y + 2.0 * g * height)) / g
	return Kaia.THROW_HAND.x + absf(velocity.x) * t


func _find_grenade() -> Grenade:
	for node: Node in _room.get_children():
		if node is Grenade and not node.is_queued_for_deletion():
			return node
	return null


func _aim_node() -> GrenadeAim:
	for node: Node in _kaia.get_children():
		if node is GrenadeAim:
			return node
	return null


func _place_kaia(x: float) -> void:
	_kaia.global_position = Vector2(x, FLOOR_Y)
	_kaia.velocity = Vector2.ZERO
	_kaia.reset_physics_interpolation()


func _check(ok: bool, what: String) -> void:
	var extra: String = "" if ok else "  [kaia=%s grenades=%d soldier=%s]" % [
		Kaia.State.keys()[_kaia.state], _kaia.grenades, ConcordSoldier.State.keys()[_soldier.state]]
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
