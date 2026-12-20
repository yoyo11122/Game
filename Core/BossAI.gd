class_name BossAI
extends EnemyBase
## One reusable boss controller for all five era champions (and the base of the Chronarch).
## Behaviour comes from data in EnemyDatabase.BOSSES:
##   "phases": [ {name, attacks, summon_ids, speed_mult, color, hover, at}, ... ]
## Each phase lists which attacks the boss may use. "at" is the health ratio that
## starts that phase (phase 1 has none). Between phases the boss staggers and is invulnerable.
##
## FSM: CHASE (reposition) -> ATTACK [windup -> active -> recover] -> CHASE ...  STAGGER on phase change.
## Attack choice adapts to the player: it remembers how far away the player tends to
## fight and prefers close attacks against brawlers and ranged attacks against campers.

signal phase_changed(phase: int, phase_name: String)
signal boss_defeated(boss: BossAI)

## windup / recover in seconds. range: which player distance the attack is good against.
const ATTACKS := {
	"charge": {"windup": 0.8, "recover": 0.9, "range": "any"},
	"stomp": {"windup": 1.0, "recover": 0.8, "range": "close"},
	"volley": {"windup": 0.6, "recover": 0.6, "range": "far"},
	"burst": {"windup": 0.5, "recover": 0.6, "range": "far"},
	"ring": {"windup": 0.9, "recover": 0.8, "range": "any"},
	"grenade": {"windup": 0.6, "recover": 0.7, "range": "far"},
	"orbs": {"windup": 0.7, "recover": 0.7, "range": "far"},
	"summon": {"windup": 1.0, "recover": 0.6, "range": "any"},
	"blink": {"windup": 0.5, "recover": 0.3, "range": "close"},
}

var boss_name := "Champion"
var phases: Array = []
var phase := 1
var attack_gap := 1.4
var preferred_range := 3.0
var stagger_time := 1.2
var charge_speed := 16.0
var charge_time := 1.0
var stomp_radius := 5.0
var projectile_speed := 18.0
var projectile_damage := 10.0
var projectile_color := Color(1.0, 0.55, 0.2)
var grenade_color := Color(1.0, 0.4, 0.1)
var max_minions := 6
var arena_radius := 14.0

var current_attack := ""
var _stage := 0 # 0 windup, 1 active, 2 recover
var _shots_left := 0
var _shot_timer := 0.0
var _charges_left := 0
var _charge_dir := Vector3.ZERO
var _has_hit := false
var _last_attack := ""
var _minions: Array = []
var _dist_memory := 8.0
var _home := Vector3.ZERO


func _apply_config(cfg: Dictionary) -> void:
	boss_name = str(cfg.get("name", boss_name))
	phases = cfg.get("phases", [{"name": "", "attacks": ["charge"]}])
	attack_gap = float(cfg.get("attack_gap", attack_gap))
	preferred_range = float(cfg.get("preferred_range", preferred_range))
	stagger_time = float(cfg.get("stagger_time", stagger_time))
	charge_speed = float(cfg.get("charge_speed", charge_speed))
	charge_time = float(cfg.get("charge_time", charge_time))
	stomp_radius = float(cfg.get("stomp_radius", stomp_radius))
	projectile_speed = float(cfg.get("projectile_speed", projectile_speed))
	projectile_damage = float(cfg.get("projectile_damage", damage * 0.6))
	projectile_color = cfg.get("projectile_color", projectile_color)
	grenade_color = cfg.get("grenade_color", grenade_color)
	max_minions = int(cfg.get("max_minions", max_minions))
	arena_radius = float(cfg.get("arena_radius", arena_radius))


func _on_ready() -> void:
	add_to_group("bosses")
	_home = global_position
	_cooldown = 0.0
	_apply_phase_settings()


# =====================================================================
# FSM
# =====================================================================
func _ai_process(delta: float) -> void:
	var to_p := _to_player_flat()
	var dist := to_p.length()
	_dist_memory = lerpf(_dist_memory, dist, clampf(delta * 0.3, 0.0, 1.0))

	match state:
		State.STAGGER:
			_stop()
			if state_time >= stagger_time:
				invulnerable = false
				_end_glow()
				_set_state(State.CHASE)
		State.CHASE:
			_reposition(delta, to_p, dist)
			if state_time >= attack_gap / speed_multiplier:
				_start_attack(_pick_attack())
		State.ATTACK:
			_run_attack(delta, to_p, dist)
		_:
			_set_state(State.CHASE)


