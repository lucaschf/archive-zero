extends Node
## Started by tools/capture_level.gd. Walks the camera along Act I level 1 and writes
## captures/act1_level1_NN_<spot>.png, with the HUD and hints as the player sees them,
## then captures/act1_level1_radio_<speaker>.png with Echo's first contact on the radio.
## Soldiers are frozen where they stand so every shot is reproducible.

const LEVEL: String = "res://scenes/levels/act1/act1_level1.tscn"
const OUT_DIR: String = "res://captures"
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
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
