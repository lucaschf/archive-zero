class_name Kaia
extends CharacterBody2D
## Player controller: movement, jump, crouch, melee, pistol, grenades, ladders, ledges, hiding,
## hurt and death.
## The node origin is Kaia's feet. The sprite uses SpriteFrames built by
## tools/build_spriteframes.gd (centered = false, per-animation offset in metadata).

signal ammo_changed(ammo: int)
signal health_changed(health: int)
signal shot_fired(origin: Vector2, direction: float)
signal grenades_changed(grenades: int)
signal grenade_thrown(origin: Vector2, velocity: Vector2)
signal died
signal hiding_changed(hidden: bool)

enum State { IDLE, RUN, JUMP_TAKEOFF, AIR, LAND, CROUCH, CROUCH_WALK, PUNCH, KICK, SHOOT, HURT, DEATH, TAKEDOWN,
	CLIMB, LEDGE_HANG, LEDGE_CLIMB, CROUCH_DOWN, STAND_UP, ROLL, AIM, THROW, HIDE }

const RUN_SPEED: float = 520.0
const CROUCH_SPEED: float = 220.0
const AIR_CONTROL: float = 0.85
const ACCEL: float = 4200.0
const FRICTION: float = 5200.0
const GRAVITY: float = 3000.0
const MAX_FALL: float = 1800.0
const JUMP_VELOCITY: float = -1350.0
const JUMP_CUT: float = 0.45  # velocity kept when jump is released while rising
const COYOTE_TIME: float = 0.1
const JUMP_BUFFER: float = 0.12
const HURT_KNOCKBACK: Vector2 = Vector2(380.0, -420.0)
## Melee: damage, reach in front of her feet, and the animation frame that hits.
const PUNCH_DAMAGE: int = 1
const KICK_DAMAGE: int = 1
const MELEE_BOX: Rect2 = Rect2(20.0, -210.0, 130.0, 150.0)  # facing right, origin = feet
const PUNCH_ACTIVE_FRAME: int = 2  # impact frame of punch (wind-up, strike, impact, recovery, guard)
const KICK_ACTIVE_FRAME: int = 1
## Gunshots are loud: soldiers within this radius come to look.
const SHOT_NOISE_RADIUS: float = 1100.0
## Landing from a jump: soldiers this close turn to look (running is heard by them directly).
const LAND_NOISE_RADIUS: float = 420.0
## After a hit Kaia cannot be hurt again for this long, so one burst is not a death.
const HURT_INVULNERABLE: float = 0.6
## Takedown: where Kaia stands relative to the soldier (behind him).
const TAKEDOWN_GAP: float = 70.0
## Back/front views: mirroring them would move the mechanical arm to the wrong side.
const NO_FLIP_ANIMS: Array[StringName] = [&"ladder_climb", &"wall_hold"]
## Ladders: Area2D nodes in group "ladder" (their "Shape" child gives the climbable box).
const CLIMB_SPEED: float = 300.0
const LADDER_JUMP: float = 0.6  # fraction of JUMP_VELOCITY when jumping off a ladder
## Ledges: Marker2D nodes in group "ledge" on a top corner of solid geometry. Kaia grabs
## when her hands pass within LEDGE_GRAB of the corner while facing it.
const LEDGE_GRAB: Vector2 = Vector2(60.0, 50.0)
const HANG_HEIGHT: float = 269.0  # feet below the hands in ledge_hang (matches the art)
const HANG_GAP: float = 38.0  # feet this far from the wall while hanging
const CLIMB_FORWARD: float = 60.0  # where the feet land past the corner after ledge_climb
const REGRAB_DELAY: float = 0.35
const LEDGE_MIN_FALL: float = 200.0  # grab only once rising slower than this (px/s)
## Roll: a fast dodge along the ground, low (crouch shape) and invulnerable for most of it.
## Hiding spots: Area2D nodes in group "hiding_spot" (HidingSpot). Up steps into the shadow.
const HIDE_TINT: Color = Color(0.2, 0.19, 0.24, 1.0)
const HIDE_FADE: float = 0.2

