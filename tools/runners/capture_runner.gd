extends Node
## Started by tools/capture.gd. Visual check of Kaia, the Concord soldier and the UI. Writes PNGs into captures/ and prints a metrics report.
##
## Run (needs a renderer: the --headless dummy driver draws nothing, so the window is
## opened off-screen at the base resolution):
##   godot --path . --script res://tools/capture.gd --position -4000,0 --resolution 1920x1080
##
## Output:
##   captures/test_room.png            full view of the test room
##   captures/level_section_N.png      the later sections of the level
##   captures/anim_<name>.png          every frame, top row facing right, bottom row facing left
##   captures/kaia_contact_sheet.png   all animation strips stacked
##   captures/menu_<locale>.png, captures/settings_<locale>.png
##   captures/soldier_patrol.png, soldier_takedown.png, soldier_combat_alarm.png
##   captures/bullets.png              rounds in flight and impact bursts, a few frames apart
## Metrics (flat background pass): feet offset from the floor, figure height, and the
## mirror error between facing right and left. Exit code 1 if a check fails.

const OUT_DIR: String = "res://captures"
const SECTION_XS: Array[float] = [5000.0, 7600.0, 10500.0]
const ROOM: String = "res://scenes/levels/test_room.tscn"
const MENU: String = "res://scenes/ui/main_menu.tscn"
const SETTINGS_MENU: String = "res://scenes/ui/settings_menu.tscn"
const KAIA_POS: Vector2 = Vector2(700, 900)
const CROP: Vector2i = Vector2i(440, 720)
const CROP_ABOVE: int = 660  # crop top = origin.y - CROP_ABOVE (room for the ledge climb rise)
const KEY_COLOR: Color = Color(1, 0, 1)
const FEET_TOLERANCE: int = 6
const MIRROR_TOLERANCE: float = 3.0
const HANDS_ANIMS_SKIP_FEET: bool = true

