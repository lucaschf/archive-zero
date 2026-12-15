extends Node
## Started by tools/capture_level.gd. Walks the camera along Act I levels 1, 2 and 3 and writes
## captures/act1_level<N>_NN_<spot>.png, with the HUD and hints as the player sees them,
## then captures/act1_level1_radio_<speaker>.png with Echo's first contact on the radio and
## captures/act1_level3_boss_<moment>.png along the Hauler fight.
## Soldiers are frozen where they stand so every shot is reproducible.
## `-- 3` (after the script arguments) captures level 3 only; `-- grenade` captures
## captures/act1_level1_grenade_<moment>.png: the pickup and hint, aiming, flight and blast.

const LEVEL: String = "res://scenes/levels/act1/act1_level1.tscn"
const LEVEL2: String = "res://scenes/levels/act1/act1_level2.tscn"
const LEVEL3: String = "res://scenes/levels/act1/act1_level3.tscn"
const SPOTS3: Array = [
	["start", Vector2(300, 899)],
	["street_scaffold", Vector2(1500, 899)],
	["street_girder", Vector2(2050, 509)],
	["yard_stacks", Vector2(3900, 549)],
	["yard_catwalk", Vector2(4550, 459)],
	["yard_end", Vector2(5900, 899)],
	["arena_gate", Vector2(6400, 899)],
]
const OUT_DIR: String = "res://captures"
## Name, Kaia's feet position, and "climb" to show her on the ladder there or "hide" to
## show her hidden in a niche.
const SPOTS2: Array = [
	["start", Vector2(300, 899)],
	["school", Vector2(1300, 899)],
	["pair_guards", Vector2(2000, 899)],
	["street_girder", Vector2(2900, 509)],
	["roof1", Vector2(3950, 469)],
	["roof_girder", Vector2(4800, 399)],
	["roof_catwalk", Vector2(5450, 429)],
	["street_under_roofs", Vector2(5300, 899)],
	["building_entry", Vector2(6600, 899)],
	["niche_kids_room", Vector2(7152, 239), "hide"],
	["teddy_bear", Vector2(7300, 239)],
	["niche_flat", Vector2(7584, 239), "hide"],
	["building_upper", Vector2(7600, 239)],
	["building_ground_plug", Vector2(7800, 899)],
	["niche_ground", Vector2(7864, 899), "hide"],
	["building_ladder_second", Vector2(7720, -100), "climb"],
	["building_second", Vector2(8300, -421)],
	["niche_second", Vector2(8522, -421), "hide"],
	["building_ladder_roof", Vector2(7230, -760), "climb"],
	["building_roof", Vector2(8300, -1081)],
	["building_roof_end", Vector2(9350, -1081)],
	["building_well_second", Vector2(9650, -421)],
	["building_well_upper", Vector2(9700, 239)],
	["building_exit", Vector2(9800, 899)],
	["bus", Vector2(10800, 899)],
	["yard", Vector2(11300, 899)],
	["yard_girder", Vector2(11900, 519)],
	["gate", Vector2(13100, 899)],
]
## Name, Kaia's feet position, and "climb" to show her on the ladder there.
const SPOTS: Array = [
	["start", Vector2(300, 899)],
	["column", Vector2(2350, 899)],
	["column_top", Vector2(2620, 474)],
	["first_soldier", Vector2(2900, 899)],
	["checkpoint1", Vector2(4700, 899)],
	["building_ladder", Vector2(5050, 899)],
	["building_ladder_climb", Vector2(5106, 520), "climb"],
	["building_upper", Vector2(5700, 239)],
	["building_plug", Vector2(6000, 899)],
	["building_ladder_top", Vector2(5639, -100), "climb"],
	["building_top", Vector2(6400, -421)],
	["building_top_end", Vector2(7000, -421)],
	["building_upper_far", Vector2(7100, 239)],
	["building_ground", Vector2(6700, 899)],
	["yard", Vector2(7700, 899)],
	["yard_girder", Vector2(8300, 519)],
	["exit", Vector2(9450, 899)],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture needs a renderer: run without --headless")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	if "3" in OS.get_cmdline_user_args():
		await _capture_level3()
		get_tree().quit(0)
		return
	if "grenade" in OS.get_cmdline_user_args():
		await _capture_grenade()
		get_tree().quit(0)
		return
	# Opening illustration with its first caption fully typed.
	var intro: IllustrationScene = (load("res://scenes/ui/intro.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(intro)
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT_DIR + "/intro_01.png"))
	print("saved intro_01.png")
	intro.free()
	Level.clear_progress()
	var level: Level = (load(LEVEL) as PackedScene).instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	await _frames(5)
	level.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var kaia: Kaia = level.get_node("Kaia")
	var camera: Camera2D = kaia.get_node("Camera")
	for i: int in SPOTS.size():
		kaia.global_position = SPOTS[i][1]
		kaia.velocity = Vector2.ZERO
		kaia.call(&"_set_world_collision", SPOTS[i].size() < 3)
		kaia.call(&"_enter", Kaia.State.CLIMB if SPOTS[i].size() > 2 else Kaia.State.IDLE)
		kaia.reset_physics_interpolation()
		camera.reset_smoothing()
		await _frames(25)
		var img: Image = get_viewport().get_texture().get_image()
		var path: String = "%s/act1_level1_%02d_%s.png" % [OUT_DIR, i + 1, SPOTS[i][0]]
		img.save_png(ProjectSettings.globalize_path(path))
		print("saved ", path)
	# Radio: walk into the first-contact trigger, shoot an Echo line and a Kaia line.
	kaia.call(&"_set_world_collision", true)
	kaia.call(&"_enter", Kaia.State.IDLE)
	kaia.global_position = Vector2(level.get_node("Flow/RadioFirstContact").global_position.x, 899.0)
	kaia.reset_physics_interpolation()
	camera.reset_smoothing()
	for speaker: String in ["echo", "kaia"]:
		await get_tree().create_timer(2.5).timeout
		var shot: Image = get_viewport().get_texture().get_image()
		var radio_path: String = "%s/act1_level1_radio_%s.png" % [OUT_DIR, speaker]
		shot.save_png(ProjectSettings.globalize_path(radio_path))
		print("saved ", radio_path)
		level.hud.radio.advance()  # the line is fully typed: go to the next one
	while level.hud.radio.is_playing():
		level.hud.radio.advance()
		await _frames(2)
	level.free()
	# The radio pauses the tree while it plays: freeing the level mid-conversation left it
	# paused, so level 2 ran without physics (no look-down areas, the camera trailing).
	get_tree().paused = false
	# Level 2: radio triggers off so no line pauses the walk.
	var level2: Level = (load(LEVEL2) as PackedScene).instantiate()
	get_tree().root.add_child(level2)
	get_tree().current_scene = level2
	for trigger: Node in get_tree().get_nodes_in_group(&"radio_trigger"):
		(trigger as Area2D).monitoring = false
	await _frames(5)
	level2.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var kaia2: Kaia = level2.get_node("Kaia")
	var camera2: Camera2D = kaia2.get_node("Camera")
	for i: int in SPOTS2.size():
		kaia2.global_position = SPOTS2[i][1]
		kaia2.velocity = Vector2.ZERO
		var pose: String = SPOTS2[i][2] if SPOTS2[i].size() > 2 else ""
		kaia2.call(&"_set_world_collision", pose != "climb")
		kaia2.call(&"_enter", Kaia.State.CLIMB if pose == "climb" else Kaia.State.HIDE if pose == "hide" else Kaia.State.IDLE)
		kaia2.reset_physics_interpolation()
		for f: int in 3:  # let the camera pick up the new position first
			await get_tree().physics_frame
		camera2.reset_smoothing()
		await _frames(45)  # long enough for a look-down area to finish easing the camera
		var path2: String = "%s/act1_level2_%02d_%s.png" % [OUT_DIR, i + 1, SPOTS2[i][0]]
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path2))
		print("saved ", path2)
	level2.free()
	await _capture_level3()
	get_tree().quit(0)


