class_name EnemyBase
extends CharacterBody3D
## Shared logic for every enemy and boss in ECHOES OF WAR.
##
## Create enemies with EnemyFactory (it calls setup() before adding to the tree).
## Damage IN : enemy.take_damage(amount, source)      <- player weapons call this
## Damage OUT: player.take_damage(amount, self)       <- player must be in group "player"
##
## Default behaviour (used by SwarmAI): walk to the player, telegraph, then bite.

signal died(enemy: EnemyBase)
signal health_changed(current: float, maximum: float)

enum State { CHASE, WINDUP, ATTACK, RECOVER, STAGGER }

const GRAVITY := 20.0
# Physics layers (bit values). Layer 1 world, 2 player, 3 enemies, 4 enemy projectiles.
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_ENEMY_PROJECTILE := 8
## Height above the player's origin that enemies aim at.
const AIM_HEIGHT := 0.9
const TELEGRAPH_COLOR := Color(1.0, 0.25, 0.1)

# ---------- configured stats (set by setup) ----------
var enemy_id := ""
var display_name := "Enemy"
var max_health := 30.0
var move_speed := 4.0
var damage := 10.0
var attack_range := 1.8
var attack_windup := 0.5
var attack_cooldown := 1.2
var body_color := Color(0.6, 0.4, 0.2)
var body_scale := 1.0
var body_shape := "humanoid" # humanoid | beast | drone
var model_scene := "" # optional res:// path to a .glb/.tscn that replaces the placeholder
var model_scale := 1.0
var sounds: Dictionary = {} # keys: attack, hurt, death, phase -> res:// audio paths
var config: Dictionary = {}

# ---------- runtime ----------
var health := 30.0
var player: Node3D = null
var is_dead := false
var invulnerable := false
var state: State = State.CHASE
var state_time := 0.0
var hover_height := 0.0
var speed_multiplier := 1.0

var _cooldown := 0.5
var _visual_root: Node3D
var _body_material: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _overlay: StandardMaterial3D
var _overlay_on := false
var _flash_time := 0.0
var _glowing := false
var _glow_color := TELEGRAPH_COLOR
var _audio: AudioStreamPlayer3D
var _stream_cache: Dictionary = {}
var _ground_y := 0.0
var _ground_known := false


# =====================================================================
# Setup
# =====================================================================
func setup(cfg: Dictionary) -> void:
	config = cfg
	enemy_id = str(cfg.get("id", enemy_id))
	display_name = str(cfg.get("name", display_name))
	max_health = float(cfg.get("health", max_health))
	move_speed = float(cfg.get("speed", move_speed))
	damage = float(cfg.get("damage", damage))
	attack_range = float(cfg.get("attack_range", attack_range))
	attack_windup = float(cfg.get("windup", attack_windup))
	attack_cooldown = float(cfg.get("cooldown", attack_cooldown))
	body_color = cfg.get("color", body_color)
	body_scale = float(cfg.get("scale", body_scale))
	body_shape = str(cfg.get("shape", body_shape))
	model_scene = str(cfg.get("model_scene", model_scene))
	model_scale = float(cfg.get("model_scale", model_scale))
	sounds = cfg.get("sounds", sounds)
	hover_height = float(cfg.get("hover", hover_height))
	health = max_health
	_apply_config(cfg)


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD | LAYER_PLAYER | LAYER_ENEMY
	floor_snap_length = 0.3
	health = max_health

	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(1, 1, 1, 0)

	_build_collision()
	_build_visuals()

	_audio = AudioStreamPlayer3D.new()
	_audio.max_distance = 45.0
	_audio.position.y = 1.0 * body_scale
	add_child(_audio)

	_find_player()
	_on_ready()


# =====================================================================
# Main loop
# =====================================================================
func _physics_process(delta: float) -> void:
	if is_dead:
		return
	state_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)

	if not _ground_known:
		_ground_y = global_position.y
		_ground_known = true

	if hover_height > 0.0:
		velocity.y = (_ground_y + hover_height - global_position.y) * 4.0
	elif is_on_floor():
		_ground_y = global_position.y
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	if not is_instance_valid(player):
		player = null
		_find_player()
	if player == null:
		_stop()
	else:
		_ai_process(delta)
	move_and_slide()


