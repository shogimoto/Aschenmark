class_name Hurtbox
extends Area3D
## Area that can be hit by a Hitbox. Routes hits into the health and posture
## components of its entity and reports them through signals.
##
## Put it on the hurtbox layer of its faction (see PhysicsLayers); it does
## not need to monitor anything itself.

## A hit went through. Health and posture are already updated.
signal hit_received(hit: HitInfo)
## A hit touched the hurtbox during invulnerability (e.g. dodge i-frames).
signal hit_evaded(hit: HitInfo)

@export var health: HealthComponent
## Optional. Entities without a posture bar leave this empty.
@export var posture: PostureComponent

## While true, hits are evaded instead of received.
var invulnerable: bool = false


## True if a hit can currently go through.
func can_be_hit() -> bool:
	return not invulnerable and not (health != null and health.is_dead())


## Applies the hit. Returns false if it was evaded or the entity is dead.
func receive_hit(hit: HitInfo) -> bool:
	if health != null and health.is_dead():
		return false
	if invulnerable:
		hit_evaded.emit(hit)
		return false
	if posture != null:
		posture.apply_posture_damage(hit.posture_damage)
	if health != null:
		health.apply_damage(hit.damage)
	hit_received.emit(hit)
	return true
