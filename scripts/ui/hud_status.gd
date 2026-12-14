class_name HudStatus
extends Control
## Top-left status block: Kaia's portrait in a riveted frame, the health bar
## (one cell per hit point) and the ammo bar (one round per bullet in the
## magazine, plus the count) and the grenade bar (one slot per grenade she can carry).
## All art comes from assets/ui; the only text is the translated captions and the number.

## Portrait sheet: one 243x272 cell per expression (0 neutral, 1 tense). The single
## frames/ PNGs are left out of exported builds, so read the sheet instead.
const PORTRAITS: Texture2D = preload("res://assets/sprites/characters/kaia/kaia_portraits/kaia_portraits_sheet.png")
const PORTRAIT_CELL: Vector2 = Vector2(243, 272)
const PORTRAIT_NEUTRAL: int = 0
const PORTRAIT_TENSE: int = 1
const PORTRAIT_FRAME: Texture2D = preload("res://assets/ui/portrait_frame.png")
const HEALTH_FRAME: Texture2D = preload("res://assets/ui/health_frame.png")
const HEALTH_FULL: Texture2D = preload("res://assets/ui/health_cell_full.png")
const HEALTH_EMPTY: Texture2D = preload("res://assets/ui/health_cell_empty.png")
const AMMO_FRAME: Texture2D = preload("res://assets/ui/ammo_frame.png")
const ROUND_FULL: Texture2D = preload("res://assets/ui/round_full.png")
const ROUND_EMPTY: Texture2D = preload("res://assets/ui/round_empty.png")

## Hollow window inside each frame, in the frame texture's own pixels
## (measured from the cut art: the transparent area the cells sit in).
const PORTRAIT_WINDOW: Rect2 = Rect2(24, 24, 156, 157)
const HEALTH_WINDOW: Rect2 = Rect2(109, 47, 300, 28)
const AMMO_WINDOW: Rect2 = Rect2(140, 56, 250, 48)
const GRENADE_FRAME: Texture2D = preload("res://assets/ui/grenade_frame.png")
const GRENADE_FULL: Texture2D = preload("res://assets/ui/grenade_full.png")
const GRENADE_EMPTY: Texture2D = preload("res://assets/ui/grenade_empty.png")
const GRENADE_WINDOW: Rect2 = Rect2(109, 22, 193, 59)

const PORTRAIT_SIZE: float = 170.0
## The three bars are stacked beside the portrait, each one tucked this many texture
## px under the one above, and scaled together so the stack is as tall as the portrait.
const BAR_OVERLAP: float = 7.0
## Frame heights in texture px (health, ammo, grenade art).
const BARS_HEIGHT: float = 102.0 + 131.0 + 103.0
const BAR_SCALE: float = PORTRAIT_SIZE / (BARS_HEIGHT - 2.0 * BAR_OVERLAP)
## Offsets and text sizes below were tuned at scale 0.85; this keeps them in proportion.
const UNIT: float = BAR_SCALE / 0.85
const GAP: float = 14.0
const TEXT: Color = Color(0.93, 0.86, 0.72)
const OUTLINE: Color = Color(0.1, 0.06, 0.04)
const LOW_HEALTH: int = 2

var health: int = 5
var max_health: int = 5
var ammo: int = 12
var max_ammo: int = 12
var grenades: int = 0
var max_grenades: int = 3


func set_health(value: int, maximum: int) -> void:
	health = value
	max_health = maximum
	queue_redraw()


func set_ammo(value: int, maximum: int) -> void:
	ammo = value
	max_ammo = maximum
	queue_redraw()


func set_grenades(value: int, maximum: int) -> void:
	grenades = value
	max_grenades = maximum
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	_draw_portrait(Vector2.ZERO)
	var bars_x: float = PORTRAIT_SIZE + GAP
	var health_origin: Vector2 = Vector2(bars_x, 0.0)
	var ammo_origin: Vector2 = Vector2(bars_x, (HEALTH_FRAME.get_height() - BAR_OVERLAP) * BAR_SCALE)
	_draw_health(health_origin)
	_draw_ammo(ammo_origin)
	_draw_grenades(ammo_origin + Vector2(0.0, (AMMO_FRAME.get_height() - BAR_OVERLAP) * BAR_SCALE))


