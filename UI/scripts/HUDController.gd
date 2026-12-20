class_name HUDController
extends CanvasLayer
## ECHOES OF WAR - gameplay HUD (UI & Levels team). Presentation only: owns no game state.
## CORE emits signals; call bind_source(obj) once for GameManager, Player and Boss.
## bind_source() connects whichever contract signals that object actually has.

# Assumed from the README's example enum { MENU, PLAYING, BOSS_FIGHT, UPGRADE, PAUSED, VICTORY, DEFEAT }.
# If CORE's final enum differs, change these seven numbers only.
const STATE_MENU := 0
const STATE_PLAYING := 1
const STATE_BOSS_FIGHT := 2
const STATE_UPGRADE := 3
const STATE_PAUSED := 4
const STATE_VICTORY := 5
const STATE_DEFEAT := 6

const ROMAN := ["I", "II", "III", "IV", "V", "VI"]
const DIM := Color(1, 1, 1, 0.18)

# signal name on the source object -> method on this HUD
const BINDINGS := {
	"state_changed": "set_game_state",
	"era_started": "set_era",
	"wave_progress_changed": "set_wave_progress",
	"player_health_changed": "set_health",
	"player_damaged": "on_player_damaged",
	"weapon_changed": "set_weapon",
	"dash_changed": "set_dash",
	"flawless_changed": "set_flawless",
	"boss_spawned": "show_boss",
	"boss_health_changed": "set_boss_health",
	"boss_phase_changed": "set_boss_phase",
	"boss_defeated": "hide_boss",
}

## UI-side switch (NOT a README flag). False hides the FLAWLESS badge entirely.
@export var secret_enabled := true
@export var idle_fade_delay := 3.0
@export var idle_alpha := 0.4
@export var max_wave_pips := 20
## Editor/standalone testing only: F1-F6 fake the game. Leave false in the real build.
@export var debug_keys := false

@onready var _gameplay: Control = %GameplayHUD
@onready var _era_tag: Label = %EraTag
@onready var _wave_row: HBoxContainer = %WaveRow
@onready var _pips: HBoxContainer = %Pips
@onready var _wave_count: Label = %WaveCount
@onready var _badge: HBoxContainer = %FlawlessBadge
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _trail_bar: ProgressBar = %TrailBar
@onready var _health_label: Label = %HealthLabel
@onready var _weapon_name: Label = %WeaponName
@onready var _dash_pips: HBoxContainer = %DashPips
@onready var _flash: TextureRect = %DamageFlash
@onready var _boss_bar: BossBar = %BossBar
@onready var _top_center: Control = %TopCenter
@onready var _bottom_right: Control = %BottomRight

var _accent := Color("C8B27A")
var _flawless := false
var _wave_killed := 0
var _wave_total := 0
var _dash_charges := 0
var _dash_max := 0
var _idle := 0.0
var _faded := false
var _fade_tween: Tween
var _trail_tween: Tween
var _flash_tween: Tween
var _badge_tween: Tween
var _dbg_hp := 100.0
var _dbg_kills := 0


func _ready() -> void:
	_flash.modulate.a = 0.0
	_badge.visible = false
	_boss_bar.visible = false
	set_era(1, "")
	_refresh_wave()
	_refresh_dash()


func _process(delta: float) -> void:
	_idle += delta
	if not _faded and _idle >= idle_fade_delay:
		_fade_hud(idle_alpha)


## Connects every contract signal that `source` has. Returns how many were connected.
func bind_source(source: Object) -> int:
	var connected := 0
	for sig: String in BINDINGS:
		if source.has_signal(sig):
			var c := Callable(self, StringName(BINDINGS[sig]))
			if not source.is_connected(sig, c):
				source.connect(sig, c)
			connected += 1
	return connected


## Call on restart / new run (or emit flawless_changed(true) from CORE).
func reset_run() -> void:
	_flash.modulate.a = 0.0
	_boss_bar.visible = false
	set_wave_progress(0, 0)
	set_flawless(true)


func set_game_state(state: int) -> void:
	_gameplay.visible = state in [STATE_PLAYING, STATE_BOSS_FIGHT, STATE_UPGRADE, STATE_PAUSED]
	if state == STATE_MENU or state == STATE_VICTORY or state == STATE_DEFEAT:
		_flash.modulate.a = 0.0
		_boss_bar.visible = false


func set_era(id: int, era_name: String, _subtitle: String = "") -> void:
	var numeral: String = ROMAN[id - 1] if id >= 1 and id <= ROMAN.size() else str(id)
	_era_tag.text = ("ERA %s  ·  %s" % [numeral, era_name.to_upper()]) if era_name != "" else "ERA %s" % numeral
	_poke()


## Optional hook (LevelDirector will call it per era later).
func set_accent(color: Color) -> void:
	_accent = color
	_era_tag.add_theme_color_override("font_color", color)
	_refresh_wave()
	_refresh_dash()


## Shows kills out of total (progress fills up as enemies die).
func set_wave_progress(remaining: int, total: int) -> void:
	_wave_total = maxi(total, 0)
	_wave_killed = clampi(total - remaining, 0, maxi(total, 0))
	_refresh_wave()
	_poke()


