extends Node2D
## Grenade blast effect: plays the grenade_explosion strip (assets/vfx, 7 frames in one
## row, each standing on the bottom of its cell) on the blast point, then frees itself.

const SHEET: Texture2D = preload("res://assets/vfx/grenade_explosion.png")
const SHEET_FRAMES: int = 7
const TIME: float = 0.9
## Drawn cell width: the fireball covers about the blast diameter.
const SIZE: float = 2.0 * Grenade.RADIUS
## The grenade rests this far above the floor; the burst stands on the floor.
const FLOOR_OFFSET: float = Grenade.BODY_RADIUS

var _age: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / TIME, 0.0, 1.0)
	var frame: int = mini(int(t * SHEET_FRAMES), SHEET_FRAMES - 1)
	var cell: Vector2 = Vector2(SHEET.get_width() / float(SHEET_FRAMES), SHEET.get_height())
	var size: Vector2 = cell * (SIZE / cell.x)
	draw_texture_rect_region(SHEET, Rect2(-size.x / 2.0, FLOOR_OFFSET - size.y, size.x, size.y),
		Rect2(frame * cell.x, 0.0, cell.x, cell.y))