func _process(delta: float) -> void:
	if _flash_time > 0.0:
		_flash_time -= delta
		if _flash_time <= 0.0:
			_refresh_overlay()
	elif _glowing:
		var a := 0.3 + 0.25 * sin(Time.get_ticks_msec() * 0.03)
		_overlay.albedo_color = Color(_glow_color.r, _glow_color.g, _glow_color.b, a)


## Default AI: chase -> telegraph -> bite. Overridden by other AI types.
func _ai_process(delta: float) -> void:
	var to_p := _to_player_flat()
	var dist := to_p.length()
	match state:
		State.CHASE:
			_face_dir(to_p, delta)
			if dist <= attack_range and _cooldown <= 0.0:
				_stop()
				_begin_glow()
				_set_state(State.WINDUP)
			else:
				_move_dir(to_p.normalized() + _separation(), move_speed)
		State.WINDUP:
			_stop()
			_face_dir(to_p, delta, 14.0)
			if state_time >= attack_windup:
				_end_glow()
				_lunge_visual()
				_play_sound("attack")
				if dist <= attack_range * 1.3:
					_hit_player(damage)
				_cooldown = attack_cooldown
				_set_state(State.RECOVER)
		State.RECOVER:
			_stop()
			if state_time >= 0.35:
				_set_state(State.CHASE)
		_:
			_set_state(State.CHASE)


# =====================================================================
# Virtual hooks for subclasses
# =====================================================================
func _apply_config(_cfg: Dictionary) -> void:
	pass

func _on_ready() -> void:
	pass

func _on_damaged(_amount: float, _source: Node) -> void:
	pass

func _on_died() -> void:
	pass


# =====================================================================
# Damage
# =====================================================================
func take_damage(amount: float, source: Node = null) -> void:
	if is_dead or invulnerable or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	_flash(Color(1, 1, 1, 0.75), 0.1)
	_play_sound("hurt")
	if health <= 0.0:
		die()
	else:
		_on_damaged(amount, source)


func die() -> void:
	if is_dead:
		return
	is_dead = true
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	_glowing = false
	_flash_time = 0.0
	_set_overlay(false)
	_play_sound("death")
	_on_died()
	died.emit(self)
	var tw := create_tween()
	tw.tween_property(_visual_root, "scale", Vector3(1.3, 0.05, 1.3), 0.4)
	tw.tween_interval(0.3)
	tw.tween_callback(queue_free)


func _hit_player(amount: float) -> void:
	if is_instance_valid(player):
		EnemyBase.deal_damage(player, amount, self)


## Calls take_damage on a target, with or without the source argument.
static func deal_damage(target: Node, amount: float, source: Node) -> void:
	if target == null or not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	var argc := 1
	for m in target.get_method_list():
		if m["name"] == "take_damage":
			argc = (m["args"] as Array).size()
			break
	if argc >= 2:
		target.take_damage(amount, source if is_instance_valid(source) else null)
	else:
		target.take_damage(amount)


# =====================================================================
# Movement helpers
# =====================================================================
func _find_player() -> void:
	if not is_inside_tree():
		return
	player = get_tree().get_first_node_in_group("player") as Node3D


func _to_player_flat() -> Vector3:
	if player == null:
		return Vector3.ZERO
	var d := player.global_position - global_position
	d.y = 0.0
	return d


func _dist_to_player() -> float:
	return _to_player_flat().length()


func _face_dir(dir: Vector3, delta: float, turn_speed: float = 8.0) -> void:
	if Vector2(dir.x, dir.z).length_squared() < 0.0001:
		return
	var yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(turn_speed * delta, 0.0, 1.0))


func _move_dir(dir: Vector3, speed: float) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() > 0.0001:
		d = d.normalized()
	d *= speed * speed_multiplier
	velocity.x = d.x
	velocity.z = d.z