func _reposition(delta: float, to_p: Vector3, dist: float) -> void:
	_face_dir(to_p, delta, 6.0)
	var fwd := to_p.normalized()
	var move := Vector3.ZERO
	if dist > preferred_range + 1.0:
		move = fwd
	elif dist < preferred_range - 1.5:
		move = -fwd
	else:
		move = fwd.cross(Vector3.UP) * 0.6
	_move_dir(move, move_speed)


func _current_phase() -> Dictionary:
	if phases.is_empty():
		return {}
	return phases[clampi(phase - 1, 0, phases.size() - 1)]


## Value from the current phase, falling back to the boss config, then to default.
func _pv(key: String, default_value):
	var p := _current_phase()
	if p.has(key):
		return p[key]
	return config.get(key, default_value)


func _pick_attack() -> String:
	var pool: Array = _pv("attacks", ["charge"])
	var player_is_close := _dist_memory < 7.0
	var weighted: Array = []
	for a in pool:
		if not ATTACKS.has(a):
			continue
		if a == "summon" and _alive_minions() >= max_minions:
			continue
		if a == _last_attack and pool.size() > 1:
			continue
		var w := 2
		match ATTACKS[a]["range"]:
			"close":
				w = 4 if player_is_close else 1
			"far":
				w = 1 if player_is_close else 4
		for i in w:
			weighted.append(a)
	if weighted.is_empty():
		return str(pool[0]) if not pool.is_empty() else "charge"
	return str(weighted.pick_random())


func _start_attack(attack: String) -> void:
	current_attack = attack
	_stage = 0
	_has_hit = false
	_set_state(State.ATTACK)
	_begin_glow()
	match attack:
		"stomp":
			spawn_ground_marker(global_position, stomp_radius, _windup_of(attack))
		"charge":
			_charges_left = int(_pv("charge_count", 1))


func _windup_of(attack: String) -> float:
	return float(ATTACKS[attack]["windup"]) / speed_multiplier


func _run_attack(delta: float, to_p: Vector3, dist: float) -> void:
	match _stage:
		0:
			_stop()
			_face_dir(to_p, delta, 12.0)
			if state_time >= _windup_of(current_attack):
				_end_glow()
				_stage = 1
				state_time = 0.0
				_execute_attack(to_p, dist)
		1:
			if _attack_active(delta, to_p, dist):
				_stage = 2
				state_time = 0.0
		2:
			_stop()
			if state_time >= float(ATTACKS[current_attack]["recover"]) / speed_multiplier:
				_last_attack = current_attack
				current_attack = ""
				_set_state(State.CHASE)


## Called once when the windup ends.
func _execute_attack(to_p: Vector3, dist: float) -> void:
	_play_sound("attack")
	_shot_timer = 0.0
	match current_attack:
		"charge":
			_charge_dir = to_p.normalized() if dist > 0.01 else forward()
			_has_hit = false
		"stomp":
			_lunge_visual()
			spawn_burst(global_position + Vector3.UP * 0.3, stomp_radius, Color(1.0, 0.6, 0.3))
			if dist <= stomp_radius and player != null and absf(player.global_position.y - _ground_y) < 1.5:
				_hit_player(damage)
		"volley":
			_shots_left = 3
		"burst":
			_shots_left = 8
		"ring":
			_shots_left = 2
		"grenade":
			_shots_left = 3
		"orbs":
			_shots_left = 3
		"summon":
			_do_summon()
		"blink":
			_do_blink()


## Runs every frame while the attack is active. Return true when it has finished.
func _attack_active(delta: float, to_p: Vector3, dist: float) -> bool:
	match current_attack:
		"charge":
			_move_dir(_charge_dir, charge_speed)
			if not _has_hit and dist <= attack_range + 0.6:
				_has_hit = true
				_hit_player(damage)
			if state_time >= charge_time or (state_time > 0.15 and is_on_wall()):
				_stop()
				_charges_left -= 1
				if _charges_left > 0:
					# Chain another charge with a shorter windup.
					_stage = 0
					state_time = _windup_of("charge") * 0.5
					_begin_glow()
					return false
				return true
			return false
		"volley", "burst", "ring", "grenade", "orbs":
			_stop()
			_face_dir(to_p, delta, 10.0)
			_shot_timer -= delta
			if _shot_timer <= 0.0 and _shots_left > 0:
				_fire_wave(current_attack)
				_shots_left -= 1
				_shot_timer = _shot_interval(current_attack)
			return _shots_left <= 0
	return true


func _shot_interval(attack: String) -> float:
	match attack:
		"burst":
			return 0.12
		"volley":
			return 0.35
		"ring":
			return 0.5
		"grenade":
			return 0.3
		"orbs":
			return 0.4
	return 0.3


