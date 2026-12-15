extends Node
## Started by tools/capture_overview.gd. Shows each Act I level without HUD at half zoom and
## writes captures/overview_level<N>_NN.png every 3000 px, so a 3840 x 2160 world window per
## shot (vertically centered on the level's camera limits). Enemies are frozen; Kaia is
## parked at the start.

const LEVELS: Array[String] = [
	"res://scenes/levels/act1/act1_level1.tscn",
	"res://scenes/levels/act1/act1_level2.tscn",
	"res://scenes/levels/act1/act1_level3.tscn",
]
const OUT_DIR: String = "res://captures"
const STEP: float = 3000.0
const ZOOM: float = 0.5


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture needs a renderer: run without --headless")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for n: int in LEVELS.size():
		if not only.is_empty() and not str(n + 1) in only:
			continue
		Level.clear_progress()
		var level: Level = (load(LEVELS[n]) as PackedScene).instantiate()
		get_tree().root.add_child(level)
		get_tree().current_scene = level
		await _frames(5)
		level.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
		for path: String in ["Hud", "TouchControls"]:
			var ui: Node = level.get_node_or_null(path)
			if ui:
				ui.set(&"visible", false)
		var kaia: Kaia = level.get_node("Kaia")
		kaia.process_mode = Node.PROCESS_MODE_DISABLED
		var camera: Camera2D = Camera2D.new()
		camera.zoom = Vector2(ZOOM, ZOOM)
		level.add_child(camera)
		camera.make_current()
		var end: float = level.get_node("WallRight").position.x
		# Centered between the player camera's limits, so tall buildings fit in the shot.
		var player_camera: Camera2D = kaia.get_node("Camera")
		var center_y: float = (maxf(player_camera.limit_top, -1200.0) + player_camera.limit_bottom) / 2.0
		var i: int = 0
		var x: float = 1920.0
		while true:
			camera.position = Vector2(minf(x, end - 1920.0), center_y)
			camera.reset_smoothing()
			await _frames(10)
			var path: String = "%s/overview_level%d_%02d.png" % [OUT_DIR, n + 1, i + 1]
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
			print("saved ", path)
			i += 1
			if x >= end - 1920.0:
				break
			x += STEP
		level.free()
		await _frames(2)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for _i: int in n:
		await get_tree().process_frame
