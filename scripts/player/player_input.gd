class_name PlayerInput
extends Node
## Reads the input map and drives a Player and a CameraRig. Keeps the two
## decoupled: movement is made camera-relative here, and the camera's lock-on
## target is handed to the player as its facing target.

@export var player: Player
@export var camera_rig: CameraRig
## Capture the mouse on start. ui_cancel (Esc) toggles it.
@export var capture_mouse: bool = true


func _ready() -> void:
	if camera_rig != null:
		camera_rig.lock_target_changed.connect(_on_lock_target_changed)
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var yaw: float = camera_rig.get_yaw() if camera_rig != null else 0.0
	player.move_direction = Basis(Vector3.UP, yaw) * Vector3(input.x, 0.0, input.y)
	player.sprint_held = Input.is_action_pressed(&"sprint")


func _process(delta: float) -> void:
	if camera_rig == null:
		return
	var look: Vector2 = Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	if look != Vector2.ZERO:
		camera_rig.add_look_input(look * camera_rig.data.stick_speed * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if camera_rig != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var motion: InputEventMouseMotion = event
			camera_rig.add_look_input(motion.relative * camera_rig.data.mouse_sensitivity)
		return

	if event.is_action_pressed(&"ui_cancel"):
		var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"dodge"):
		player.request_dodge()
	elif event.is_action_pressed(&"attack_light"):
		player.request_light_attack()
	elif event.is_action_pressed(&"attack_heavy"):
		player.request_heavy_attack()
	elif camera_rig == null:
		return
	elif event.is_action_pressed(&"lock_on"):
		camera_rig.toggle_lock_on()
	elif event.is_action_pressed(&"target_next"):
		camera_rig.switch_target(1)
	elif event.is_action_pressed(&"target_previous"):
		camera_rig.switch_target(-1)


func _on_lock_target_changed(target: LockOnTarget) -> void:
	if player != null:
		player.face_target = target
