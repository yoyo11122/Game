class_name ChargerAI
extends EnemyBase
## Readable charging enemy (dinosaurs, lions, bayonet soldiers, mutants).
## CHASE -> WINDUP (stops, glows red) -> ATTACK (straight-line charge) -> RECOVER (open to hits).

var charge_range := 9.0
var charge_speed := 14.0
var charge_time := 0.9
var recover_time := 0.9

var _charge_dir := Vector3.ZERO
var _has_hit := false


func _apply_config(cfg: Dictionary) -> void:
	charge_range = float(cfg.get("charge_range", charge_range))
	charge_speed = float(cfg.get("charge_speed", charge_speed))
	charge_time = float(cfg.get("charge_time", charge_time))
	recover_time = float(cfg.get("recover_time", recover_time))


func _ai_process(delta: float) -> void:
	var to_p := _to_player_flat()
	var dist := to_p.length()
	match state:
		State.CHASE:
			_face_dir(to_p, delta)
			if dist <= charge_range and _cooldown <= 0.0:
				_stop()
				_begin_glow()
				_set_state(State.WINDUP)
			else:
				_move_dir(_chase_direction(to_p, dist), move_speed)
		State.WINDUP:
			_stop()
			_face_dir(to_p, delta, 14.0)
			if state_time >= attack_windup:
				_end_glow()
				_charge_dir = to_p.normalized() if dist > 0.01 else forward()
				_has_hit = false
				_play_sound("attack")
				_set_state(State.ATTACK)
		State.ATTACK:
			_move_dir(_charge_dir, charge_speed)
			if not _has_hit and dist <= attack_range:
				_has_hit = true
				_lunge_visual()
				_hit_player(damage)
			if state_time >= charge_time or (state_time > 0.15 and is_on_wall()):
				_stop()
				_cooldown = attack_cooldown
				_set_state(State.RECOVER)
		State.RECOVER:
			_stop()
			if state_time >= recover_time:
				_set_state(State.CHASE)
		_:
			_set_state(State.CHASE)


## Direction to walk while chasing. FastChargerAI overrides this to flank.
func _chase_direction(to_p: Vector3, _dist: float) -> Vector3:
	return to_p.normalized() + _separation()
