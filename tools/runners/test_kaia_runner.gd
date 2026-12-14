extends Node
## Headless behaviour test for Kaia's state machine in the test room, driven by simulated input.
## Run: godot --headless --path . --script res://tools/test_kaia.gd   (exit code 1 on failure)

const ROOM: String = "res://scenes/levels/test_room.tscn"

var _kaia: Kaia
var _fails: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var room: Node = (load(ROOM) as PackedScene).instantiate()
	get_tree().root.add_child(room)
	_kaia = room.get_node("Kaia")
	# Movement only: soldiers would hear the shots and come for her (see test_soldier).
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await _ticks(40)
	_check(_kaia.is_on_floor() and _kaia.state == Kaia.State.IDLE, "starts idle on the floor")

	var x0: float = _kaia.global_position.x
	Input.action_press(&"move_right")
	await _ticks(30)
	_check(_kaia.state == Kaia.State.RUN and _kaia.global_position.x > x0 + 100.0, "runs right")
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	await _ticks(10)
	_check(_kaia.facing == -1 and _kaia.sprite.flip_h, "turns left with flip_h")
	Input.action_release(&"move_left")
	await _ticks(30)
	_check(_kaia.state == Kaia.State.IDLE, "stops to idle")

	var y0: float = _kaia.global_position.y
	Input.action_press(&"jump")
	await _ticks(2)
	_check(_kaia.state == Kaia.State.JUMP_TAKEOFF, "jump takeoff")
	await _ticks(20)
	_check(_kaia.state == Kaia.State.AIR and _kaia.global_position.y < y0 - 150.0, "in the air, high enough")
	Input.action_release(&"jump")
	await _ticks(80)
	_check(_kaia.is_on_floor() and _kaia.state in [Kaia.State.LAND, Kaia.State.IDLE], "lands")
	await _ticks(20)

	Input.action_press(&"crouch")
	await _ticks(3)
	_check(_kaia.state == Kaia.State.CROUCH_DOWN and _kaia.sprite.animation == &"crouch_down"
		and not _kaia.crouch_shape.disabled, "lowers into the crouch with short shape")
	await _ticks(25)
	_check(_kaia.state == Kaia.State.CROUCH, "settles into the crouch")
	Input.action_press(&"move_right")
	await _ticks(10)
	_check(_kaia.state == Kaia.State.CROUCH_WALK, "crouch walk")
	Input.action_release(&"move_right")
	var ammo: int = _kaia.ammo
	await _tap(&"shoot")
	_check(_kaia.state == Kaia.State.SHOOT and _kaia.sprite.animation == &"shoot_crouch" and _kaia.ammo == ammo - 1, "crouch shot uses ammo")
	await _ticks(40)
	_check(_kaia.state == Kaia.State.CROUCH, "back to crouch after shot")
	Input.action_release(&"crouch")
	await _ticks(3)
	_check(_kaia.state == Kaia.State.STAND_UP and _kaia.stand_shape.disabled == false, "stands up through the reversed animation")
	await _ticks(25)
	_check(_kaia.state == Kaia.State.IDLE, "back to idle")

	await _tap(&"punch")
	_check(_kaia.state == Kaia.State.PUNCH, "punch")
	await _ticks(40)
	await _tap(&"kick")
	_check(_kaia.state == Kaia.State.KICK, "kick")
	await _ticks(40)
	await _tap(&"shoot")
	_check(_kaia.state == Kaia.State.SHOOT and _kaia.sprite.animation == &"shoot_stand", "standing shot")
	await _ticks(40)

	_kaia.ammo = 0
	await _tap(&"shoot")
	_check(_kaia.state != Kaia.State.SHOOT, "no shot without ammo")

	await _test_feel()
	await _test_roll()
	await _test_stand_under_one_way()

	await _test_ladder()
	await _test_ledge()

	_kaia.take_damage(1, _kaia.global_position.x + 100.0)
	_check(_kaia.state == Kaia.State.HURT and _kaia.velocity.x < 0.0, "hurt with knockback away from attacker")
	await _ticks(60)
	_kaia.take_damage(99, _kaia.global_position.x - 100.0)
	_check(_kaia.state == Kaia.State.DEATH and _kaia.health == 0, "death")
	Input.action_press(&"move_right")
	await _ticks(20)
	_check(_kaia.state == Kaia.State.DEATH, "no control after death")
	Input.action_release(&"move_right")

	print("TESTS %s (%d failed)" % ["PASSED" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)


## Attacks cancel after their hit, presses during the locked part are buffered, and jumps
## and landings squash the sprite.
func _test_feel() -> void:
	_kaia.ammo = 12
	await _ticks(20)
	await _tap(&"punch")
	await _tap(&"jump")  # during the wind-up: buffered
	var cancelled: bool = false
	for i: int in 30:
		await _ticks(1)
		if _kaia.state == Kaia.State.JUMP_TAKEOFF or _kaia.state == Kaia.State.AIR:
			cancelled = true
			break
	_check(cancelled, "a jump pressed mid-punch cancels the punch's recovery")
	_check(_kaia.sprite.scale.y > 1.0, "take-off stretches the sprite (%.2f)" % _kaia.sprite.scale.y)
	await _ticks(90)
	_check(_kaia.is_on_floor() and _kaia.sprite.scale.is_equal_approx(Vector2.ONE), "springs back after landing")
	await _tap(&"punch")
	await _tap(&"kick")
	var chained: bool = false
	for i: int in 30:
		await _ticks(1)
		if _kaia.state == Kaia.State.KICK:
			chained = true
			break
	_check(chained, "punch chains into a buffered kick")
	await _ticks(40)
	Input.action_press(&"move_right")
	await _tap(&"punch")
	await _ticks(20)
	_check(_kaia.state == Kaia.State.RUN, "holding a direction runs out of the punch")
	Input.action_release(&"move_right")
	await _ticks(40)


func _test_roll() -> void:
	await _ticks(30)
	var x0: float = _kaia.global_position.x
	var health: int = _kaia.health
	Input.action_press(&"move_right")
	await _tap(&"roll")
	Input.action_release(&"move_right")
	_check(_kaia.state == Kaia.State.ROLL and _kaia.sprite.animation == &"roll" and _kaia.facing == 1,
		"rolls the way she pushes")
	_check(not _kaia.crouch_shape.disabled and _kaia.stand_shape.disabled, "rolls low (crouch shape)")
	_kaia.take_damage(1, _kaia.global_position.x + 50.0)
	_check(_kaia.health == health and _kaia.state == Kaia.State.ROLL, "cannot be hurt mid-roll")
	await _ticks(40)
	_check(_kaia.state != Kaia.State.ROLL and _kaia.global_position.x > x0 + 200.0,
		"roll covers ground and ends (%.0f px)" % (_kaia.global_position.x - x0))
	await _tap(&"roll")
	_check(_kaia.state != Kaia.State.ROLL, "no roll during the cooldown")
	await _ticks(int(Kaia.ROLL_COOLDOWN * 60.0) + 2)
	await _tap(&"roll")
	_check(_kaia.state == Kaia.State.ROLL, "rolls again after the cooldown")
	await _ticks(45)
	_check(_kaia.state in [Kaia.State.IDLE, Kaia.State.CROUCH, Kaia.State.STAND_UP], "comes out of the roll")
	# Back where she started, standing, for the next tests.
	_kaia.global_position = Vector2(x0, 899.0)
	_kaia.velocity = Vector2.ZERO
	await _ticks(40)


## A one-way platform just above her head is not a ceiling: she must still stand up under it.
func _test_stand_under_one_way() -> void:
	var feet: Vector2 = _kaia.global_position
	var shelf := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(400.0, 24.0)
	shape.shape = rect
	shape.one_way_collision = true
	shelf.add_child(shape)
	shelf.position = feet + Vector2(0.0, -200.0)
	_kaia.get_parent().add_child(shelf)
	Input.action_press(&"crouch")
	await _ticks(30)
	Input.action_release(&"crouch")
	await _ticks(30)
	_check(_kaia.state == Kaia.State.IDLE, "stands up under a one-way platform")
	shelf.queue_free()
	await _ticks(5)


func _test_ladder() -> void:
	_kaia.global_position = Vector2(2600.0, 899.0)
	_kaia.velocity = Vector2.ZERO
	await _ticks(10)
	Input.action_press(&"move_up")
	await _ticks(4)
	_check(_kaia.state == Kaia.State.CLIMB and _kaia.sprite.animation == &"ladder_climb", "grabs the ladder with up")
	await _ticks(100)
	Input.action_release(&"move_up")
	await _ticks(10)
	_check(_kaia.state == Kaia.State.IDLE and _kaia.is_on_floor() and absf(_kaia.global_position.y - 516.0) < 4.0,
		"climbs to the top and stands on the platform  [y=%.0f]" % _kaia.global_position.y)
	Input.action_press(&"move_down")
	await _ticks(4)
	_check(_kaia.state == Kaia.State.CLIMB, "climbs back down from the top with down")
	await _ticks(100)
	Input.action_release(&"move_down")
	await _ticks(10)
	_check(_kaia.is_on_floor() and absf(_kaia.global_position.y - 900.0) < 4.0, "reaches the floor  [y=%.0f]" % _kaia.global_position.y)


func _test_ledge() -> void:
	# OfficeUpper: solid slab with its left corner at x = 7879.5, top y = 380.
	var corner_x: float = 8350.0 - 470.5
	_kaia.global_position = Vector2(corner_x - 45.0, 899.0)
	_kaia.velocity = Vector2.ZERO
	Input.action_press(&"move_right")
	await _ticks(2)
	Input.action_release(&"move_right")
	_kaia.global_position.x = corner_x - 45.0
	await _ticks(20)
	Input.action_press(&"jump")
	await _ticks(60)
	Input.action_release(&"jump")
	_check(_kaia.state == Kaia.State.LEDGE_HANG and _kaia.sprite.animation == &"ledge_hang", "grabs the ledge on the way down")
	await _ticks(20)
	_check(_kaia.state == Kaia.State.LEDGE_HANG and absf(_kaia.global_position.y - (380.0 + Kaia.HANG_HEIGHT)) < 2.0, "keeps hanging")
	await _tap(&"move_up")
	_check(_kaia.state == Kaia.State.LEDGE_CLIMB, "climbs with up")
	await _ticks(40)
	_check(_kaia.state == Kaia.State.IDLE and _kaia.is_on_floor() and absf(_kaia.global_position.y - 380.0) < 4.0,
		"stands on top of the ledge  [pos=%s]" % _kaia.global_position)
	_kaia.global_position = Vector2(300.0, 899.0)
	await _ticks(20)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what + ("" if ok else "  [state=%s anim=%s]" % [Kaia.State.keys()[_kaia.state], _kaia.sprite.animation]))
	if not ok:
		_fails += 1


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _ticks(2)
	Input.action_release(action)


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
