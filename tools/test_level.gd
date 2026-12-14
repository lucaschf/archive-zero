extends SceneTree
## Headless test of Act I level 1 (logic in runners/test_level_runner.gd): the route can be
## climbed, and hints, pickups, checkpoints, respawn and the exit work.
## Run: godot --headless --path . --script res://tools/test_level.gd   (exit code 1 on failure)
## Bootstrap only: see tools/test_kaia.gd for why the runner is loaded at runtime.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/test_level_runner.gd").new())
