class_name Slice02Camera
extends Camera2D

## Caméra 2D fluide à 3 niveaux de zoom (NORMAL 1.00×, PROCHE 1.45×, GRAND DÉZOOM 0.44×).
## Exécutée sur CAMERA2D_PROCESS_PHYSICS pour 0 jitter sous physics_interpolation = true.

signal zoom_mode_changed(mode_label: String, target_zoom: float)

enum ZoomMode {
	NORMAL = 0,
	CLOSE = 1,
	WIDE = 2,
}

const MODE_LABELS := ["NORMAL", "PROCHE", "GRAND DÉZOOM"]
const MODE_ZOOMS := [1.00, 1.45, 0.44]

@export var target_path: NodePath = NodePath("../Hero")

var mode_idx: int = ZoomMode.NORMAL
var tactical_focus: float = 0.0

var _target: Node2D = null
var _facing_dir: int = 1
var _look_ahead_x: float = 0.0
var _punch_offset: Vector2 = Vector2.ZERO
var _cur_zoom: float = 1.00


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	enabled = true
	if target_path != NodePath(""):
		_target = get_node_or_null(target_path) as Node2D
	_cur_zoom = MODE_ZOOMS[mode_idx]
	zoom = Vector2(_cur_zoom, _cur_zoom)


func cycle_zoom() -> void:
	set_zoom_mode((mode_idx + 1) % MODE_ZOOMS.size())


func set_zoom_mode(new_idx: int) -> void:
	mode_idx = clampi(new_idx, 0, MODE_ZOOMS.size() - 1)
	zoom_mode_changed.emit(MODE_LABELS[mode_idx], MODE_ZOOMS[mode_idx])


func get_mode_label() -> String:
	return MODE_LABELS[mode_idx]


func get_target_zoom_value() -> float:
	return MODE_ZOOMS[mode_idx]


func set_target_facing(dir: int) -> void:
	if dir != 0:
		_facing_dir = 1 if dir > 0 else -1


func add_punch(offset_vec: Vector2) -> void:
	_punch_offset += offset_vec


func _physics_process(delta: float) -> void:
	if _target == null and target_path != NodePath(""):
		_target = get_node_or_null(target_path) as Node2D

	var target_z: float = MODE_ZOOMS[mode_idx] + tactical_focus * 0.07
	_cur_zoom = lerpf(_cur_zoom, target_z, 1.0 - exp(-6.8 * delta))
	zoom = Vector2(_cur_zoom, _cur_zoom)

	_punch_offset = _punch_offset.lerp(Vector2.ZERO, 1.0 - exp(-15.0 * delta))

	if is_instance_valid(_target):
		var look_span: float = 82.0 if mode_idx != ZoomMode.WIDE else 120.0
		_look_ahead_x = lerpf(_look_ahead_x, float(_facing_dir) * look_span, 1.0 - exp(-5.0 * delta))
		var vert_bias: float = -125.0 if mode_idx != ZoomMode.WIDE else -200.0
		var desired := Vector2(_target.global_position.x + _look_ahead_x, _target.global_position.y + vert_bias)
		desired.x = clampf(desired.x, -1100.0, 1750.0)
		desired.y = clampf(desired.y, -480.0, -40.0)
		global_position = global_position.lerp(desired, 1.0 - exp(-8.5 * delta)) + _punch_offset
