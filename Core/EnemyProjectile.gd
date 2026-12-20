class_name EnemyProjectile
extends Area3D
## Projectile fired by enemies/bosses. Damages the node in group "player" on contact.
## Supports straight shots, lobbed grenades (gravity_scale + explode_radius) and
## homing magic orbs (homing > 0). Built entirely in code: no scene needed.

var velocity := Vector3.ZERO
var damage := 10.0
var color := Color(1.0, 0.8, 0.3)
var radius := 0.15
var lifetime := 5.0
var gravity_scale := 0.0
var homing := 0.0 # turn rate toward the player (0 = straight)
var explode_radius := 0.0 # > 0 = area damage on impact
var shooter: Node = null

var _age := 0.0
var _done := false


func _ready() -> void:
	collision_layer = EnemyBase.LAYER_ENEMY_PROJECTILE
	collision_mask = EnemyBase.LAYER_WORLD | EnemyBase.LAYER_PLAYER
	monitorable = false

	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = radius
	cs.shape = sph
	add_child(cs)

	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	m.material = mat
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if homing > 0.0:
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null:
			var desired := (p.global_position + Vector3.UP * EnemyBase.AIM_HEIGHT - global_position).normalized() * velocity.length()
			velocity = velocity.slerp(desired, clampf(homing * delta, 0.0, 1.0))
	velocity.y -= EnemyBase.GRAVITY * gravity_scale * delta
	global_position += velocity * delta
	if _age >= lifetime:
		_impact(null)


func _on_body_entered(body: Node) -> void:
	if _done or body == shooter:
		return
	_impact(body)


func _impact(body: Node) -> void:
	_done = true
	var src: Node = shooter if is_instance_valid(shooter) else null
	if explode_radius > 0.0:
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null and p.global_position.distance_to(global_position) <= explode_radius + 0.6:
			EnemyBase.deal_damage(p, damage, src)
		EnemyBase.burst_at.call_deferred(get_parent(), global_position, explode_radius, color)
	elif body != null and body.is_in_group("player"):
		EnemyBase.deal_damage(body, damage, src)
	queue_free()