func set_health(cur: float, max_hp: float) -> void:
	var dropped := cur < _health_bar.value and is_equal_approx(max_hp, _health_bar.max_value)
	_health_bar.max_value = max_hp
	_trail_bar.max_value = max_hp
	_health_bar.value = cur
	if _trail_tween:
		_trail_tween.kill()
	if dropped:
		_trail_tween = create_tween()
		_trail_tween.tween_property(_trail_bar, "value", cur, 0.6).set_delay(0.5)
	else:
		_trail_bar.value = cur
	_health_label.text = "%d / %d" % [ceili(cur), ceili(max_hp)]


func on_player_damaged(amount: float) -> void:
	if amount <= 0.0:
		return
	set_flawless(false)
	if _flash_tween:
		_flash_tween.kill()
	_flash.modulate.a = clampf(0.35 + amount * 0.01, 0.35, 0.8)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, 0.35)


func set_weapon(weapon_name: String, _type: String = "") -> void:
	_weapon_name.text = weapon_name.to_upper()
	_poke()


func set_dash(charges: int, max_charges: int) -> void:
	_dash_charges = charges
	_dash_max = max_charges
	_refresh_dash()
	_poke()


## True shows the badge (new run); false plays the shatter and hides it.
func set_flawless(is_flawless: bool) -> void:
	var was := _flawless
	_flawless = is_flawless and secret_enabled
	if _flawless:
		if _badge_tween:
			_badge_tween.kill()
		_badge.modulate = Color(1, 1, 1, 0.45)
		_badge.visible = true
	elif was:
		if _badge_tween:
			_badge_tween.kill()
		_badge.modulate = Color(1.0, 0.35, 0.3, 0.9)
		_badge_tween = create_tween()
		_badge_tween.tween_property(_badge, "modulate:a", 0.0, 0.5).set_delay(0.12)
		_badge_tween.tween_callback(func(): _badge.visible = false)


## `phases` is an optional 3rd argument; CORE should pass 3 for the Chronarch.
func show_boss(boss_name: String, max_hp: float, phases: int = 1) -> void:
	_boss_bar.show_boss(boss_name, max_hp, phases)


func set_boss_health(cur: float, max_hp: float) -> void:
	_boss_bar.set_health(cur, max_hp)


func set_boss_phase(phase: int) -> void:
	_boss_bar.set_phase(phase)


func hide_boss() -> void:
	_boss_bar.hide_boss()


func _refresh_wave() -> void:
	_wave_row.visible = _wave_total > 0
	if _wave_total <= 0:
		return
	var count := mini(_wave_total, max_wave_pips)
	_sync_pips(_pips, count, Vector2(10, 6))
	var filled := ceili(float(_wave_killed) / float(_wave_total) * count)
	for i in count:
		(_pips.get_child(i) as ColorRect).color = _accent if i < filled else DIM
	_wave_count.text = "%d / %d" % [_wave_killed, _wave_total]


func _refresh_dash() -> void:
	_sync_pips(_dash_pips, _dash_max, Vector2(16, 5))
	for i in _dash_max:
		(_dash_pips.get_child(i) as ColorRect).color = _accent if i < _dash_charges else DIM


func _sync_pips(box: HBoxContainer, count: int, pip_size: Vector2) -> void:
	while box.get_child_count() > count:
		var last := box.get_child(box.get_child_count() - 1)
		box.remove_child(last)
		last.queue_free()
	while box.get_child_count() < count:
		var r := ColorRect.new()
		r.custom_minimum_size = pip_size
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(r)


# Everything except health/boss/badge dims after idle_fade_delay and returns on any change.
func _poke() -> void:
	_idle = 0.0
	if _faded:
		_fade_hud(1.0, 0.15)


func _fade_hud(alpha: float, time: float = 0.6) -> void:
	_faded = alpha < 1.0
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	for n: Control in [_top_center, _bottom_right]:
		_fade_tween.tween_property(n, "modulate:a", alpha, time)


func _unhandled_input(event: InputEvent) -> void:
	if not debug_keys or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_F1:
			_dbg_hp = 100.0
			_dbg_kills = 0
			reset_run()
			set_game_state(STATE_PLAYING)
			set_era(3, "World War I")
			set_health(100.0, 100.0)
			set_wave_progress(10, 10)
			set_weapon("Trench Pistol", "hitscan")
			set_dash(2, 2)
		KEY_F2:
			_dbg_hp = maxf(_dbg_hp - 15.0, 0.0)
			set_health(_dbg_hp, 100.0)
			on_player_damaged(15.0)
		KEY_F3:
			_dbg_kills = mini(_dbg_kills + 1, 10)
			set_wave_progress(10 - _dbg_kills, 10)
		KEY_F4:
			show_boss("The Chronarch", 500.0, 3)
		KEY_F5:
			set_boss_health(250.0, 500.0)
			set_boss_phase(2)
		KEY_F6:
			hide_boss()
