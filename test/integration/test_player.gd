extends GutTest
## Player state machine, driven step by step with fixed test data.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const STEP: float = TestData.STEP

var _player: Player
var _light: AttackData
var _heavy: AttackData


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.collision_layer = PhysicsLayers.WORLD
	var floor_shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	add_child_autofree(floor_body)

	_light = TestData.attack(20.0, 30.0, 15.0)
	_heavy = TestData.attack(45.0, 60.0, 30.0)
	_player = PLAYER_SCENE.instantiate()
	_player.movement = TestData.movement()
	_player.dodge = TestData.dodge()
	_player.light_attack = _light
	_player.heavy_attack = _heavy
	(_player.get_node("StaminaComponent") as StaminaComponent).data = TestData.stamina()
	(_player.get_node("HealthComponent") as HealthComponent).data = TestData.health()
	add_child_autofree(_player)
	# Tests step the player by hand.
	_player.set_physics_process(false)
	_player.stamina.set_physics_process(false)
	await wait_physics_frames(2)


func _advance(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_player.tick(STEP)


func _horizontal_speed() -> float:
	return Vector2(_player.velocity.x, _player.velocity.z).length()


func test_walks_in_move_direction() -> void:
	_player.move_direction = Vector3.FORWARD
	_advance(0.5)
	assert_almost_eq(_horizontal_speed(), 4.0, 0.01)
	assert_lt(_player.global_position.z, -1.0)
	assert_eq(_player.stamina.current, 100.0, "Walking is free")


func test_turns_to_face_move_direction() -> void:
	_player.move_direction = Vector3.RIGHT
	_advance(0.5)
	var forward: Vector3 = -_player.global_basis.z
	assert_almost_eq(forward.x, 1.0, 0.01)


func test_sprint_is_faster_and_drains_stamina() -> void:
	_player.move_direction = Vector3.FORWARD
	_player.sprint_held = true
	_advance(1.0)
	assert_true(_player.is_sprinting())
	assert_almost_eq(_horizontal_speed(), 7.0, 0.01)
	assert_almost_eq(_player.stamina.current, 90.0, 0.01)


func test_sprint_without_movement_costs_nothing() -> void:
	_player.sprint_held = true
	_advance(0.5)
	assert_false(_player.is_sprinting())
	assert_eq(_player.stamina.current, 100.0)


func test_sprint_stops_at_zero_stamina_until_released() -> void:
	_player.stamina.try_spend(99.9)
	_player.move_direction = Vector3.FORWARD
	_player.sprint_held = true
	_advance(0.5)
	assert_false(_player.is_sprinting())
	assert_almost_eq(_horizontal_speed(), 4.0, 0.01)
	_player.stamina.refill()
	_advance(0.1)
	assert_false(_player.is_sprinting(), "Sprint must be pressed again after exhaustion")
	_player.sprint_held = false
	_advance(STEP)
	_player.sprint_held = true
	_advance(0.1)
	assert_true(_player.is_sprinting())


func test_dodge_costs_stamina_and_covers_the_distance() -> void:
	watch_signals(_player)
	_player.move_direction = Vector3.RIGHT
	_player.request_dodge()
	_advance(STEP)
	_player.move_direction = Vector3.ZERO
	assert_eq(_player.state, Player.State.DODGE)
	assert_eq(_player.stamina.current, 80.0)
	assert_signal_emitted(_player, "dodge_started")
	_advance(0.7)
	assert_eq(_player.state, Player.State.MOVE)
	assert_almost_eq(_player.global_position.x, 4.0, 0.2)


func test_dodge_without_direction_steps_backwards() -> void:
	_player.request_dodge()
	_advance(0.7)
	assert_gt(_player.global_position.z, 3.0, "Player faces -Z, so backwards is +Z")


func test_dodge_invulnerability_window() -> void:
	_player.request_dodge()
	_advance(STEP)
	assert_false(_player.hurtbox.invulnerable, "Not invulnerable before the window")
	_advance(0.15)
	assert_true(_player.hurtbox.invulnerable, "Invulnerable inside the window")
	_advance(0.2)
	assert_false(_player.hurtbox.invulnerable, "Vulnerable again after the window")
	assert_eq(_player.state, Player.State.DODGE)


func test_dodge_is_refused_without_stamina() -> void:
	_player.stamina.try_spend(100.0)
	_player.request_dodge()
	_advance(STEP * 2.0)
	assert_eq(_player.state, Player.State.MOVE)


func test_light_attack_runs_through_its_phases() -> void:
	watch_signals(_player)
	_player.request_light_attack()
	_advance(STEP * 2.0)
	assert_eq(_player.state, Player.State.ATTACK)
	assert_eq(_player.attack_phase, Player.AttackPhase.WINDUP)
	assert_eq(_player.stamina.current, 85.0)
	assert_false(_player.weapon_hitbox.is_active(), "No hitbox during windup")
	_advance(0.25)
	assert_eq(_player.attack_phase, Player.AttackPhase.ACTIVE)
	assert_true(_player.weapon_hitbox.is_active())
	_advance(0.2)
	assert_eq(_player.attack_phase, Player.AttackPhase.RECOVERY)
	assert_false(_player.weapon_hitbox.is_active())
	_advance(0.2)
	assert_eq(_player.state, Player.State.MOVE)
	assert_eq(_player.attack_phase, Player.AttackPhase.NONE)
	assert_signal_emitted_with_parameters(_player, "attack_started", [_light])


func test_heavy_attack_uses_heavy_data() -> void:
	_player.request_heavy_attack()
	_advance(STEP * 2.0)
	assert_eq(_player.get_current_attack(), _heavy)
	assert_eq(_player.stamina.current, 70.0)


func test_attack_is_refused_without_stamina() -> void:
	_player.stamina.try_spend(100.0)
	_player.request_light_attack()
	_advance(STEP * 2.0)
	assert_eq(_player.state, Player.State.MOVE)


func test_cannot_move_while_attacking() -> void:
	_player.request_light_attack()
	_advance(STEP * 2.0)
	_player.move_direction = Vector3.RIGHT
	_advance(0.1)
	assert_almost_eq(_horizontal_speed(), 0.0, 0.01)


func test_input_during_attack_is_buffered() -> void:
	_player.request_light_attack()
	_advance(0.45)
	assert_eq(_player.state, Player.State.ATTACK)
	_player.request_dodge()
	_advance(0.2)
	assert_eq(_player.state, Player.State.DODGE, "Dodge pressed late in the attack starts after it")


func test_buffered_input_expires() -> void:
	_player.request_light_attack()
	_advance(STEP * 2.0)
	_player.request_dodge()
	_advance(0.7)
	assert_eq(_player.state, Player.State.MOVE, "Dodge pressed too early is dropped")
	assert_eq(_player.stamina.current, 85.0)


func test_attack_hits_enemy_hurtbox_in_front() -> void:
	var enemy_health: HealthComponent = HealthComponent.new()
	enemy_health.data = TestData.health(100.0)
	add_child_autofree(enemy_health)
	var enemy_hurtbox: Hurtbox = TestData.box_area(Hurtbox, PhysicsLayers.ENEMY_HURTBOX, 0) as Hurtbox
	enemy_hurtbox.health = enemy_health
	enemy_hurtbox.position = Vector3(0.0, 1.0, -1.2)
	add_child_autofree(enemy_hurtbox)
	await wait_physics_frames(2)

	_player.request_light_attack()
	_advance(0.3)
	assert_eq(_player.attack_phase, Player.AttackPhase.ACTIVE)
	await wait_physics_frames(3)
	assert_eq(enemy_health.current, 80.0)


func test_faces_lock_on_target() -> void:
	var target: Node3D = Node3D.new()
	target.position = Vector3(10.0, 0.0, 0.0)
	add_child_autofree(target)
	_player.face_target = target
	_player.move_direction = Vector3.BACK
	_advance(0.5)
	var forward: Vector3 = -_player.global_basis.z
	assert_almost_eq(forward.x, 1.0, 0.05, "Strafes while facing the target")


func test_death_stops_everything_and_revive_restores_control() -> void:
	_player.request_light_attack()
	_advance(0.3)
	_player.health.apply_damage(1000.0)
	assert_eq(_player.state, Player.State.DEAD)
	assert_false(_player.weapon_hitbox.is_active())
	_player.request_dodge()
	_player.move_direction = Vector3.FORWARD
	_advance(0.2)
	assert_eq(_player.state, Player.State.DEAD)
	assert_almost_eq(_horizontal_speed(), 0.0, 0.01)
	_player.health.reset()
	_player.revive()
	assert_eq(_player.state, Player.State.MOVE)
