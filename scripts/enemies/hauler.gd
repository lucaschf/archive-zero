class_name Hauler
extends CharacterBody2D
## Act I boss: a cargo mech reprogrammed by the Concord (docs/game_plan.md, "Boss: Hauler").
##
## Its armour ignores every attack. Kaia shoots a crane winch (Crane) to drop a container
## on it: a hit stuns it for STUN_TIME and opens the chest, and a mechanical-arm hit on the
## exposed core (take_melee_hit) breaks it. Three cores, three phases:
##   1  charges only
##   2  + debris throws, and a slam can shake a container loose on its own
##   3  + two soldiers called in at the "boss_reinforcement" markers
##
## The node origin is the mech's feet. The arena (BossArena) calls activate() once Kaia is in.

signal phase_changed(phase: int)
signal core_broken(cores_left: int)
signal stunned
signal defeated

enum State { DORMANT, IDLE, WALK, CHARGE_WINDUP, CHARGE, RECOVER, SLAM, THROW, STUNNED, CORE_HIT, DEAD }

const CORES: int = 3
const GRAVITY: float = 3000.0
const WALK_SPEED: float = 170.0
const WALK_ACCEL: float = 600.0  # heavy: it leans into each walk
const CHARGE_ACCEL: float = 4200.0  # reaches charge speed in about a fifth of a second
const CHARGE_SPEED: Array[float] = [820.0, 900.0, 980.0]
const CHARGE_WINDUP: Array[float] = [1.25, 1.05, 0.9]
## A charge runs this far past where Kaia stood, unless a wall stops it first.
const CHARGE_OVERRUN: float = 60.0
## A crane tower this close behind Kaia when the charge starts is where the charge ends.
const TOWER_BAIT: float = 260.0
const TOWER_CRASH_STUN: float = 2.6
## Kaia this far above its feet is out of reach of charges and slams: it throws instead.
const HIGH_GROUND: float = 220.0
## Wind-up warning: the Hauler pulses red, faster as the charge comes.
const WINDUP_COLOR: Color = Color(1.9, 0.55, 0.45)
const RECOVER_TIME: Array[float] = [1.3, 1.0, 0.8]
const THINK_TIME: Array[float] = [1.1, 0.8, 0.6]
## Slam: when Kaia is this close in front; the shockwave hits along the ground.
const SLAM_RANGE: float = 330.0
const SLAM_RADIUS: float = 380.0
const SLAM_IMPACT_FRAME: int = 3
const SLAM_DAMAGE: int = 1
## Shockwaves only hurt someone this close to the floor (a jump clears them).
const SLAM_JUMP_CLEARANCE: float = 60.0
const THROW_RELEASE_FRAME: int = 3
const THROW_MIN_DISTANCE: float = 520.0
const DEBRIS_DAMAGE: int = 1
const DEBRIS_FLIGHT_TIME: float = 0.9
const CONTACT_DAMAGE: int = 1
const CHARGE_DAMAGE: int = 1
const STUN_TIME: float = 3.2
const CORE_HIT_TIME: float = 1.0
const BODY_HALF_WIDTH: float = 130.0
const BODY_HEIGHT: float = 470.0
## Chest core while exposed, relative to the feet (facing right).
const CORE_POINT: Vector2 = Vector2(90.0, -345.0)
## Kaia's punch must land this close to the core (x, y) to count.
const CORE_REACH: Vector2 = Vector2(260.0, 220.0)
const DEBRIS_SCRIPT: Script = preload("res://scripts/enemies/hauler_debris.gd")
const SOLDIER_SCENE: String = "res://scenes/enemies/concord_soldier.tscn"
const SHAKE_HOOK_CHANCE: float = 0.5
const SOUND_STEP: AudioStream = preload("res://assets/audio/sfx/mech_step.wav")
const SOUND_SLAM: AudioStream = preload("res://assets/audio/sfx/mech_slam.wav")
const SOUND_RICOCHET: AudioStream = preload("res://assets/audio/sfx/armor_ricochet.wav")
const SOUND_CORE_HIT: AudioStream = preload("res://assets/audio/sfx/core_hit.wav")
const SOUND_POWER_DOWN: AudioStream = preload("res://assets/audio/sfx/mech_power_down.wav")
## Frames of the walk and charge cycles where a foot lands.
const STEP_FRAMES: Dictionary = {&"walk": [0, 3], &"charge": [0, 2]}
## Glow drawn over the exposed core, so it reads at a glance.
const CORE_GLOW_RADIUS: float = 70.0
const CORE_GLOW_COLOR: Color = Color(1.0, 0.72, 0.3, 0.75)

