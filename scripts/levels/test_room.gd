extends Node2D
## Test room: placeholder geometry to try Kaia's moves and the Concord soldier AI.
## Ladder and ledge are markers only.

const BULLET_SCRIPT: Script = preload("res://scripts/player/bullet.gd")
const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"
const RESTART_DELAY: float = 2.5

@onready var kaia: Kaia = $Kaia
@onready var ammo_label: Label = $Hud/AmmoLabel
@onready var health_label: Label = $Hud/HealthLabel
@onready var alert_label: Label = $Hud/AlertLabel
@onready var takedown_prompt: Label = $Hud/TakedownPrompt


func _ready() -> void:
	Alarm.reset()
	kaia.shot_fired.connect(_on_shot_fired)
	kaia.ammo_changed.connect(func(_a: int) -> void: _refresh_hud())
	kaia.health_changed.connect(func(_h: int) -> void: _refresh_hud())
	kaia.died.connect(_on_kaia_died)
	Settings.locale_changed.connect(func(_l: String) -> void: _refresh_hud())
	_refresh_hud()


func _process(_delta: float) -> void:
	alert_label.visible = Alarm.active
	takedown_prompt.visible = kaia.takedown_target() != null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_tree().change_scene_to_file(MAIN_MENU)


func _on_shot_fired(origin: Vector2, direction: float) -> void:
	var bullet: Node2D = BULLET_SCRIPT.new()
	bullet.direction = direction
	bullet.global_position = origin
	bullet.fired_from = Vector2(kaia.global_position.x, origin.y)
	add_child(bullet)


func _on_kaia_died() -> void:
	await get_tree().create_timer(RESTART_DELAY).timeout
	get_tree().reload_current_scene()


func _refresh_hud() -> void:
	ammo_label.text = "%s: %d" % [tr("HUD_AMMO"), kaia.ammo]
	health_label.text = "%s: %d" % [tr("HUD_HEALTH"), kaia.health]
	takedown_prompt.text = tr("PROMPT_TAKEDOWN").format({"key": _key_name(&"interact")})


## Name of the first keyboard key bound to an action, in the player's layout.
static func _key_name(action: StringName) -> String:
	for ev: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = ev as InputEventKey
		if key:
			var code: Key = KEY_NONE
			if DisplayServer.get_name() != "headless":
				code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			return OS.get_keycode_string(code if code != KEY_NONE else key.physical_keycode)
	return "?"
