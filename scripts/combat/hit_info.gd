class_name HitInfo
extends RefCounted
## Everything a receiver needs to know about one hit.

var attack: AttackData
## Entity that dealt the hit (the root node of the attacker).
var attacker: Node3D
var damage: float = 0.0
var posture_damage: float = 0.0
## World position of the hitbox at the moment of the hit.
var position: Vector3 = Vector3.ZERO
## Horizontal, normalised direction from attacker to receiver.
var direction: Vector3 = Vector3.ZERO