func _draw_portrait(at: Vector2) -> void:
	var k: float = PORTRAIT_SIZE / PORTRAIT_FRAME.get_width()
	var window: Rect2 = Rect2(at + PORTRAIT_WINDOW.position * k, PORTRAIT_WINDOW.size * k)
	draw_rect(window.grow(4.0), Color(0.07, 0.06, 0.06, 0.9))
	var cell: int = PORTRAIT_TENSE if health <= LOW_HEALTH else PORTRAIT_NEUTRAL
	# Square crop of the head and scarf from the top of the bust portrait.
	var side: float = PORTRAIT_CELL.x
	draw_texture_rect_region(PORTRAITS, window, Rect2(cell * PORTRAIT_CELL.x, 0.0, side, side))
	draw_texture_rect(PORTRAIT_FRAME, Rect2(at, PORTRAIT_FRAME.get_size() * k), false)


func _draw_health(at: Vector2) -> void:
	draw_texture_rect(HEALTH_FRAME, Rect2(at, HEALTH_FRAME.get_size() * BAR_SCALE), false)
	var window: Rect2 = _window(at, HEALTH_WINDOW)
	var cells: int = maxi(max_health, 1)
	var cell_h: float = window.size.y + 6.0 * UNIT
	var cell_w: float = HEALTH_FULL.get_width() * cell_h / HEALTH_FULL.get_height()
	# Parallelogram cells overlap a little so the slants line up.
	var step: float = minf(cell_w * 0.92, (window.size.x - cell_w) / maxf(cells - 1, 1))
	for i: int in cells:
		var tex: Texture2D = HEALTH_FULL if i < health else HEALTH_EMPTY
		draw_texture_rect(tex, Rect2(window.position + Vector2(4.0 * UNIT + i * step, -3.0 * UNIT), Vector2(cell_w, cell_h)), false)
	_caption(tr("HUD_HEALTH"), Vector2(window.position.x, window.position.y - 8.0 * UNIT))


func _draw_ammo(at: Vector2) -> void:
	draw_texture_rect(AMMO_FRAME, Rect2(at, AMMO_FRAME.get_size() * BAR_SCALE), false)
	var window: Rect2 = _window(at, AMMO_WINDOW)
	var rounds: int = maxi(max_ammo, 1)
	var round_h: float = window.size.y - 6.0 * UNIT
	var round_w: float = ROUND_FULL.get_width() * round_h / ROUND_FULL.get_height()
	var step: float = minf(round_w + 3.0 * UNIT, (window.size.x - 8.0 * UNIT - round_w) / maxf(rounds - 1, 1))
	for i: int in rounds:
		var tex: Texture2D = ROUND_FULL if i < ammo else ROUND_EMPTY
		draw_texture_rect(tex, Rect2(window.position + Vector2(4.0 * UNIT + i * step, 3.0 * UNIT), Vector2(round_w, round_h)), false)
	_caption(tr("HUD_AMMO"), Vector2(window.position.x, window.position.y - 8.0 * UNIT))
	var font: Font = ThemeDB.fallback_font
	var count: String = str(ammo)
	var size: int = roundi(40.0 * UNIT)
	var right: Vector2 = at + Vector2(AMMO_FRAME.get_width() * BAR_SCALE + 10.0 * UNIT, window.get_center().y - at.y + size * 0.35)
	draw_string_outline(font, right, count, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, OUTLINE)
	draw_string(font, right, count, HORIZONTAL_ALIGNMENT_LEFT, -1, size, TEXT)


## Grenade bar: a short frame under the ammo bar with one icon per grenade she can
## carry, bright when she has it, dark when the slot is empty, spread across the window.
## No caption: the frame's top band is too thin for one, and its emblem says it all.
func _draw_grenades(at: Vector2) -> void:
	draw_texture_rect(GRENADE_FRAME, Rect2(at, GRENADE_FRAME.get_size() * BAR_SCALE), false)
	var window: Rect2 = _window(at, GRENADE_WINDOW)
	var slots: int = maxi(max_grenades, 1)
	var icon_h: float = window.size.y - 8.0 * UNIT
	var icon_w: float = GRENADE_FULL.get_width() * icon_h / GRENADE_FULL.get_height()
	var step: float = (window.size.x - icon_w) / float(slots)
	for i: int in slots:
		var tex: Texture2D = GRENADE_FULL if i < grenades else GRENADE_EMPTY
		var x: float = window.position.x + step * (i + 0.5)
		draw_texture_rect(tex, Rect2(Vector2(x, window.position.y + 4.0 * UNIT), Vector2(icon_w, icon_h)), false)


func _window(at: Vector2, window: Rect2) -> Rect2:
	return Rect2(at + window.position * BAR_SCALE, window.size * BAR_SCALE)


func _caption(text: String, baseline: Vector2) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: int = roundi(20.0 * UNIT)
	draw_string_outline(font, baseline, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, OUTLINE)
	draw_string(font, baseline, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, TEXT)
