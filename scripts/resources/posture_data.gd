class_name PostureData
extends Resource
## Balancing values for a PostureComponent. Real values live in data/*.tres.

## Accumulated posture damage at which the posture breaks.
@export var max_posture: float = 0.0
## Seconds after the last posture hit before the bar starts to drain again.
@export var recovery_delay: float = 0.0
## Posture damage removed per second once recovery has started.
@export var recovery_per_second: float = 0.0
## Seconds the owner stays broken (open for punishment) after a break.
@export var break_duration: float = 0.0
