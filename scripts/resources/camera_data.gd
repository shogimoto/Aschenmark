class_name CameraData
extends Resource
## Tuning values for the third-person camera and its lock-on.
## Real values live in data/*.tres.

@export_group("Orbit")
## Distance of the camera behind the pivot in metres.
@export var distance: float = 0.0
## Height of the pivot above the follow target's origin.
@export var follow_height: float = 0.0
## Higher values make the pivot catch up with the target faster.
@export var follow_speed: float = 0.0
## Radians of rotation per pixel of mouse movement.
@export var mouse_sensitivity: float = 0.0
## Radians per second at full stick deflection.
@export var stick_speed: float = 0.0
@export_range(-89.0, 0.0, 0.1, "degrees") var pitch_min_degrees: float = 0.0
@export_range(0.0, 89.0, 0.1, "degrees") var pitch_max_degrees: float = 0.0

@export_group("Lock-on")
## Maximum distance at which a target can be acquired.
@export var lock_on_range: float = 0.0
## Distance at which an existing lock is released.
@export var lock_on_break_range: float = 0.0
## Half angle of the cone in front of the camera used to acquire a target.
@export_range(0.0, 180.0, 0.1, "degrees") var lock_on_max_angle_degrees: float = 0.0
## Penalty in degrees per metre, so near targets win over far ones.
@export var lock_on_distance_weight: float = 0.0
## Higher values make the camera swing to the locked target faster.
@export var lock_on_turn_speed: float = 0.0
## Camera pitch while locked on.
@export_range(-89.0, 89.0, 0.1, "degrees") var lock_on_pitch_degrees: float = 0.0
