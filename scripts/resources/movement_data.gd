class_name MovementData
extends Resource
## Ground movement values for a character. Real values live in data/*.tres.

@export var walk_speed: float = 0.0
@export var sprint_speed: float = 0.0
@export var sprint_stamina_per_second: float = 0.0
## Horizontal acceleration in m/s^2.
@export var acceleration: float = 0.0
## Turn rate in radians per second.
@export var turn_speed: float = 0.0
## Seconds a dodge or attack request is remembered while another action runs.
@export var input_buffer_time: float = 0.0
