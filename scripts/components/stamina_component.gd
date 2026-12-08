class_name StaminaComponent
extends Node
## Stamina pool with delayed regeneration.
##
## Rule: an action may start while any stamina is left, even if it costs more
## than the remainder (the pool is clamped at 0). At 0 every spend is refused.

signal stamina_changed(current: float, maximum: float)
signal depleted

@export var data: StaminaData

var current: float = 0.0

var _regen_cooldown: float = 0.0


func _ready() -> void:
	if data == null:
		push_error("StaminaComponent at %s has no StaminaData." % get_path())
		return
	current = data.max_stamina


func _physics_process(delta: float) -> void:
	tick(delta)


func get_max() -> float:
	return data.max_stamina if data != null else 0.0


func can_spend() -> bool:
	return current > 0.0


## Spends stamina and restarts the regen delay. Returns false (and spends
## nothing) when the pool is empty.
func try_spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if not can_spend():
		return false
	_regen_cooldown = data.regen_delay
	_set_current(current - cost)
	return true


func refill() -> void:
	_regen_cooldown = 0.0
	_set_current(get_max())


## Advances regeneration. Called from _physics_process; public for tests.
func tick(delta: float) -> void:
	if data == null:
		return
	if _regen_cooldown > 0.0:
		_regen_cooldown = maxf(_regen_cooldown - delta, 0.0)
		return
	if current < data.max_stamina:
		_set_current(current + data.regen_per_second * delta)


func _set_current(value: float) -> void:
	var clamped: float = clampf(value, 0.0, get_max())
	if is_equal_approx(clamped, current):
		return
	var was_positive: bool = current > 0.0
	current = clamped
	stamina_changed.emit(current, get_max())
	if was_positive and current <= 0.0:
		depleted.emit()
