class_name ConcordSoldier
extends CharacterBody2D
## Concord soldier: patrol -> suspicious -> combat -> (alarm) -> search -> return.
##
## Stealth rules (CLAUDE.md): if he sees Kaia he enters combat and, unless taken down
## within ALARM_DELAY seconds, raises the alarm (reinforcements). Breaking line of sight
## makes him search the last known position, then go back to patrol. Kaia can take him
## down silently from behind while he is not in combat.
##
## He also hears: Kaia running or landing close by makes him turn and look, gunshots send
## him to search. Entering combat (and every shot he fires) calls the soldiers nearby.
## Finding a downed comrade puts him on edge for good and sends him and his neighbours
## to search the body.
##
## Once he is fighting or searching he does not give up easily: he feels Kaia close by
## even behind him, chases where she was running to, strikes with the rifle butt when
## she gets in his face, and after a fight he searches longer over a widening area.
##
## The node origin is the soldier's feet. Until his art exists he is drawn as a
## placeholder (see _draw); with sprite_frames set, the AnimatedSprite2D is used.

signal state_changed(state: State)
signal died

enum State { PATROL, SUSPICIOUS, COMBAT, SEARCH, RETURN, HURT, DEAD, KNOCKED_OUT, MELEE }

const WALK_SPEED: float = 150.0
# Behaviours set the speed they want; the body eases into it (start, stop and turn have weight).
const ACCEL: float = 1300.0
const DECEL: float = 2200.0
const CHASE_SPEED: float = 260.0
const GRAVITY: float = 3000.0
const PATROL_PAUSE: float = 1.5
## Vision
const VIEW_RANGE: float = 760.0
const VIEW_HALF_ANGLE: float = deg_to_rad(32.0)
const EYE: Vector2 = Vector2(0.0, -220.0)
const DETECT_RATE_NEAR: float = 4.0  # suspicion per second at point blank (0.25 s)
const DETECT_RATE_FAR: float = 1.2  # at max range (~0.8 s)
const SUSPICION_DECAY: float = 0.6
const SUSPICIOUS_AT: float = 0.15
## Combat
const ALARM_DELAY: float = 5.0
const LOSE_SIGHT_TIME: float = 2.5
## When he loses her he runs on this far in the direction she was heading.
const CHASE_LEAD: float = 320.0
## Combat footwork: he starts closing in only when she is this much past his
## preferred distance, and stops this much inside it, so he does not stutter.
const ADVANCE_MARGIN: float = 90.0
const STOP_MARGIN: float = 40.0
## Walk animations play faster when he moves faster than they were drawn for.
const WALK_ANIM_SPEED: Dictionary = {&"patrol": WALK_SPEED, &"search": 130.0}
## He must stand still this long before the walk animation gives way to a standing one.
const STILL_ANIM_DELAY: float = 0.2
## Standing and walking poses stay on screen at least this long, so one-frame
## flashes between them do not read as glitches.
const POSE_HOLD: float = 0.18
const POSES: Array[StringName] = [&"idle", &"alert", &"patrol", &"search"]
## Kaia must be this far to one side before he turns to face her.
const TURN_DEADZONE: float = 30.0
## In combat or search he notices Kaia this close in any direction (not through walls).
const AWARE_RADIUS: float = 380.0
const AWARE_RADIUS_CROUCHED: float = 220.0
## Rifle-butt strike: Kaia this close in front of him (x, y).
const MELEE_RANGE: Vector2 = Vector2(170.0, 90.0)
const MELEE_WINDUP: float = 0.22
const MELEE_RECOVER: float = 0.45
const MELEE_COOLDOWN: float = 0.9
const MELEE_DAMAGE: int = 1
const MELEE_LUNGE: float = 34.0  # sprite pushed forward during the strike (no strike art yet)
const AIM_TIME: float = 0.35
const AIM_TIME_ALARM: float = 0.25
const BURST: int = 3
const BURST_GAP: float = 0.14
const BURST_SPREAD: float = 0.05  # slope jitter, so a burst rarely lands every round
const SHOT_COOLDOWN: float = 1.2
const PREFERRED_DISTANCE: Vector2 = Vector2(0.0, 560.0)  # min, max distance to Kaia (never backs off)
## The longer the fight, the closer he pushes: max distance shrinks to this over CLOSE_IN_TIME.
const CLOSE_IN_DISTANCE: float = 330.0
const CLOSE_IN_TIME: float = 4.0
const AIM_HEIGHT: float = 140.0
const AIM_HEIGHT_CROUCH: float = 85.0
const MAX_AIM_SLOPE: float = 0.35
const MUZZLE: Vector2 = Vector2(108.0, -212.0)  # rifle tip in the shoot frames (feet pivot)
const BULLET_DAMAGE: int = 1
const SHOOT_ANIM_TIME: float = 0.33  # 4 frames at 12 fps
## Search
const SEARCH_TIME: float = 9.0
## After losing her in a fight he keeps at it longer, each sweep wider than the last.
const SEARCH_TIME_AFTER_COMBAT: float = 18.0
const SWEEP_GROWTH: float = 0.6
const BODY_SEARCH_TIME: float = 12.0
const LOOK_AROUND_INTERVAL: float = 1.2
## Once at the last known position he sweeps this far to each side.
const SEARCH_SWEEP: float = 240.0
const HURT_TIME: float = 0.3
const HEARING_RADIUS_SCALE: float = 1.0
## Hearing Kaia: running feet within this distance (crouch-walking is silent).
const STEP_HEAR_RADIUS: float = 340.0
## Noises smaller than this make him turn and look; louder ones send him to search.
const LOUD_NOISE: float = 600.0
## Soldiers within this distance come when he starts a fight or fires.
const CALL_RADIUS: float = 1100.0
const SHOT_CALL_RADIUS: float = 900.0
const BODY_CHECK_INTERVAL: float = 0.2
## Takedown: Kaia must be behind him, this close.
const TAKEDOWN_RANGE: Vector2 = Vector2(120.0, 40.0)