func _stop() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1.5)
	velocity.z = move_toward(velocity.z, 0.0, 1.5)


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


## Push away from nearby enemies so groups don't stack on one spot.
func _separation() -> Vector3:
	var push := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not (e is Node3D):
			continue
		var d: Vector3 = global_position - (e as Node3D).global_position
		d.y = 0.0
		var l := d.length()
		if l > 0.01 and l < 1.6:
			push += d / l * (1.6 - l)
	return push


func forward() -> Vector3:
	return -global_transform.basis.z


func muzzle_position() -> Vector3:
	return global_position + Vector3.UP * (1.2 * body_scale) + forward() * (0.7 * body_scale)


func aim_at_player(from: Vector3) -> Vector3:
	if player == null:
		return forward()
	return (player.global_position + Vector3.UP * AIM_HEIGHT - from).normalized()


# =====================================================================
# Projectiles & effects
# =====================================================================
func fire_projectile(direction: Vector3, speed: float, dmg: float, color: Color,
		size: float = 0.15, opts: Dictionary = {}, from = null) -> EnemyProjectile:
	var p := EnemyProjectile.new()
	p.velocity = direction.normalized() * speed
	p.damage = dmg
	p.color = color
	p.radius = size
	p.shooter = self
	for k in opts:
		p.set(k, opts[k])
	_effects_root().add_child(p)
	p.global_position = from if from != null else muzzle_position()
	return p


func _effects_root() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null else get_tree().root


## A short expanding sphere, used for stomps, explosions, summons.
func spawn_burst(pos: Vector3, radius: float, color: Color) -> void:
	EnemyBase.burst_at(_effects_root(), pos, radius, color)


static func burst_at(root: Node, pos: Vector3, radius: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 12
	m.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.6)
	m.material = mat
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.2
	root.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, radius * 0.4, radius), 0.25)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.chain().tween_callback(mi.queue_free)


## Flat red circle on the ground that warns where an attack will land.
func spawn_ground_marker(pos: Vector3, radius: float, duration: float,
		color: Color = TELEGRAPH_COLOR) -> void:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = 0.05
	m.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.15)
	m.material = mat
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effects_root().add_child(mi)
	mi.global_position = Vector3(pos.x, _ground_y + 0.05, pos.z)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.55, duration)
	tw.tween_callback(mi.queue_free)


# =====================================================================
# Visuals (placeholder primitives until the ASSETS team delivers models)
# =====================================================================
func _build_collision() -> void:
	for c in get_children():
		if c is CollisionShape3D:
			return
	var cs := CollisionShape3D.new()
	var s := body_scale
	if body_shape == "beast":
		var box := BoxShape3D.new()
		box.size = Vector3(0.9, 1.1, 1.8) * s
		cs.shape = box
		cs.position = Vector3(0, 0.55 * s, 0)
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45 * s
		cap.height = 1.8 * s
		cs.shape = cap
		cs.position = Vector3(0, 0.9 * s, 0)
	add_child(cs)


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visual"
	add_child(_visual_root)
	if model_scene != "" and ResourceLoader.exists(model_scene):
		var packed := load(model_scene) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			if inst is Node3D:
				(inst as Node3D).scale = Vector3.ONE * model_scale
			_visual_root.add_child(inst)
	if _visual_root.get_child_count() == 0:
		_build_placeholder()
	_collect_meshes(_visual_root)


