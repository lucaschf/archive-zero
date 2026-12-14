extends Control
## Main menu. Button texts are translation keys (auto-translated by the Control).

const NEW_GAME_SCENE: String = "res://scenes/levels/act1/act1_level1.tscn"
const SETTINGS_SCENE: String = "res://scenes/ui/settings_menu.tscn"


func _ready() -> void:
	%NewGame.pressed.connect(_on_new_game)
	%Settings.pressed.connect(func() -> void: get_tree().change_scene_to_file(SETTINGS_SCENE))
	%Quit.pressed.connect(func() -> void: get_tree().quit())
	%Quit.visible = not OS.has_feature("web")  # a browser tab cannot close itself
	%NewGame.grab_focus()


func _on_new_game() -> void:
	Level.clear_progress()
	get_tree().change_scene_to_file(NEW_GAME_SCENE)
