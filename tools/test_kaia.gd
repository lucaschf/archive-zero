extends SceneTree
## Headless behaviour test for Kaia's state machine (logic in runners/test_kaia_runner.gd).
## Run: godot --headless --path . --script res://tools/test_kaia.gd   (exit code 1 on failure)
## Bootstrap only: game scripts use autoload names (Alarm, Settings), which are not known
## while the --script main loop compiles, so the runner is loaded once the tree exists.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/test_kaia_runner.gd").new())
