class_name Crane
extends Node2D
## A freight-yard crane with a cargo container hanging from its jib, in the Hauler's arena.
##
## Kaia's pistol only fires straight ahead, so the release is a winch box low on the crane
## tower (Winch, a StaticBody2D on the enemy layer): a bullet hit lets the container go and
## it falls straight down. Landing on the Hauler stuns it (Hauler.stun); landing on Kaia
## hurts her. The wreck fades out and, after reload_time, a new container is lowered from
## the jib (0 = never).
##
## The node origin is the foot of the tower, on the floor. With `flipped` the jib points
## left instead of right.
## Children: Tower (Sprite2D), Cable (Line2D), Container (Sprite2D, centered), Winch
## (StaticBody2D with Shape and Sprite, crane_winch.gd).

signal released
signal landed(hit_boss: bool)

enum Phase { HANGING, FALLING, WRECK, LOWERING }

const GRAVITY: float = 3200.0
const KAIA_DAMAGE: int = 2
const WRECK_TIME: float = 1.4
const LOWER_TIME: float = 1.6
const LOWER_FROM: float = 260.0
const WRECK_TEXTURE: Texture2D = preload("res://assets/environments/ruins/ruins_freight_yard/container_wreck.png")
const SOUND_CRASH: AudioStream = preload("res://assets/audio/sfx/container_crash.wav")

@export var flipped: bool = false
@export var reload_time: float = 10.0
## The container body (without its chains), relative to the Container sprite's centre.
@export var body_offset_y: float = 59.0
@export var half_width: float = 205.0
## Hook ring relative to the Container sprite's centre: the cable ends there.
@export var hook_offset_y: float = -150.0
@export var body_height: float = 190.0
## The tower's lattice legs, x from the node origin (facing right): a charging Hauler crashes there.
@export var tower_left: float = -120.0
@export var tower_right: float = 125.0

var _phase: Phase = Phase.HANGING
var _speed: float = 0.0
var _hang_position: Vector2 = Vector2.ZERO
var _reload_left: float = 0.0
var _container_texture: Texture2D = null

@onready var tower: Sprite2D = $Tower
@onready var cable: Line2D = $Cable
@onready var container: Sprite2D = $Container
@onready var winch: StaticBody2D = $Winch


func _ready() -> void:
	add_to_group(&"crane")
	if flipped:
		for child: Node in get_children():
			var item: Node2D = child as Node2D
			if item:
				item.position.x = -item.position.x
			var sprite: Sprite2D = child as Sprite2D
			if sprite:
				sprite.flip_h = true
				sprite.offset.x = -sprite.offset.x - (sprite.texture.get_width() if not sprite.centered else 0.0)
		for i: int in cable.get_point_count():
			cable.set_point_position(i, Vector2(-cable.get_point_position(i).x, cable.get_point_position(i).y))
		var winch_sprite: Sprite2D = winch.get_node_or_null(^"Sprite") as Sprite2D
		if winch_sprite:
			winch_sprite.flip_h = true
	_hang_position = container.position
	_container_texture = container.texture


func is_loaded() -> bool:
	return _phase == Phase.HANGING


## World box of the container body.
func body_rect() -> Rect2:
	var center: Vector2 = container.global_position + Vector2(0.0, body_offset_y)
	return Rect2(center - Vector2(half_width, body_height * 0.5), Vector2(half_width * 2.0, body_height))


## World box of the tower legs, from the floor up to the jib.
func tower_rect() -> Rect2:
	var left: float = -tower_right if flipped else tower_left
	var right: float = -tower_left if flipped else tower_right
	return Rect2(global_position.x + left, global_position.y - 1300.0, right - left, 1300.0)


## Shakes the whole crane after a hit on its tower.
func shake() -> void:
	var tween := create_tween()
	for i: int in 4:
		tween.tween_property(tower, ^"rotation", 0.012 * (1.0 if i % 2 == 0 else -1.0), 0.06)
	tween.tween_property(tower, ^"rotation", 0.0, 0.06)


## World x the container falls along.
func drop_x() -> float:
	return container.global_position.x


## Called by the winch when a bullet hits it, or by the Hauler shaking the crane.
func release() -> void:
	if not is_loaded():
		return
	_phase = Phase.FALLING
	_speed = 0.0
	cable.hide()
	released.emit()


func _physics_process(delta: float) -> void:
	if cable.visible and cable.get_point_count() > 1:
		cable.set_point_position(cable.get_point_count() - 1, container.position + Vector2(0.0, hook_offset_y))
	match _phase:
		Phase.FALLING:
			_speed += GRAVITY * delta
			container.position.y += _speed * delta
			_check_kaia()
			var boss: Hauler = _boss_under()
			if boss:
				_land(boss)
			elif body_rect().end.y >= global_position.y:
				container.position.y -= body_rect().end.y - global_position.y
				_land(null)
		Phase.WRECK:
			if reload_time > 0.0:
				_reload_left -= delta
				if _reload_left <= 0.0:
					_lower_new_container()


func _check_kaia() -> void:
	var box: Rect2 = body_rect()
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var kaia: Kaia = node as Kaia
		if kaia and box.intersects(Rect2(kaia.global_position + Vector2(-35.0, -220.0), Vector2(70.0, 220.0))):
			kaia.take_damage(KAIA_DAMAGE, drop_x())


## The boss the falling container is crashing into, if any.
func _boss_under() -> Hauler:
	var box: Rect2 = body_rect().grow(-20.0)
	for node: Node in get_tree().get_nodes_in_group(&"boss"):
		var boss: Hauler = node as Hauler
		if boss and box.intersects(boss.body_rect()):
			return boss
	return null


func _land(boss: Hauler) -> void:
	_phase = Phase.WRECK
	if boss:
		boss.stun()
	container.texture = WRECK_TEXTURE
	Sfx.play_at(SOUND_CRASH, container.global_position)
	Alarm.make_noise(container.global_position, 900.0)
	InputDevice.rumble(0.4, 0.6, 0.2)
	landed.emit(boss != null)
	var tween := create_tween()
	if boss:
		# Bounce off its back and tumble to the floor beside it, away from its centre.
		var side: float = signf(drop_x() - boss.global_position.x)
		if side == 0.0:
			side = 1.0
		var floor_y: float = container.position.y + (global_position.y - body_rect().end.y)
		var aside: float = container.position.x + side * (half_width + Hauler.BODY_HALF_WIDTH)
		tween.tween_property(container, ^"position:y", container.position.y - 70.0, 0.15) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(container, ^"position", Vector2(aside, floor_y), 0.35) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(container, ^"rotation", side * 0.12, 0.35)
	tween.tween_interval(WRECK_TIME * 0.5)
	tween.tween_property(container, ^"modulate:a", 0.0, WRECK_TIME * 0.5)
	_reload_left = reload_time


func _lower_new_container() -> void:
	_phase = Phase.LOWERING
	container.texture = _container_texture
	container.position = _hang_position - Vector2(0.0, LOWER_FROM)
	container.rotation = 0.0
	container.modulate.a = 0.0
	cable.show()
	var tween := create_tween().set_parallel()
	tween.tween_property(container, ^"position", _hang_position, LOWER_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_property(container, ^"modulate:a", 1.0, LOWER_TIME * 0.3)
	tween.chain().tween_callback(func() -> void: _phase = Phase.HANGING)