## Level 1 yard: the pouch and its hint, then a throw at the soldier on the girder.
func _capture_grenade() -> void:
	Level.new_game()
	var level: Level = (load(LEVEL) as PackedScene).instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	for trigger: Node in get_tree().get_nodes_in_group(&"radio_trigger"):
		(trigger as Area2D).monitoring = false
	await _frames(5)
	level.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var kaia: Kaia = level.kaia
	var camera: Camera2D = kaia.get_node("Camera")
	await _place(kaia, camera, Vector2(7110.0, 899.0))
	_save("act1_level1_grenade_01_pickup_hint")
	kaia.add_grenades(2)
	await _place(kaia, camera, Vector2(7800.0, 899.0))
	kaia.call(&"_set_facing", 1)
	Input.action_press(&"grenade")
	await get_tree().create_timer(0.45).timeout
	_save("act1_level1_grenade_02_aim_half")
	await get_tree().create_timer(0.3).timeout
	_save("act1_level1_grenade_03_aim_girder")
	Input.action_release(&"grenade")
	await get_tree().create_timer(0.45).timeout
	_save("act1_level1_grenade_04_flight")
	await get_tree().create_timer(1.13).timeout
	_save("act1_level1_grenade_05_blast")
	await get_tree().create_timer(0.25).timeout
	_save("act1_level1_grenade_06_blast_smoke")
	# Crouched throw: hold down, then aim and release.
	await get_tree().create_timer(1.0).timeout
	Input.action_press(&"crouch")
	await get_tree().create_timer(0.3).timeout
	Input.action_press(&"grenade")
	await get_tree().create_timer(0.5).timeout
	_save("act1_level1_grenade_07_crouch_aim")
	Input.action_release(&"grenade")
	await get_tree().create_timer(0.15).timeout
	_save("act1_level1_grenade_08_crouch_throw")
	Input.action_release(&"crouch")
	level.free()


