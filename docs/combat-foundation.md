# Combat foundation

Reference for everything that builds on the player, camera, stamina and
damage code. All balancing values live in `data/*.tres`; the resource scripts
under `scripts/resources/` only define the fields.

## Physics layers

| Layer | Name             | Used by                                   |
|-------|------------------|-------------------------------------------|
| 1     | `world`          | Static level geometry, camera collision   |
| 2     | `player`         | Player body                               |
| 3     | `enemy`          | Enemy bodies                              |
| 4     | `player_hurtbox` | The player's `Hurtbox`                    |
| 5     | `enemy_hurtbox`  | Enemy `Hurtbox` areas                     |

`PhysicsLayers` holds the same values as constants. A `Hitbox` has no layer
and masks the hurtbox layer of the faction it should hurt.

## Components

- `StaminaComponent` (`StaminaData`): `try_spend(cost)`, `can_spend()`,
  `refill()`; signals `stamina_changed`, `depleted`. An action may start
  while any stamina is left; at 0 every spend is refused. Regeneration starts
  `regen_delay` seconds after the last spend.
- `HealthComponent` (`HealthData`): `apply_damage(amount)`, `heal(amount)`,
  `reset()`, `is_dead()`; signals `health_changed`, `damaged`, `died`.
- `PostureComponent` (`PostureData`): `apply_posture_damage(amount)`,
  `is_broken()`, `reset()`; signals `posture_changed`, `posture_broken`,
  `posture_recovered`. The bar fills with posture damage, breaks when full,
  stays broken for `break_duration`, then starts empty again.

## Dealing and taking hits

- `AttackData`: damage, posture damage, stamina cost and frame data in
  seconds (`windup_time`, `active_time`, `recovery_time`).
- `Hitbox` (Area3D): `activate(attack)` / `deactivate()`. While active it
  hits each overlapping `Hurtbox` once. Signal `hit_landed(hit, hurtbox)`.
- `Hurtbox` (Area3D): points at a `HealthComponent` and optionally a
  `PostureComponent`. `invulnerable = true` turns hits into evades. Signals
  `hit_received(hit)` and `hit_evaded(hit)`.
- `HitInfo`: attack, attacker, damage, posture damage, position, direction.

An enemy needs: a body on layer 3, a `Hurtbox` on layer 5 wired to its
components, a `Hitbox` masking layer 4 that it activates during the active
window of its `AttackData`, and a `LockOnTarget` child.
`scenes/dev/training_dummy.tscn` is a minimal example.

## Player

`Player` (`scenes/player/player.tscn`) is driven from outside: set
`move_direction` (world space) and `sprint_held`, call `request_dodge()`,
`request_light_attack()`, `request_heavy_attack()`. Requests are buffered for
`MovementData.input_buffer_time`. States: `MOVE`, `DODGE`, `ATTACK`, `DEAD`;
signals `state_changed`, `dodge_started`, `attack_started`,
`attack_phase_changed`. `revive()` leaves `DEAD`. The components are
reachable as `player.health`, `player.stamina`, `player.hurtbox`.

`PlayerInput` reads the input map and connects a `Player` with a `CameraRig`.

## Camera

`CameraRig` (`scenes/camera/camera_rig.tscn`): set `follow_target`.
`toggle_lock_on()`, `switch_target(direction)`, `release_lock()`,
`get_lock_target()`; signal `lock_target_changed(target)`. Candidates are
enabled `LockOnTarget` nodes in range, in front of the camera and not hidden
behind `world` geometry.
