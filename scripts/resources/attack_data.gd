class_name AttackData
extends Resource
## One attack: damage values, stamina cost and frame data (in seconds).
## Shared by the player and by enemies. Real values live in data/*.tres.

@export var damage: float = 0.0
## Damage dealt to the target's posture bar.
@export var posture_damage: float = 0.0
@export var stamina_cost: float = 0.0

@export_group("Frame data (seconds)")
## Telegraph before the hitbox becomes active.
@export var windup_time: float = 0.0
## Time the hitbox is active.
@export var active_time: float = 0.0
## Time after the active window in which the attacker cannot act.
@export var recovery_time: float = 0.0

@export_group("Movement")
## Forward speed of the attacker while the hitbox is active.
@export var lunge_speed: float = 0.0


func get_total_time() -> float:
	return windup_time + active_time + recovery_time
