# Integration Notes

CORE owns this file. Sections below were added by other teams and must be confirmed by CORE.

## Enemies & Bosses (added by enemy work, needs CORE sign-off)

### Files
| File | What it is |
|---|---|
| `scripts/enemies/EnemyBase.gd` | Health, damage, gravity/hover, telegraph glow, hit flash, death, placeholder visuals, projectile helpers. Default AI = walk + bite. |
| `scripts/enemies/SwarmAI.gd` | Zombies: slow, varied speed, spread out, bite. |
| `scripts/enemies/ChargerAI.gd` | Wind-up (glows red) → straight-line charge → recovery window. |
| `scripts/enemies/FastChargerAI.gd` | Charger that flanks from the side, shorter wind-up. |
| `scripts/enemies/RangedAI.gd` | Keeps distance, strafes, glows yellow, fires projectiles. |
| `scripts/enemies/EnemyProjectile.gd` | Straight / lobbed-explosive / homing projectile (Area3D, built in code). |
| `scripts/enemies/EnemyDatabase.gd` | **All stats.** Tune balance here. |
| `scripts/enemies/EnemyFactory.gd` | `create(id)` / `spawn(id, parent, world_pos)`. |
| `scripts/bosses/BossAI.gd` | Reusable data-driven boss FSM for era champions. |
| `scripts/bosses/ChronarchAI.gd` | Final boss: 3-phase FSM (Echoes / The Hunt / Convergence). |

No `.tscn` files are needed: enemies build their own collision and placeholder meshes.

### What the PLAYER must provide (CORE)
- Player node is in group **`"player"`**.
- Player has **`take_damage(amount: float, source: Node = null)`** (a 1-argument version also works).
- Player body on **physics layer 2**. Player weapons hit enemies by calling `take_damage(amount, source)` on the collider (enemies are `CharacterBody3D`, layer 3).
- The player node's origin should be at its feet (enemies aim at origin + 0.9 m). If it is at the capsule centre it still works.
- Invulnerability frames after a hit are the player's job (README section 5).

### Physics layers
| Layer | Bit value | Used by |
|---|---|---|
| 1 | 1 | World (floor, walls, props) |
| 2 | 2 | Player |
| 3 | 4 | Enemies + bosses |
| 4 | 8 | Enemy projectiles (mask: world + player) |

### Spawning API
```gdscript
var e := EnemyFactory.spawn("raptor", $EnemyContainer, spawn_point.global_position)
e.died.connect(_on_enemy_died)            # died(enemy: EnemyBase)

var boss := EnemyFactory.spawn(era.boss_id, $BossContainer, pos) as BossAI
boss.boss_defeated.connect(_on_boss_defeated)   # boss_defeated(boss: BossAI)
boss.health_changed.connect(_on_boss_health)    # health_changed(current: float, maximum: float)
boss.phase_changed.connect(_on_boss_phase)      # phase_changed(phase: int, phase_name: String)
# boss.boss_name, boss.max_health, boss.health are readable for the boss bar.
```
- Wave-clear check: count `get_tree().get_nodes_in_group("enemies")`. Dying enemies leave the group immediately. Bosses are also in group `"bosses"`.
- Boss summons are added to the boss's parent and are in `"enemies"`. When the boss dies its summons die too.
- Projectiles and effects are added to `get_tree().current_scene` (not to the containers).
- Unknown id → `push_error` and `null`.

### IDs for the era config (`enemy_types` / `boss_id`)
| Era | enemy_types | boss_id |
|---|---|---|
| 1 Prehistoric | `dinosaur_charger`, `raptor` | `prehistoric_champion` (T-Rex Alpha) |
| 2 Rome | `lion`, `wolf` | `roman_champion` (Lion of the Colosseum) |
| 3 WWI | `rifleman`, `bayonet_soldier` | `wwi_champion` (Iron Commander) |
| 4 Space | `alien_drone`, `alien_stalker` | `space_champion` (Xenarch Overlord) |
| 5 Zombies | `zombie`, `mutant` | `zombie_champion` (The Abomination) |
| 6 Convergence | any mix of the above | `chronarch` |

### For ASSETS / SOUND
- Real model: add `"model_scene": "res://assets/models/raptor.glb"` (and optional `"model_scale"`) to that id in `EnemyDatabase.gd`. Model must face **-Z**. Telegraph/hit flashes still work on imported meshes.
- Sounds: `"sounds": {"attack": path or [paths], "hurt": ..., "death": ..., "phase": ...}`. Missing files are skipped silently. Currently a local `AudioStreamPlayer3D` per enemy; switch to `AudioManager` once CORE publishes it.

### Known limits
- No navmesh: enemies steer straight at the player. Keep the arena open; tall props can block chargers (they stop when they hit a wall).
- Boss "blink" teleports within `arena_radius` (14 m) of where the boss spawned; spawn bosses near the arena centre.
- Tested headless in Godot 4.5.1 (not 4.8) with a mock player: all 10 enemies and 6 bosses damage the player, phases trigger, all bosses can be defeated. Visuals not yet checked in a rendered window.