const BULLET_SCRIPT: Script = preload("res://scripts/player/bullet.gd")

@export var max_health: int = 3
## Patrol range relative to the spawn point (x only). Equal values = guard in place.
@export var patrol_left: float = -250.0
@export var patrol_right: float = 250.0
@export var start_facing: int = 1
@export var sprite_frames: SpriteFrames

var state: State = State.PATROL
var facing: int = 1
var health: int = 3
var suspicion: float = 0.0
var combat_time: float = 0.0
var last_known: Vector2 = Vector2.ZERO
var is_reinforcement: bool = false
var sees_player: bool = false

var _home_x: float = 0.0
var _patrol_target: float = 0.0
var _timer: float = 0.0
var _unseen_time: float = 0.0
var _aim: float = 0.0
var _cooldown: float = 0.0
var _look_timer: float = 0.0
var _shoot_anim: float = 0.0
var _anim_info: Dictionary = {}
var _burst_left: int = 0
var _advancing: bool = false
var _still_time: float = 0.0
var _pose_time: float = 0.0
## Set after he finds a body or takes a hit: he stays quicker to spot Kaia.
var _alerted: bool = false
var _body_check: float = 0.0
var _sweep_dir: int = 1
var _sweep_center: float = 0.0
var _reached_search_spot: bool = false
var _sweeps: int = 0
var _heading: float = 0.0  # Kaia's run direction when last seen
var _melee_cooldown: float = 0.0
var _melee_hit_done: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shape: CollisionShape2D = $Shape


