class_name Slice01Camera
extends Camera2D

## Caméra 2D fluide à 3 niveaux de zoom (Normal / Proche / Grand Dézoom) + Zéro jitter (physics interpolation).

signal zoom_mode_changed(mode_label: String, target_zoom: float)

enum ZoomMode {
	NORMAL = 0,
	CLOSE = 1,
	WIDE = 2,
}

const MODE_LABELS := ["NORMAL", "PROCHE", "GRAND DÉZOOM"]
const MODE_ZOOMS := [1.00, 1.45, 0.48]
const MODE_LOOKAHEAD := [110.0, 72.0, 185.0]
const MODE_OFFSET_Y := [-95.0, -78.0, -195.0]

@export var target_path: NodePath = NodePath("../Hero")

var zoom_mode: int = ZoomMode.NORMAL
var tactical_focus: float = 0.0 # 0..1 pendant le ralenti tactique

var _target: Node2D = null
var _facing_dir: int = 1
var _look_x: float = 110.0
var _smooth_pos: Vector2 = Vector2(0.0, -95.0)
var _impulse_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()
	position_smoothing_enabled = false
	_target = get_node_or_null(target_path) as Node2D
	if _target:
		global_position = _target.global_position + Vector2(MODE_LOOKAHEAD[zoom_mode], MODE_OFFSET_Y[zoom_mode])
		_smooth_pos = global_position
	zoom = Vector2(MODE_ZOOMS[zoom_mode], MODE_ZOOMS[zoom_mode])
	reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("labo_zoom"):
		cycle_zoom()


func cycle_zoom() -> void:
	set_zoom_mode((zoom_mode + 1) % MODE_ZOOMS.size())


func set_zoom_mode(mode_idx: int) -> void:
	zoom_mode = clampi(mode_idx, 0, MODE_ZOOMS.size() - 1)
	zoom_mode_changed.emit(get_mode_label(), MODE_ZOOMS[zoom_mode])


func get_mode_label() -> String:
	return MODE_LABELS[zoom_mode]


func get_target_zoom_value() -> float:
	return MODE_ZOOMS[zoom_mode]


func add_punch(offset_vec: Vector2) -> void:
	_impulse_offset = (_impulse_offset + offset_vec).limit_length(22.0)


func set_target_facing(dir: int) -> void:
	_facing_dir = 1 if dir >= 0 else -1


func _physics_process(delta: float) -> void:
	if _target == null:
		_target = get_node_or_null(target_path) as Node2D
		if _target == null:
			return

	var base_zoom: float = MODE_ZOOMS[zoom_mode] + tactical_focus * 0.08
	var desired_zoom := Vector2(base_zoom, base_zoom)
	zoom = zoom.lerp(desired_zoom, 1.0 - exp(-6.5 * delta))

	var desired_look: float = float(_facing_dir) * MODE_LOOKAHEAD[zoom_mode]
	_look_x = lerpf(_look_x, desired_look, 1.0 - exp(-5.0 * delta))
	_impulse_offset = _impulse_offset.lerp(Vector2.ZERO, 1.0 - exp(-15.0 * delta))

	var desired_pos := Vector2(
		_target.global_position.x + _look_x,
		clampf(_target.global_position.y + MODE_OFFSET_Y[zoom_mode], -520.0, -58.0)
	)
	_smooth_pos = _smooth_pos.lerp(desired_pos, 1.0 - exp(-11.0 * delta))
	global_position = _smooth_pos + _impulse_offset
