extends Node
## Act I levels 1 and 2 test (level 3 and the boss: test_boss_runner.gd). Started by tools/test_level.gd.

const LEVEL: String = "res://scenes/levels/act1/act1_level1.tscn"
const LEVEL2: String = "res://scenes/levels/act1/act1_level2.tscn"
const LEVEL3: String = "res://scenes/levels/act1/act1_level3.tscn"

var _level: Level
var _kaia: Kaia
var _fails: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_start()
	_test_hint_labels()
	await _test_intro()
	await _test_radio()
	await _test_ledge_climb()
	await _test_ladder()
	await _test_seen_through_hatch()
	await _test_ammo_pickup()
	await _test_medkit_pickup()
	await _test_level1_building()
	await _test_checkpoint_and_respawn()
	await _test_exit()
	await _test_level2_start()
	await _test_level2_routes()
	await _test_level2_building()
	await _test_level2_exit()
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


func _test_hint_labels() -> void:
	print("hint labels on every device")
	var device: Node = get_tree().root.get_node(^"InputDevice")
	for pad: bool in [false, true]:
		device.set(&"using_gamepad", pad)
		for family: int in [0, 1, 2]:
			device.set(&"family", family)
			var bad: Array[String] = []
			for action: StringName in [&"move", &"climb", &"jump", &"move_up", &"crouch", &"interact", &"shoot", &"pause"]:
				var text: String = device.call(&"label", action)
				if text.is_empty() or "?" in text:
					bad.append("%s=%s" % [action, text])
			_check(bad.is_empty(), "%s family %d: every hint action has a name %s" % ["gamepad" if pad else "keyboard", family, bad])
			if not pad:
				break
	device.set(&"using_gamepad", false)
	device.set(&"family", 0)


