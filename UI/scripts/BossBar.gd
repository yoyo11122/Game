class_name BossBar
extends Control
## Boss health bar (UI & Levels team). Presentation only: the boss script owns HP.
## HUDController forwards boss_spawned / boss_health_changed / boss_phase_changed / boss_defeated here.

const BONE := Color("E8E2D0")

@onready var _name_label: Label = %NameLabel
@onready var _bar: ProgressBar = %Bar
@onready var _trail: ProgressBar = %TrailBar
@onready var _ticks: Control = %Ticks
@onready var _phase_row: HBoxContainer = %PhaseRow

var _phases := 1
var _phase := 1
var _accent := Color("A83229")
var _trail_tween: Tween
var _fade_tween: Tween


func show_boss(boss_name: String, max_hp: float, phases: int = 1) -> void:
	_phases = maxi(phases, 1)
	_phase = 1
	_name_label.text = boss_name.to_upper()
	for b: ProgressBar in [_bar, _trail]:
		b.max_value = max_hp
		b.value = max_hp
	_rebuild_ticks()
	_rebuild_phase_marks()
	if _fade_tween:
		_fade_tween.kill()
	modulate.a = 0.0
	visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.4)


func set_health(cur: float, max_hp: float) -> void:
	var dropped := cur < _bar.value and is_equal_approx(max_hp, _bar.max_value)
	_bar.max_value = max_hp
	_trail.max_value = max_hp
	_bar.value = cur
	if _trail_tween:
		_trail_tween.kill()
	if dropped:
		_trail_tween = create_tween()
		_trail_tween.tween_property(_trail, "value", cur, 0.6).set_delay(0.4)
	else:
		_trail.value = cur


func set_phase(phase: int) -> void:
	_phase = phase
	_phases = maxi(_phases, phase)
	_rebuild_ticks()
	_rebuild_phase_marks()
	_name_label.modulate = Color(1.8, 1.5, 1.1)
	create_tween().tween_property(_name_label, "modulate", Color.WHITE, 0.6)


func hide_boss() -> void:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	_fade_tween.tween_callback(func(): visible = false)


func set_accent(color: Color) -> void:
	_accent = color
	var fill := _bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	fill.bg_color = color
	_bar.add_theme_stylebox_override("fill", fill)
	_rebuild_phase_marks()


# Tick marks at each phase boundary (3 phases -> 66% and 33%); anchors keep them size-independent.
func _rebuild_ticks() -> void:
	for c in _ticks.get_children():
		_ticks.remove_child(c)
		c.queue_free()
	for i in range(1, _phases):
		var frac := float(_phases - i) / float(_phases)
		var t := ColorRect.new()
		t.color = Color(BONE, 0.8)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ticks.add_child(t)
		t.anchor_left = frac
		t.anchor_right = frac
		t.anchor_top = 0.0
		t.anchor_bottom = 1.0
		t.offset_left = -1.0
		t.offset_right = 1.0
		t.offset_top = 0.0
		t.offset_bottom = 0.0


# Diamonds drawn as rotated panels (no font glyphs, so nothing breaks on web builds).
func _rebuild_phase_marks() -> void:
	for c in _phase_row.get_children():
		_phase_row.remove_child(c)
		c.queue_free()
	if _phases <= 1:
		return
	for i in range(1, _phases + 1):
		var box := Control.new()
		box.custom_minimum_size = Vector2(16, 16)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var d := Panel.new()
		d.position = Vector2(3, 3)
		d.size = Vector2(10, 10)
		d.pivot_offset = Vector2(5, 5)
		d.rotation = PI / 4.0
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.set_border_width_all(1)
		sb.border_color = BONE
		sb.bg_color = _accent if i <= _phase else Color(0, 0, 0, 0)
		d.add_theme_stylebox_override("panel", sb)
		box.add_child(d)
		_phase_row.add_child(box)
