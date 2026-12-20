class_name ChronarchAI
extends BossAI
## Final boss. Same FSM as BossAI, with three README phases set in EnemyDatabase:
##   Phase 1 "Echoes"      - WWI/Space volleys, bursts and rings.
##   Phase 2 "The Hunt"    - charges, stomps, summons prehistoric chargers and zombies.
##   Phase 3 "Convergence" - hovers, blinks around the arena, homing orbs, mixed summons.
## Extra: a rotating halo whose colour shows the phase, and a forced summon on each phase change.

const PHASE_HALO_COLORS := [Color(0.4, 0.8, 1.0), Color(1.0, 0.45, 0.2), Color(0.85, 0.3, 1.0)]

var _halo: MeshInstance3D
var _halo_mat: StandardMaterial3D


func _on_ready() -> void:
	super._on_ready()
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.albedo_color = PHASE_HALO_COLORS[0]
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75 * body_scale
	torus.outer_radius = 0.85 * body_scale
	torus.rings = 24
	torus.ring_segments = 6
	_halo = MeshInstance3D.new()
	_halo.mesh = torus
	_halo.material_override = _halo_mat
	_halo.position = Vector3(0, 2.2 * body_scale, 0)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(_halo)


func _process(delta: float) -> void:
	super._process(delta)
	if _halo != null:
		_halo.rotate_y(delta * (1.5 + phase))
		_halo.rotation.x = 0.25 * sin(Time.get_ticks_msec() * 0.002)


func _on_phase_entered(p: int) -> void:
	_halo_mat.albedo_color = PHASE_HALO_COLORS[clampi(p - 1, 0, PHASE_HALO_COLORS.size() - 1)]
	# The Chronarch calls echoes of past eras the moment it changes phase.
	_do_summon()
