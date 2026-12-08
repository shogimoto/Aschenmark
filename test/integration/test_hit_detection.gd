extends GutTest
## Hitbox against Hurtbox through the physics engine.

var _hitbox: Hitbox
var _hurtbox: Hurtbox
var _health: HealthComponent
var _posture: PostureComponent
var _attack: AttackData


func before_each() -> void:
	_attack = TestData.attack(20.0, 30.0)
	_health = HealthComponent.new()
	_health.data = TestData.health(100.0)
	add_child_autofree(_health)
	_posture = PostureComponent.new()
	_posture.data = TestData.posture()
	add_child_autofree(_posture)

	_hurtbox = TestData.box_area(Hurtbox, PhysicsLayers.ENEMY_HURTBOX, 0) as Hurtbox
	_hurtbox.health = _health
	_hurtbox.posture = _posture
	add_child_autofree(_hurtbox)

	_hitbox = TestData.box_area(Hitbox, 0, PhysicsLayers.ENEMY_HURTBOX) as Hitbox
	add_child_autofree(_hitbox)
	await wait_physics_frames(3)


func test_inactive_hitbox_does_nothing() -> void:
	await wait_physics_frames(3)
	assert_eq(_health.current, 100.0)


func test_active_hitbox_deals_damage_and_posture_damage() -> void:
	watch_signals(_hitbox)
	watch_signals(_hurtbox)
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	assert_eq(_health.current, 80.0)
	assert_eq(_posture.current, 30.0)
	assert_signal_emit_count(_hitbox, "hit_landed", 1)
	assert_signal_emit_count(_hurtbox, "hit_received", 1)


func test_hit_info_carries_attack_and_values() -> void:
	watch_signals(_hurtbox)
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	var hit: HitInfo = get_signal_parameters(_hurtbox, "hit_received")[0]
	assert_eq(hit.attack, _attack)
	assert_eq(hit.damage, 20.0)
	assert_eq(hit.posture_damage, 30.0)


func test_one_activation_hits_only_once() -> void:
	_hitbox.activate(_attack)
	await wait_physics_frames(10)
	assert_eq(_health.current, 80.0)


func test_new_activation_hits_again() -> void:
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	_hitbox.deactivate()
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	assert_eq(_health.current, 60.0)


func test_invulnerable_hurtbox_evades() -> void:
	watch_signals(_hurtbox)
	_hurtbox.invulnerable = true
	_hitbox.activate(_attack)
	await wait_physics_frames(5)
	assert_eq(_health.current, 100.0)
	assert_signal_emit_count(_hurtbox, "hit_evaded", 1)
	assert_signal_not_emitted(_hurtbox, "hit_received")


func test_hit_lands_when_invulnerability_ends_inside_active_hitbox() -> void:
	_hurtbox.invulnerable = true
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	_hurtbox.invulnerable = false
	await wait_physics_frames(3)
	assert_eq(_health.current, 80.0)


func test_hitbox_ignores_other_faction_layer() -> void:
	_hurtbox.collision_layer = PhysicsLayers.PLAYER_HURTBOX
	await wait_physics_frames(3)
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	assert_eq(_health.current, 100.0)


func test_out_of_reach_is_not_hit() -> void:
	_hurtbox.global_position = Vector3(5.0, 0.0, 0.0)
	await wait_physics_frames(3)
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	assert_eq(_health.current, 100.0)


func test_dead_target_is_not_hit_again() -> void:
	watch_signals(_hurtbox)
	_health.apply_damage(100.0)
	_hitbox.activate(_attack)
	await wait_physics_frames(3)
	assert_signal_not_emitted(_hurtbox, "hit_received")
