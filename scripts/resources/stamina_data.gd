class_name StaminaData
extends Resource
## Balancing values for a StaminaComponent. Real values live in data/*.tres.

@export var max_stamina: float = 0.0
## Stamina regained per second once the regen delay has passed.
@export var regen_per_second: float = 0.0
## Seconds after the last spend before regeneration starts.
@export var regen_delay: float = 0.0