# =====================================================================
# Attack payloads
# =====================================================================
func _fire_wave(attack: String) -> void:
	var from := muzzle_position()
	var aim := aim_at_player(from)
	match attack:
		"volley": # fan of 5
			for i in 5:
				var a := deg_to_rad(lerpf(-20.0, 20.0, i / 4.0))
				fire_projectile(aim.rotated(Vector3.UP, a), projectile_speed, projectile_damage, projectile_color, 0.18)
		"burst": # fast aimed stream
			var jitter := deg_to_rad(randf_range(-3.0, 3.0))
			fire_projectile(aim.rotated(Vector3.UP, jitter), projectile_speed * 1.2, projectile_damage * 0.6, projectile_color, 0.12)
		"ring": # 360 degrees at chest height, dodge through the gaps
			var count := 14
			var origin := Vector3(global_position.x, _ground_y + AIM_HEIGHT + 0.2, global_position.z)
			var offset := randf() * TAU
			for i in count:
				var ang := offset + TAU * i / count
				fire_projectile(Vector3(cos(ang), 0, sin(ang)), projectile_speed * 0.6, projectile_damage, projectile_color, 0.22, {}, origin)
		"grenade": # lobbed, explodes where the red circle is
			if player == null:
				return
			var target := player.global_position + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
			target.y = _ground_y
			var t := 1.1
			var v := (target - from) / t
			v.y += 0.5 * EnemyBase.GRAVITY * t
			spawn_ground_marker(target, 2.5, t, grenade_color)
			fire_projectile(v, v.length(), projectile_damage * 1.5, grenade_color, 0.25,
					{"gravity_scale": 1.0, "explode_radius": 2.5, "lifetime": t + 0.6})
		"orbs": # slow homing magic
			var side := deg_to_rad(randf_range(-35.0, 35.0))
			fire_projectile(aim.rotated(Vector3.UP, side), 7.0, projectile_damage, Color(0.8, 0.4, 1.0), 0.35,
					{"homing": 1.6, "lifetime": 6.0})


func _do_summon() -> void:
	var ids: Array = _pv("summon_ids", [])
	if ids.is_empty():
		return
	var count := int(_pv("summon_count", 3))
	var container := get_parent()
	for i in count:
		if _alive_minions() >= max_minions:
			break
		var ang := TAU * i / count + randf() * 0.5
		var pos := global_position + Vector3(cos(ang), 0.0, sin(ang)) * (2.5 + body_scale)
		pos.y = _ground_y + 0.1
		var e := EnemyFactory.spawn(str(ids.pick_random()), container, pos)
		if e != null:
			_minions.append(e)
			spawn_burst(pos + Vector3.UP, 1.2, Color(0.7, 0.3, 1.0))


func _do_blink() -> void:
	if player == null:
		return
	spawn_burst(global_position + Vector3.UP, 1.5, Color(0.7, 0.3, 1.0))
	var ang := randf() * TAU
	var target := player.global_position + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(8.0, 12.0)
	var from_home := target - _home
	from_home.y = 0.0
	if from_home.length() > arena_radius:
		target = _home + from_home.normalized() * arena_radius
	target.y = global_position.y
	global_position = target
	spawn_burst(global_position + Vector3.UP, 1.5, Color(0.7, 0.3, 1.0))


func _alive_minions() -> int:
	var alive: Array = []
	for m in _minions:
		if is_instance_valid(m) and not m.is_dead:
			alive.append(m)
	_minions = alive
	return alive.size()


# =====================================================================
# Phases
# =====================================================================
func _on_damaged(_amount: float, _source: Node) -> void:
	if phase >= phases.size():
		return
	var next: Dictionary = phases[phase] # phase is 1-based, so this is the next phase
	if health / max_health <= float(next.get("at", 0.0)):
		_enter_phase(phase + 1)


func _enter_phase(p: int) -> void:
	phase = p
	current_attack = ""
	invulnerable = true
	_stop()
	_set_state(State.STAGGER)
	_begin_glow(Color(1, 1, 1))
	_apply_phase_settings()
	_play_sound("phase")
	spawn_burst(global_position + Vector3.UP, 3.0, body_color)
	phase_changed.emit(phase, str(_current_phase().get("name", "")))
	_on_phase_entered(phase)


func _apply_phase_settings() -> void:
	var p := _current_phase()
	speed_multiplier = float(p.get("speed_mult", 1.0))
	hover_height = float(p.get("hover", config.get("hover", 0.0)))
	if p.has("color"):
		set_body_color(p["color"])


## Override for extra phase effects (ChronarchAI uses this).
func _on_phase_entered(_p: int) -> void:
	pass


func _on_died() -> void:
	for m in _minions:
		if is_instance_valid(m) and not m.is_dead:
			m.die()
	_minions.clear()
	boss_defeated.emit(self)