func _test_intro() -> void:
	print("opening illustration before Act I")
	var tree: SceneTree = get_tree()
	var intro: IllustrationScene = (load("res://scenes/ui/intro.tscn") as PackedScene).instantiate()
	tree.root.add_child(intro)
	tree.current_scene = intro
	await _ticks(5)
	var caption: Label = intro.get_node("%Caption")
	_check(intro.get_node("%Picture").texture != null, "illustration is loaded")
	_check(caption.text == tr("INTRO_CAPTION_01"), "starts on the first caption")
	var music: AudioStreamPlayer = intro.get_node("%Music")
	_check(music.playing and (music.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "intro theme plays and loops")
	await tree.create_timer(4.0).timeout
	_check(caption.text == tr("INTRO_CAPTION_01"), "a caption waits for the player")
	await _press_advance()
	_check(caption.text == tr("INTRO_CAPTION_02"), "a press goes to the next caption")
	var skip := InputEventAction.new()
	skip.action = &"pause"
	skip.pressed = true
	Input.parse_input_event(skip)
	await _ticks(2)
	skip = InputEventAction.new()
	skip.action = &"pause"
	Input.parse_input_event(skip)
	await tree.create_timer(IllustrationScene.FADE + 0.5).timeout
	_check(tree.current_scene != null and tree.current_scene.scene_file_path == LEVEL, "skip goes on to Act I level 1")


func _test_radio() -> void:
	print("Echo's first contact on the radio")
	Level.clear_progress()
	await _load_level()
	_freeze_enemies()
	var radio: RadioBox = _level.hud.radio
	_check(not radio.visible, "radio silent at the start")
	var trigger_x: float = (_level.get_node("Flow/RadioFirstContact") as Node2D).global_position.x
	var touch_was: bool = (_level.get_node("TouchControls") as CanvasLayer).visible
	_place(Vector2(trigger_x - 120.0, 899.0))
	Input.action_press(&"move_right")
	await _ticks(30)
	Input.action_release(&"move_right")
	_check(radio.visible and radio.is_playing(), "radio plays when Kaia walks in")
	_check(get_tree().paused, "game pauses during the radio")
	var music: Node = get_tree().root.get_node(^"Music")
	_check(music.call(&"current") == _level.music and _level.music != null, "Act I ambient track is playing")
	_check(music.get(&"_ducked"), "music ducks under the radio")
	var hiss: AudioStreamPlayer = radio.get("_static_player")
	_check(hiss.playing and (hiss.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "static loops under the talk")
	_check(not _level.get_node("TouchControls").visible, "touch controls hide during the radio")
	_check(is_zero_approx(_level.hud.status.self_modulate.a), "status block steps aside")
	var name_label: Label = radio.get_node("%Name")
	var text_label: Label = radio.get_node("%Text")
	_check(name_label.text == tr("DLG_NAME_UNKNOWN").to_upper(), "Echo is still an unknown signal")
	_check(radio.get_node("%KaiaSide").modulate != Color.WHITE, "Kaia's side is dimmed while Echo talks")
	var kaia_x: float = _kaia.global_position.x
	await get_tree().create_timer(6.0).timeout
	_check(text_label.text == tr("DLG_ECHO_FIRST_CONTACT_01") and radio.is_playing(), "a line waits for the player")
	_check(is_equal_approx(_kaia.global_position.x, kaia_x), "Kaia does not move while paused")
	var done: Array[bool] = [false]  # lambdas capture locals by value: use a container
	radio.finished.connect(func() -> void: done[0] = true)
	await _press_advance()
	_check(text_label.text == tr("DLG_KAIA_FIRST_CONTACT_01"), "a press goes to the next line")
	await _press_advance()
	_check(text_label.text == tr("DLG_KAIA_FIRST_CONTACT_01") and is_equal_approx(text_label.visible_ratio, 1.0), "a press mid-line finishes typing first")
	var presses: int = 0
	while radio.is_playing() and presses < 20:
		await get_tree().create_timer(2.0).timeout
		await _press_advance()
		presses += 1
	await get_tree().create_timer(1.0).timeout
	_check(done[0] and presses == 5, "six lines, then the radio closes")
	_check(not get_tree().paused and not radio.visible, "game resumes afterwards")
	_check(not hiss.playing, "static stops when the radio closes")
	_check(not music.get(&"_ducked"), "music comes back after the radio")
	var music_player: AudioStreamPlayer = music.get(&"_player")
	var position_before: float = music_player.get_playback_position()
	_check(_level.get_node("TouchControls").visible == touch_was and is_equal_approx(_level.hud.status.self_modulate.a, 1.0), "HUD comes back, touch controls as they were")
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
	_check(music_player.get_playback_position() > position_before, "music keeps going across a respawn")


func _press_advance() -> void:
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _ticks(2)
	var release := InputEventAction.new()
	release.action = &"interact"
	Input.parse_input_event(release)
	await _ticks(2)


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


func _test_seen_through_hatch() -> void:
	print("soldier on alert notices Kaia climbing out of the hatch")
	await _load_level()
	var soldier: ConcordSoldier = _level.get_node("Enemies/SoldierUpper")
	var ladder: Node2D = _level.get_node("Ladder")
	_freeze_enemies()
	_place(Vector2(ladder.global_position.x, 899.0))
	_kaia.health = 99
	Input.action_press(&"move_up")
	for i: int in 400:
		await _ticks(1)
		if _kaia.global_position.y < 240.0 + 185.0:
			break
	Input.action_release(&"move_up")
	_check(_kaia.state == Kaia.State.CLIMB, "Kaia on the ladder, head above the upper floor (feet y %d)" % _kaia.global_position.y)
	soldier.global_position = Vector2(ladder.global_position.x + 110.0, 239.0)
	soldier.facing = 1  # looking away from the hatch
	soldier.process_mode = Node.PROCESS_MODE_INHERIT
	_level.get_node("Enemies").process_mode = Node.PROCESS_MODE_INHERIT
	soldier.start_search(soldier.global_position)
	await _ticks(10)
	_check(soldier.sees_player, "he notices her (state %s)" % ConcordSoldier.State.keys()[soldier.state])
	_check(soldier.facing == -1, "and turns to her")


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
	_check(_sfx_playing("ammo_pickup"), "plays the ammo pickup sound")


func _test_medkit_pickup() -> void:
	print("medkit pickup")
	await _load_level()
	_freeze_enemies()
	var kit: Node2D = _level.get_node("Props/Medkit1")
	_kaia.health = _kaia.max_health
	_place(kit.global_position + Vector2(-200.0, -1.0))
	Input.action_press(&"move_right")
	await _ticks(40)
	Input.action_release(&"move_right")
	_check(is_instance_valid(kit), "left on the floor while Kaia is unhurt")
	_kaia.health = 2
	_place(kit.global_position + Vector2(-200.0, -1.0))
	Input.action_press(&"move_right")
	await _ticks(40)
	Input.action_release(&"move_right")
	_check(_kaia.health == 4, "heals 2 (health %d)" % _kaia.health)
	_check(not is_instance_valid(kit), "medkit is gone")
	_check(_sfx_playing("medkit_pickup"), "plays the medkit pickup sound")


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
	_check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == LEVEL2,
		"goes on to level 2")


func _test_level2_start() -> void:
	print("level 2: start")
	Level.clear_progress()
	await _load_level(LEVEL2)
	_check(_kaia.is_on_floor(), "Kaia starts on the ground")
	_check(_level.hud.toast_label.text == tr("ACT1_LEVEL2_TITLE"), "level title shown")
	_check(_level.music != null, "Act I ambient music")
	_check(get_tree().get_nodes_in_group(&"checkpoint").size() == 4, "four checkpoints")
	for node: Node in _level.get_node("Enemies").get_children():
		var soldier: ConcordSoldier = node as ConcordSoldier
		if soldier:
			await _ticks(1)
			_check(soldier.is_on_floor(), "%s stands on a floor" % soldier.name)
	for key: String in ["DLG_ECHO_ROOFTOPS_01", "DLG_KAIA_SCHOOL_BAG_01", "DLG_ECHO_SCHOOL_BAG_02"]:
		_check(tr(key) != key, "%s is translated" % key)


## Every jump the layout relies on, with soldiers frozen: run at the next piece and jump
## off the edge (climbing up if she catches the ledge instead).
func _test_level2_routes() -> void:
	print("level 2: every jump of both routes")
	await _load_level(LEVEL2)
	_freeze_enemies()
	for trigger: Node in get_tree().get_nodes_in_group(&"radio_trigger"):
		(trigger as Area2D).set_deferred(&"monitoring", false)  # no pauses mid-jump
	_kaia.health = 99
	var chains: Array = [
		["", "StreetSlab", "StreetSlabHigh", "StreetGirder", "StreetCatwalk", "Roof1", "RoofHanging", "RoofGirder", "RoofCatwalk", "Roof2", "BuildHatch"],
		["", "YardScaffold", "BusStop", "Bus", "YardGirder"],
	]
	for chain: Array in chains:
		for i: int in range(1, chain.size()):
			await _hop(chain[i - 1], chain[i])
	# The street runs under the rooftops up to the building's collapsed ground floor.
	await _walk_into_plug(Vector2(3300.0, 899.0), "GroundPlug", 700)
	var ladder: Node2D = _level.get_node("Ladder")
	_place(Vector2(ladder.global_position.x, 899.0))
	Input.action_press(&"move_up")
	await _ticks(200)
	Input.action_release(&"move_up")
	await _ticks(20)
	_check(_kaia.is_on_floor() and absf(_kaia.global_position.y - 240.0) < 4.0, "ladder up to the building's upper floor (y %.0f)" % _kaia.global_position.y)


## Level 1's building, floor by floor (docs/vertical_buildings.md): the plug walls off the
## ground and first floors, two ladders lead to the second floor, two holes back down.
func _test_level1_building() -> void:
	print("level 1: building, up two floors and back down")
	await _load_level()
	_freeze_enemies()
	_kaia.health = 99
	await _walk_into_plug(Vector2(5300.0, 899.0), "GroundPlug")
	await _walk_into_plug(Vector2(5600.0, 239.0), "UpperPlug")
	await _climb("LadderTop", -420.0)
	var camera: Camera2D = _kaia.get_node("Camera")
	_check(is_zero_approx(camera.offset.y), "camera framed as usual away from the holes")
	var broken: Node2D = _level.get_node("Geometry/TopBroken")
	_place(Vector2(broken.global_position.x + _half_width(broken) - 60.0, -421.0))
	await _ticks(45)
	_check(camera.offset.y > 250.0 and camera.zoom.x < 0.9,
		"by the hole the camera looks down at the floor below (offset %.0f, zoom %.2f)" % [camera.offset.y, camera.zoom.x])
	_place(Vector2(broken.global_position.x - 300.0, -421.0))
	await _ticks(45)
	_check(camera.offset.y < 5.0 and camera.zoom.x > 0.99, "and back once she walks away (offset %.0f)" % camera.offset.y)
	await _drop_off("TopBroken", "UpperFar")
	await _drop_off("UpperFar", "")
	_check(_kaia.global_position.x > 6400.0, "back on the street past the plug (x %.0f)" % _kaia.global_position.x)


## Level 2's building: ladders up the left side to the roof, holes down the light well.
func _test_level2_building() -> void:
	print("level 2: building, up to the roof and down the light well")
	await _load_level(LEVEL2)
	_freeze_enemies()
	for trigger: Node in get_tree().get_nodes_in_group(&"radio_trigger"):
		(trigger as Area2D).set_deferred(&"monitoring", false)
	_kaia.health = 99
	await _walk_into_plug(Vector2(7400.0, 239.0), "UpperPlug")
	await _climb("LadderSecond", -420.0)
	await _walk_into_plug(Vector2(8200.0, -421.0), "SecondPlug")
	await _climb("LadderRoof", -1080.0)
	var roof_end: Node2D = _level.get_node("Geometry/RoofBroken")
	_place(Vector2(roof_end.global_position.x + _half_width(roof_end) - 60.0, -1081.0))
	await _ticks(45)
	var look: Camera2D = _kaia.get_node("Camera")
	_check(look.offset.y > 250.0, "at the roof's hole the camera looks down (offset %.0f)" % look.offset.y)
	await _drop_off("RoofBroken", "SecondFar")
	await _drop_off("SecondFar", "UpperFar2")
	await _drop_off("UpperFar2", "")
	_check(_kaia.global_position.x > 9900.0, "out of the building's ground floor (x %.0f)" % _kaia.global_position.x)
	var camera: Camera2D = _kaia.get_node("Camera")
	_check(camera.limit_top <= -1780, "camera can rise to the roof (limit %d)" % camera.limit_top)


## Walks right from `start`: the plug must stop her short of it.
func _walk_into_plug(start: Vector2, plug_name: String, ticks: int = 200) -> void:
	var plug: Node2D = _level.get_node("Geometry/" + plug_name)
	_place(start)
	Input.action_press(&"move_right")
	await _ticks(ticks)
	Input.action_release(&"move_right")
	await _ticks(5)
	var x: float = _kaia.global_position.x
	_check(x < plug.global_position.x - 100.0 and absf(_kaia.global_position.y - start.y) < 4.0,
		"%s stops her on her floor (Kaia at %s)" % [plug_name, _kaia.global_position.round()])


## Climbs a ladder from its foot to the floor at `top`.
func _climb(ladder_name: String, top: float) -> void:
	var ladder: Node2D = _level.get_node(ladder_name)
	var shape: CollisionShape2D = ladder.get_node("Shape")
	var bottom: float = ladder.global_position.y + (shape.shape as RectangleShape2D).size.y * 0.5
	_place(Vector2(ladder.global_position.x, bottom - 1.0))
	await _ticks(3)
	Input.action_press(&"move_up")
	await _ticks(200)
	Input.action_release(&"move_up")
	await _ticks(20)
	_check(_kaia.is_on_floor() and absf(_kaia.global_position.y - top) < 4.0,
		"%s up to y %d (Kaia at %s, %s)" % [ladder_name, top, _kaia.global_position.round(), Kaia.State.keys()[_kaia.state]])


## Walks right off a piece's edge and checks she lands on `onto` (or on the street when "").
func _drop_off(from_name: String, onto: String) -> void:
	var from: Node2D = _level.get_node("Geometry/" + from_name)
	_place(Vector2(from.global_position.x + _half_width(from) - 120.0, from.global_position.y - 1.0))
	await _ticks(3)
	Input.action_press(&"move_right")
	for i: int in 30:
		await _ticks(1)
		if not _kaia.is_on_floor():
			break
	Input.action_release(&"move_right")  # off the edge: let her fall straight down
	await _ticks(90)
	var target_y: float = 900.0
	if onto != "":
		target_y = (_level.get_node("Geometry/" + onto) as Node2D).global_position.y
	_check(_kaia.is_on_floor() and absf(_kaia.global_position.y - target_y) < 4.0,
		"%s drops onto %s (Kaia at %s)" % [from_name, onto if onto != "" else "the street", _kaia.global_position.round()])


func _hop(from_name: String, to_name: String) -> void:
	var to: Node2D = _level.get_node("Geometry/" + to_name)
	var to_half: float = _half_width(to)
	var start: Vector2
	var take_off: float
	if from_name == "":
		start = Vector2(to.global_position.x - to_half - 420.0, 899.0)
		take_off = to.global_position.x - to_half - 220.0
	else:
		var from: Node2D = _level.get_node("Geometry/" + from_name)
		var edge: float = from.global_position.x + _half_width(from)
		start = Vector2(edge - 200.0, from.global_position.y - 1.0)
		take_off = edge - 25.0
	_place(start)
	await _ticks(3)
	Input.action_press(&"move_right")
	var since_jump: int = -1
	for i: int in 240:
		await _ticks(1)
		if since_jump < 0 and _kaia.global_position.x >= take_off:
			Input.action_press(&"jump")
			since_jump = 0
		elif since_jump >= 0:
			since_jump += 1
			if _kaia.global_position.x >= to.global_position.x:
				Input.action_release(&"move_right")  # like a player: stop over the target
		var landed: bool = _kaia.is_on_floor() and _kaia.state != Kaia.State.JUMP_TAKEOFF
		if since_jump > 15 and (landed or _kaia.state == Kaia.State.LEDGE_HANG):
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	if _kaia.state == Kaia.State.LEDGE_HANG:
		Input.action_press(&"move_up")
		await _ticks(90)
		Input.action_release(&"move_up")
	await _ticks(10)
	var on_it: bool = _kaia.is_on_floor() and absf(_kaia.global_position.y - to.global_position.y) < 4.0 \
		and absf(_kaia.global_position.x - to.global_position.x) <= to_half + 10.0
	_check(on_it, "%s -> %s (Kaia at %s, %s, paused %s, input %s)" % [from_name if from_name != "" else "street", to_name, _kaia.global_position.round(), Kaia.State.keys()[_kaia.state], get_tree().paused, _kaia.input_enabled])


func _half_width(piece: Node2D) -> float:
	var shape: CollisionShape2D = piece.get_node("Shape") as CollisionShape2D
	return (shape.shape as RectangleShape2D).size.x * 0.5


func _test_level2_exit() -> void:
	print("level 2: exit")
	await _load_level(LEVEL2)
	_freeze_enemies()
	var exit: Node2D = _level.get_node("Flow/Exit")
	_place(exit.global_position + Vector2(-200.0, -1.0))
	Input.action_press(&"move_right")
	await _ticks(40)
	Input.action_release(&"move_right")
	_check(_level.hud.banner.visible, "end banner shown")
	await get_tree().create_timer(Level.EXIT_DELAY + 0.3).timeout
	await _ticks(5)
	_check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == LEVEL3,
		"goes on to level 3")


# --- helpers ------------------------------------------------------------------------

func _load_level(path: String = LEVEL) -> void:
	var tree: SceneTree = get_tree()
	# Free every level left in the tree, not only current_scene: the intro test hands over
	# to a level through change_scene_to_file.
	for node: Node in tree.root.get_children():
		if node is Level or node is IllustrationScene:
			node.queue_free()
	await _ticks(1)
	var level: Node = (load(path) as PackedScene).instantiate()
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


func _sfx_playing(sound: String) -> bool:
	for p: Node in get_tree().root.get_node(^"Sfx").get_children():
		var player: AudioStreamPlayer2D = p as AudioStreamPlayer2D
		if player and player.stream and sound in player.stream.resource_path:
			return true
	return false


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
