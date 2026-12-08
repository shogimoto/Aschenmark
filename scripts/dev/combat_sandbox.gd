extends Node3D
## Development scene script: shows the player's state as debug text. This is
## not the HUD.

@onready var _player: Player = $Player
@onready var _camera_rig: CameraRig = $CameraRig
@onready var _debug_label: Label = $DebugOverlay/DebugLabel


func _process(_delta: float) -> void:
	var lock_target: LockOnTarget = _camera_rig.get_lock_target()
	var lock_name: String = "-"
	if lock_target != null:
		lock_name = String(lock_target.get_parent().name)
	_debug_label.text = "\n".join([
		"HP %d / %d" % [roundi(_player.health.current), roundi(_player.health.get_max())],
		"Stamina %d / %d" % [roundi(_player.stamina.current), roundi(_player.stamina.get_max())],
		"State %s  Phase %s%s" % [
			Player.State.keys()[_player.state],
			Player.AttackPhase.keys()[_player.attack_phase],
			"  SPRINT" if _player.is_sprinting() else "",
		],
		"I-frames %s" % ("ON" if _player.hurtbox.invulnerable else "off"),
		"Lock-on %s" % lock_name,
		"",
		"WASD / left stick: move    Shift / L3: sprint    Space / B: dodge",
		"LMB / RB: light attack    RMB / RT: heavy attack",
		"Q / R3: lock on    Mouse wheel / D-pad left, right: switch target",
		"R: restore player    Esc: release mouse",
	])


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_R:
		_restore_player()


## Dev helper until checkpoints exist: full health and stamina, back to start.
func _restore_player() -> void:
	_player.health.reset()
	_player.stamina.refill()
	_player.revive()
	_player.global_position = Vector3.ZERO
	_player.velocity = Vector3.ZERO
