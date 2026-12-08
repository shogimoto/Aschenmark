extends GutTest

var _health: HealthComponent


func before_each() -> void:
	_health = HealthComponent.new()
	_health.data = TestData.health(100.0)
	add_child_autofree(_health)


func test_starts_full() -> void:
	assert_eq(_health.current, 100.0)
	assert_false(_health.is_dead())


func test_damage_reduces_health_and_reports_it() -> void:
	watch_signals(_health)
	assert_eq(_health.apply_damage(30.0), 30.0)
	assert_eq(_health.current, 70.0)
	assert_signal_emitted_with_parameters(_health, "health_changed", [70.0, 100.0])
	assert_signal_emitted_with_parameters(_health, "damaged", [30.0])


func test_overkill_clamps_and_emits_died_once() -> void:
	watch_signals(_health)
	assert_eq(_health.apply_damage(250.0), 100.0)
	_health.apply_damage(10.0)
	assert_eq(_health.current, 0.0)
	assert_true(_health.is_dead())
	assert_signal_emit_count(_health, "died", 1)


func test_heal_clamps_to_max_and_does_not_revive() -> void:
	_health.apply_damage(50.0)
	_health.heal(80.0)
	assert_eq(_health.current, 100.0)
	_health.apply_damage(100.0)
	_health.heal(10.0)
	assert_true(_health.is_dead())


func test_reset_restores_from_death() -> void:
	_health.apply_damage(100.0)
	_health.reset()
	assert_eq(_health.current, 100.0)
	assert_false(_health.is_dead())