func _ready() -> void:
	add_to_group(&"enemies")
	health = max_health
	facing = start_facing
	_home_x = global_position.x
	_patrol_target = _home_x + (patrol_right if facing > 0 else patrol_left)
	sprite.visible = sprite_frames != null
	if sprite_frames:
		sprite.sprite_frames = sprite_frames
		_anim_info = sprite_frames.get_meta(&"anim_info", {})
	Alarm.raised.connect(_on_alarm_raised)
	Alarm.noise_made.connect(_on_noise)
	_enter(State.PATROL)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	var player: Kaia = _player()
	sees_player = player != null and (_can_see(player) or _feels(player))
	if sees_player:
		last_known = player.global_position
		if absf(player.velocity.x) > 40.0:
			_heading = signf(player.velocity.x)
	_melee_cooldown = maxf(_melee_cooldown - delta, 0.0)
	_update_suspicion(player, delta)
	_listen(player)
	_look_for_bodies(delta)
	var previous_vx: float = velocity.x

	match state:
		State.PATROL:
			_patrol(delta)
		State.SUSPICIOUS:
			velocity.x = 0.0
			if sees_player:
				_set_facing(player.global_position.x)
			if suspicion <= 0.0:
				_enter(State.PATROL)
		State.COMBAT:
			_combat(player, delta)
		State.SEARCH:
			_search(delta)
		State.RETURN:
			if _walk_to(clampf(global_position.x, _home_x + patrol_left, _home_x + patrol_right), WALK_SPEED):
				_enter(State.PATROL)
		State.MELEE:
			_melee(player, delta)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_enter(State.COMBAT)
		State.DEAD, State.KNOCKED_OUT:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
	if not state in [State.HURT, State.DEAD, State.KNOCKED_OUT]:
		var speeding_up: bool = previous_vx == 0.0 or (signf(velocity.x) == signf(previous_vx)
				and absf(velocity.x) > absf(previous_vx))
		velocity.x = move_toward(previous_vx, velocity.x, (ACCEL if speeding_up else DECEL) * delta)

	move_and_slide()
	_shoot_anim = maxf(_shoot_anim - delta, 0.0)
	_still_time = 0.0 if absf(velocity.x) > 10.0 else _still_time + delta
	_pose_time += delta
	_update_sprite()
	queue_redraw()


# --- Perception ---------------------------------------------------------------

func _update_suspicion(player: Kaia, delta: float) -> void:
	if not is_alive():
		return
	if sees_player:
		var dist: float = global_position.distance_to(player.global_position)
		var rate: float = lerpf(DETECT_RATE_NEAR, DETECT_RATE_FAR, clampf(dist / VIEW_RANGE, 0.0, 1.0))
		if state == State.SEARCH or Alarm.active or _alerted:
			rate *= 2.0
		suspicion = minf(suspicion + rate * delta, 1.0)
	elif state != State.COMBAT and state != State.MELEE:
		suspicion = maxf(suspicion - SUSPICION_DECAY * delta, 0.0)

	if state in [State.PATROL, State.SUSPICIOUS, State.SEARCH, State.RETURN]:
		if suspicion >= 1.0:
			_enter(State.COMBAT)
		elif suspicion >= SUSPICIOUS_AT and state in [State.PATROL, State.RETURN]:
			_enter(State.SUSPICIOUS)


## Cone check plus line of sight against the world (layer 1), to Kaia's chest or head.
## Kaia hidden in a dark niche is not seen, even right in front of him.
func _can_see(player: Kaia) -> bool:
	if not is_alive() or player.state == Kaia.State.DEATH or player.is_hidden():
		return false
	for target: Vector2 in _body_points(player):
		if _sees_point(target):
			return true
	return false


## Head, chest and legs: any of them in plain view gives her away (her head
## pokes out of a hatch before the rest of her does).
func _body_points(player: Kaia) -> Array[Vector2]:
	var head: float = 120.0 if player.is_crouched() else 225.0
	var p: Vector2 = player.global_position
	return [p + Vector2(0.0, -head), p + Vector2(0.0, -150.0), p + Vector2(0.0, -40.0)]


## Inside the view cone and not behind world geometry.
func _sees_point(target: Vector2) -> bool:
	var eye: Vector2 = global_position + EYE
	var to: Vector2 = target - eye
	if to.length() > VIEW_RANGE or to.x * facing <= 0.0:
		return false
	if absf(atan2(to.y, absf(to.x))) > VIEW_HALF_ANGLE:
		return false
	var query := PhysicsRayQueryParameters2D.create(eye, target, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## On alert, Kaia close by is noticed in any direction: he turns to her.
func _feels(player: Kaia) -> bool:
	if not is_alive() or player.state == Kaia.State.DEATH or player.is_hidden():
		return false
	if not (state in [State.COMBAT, State.SEARCH, State.MELEE]):
		return false
	var radius: float = AWARE_RADIUS_CROUCHED if player.is_crouched() else AWARE_RADIUS
	if global_position.distance_to(player.global_position) > radius:
		return false
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var in_view: bool = false
	for target: Vector2 in _body_points(player):
		if space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + EYE, target, 1)).is_empty():
			in_view = true
			break
	if not in_view:
		return false
	if state != State.MELEE:
		_set_facing(player.global_position.x)
	return true


