class_name SwarmAI
extends EnemyBase
## Slow melee enemy that comes in numbers (zombies). Walks straight at the player,
## spreads out from its neighbours, telegraphs, then bites. Speed varies a little
## per enemy so a horde doesn't move in lock-step.

var speed_variance := 0.2


func _apply_config(cfg: Dictionary) -> void:
	speed_variance = float(cfg.get("speed_variance", speed_variance))


func _on_ready() -> void:
	move_speed *= randf_range(1.0 - speed_variance, 1.0 + speed_variance)
	_cooldown = randf_range(0.2, 1.0)
