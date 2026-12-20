class_name RangedAI
extends EnemyBase
## Ranged enemy (WWI riflemen, alien drones). Keeps a preferred distance, strafes,
## stops and glows before firing so the player can react, then fires projectiles.

var preferred_min := 7.0
var preferred_max := 14.0
var fire_range := 24.0
var projectile_speed := 18.0
var projectile_color := Color(1.0, 0.85, 0.3)
var projectile_size := 0.14
var shots_per_attack := 1
var spread_deg := 0.0

var _strafe_dir := 1.0
var _strafe_timer := 0.0


func _apply_config(cfg: Dictionary) -> void:
	preferred_min = float(cfg.get("preferred_min", preferred_min))
	preferred_max = float(cfg.get("preferred_max", preferred_max))
	fire_range = float(cfg.get("fire_range", fire_range))
	projectile_speed = float(cfg.get("projectile_speed", projectile_speed))
	projectile_color = cfg.get("projectile_color", projectile_color)
	projectile_size = float(cfg.get("projectile_size", projectile_size))
	shots_per_attack = int(cfg.get("shots", shots_per_attack))
	spread_deg = float(cfg.get("spread", spread_deg))


func _on_ready() -> void:
	_strafe_dir = 1.0 if randf() < 0.5 else -1.0
	_cooldown = randf_range(0.8, 2.0)


func _ai_process(delta: float) -> void:
	var to_p := _to_player_flat()
	var dist := to_p.length()
	match state:
		State.CHASE:
			_face_dir(to_p, delta)
			_strafe_timer -= delta
			if _strafe_timer <= 0.0:
				_strafe_dir = -_strafe_dir
				_strafe_timer = randf_range(1.2, 2.5)
			var fwd := to_p.normalized()
			var move := fwd.cross(Vector3.UP) * _strafe_dir * 0.7
			if dist > preferred_max:
				move += fwd
			elif dist < preferred_min:
				move -= fwd
			_move_dir(move + _separation(), move_speed)
			if dist <= fire_range and _cooldown <= 0.0:
				_stop()
				_begin_glow(Color(1.0, 0.9, 0.2))
				_set_state(State.WINDUP)
		State.WINDUP:
			_stop()
			_face_dir(to_p, delta, 14.0)
			if state_time >= attack_windup:
				_end_glow()
				_fire()
				_cooldown = attack_cooldown * randf_range(0.8, 1.2)
				_set_state(State.RECOVER)
		State.RECOVER:
			_stop()
			if state_time >= 0.3:
				_set_state(State.CHASE)
		_:
			_set_state(State.CHASE)


func _fire() -> void:
	_play_sound("attack")
	var from := muzzle_position()
	var aim := aim_at_player(from)
	for i in shots_per_attack:
		var offset := 0.0
		if shots_per_attack > 1:
			offset = lerpf(-spread_deg, spread_deg, float(i) / float(shots_per_attack - 1))
		fire_projectile(aim.rotated(Vector3.UP, deg_to_rad(offset)), projectile_speed,
				damage, projectile_color, projectile_size)
