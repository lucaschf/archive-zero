class_name LevelHud
extends CanvasLayer
## In-level HUD: status block, alarm warning, takedown prompt, tutorial hint, short
## toasts (level title, checkpoint), radio dialogue and the end-of-level banner.
## Texts arrive translated.

@onready var status: HudStatus = $Status
@onready var alert_label: Label = $AlertLabel
@onready var takedown_prompt: Label = $TakedownPrompt
@onready var hint_label: Label = $HintLabel
@onready var toast_label: Label = $ToastLabel
@onready var banner: Label = $Banner
@onready var radio: RadioBox = $RadioBox

var _toast_tween: Tween = null


func _ready() -> void:
	radio.started.connect(_set_cutscene.bind(true))
	radio.finished.connect(_set_cutscene.bind(false))


## While the radio plays, the rest of the HUD steps aside for the letterbox bars.
func _set_cutscene(on: bool) -> void:
	for node: CanvasItem in [status, alert_label, takedown_prompt, hint_label, toast_label]:
		node.self_modulate.a = 0.0 if on else 1.0


func set_hint(text: String) -> void:
	hint_label.text = text
	hint_label.visible = text != ""


## Shows a line under the alarm warning for a few seconds, then fades it out.
func toast(text: String, seconds: float) -> void:
	if _toast_tween:
		_toast_tween.kill()
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_label.visible = true
	_toast_tween = create_tween()
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)
	_toast_tween.tween_callback(toast_label.hide)


func show_banner(text: String) -> void:
	banner.text = text
	banner.modulate.a = 0.0
	banner.visible = true
	create_tween().tween_property(banner, "modulate:a", 1.0, 0.5)


# --- boss bar --------------------------------------------------------------------------

const BOSS_CELL_FULL: Texture2D = preload("res://assets/ui/health_cell_full.png")
const BOSS_CELL_EMPTY: Texture2D = preload("res://assets/ui/health_cell_empty.png")
const BOSS_CELL_SIZE: Vector2 = Vector2(120.0, 44.0)

var _boss_bar: VBoxContainer = null
var _boss_cells: Array[TextureRect] = []


## Boss name and one cell per core, at the bottom centre of the screen.
func show_boss(boss_name: String, cores: int) -> void:
	hide_boss()
	_boss_bar = VBoxContainer.new()
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.offset_top = 36.0
	_boss_bar.offset_bottom = 166.0
	_boss_bar.offset_left = -400.0
	_boss_bar.offset_right = 400.0
	_boss_bar.alignment = BoxContainer.ALIGNMENT_END
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = boss_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 44)
	label.add_theme_color_override(&"font_color", Color(1.0, 0.78, 0.35))
	label.add_theme_color_override(&"font_outline_color", Color(0.12, 0.06, 0.03))
	label.add_theme_constant_override(&"outline_size", 10)
	_boss_bar.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 14)
	_boss_bar.add_child(row)
	_boss_cells.clear()
	for i: int in cores:
		var cell := TextureRect.new()
		cell.texture = BOSS_CELL_FULL
		cell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.stretch_mode = TextureRect.STRETCH_SCALE
		cell.custom_minimum_size = BOSS_CELL_SIZE
		row.add_child(cell)
		_boss_cells.append(cell)
	add_child(_boss_bar)
	move_child(_boss_bar, radio.get_index())  # stays under the radio box


func set_boss_cores(cores_left: int) -> void:
	for i: int in _boss_cells.size():
		_boss_cells[i].texture = BOSS_CELL_FULL if i < cores_left else BOSS_CELL_EMPTY


func hide_boss() -> void:
	if _boss_bar:
		_boss_bar.queue_free()
		_boss_bar = null
	_boss_cells.clear()


func is_boss_shown() -> bool:
	return _boss_bar != null