@export var sprite_frames: SpriteFrames
## Arena limits (world x). Charges stop at them.
@export var arena_left: float = 0.0
@export var arena_right: float = 2400.0

var state: State = State.DORMANT
var facing: int = -1
var cores_left: int = CORES
var phase: int = 1
var kaia: Kaia = null
var _timer: float = 0.0
var _charge_target: float = 0.0
var _anim_info: Dictionary = {}
var _did_frame_action: bool = false
var _flash: float = 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
var _core_glow: Sprite2D = null


func _ready() -> void:
	add_to_group(&"boss")
	if sprite_frames:
		sprite.sprite_frames = sprite_frames
		_anim_info = sprite_frames.get_meta(&"anim_info", {})
	sprite.frame_changed.connect(_on_frame_changed)
	_core_glow = _make_core_glow()
	add_child(_core_glow)
	_play(&"idle")


## Starts the fight.
func activate(target: Kaia) -> void:
	kaia = target
	if state == State.DORMANT:
		_enter(State.IDLE, THINK_TIME[0])


func is_core_exposed() -> bool:
	return state == State.STUNNED


func is_charging() -> bool:
	return state == State.CHARGE


## Bullets and anything else bounce off the armour.
func take_damage(_amount: int, _from_x: float) -> void:
	_flash = 0.08
	Sfx.play_at(SOUND_RICOCHET, global_position + Vector2(0.0, -250.0))


## Kaia's mechanical arm. Only the exposed core takes damage.
func take_melee_hit(_amount: int, from_x: float) -> void:
	if state != State.STUNNED:
		take_damage(0, from_x)
		return
	var core: Vector2 = global_position + Vector2(CORE_POINT.x * facing, CORE_POINT.y)
	if absf(from_x - core.x) > CORE_REACH.x:
		return
	cores_left -= 1
	Sfx.play_at(SOUND_CORE_HIT, core)
	core_broken.emit(cores_left)
	InputDevice.rumble(0.6, 0.9, 0.3)
	if cores_left <= 0:
		_enter(State.DEAD)
		Sfx.play_at(SOUND_POWER_DOWN, global_position + Vector2(0.0, -250.0))
		defeated.emit()
	else:
		_enter(State.CORE_HIT, CORE_HIT_TIME)


## A container landed on it.
func stun() -> void:
	if state in [State.DEAD, State.DORMANT, State.STUNNED, State.CORE_HIT]:
		return
	velocity.x = 0.0
	_enter(State.STUNNED, STUN_TIME)
	stunned.emit()


