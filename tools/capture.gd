extends SceneTree
## Visual check: writes PNGs into captures/ and prints metrics (logic in runners/capture_runner.gd).
## Run (needs a renderer, so not --headless; the window opens off-screen):
##   godot --path . --script res://tools/capture.gd --position -4000,0 --resolution 1920x1080
## Bootstrap only: see tools/test_kaia.gd for why the runner is loaded at runtime.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/capture_runner.gd").new())
