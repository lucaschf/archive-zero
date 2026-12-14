extends SceneTree
## Headless test of Act I level 3 and the Hauler fight (logic in runners/test_boss_runner.gd):
## arena gate and camera, armour, winch -> container -> stun -> core, crane reload, respawning
## ammo, slam, phases, reinforcements, win and exit.
## Run: godot --headless --path . --script res://tools/test_boss.gd   (exit code 1 on failure)
## Bootstrap only: see tools/test_kaia.gd for why the runner is loaded at runtime.


func _initialize() -> void:
	root.add_child.call_deferred(load("res://tools/runners/test_boss_runner.gd").new())