## World box of the body, for containers and contact damage.
func body_rect() -> Rect2:
	return Rect2(global_position.x - BODY_HALF_WIDTH, global_position.y - BODY_HEIGHT,
			BODY_HALF_WIDTH * 2.0, BODY_HEIGHT)


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 1800.0) if not is_on_floor() else 0.0
	_timer -= delta
	_flash = maxf(_flash - delta, 0.0)
	sprite.modulate = Color(1.6, 1.6, 1.6) if _flash > 0.0 else _windup_tint()
	_update_core_glow()
	match state:
		State.DORMANT, State.DEAD:
			velocity.x = 0.0
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			_face_kaia()
			if _timer <= 0.0:
				_choose_attack()
		State.WALK:
			_face_kaia()
			velocity.x = move_toward(velocity.x, WALK_SPEED * facing, WALK_ACCEL * delta)
			if _timer <= 0.0 or _kaia_dx_abs() < SLAM_RANGE:
				_choose_attack()
		State.CHARGE_WINDUP:
			velocity.x = 0.0
			if _timer <= 0.0:
				_enter(State.CHARGE)
		State.CHARGE:
			velocity.x = move_toward(velocity.x, CHARGE_SPEED[phase - 1] * facing, CHARGE_ACCEL * delta)
			var past: bool = (global_position.x - _charge_target) * facing >= 0.0
			var wall: bool = global_position.x <= arena_left + BODY_HALF_WIDTH and facing < 0 \
					or global_position.x >= arena_right - BODY_HALF_WIDTH and facing > 0
			var tower: Node = _tower_hit()
			if tower:
				_crash_into(tower)
			elif past or wall or is_on_wall():
				if wall or is_on_wall():
					_shake_hooks()
				velocity.x *= 0.5  # digs its feet in: a short skid, not a slide across the arena
				_enter(State.RECOVER, RECOVER_TIME[phase - 1])
		State.RECOVER, State.SLAM, State.THROW, State.STUNNED, State.CORE_HIT:
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
			if _timer <= 0.0:
				_on_timer_done()
	move_and_slide()
	sprite.speed_scale = 1.0
	if state == State.WALK:
		sprite.speed_scale = clampf(absf(velocity.x) / WALK_SPEED, 0.4, 1.2)
	global_position.x = clampf(global_position.x, arena_left + BODY_HALF_WIDTH, arena_right - BODY_HALF_WIDTH)
	_contact_damage()


func _on_timer_done() -> void:
	match state:
		State.STUNNED:
			_enter(State.RECOVER, 0.6)
		State.CORE_HIT:
			phase = mini(phase + 1, CORES)
			phase_changed.emit(phase)
			if phase == 3:
				_call_reinforcements()
			_enter(State.RECOVER, 0.8)
		State.SLAM, State.THROW:
			_enter(State.RECOVER, RECOVER_TIME[phase - 1] * 0.6)
		_:
			_enter(State.IDLE, THINK_TIME[phase - 1])


func _choose_attack() -> void:
	if kaia == null:
		return
	_face_kaia()
	var dist: float = _kaia_dx_abs()
	if kaia.global_position.y < global_position.y - HIGH_GROUND:
		# Out of reach on a catwalk: knock her off with debris, or wait under her.
		if randf() < 0.75:
			_enter(State.THROW, _anim_length(&"throw", 0.9))
		else:
			_enter(State.WALK, 0.8)
		return
	if dist < SLAM_RANGE:
		_enter(State.SLAM, _anim_length(&"slam", 0.9))
	elif phase >= 2 and dist > THROW_MIN_DISTANCE and randf() < 0.45:
		_enter(State.THROW, _anim_length(&"throw", 0.9))
	elif dist > 900.0 and phase == 1 and randf() < 0.3:
		_enter(State.WALK, 1.2)
	elif _tower_between():
		# It will not charge into a tower on purpose: close in or throw instead.
		if phase >= 2 or randf() < 0.5:
			_enter(State.THROW, _anim_length(&"throw", 0.9))
		else:
			_enter(State.WALK, 1.2)
	else:
		_charge_target = kaia.global_position.x + CHARGE_OVERRUN * facing
		var bait: float = _tower_edge_behind(kaia.global_position.x)
		if not is_nan(bait):
			_charge_target = bait + BODY_HALF_WIDTH * facing  # runs on into the tower
		_enter(State.CHARGE_WINDUP, CHARGE_WINDUP[phase - 1])


func _enter(new_state: State, time: float = 0.0) -> void:
	state = new_state
	_timer = time
	_did_frame_action = false
	match state:
		State.IDLE, State.RECOVER, State.DORMANT:
			_play(&"idle")
		State.WALK:
			_play(&"walk")
		State.CHARGE_WINDUP:
			_play(&"charge_windup")
		State.CHARGE:
			_play(&"charge")
		State.SLAM:
			_play(&"slam")
		State.THROW:
			_play(&"throw")
		State.STUNNED:
			_play(&"stunned")
		State.CORE_HIT:
			_play(&"core_hit")
		State.DEAD:
			_play(&"destroyed")


