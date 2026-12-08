class_name PostureComponent
extends Node
## Posture bar: fills with posture damage and breaks when full.
##
## While broken the owner is open for punishment and takes no further posture
## damage; after `break_duration` the bar resets to empty. What "broken"
## means for behaviour (stagger, riposte) is up to the owner, which listens
## to `posture_broken` and `posture_recovered`.

signal posture_changed(current: float, maximum: float)
signal posture_broken
signal posture_recovered

@export var data: PostureData

var current: float = 0.0

var _recovery_cooldown: float = 0.0
var _break_time_left: float = 0.0


func _ready() -> void:
	if data == null:
		push_error("PostureComponent at %s has no PostureData." % get_path())


func _physics_process(delta: float) -> void:
	tick(delta)


func get_max() -> float:
	return data.max_posture if data != null else 0.0


func is_broken() -> bool:
	return _break_time_left > 0.0


func apply_posture_damage(amount: float) -> void:
	if data == null or amount <= 0.0 or is_broken():
		return
	_recovery_cooldown = data.recovery_delay
	_set_current(current + amount)
	if current >= data.max_posture:
		_break_time_left = data.break_duration
		posture_broken.emit()
		if not is_broken():
			_recover_from_break()


func reset() -> void:
	var was_broken: bool = is_broken()
	_break_time_left = 0.0
	_recovery_cooldown = 0.0
	_set_current(0.0)
	if was_broken:
		posture_recovered.emit()


## Advances recovery. Called from _physics_process; public for tests.
func tick(delta: float) -> void:
	if data == null:
		return
	if is_broken():
		_break_time_left = maxf(_break_time_left - delta, 0.0)
		if not is_broken():
			_recover_from_break()
		return
	if _recovery_cooldown > 0.0:
		_recovery_cooldown = maxf(_recovery_cooldown - delta, 0.0)
		return
	if current > 0.0:
		_set_current(current - data.recovery_per_second * delta)


func _recover_from_break() -> void:
	_recovery_cooldown = 0.0
	_set_current(0.0)
	posture_recovered.emit()


func _set_current(value: float) -> void:
	var clamped: float = clampf(value, 0.0, get_max())
	if is_equal_approx(clamped, current):
		return
	current = clamped
	posture_changed.emit(current, get_max())