## Running feet behind him: turn and look.
func _listen(player: Kaia) -> void:
	if player == null or sees_player or not is_alive():
		return
	if not state in [State.PATROL, State.SUSPICIOUS, State.RETURN, State.SEARCH]:
		return
	if player.state == Kaia.State.RUN and player.is_on_floor() \
			and global_position.distance_to(player.global_position) <= STEP_HEAR_RADIUS:
		_hear(player.global_position)


func _hear(position: Vector2) -> void:
	_set_facing(position.x)
	last_known = position
	suspicion = maxf(suspicion, SUSPICIOUS_AT + 0.25)
	if state in [State.PATROL, State.RETURN]:
		_enter(State.SUSPICIOUS)


## A comrade down where he can see it: search there and call the others.
func _look_for_bodies(delta: float) -> void:
	if not state in [State.PATROL, State.SUSPICIOUS, State.RETURN, State.SEARCH]:
		return
	_body_check -= delta
	if _body_check > 0.0:
		return
	_body_check = BODY_CHECK_INTERVAL
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other: ConcordSoldier = node as ConcordSoldier
		if other == null or other == self or other.is_alive() or other.has_meta(&"discovered"):
			continue
		if _sees_point(other.global_position + Vector2(0.0, -40.0)):
			other.set_meta(&"discovered", true)
			_alerted = true
			start_search(other.global_position)
			_timer = BODY_SEARCH_TIME
			Alarm.make_noise(global_position, CALL_RADIUS, other.global_position)
			return


# --- Behaviours ---------------------------------------------------------------

