class_name EnemyFactory
extends RefCounted
## The one entry point CORE uses to create enemies and bosses.
##
##   var e := EnemyFactory.spawn("raptor", $EnemyContainer, spawn_point.global_position)
##   e.died.connect(_on_enemy_died)
##
##   var boss := EnemyFactory.spawn("prehistoric_champion", $BossContainer, pos) as BossAI
##   boss.boss_defeated.connect(_on_boss_defeated)
##   boss.health_changed.connect(hud.set_boss_health)


## Builds a configured enemy that is NOT yet in the tree. Returns null for unknown ids.
static func create(id: String) -> EnemyBase:
	var cfg := EnemyDatabase.get_config(id)
	if cfg.is_empty():
		push_error("EnemyFactory: unknown enemy id '%s'" % id)
		return null
	var e: EnemyBase
	match str(cfg.get("ai", "swarm")):
		"charger":
			e = ChargerAI.new()
		"fast_charger":
			e = FastChargerAI.new()
		"ranged":
			e = RangedAI.new()
		"boss":
			e = BossAI.new()
		"chronarch":
			e = ChronarchAI.new()
		_:
			e = SwarmAI.new()
	e.name = id
	e.setup(cfg)
	return e


## Creates the enemy, adds it under parent at a world position and returns it.
static func spawn(id: String, parent: Node, world_pos: Vector3) -> EnemyBase:
	var e := create(id)
	if e == null or parent == null:
		return null
	if parent is Node3D and (parent as Node3D).is_inside_tree():
		e.position = (parent as Node3D).to_local(world_pos)
	else:
		e.position = world_pos
	parent.add_child(e, true)
	return e
