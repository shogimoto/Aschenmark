class_name CameraRig
extends Node3D
## Third-person orbit camera with lock-on.
##
## Scene layout: CameraRig (this) > SpringArm3D > Camera3D. The rig sits on a
## pivot above `follow_target`, yaw turns the rig, pitch turns the spring arm.
## Lock-on candidates are LockOnTarget nodes.

## Emitted when the locked target changes; `target` is null on release.
signal lock_target_changed(target: LockOnTarget)

@export var data: CameraData
@export var follow_target: Node3D

var _yaw: float = 0.0
var _pitch: float = 0.0
var _lock_target: LockOnTarget

@onready var _spring_arm: SpringArm3D = $SpringArm3D


func _ready() -> void:
	if data == null:
		push_error("CameraRig at %s has no CameraData." % get_path())
		return
	_spring_arm.spring_length = data.distance
	_spring_arm.collision_mask = PhysicsLayers.WORLD
	_pitch = deg_to_rad(data.lock_on_pitch_degrees)
	if follow_target != null:
		_yaw = follow_target.global_rotation.y
		global_position = _get_pivot()
	_apply_rotation()


func _process(delta: float) -> void:
	tick(delta)


func get_yaw() -> float:
	return _yaw


func get_pitch() -> float:
	return _pitch


func get_lock_target() -> LockOnTarget:
	return _lock_target


## Rotates the camera. x > 0 turns right, y > 0 looks down, both in radians.
## Ignored while locked on.
func add_look_input(amount: Vector2) -> void:
	if _lock_target != null or data == null:
		return
	_yaw = wrapf(_yaw - amount.x, -PI, PI)
	_pitch = clampf(
		_pitch - amount.y,
		deg_to_rad(data.pitch_min_degrees),
		deg_to_rad(data.pitch_max_degrees)
	)


func toggle_lock_on() -> void:
	if _lock_target != null:
		release_lock()
	else:
		_set_lock_target(find_best_target())


func release_lock() -> void:
	_set_lock_target(null)


## Best target in front of the camera, or null.
func find_best_target() -> LockOnTarget:
	var pivot: Vector3 = _get_pivot()
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var max_angle: float = deg_to_rad(data.lock_on_max_angle_degrees)
	var best: LockOnTarget = null
	var best_score: float = INF
	for candidate: LockOnTarget in _get_candidates(data.lock_on_range):
		var offset: Vector3 = (candidate.global_position - pivot).slide(Vector3.UP)
		var angle: float = forward.angle_to(offset)
		if angle > max_angle:
			continue
		var score: float = rad_to_deg(angle) + offset.length() * data.lock_on_distance_weight
		if score < best_score:
			best_score = score
			best = candidate
	return best


## Moves the lock to the nearest target to the right (direction > 0) or to
## the left (direction < 0) of the current one, as seen from the camera.
func switch_target(direction: int) -> void:
	if _lock_target == null or direction == 0:
		return
	var pivot: Vector3 = _get_pivot()
	var current_offset: Vector3 = (_lock_target.global_position - pivot).slide(Vector3.UP)
	var best: LockOnTarget = null
	var best_angle: float = INF
	for candidate: LockOnTarget in _get_candidates(data.lock_on_range):
		if candidate == _lock_target:
			continue
		var offset: Vector3 = (candidate.global_position - pivot).slide(Vector3.UP)
		# Positive signed angle around UP means "to the left" of the current target.
		var signed_angle: float = current_offset.signed_angle_to(offset, Vector3.UP)
		var side_angle: float = -signed_angle if direction > 0 else signed_angle
		if side_angle <= 0.0:
			continue
		if side_angle < best_angle:
			best_angle = side_angle
			best = candidate
	if best != null:
		_set_lock_target(best)


## Advances follow and lock-on. Called from _process; public for tests.
func tick(delta: float) -> void:
	if data == null or follow_target == null:
		return
	var pivot: Vector3 = _get_pivot()
	global_position = global_position.lerp(pivot, _smoothing(data.follow_speed, delta))

	if _lock_target != null:
		if not _is_lock_still_valid():
			release_lock()
		else:
			var offset: Vector3 = _lock_target.global_position - pivot
			if offset.slide(Vector3.UP).length_squared() > 0.0001:
				var weight: float = _smoothing(data.lock_on_turn_speed, delta)
				_yaw = lerp_angle(_yaw, atan2(-offset.x, -offset.z), weight)
				_pitch = lerp_angle(_pitch, deg_to_rad(data.lock_on_pitch_degrees), weight)
	_apply_rotation()


func _set_lock_target(target: LockOnTarget) -> void:
	if target == _lock_target:
		return
	_lock_target = target
	lock_target_changed.emit(target)


func _is_lock_still_valid() -> bool:
	if not is_instance_valid(_lock_target):
		return false
	if not _lock_target.enabled or not _lock_target.is_inside_tree():
		return false
	var distance: float = _lock_target.global_position.distance_to(_get_pivot())
	return distance <= data.lock_on_break_range


## Enabled targets within `max_range` of the pivot that are not hidden
## behind world geometry.
func _get_candidates(max_range: float) -> Array[LockOnTarget]:
	var result: Array[LockOnTarget] = []
	var pivot: Vector3 = _get_pivot()
	for node: Node in get_tree().get_nodes_in_group(LockOnTarget.GROUP):
		var candidate: LockOnTarget = node as LockOnTarget
		if candidate == null or not candidate.enabled:
			continue
		if candidate.global_position.distance_to(pivot) > max_range:
			continue
		if not _has_line_of_sight(pivot, candidate.global_position):
			continue
		result.append(candidate)
	return result


func _has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to, PhysicsLayers.WORLD
	)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _get_pivot() -> Vector3:
	return follow_target.global_position + Vector3.UP * data.follow_height


func _apply_rotation() -> void:
	rotation = Vector3(0.0, _yaw, 0.0)
	_spring_arm.rotation = Vector3(_pitch, 0.0, 0.0)


## Frame-rate independent lerp weight.
static func _smoothing(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)
