class_name Kaia
extends CharacterBody2D
## Player controller: movement, jump, crouch, melee, pistol, hurt and death.
## The node origin is Kaia's feet. The sprite uses SpriteFrames built by
## tools/build_spriteframes.gd (centered = false, per-animation offset in metadata).

signal ammo_changed(ammo: int)
signal health_changed(health: int)
signal shot_fired(origin: Vector2, direction: float)
signal died

enum State { IDLE, RUN, JUMP_TAKEOFF, AIR, LAND, CROUCH, CROUCH_WALK, PUNCH, KICK, SHOOT, HURT, DEATH, TAKEDOWN }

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
const MELEE_ACTIVE_FRAME: int = 1
## Gunshots are loud: soldiers within this radius come to look.
const SHOT_NOISE_RADIUS: float = 1100.0
## Takedown: where Kaia stands relative to the soldier (behind him).
const TAKEDOWN_GAP: float = 70.0
## Back/front views: mirroring them would move the mechanical arm to the wrong side.
const NO_FLIP_ANIMS: Array[StringName] = [&"ladder_climb", &"wall_hold"]
## jump_air frames: rising, apex, falling.
const AIR_APEX_SPEED: float = 300.0

@export var max_health: int = 5
@export var max_ammo: int = 12
@export var input_enabled: bool = true

var state: State = State.IDLE
var facing: int = 1  # 1 = right, -1 = left
var health: int = 5
var ammo: int = 12

var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _anim_info: Dictionary = {}

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var stand_shape: CollisionShape2D = $StandShape
@onready var crouch_shape: CollisionShape2D = $CrouchShape
@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_crouch: Marker2D = $MuzzleCrouch



## True while crouched (standing still or walking), when the body is shorter.
func is_crouched() -> bool:
	return state == State.CROUCH or state == State.CROUCH_WALK

func _ready() -> void:
	health = max_health
	ammo = max_ammo
	_anim_info = sprite.sprite_frames.get_meta(&"anim_info", {})
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	_enter(State.IDLE)


func _physics_process(delta: float) -> void:
	var dir: float = _input_axis()
	var on_floor: bool = is_on_floor()
	_coyote = COYOTE_TIME if on_floor else maxf(_coyote - delta, 0.0)
	_jump_buffer = JUMP_BUFFER if _pressed(&"jump") else maxf(_jump_buffer - delta, 0.0)

	if not on_floor:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

	match state:
		State.IDLE, State.RUN, State.LAND:
			_ground_move(dir, RUN_SPEED, delta)
			if not _try_ground_actions(on_floor):
				if not on_floor:
					_enter(State.AIR)
				elif _crouch_held():
					_enter(State.CROUCH)
				elif state != State.LAND or dir != 0.0:
					_enter(State.RUN if dir != 0.0 else State.IDLE)
		State.CROUCH, State.CROUCH_WALK:
			_ground_move(dir, CROUCH_SPEED, delta)
			if _pressed(&"shoot"):
				_try_shoot()
			elif not on_floor:
				_enter(State.AIR)
			elif not _crouch_held() and _can_stand():
				_enter(State.RUN if dir != 0.0 else State.IDLE)
			else:
				_enter(State.CROUCH_WALK if dir != 0.0 else State.CROUCH)
		State.JUMP_TAKEOFF, State.AIR:
			_ground_move(dir, RUN_SPEED * AIR_CONTROL, delta)
			if velocity.y < 0.0 and not _held(&"jump"):
				velocity.y *= JUMP_CUT
			if state == State.AIR:
				_update_air_frame()
			if on_floor and velocity.y >= 0.0 and state == State.AIR:
				_enter(State.LAND)
		State.PUNCH, State.KICK, State.SHOOT, State.TAKEDOWN:
			_ground_move(0.0, RUN_SPEED, delta)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * 0.25 * delta)
		State.DEATH:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	move_and_slide()


## Returns true when an action (jump, attack, shot) started this frame.
func _try_ground_actions(on_floor: bool) -> bool:
	if _jump_buffer > 0.0 and (on_floor or _coyote > 0.0):
		_jump_buffer = 0.0
		_coyote = 0.0
		velocity.y = JUMP_VELOCITY
		_enter(State.JUMP_TAKEOFF)
		return true
	if not on_floor:
		return false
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
	return false


func _try_shoot() -> bool:
	if ammo <= 0:
		return false
	ammo -= 1
	ammo_changed.emit(ammo)
	var crouched: bool = state == State.CROUCH or state == State.CROUCH_WALK
	var origin: Marker2D = muzzle_crouch if crouched else muzzle
	shot_fired.emit(global_position + Vector2(origin.position.x * facing, origin.position.y), float(facing))
	Alarm.make_noise(global_position, SHOT_NOISE_RADIUS)
	_enter(State.SHOOT, &"shoot_crouch" if crouched else &"shoot_stand")
	return true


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
	if state == State.DEATH:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health)
	var push: float = signf(global_position.x - from_x)
	if push == 0.0:
		push = -float(facing)
	_set_facing(-int(push))
	velocity = Vector2(HURT_KNOCKBACK.x * push, HURT_KNOCKBACK.y)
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
	velocity = Vector2.ZERO
	_set_facing(-int(side))
	target.knock_out()
	_enter(State.TAKEDOWN)


func _on_frame_changed() -> void:
	if sprite.frame != MELEE_ACTIVE_FRAME:
		return
	if state == State.PUNCH:
		_melee_hit(PUNCH_DAMAGE)
	elif state == State.KICK:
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
		if hit["collider"].has_method(&"take_damage"):
			hit["collider"].take_damage(damage, global_position.x)


func add_ammo(amount: int) -> void:
	ammo = mini(ammo + amount, max_ammo)
	ammo_changed.emit(ammo)


func _enter(new_state: State, anim_override: StringName = &"") -> void:
	var previous: State = state
	state = new_state
	var crouched: bool = new_state in [State.CROUCH, State.CROUCH_WALK] \
		or (new_state == State.SHOOT and anim_override == &"shoot_crouch")
	stand_shape.set_deferred(&"disabled", crouched)
	crouch_shape.set_deferred(&"disabled", not crouched)
	if new_state == previous and anim_override == &"" and sprite.is_playing():
		return
	var anim: StringName = anim_override
	if anim == &"":
		anim = _anim_for(new_state)
	play_animation(anim)
	if new_state == State.AIR:
		sprite.pause()


func _anim_for(s: State) -> StringName:
	match s:
		State.IDLE: return &"idle"
		State.RUN: return &"run"
		State.JUMP_TAKEOFF: return &"jump_takeoff"
		State.AIR: return &"jump_air"
		State.LAND: return &"land"
		State.CROUCH: return &"crouch_idle"
		State.CROUCH_WALK: return &"crouch_walk"
		State.PUNCH: return &"punch"
		State.KICK: return &"kick"
		State.HURT: return &"hurt"
		State.DEATH: return &"death"
		State.TAKEDOWN: return &"takedown"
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


func _can_stand() -> bool:
	# Stand only if the standing shape would not hit a ceiling.
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = stand_shape.shape
	params.transform = global_transform * stand_shape.transform
	params.collision_mask = collision_mask
	params.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()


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
