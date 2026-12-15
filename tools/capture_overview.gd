extends SceneTree
## Zoomed-out shots of every Act I level, to check how the pieces line up
## (logic in runners/capture_overview_runner.gd). Needs a renderer, so no --headless:
##   godot --path . --script res://tools/capture_overview.gd --position -4000,0 --resolution 1920x1080
## `-- 2` (after the script arguments) captures level 2 only.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/capture_overview_runner.gd").new())
