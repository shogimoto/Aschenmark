extends GutTest
## Camera orbit and lock-on target selection.

const RIG_SCENE: PackedScene = preload("res://scenes/camera/camera_rig.tscn")

var _rig: CameraRig
var _follow: Node3D


func before_each() -> void:
	_follow = Node3D.new()
	add_child_autofree(_follow)
	_rig = RIG_SCENE.instantiate()
	_rig.data = TestData.camera()
	_rig.follow_target = _follow
	add_child_autofree(_rig)
	_rig.set_process(false)
	await wait_physics_frames(2)


func _add_target(position: Vector3) -> LockOnTarget:
	var target: LockOnTarget = LockOnTarget.new()
	target.position = position
	add_child_autofree(target)
	return target


func _add_wall(position: Vector3) -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = PhysicsLayers.WORLD
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(6.0, 6.0, 0.5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = position
	add_child_autofree(wall)


func test_follows_target_at_pivot_height() -> void:
	_follow.global_position = Vector3(5.0, 0.0, 3.0)
	_rig.tick(0.1)
	assert_almost_eq(_rig.global_position, Vector3(5.0, 1.5, 3.0), Vector3.ONE * 0.01)


func test_look_input_turns_and_clamps_pitch() -> void:
	_rig.add_look_input(Vector2(0.5, 0.0))
	assert_almost_eq(_rig.get_yaw(), -0.5, 0.001, "Looking right lowers yaw")
	_rig.add_look_input(Vector2(0.0, 10.0))
	assert_almost_eq(_rig.get_pitch(), deg_to_rad(-60.0), 0.001)
	_rig.add_look_input(Vector2(0.0, -10.0))
	assert_almost_eq(_rig.get_pitch(), deg_to_rad(30.0), 0.001)


func test_lock_on_picks_target_nearest_to_view_centre() -> void:
	var centre: LockOnTarget = _add_target(Vector3(0.5, 1.5, -8.0))
	_add_target(Vector3(5.0, 1.5, -8.0))
	watch_signals(_rig)
	_rig.toggle_lock_on()
	assert_eq(_rig.get_lock_target(), centre)
	assert_signal_emitted_with_parameters(_rig, "lock_target_changed", [centre])


func test_lock_on_ignores_targets_behind_out_of_range_or_disabled() -> void:
	_add_target(Vector3(0.0, 1.5, 8.0))
	_add_target(Vector3(0.0, 1.5, -30.0))
	var disabled: LockOnTarget = _add_target(Vector3(0.0, 1.5, -5.0))
	disabled.enabled = false
	_rig.toggle_lock_on()
	assert_null(_rig.get_lock_target())


func test_lock_on_needs_line_of_sight() -> void:
	_add_target(Vector3(0.0, 1.5, -8.0))
	_add_wall(Vector3(0.0, 1.5, -4.0))
	await wait_physics_frames(2)
	_rig.toggle_lock_on()
	assert_null(_rig.get_lock_target())


func test_toggle_releases_lock() -> void:
	_add_target(Vector3(0.0, 1.5, -8.0))
	_rig.toggle_lock_on()
	watch_signals(_rig)
	_rig.toggle_lock_on()
	assert_null(_rig.get_lock_target())
	assert_signal_emitted_with_parameters(_rig, "lock_target_changed", [null])


func test_camera_turns_to_locked_target_and_ignores_look_input() -> void:
	_add_target(Vector3(6.0, 1.5, -6.0))
	_rig.toggle_lock_on()
	_rig.tick(0.1)
	assert_almost_eq(_rig.get_yaw(), deg_to_rad(-45.0), 0.01)
	_rig.add_look_input(Vector2(1.0, 0.0))
	assert_almost_eq(_rig.get_yaw(), deg_to_rad(-45.0), 0.01)


func test_switch_target_right_and_left() -> void:
	var left: LockOnTarget = _add_target(Vector3(-4.0, 1.5, -8.0))
	var middle: LockOnTarget = _add_target(Vector3(0.0, 1.5, -8.0))
	var right: LockOnTarget = _add_target(Vector3(4.0, 1.5, -8.0))
	_rig.toggle_lock_on()
	assert_eq(_rig.get_lock_target(), middle)
	_rig.switch_target(1)
	assert_eq(_rig.get_lock_target(), right)
	_rig.switch_target(1)
	assert_eq(_rig.get_lock_target(), right, "No target further right")
	_rig.switch_target(-1)
	assert_eq(_rig.get_lock_target(), middle)
	_rig.switch_target(-1)
	assert_eq(_rig.get_lock_target(), left)


func test_lock_releases_when_target_is_too_far_disabled_or_freed() -> void:
	var target: LockOnTarget = _add_target(Vector3(0.0, 1.5, -8.0))
	_rig.toggle_lock_on()
	target.global_position = Vector3(0.0, 1.5, -25.0)
	_rig.tick(0.1)
	assert_null(_rig.get_lock_target(), "Released beyond break range")

	target.global_position = Vector3(0.0, 1.5, -8.0)
	_rig.toggle_lock_on()
	target.enabled = false
	_rig.tick(0.1)
	assert_null(_rig.get_lock_target(), "Released when disabled")

	target.enabled = true
	_rig.toggle_lock_on()
	target.free()
	_rig.tick(0.1)
	assert_null(_rig.get_lock_target(), "Released when freed")
