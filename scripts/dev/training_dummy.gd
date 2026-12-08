class_name TrainingDummy
extends StaticBody3D
## Development target for the combat sandbox, not an enemy. Shows health and
## posture, refills after death, and can swing a telegraphed attack on a
## timer so dodging and taking damage can be tried out.

## Optional. When set, the dummy attacks with it every `attack_interval` seconds.
@export var attack: AttackData
@export var attack_interval: float = 3.0
@export var respawn_delay: float = 3.0

var _time: float = 0.0
var _respawn_time_left: float = 0.0
var _telegraphing: bool = false

@onready var _health: HealthComponent = $HealthComponent
@onready var _posture: PostureComponent = $PostureComponent
@onready var _lock_on_target: LockOnTarget = $LockOnTarget
@onready var _hitbox: Hitbox = $Hitbox
@onready var _label: Label3D = $Label3D


func _ready() -> void:
	_health.died.connect(_on_died)
	_time = attack_interval


func _physics_process(delta: float) -> void:
	if _health.is_dead():
		_respawn_time_left -= delta
		if _respawn_time_left <= 0.0:
			_health.reset()
			_posture.reset()
			_lock_on_target.enabled = true
			_time = attack_interval
	elif attack != null and not _posture.is_broken():
		_tick_attack(delta)
	else:
		_stop_attack()
	_update_label()


func _tick_attack(delta: float) -> void:
	_time -= delta
	# _time counts down the pause, then runs below zero through the attack.
	var attack_time: float = -_time
	var active_end: float = attack.windup_time + attack.active_time
	_telegraphing = attack_time >= 0.0 and attack_time < attack.windup_time
	var should_be_active: bool = attack_time >= attack.windup_time and attack_time < active_end
	if should_be_active and not _hitbox.is_active():
		_hitbox.activate(attack)
	elif not should_be_active and _hitbox.is_active():
		_hitbox.deactivate()
	if attack_time >= attack.get_total_time():
		_time = attack_interval


func _stop_attack() -> void:
	_telegraphing = false
	_time = attack_interval
	if _hitbox.is_active():
		_hitbox.deactivate()


func _on_died() -> void:
	_respawn_time_left = respawn_delay
	_lock_on_target.enabled = false
	_stop_attack()


func _update_label() -> void:
	var text: String = "HP %d / %d\nPosture %d / %d" % [
		roundi(_health.current), roundi(_health.get_max()),
		roundi(_posture.current), roundi(_posture.get_max()),
	]
	if _health.is_dead():
		text = "DEAD"
	elif _posture.is_broken():
		text += "\nBROKEN"
	elif _telegraphing:
		text += "\n!! ATTACK !!"
	_label.text = text
	_label.modulate = Color.ORANGE_RED if _telegraphing else Color.WHITE