func _build_placeholder() -> void:
	var s := body_scale
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = body_color
	_body_material.roughness = 0.85
	var dark := StandardMaterial3D.new()
	dark.albedo_color = body_color.darkened(0.45)
	dark.roughness = 0.9
	var eye := StandardMaterial3D.new()
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye.albedo_color = Color(1.0, 0.85, 0.2)

	match body_shape:
		"beast":
			_add_box(Vector3(0.9, 0.75, 1.6) * s, Vector3(0, 0.8, 0) * s, _body_material)
			_add_box(Vector3(0.6, 0.55, 0.7) * s, Vector3(0, 1.05, -1.0) * s, dark)
			for x in [-0.3, 0.3]:
				for z in [-0.55, 0.55]:
					_add_box(Vector3(0.22, 0.5, 0.22) * s, Vector3(x, 0.25, z) * s, dark)
			_add_box(Vector3(0.1, 0.1, 0.05) * s, Vector3(-0.16, 1.15, -1.36) * s, eye)
			_add_box(Vector3(0.1, 0.1, 0.05) * s, Vector3(0.16, 1.15, -1.36) * s, eye)
		"drone":
			var sph := SphereMesh.new()
			sph.radius = 0.5 * s
			sph.height = 1.0 * s
			sph.radial_segments = 12
			sph.rings = 6
			_add_mesh(sph, Vector3(0, 0.9, 0) * s, _body_material)
			_add_box(Vector3(1.4, 0.08, 0.3) * s, Vector3(0, 0.9, 0) * s, dark)
			_add_box(Vector3(0.3, 0.12, 0.05) * s, Vector3(0, 0.95, -0.5) * s, eye)
		_:
			var cap := CapsuleMesh.new()
			cap.radius = 0.38 * s
			cap.height = 1.4 * s
			cap.radial_segments = 12
			cap.rings = 4
			_add_mesh(cap, Vector3(0, 0.75, 0) * s, _body_material)
			_add_box(Vector3(0.45, 0.42, 0.45) * s, Vector3(0, 1.65, 0) * s, dark)
			_add_box(Vector3(0.09, 0.07, 0.05) * s, Vector3(-0.1, 1.7, -0.23) * s, eye)
			_add_box(Vector3(0.09, 0.07, 0.05) * s, Vector3(0.1, 1.7, -0.23) * s, eye)
			_add_box(Vector3(0.14, 0.6, 0.14) * s, Vector3(-0.45, 0.95, -0.1) * s, dark)
			_add_box(Vector3(0.14, 0.6, 0.14) * s, Vector3(0.45, 0.95, -0.1) * s, dark)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _add_mesh(b, pos, mat)


func _add_mesh(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_visual_root.add_child(mi)
	return mi


func _collect_meshes(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			_meshes.append(c)
		_collect_meshes(c)


func set_body_color(c: Color) -> void:
	body_color = c
	if _body_material != null:
		_body_material.albedo_color = c


func _lunge_visual() -> void:
	if _visual_root == null:
		return
	var tw := create_tween()
	tw.tween_property(_visual_root, "position", Vector3(0, 0, -0.35 * body_scale), 0.08)
	tw.tween_property(_visual_root, "position", Vector3.ZERO, 0.15)


# ---------- telegraph / hit flash (overlay works on placeholder AND imported models) ----------
func _flash(color: Color, duration: float) -> void:
	_flash_time = duration
	_overlay.albedo_color = color
	_set_overlay(true)


func _begin_glow(color: Color = TELEGRAPH_COLOR) -> void:
	_glowing = true
	_glow_color = color
	if _flash_time <= 0.0:
		_overlay.albedo_color = Color(color.r, color.g, color.b, 0.4)
	_set_overlay(true)


func _end_glow() -> void:
	_glowing = false
	if _flash_time <= 0.0:
		_set_overlay(false)


func _refresh_overlay() -> void:
	if _glowing:
		_overlay.albedo_color = Color(_glow_color.r, _glow_color.g, _glow_color.b, 0.4)
		_set_overlay(true)
	else:
		_set_overlay(false)


func _set_overlay(on: bool) -> void:
	if on == _overlay_on:
		return
	_overlay_on = on
	for m in _meshes:
		if is_instance_valid(m):
			m.material_overlay = _overlay if on else null


# ---------- audio (local player; swap for AudioManager once CORE publishes it) ----------
func _play_sound(key: String) -> void:
	var path = sounds.get(key, "")
	if path is Array:
		if (path as Array).is_empty():
			return
		path = (path as Array).pick_random()
	path = str(path)
	if path == "" or _audio == null:
		return
	if not _stream_cache.has(path):
		_stream_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var stream = _stream_cache[path]
	if stream != null:
		_audio.stream = stream
		_audio.play()
