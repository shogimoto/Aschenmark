extends GutTest

var _posture: PostureComponent


func before_each() -> void:
	_posture = PostureComponent.new()
	_posture.data = TestData.posture()
	_posture.set_physics_process(false)
	add_child_autofree(_posture)


func test_starts_empty() -> void:
	assert_eq(_posture.current, 0.0)
	assert_false(_posture.is_broken())


func test_posture_damage_accumulates() -> void:
	_posture.apply_posture_damage(30.0)
	_posture.apply_posture_damage(30.0)
	assert_eq(_posture.current, 60.0)


func test_breaks_when_full() -> void:
	watch_signals(_posture)
	_posture.apply_posture_damage(60.0)
	_posture.apply_posture_damage(60.0)
	assert_true(_posture.is_broken())
	assert_signal_emit_count(_posture, "posture_broken", 1)


func test_no_posture_damage_while_broken() -> void:
	watch_signals(_posture)
	_posture.apply_posture_damage(100.0)
	_posture.apply_posture_damage(100.0)
	assert_signal_emit_count(_posture, "posture_broken", 1)


func test_recovers_from_break_with_empty_bar() -> void:
	watch_signals(_posture)
	_posture.apply_posture_damage(100.0)
	_posture.tick(1.9)
	assert_true(_posture.is_broken())
	_posture.tick(0.2)
	assert_false(_posture.is_broken())
	assert_eq(_posture.current, 0.0)
	assert_signal_emit_count(_posture, "posture_recovered", 1)


func test_drains_after_delay() -> void:
	_posture.apply_posture_damage(60.0)
	_posture.tick(0.9)
	assert_eq(_posture.current, 60.0)
	_posture.tick(0.1)
	_posture.tick(0.5)
	assert_almost_eq(_posture.current, 35.0, 0.001)
