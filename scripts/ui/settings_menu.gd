extends Control
## Settings screen: language switch (en / pt_BR), saved by the Settings autoload.

const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"
## Item order in the OptionButton, with the translation key shown for each locale.
const LANGUAGES: Array[Dictionary] = [
	{"locale": "en", "key": "LANG_EN"},
	{"locale": "pt_BR", "key": "LANG_PT_BR"},
]

@onready var language: OptionButton = %Language


func _ready() -> void:
	for i: int in LANGUAGES.size():
		language.add_item(LANGUAGES[i]["key"], i)
		if LANGUAGES[i]["locale"] == Settings.locale:
			language.select(i)
	language.item_selected.connect(_on_language_selected)
	%Back.pressed.connect(_back)
	language.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_back()


func _on_language_selected(index: int) -> void:
	Settings.set_locale(LANGUAGES[index]["locale"])


func _back() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
