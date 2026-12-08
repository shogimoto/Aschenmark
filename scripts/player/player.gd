class_name Player
extends CharacterBody3D
## Player character: walking, sprinting, dodge roll with invulnerability
## frames, light and heavy attack.
##
## The player does not read input itself. A driver (PlayerInput) sets
## `move_direction` and `sprint_held` and calls the request_* methods. All
## timings and costs come from the data resources.

signal state_changed(previous: State, current: State)
signal dodge_started(direction: Vector3)
signal attack_started(attack: AttackData)
signal attack_phase_changed(phase: AttackPhase)

enum State { MOVE, DODGE, ATTACK, DEAD }
enum AttackPhase { NONE, WINDUP, ACTIVE, RECOVERY }
enum BufferedAction { NONE, DODGE, LIGHT_ATTACK, HEAVY_ATTACK }

@export_group("Data")
@export var movement: MovementData
@export var dodge: DodgeData
@export var light_attack: AttackData
@export var heavy_attack: AttackData

@export_group("Components")
@export var stamina: StaminaComponent
@export var health: HealthComponent
@export var hurtbox: Hurtbox
@export var weapon_hitbox: Hitbox

## Desired movement in world space, y = 0, length 0..1.
var move_direction: Vector3 = Vector3.ZERO
var sprint_held: bool = false
## Lock-on target. While set, the player faces it instead of the move direction.
var face_target: Node3D

var state: State = State.MOVE
var attack_phase: AttackPhase = AttackPhase.NONE

var _state_time: float = 0.0
var _dodge_direction: Vector3 = Vector3.ZERO
var _current_attack: AttackData
var _buffered_action: BufferedAction = BufferedAction.NONE
var _buffer_time_left: float = 0.0
var _sprinting: bool = false
## Set when sprinting drained the stamina; cleared when sprint is released.
var _sprint_exhausted: bool = false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	if health != null:
		health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	tick(delta)


func request_dodge() -> void:
	_buffer(BufferedAction.DODGE)


func request_light_attack() -> void:
	_buffer(BufferedAction.LIGHT_ATTACK)


func request_heavy_attack() -> void:
	_buffer(BufferedAction.HEAVY_ATTACK)


func is_sprinting() -> bool:
	return _sprinting


func get_current_attack() -> AttackData:
	return _current_attack


## Brings a dead player back to the MOVE state. Health is restored by the
## caller (checkpoint, dev tools) through the HealthComponent.
func revive() -> void:
	if state == State.DEAD:
		_enter_state(State.MOVE)


