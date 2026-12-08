class_name HealthComponent
extends Node
## Hit points of an entity. Emits `died` exactly once per life.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@export var data: HealthData

var current: float = 0.0


func _ready() -> void:
	if data == null:
		push_error("HealthComponent at %s has no HealthData." % get_path())
		return
	current = data.max_health


func get_max() -> float:
	return data.max_health if data != null else 0.0


func is_dead() -> bool:
	return current <= 0.0


## Applies damage and returns the amount actually removed.
func apply_damage(amount: float) -> float:
	if amount <= 0.0 or is_dead():
		return 0.0
	var applied: float = minf(amount, current)
	current -= applied
	health_changed.emit(current, get_max())
	damaged.emit(applied)
	if is_dead():
		died.emit()
	return applied


func heal(amount: float) -> void:
	if amount <= 0.0 or is_dead():
		return
	current = minf(current + amount, get_max())
	health_changed.emit(current, get_max())


## Restores full health, also from death (checkpoint rest, respawn).
func reset() -> void:
	current = get_max()
	health_changed.emit(current, get_max())
