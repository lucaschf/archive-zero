extends Node2D
## Test room: placeholder geometry to try Kaia's moves. Ladder and ledge are markers only.

const BULLET_SCRIPT: Script = preload("res://scripts/player/bullet.gd")
const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"

@onready var kaia: Kaia = $Kaia
@onready var ammo_label: Label = $Hud/AmmoLabel


func _ready() -> void:
	kaia.shot_fired.connect(_on_shot_fired)
	kaia.ammo_changed.connect(_on_ammo_changed)
	Settings.locale_changed.connect(func(_l: String) -> void: _on_ammo_changed(kaia.ammo))
	_on_ammo_changed(kaia.ammo)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_tree().change_scene_to_file(MAIN_MENU)


func _on_shot_fired(origin: Vector2, direction: float) -> void:
	var bullet: Node2D = BULLET_SCRIPT.new()
	bullet.direction = direction
	bullet.global_position = origin
	add_child(bullet)


func _on_ammo_changed(ammo: int) -> void:
	ammo_label.text = "%s: %d" % [tr("HUD_AMMO"), ammo]