var _failures: PackedStringArray = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture needs a renderer: run without --headless (see the header of this file)")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	await _frames(3)

	await _capture_ui()
	await _capture_soldier()
	await _capture_bullets()
	await _capture_room_and_anims()

	print("")
	if _failures.is_empty():
		print("CAPTURE OK: all checks passed")
	else:
		print("CAPTURE FAILED:")
		for f: String in _failures:
			print("  - ", f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _capture_ui() -> void:
	var settings: Node = get_tree().root.get_node("Settings")
	var previous: String = settings.locale
	for locale: String in ["en", "pt_BR"]:
		settings.set_locale(locale, false)
		for pair: Array in [[MENU, "menu"], [SETTINGS_MENU, "settings"]]:
			var scene: Node = (load(pair[0]) as PackedScene).instantiate()
			get_tree().root.add_child(scene)
			await _frames(3)
			_save(_grab(), "%s_%s" % [pair[1], locale])
			scene.queue_free()
			await _frames(1)
	settings.set_locale(previous, false)


## Soldier AI states in the room, with the live game running.
func _capture_soldier() -> void:
	var room: Node2D = (load(ROOM) as PackedScene).instantiate()
	get_tree().root.add_child(room)
	get_tree().root.get_node("Alarm").reset()
	var kaia: Kaia = room.get_node("Kaia")
	kaia.input_enabled = false
	kaia.health = 99
	kaia.get_node("Camera").position_smoothing_enabled = false
	var floor_soldier: ConcordSoldier = room.get_node("Enemies/SoldierFloor")
	var top_soldier: ConcordSoldier = room.get_node("Enemies/SoldierLadderTop")
	await _frames(20)

	_teleport(kaia, Vector2(floor_soldier.global_position.x - 520.0 * floor_soldier.facing, 899.0))
	await _frames(20)
	_save(_grab(), "soldier_patrol")

	# HUD and touch controls (forced on, as on a phone) with part of the health and ammo spent.
	var touch: CanvasLayer = room.get_node("TouchControls")
	var status: HudStatus = room.get_node("Hud/Status")
	touch.visible = true
	status.set_health(2, kaia.max_health)
	status.set_ammo(7, kaia.max_ammo)
	await _frames(3)
	_save(_grab(), "hud_touch")
	touch.visible = false
	status.set_health(kaia.max_health, kaia.max_health)

	_teleport(kaia, top_soldier.global_position + Vector2(-90.0 * top_soldier.facing, -1.0))
	await _frames(3)
	kaia._start_takedown(top_soldier)
	await _frames(25)
	_save(_grab(), "soldier_takedown")

	_teleport(kaia, Vector2(floor_soldier.global_position.x + 420.0 * floor_soldier.facing, 899.0))
	var waited: int = 0
	while not get_tree().root.get_node("Alarm").active and waited < 720:  # 12 s of physics
		await get_tree().physics_frame
		waited += 1
	await _frames(20)
	if not room.get_node("Hud/AlertLabel").visible:
		_failures.append("soldier: alarm/alert label not shown after combat")
	_save(_grab(), "soldier_combat_alarm")
	room.queue_free()
	get_tree().root.get_node("Alarm").reset()
	await _frames(2)


## Kaia shoots left while an enemy round dives into the floor in front of her (impact burst).
func _capture_bullets() -> void:
	var room: Node2D = (load(ROOM) as PackedScene).instantiate()
	var enemies: Node2D = room.get_node("Enemies")
	enemies.process_mode = Node.PROCESS_MODE_DISABLED
	enemies.visible = false
	get_tree().root.add_child(room)
	var kaia: Kaia = room.get_node("Kaia")
	kaia.input_enabled = false
	kaia.get_node("Camera").position_smoothing_enabled = false
	_teleport(kaia, KAIA_POS)
	await _frames(30)
	kaia._set_facing(-1)
	var enemy_round: Node2D = (load("res://scripts/player/bullet.gd") as Script).new()
	enemy_round.style = &"enemy"
	enemy_round.collision_mask = 1
	room.add_child(enemy_round)
	enemy_round.slope = 0.5  # dives into the floor in front of her: shows the impact burst
	enemy_round.global_position = kaia.global_position + Vector2(-260.0, -60.0)
	kaia._try_shoot()
	var shots: Array[Image] = []
	for wait: int in [2, 3, 4]:
		await _frames(wait)
		shots.append(_grab().get_region(Rect2i(0, 420, 1200, 560)))
	# Impact bursts of both colours on the crate face, one frame after they spawn.
	for pair: Array in [[&"kaia", -1.0, Vector2(-170.0, -150.0)], [&"enemy", 1.0, Vector2(-170.0, -60.0)]]:
		var round_: Node2D = (load("res://scripts/player/bullet.gd") as Script).new()
		round_.style = pair[0]
		round_.direction = pair[1]
		room.add_child(round_)
		round_._spawn_impact(kaia.global_position + pair[2])
		round_.queue_free()
	await _frames(1)
	shots.append(_grab().get_region(Rect2i(0, 420, 1200, 560)))
	_save(_stack(shots), "bullets")
	room.queue_free()
	await _frames(2)


func _teleport(kaia: Kaia, pos: Vector2) -> void:
	kaia.global_position = pos
	kaia.velocity = Vector2.ZERO
	kaia.get_node("Camera").reset_smoothing()


func _capture_room_and_anims() -> void:
	var room: Node2D = (load(ROOM) as PackedScene).instantiate()
	var enemies: Node2D = room.get_node("Enemies")
	enemies.process_mode = Node.PROCESS_MODE_DISABLED  # Kaia-only pass
	enemies.visible = false
	get_tree().root.add_child(room)
	var kaia: Kaia = room.get_node("Kaia")
	var camera: Camera2D = kaia.get_node("Camera")
	camera.position_smoothing_enabled = false
	await _frames(30)  # let her land and settle
	_save(_grab(), "test_room")
	for i: int in SECTION_XS.size():  # the rest of the level, one shot per section
		kaia.global_position = Vector2(SECTION_XS[i], 899.0)
		kaia.velocity = Vector2.ZERO
		camera.reset_smoothing()
		await _frames(20)
		_save(_grab(), "level_section_%d" % (i + 1))
	# Kaia hanging from a ledge and halfway up a ladder, to check the art lines up.
	kaia.global_position = Vector2(7879.5 + 40.0, 380.0 - 1.0)
	kaia.facing = 1
	kaia.set(&"_ledge", Vector2(7879.5, 380.0))
	kaia.global_position = Vector2(7879.5 - Kaia.HANG_GAP, 380.0 + Kaia.HANG_HEIGHT)
	kaia.call(&"_enter", Kaia.State.LEDGE_HANG)
	camera.reset_smoothing()
	await _frames(10)
	_save(_grab(), "climb_ledge_hang")
	kaia.global_position = Vector2(2600.0, 720.0)
	kaia.call(&"_set_world_collision", false)
	kaia.call(&"_enter", Kaia.State.CLIMB)
	camera.reset_smoothing()
	await _frames(10)
	_save(_grab(), "climb_ladder")
	kaia.call(&"_set_world_collision", true)
	kaia.call(&"_enter", Kaia.State.IDLE)
	kaia.global_position = Vector2(300.0, 899.0)
	camera.reset_smoothing()
	await _frames(20)

	kaia.set_physics_process(false)
	kaia.global_position = KAIA_POS
	kaia.velocity = Vector2.ZERO
	camera.reset_smoothing()
	var sprite: AnimatedSprite2D = kaia.sprite
	var names: PackedStringArray = sprite.sprite_frames.get_animation_names()
	names.sort()

	# Pass 1: strips inside the test room.
	var strips: Array[Image] = []
	for anim: String in names:
		var strip: Image = await _strip(kaia, anim)
		_save(strip, "anim_" + anim)
		strips.append(strip)
	_save(_stack(strips), "kaia_contact_sheet")

	# Pass 2: flat background, measure what the engine actually drew.
	for child: Node in room.get_children():
		if child != kaia and (child is CanvasItem or child is CanvasLayer):
			child.visible = false
	RenderingServer.set_default_clear_color(KEY_COLOR)
	await _frames(2)
	print("animation           feet_dy  height  width  mirror_err")
	for anim: String in names:
		await _measure(kaia, anim)
	room.queue_free()


func _strip(kaia: Kaia, anim: String) -> Image:
	var count: int = kaia.sprite.sprite_frames.get_frame_count(anim)
	var img := Image.create(CROP.x * count, CROP.y * 2, false, Image.FORMAT_RGBA8)
	for row: int in 2:
		kaia._set_facing(1 if row == 0 else -1)
		for f: int in count:
			_show(kaia, anim, f)
			await _frames(2)
			var crop: Image = _crop_at(kaia)
			img.blit_rect(crop, Rect2i(Vector2i.ZERO, CROP), Vector2i(f * CROP.x, row * CROP.y))
	kaia._set_facing(1)
	return img


func _measure(kaia: Kaia, anim: String) -> void:
	var count: int = kaia.sprite.sprite_frames.get_frame_count(anim)
	var worst_feet: int = 0
	var max_h: int = 0
	var max_w: int = 0
	var min_top: int = CROP.y
	var worst_mirror: float = 0.0
	var pivot_mode: String = str(kaia.sprite.sprite_frames.get_meta(&"anim_info")[StringName(anim)]["pivot"])
	var hands: bool = pivot_mode != "feet"  # hands/source pivots move the feet on purpose
	for f: int in count:
		var boxes: Array[Rect2i] = []
		for facing: int in [1, -1]:
			kaia._set_facing(facing)
			_show(kaia, anim, f)
			await _frames(2)
			boxes.append(_figure_box(_crop_at(kaia)))
		var origin_x: int = CROP.x / 2
		var feet_dy: int = boxes[0].end.y - CROP_ABOVE
		if absi(feet_dy) > absi(worst_feet):
			worst_feet = feet_dy
		max_h = maxi(max_h, boxes[0].size.y)
		max_w = maxi(max_w, boxes[0].size.x)
		min_top = mini(min_top, mini(boxes[0].position.y, boxes[1].position.y))
		# Facing left must be the mirror of facing right around the origin column.
		var right_l: int = boxes[0].position.x - origin_x
		var right_r: int = boxes[0].end.x - origin_x
		var left_l: int = boxes[1].position.x - origin_x
		var left_r: int = boxes[1].end.x - origin_x
		worst_mirror = maxf(worst_mirror, maxf(absf(left_l + right_r), absf(left_r + right_l)))
	kaia._set_facing(1)
	print("%-18s  %7d  %6d  %5d  %10.1f%s" % [anim, worst_feet, max_h, max_w, worst_mirror, ("  (%s pivot)" % pivot_mode) if hands else ""])
	if absi(worst_feet) > FEET_TOLERANCE and not (hands and HANDS_ANIMS_SKIP_FEET):
		_failures.append("%s: feet %d px off the floor" % [anim, worst_feet])
	var no_flip: bool = StringName(anim) in Kaia.NO_FLIP_ANIMS
	if no_flip:
		worst_mirror = 0.0  # drawn the same for both facings on purpose
	if worst_mirror > MIRROR_TOLERANCE:
		_failures.append("%s: left/right mirror off by %.1f px" % [anim, worst_mirror])
	var touches_edge: bool = max_w >= CROP.x - 2 or max_h >= CROP.y - 2 or min_top <= 1
	if touches_edge:
		_failures.append("%s: figure touches the capture edge (cut off?)" % anim)


func _show(kaia: Kaia, anim: String, frame: int) -> void:
	kaia.play_animation(StringName(anim), frame)
	kaia.sprite.pause()
	kaia.sprite.frame = frame


## Crop centered on Kaia's origin (her feet), CROP_ABOVE px above it.
func _crop_at(kaia: Kaia) -> Image:
	var screen: Vector2 = kaia.get_global_transform_with_canvas().origin
	var rect := Rect2i(Vector2i(int(screen.x) - CROP.x / 2, int(screen.y) - CROP_ABOVE), CROP)
	return _grab().get_region(rect)


## Bounding box of every pixel that is clearly not the key colour.
func _figure_box(img: Image) -> Rect2i:
	var min_p := Vector2i(img.get_width(), img.get_height())
	var max_p := Vector2i(-1, -1)
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if absf(c.r - 1.0) + c.g + absf(c.b - 1.0) > 0.6:
				min_p = Vector2i(mini(min_p.x, x), mini(min_p.y, y))
				max_p = Vector2i(maxi(max_p.x, x), maxi(max_p.y, y))
	if max_p.x < 0:
		return Rect2i()
	return Rect2i(min_p, max_p - min_p + Vector2i.ONE)


func _stack(images: Array[Image]) -> Image:
	var w: int = 0
	var h: int = 0
	for i: Image in images:
		w = maxi(w, i.get_width())
		h += i.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.1, 0.1, 0.1))
	var y: int = 0
	for i: Image in images:
		out.blit_rect(i, Rect2i(Vector2i.ZERO, i.get_size()), Vector2i(0, y))
		y += i.get_height()
	return out


func _grab() -> Image:
	var img: Image = get_tree().root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, file_name: String) -> void:
	var path: String = ProjectSettings.globalize_path(OUT_DIR.path_join(file_name + ".png"))
	img.save_png(path)
	print("saved ", path)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
