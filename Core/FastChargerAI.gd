class_name FastChargerAI
extends ChargerAI
## Fast flanking charger (raptors, wolves, alien stalkers).
## Circles in from the side instead of running straight, then lunges with a short wind-up.

var flank_angle_deg := 55.0
var _side := 1.0
var _side_timer := 0.0


func _apply_config(cfg: Dictionary) -> void:
	super._apply_config(cfg)
	flank_angle_deg = float(cfg.get("flank_angle", flank_angle_deg))


func _on_ready() -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	_side_timer = randf_range(2.0, 4.0)


func _chase_direction(to_p: Vector3, dist: float) -> Vector3:
	_side_timer -= get_physics_process_delta_time()
	if _side_timer <= 0.0:
		_side = -_side
		_side_timer = randf_range(2.0, 4.0)
	# Strong flank when far away, straight in when close.
	var t := clampf((dist - 3.0) / 8.0, 0.0, 1.0)
	var dir := to_p.normalized().rotated(Vector3.UP, deg_to_rad(flank_angle_deg) * _side * t)
	return dir + _separation()
