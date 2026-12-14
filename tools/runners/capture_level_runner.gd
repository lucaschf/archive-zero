extends Node
## Started by tools/capture_level.gd. Walks the camera along Act I levels 1 and 2 and writes
## captures/act1_level<N>_NN_<spot>.png, with the HUD and hints as the player sees them,
## then captures/act1_level1_radio_<speaker>.png with Echo's first contact on the radio.
## Soldiers are frozen where they stand so every shot is reproducible.

const LEVEL: String = "res://scenes/levels/act1/act1_level1.tscn"
const LEVEL2: String = "res://scenes/levels/act1/act1_level2.tscn"
const OUT_DIR: String = "res://captures"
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
	["teddy_bear", Vector2(7300, 239)],
	["building_upper", Vector2(7600, 239)],
	["building_ground", Vector2(8000, 899)],
	["pillar", Vector2(8950, 474)],
	["bus", Vector2(9600, 899)],
	["yard", Vector2(10100, 899)],
	["yard_girder", Vector2(10700, 519)],
	["gate", Vector2(11900, 899)],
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
	["building_ground", Vector2(6500, 899)],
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
		kaia2.call(&"_enter", Kaia.State.IDLE)
		kaia2.reset_physics_interpolation()
		for f: int in 3:  # let the camera pick up the new position first
			await get_tree().physics_frame
		camera2.reset_smoothing()
		await _frames(25)
		var path2: String = "%s/act1_level2_%02d_%s.png" % [OUT_DIR, i + 1, SPOTS2[i][0]]
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path2))
		print("saved ", path2)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