const ROLL_SPEED: float = 760.0
const ROLL_TIME: float = 0.5
const ROLL_INVULNERABLE: float = 0.4
const ROLL_COOLDOWN: float = 0.25
const ROLL_NOISE_RADIUS: float = 300.0
## Grenade: hold to fill the meter (0..1 in GRENADE_CHARGE_TIME), release to throw at
## THROW_ANGLE above the horizon. The charge picks the speed, so on flat ground it lands
## between about 330 and 1400 px from her feet (speeds assume Grenade.GRAVITY).
const GRENADE_CHARGE_TIME: float = 1.0
const THROW_ANGLE: float = deg_to_rad(50.0)
const THROW_SPEED_MIN: float = 625.0
const THROW_SPEED_MAX: float = 1575.0
const THROW_HAND: Vector2 = Vector2(30.0, -200.0)  # facing right, origin = feet
const THROW_HAND_CROUCH: Vector2 = Vector2(30.0, -130.0)
const THROW_TIME: float = 0.3
const GRENADE_PIN: AudioStream = preload("res://assets/audio/sfx/grenade_pin.wav")
const GRENADE_THROW: AudioStream = preload("res://assets/audio/sfx/grenade_throw.wav")
## grenade_aim pulls the pin and holds the wind-up; grenade_throw swings through.
const AIM_ANIM: StringName = &"grenade_aim"
const THROW_ANIM: StringName = &"grenade_throw"
const AIM_CROUCH_ANIM: StringName = &"grenade_aim_crouch"
const THROW_CROUCH_ANIM: StringName = &"grenade_throw_crouch"
## jump_air frames: rising, apex, falling.
const AIR_APEX_SPEED: float = 300.0

# Game feel. Attacks keep some momentum and can be cancelled once their hit is out; a press
# during the locked part is buffered. Squash and stretch on take-off, landing and rolls.
const ATTACK_FRICTION: float = 1500.0
const CANCEL_FRAME: Dictionary = {&"punch": 3, &"kick": 2, &"shoot_stand": 1}
const ATTACK_BUFFER: float = 0.2
const BUFFERED_ACTIONS: Array[StringName] = [&"punch", &"kick", &"shoot", &"jump", &"roll"]
const RUN_ANIM_SCALE: Vector2 = Vector2(0.55, 1.15)  # run animation speed range, by speed
const STRETCH_JUMP: Vector2 = Vector2(0.88, 1.12)
const SQUASH_LAND: float = 0.16  # at full fall speed
const SQUASH_ROLL: Vector2 = Vector2(1.1, 0.9)
const SQUASH_TIME: float = 0.2

@export var max_health: int = 5
@export var max_ammo: int = 12
@export var max_grenades: int = 3
@export var input_enabled: bool = true

var _invulnerable_until: int = 0
var state: State = State.IDLE
var facing: int = 1  # 1 = right, -1 = left
var health: int = 5
var ammo: int = 12
## Grenades carried. Levels set it on start (Level carries it over between levels).
var grenades: int = 0
## Throw power while aiming, 0..1.
var grenade_charge: float = 0.0

var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _anim_info: Dictionary = {}
var _ladder: Rect2 = Rect2()
var _ledge: Vector2 = Vector2.ZERO
var _regrab: float = 0.0
var _roll_left: float = 0.0
var _roll_cooldown: float = 0.0
var _buffered: StringName = &""
var _buffer_left: float = 0.0
var _air_speed: float = 0.0  # fall speed just before touching down
var _squash_tween: Tween
var _aim_crouched: bool = false
var _throw_left: float = 0.0
## Set when a soldier watched her step into the hiding spot: it does not hide her then.
var _hide_seen: bool = false
var _tint_tween: Tween

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var stand_shape: CollisionShape2D = $StandShape
@onready var crouch_shape: CollisionShape2D = $CrouchShape
@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_crouch: Marker2D = $MuzzleCrouch


## True while crouched (standing still or walking), when the body is shorter.
func is_crouched() -> bool:
	return state in [State.CROUCH, State.CROUCH_WALK, State.CROUCH_DOWN]


## True while she is in a hiding spot no soldier saw her step into: soldiers cannot see her.
func is_hidden() -> bool:
	return state == State.HIDE and not _hide_seen


## True while nothing can hurt her (right after a hit, or in the middle of a roll).
func is_invulnerable() -> bool:
	return Time.get_ticks_msec() < _invulnerable_until


func _ready() -> void:
	health = max_health
	ammo = max_ammo
	_anim_info = sprite.sprite_frames.get_meta(&"anim_info", {})
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	add_child(GrenadeAim.new())
	_enter(State.IDLE)


