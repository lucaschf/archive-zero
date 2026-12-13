extends Node
## Autoload "Settings": persistent player settings stored in user://settings.cfg.

signal locale_changed(locale: String)

const PATH: String = "user://settings.cfg"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "pt_BR"]

var locale: String = "en"


func _ready() -> void:
	var cfg := ConfigFile.new()
	var saved: String = ""
	if cfg.load(PATH) == OK:
		saved = str(cfg.get_value("general", "locale", ""))
	set_locale(saved if saved in SUPPORTED_LOCALES else default_locale(), false)


## OS locale if Portuguese, otherwise English.
static func default_locale() -> String:
	return "pt_BR" if OS.get_locale_language() == "pt" else "en"


func set_locale(value: String, persist: bool = true) -> void:
	locale = value if value in SUPPORTED_LOCALES else "en"
	TranslationServer.set_locale(locale)
	if DisplayServer.get_name() != "headless":
		get_window().title = tr("GAME_TITLE")
	if persist:
		save()
	locale_changed.emit(locale)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)  # keep unrelated keys
	cfg.set_value("general", "locale", locale)
	cfg.save(PATH)
