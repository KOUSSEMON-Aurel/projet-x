class_name GameCamera
extends Camera2D

## Caméra de l'Atlas ouvert (3 zooms : 1.00×, 1.45×, 0.44× + cadrage Titre 1.15× + auto-framing Boss).
## Strictement en CAMERA2D_PROCESS_PHYSICS pour 0 jitter sous physics_interpolation = true.

signal zoom_mode_changed(mode_label: String, target_zoom: float)

enum ZoomMode {
	NORMAL = 0,
	CLOSE = 1,
	WIDE = 2,
}

const MODE_LABELS := ["NORMAL 1.00×", "PROCHE 1.45×", "GRAND DÉZOOM 0.44×"]
const MODE_ZOOMS := [1.00, 1.45, 0.44]

var target: Node2D = null
var mode_idx: int = ZoomMode.NORMAL
var tactical_focus: float = 0.0
var title_mode: bool = false
var ending_mode: bool = false
var manual_override: bool = false

var boss_focus_active: bool = false
var boss_focus_pos: Vector2 = Vector2.ZERO
var boss_target_zoom: float = 0.62
var _user_overrode_boss_zoom: bool = false

var world_min := Vector2(-4600.0, -2100.0)
var world_max := Vector2(4700.0, 2000.0)

var _facing_dir: int = 1
var _base_pos: Vector2 = Vector2.ZERO
var _look_ahead: Vector2 = Vector2.ZERO
var _punch_offset: Vector2 = Vector2.ZERO
var _cur_zoom: float = 1.15
var _micro_zoom: float = 0.0
var _zoom_pulse_val: float = 0.0
var _zoom_pulse_timer: float = 0.0
var _zoom_pulse_dur: float = 0.0
var _annih_focus_offset: Vector2 = Vector2.ZERO
var _shake_mag: float = 0.0
var _shake_time: float = 0.0
var _was_manual: bool = false


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	enabled = true
	_base_pos = global_position
	zoom = Vector2(_cur_zoom, _cur_zoom)


func cycle_zoom() -> void:
	set_zoom_mode((mode_idx + 1) % MODE_ZOOMS.size())
	if boss_focus_active:
		_user_overrode_boss_zoom = true


func set_zoom_mode(new_idx: int) -> void:
	mode_idx = clampi(new_idx, 0, MODE_ZOOMS.size() - 1)
	zoom_mode_changed.emit(MODE_LABELS[mode_idx], MODE_ZOOMS[mode_idx])


func get_mode_label() -> String:
	return MODE_LABELS[mode_idx]


func set_target_facing(dir: int) -> void:
	if dir != 0:
		_facing_dir = 1 if dir > 0 else -1


func set_boss_framing(active: bool, bpos: Vector2 = Vector2.ZERO, tzoom: float = 0.62) -> void:
	if active != boss_focus_active:
		_user_overrode_boss_zoom = false
	boss_focus_active = active
	boss_focus_pos = bpos
	boss_target_zoom = tzoom


func add_punch(offset_vec: Vector2) -> void:
	_punch_offset = (_punch_offset + offset_vec).limit_length(28.0)


func add_shake(mag: float) -> void:
	_shake_mag = maxf(_shake_mag, clampf(mag, 0.0, 18.0))


func add_micro_zoom(delta_ratio: float) -> void:
	_micro_zoom = clampf(_micro_zoom + delta_ratio, -0.10, 0.12)


func trigger_impact_impulse(dir: Vector2, punch_px: float = 10.0, zoom_pulse: float = 0.032, shake_mag: float = 0.0) -> void:
	if dir.length_squared() > 0.001 and absf(punch_px) > 0.01:
		add_punch(dir.normalized() * punch_px)
	if absf(zoom_pulse) > 0.0005:
		add_micro_zoom(zoom_pulse)
	if shake_mag > 0.01:
		add_shake(shake_mag)


func trigger_combo3_impact(dir: Vector2) -> void:
	trigger_impact_impulse(dir, 10.5, 0.032, 2.8)