func _on_frame_changed() -> void:
	var steps: Array = STEP_FRAMES.get(sprite.animation, [])
	if sprite.frame in steps:
		Sfx.play_at(SOUND_STEP, global_position, 1.0, -6.0)
	if _did_frame_action:
		return
	if state == State.SLAM and sprite.frame >= SLAM_IMPACT_FRAME:
		_did_frame_action = true
		_slam_impact()
	elif state == State.THROW and sprite.frame >= THROW_RELEASE_FRAME:
		_did_frame_action = true
		_throw_debris()


func _slam_impact() -> void:
	InputDevice.rumble(0.5, 0.7, 0.25)
	Sfx.play_at(SOUND_SLAM, global_position + Vector2(140.0 * facing, 0.0))
	Alarm.make_noise(global_position, 900.0)
	if phase >= 2 and randf() < SHAKE_HOOK_CHANCE:
		_shake_hooks()
	if kaia == null:
		return
	var dx: float = kaia.global_position.x - global_position.x
	var grounded: bool = global_position.y - kaia.global_position.y < SLAM_JUMP_CLEARANCE
	if absf(dx) < SLAM_RADIUS and grounded:
		kaia.take_damage(SLAM_DAMAGE, global_position.x)


func _throw_debris() -> void:
	if kaia == null:
		return
	var debris: Node2D = DEBRIS_SCRIPT.new()
	debris.set(&"damage", DEBRIS_DAMAGE)
	var start: Vector2 = global_position + Vector2(90.0 * facing, -380.0)
	var target: Vector2 = kaia.global_position + Vector2(0.0, -60.0)
	var t: float = DEBRIS_FLIGHT_TIME
	debris.set(&"velocity", Vector2((target.x - start.x) / t, (target.y - start.y) / t - 0.5 * 2200.0 * t))
	get_parent().add_child(debris)
	debris.global_position = start


func _windup_tint() -> Color:
	if state != State.CHARGE_WINDUP:
		return Color.WHITE
	var total: float = CHARGE_WINDUP[phase - 1]
	var progress: float = clampf(1.0 - _timer / total, 0.0, 1.0)
	var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.001 * lerpf(10.0, 32.0, progress))
	return Color.WHITE.lerp(WINDUP_COLOR, (0.35 + 0.65 * progress) * pulse)


## The crane tower the charging body is running into, or null.
func _tower_hit() -> Node:
	var front: Rect2 = body_rect().grow_individual(-BODY_HALF_WIDTH if facing > 0 else 0.0, 0.0,
			0.0 if facing > 0 else -BODY_HALF_WIDTH, 0.0)
	for node: Node in get_tree().get_nodes_in_group(&"crane"):
		var tower: Rect2 = node.call(&"tower_rect")
		var ahead: bool = (tower.get_center().x - global_position.x) * facing > 0.0
		if ahead and tower.intersects(front):
			return node
	return null


## True when a tower stands between the Hauler and Kaia.
func _tower_between() -> bool:
	var lo: float = minf(global_position.x, kaia.global_position.x)
	var hi: float = maxf(global_position.x, kaia.global_position.x)
	for node: Node in get_tree().get_nodes_in_group(&"crane"):
		var tower: Rect2 = node.call(&"tower_rect")
		if tower.get_center().x > lo and tower.get_center().x < hi:
			return true
	return false


## Near edge of a tower standing just behind x (seen from the Hauler), or NAN.
func _tower_edge_behind(x: float) -> float:
	for node: Node in get_tree().get_nodes_in_group(&"crane"):
		var tower: Rect2 = node.call(&"tower_rect")
		var edge: float = tower.position.x if facing > 0 else tower.end.x
		var gap: float = (edge - x) * facing
		if gap >= -40.0 and gap <= TOWER_BAIT:
			return edge
	return NAN


