extends SceneTree
## Headless behaviour test for the Concord soldier (logic in runners/test_soldier_runner.gd).
## Run: godot --headless --path . --script res://tools/test_soldier.gd   (exit code 1 on failure)
## Bootstrap only: see tools/test_kaia.gd for why the runner is loaded at runtime.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/test_soldier_runner.gd").new())