func trigger_parry_impact(dir: Vector2 = Vector2.ZERO) -> void:
	var pdir: Vector2 = dir if dir.length_squared() > 0.001 else Vector2(float(_facing_dir), -0.25)
	trigger_impact_impulse(pdir, 8.0, 0.048, 5.2)


func trigger_boss_phase_impact(boss_pos: Vector2 = Vector2.ZERO) -> void:
	var away := Vector2.ZERO
	if boss_pos != Vector2.ZERO and is_instance_valid(target):
		var d: Vector2 = target.global_position - boss_pos
		if d.length_squared() > 4.0:
			away = d.normalized()
	trigger_impact_impulse(away, 12.0, -0.055, 6.8)


func trigger_micro_hitstop_zoom(zoom_delta: float, duration: float = 0.16) -> void:
	_zoom_pulse_val = clampf(zoom_delta, -0.14, 0.18)
	_zoom_pulse_dur = clampf(duration, 0.04, 0.60)
	_zoom_pulse_timer = _zoom_pulse_dur


func trigger_annihilation_impact(world_pos: Vector2) -> void:
	var dir_to := Vector2.ZERO
	if is_instance_valid(target):
		var delta_v: Vector2 = world_pos - target.global_position
		if delta_v.length_squared() > 4.0:
			dir_to = delta_v.normalized()
			_annih_focus_offset = (dir_to * minf(16.0, delta_v.length() * 0.12)).limit_length(18.0)
	if dir_to.length_squared() > 0.001:
		add_punch(-dir_to * 10.0)
	else:
		add_punch(Vector2(0.0, -8.0))
	trigger_micro_hitstop_zoom(0.085, 0.22)
	add_shake(7.8)


