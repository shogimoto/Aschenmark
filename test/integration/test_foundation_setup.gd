extends GutTest
## Project configuration and scenes the foundation relies on.

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_forward", &"move_back",
	&"camera_left", &"camera_right", &"camera_up", &"camera_down",
	&"sprint", &"dodge", &"attack_light", &"attack_heavy",
	&"lock_on", &"target_next", &"target_previous",
]


func test_physics_engine_is_jolt() -> void:
	assert_eq(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics")


func test_input_actions_exist() -> void:
	for action: StringName in ACTIONS:
		assert_true(InputMap.has_action(action), "Missing input action %s" % action)


func test_layer_names_match_physics_layers() -> void:
	var expected: Dictionary[String, int] = {
		"world": PhysicsLayers.WORLD,
		"player": PhysicsLayers.PLAYER,
		"enemy": PhysicsLayers.ENEMY,
		"player_hurtbox": PhysicsLayers.PLAYER_HURTBOX,
		"enemy_hurtbox": PhysicsLayers.ENEMY_HURTBOX,
	}
	for i: int in range(1, 6):
		var layer_name: String = ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % i)
		assert_eq(expected.get(layer_name, -1), 1 << (i - 1), "Layer %d (%s)" % [i, layer_name])


func test_shipped_data_is_filled_in() -> void:
	var light: AttackData = load("res://data/attacks/player_light.tres")
	var heavy: AttackData = load("res://data/attacks/player_heavy.tres")
	var dodge: DodgeData = load("res://data/player/dodge.tres")
	assert_gt(light.damage, 0.0)
	assert_gt(heavy.damage, light.damage)
	assert_gt(heavy.windup_time, light.windup_time, "Heavy attack is slower")
	assert_gt(dodge.iframe_duration, 0.0)
	assert_lte(dodge.iframe_start + dodge.iframe_duration, dodge.duration)


func test_combat_sandbox_runs() -> void:
	var scene: PackedScene = load("res://scenes/dev/combat_sandbox.tscn")
	var sandbox: Node3D = scene.instantiate()
	(sandbox.get_node("PlayerInput") as PlayerInput).capture_mouse = false
	add_child_autofree(sandbox)
	await wait_physics_frames(30)
	var player: Player = sandbox.get_node("Player")
	assert_true(player.is_on_floor(), "Player stands on the floor")
	assert_almost_eq(player.global_position.y, 0.0, 0.05)


func test_striker_dummy_hits_a_player_standing_in_front() -> void:
	var scene: PackedScene = load("res://scenes/dev/combat_sandbox.tscn")
	var sandbox: Node3D = scene.instantiate()
	(sandbox.get_node("PlayerInput") as PlayerInput).capture_mouse = false
	var striker: TrainingDummy = sandbox.get_node("DummyStriker")
	striker.attack_interval = 0.1
	add_child_autofree(sandbox)
	var player: Player = sandbox.get_node("Player")
	player.global_position = striker.global_position + Vector3(0.0, 0.0, 1.3)
	await wait_seconds(striker.attack.get_total_time() + 0.5)
	assert_lt(player.health.current, player.health.get_max())
