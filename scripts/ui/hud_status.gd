class_name HudStatus
extends Control
## Top-left status block: Kaia's portrait in a riveted frame, the health bar
## (one cell per hit point) and the ammo bar (one round per bullet in the
## magazine, plus the count), and one slot per grenade Kaia can carry. All art comes
## from assets/ui (the grenade icon is drawn in code until grenade_icon.png exists);
## the only text is the translated captions and the number.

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
const GRENADE_ICON_PATH: String = "res://assets/ui/grenade_icon.png"
const GRENADE_SIZE: float = 40.0
const GRENADE_BODY: Color = Color(0.45, 0.48, 0.32)
const GRENADE_EMPTY: Color = Color(0.2, 0.18, 0.16, 0.6)

const PORTRAIT_SIZE: float = 170.0
const BAR_SCALE: float = 0.85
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
var _grenade_icon: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists(GRENADE_ICON_PATH):
		_grenade_icon = load(GRENADE_ICON_PATH)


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
	var ammo_origin: Vector2 = Vector2(bars_x, HEALTH_FRAME.get_height() * BAR_SCALE - 6.0)
	_draw_health(health_origin)
	_draw_ammo(ammo_origin)
	_draw_grenades(ammo_origin + Vector2(AMMO_WINDOW.position.x * BAR_SCALE, AMMO_FRAME.get_height() * BAR_SCALE + 6.0))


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
	var cell_h: float = window.size.y + 6.0
	var cell_w: float = HEALTH_FULL.get_width() * cell_h / HEALTH_FULL.get_height()
	# Parallelogram cells overlap a little so the slants line up.
	var step: float = minf(cell_w * 0.92, (window.size.x - cell_w) / maxf(cells - 1, 1))
	for i: int in cells:
		var tex: Texture2D = HEALTH_FULL if i < health else HEALTH_EMPTY
		draw_texture_rect(tex, Rect2(window.position + Vector2(4.0 + i * step, -3.0), Vector2(cell_w, cell_h)), false)
	_caption(tr("HUD_HEALTH"), Vector2(window.position.x, window.position.y - 8.0))


func _draw_ammo(at: Vector2) -> void:
	draw_texture_rect(AMMO_FRAME, Rect2(at, AMMO_FRAME.get_size() * BAR_SCALE), false)
	var window: Rect2 = _window(at, AMMO_WINDOW)
	var rounds: int = maxi(max_ammo, 1)
	var round_h: float = window.size.y - 6.0
	var round_w: float = ROUND_FULL.get_width() * round_h / ROUND_FULL.get_height()
	var step: float = minf(round_w + 3.0, (window.size.x - 8.0 - round_w) / maxf(rounds - 1, 1))
	for i: int in rounds:
		var tex: Texture2D = ROUND_FULL if i < ammo else ROUND_EMPTY
		draw_texture_rect(tex, Rect2(window.position + Vector2(4.0 + i * step, 3.0), Vector2(round_w, round_h)), false)
	_caption(tr("HUD_AMMO"), Vector2(window.position.x, window.position.y - 8.0))
	var font: Font = ThemeDB.fallback_font
	var count: String = str(ammo)
	var size: int = 40
	var right: Vector2 = at + Vector2(AMMO_FRAME.get_width() * BAR_SCALE + 10.0, window.get_center().y - at.y + size * 0.35)
	draw_string_outline(font, right, count, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, OUTLINE)
	draw_string(font, right, count, HORIZONTAL_ALIGNMENT_LEFT, -1, size, TEXT)


## One slot per grenade she can carry: full ones bright, the rest dim.
func _draw_grenades(at: Vector2) -> void:
	_caption(tr("HUD_GRENADES"), at + Vector2(0.0, 14.0))
	var y: float = at.y + 24.0
	for i: int in max_grenades:
		var box: Rect2 = Rect2(Vector2(at.x + i * (GRENADE_SIZE + 10.0), y), Vector2(GRENADE_SIZE, GRENADE_SIZE))
		var full: bool = i < grenades
		if _grenade_icon:
			draw_texture_rect(_grenade_icon, box, false, Color.WHITE if full else Color(0.3, 0.3, 0.3, 0.6))
			continue
		var c: Vector2 = box.get_center() + Vector2(0.0, 3.0)
		var r: float = GRENADE_SIZE * 0.36
		draw_line(c + Vector2(-r * 0.2, -r), c + Vector2(r * 0.6, -r * 1.5), OUTLINE, 6.0)
		draw_circle(c, r + 3.0, OUTLINE)
		draw_circle(c, r, GRENADE_BODY if full else GRENADE_EMPTY)
		if full:
			draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(1.0, 1.0, 1.0, 0.25))


func _window(at: Vector2, window: Rect2) -> Rect2:
	return Rect2(at + window.position * BAR_SCALE, window.size * BAR_SCALE)


func _caption(text: String, baseline: Vector2) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: int = 20
	draw_string_outline(font, baseline, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, OUTLINE)
	draw_string(font, baseline, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, TEXT)
