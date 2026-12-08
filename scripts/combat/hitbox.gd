class_name Hitbox
extends Area3D
## Area that deals an attack to every Hurtbox it overlaps while active.
##
## Each hurtbox is hit at most once per activation. A hurtbox that is
## invulnerable when first touched is not marked as hit, so a dodge that ends
## inside a still active hitbox gets hit: i-frames have to cover the attack.
##
## Set the collision mask to the hurtbox layer of the opposing faction.

## The hit went through on the given hurtbox.
signal hit_landed(hit: HitInfo, hurtbox: Hurtbox)

## Entity that owns this hitbox. Defaults to the scene owner.
@export var attacker: Node3D
## Optional placeholder visual, shown only while the hitbox is active.
@export var debug_visual: Node3D

var _attack: AttackData
var _already_hit: Dictionary[Hurtbox, bool] = {}
var _already_evaded: Dictionary[Hurtbox, bool] = {}


func _ready() -> void:
	if attacker == null:
		attacker = owner as Node3D
	if debug_visual != null:
		debug_visual.visible = false


func _physics_process(_delta: float) -> void:
	if is_active():
		_hit_overlapping()


func is_active() -> bool:
	return _attack != null


func activate(attack: AttackData) -> void:
	_attack = attack
	_already_hit.clear()
	_already_evaded.clear()
	if debug_visual != null:
		debug_visual.visible = true


func deactivate() -> void:
	_attack = null
	if debug_visual != null:
		debug_visual.visible = false


func _hit_overlapping() -> void:
	for area: Area3D in get_overlapping_areas():
		var hurtbox: Hurtbox = area as Hurtbox
		if hurtbox == null or _already_hit.has(hurtbox):
			continue
		if hurtbox.invulnerable and _already_evaded.has(hurtbox):
			continue
		var hit: HitInfo = _build_hit(hurtbox)
		if hurtbox.receive_hit(hit):
			_already_hit[hurtbox] = true
			hit_landed.emit(hit, hurtbox)
		elif hurtbox.invulnerable:
			_already_evaded[hurtbox] = true
		if not is_active():
			return


func _build_hit(hurtbox: Hurtbox) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.attack = _attack
	hit.attacker = attacker
	hit.damage = _attack.damage
	hit.posture_damage = _attack.posture_damage
	hit.position = global_position
	var origin: Vector3 = attacker.global_position if attacker != null else global_position
	var offset: Vector3 = hurtbox.global_position - origin
	offset.y = 0.0
	hit.direction = offset.normalized()
	return hit