## Advances the player by one step. Called from _physics_process; public for tests.
func tick(delta: float) -> void:
	match state:
		State.MOVE:
			_tick_move(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DEAD:
			_set_horizontal_velocity(Vector3.ZERO)
	_tick_buffer(delta)
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()


func _buffer(action: BufferedAction) -> void:
	if state == State.DEAD:
		return
	_buffered_action = action
	_buffer_time_left = movement.input_buffer_time


func _tick_buffer(delta: float) -> void:
	if _buffered_action == BufferedAction.NONE:
		return
	_buffer_time_left -= delta
	if _buffer_time_left < 0.0:
		_buffered_action = BufferedAction.NONE


## Starts the buffered action if there is one. Returns true if it started.
func _consume_buffer() -> bool:
	var action: BufferedAction = _buffered_action
	if action == BufferedAction.NONE:
		return false
	_buffered_action = BufferedAction.NONE
	match action:
		BufferedAction.DODGE:
			return _start_dodge()
		BufferedAction.LIGHT_ATTACK:
			return _start_attack(light_attack)
		BufferedAction.HEAVY_ATTACK:
			return _start_attack(heavy_attack)
	return false


func _tick_move(delta: float) -> void:
	if _consume_buffer():
		return
	var wants_move: bool = move_direction.length_squared() > 0.01
	if not sprint_held:
		_sprint_exhausted = false
	_sprinting = false
	if sprint_held and wants_move and not _sprint_exhausted:
		if stamina.try_spend(movement.sprint_stamina_per_second * delta):
			_sprinting = true
		else:
			_sprint_exhausted = true

	var speed: float = movement.sprint_speed if _sprinting else movement.walk_speed
	var target_velocity: Vector3 = move_direction.limit_length(1.0) * speed
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(target_velocity, movement.acceleration * delta)
	_set_horizontal_velocity(horizontal)

	if is_instance_valid(face_target) and not _sprinting:
		_turn_towards(face_target.global_position - global_position, delta)
	elif wants_move:
		_turn_towards(move_direction, delta)


func _start_dodge() -> bool:
	if not stamina.try_spend(dodge.stamina_cost):
		return false
	if move_direction.length_squared() > 0.01:
		_dodge_direction = move_direction.normalized()
		_face(_dodge_direction)
	else:
		# No direction held: step backwards without turning.
		_dodge_direction = global_basis.z.slide(Vector3.UP).normalized()
	_enter_state(State.DODGE)
	dodge_started.emit(_dodge_direction)
	return true


func _tick_dodge(delta: float) -> void:
	hurtbox.invulnerable = dodge.is_invulnerable_at(_state_time)
	if _state_time < dodge.duration:
		_set_horizontal_velocity(_dodge_direction * dodge.get_speed())
	else:
		_set_horizontal_velocity(Vector3.ZERO)
	_state_time += delta
	if _state_time >= dodge.get_total_time():
		hurtbox.invulnerable = false
		_enter_state(State.MOVE)


func _start_attack(attack: AttackData) -> bool:
	if attack == null or not stamina.try_spend(attack.stamina_cost):
		return false
	if is_instance_valid(face_target):
		_face(face_target.global_position - global_position)
	elif move_direction.length_squared() > 0.01:
		_face(move_direction)
	_current_attack = attack
	_enter_state(State.ATTACK)
	_set_attack_phase(AttackPhase.WINDUP)
	attack_started.emit(attack)
	return true


func _tick_attack(delta: float) -> void:
	var attack: AttackData = _current_attack
	var active_start: float = attack.windup_time
	var active_end: float = active_start + attack.active_time
	if _state_time >= active_end:
		_set_attack_phase(AttackPhase.RECOVERY)
	elif _state_time >= active_start:
		_set_attack_phase(AttackPhase.ACTIVE)

	if attack_phase == AttackPhase.ACTIVE:
		var forward: Vector3 = -global_basis.z.slide(Vector3.UP).normalized()
		_set_horizontal_velocity(forward * attack.lunge_speed)
	else:
		_set_horizontal_velocity(Vector3.ZERO)

	_state_time += delta
	if _state_time >= attack.get_total_time():
		_end_attack()
		_enter_state(State.MOVE)


func _set_attack_phase(phase: AttackPhase) -> void:
	if attack_phase == phase:
		return
	attack_phase = phase
	if phase == AttackPhase.ACTIVE:
		weapon_hitbox.activate(_current_attack)
	else:
		weapon_hitbox.deactivate()
	attack_phase_changed.emit(phase)


func _end_attack() -> void:
	_set_attack_phase(AttackPhase.NONE)
	_current_attack = null


func _enter_state(new_state: State) -> void:
	var previous: State = state
	state = new_state
	_state_time = 0.0
	_sprinting = false
	state_changed.emit(previous, new_state)


func _on_died() -> void:
	if state == State.ATTACK:
		_end_attack()
	hurtbox.invulnerable = false
	_buffered_action = BufferedAction.NONE
	_enter_state(State.DEAD)


func _set_horizontal_velocity(horizontal: Vector3) -> void:
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _turn_towards(direction: Vector3, delta: float) -> void:
	if direction.slide(Vector3.UP).length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(-direction.x, -direction.z)
	rotation.y = rotate_toward(rotation.y, target_yaw, movement.turn_speed * delta)


func _face(direction: Vector3) -> void:
	if direction.slide(Vector3.UP).length_squared() < 0.0001:
		return
	rotation.y = atan2(-direction.x, -direction.z)