func _patrol(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		velocity.x = 0.0
		if _timer <= 0.0:
			var at_right: bool = _patrol_target >= _home_x + patrol_right - 1.0
			_patrol_target = _home_x + (patrol_left if at_right else patrol_right)
		return
	if patrol_left == patrol_right:
		velocity.x = 0.0
		return
	if _walk_to(_patrol_target, WALK_SPEED) or not _floor_ahead():
		_timer = PATROL_PAUSE
		if not _floor_ahead():
			_patrol_target = global_position.x


func _combat(player: Kaia, delta: float) -> void:
	combat_time += delta
	if combat_time >= ALARM_DELAY and not Alarm.active:
		Alarm.raise(last_known)
	if sees_player:
		_unseen_time = 0.0
		Alarm.report_sighting(last_known)
		_set_facing(player.global_position.x)
		var d: Vector2 = player.global_position - global_position
		if _melee_cooldown <= 0.0 and absf(d.x) <= MELEE_RANGE.x and absf(d.y) <= MELEE_RANGE.y:
			_enter(State.MELEE)
			return
		var dist: float = absf(player.global_position.x - global_position.x)
		var max_dist: float = lerpf(PREFERRED_DISTANCE.y, CLOSE_IN_DISTANCE, clampf(combat_time / CLOSE_IN_TIME, 0.0, 1.0))
		if dist > max_dist + ADVANCE_MARGIN:
			_advancing = true
		elif dist < max_dist - STOP_MARGIN:
			_advancing = false
		var firing: bool = _burst_left > 0 or _shoot_anim > 0.0 or _aim > 0.0
		var move: float = float(facing) if _advancing and not firing else 0.0
		velocity.x = move * CHASE_SPEED if (move == 0.0 or _floor_ahead(int(signf(move)))) else 0.0
		_cooldown -= delta
		if _cooldown <= 0.0:
			_aim += delta
			if _burst_left > 0 or _aim >= (AIM_TIME_ALARM if Alarm.active else AIM_TIME):
				_fire()
	else:
		_aim = 0.0
		_burst_left = 0
		_unseen_time += delta
		# Run on to where she was heading, not just where she was.
		var guess: float = last_known.x + _heading * CHASE_LEAD
		if not _floor_ahead(int(signf(guess - global_position.x))) or _walk_to(guess, CHASE_SPEED):
			velocity.x = 0.0
		if _unseen_time >= LOSE_SIGHT_TIME:
			start_search(Vector2(guess, last_known.y))
			_timer = SEARCH_TIME_AFTER_COMBAT


func _search(delta: float) -> void:
	_timer -= delta
	var speed: float = CHASE_SPEED if Alarm.active else WALK_SPEED
	if not _reached_search_spot and absf(last_known.x - global_position.x) > 20.0 \
			and _floor_ahead(int(signf(last_known.x - global_position.x))):
		_walk_to(last_known.x, speed)
		return
	if not _reached_search_spot:
		_reached_search_spot = true
		_sweeps = 0
		_sweep_center = global_position.x
		_look_timer = LOOK_AROUND_INTERVAL
		velocity.x = 0.0
	# Look around a moment, then sweep to one side, look again, sweep to the other.
	if _look_timer > 0.0:
		velocity.x = 0.0
		_look_timer -= delta
		if _look_timer <= LOOK_AROUND_INTERVAL * 0.5 and _look_timer + delta > LOOK_AROUND_INTERVAL * 0.5:
			facing = -facing
		return
	var reach: float = SEARCH_SWEEP * (1.0 + SWEEP_GROWTH * _sweeps)
	var goal: float = _sweep_center + reach * _sweep_dir
	if _walk_to(goal, speed if _alerted else WALK_SPEED) or not _floor_ahead(_sweep_dir):
		velocity.x = 0.0
		_sweep_dir = -_sweep_dir
		_sweeps += 1
		_look_timer = LOOK_AROUND_INTERVAL
	if _timer <= 0.0:
		if Alarm.active:
			_timer = SEARCH_TIME  # keep searching while the alarm is on
		else:
			suspicion = 0.0
			_enter(State.RETURN)


## Rifle-butt strike: wind up, hit if she is still in front of him, recover.
func _melee(player: Kaia, delta: float) -> void:
	velocity.x = 0.0
	_timer -= delta
	if not _melee_hit_done and _timer <= MELEE_RECOVER:
		_melee_hit_done = true
		if player and player.state != Kaia.State.DEATH:
			var d: Vector2 = player.global_position - global_position
			if d.x * facing > -20.0 and absf(d.x) <= MELEE_RANGE.x + 30.0 and absf(d.y) <= MELEE_RANGE.y:
				player.take_damage(MELEE_DAMAGE, global_position.x)
	if _timer <= 0.0:
		_melee_cooldown = MELEE_COOLDOWN
		_enter(State.COMBAT)


## Public: go look at a position (alarm, noise, reinforcements).
func start_search(position: Vector2) -> void:
	if not is_alive():
		return
	last_known = position
	_reached_search_spot = false
	if state == State.SEARCH:
		_timer = maxf(_timer, SEARCH_TIME)
	_enter(State.SEARCH)


func _fire() -> void:
	_aim = 0.0
	if _burst_left <= 0:
		_burst_left = BURST
	_burst_left -= 1
	_cooldown = BURST_GAP if _burst_left > 0 else SHOT_COOLDOWN
	_shoot_anim = SHOOT_ANIM_TIME
	if sprite_frames:
		sprite.play(&"shoot")
	var bullet: Node2D = BULLET_SCRIPT.new()
	bullet.direction = float(facing)
	bullet.collision_mask = 1 | 2
	bullet.damage = BULLET_DAMAGE
	bullet.color = Color(1.0, 0.35, 0.3)
	bullet.style = &"enemy"
	var muzzle: Vector2 = global_position + Vector2(MUZZLE.x * facing, MUZZLE.y)
	var player: Kaia = _player()
	if player:
		# Aim at Kaia's torso (standing or crouched), within a small cone.
		var target: Vector2 = player.global_position + Vector2(0.0, -AIM_HEIGHT_CROUCH if player.is_crouched() else -AIM_HEIGHT)
		var dx: float = absf(target.x - muzzle.x)
		if dx > 1.0:
			var spread: float = randf_range(-BURST_SPREAD, BURST_SPREAD)
			bullet.slope = clampf((target.y - muzzle.y) / dx + spread, -MAX_AIM_SLOPE, MAX_AIM_SLOPE)
	get_parent().add_child(bullet)
	bullet.global_position = muzzle
	Sfx.play_at(Sfx.PISTOL_SHOT, muzzle, 0.85, -3.0)  # a little deeper than Kaia's pistol
	Alarm.make_noise(global_position, SHOT_CALL_RADIUS, last_known)
	bullet.fired_from = global_position + Vector2(0.0, MUZZLE.y)


# --- Damage and takedown ------------------------------------------------------

func take_damage(amount: int, from_x: float) -> void:
	if not is_alive():
		return
	health = maxi(health - amount, 0)
	_set_facing(from_x)
	var player: Kaia = _player()
	if player:
		last_known = player.global_position
	suspicion = 1.0
	_alerted = true
	if health == 0:
		_die(State.DEAD)
	else:
		velocity.x = -220.0 * facing
		_timer = HURT_TIME
		_enter(State.HURT)


## Kaia behind him, close, and he is not fighting her.
func can_be_taken_down_by(player: Kaia) -> bool:
	if not is_alive() or state in [State.COMBAT, State.HURT, State.MELEE]:
		return false
	var d: Vector2 = player.global_position - global_position
	return d.x * facing < 0.0 and absf(d.x) <= TAKEDOWN_RANGE.x and absf(d.y) <= TAKEDOWN_RANGE.y


func knock_out() -> void:
	if is_alive():
		_die(State.KNOCKED_OUT)


func is_alive() -> bool:
	return state != State.DEAD and state != State.KNOCKED_OUT


func _die(final_state: State) -> void:
	_enter(final_state)
	collision_layer = 0
	died.emit()


# --- Helpers ------------------------------------------------------------------

func _enter(new_state: State) -> void:
	if new_state == state and new_state != State.PATROL:
		return
	var previous: State = state
	state = new_state
	match new_state:
		State.MELEE:
			_timer = MELEE_WINDUP + MELEE_RECOVER
			_melee_hit_done = false
		State.COMBAT:
			# Back from a strike or a hit is the same fight: no new shout, alarm clock runs on.
			if not previous in [State.MELEE, State.HURT]:
				# Shout for help: the soldiers nearby come to where he saw her.
				Alarm.make_noise.call_deferred(global_position, CALL_RADIUS, last_known)
				combat_time = 0.0 if not Alarm.active else combat_time
			_burst_left = 0
			_unseen_time = 0.0
			_aim = 0.0
			_cooldown = 0.2
			suspicion = 1.0
		State.SEARCH:
			_timer = SEARCH_TIME
			_look_timer = LOOK_AROUND_INTERVAL
			_reached_search_spot = false
		State.PATROL:
			_timer = 0.0
	_update_sprite(true)
	state_changed.emit(new_state)


## Animation for the current state; walking states fall back to idle when standing still.
func _anim_for(s: State) -> StringName:
	var moving: bool = _still_time < STILL_ANIM_DELAY
	match s:
		State.PATROL, State.RETURN: return &"patrol" if moving else &"idle"
		State.SUSPICIOUS: return &"suspicious"
		State.COMBAT:
			if _shoot_anim > 0.0:
				return &"shoot"
			return &"search" if moving else &"alert"
		State.SEARCH: return &"search" if moving else &"idle"
		State.MELEE: return &"melee" if sprite_frames and sprite_frames.has_animation(&"melee") else &"alert"
		State.HURT: return &"hurt"
		State.DEAD: return &"death"
		State.KNOCKED_OUT: return &"knocked_down"
	return &"idle"


## Picks the animation and applies the pivot offset for the current facing
## (same convention as Kaia: centered = false, offsets in the SpriteFrames metadata).
func _update_sprite(state_changed_now: bool = false) -> void:
	if sprite_frames == null:
		return
	var anim: StringName = _anim_for(state)
	if not sprite_frames.has_animation(anim):
		anim = &"idle"
	if anim != sprite.animation and anim in POSES and sprite.animation in POSES and _pose_time < POSE_HOLD:
		anim = sprite.animation
	if anim != sprite.animation or state_changed_now and anim in [&"alert", &"suspicious", &"shoot", &"melee"]:
		sprite.play(anim)
		_pose_time = 0.0
	sprite.speed_scale = 1.0
	if WALK_ANIM_SPEED.has(anim) and absf(velocity.x) > 10.0:
		sprite.speed_scale = clampf(absf(velocity.x) / float(WALK_ANIM_SPEED[anim]), 0.5, 2.2)
	sprite.flip_h = facing < 0
	var info: Dictionary = _anim_info.get(anim, {})
	if not info.is_empty():
		var offset: Vector2 = info["offset"]
		if sprite.flip_h:
			offset.x = -float(info["width"]) - offset.x
		sprite.offset = offset
	# No strike art yet: push the sprite forward during the hit.
	var lunge: float = 0.0
	if state == State.MELEE and not sprite_frames.has_animation(&"melee"):
		lunge = MELEE_LUNGE if _timer <= MELEE_RECOVER else -MELEE_LUNGE * 0.4
	sprite.position.x = lunge * facing


## Walks toward x. Returns true when arrived.
func _walk_to(x: float, speed: float) -> bool:
	var dx: float = x - global_position.x
	if absf(dx) < 8.0:
		velocity.x = 0.0
		return true
	facing = 1 if dx > 0.0 else -1
	velocity.x = speed * facing
	return false


func _set_facing(target_x: float) -> void:
	if absf(target_x - global_position.x) > TURN_DEADZONE:
		facing = 1 if target_x > global_position.x else -1


## Is there ground a step ahead (so he does not walk off a platform)?
func _floor_ahead(dir: int = 0) -> bool:
	if not is_on_floor():
		return true
	var d: int = dir if dir != 0 else facing
	var from: Vector2 = global_position + Vector2(50.0 * d, -10.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 60.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _player() -> Kaia:
	return get_tree().get_first_node_in_group(&"player") as Kaia


func _on_alarm_raised(position: Vector2) -> void:
	if is_alive() and state != State.COMBAT and state != State.MELEE:
		start_search(position)


func _on_noise(position: Vector2, radius: float, target: Vector2) -> void:
	if radius <= 0.0 or not is_alive() or state == State.COMBAT or state == State.MELEE:
		return
	if global_position.distance_to(position) > radius * HEARING_RADIUS_SCALE:
		return
	if radius < LOUD_NOISE:
		_hear(target)
	else:
		start_search(target)


# --- Placeholder visual (until the Gemini sheets exist) -----------------------

const BODY_COLOR: Color = Color(0.33, 0.37, 0.44)
const ARMOR_COLOR: Color = Color(0.55, 0.58, 0.62)
const CONCORD_RED: Color = Color(0.75, 0.12, 0.12)


func _draw() -> void:
	if sprite_frames != null:
		return
	var f: float = float(facing)
	if not is_alive():
		draw_rect(Rect2(-110.0, -46.0, 220.0, 46.0), BODY_COLOR)
		draw_circle(Vector2(-120.0 * f if state == State.DEAD else 120.0 * f, -24.0), 22.0, ARMOR_COLOR)
		return
	draw_rect(Rect2(-24.0, -110.0, 18.0, 110.0), BODY_COLOR.darkened(0.2))  # back leg
	draw_rect(Rect2(6.0, -110.0, 18.0, 110.0), BODY_COLOR)  # front leg
	draw_rect(Rect2(-34.0, -200.0, 68.0, 96.0), ARMOR_COLOR)  # torso armor
	draw_rect(Rect2(-34.0, -170.0, 68.0, 10.0), CONCORD_RED)  # band
	draw_circle(Vector2(0.0, -224.0), 26.0, ARMOR_COLOR.darkened(0.15))  # helmet
	draw_rect(Rect2(4.0 * f if f > 0.0 else -26.0, -232.0, 22.0, 10.0), CONCORD_RED)  # visor
	var aiming: bool = state == State.COMBAT
	var gun_end: Vector2 = Vector2(MUZZLE.x * f, MUZZLE.y if aiming else -120.0)
	draw_line(Vector2(10.0 * f, -165.0), gun_end, Color(0.12, 0.12, 0.14), 10.0)
	var indicator: Color = Color.TRANSPARENT
	match state:
		State.SUSPICIOUS: indicator = Color(1.0, 0.85, 0.2)
		State.COMBAT: indicator = Color(1.0, 0.2, 0.15)
		State.SEARCH: indicator = Color(1.0, 0.6, 0.15)
	if indicator.a > 0.0:
		var c: Vector2 = Vector2(0.0, -290.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -18), c + Vector2(14, 0), c + Vector2(0, 18), c + Vector2(-14, 0)]), indicator)
