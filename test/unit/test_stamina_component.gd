extends GutTest

var _stamina: StaminaComponent


func before_each() -> void:
	_stamina = StaminaComponent.new()
	_stamina.data = TestData.stamina(100.0, 50.0, 1.0)
	_stamina.set_physics_process(false)
	add_child_autofree(_stamina)


func test_starts_full() -> void:
	assert_eq(_stamina.current, 100.0)


func test_spend_reduces_stamina() -> void:
	assert_true(_stamina.try_spend(30.0))
	assert_eq(_stamina.current, 70.0)


func test_spend_more_than_left_is_allowed_and_clamps_to_zero() -> void:
	_stamina.try_spend(90.0)
	assert_true(_stamina.try_spend(30.0), "Action may start while any stamina is left")
	assert_eq(_stamina.current, 0.0)


func test_spend_is_refused_at_zero() -> void:
	_stamina.try_spend(100.0)
	assert_false(_stamina.can_spend())
	assert_false(_stamina.try_spend(10.0))
	assert_eq(_stamina.current, 0.0)


func test_depleted_is_emitted_once_when_reaching_zero() -> void:
	watch_signals(_stamina)
	_stamina.try_spend(100.0)
	_stamina.try_spend(10.0)
	assert_signal_emit_count(_stamina, "depleted", 1)


func test_no_regen_during_delay() -> void:
	_stamina.try_spend(50.0)
	_stamina.tick(0.9)
	assert_eq(_stamina.current, 50.0)


func test_regen_after_delay() -> void:
	_stamina.try_spend(50.0)
	_stamina.tick(1.0)
	_stamina.tick(0.5)
	assert_almost_eq(_stamina.current, 75.0, 0.001)


func test_regen_stops_at_max() -> void:
	_stamina.try_spend(10.0)
	_stamina.tick(1.0)
	_stamina.tick(5.0)
	assert_eq(_stamina.current, 100.0)


func test_spending_restarts_the_delay() -> void:
	_stamina.try_spend(50.0)
	_stamina.tick(0.9)
	_stamina.try_spend(10.0)
	_stamina.tick(0.9)
	assert_eq(_stamina.current, 40.0)


func test_changed_signal_reports_values() -> void:
	watch_signals(_stamina)
	_stamina.try_spend(25.0)
	assert_signal_emitted_with_parameters(_stamina, "stamina_changed", [75.0, 100.0])