## A charge into a crane tower: the Hauler is stunned and the crane drops its container.
func _crash_into(tower: Node) -> void:
	velocity.x = 0.0
	Sfx.play_at(SOUND_SLAM, global_position + Vector2(BODY_HALF_WIDTH * facing, -200.0))
	InputDevice.rumble(0.6, 0.8, 0.3)
	tower.call(&"shake")
	tower.call(&"release")
	_enter(State.STUNNED, TOWER_CRASH_STUN)
	stunned.emit()


## Hitting a wall or slamming in later phases drops one loaded container on its own.
func _shake_hooks() -> void:
	if phase < 2:
		return
	var loaded: Array[Node] = get_tree().get_nodes_in_group(&"crane").filter(
			func(h: Node) -> bool: return h.call(&"is_loaded"))
	if loaded.is_empty():
		return
	loaded.pick_random().call(&"release")


func _call_reinforcements() -> void:
	var scene: PackedScene = load(SOLDIER_SCENE)
	for marker: Node in get_tree().get_nodes_in_group(&"boss_reinforcement"):
		var spawn: Marker2D = marker as Marker2D
		var soldier: Node2D = scene.instantiate()
		soldier.set(&"is_reinforcement", true)
		spawn.get_parent().add_child(soldier)
		soldier.global_position = spawn.global_position
		if kaia:
			soldier.call(&"start_search", kaia.global_position)


func _contact_damage() -> void:
	if kaia == null or state in [State.DORMANT, State.DEAD, State.STUNNED, State.CORE_HIT]:
		return
	var feet: Vector2 = kaia.global_position
	var box: Rect2 = body_rect().grow_individual(-30.0, 0.0, -30.0, 0.0)
	if box.has_point(feet + Vector2(0.0, -80.0)):
		kaia.take_damage(CHARGE_DAMAGE if state == State.CHARGE else CONTACT_DAMAGE, global_position.x)


func _face_kaia() -> void:
	if kaia == null:
		return
	var dx: float = kaia.global_position.x - global_position.x
	if absf(dx) > 40.0:
		_set_facing(int(signf(dx)))


func _set_facing(value: int) -> void:
	if value != facing:
		facing = value
		_apply_offset()


func _kaia_dx_abs() -> float:
	return absf(kaia.global_position.x - global_position.x) if kaia else INF


func _anim_length(anim: StringName, fallback: float) -> float:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return fallback
	var frames: SpriteFrames = sprite.sprite_frames
	return frames.get_frame_count(anim) / maxf(frames.get_animation_speed(anim), 1.0)


func _play(anim: StringName) -> void:
	if sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim):
		anim = &"idle"
		if not sprite.sprite_frames.has_animation(anim):
			return
	sprite.play(anim)
	_apply_offset()


## Same convention as Kaia and the soldiers: centered = false, offsets in the SpriteFrames metadata.
func _apply_offset() -> void:
	sprite.flip_h = facing < 0
	var info: Dictionary = _anim_info.get(sprite.animation, {})
	if info.is_empty():
		return
	var offset: Vector2 = info["offset"]
	if sprite.flip_h:
		offset.x = -float(info["width"]) - offset.x
	sprite.offset = offset


func _make_core_glow() -> Sprite2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 0.85, 1.0))
	gradient.set_color(1, Color(1.0, 0.5, 0.1, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = int(CORE_GLOW_RADIUS * 2.0)
	texture.height = int(CORE_GLOW_RADIUS * 2.0)
	var glow := Sprite2D.new()
	glow.texture = texture
	glow.modulate = CORE_GLOW_COLOR
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = material
	glow.visible = false
	return glow


## The core pulses while exposed.
func _update_core_glow() -> void:
	_core_glow.visible = state == State.STUNNED
	if not _core_glow.visible:
		return
	_core_glow.position = Vector2(CORE_POINT.x * facing, CORE_POINT.y)
	var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)
	_core_glow.scale = Vector2.ONE * (0.9 + 0.35 * pulse)
