class_name CinemaCamera
extends Camera2D

## Caméra cinématographique 1280x720 100 % déterministe (seek-exact).
## Par défaut centrée sur Vector2(640, 360) pour un alignement 1:1 pixel-exact
## avec la piste Mocap 24 FPS d'Astrolabe et les repères géométriques du film,
## tout en permettant des micro-secousses d'impact nettes.

const NEUTRAL_CENTER := Vector2(640.0, 360.0)

var target_pos := NEUTRAL_CENTER
var target_zoom: float = 1.0
var target_rot: float = 0.0
var shake_amp: float = 0.0
var shake_freq: float = 34.0


func _init() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	enabled = true
	ignore_rotation = false
	position_smoothing_enabled = false
	rotation_smoothing_enabled = false
	apply_immediate(0.0)


func set_screen_shake(shake: float = 0.0, shake_hz: float = 34.0) -> void:
	target_pos = NEUTRAL_CENTER
	target_zoom = 1.0
	target_rot = 0.0
	shake_amp = maxf(0.0, shake)
	shake_freq = maxf(1.0, shake_hz)


func set_shot(_pos: Vector2 = NEUTRAL_CENTER, _zoom_val: float = 1.0, _rot_rad: float = 0.0, shake: float = 0.0, shake_hz: float = 34.0) -> void:
	# Contrat Screen-Space : la caméra reste strictement neutre (640,360), zoom=1, rot=0.
	set_screen_shake(shake, shake_hz)


func apply_immediate(director_time: float) -> void:
	var shk := Vector2.ZERO
	if shake_amp > 0.05:
		shk = MathTokenActor.jitter_vec(director_time, shake_freq, shake_amp, 7.13)
	position = NEUTRAL_CENTER + shk
	zoom = Vector2.ONE
	rotation = 0.0