func snap_to(pos: Vector2, z_val: float) -> void:
	_base_pos = pos
	global_position = pos
	_cur_zoom = clampf(z_val, 0.22, 3.0)
	_micro_zoom = 0.0
	_zoom_pulse_val = 0.0
	_zoom_pulse_timer = 0.0
	_zoom_pulse_dur = 0.0
	_annih_focus_offset = Vector2.ZERO
	_punch_offset = Vector2.ZERO
	_shake_mag = 0.0
	_look_ahead = Vector2.ZERO
	zoom = Vector2(_cur_zoom, _cur_zoom)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if manual_override:
		_was_manual = true
		return
	if _was_manual:
		_was_manual = false
		_base_pos = global_position

	var target_z: float = MODE_ZOOMS[mode_idx] + tactical_focus * 0.06
	if title_mode:
		target_z = 1.16
	elif ending_mode:
		target_z = 0.44
	elif boss_focus_active and not _user_overrode_boss_zoom:
		target_z = boss_target_zoom
	target_z = clampf(target_z, 0.22, 3.0)

	# Interpolation logarithmique amortie (vitesse optique perceptuellement uniforme de 0.44x à 1.45x)
	var log_cur: float = log(maxf(0.20, _cur_zoom))
	var log_tgt: float = log(maxf(0.20, target_z))
	_cur_zoom = clampf(exp(lerpf(log_cur, log_tgt, 1.0 - exp(-5.4 * delta))), 0.22, 3.0)
	_micro_zoom = lerpf(_micro_zoom, 0.0, 1.0 - exp(-9.5 * delta))
	if absf(_micro_zoom) < 0.0004:
		_micro_zoom = 0.0
	var timed_zoom: float = 0.0
	if _zoom_pulse_timer > 0.0 and _zoom_pulse_dur > 0.0:
		_zoom_pulse_timer = maxf(0.0, _zoom_pulse_timer - delta)
		var progress: float = 1.0 - (_zoom_pulse_timer / _zoom_pulse_dur)
		var env: float = (progress / 0.16) if progress < 0.16 else pow(1.0 - ((progress - 0.16) / 0.84), 2.2)
		timed_zoom = _zoom_pulse_val * clampf(env, 0.0, 1.0)
	var eff_z: float = clampf(_cur_zoom * (1.0 + _micro_zoom + timed_zoom), 0.22, 3.0)
	zoom = Vector2(eff_z, eff_z)

	_punch_offset = _punch_offset.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * delta))
	if _punch_offset.length_squared() < 0.01:
		_punch_offset = Vector2.ZERO
	_annih_focus_offset = _annih_focus_offset.lerp(Vector2.ZERO, 1.0 - exp(-11.5 * delta))
	if _annih_focus_offset.length_squared() < 0.01:
		_annih_focus_offset = Vector2.ZERO

	var shake := Vector2.ZERO
	if _shake_mag > 0.08:
		_shake_time += delta * 54.0
		shake = Vector2(
			sin(_shake_time * 1.13) * 0.65 + cos(_shake_time * 2.47) * 0.35,
			cos(_shake_time * 1.37) * 0.65 + sin(_shake_time * 2.11) * 0.35
		) * _shake_mag
		_shake_mag = maxf(0.0, _shake_mag - delta * 36.0)
	else:
		_shake_mag = 0.0

	var desired := _base_pos
	var follow_x_rate: float = 7.8
	var follow_y_rate: float = 6.8
	if title_mode:
		desired = Vector2(0.0, -162.0)
	elif ending_mode:
		desired = Vector2(0.0, -160.0)
	elif is_instance_valid(target):
		if boss_focus_active and mode_idx != ZoomMode.CLOSE:
			desired = target.global_position.lerp(boss_focus_pos, 0.44) + Vector2(0.0, -60.0)
			follow_y_rate = 8.4
		else:
			var is_wide: bool = (mode_idx == ZoomMode.WIDE)
			var base_span: float = 160.0 if is_wide else 104.0
			var vert_bias: float = -160.0 if is_wide else -115.0
			var tgt_look := Vector2(float(_facing_dir) * (base_span * 0.65), 0.0)
			if target is GameHero:
				var hero := target as GameHero
				var vx_ratio: float = clampf(hero.velocity.x / 430.0, -1.35, 1.35)
				var idle_bias: float = float(_facing_dir) * (58.0 if is_wide else 40.0)
				var vel_x_look: float = vx_ratio * (base_span * 0.72)
				var look_x: float = clampf(idle_bias * 0.55 + vel_x_look, -base_span, base_span)
				var look_y: float = 0.0
				if hero.gravity_sign < 0.0 and hero.on_polar_idx < 0 and hero.on_curve_idx < 0:
					vert_bias = 12.0 if is_wide else 28.0
				elif hero.velocity.y > 260.0:
					look_y = clampf((hero.velocity.y - 260.0) * 0.075, 0.0, 48.0)
					follow_y_rate = 9.2
				if hero.is_vector_aiming:
					var vd: Vector2 = (hero.vector_target - hero.global_position) * 0.36
					tgt_look = vd.limit_length(130.0)
				elif hero.is_aiming_hold:
					if hero.is_carry_toggle:
						var aim_bias: Vector2 = hero.aim_direction.normalized() * (70.0 if is_wide else 54.0)
						tgt_look = Vector2(look_x * 0.55 + aim_bias.x * 0.65, look_y + aim_bias.y * 0.55)
					else:
						tgt_look = hero.aim_direction.normalized() * (110.0 if is_wide else 88.0)
				else:
					tgt_look = Vector2(look_x, look_y)
			_look_ahead = _look_ahead.lerp(tgt_look, 1.0 - exp(-4.6 * delta))
			desired = Vector2(target.global_position.x + _look_ahead.x, target.global_position.y + vert_bias + _look_ahead.y)

	desired.x = clampf(desired.x, world_min.x, world_max.x)
	desired.y = clampf(desired.y, world_min.y, world_max.y)
	_base_pos.x = lerpf(_base_pos.x, desired.x, 1.0 - exp(-follow_x_rate * delta))
	_base_pos.y = lerpf(_base_pos.y, desired.y, 1.0 - exp(-follow_y_rate * delta))
	global_position = _base_pos + _punch_offset + _annih_focus_offset + shake
