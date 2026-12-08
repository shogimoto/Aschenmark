class_name TestData
## Fixed data resources for tests, so tuning data/*.tres never breaks a test.

const STEP: float = 1.0 / 60.0


static func stamina(max_stamina: float = 100.0, regen: float = 50.0, delay: float = 1.0) -> StaminaData:
	var data: StaminaData = StaminaData.new()
	data.max_stamina = max_stamina
	data.regen_per_second = regen
	data.regen_delay = delay
	return data


static func health(max_health: float = 100.0) -> HealthData:
	var data: HealthData = HealthData.new()
	data.max_health = max_health
	return data


static func posture() -> PostureData:
	var data: PostureData = PostureData.new()
	data.max_posture = 100.0
	data.recovery_delay = 1.0
	data.recovery_per_second = 50.0
	data.break_duration = 2.0
	return data


static func attack(damage: float = 20.0, posture_damage: float = 30.0, cost: float = 15.0) -> AttackData:
	var data: AttackData = AttackData.new()
	data.damage = damage
	data.posture_damage = posture_damage
	data.stamina_cost = cost
	data.windup_time = 0.2
	data.active_time = 0.2
	data.recovery_time = 0.2
	return data


static func dodge() -> DodgeData:
	var data: DodgeData = DodgeData.new()
	data.stamina_cost = 20.0
	data.duration = 0.5
	data.distance = 4.0
	data.iframe_start = 0.1
	data.iframe_duration = 0.2
	data.recovery_time = 0.1
	return data


static func movement() -> MovementData:
	var data: MovementData = MovementData.new()
	data.walk_speed = 4.0
	data.sprint_speed = 7.0
	data.sprint_stamina_per_second = 10.0
	data.acceleration = 1000.0
	data.turn_speed = 100.0
	data.input_buffer_time = 0.25
	return data


static func camera() -> CameraData:
	var data: CameraData = CameraData.new()
	data.distance = 4.0
	data.follow_height = 1.5
	data.follow_speed = 1000.0
	data.mouse_sensitivity = 0.003
	data.stick_speed = 2.5
	data.pitch_min_degrees = -60.0
	data.pitch_max_degrees = 30.0
	data.lock_on_range = 15.0
	data.lock_on_break_range = 20.0
	data.lock_on_max_angle_degrees = 60.0
	data.lock_on_distance_weight = 1.0
	data.lock_on_turn_speed = 1000.0
	data.lock_on_pitch_degrees = -15.0
	return data


static func box_area(script: Script, layer: int, mask: int, size: Vector3 = Vector3.ONE) -> Area3D:
	var area: Area3D = script.new()
	area.collision_layer = layer
	area.collision_mask = mask
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	return area
