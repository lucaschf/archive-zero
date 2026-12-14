extends SceneTree
## Headless test for Kaia's grenades (logic in runners/test_grenade_runner.gd).
## Run: godot --headless --path . --script res://tools/test_grenade.gd   (exit code 1 on failure)
## Bootstrap only: see tools/test_kaia.gd for why the runner is loaded at runtime.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/test_grenade_runner.gd").new())
