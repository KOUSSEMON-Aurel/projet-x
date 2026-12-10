class_name LaboCameraRig
extends Camera2D

## Labo 1 — Caméra 2D fluide à 3 niveaux de zoom (Proche / Normal / Grand Dézoom) + Zéro jitter via interpolation physique.

signal zoom_mode_changed(mode_label: String, target_zoom: float)

enum ZoomMode {
	NORMAL = 0,
	CLOSE = 1,
	WIDE = 2,
}

const MODE_LABELS := ["NORMAL", "PROCHE", "GRAND DÉZOOM"]
const MODE_ZOOMS := [1.00, 1.52, 0.44]
const MODE_LOOKAHEAD := [120.0, 68.0, 210.0]
const MODE_OFFSET_Y := [-72.0, -48.0, -180.0]

@export var target_path: NodePath = NodePath("../Hero")

var zoom_mode: int = ZoomMode.NORMAL
var _target: LaboWhiteHero = null
var _look_x: float = 120.0
var _land_dip_y: float = 0.0
var _smooth_pos: Vector2 = Vector2(0.0, -72.0)


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()
	position_smoothing_enabled = false
	_target = get_node_or_null(target_path) as LaboWhiteHero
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


func on_hero_landed(impact_speed: float) -> void:
	_land_dip_y = clampf(impact_speed * 0.012, 2.5, 9.5)


func _physics_process(delta: float) -> void:
	if _target == null:
		_target = get_node_or_null(target_path) as LaboWhiteHero
		if _target == null:
			return

	var target_zoom_val: float = MODE_ZOOMS[zoom_mode]
	var desired_zoom := Vector2(target_zoom_val, target_zoom_val)
	zoom = zoom.lerp(desired_zoom, 1.0 - exp(-6.2 * delta))

	var desired_look: float = float(_target.facing) * MODE_LOOKAHEAD[zoom_mode]
	_look_x = lerpf(_look_x, desired_look, 1.0 - exp(-4.8 * delta))
	_land_dip_y = lerpf(_land_dip_y, 0.0, 1.0 - exp(-12.0 * delta))

	var desired_pos := Vector2(
		_target.global_position.x + _look_x,
		_target.global_position.y + MODE_OFFSET_Y[zoom_mode] + _land_dip_y
	)
	_smooth_pos = _smooth_pos.lerp(desired_pos, 1.0 - exp(-10.5 * delta))
	global_position = _smooth_pos