func _physics_process(delta: float) -> void:
	var dir: float = _input_axis()
	var on_floor: bool = is_on_floor()
	_coyote = COYOTE_TIME if on_floor else maxf(_coyote - delta, 0.0)
	_jump_buffer = JUMP_BUFFER if _pressed(&"jump") else maxf(_jump_buffer - delta, 0.0)

	_regrab = maxf(_regrab - delta, 0.0)
	_roll_cooldown = maxf(_roll_cooldown - delta, 0.0)
	_buffer_left = maxf(_buffer_left - delta, 0.0)
	if state in [State.PUNCH, State.KICK, State.SHOOT]:
		for action: StringName in BUFFERED_ACTIONS:
			if _pressed(action):
				_buffered = action
				_buffer_left = ATTACK_BUFFER
	var hanging: bool = state in [State.CLIMB, State.LEDGE_HANG, State.LEDGE_CLIMB]
	if not on_floor and not hanging:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	match state:
		State.IDLE, State.RUN, State.LAND:
			_ground_move(dir, RUN_SPEED, delta)
			if _try_ladder(on_floor):
				pass
			elif _try_hide(on_floor):
				pass
			elif not _try_ground_actions(on_floor):
				if not on_floor:
					_enter(State.AIR)
				elif _crouch_held():
					# Moving: straight into the crouch walk; standing still: the lowering animation.
					_enter(State.CROUCH_WALK if dir != 0.0 else State.CROUCH_DOWN)
				elif state != State.LAND or dir != 0.0:
					_enter(State.RUN if dir != 0.0 else State.IDLE)
		State.CROUCH, State.CROUCH_WALK, State.CROUCH_DOWN:
			_ground_move(dir, CROUCH_SPEED, delta)
			if _try_hide(on_floor):
				pass
			elif _pressed(&"roll") and on_floor and _try_roll(dir):
				pass
			elif _pressed(&"grenade") and on_floor and _start_aim(true):
				pass
			elif _pressed(&"shoot"):
				_try_shoot()
			elif not on_floor:
				_enter(State.AIR)
			elif not _crouch_held() and _can_stand():
				if dir != 0.0:
					_enter(State.RUN)
				else:
					_stand_up()
			elif dir != 0.0:
				_enter(State.CROUCH_WALK)
			elif state != State.CROUCH_DOWN:
				_enter(State.CROUCH)
		State.STAND_UP:
			_ground_move(dir, RUN_SPEED, delta)
			if not on_floor:
				_enter(State.AIR)
			elif _crouch_held():
				_crouch_down_from(sprite.frame)
			elif _try_ground_actions(on_floor):
				pass
			elif dir != 0.0:
				_enter(State.RUN)
		State.JUMP_TAKEOFF, State.AIR:
			_ground_move(dir, RUN_SPEED * AIR_CONTROL, delta)
			if velocity.y < 0.0 and not _held(&"jump"):
				velocity.y *= JUMP_CUT
			if state == State.AIR:
				_update_air_frame()
			if _try_ladder(false) or _try_ledge():
				pass
			elif on_floor and velocity.y >= 0.0 and state == State.AIR:
				_enter(State.LAND)
				var amount: float = SQUASH_LAND * clampf(_air_speed / MAX_FALL, 0.3, 1.0)
				squash(Vector2(1.0 + amount, 1.0 - amount))
				Alarm.make_noise(global_position, LAND_NOISE_RADIUS)
			if not on_floor:
				_air_speed = maxf(velocity.y, 0.0)
		State.CLIMB:
			_climb()
		State.LEDGE_HANG:
			velocity = Vector2.ZERO
			if _pressed(&"jump") or _pressed(&"move_up"):
				_enter(State.LEDGE_CLIMB)
			elif _pressed(&"crouch") or _pressed(&"move_down"):
				_regrab = REGRAB_DELAY
				_enter(State.AIR)
		State.LEDGE_CLIMB:
			velocity = Vector2.ZERO
		State.ROLL:
			_roll_left -= delta
			velocity.x = ROLL_SPEED * facing * clampf(_roll_left / ROLL_TIME + 0.35, 0.0, 1.0)
			if not on_floor:
				_enter(State.AIR)
			elif _roll_left <= 0.0:
				_end_roll(dir)
		State.PUNCH, State.KICK, State.SHOOT:
			velocity.x = move_toward(velocity.x, 0.0, ATTACK_FRICTION * delta)
			if _attack_cancellable():
				_cancel_attack(dir, on_floor)
		State.AIM:
			_aim(dir, on_floor, delta)
		State.THROW:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
			_throw_left -= delta
			if not on_floor:
				_enter(State.AIR)
			elif _throw_left <= 0.0:
				_enter(State.CROUCH if _aim_crouched else State.IDLE)
		State.TAKEDOWN:
			_ground_move(0.0, RUN_SPEED, delta)
		State.HIDE:
			_hide(dir, on_floor, delta)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * 0.25 * delta)
		State.DEATH:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	move_and_slide()
	sprite.speed_scale = 1.0
	if state == State.RUN:
		sprite.speed_scale = clampf(absf(velocity.x) / RUN_SPEED, RUN_ANIM_SCALE.x, RUN_ANIM_SCALE.y)


