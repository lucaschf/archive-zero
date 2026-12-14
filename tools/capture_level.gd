extends SceneTree
## Screenshots along Act I level 1 (logic in runners/capture_level_runner.gd).
## Needs a renderer, so no --headless:
##   godot --path . --script res://tools/capture_level.gd --position -4000,0 --resolution 1920x1080
## Bootstrap only: see tools/test_kaia.gd for why the runner is loaded at runtime.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/capture_level_runner.gd").new())
