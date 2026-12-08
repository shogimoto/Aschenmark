class_name DodgeData
extends Resource
## Dodge roll: cost, travel and invulnerability window (in seconds).
## Real values live in data/*.tres.

@export var stamina_cost: float = 0.0
## Seconds the roll moves the character.
@export var duration: float = 0.0
## Metres travelled during the roll.
@export var distance: float = 0.0
## Seconds after the roll starts before invulnerability begins.
@export var iframe_start: float = 0.0
## Length of the invulnerability window.
@export var iframe_duration: float = 0.0
## Seconds after the roll in which no new action can start.
@export var recovery_time: float = 0.0


func get_speed() -> float:
	return distance / duration if duration > 0.0 else 0.0


func get_total_time() -> float:
	return duration + recovery_time


func is_invulnerable_at(time: float) -> bool:
	return time >= iframe_start and time < iframe_start + iframe_duration