## Squashes (or stretches) the sprite around her feet and springs it back.
func squash(scale_to: Vector2) -> void:
	if _squash_tween:
		_squash_tween.kill()
	sprite.scale = scale_to
	_squash_tween = create_tween()
	_squash_tween.tween_property(sprite, ^"scale", Vector2.ONE, SQUASH_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Past the hit frame of a punch, kick or standing shot, any action or a push cancels it.
func _attack_cancellable() -> bool:
	return CANCEL_FRAME.has(sprite.animation) and sprite.frame >= int(CANCEL_FRAME[sprite.animation])


func _cancel_attack(dir: float, on_floor: bool) -> void:
	if _buffer_left > 0.0:
		var action: StringName = _buffered
		_buffer_left = 0.0
		if action == &"jump":
			_jump_buffer = JUMP_BUFFER
		elif action == &"roll":
			if _try_roll(dir):
				return
		elif action == &"punch":
			_enter(State.PUNCH)
			return
		elif action == &"kick":
			_enter(State.KICK)
			return
		elif action == &"shoot" and _try_shoot():
			return
	if _try_ground_actions(on_floor):
		return
	if dir != 0.0 and on_floor:
		_enter(State.RUN)


# --- Hiding -------------------------------------------------------------------

## Steps into the shadow when up is pressed inside a hiding spot.
func _try_hide(on_floor: bool) -> bool:
	if not on_floor or not _pressed(&"move_up"):
		return false
	for node: Node in get_tree().get_nodes_in_group(&"hiding_spot"):
		var rect: Rect2 = (node as HidingSpot).area()
		if rect.has_point(global_position + Vector2(0.0, -1.0)):
			# A soldier looking at her right now sees where she went.
			_hide_seen = false
			for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
				var soldier: ConcordSoldier = enemy as ConcordSoldier
				if soldier and soldier.is_alive() and soldier.sees_player:
					_hide_seen = true
			global_position.x = rect.get_center().x
			reset_physics_interpolation()
			velocity.x = 0.0
			_enter(State.HIDE)
			return true
	return false


## Keeps still in the shadow; a move, jump, attack or down steps back out. A takedown works
## straight from the niche, on a soldier who just walked past.
func _hide(dir: float, on_floor: bool, delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	var leave: bool = dir != 0.0 or _jump_buffer > 0.0 or _crouch_held()
	for action: StringName in [&"interact", &"punch", &"kick", &"shoot", &"roll", &"grenade"]:
		leave = leave or _pressed(action)
	if not leave:
		return
	_enter(State.IDLE)
	if not _try_ground_actions(on_floor) and dir != 0.0:
		_enter(State.RUN)


## Fades her into the shadow, or back out of it.
func _set_shadowed(shadowed: bool) -> void:
	if _tint_tween:
		_tint_tween.kill()
	_tint_tween = create_tween()
	_tint_tween.tween_property(sprite, ^"modulate", HIDE_TINT if shadowed else Color.WHITE, HIDE_FADE)
	hiding_changed.emit(shadowed)


# --- Ladders and ledges -------------------------------------------------------

## Starts climbing when up is held inside a ladder, or down is held standing on its top.
func _try_ladder(on_floor: bool) -> bool:
	var up: bool = _held(&"move_up")
	var down: bool = on_floor and _held(&"move_down")
	if not (up or down):
		return false
	for node: Node in get_tree().get_nodes_in_group(&"ladder"):
		var rect: Rect2 = _ladder_rect(node as Node2D)
		var probe: Vector2 = global_position + (Vector2(0.0, -100.0) if up else Vector2(0.0, 20.0))
		if rect.has_point(probe) and not (up and global_position.y <= rect.position.y + 1.0):
			_ladder = rect
			global_position.x = rect.get_center().x
			velocity = Vector2.ZERO
			_set_world_collision(false)
			_enter(State.CLIMB)
			reset_physics_interpolation()
			return true
	return false


func _ladder_rect(area: Node2D) -> Rect2:
	var shape_node: CollisionShape2D = area.get_node_or_null(^"Shape") as CollisionShape2D
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return Rect2()
	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	return Rect2(shape_node.global_position - size / 2.0, size)


func _climb() -> void:
	var vertical: float = Input.get_axis(&"move_up", &"move_down") if _accepts_input() else 0.0
	velocity = Vector2(0.0, vertical * CLIMB_SPEED)
	if vertical != 0.0:
		if not sprite.is_playing():
			sprite.play()
	else:
		sprite.pause()
	if _pressed(&"jump"):
		_set_world_collision(true)
		velocity.y = JUMP_VELOCITY * LADDER_JUMP
		_enter(State.AIR)
	elif vertical < 0.0 and global_position.y <= _ladder.position.y:
		global_position.y = _ladder.position.y - 1.0  # step onto the floor at the top
		reset_physics_interpolation()
		velocity = Vector2.ZERO
		_set_world_collision(true)
		_enter(State.IDLE)
	elif vertical > 0.0 and global_position.y >= _ladder.end.y:
		global_position.y = _ladder.end.y - 1.0
		reset_physics_interpolation()
		_set_world_collision(true)
		_enter(State.IDLE)


## Grabs a ledge corner Kaia is facing when her hands pass near it.
func _try_ledge() -> bool:
	if _regrab > 0.0 or not _accepts_input() or velocity.y < -LEDGE_MIN_FALL:
		return false  # only while near the apex or falling, so low ledges are just jumped onto
	var hands: Vector2 = global_position + Vector2(HANG_GAP * facing, -HANG_HEIGHT)
	for node: Node in get_tree().get_nodes_in_group(&"ledge"):
		var corner: Vector2 = (node as Node2D).global_position
		if signf(corner.x - global_position.x) != float(facing):
			continue
		if absf(corner.x - hands.x) <= LEDGE_GRAB.x and absf(corner.y - hands.y) <= LEDGE_GRAB.y:
			var hang: Vector2 = corner + Vector2(-HANG_GAP * facing, HANG_HEIGHT)
			if not _body_fits(hang):
				continue  # ledge too low: hanging would put her feet in the floor
			_ledge = corner
			global_position = hang
			reset_physics_interpolation()
			velocity = Vector2.ZERO
			_enter(State.LEDGE_HANG)
			return true
	return false


func _finish_ledge_climb() -> void:
	global_position = _ledge + Vector2(CLIMB_FORWARD * facing, -1.0)
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	_set_world_collision(true)
	_enter(State.IDLE)


## While climbing, Kaia passes through the world (one-way floors at a ladder's top).
func _set_world_collision(enabled: bool) -> void:
	set_collision_mask_value(1, enabled)


## Returns true when an action (jump, attack, shot) started this frame.
func _try_ground_actions(on_floor: bool) -> bool:
	if _jump_buffer > 0.0 and (on_floor or _coyote > 0.0):
		_jump_buffer = 0.0
		_coyote = 0.0
		velocity.y = JUMP_VELOCITY
		_enter(State.JUMP_TAKEOFF)
		squash(STRETCH_JUMP)
		return true
	if not on_floor:
		return false
	if _pressed(&"roll") and _try_roll(_input_axis()):
		return true
	if _pressed(&"interact"):
		var target: ConcordSoldier = takedown_target()
		if target:
			_start_takedown(target)
			return true
	if _pressed(&"punch"):
		_enter(State.PUNCH)
		return true
	if _pressed(&"kick"):
		_enter(State.KICK)
		return true
	if _pressed(&"shoot"):
		return _try_shoot()
	if _pressed(&"grenade"):
		return _start_aim(false)
	return false


## Rolls the way she is pushing (or facing). Fails during the cooldown.
func _try_roll(dir: float) -> bool:
	if _roll_cooldown > 0.0:
		return false
	if dir != 0.0:
		_set_facing(1 if dir > 0.0 else -1)
	_roll_left = ROLL_TIME
	_invulnerable_until = maxi(_invulnerable_until, Time.get_ticks_msec() + int(ROLL_INVULNERABLE * 1000.0))
	Alarm.make_noise(global_position, ROLL_NOISE_RADIUS)
	_enter(State.ROLL)
	squash(SQUASH_ROLL)
	return true


## Ends a roll standing if there is room, crouched under low geometry.
func _end_roll(dir: float) -> void:
	_roll_cooldown = ROLL_COOLDOWN
	if not _can_stand():
		_enter(State.CROUCH_WALK if dir != 0.0 else State.CROUCH)
	else:
		_enter(State.RUN if dir != 0.0 else State.IDLE)


func _try_shoot() -> bool:
	if ammo <= 0:
		return false
	ammo -= 1
	ammo_changed.emit(ammo)
	var crouched: bool = state == State.CROUCH or state == State.CROUCH_WALK
	var origin: Marker2D = muzzle_crouch if crouched else muzzle
	shot_fired.emit(global_position + Vector2(origin.position.x * facing, origin.position.y), float(facing))
	Alarm.make_noise(global_position, SHOT_NOISE_RADIUS)
	Sfx.play_at(Sfx.PISTOL_SHOT, global_position + Vector2(origin.position.x * facing, origin.position.y))
	_enter(State.SHOOT, &"shoot_crouch" if crouched else &"shoot_stand")
	return true


# --- Grenades -----------------------------------------------------------------

## Starts aiming a grenade (standing or crouched). Fails with none left.
func _start_aim(crouched: bool) -> bool:
	if grenades <= 0:
		return false
	_aim_crouched = crouched
	grenade_charge = 0.0
	Sfx.play_at(GRENADE_PIN, throw_origin(), 1.0, -4.0)
	_enter(State.AIM)
	return true


## While aiming she stands her ground but can turn; the meter fills; releasing throws.
## Jumping, rolling, falling or losing control (radio) puts the grenade away unspent.
func _aim(dir: float, on_floor: bool, delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	if dir != 0.0:
		_set_facing(1 if dir > 0.0 else -1)
	grenade_charge = minf(grenade_charge + delta / GRENADE_CHARGE_TIME, 1.0)
	if not on_floor:
		_enter(State.AIR)
	elif not input_enabled:
		_enter(State.CROUCH if _aim_crouched else State.IDLE)
	elif _jump_buffer > 0.0 or _pressed(&"roll"):
		_enter(State.CROUCH if _aim_crouched else State.IDLE)
		_try_ground_actions(on_floor)
	elif not _held(&"grenade"):
		_throw_grenade()


func _throw_grenade() -> void:
	grenades -= 1
	grenades_changed.emit(grenades)
	grenade_thrown.emit(throw_origin(), throw_velocity())
	Sfx.play_at(GRENADE_THROW, throw_origin(), 1.0, -4.0)
	_throw_left = THROW_TIME
	_enter(State.THROW)


## Where the grenade leaves her hand (global).
func throw_origin() -> Vector2:
	var hand: Vector2 = THROW_HAND_CROUCH if _aim_crouched else THROW_HAND
	return global_position + Vector2(hand.x * facing, hand.y)


## Launch velocity for the current charge and facing.
func throw_velocity(charge: float = grenade_charge) -> Vector2:
	var speed: float = lerpf(THROW_SPEED_MIN, THROW_SPEED_MAX, clampf(charge, 0.0, 1.0))
	return Vector2(cos(THROW_ANGLE) * facing, -sin(THROW_ANGLE)) * speed


func is_aiming() -> bool:
	return state == State.AIM


func add_grenades(amount: int) -> void:
	grenades = mini(grenades + amount, max_grenades)
	grenades_changed.emit(grenades)


func _ground_move(dir: float, speed: float, delta: float) -> void:
	if dir != 0.0:
		_set_facing(1 if dir > 0.0 else -1)
		velocity.x = move_toward(velocity.x, dir * speed, ACCEL * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)


func _update_air_frame() -> void:
	var frame: int = 1
	if velocity.y < -AIR_APEX_SPEED:
		frame = 0
	elif velocity.y > AIR_APEX_SPEED:
		frame = 2
	sprite.frame = frame


## Public: damage from enemies or hazards. from_x is the attacker's x.
func take_damage(amount: int, from_x: float) -> void:
	if state == State.DEATH or Time.get_ticks_msec() < _invulnerable_until:
		return
	_invulnerable_until = Time.get_ticks_msec() + int(HURT_INVULNERABLE * 1000.0)
	health = maxi(health - amount, 0)
	health_changed.emit(health)
	var push: float = signf(global_position.x - from_x)
	if push == 0.0:
		push = -float(facing)
	_set_facing(-int(push))
	velocity = Vector2(HURT_KNOCKBACK.x * push, HURT_KNOCKBACK.y)
	_set_world_collision(true)
	InputDevice.rumble(0.4, 0.8 if health == 0 else 0.5, 0.25)
	if health == 0:
		_enter(State.DEATH)
		died.emit()
	else:
		_enter(State.HURT)


## The soldier Kaia can silently take down right now, or null.
func takedown_target() -> ConcordSoldier:
	if not is_on_floor() or state in [State.DEATH, State.HURT, State.TAKEDOWN]:
		return null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var soldier: ConcordSoldier = node as ConcordSoldier
		if soldier and soldier.can_be_taken_down_by(self):
			return soldier
	return null


func _start_takedown(target: ConcordSoldier) -> void:
	var side: float = signf(global_position.x - target.global_position.x)
	global_position.x = target.global_position.x + side * TAKEDOWN_GAP
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	_set_facing(-int(side))
	target.knock_out()
	_enter(State.TAKEDOWN)


func _on_frame_changed() -> void:
	if state == State.PUNCH and sprite.frame == PUNCH_ACTIVE_FRAME:
		_melee_hit(PUNCH_DAMAGE)
	elif state == State.KICK and sprite.frame == KICK_ACTIVE_FRAME:
		_melee_hit(KICK_DAMAGE)


func _melee_hit(damage: int) -> void:
	var shape := RectangleShape2D.new()
	shape.size = MELEE_BOX.size
	var center: Vector2 = MELEE_BOX.get_center()
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, global_position + Vector2(center.x * facing, center.y))
	params.collision_mask = 4  # enemies
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(params, 8):
		# Targets that tell melee from gunfire (the Hauler's core) get their own call.
		if hit["collider"].has_method(&"take_melee_hit"):
			hit["collider"].take_melee_hit(damage, global_position.x)
		elif hit["collider"].has_method(&"take_damage"):
			hit["collider"].take_damage(damage, global_position.x)


func heal(amount: int) -> void:
	if state == State.DEATH:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health)


func add_ammo(amount: int) -> void:
	ammo = mini(ammo + amount, max_ammo)
	ammo_changed.emit(ammo)


## Plays crouch_down backwards: the same frames read as standing up.
func _stand_up() -> void:
	var from: int = sprite.frame if state == State.CROUCH_DOWN else -1
	_enter(State.STAND_UP)
	sprite.play_backwards(&"crouch_down")
	if from >= 0:
		sprite.frame = from  # reverse from wherever the lowering got to
	_apply_offset()


## Lowers again from a frame of crouch_down (used when crouch is pressed mid stand-up).
func _crouch_down_from(frame: int) -> void:
	_enter(State.CROUCH_DOWN)
	sprite.frame = frame


func _enter(new_state: State, anim_override: StringName = &"") -> void:
	var previous: State = state
	state = new_state
	if (new_state == State.HIDE) != (previous == State.HIDE):
		_set_shadowed(new_state == State.HIDE)
	var crouched: bool = new_state in [State.CROUCH, State.CROUCH_WALK, State.CROUCH_DOWN, State.ROLL] \
		or (new_state == State.SHOOT and anim_override == &"shoot_crouch") \
		or (new_state in [State.AIM, State.THROW] and _aim_crouched)
	stand_shape.set_deferred(&"disabled", crouched)
	crouch_shape.set_deferred(&"disabled", not crouched)
	# Chained attacks restart their animation; other repeats keep playing.
	if new_state == previous and anim_override == &"" and sprite.is_playing() \
			and not new_state in [State.PUNCH, State.KICK]:
		return
	if new_state in [State.AIM, State.THROW] and anim_override == &"":
		_play_grenade_anim(new_state)
		return
	var anim: StringName = anim_override
	if anim == &"":
		anim = _anim_for(new_state)
	play_animation(anim)
	if new_state == State.AIR:
		sprite.pause()


## The throw sheets: aim pulls the pin and stops on the wind-up while the meter fills,
## then the throw swings through. Crouched aims use the crouch versions.
func _play_grenade_anim(s: State) -> void:
	if _aim_crouched:
		play_animation(AIM_CROUCH_ANIM if s == State.AIM else THROW_CROUCH_ANIM)
	else:
		play_animation(AIM_ANIM if s == State.AIM else THROW_ANIM)


func _anim_for(s: State) -> StringName:
	match s:
		State.IDLE: return &"idle"
		State.RUN: return &"run"
		State.JUMP_TAKEOFF: return &"jump_takeoff"
		State.AIR: return &"jump_air"
		State.LAND: return &"land"
		State.CROUCH: return &"crouch_idle"
		State.CROUCH_WALK: return &"crouch_walk"
		State.CROUCH_DOWN, State.STAND_UP: return &"crouch_down"
		State.PUNCH: return &"punch"
		State.KICK: return &"kick"
		State.HURT: return &"hurt"
		State.DEATH: return &"death"
		State.TAKEDOWN: return &"takedown"
		State.CLIMB: return &"ladder_climb"
		State.LEDGE_HANG: return &"ledge_hang"
		State.LEDGE_CLIMB: return &"ledge_climb"
		State.ROLL: return &"roll"
	return &"idle"


## Plays an animation and applies its pivot offset for the current facing.
func play_animation(anim: StringName, from_frame: int = 0) -> void:
	sprite.play(anim)
	sprite.frame = from_frame
	_apply_offset()


func _set_facing(value: int) -> void:
	if value == facing:
		return
	facing = value
	_apply_offset()


func _apply_offset() -> void:
	sprite.flip_h = facing < 0 and not sprite.animation in NO_FLIP_ANIMS
	var info: Dictionary = _anim_info.get(sprite.animation, {})
	if info.is_empty():
		return
	var offset: Vector2 = info["offset"]
	if sprite.flip_h:
		# Mirror around the origin: the pivot column p of a cell of width w moves to w - p.
		offset.x = -float(info["width"]) - offset.x
	sprite.offset = offset


func _on_animation_finished() -> void:
	match state:
		State.JUMP_TAKEOFF:
			_enter(State.AIR)
		State.LAND, State.PUNCH, State.KICK, State.HURT, State.TAKEDOWN:
			_enter(State.IDLE)
		State.SHOOT:
			_enter(State.CROUCH if sprite.animation == &"shoot_crouch" else State.IDLE)
		State.LEDGE_CLIMB:
			_finish_ledge_climb()
		State.CROUCH_DOWN:
			_enter(State.CROUCH)
		State.STAND_UP:
			_enter(State.IDLE)


func _can_stand() -> bool:
	# Stand only if the standing shape would not hit a ceiling.
	return _body_fits(global_position)


## True if the standing shape placed with its feet at `feet` touches no world geometry.
func _body_fits(feet: Vector2) -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = stand_shape.shape
	params.transform = Transform2D(0.0, feet + stand_shape.position)
	params.collision_mask = 1
	params.exclude = [get_rid()]
	# Shape queries ignore one-way collision, but a one-way platform is never a ceiling:
	# Kaia stands up through it like she jumps through it.
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(params, 8):
		var body := hit.collider as CollisionObject2D
		if body == null or not body.is_shape_owner_one_way_collision_enabled(
				body.shape_find_owner(hit.shape)):
			return false
	return true


func _input_axis() -> float:
	return Input.get_axis(&"move_left", &"move_right") if _accepts_input() else 0.0


## Crouch button, or down on the d-pad / left stick (keyboard down arrow and S too).
func _crouch_held() -> bool:
	return _held(&"crouch") or _held(&"move_down")


func _pressed(action: StringName) -> bool:
	return _accepts_input() and Input.is_action_just_pressed(action)


func _held(action: StringName) -> bool:
	return _accepts_input() and Input.is_action_pressed(action)


func _accepts_input() -> bool:
	return input_enabled and state != State.DEATH