func _capture_level3() -> void:
	Level.clear_progress()
	var level: Level = (load(LEVEL3) as PackedScene).instantiate()
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	for trigger: Node in get_tree().get_nodes_in_group(&"radio_trigger"):
		(trigger as Area2D).monitoring = false
	await _frames(5)
	level.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var kaia: Kaia = level.kaia
	kaia.max_health = 99
	kaia.health = 99
	var camera: Camera2D = kaia.get_node("Camera")
	for i: int in SPOTS3.size():
		await _place(kaia, camera, SPOTS3[i][1])
		_save("act1_level3_%02d_%s" % [i + 1, SPOTS3[i][0]])
	# The fight: walk in, skip the radio, then stage each moment with the Hauler held still.
	var hauler: Hauler = get_tree().get_first_node_in_group(&"boss") as Hauler
	var arena: BossArena = level.get_node("Flow/Arena") as BossArena
	await _place(kaia, camera, Vector2(arena.global_position.x + 30.0, 899.0))
	await _frames(10)
	while level.hud.radio.is_playing():
		level.hud.radio.advance()
		await _frames(2)
	await get_tree().create_timer(1.6).timeout
	_save("act1_level3_boss_01_start")
	# Wind-up warning (red), then Kaia up on the right catwalk with the Hauler under her.
	hauler.global_position = Vector2(8300.0, 900.0)
	hauler.phase = 1
	kaia.global_position = Vector2(7700.0, 899.0)
	hauler._choose_attack()
	await get_tree().create_timer(0.7).timeout
	_save("act1_level3_boss_02a_windup")
	hauler._enter(Hauler.State.IDLE, 999.0)
	var catwalk: Node2D = level.get_node("Geometry/ArenaCatwalkR")
	await _place(kaia, camera, catwalk.global_position + Vector2(0.0, -1.0))
	hauler.global_position = Vector2(8900.0, 900.0)
	hauler._enter(Hauler.State.THROW, 9.0)
	await get_tree().create_timer(0.6).timeout
	_save("act1_level3_boss_02b_catwalk")
	hauler.set_physics_process(false)
	hauler.global_position = Vector2(8125.0, 900.0)
	hauler.facing = -1
	hauler._enter(Hauler.State.CHARGE)
	hauler._apply_offset()
	kaia.global_position = Vector2(7215.0, 899.0)
	kaia.call(&"_set_facing", 1)
	await _frames(20)
	_save("act1_level3_boss_02_charge")
	var crane: Crane = null
	for node: Node in get_tree().get_nodes_in_group(&"crane"):
		if crane == null or absf((node as Crane).drop_x() - 8125.0) < absf(crane.drop_x() - 8125.0):
			crane = node as Crane
	hauler._enter(Hauler.State.IDLE, 999.0)
	hauler.set_physics_process(true)
	crane.release()
	await _frames(9)
	_save("act1_level3_boss_03_container_falling")
	await get_tree().create_timer(0.5).timeout
	hauler.set_physics_process(false)
	kaia.global_position = Vector2(hauler.global_position.x - 260.0, 899.0)
	await _frames(15)
	_save("act1_level3_boss_04_core_exposed")
	hauler._enter(Hauler.State.SLAM, 9.0)
	await get_tree().create_timer(0.45).timeout
	_save("act1_level3_boss_05_slam")
	hauler._enter(Hauler.State.DEAD)
	await get_tree().create_timer(1.5).timeout
	_save("act1_level3_boss_06_destroyed")
	level.free()


func _place(kaia: Kaia, camera: Camera2D, at: Vector2) -> void:
	kaia.global_position = at
	kaia.velocity = Vector2.ZERO
	kaia.call(&"_enter", Kaia.State.IDLE)
	kaia.reset_physics_interpolation()
	for f: int in 3:
		await get_tree().physics_frame
	camera.reset_smoothing()
	await _frames(25)


func _save(name: String) -> void:
	var path: String = "%s/%s.png" % [OUT_DIR, name]
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	print("saved ", path)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
