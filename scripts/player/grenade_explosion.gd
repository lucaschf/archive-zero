extends Node2D
## Grenade blast effect. Plays the grenade_explosion sheet when it exists
## (assets/vfx/grenade_explosion.png, frames in one row), otherwise a code-drawn
## flash, fireball and smoke ring as a placeholder. Frees itself when done.

const SHEET_PATH: String = "res://assets/vfx/grenade_explosion.png"
const SHEET_FRAMES: int = 7
const TIME: float = 0.7
const SIZE: float = 2.0 * Grenade.RADIUS

var _age: float = 0.0
var _sheet: Texture2D = null


func _ready() -> void:
	z_index = 5
	if ResourceLoader.exists(SHEET_PATH):
		_sheet = load(SHEET_PATH)


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / TIME, 0.0, 1.0)
	if _sheet:
		var frame: int = mini(int(t * SHEET_FRAMES), SHEET_FRAMES - 1)
		var cell: Vector2 = Vector2(_sheet.get_width() / float(SHEET_FRAMES), _sheet.get_height())
		var k: float = SIZE / cell.x
		var size: Vector2 = cell * k
		# The sheet's burst sits on the bottom of each cell: put that on the blast point.
		draw_texture_rect_region(_sheet, Rect2(-size.x / 2.0, -size.y * 0.8, size.x, size.y),
			Rect2(frame * cell.x, 0.0, cell.x, cell.y))
		return
	var r: float = Grenade.RADIUS
	var fade: float = 1.0 - t
	# Smoke ring growing past the blast radius.
	draw_circle(Vector2(0.0, -r * 0.3 * t), r * lerpf(0.5, 1.1, t), Color(0.25, 0.22, 0.2, 0.55 * fade))
	# Fireball: shrinks and darkens.
	var fire: float = r * lerpf(0.9, 0.3, t) * minf(t * 8.0, 1.0)
	draw_circle(Vector2.ZERO, fire, Color(1.0, lerpf(0.6, 0.25, t), 0.1, fade))
	# First flash.
	if t < 0.2:
		draw_circle(Vector2.ZERO, r * 0.5, Color(1.0, 0.95, 0.8, 1.0 - t * 5.0))
