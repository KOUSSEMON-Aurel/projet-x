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
var _look_ahead_x: float = 0.0
var _punch_offset: Vector2 = Vector2.ZERO
var _cur_zoom: float = 1.15
var _shake_mag: float = 0.0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	enabled = true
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
	_punch_offset += offset_vec


func add_shake(mag: float) -> void:
	_shake_mag = maxf(_shake_mag, mag)


func snap_to(pos: Vector2, z_val: float) -> void:
	global_position = pos
	_cur_zoom = z_val
	zoom = Vector2(z_val, z_val)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if manual_override:
		return

	var target_z: float = MODE_ZOOMS[mode_idx] + tactical_focus * 0.06
	if title_mode:
		target_z = 1.15
	elif ending_mode:
		target_z = 0.44
	elif boss_focus_active and not _user_overrode_boss_zoom:
		target_z = boss_target_zoom

	_cur_zoom = lerpf(_cur_zoom, target_z, 1.0 - exp(-5.2 * delta))
	zoom = Vector2(_cur_zoom, _cur_zoom)

	_punch_offset = _punch_offset.lerp(Vector2.ZERO, 1.0 - exp(-15.0 * delta))
	var shake := Vector2.ZERO
	if _shake_mag > 0.1:
		shake = Vector2(randf_range(-_shake_mag, _shake_mag), randf_range(-_shake_mag, _shake_mag))
		_shake_mag = maxf(0.0, _shake_mag - delta * 42.0)

	var desired := global_position
	if title_mode:
		desired = Vector2(0.0, -125.0)
	elif ending_mode:
		desired = Vector2(0.0, -160.0)
	elif is_instance_valid(target):
		if boss_focus_active and mode_idx != ZoomMode.CLOSE:
			desired = target.global_position.lerp(boss_focus_pos, 0.44) + Vector2(0.0, -60.0)
		else:
			var look_span: float = 84.0 if mode_idx != ZoomMode.WIDE else 140.0
			_look_ahead_x = lerpf(_look_ahead_x, float(_facing_dir) * look_span, 1.0 - exp(-4.8 * delta))
			var vert_bias: float = -115.0 if mode_idx != ZoomMode.WIDE else -160.0
			desired = Vector2(target.global_position.x + _look_ahead_x, target.global_position.y + vert_bias)

	desired.x = clampf(desired.x, world_min.x, world_max.x)
	desired.y = clampf(desired.y, world_min.y, world_max.y)
	global_position = global_position.lerp(desired, 1.0 - exp(-7.8 * delta)) + _punch_offset + shake
