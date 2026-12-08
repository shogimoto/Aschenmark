class_name LockOnTarget
extends Marker3D
## Marks a point the camera can lock on to. Add it as a child of an enemy at
## the height the camera should look at, and disable it when the enemy dies.

const GROUP: StringName = &"lock_on_targets"

@export var enabled: bool = true


func _enter_tree() -> void:
	add_to_group(GROUP)
