class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe (~88 px) — Animation 100 % Procédurale Élastique sur vrai Skeleton2D + Bone2D.
## - Jambes en vrai IK analytique 2-os piloté par la distance réelle parcourue (zéro moonwalk, pas glissés -> grande foulée).
## - Freinage & demi-tour nerveux (skid) : inclinaison arrière, pied d'appui avant qui gratte l'axe.
## - Ressorts amortis (spring-damper) sur bassin, cambrure Bézier de colonne, follow-through bras & tête Astrolabe.
## - Tête Astrolabe épurée haute lisibilité : 2 anneaux brisés nets + 4 traits cardinaux + point doré central lumineux.
## - Smear arcs rapides (0.08 s) dessinés à la main sur saut, double-saut vectoriel, esquive et frappe/parade.
## - Batching draw_multiline_colors zéro-allocation (>= 400 FPS sans VSync).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")

const COL_WHITE_FG := Color(0.96, 0.98, 1.00, 0.99)
const COL_WHITE_BG := Color(0.68, 0.76, 0.88, 0.72)
const COL_SLATE_FG := Color(0.361, 0.451, 0.580, 0.85) # #5C7394
const COL_SLATE_BG := Color(0.28, 0.36, 0.48, 0.50)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)      # #F2D29B
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.78)
const COL_VOID_INNER := Color(0.012, 0.016, 0.031, 0.96) # #030408

const LEG_L1 := 23.0
const LEG_L2 := 23.0
const LEG_B_L1 := 22.5
const LEG_B_L2 := 22.5
const ARM_F_L1 := 18.5
const ARM_F_L2 := 18.5
const ARM_B_L1 := 17.5
const ARM_B_L2 := 17.5

const DASH_PATTERNS := [
	[[0.09, 0.36], [0.45, 0.52], [0.61, 0.82], [0.89, 0.93]],
	[[0.09, 0.28], [0.37, 0.65], [0.74, 0.80], [0.88, 0.93]],
	[[0.09, 0.42], [0.51, 0.57], [0.66, 0.85], [0.90, 0.94]],
	[[0.09, 0.25], [0.34, 0.40], [0.49, 0.79], [0.87, 0.93]],
	[[0.11, 0.44], [0.54, 0.68], [0.77, 0.92]],
]

const CARDINAL_ANGLES := [0.0, PI * 0.5, PI, PI * 1.5]

@onready var _b_hip: Bone2D = $Skeleton2D/Hip
@onready var _b_spine_lo: Bone2D = $Skeleton2D/Hip/SpineLower
@onready var _b_spine_hi: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper
@onready var _b_clavicle: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle
@onready var _b_head: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/AstrolabeHead

@onready var _b_sh_f: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF
@onready var _b_el_f: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF/ElbowF
@onready var _b_tip_f: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF/ElbowF/HandTipF

@onready var _b_sh_b: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB
@onready var _b_el_b: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB/ElbowB
@onready var _b_tip_b: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB/ElbowB/HandTipB

@onready var _b_th_f: Bone2D = $Skeleton2D/Hip/ThighF
@onready var _b_kn_f: Bone2D = $Skeleton2D/Hip/ThighF/KneeF
@onready var _b_ft_f: Bone2D = $Skeleton2D/Hip/ThighF/KneeF/FootTipF

@onready var _b_th_b: Bone2D = $Skeleton2D/Hip/ThighB
@onready var _b_kn_b: Bone2D = $Skeleton2D/Hip/ThighB/KneeB
@onready var _b_ft_b: Bone2D = $Skeleton2D/Hip/ThighB/KneeB/FootTipB

var facing_sign: float = 1.0 # +1.0 droite, -1.0 gauche (zéro scale.x = -1 !)

# État cinématique & ressorts amortis (spring-damper)
var _time: float = 0.0
var _stride_phase: float = 0.0
var _run_blend: float = 0.0
var _skid_blend: float = 0.0

var _hip_dy: float = 0.0
var _hip_vy: float = 0.0
var _spine_lean: float = 0.0
var _spine_lean_v: float = 0.0
var _spine_camber: float = 0.0

var _head_lag := Vector2.ZERO
var _head_lag_v := Vector2.ZERO
var _head_ring_inner: float = 0.0
var _head_ring_outer: float = 0.0
var _head_tighten: float = 0.0

var _arm_f_pos := Vector2(14.0, -34.0)
var _arm_f_vel := Vector2.ZERO
var _arm_b_pos := Vector2(-13.0, -34.0)
var _arm_b_vel := Vector2.ZERO

var _foot_f_cur := Vector2(8.5, 0.0)
var _foot_b_cur := Vector2(-8.0, 0.0)

var _aim_active: bool = false
var _aim_local_dir := Vector2.RIGHT
var _aim_ratio: float = 0.0

var _airborne: bool = false
var _local_vel := Vector2.ZERO
var _local_ax: float = 0.0
var _floor_y_f: float = 0.0
var _floor_y_b: float = 0.0
var _invuln_tint: Color = Color.WHITE

var _dodge_fx_timer: float = 0.0
var _strike_fx_timer: float = 0.0
var _strike_fx_dur: float = 0.17
var _strike_is_parry: bool = false
var _strike_combo_idx: int = 1

# Pool pré-alloué de smear arcs rapides (0.08 s) + ondes d'appui
var _smear_pool: Array[Dictionary] = []
var _smear_cursor: int = 0
var _landing_rings: Array[Dictionary] = []

var _halos: Dictionary = {}
var _dots: Dictionary = {}

# Buffers pré-alloués pour batching ImmediateMesh (0 allocation par frame, 1 seul objet CanvasCull)
var _vbatch = VEC_BATCH_SCRIPT.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _opt_pts := PackedVector2Array()
var _opt_col := PackedColorArray()

# Cache positions mirorées (+X = droite écran)
var _p_hip: Vector2
var _p_clav: Vector2
var _p_head: Vector2
var _p_sh_f: Vector2
var _p_el_f: Vector2
var _p_tip_f: Vector2
var _p_sh_b: Vector2
var _p_el_b: Vector2
var _p_tip_b: Vector2
var _p_th_f: Vector2
var _p_kn_f: Vector2
var _p_ft_f: Vector2
var _p_th_b: Vector2
var _p_kn_b: Vector2
var _p_ft_b: Vector2


func _ready() -> void:
	for _i in range(5):
		_smear_pool.append({
			"active": false, "age": 0.0, "dur": 0.08,
			"p0": Vector2.ZERO, "ctrl": Vector2.ZERO, "p1": Vector2.ZERO,
			"col": COL_WHITE_FG,
		})
	_build_sprites()
	reset_procedural_state()
	_solve_procedural_pose(0.016)
	_refresh_bone_cache_and_sprites()
	queue_redraw()


func _build_sprites() -> void:
	var halo_root := Node2D.new()
	halo_root.name = "AdditiveHalos"
	halo_root.z_index = -1
	add_child(halo_root)

	var dot_root := Node2D.new()
	dot_root.name = "FocalDots"
	dot_root.z_index = 1
	add_child(dot_root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var halo_specs := {
		"head": [0.34, Color(1.0, 0.92, 0.74, 0.42)],
		"tip_f": [0.21, Color(1.0, 0.90, 0.68, 0.72)],
		"tip_b": [0.16, Color(1.0, 0.88, 0.65, 0.46)],
		"ft_f": [0.21, Color(1.0, 0.90, 0.68, 0.72)],
		"ft_b": [0.16, Color(1.0, 0.88, 0.65, 0.46)],
		"hip": [0.13, Color(1.0, 0.88, 0.65, 0.30)],
	}
	for key in halo_specs:
		var sp: Array = halo_specs[key]
		var spr := Sprite2D.new()
		spr.texture = TEX_GOLD_HALO
		spr.material = add_mat
		var sc: float = float(sp[0])
		spr.scale = Vector2(sc, sc)
		spr.modulate = sp[1]
		halo_root.add_child(spr)
		_halos[key] = spr

	# Point doré central de la tête net et lisible à tous les zooms (1.45× comme 0.44×)
	var dot_specs := {
		"head": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_f": [0.23, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_b": [0.18, Color(1.0, 0.96, 0.88, 0.82)],
		"ft_f": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"ft_b": [0.18, Color(1.0, 0.96, 0.88, 0.82)],
		"hip": [0.16, Color(1.0, 0.96, 0.86, 0.94)],
		"kn_f": [0.15, Color(1.0, 0.96, 0.86, 0.90)],
		"kn_b": [0.12, Color(1.0, 0.92, 0.80, 0.66)],
		"el_f": [0.14, Color(1.0, 0.96, 0.86, 0.88)],
		"el_b": [0.11, Color(1.0, 0.92, 0.80, 0.62)],
		"clav": [0.13, Color(1.0, 0.96, 0.86, 0.88)],
	}
	for key in dot_specs:
		var sp: Array = dot_specs[key]
		var spr := Sprite2D.new()
		spr.texture = TEX_GOLD_DOT
		var sc: float = float(sp[0])
		spr.scale = Vector2(sc, sc)
		spr.modulate = sp[1]
		dot_root.add_child(spr)
		_dots[key] = spr


func reset_procedural_state() -> void:
	_stride_phase = 0.0
	_run_blend = 0.0
	_skid_blend = 0.0
	_hip_dy = 0.0
	_hip_vy = 0.0
	_spine_lean = 0.0
	_spine_lean_v = 0.0
	_spine_camber = 0.0
	_head_lag = Vector2.ZERO
	_head_lag_v = Vector2.ZERO
	_foot_f_cur = Vector2(8.5, 0.0)
	_foot_b_cur = Vector2(-8.0, 0.0)
	_arm_f_pos = Vector2(13.0, -34.0)
	_arm_f_vel = Vector2.ZERO
	_arm_b_pos = Vector2(-12.0, -34.0)
	_arm_b_vel = Vector2.ZERO
	_dodge_fx_timer = 0.0
	_strike_fx_timer = 0.0
	for sm in _smear_pool:
		sm["active"] = false
	_landing_rings.clear()


func step_procedural_physics(
	delta: float,
	facing_dir: int,
	world_vel: Vector2,
	world_ax: float,
	ground_dx: float,
	is_airborne: bool,
	is_skidding: bool,
	floor_dy_front: float,
	floor_dy_back: float,
	invuln_col: Color
) -> void:
	facing_sign = 1.0 if facing_dir >= 0 else -1.0
	_airborne = is_airborne
	_local_vel = Vector2(world_vel.x * facing_sign, world_vel.y)
	_local_ax = world_ax * facing_sign
	_floor_y_f = floor_dy_front
	_floor_y_b = floor_dy_back
	_invuln_tint = invuln_col

	_time += delta

	# Avance la phase de foulée UNIQUEMENT selon la distance réelle parcourue au sol (0 glissement moonwalk !)
	if not _airborne and not is_skidding:
		_stride_phase = fmod(_stride_phase + absf(ground_dx) * 0.064, TAU)

	var target_run: float = 0.0 if _airborne else clampf(absf(world_vel.x) / 390.0, 0.0, 1.0)
	_run_blend = lerpf(_run_blend, target_run, 1.0 - exp(-15.0 * delta))
	_skid_blend = lerpf(_skid_blend, 1.0 if is_skidding else 0.0, 1.0 - exp(-22.0 * delta))

	# Ressort vertical du bassin (squash/stretch saut, double-saut & atterrissage)
	var hip_acc: float = -640.0 * _hip_dy - 26.0 * _hip_vy
	_hip_vy += hip_acc * delta
	_hip_dy = clampf(_hip_dy + _hip_vy * delta, -11.0, 12.5)

	# Ressort d'inclinaison de la colonne selon accélération ax, course et freinage skid
	var target_lean: float = 0.36 * _run_blend + clampf(_local_ax * 0.00014, -0.22, 0.24)
	if is_skidding:
		target_lean = -0.34 # Inclinaison franche en arrière pendant le dérapage !
	elif _dodge_fx_timer > 0.04:
		target_lean = 0.56
	elif _airborne:
		target_lean = clampf(_local_vel.x * 0.00045 - _local_vel.y * 0.00018, -0.18, 0.32)
	elif _aim_active:
		target_lean = 0.14

	var lean_acc: float = 460.0 * (target_lean - _spine_lean) - 27.0 * _spine_lean_v
	_spine_lean_v += lean_acc * delta
	_spine_lean = clampf(_spine_lean + _spine_lean_v * delta, -0.52, 0.68)
	_spine_camber = lerpf(_spine_camber, clampf(-_local_ax * 0.0016 + _local_vel.y * 0.0035, -4.5, 4.5), 1.0 - exp(-14.0 * delta))

	# Follow-through élastique de la tête Astrolabe détachée
	var desired_lag := Vector2(
		clampf(-_local_ax * 0.0014 - _spine_lean_v * 0.9, -4.5, 4.5),
		clampf(-_hip_vy * 0.016 - _local_vel.y * 0.0035, -4.2, 4.5)
	)
	var head_acc: Vector2 = 520.0 * (desired_lag - _head_lag) - 28.0 * _head_lag_v
	_head_lag_v += head_acc * delta
	_head_lag += _head_lag_v * delta

	var spin_mult: float = 1.65 if (_run_blend > 0.35 or _dodge_fx_timer > 0.0) else (0.50 if _aim_active else 1.0)
	_head_ring_inner += delta * 0.62 * spin_mult
	_head_ring_outer -= delta * 0.44 * spin_mult
	_head_tighten = lerpf(_head_tighten, 1.0 if (_aim_active or _dodge_fx_timer > 0.0) else 0.0, 1.0 - exp(-14.0 * delta))

	if _dodge_fx_timer > 0.0:
		_dodge_fx_timer = maxf(0.0, _dodge_fx_timer - delta)
	if _strike_fx_timer > 0.0:
		_strike_fx_timer = maxf(0.0, _strike_fx_timer - delta)

	for sm in _smear_pool:
		if bool(sm["active"]):
			sm["age"] = float(sm["age"]) + delta
			if float(sm["age"]) >= float(sm["dur"]):
				sm["active"] = false

	for i in range(_landing_rings.size() - 1, -1, -1):
		_landing_rings[i]["age"] = float(_landing_rings[i]["age"]) + delta
		if float(_landing_rings[i]["age"]) >= float(_landing_rings[i]["dur"]):
			_landing_rings.remove_at(i)

	_solve_procedural_pose(delta)
	_refresh_bone_cache_and_sprites()
	queue_redraw()


func _solve_procedural_pose(delta: float) -> void:
	if not is_instance_valid(_b_hip):
		return

	# 1. Position dynamique du bassin (rebond de foulée + ressort squash/stretch + baisse de dérapage)
	var run_bob: float = -absf(sin(_stride_phase)) * 3.8 * _run_blend * (1.0 - _skid_blend)
	var breathe_bob: float = sin(_time * 2.5) * 1.1 * (1.0 - _run_blend)
	var skid_drop: float = 5.5 * _skid_blend
	var dodge_drop: float = 7.0 if _dodge_fx_timer > 0.02 else 0.0
	var avg_floor_y: float = (_floor_y_f + _floor_y_b) * 0.5 if not _airborne else 0.0

	var hip_x: float = 2.0 * _run_blend - 3.5 * _skid_blend
	var hip_y: float = -44.2 + run_bob + breathe_bob + _hip_dy + skid_drop + dodge_drop + avg_floor_y
	_b_hip.position = Vector2(hip_x, hip_y)

	# 2. Colonne & tête
	_b_spine_lo.rotation = _spine_lean * 0.54
	_b_spine_hi.rotation = _spine_lean * 0.46
	_b_head.position = Vector2(_head_lag.x, -12.0 + _head_lag.y)

	# 3. Cibles des deux pieds en IK 2-os
	var target_ft_f: Vector2
	var target_ft_b: Vector2

	if _dodge_fx_timer > 0.02:
		target_ft_f = Vector2(6.0, -14.0)
		target_ft_b = Vector2(-24.0, -10.0)
	elif _airborne:
		# Posture aérienne fluide pilotée par vy (montée -> apex -> chute)
		var vy_norm: float = clampf(_local_vel.y / 650.0, -1.0, 1.0)
		if vy_norm < 0.0:
			var up_u: float = -vy_norm
			target_ft_f = Vector2(lerpf(11.0, 15.0, up_u), lerpf(-7.0, -18.0, up_u))
			target_ft_b = Vector2(lerpf(-9.0, -17.0, up_u), lerpf(-4.0, -3.0, up_u))
		else:
			target_ft_f = Vector2(lerpf(11.0, 9.5, vy_norm), lerpf(-7.0, 1.0, vy_norm))
			target_ft_b = Vector2(lerpf(-9.0, -8.5, vy_norm), lerpf(-4.0, -3.0, vy_norm))
	else:
		# Au sol : interpolation continue Idle <-> Marche glissée <-> Grande foulée athlétique <-> Skid
		var stride_len: float = lerpf(7.5, 28.5, _run_blend)
		var lift_h: float = lerpf(1.8, 21.5, _run_blend * _run_blend)

		var sf: float = sin(_stride_phase)
		var cf: float = cos(_stride_phase)
		var lift_f: float = (sf * 0.72 + maxf(0.0, sin(_stride_phase * 2.0)) * 0.56) * lift_h if sf > 0.0 else 0.0
		var run_f := Vector2(-cf * stride_len, _floor_y_f - lift_f)

		var sb: float = sin(_stride_phase + PI)
		var cb: float = cos(_stride_phase + PI)
		var lift_b: float = (sb * 0.72 + maxf(0.0, sin((_stride_phase + PI) * 2.0)) * 0.56) * lift_h if sb > 0.0 else 0.0
		var run_b := Vector2(-cb * stride_len, _floor_y_b - lift_b)

		var idle_f := Vector2(8.5 if not _aim_active else 12.5, _floor_y_f)
		var idle_b := Vector2(-8.0 if not _aim_active else -11.5, _floor_y_b)

		var loco_w: float = clampf(_run_blend * 1.45, 0.0, 1.0)
		target_ft_f = idle_f.lerp(run_f, loco_w)
		target_ft_b = idle_b.lerp(run_b, loco_w)

		if _skid_blend > 0.02:
			# Pied avant planté loin devant qui gratte l'axe + pied arrière fléchi en appui bas
			var skid_f := Vector2(22.5, _floor_y_f)
			var skid_b := Vector2(-9.5, _floor_y_b)
			target_ft_f = target_ft_f.lerp(skid_f, _skid_blend)
			target_ft_b = target_ft_b.lerp(skid_b, _skid_blend)

	var foot_follow: float = 1.0 - exp(-34.0 * maxf(delta, 0.001))
	_foot_f_cur = _foot_f_cur.lerp(target_ft_f, foot_follow)
	_foot_b_cur = _foot_b_cur.lerp(target_ft_b, foot_follow)

	# Applique l'IK 2-os exact sur ThighF/KneeF et ThighB/KneeB (genou toujours plié vers +X)
	var hip_origin_f := _b_hip.position + Vector2(2.2, 0.0)
	var ik_leg_f := _solve_2bone_angles(hip_origin_f, _foot_f_cur, LEG_L1, LEG_L2, 1.0)
	_b_th_f.rotation = ik_leg_f.x - _b_hip.rotation
	_b_kn_f.rotation = ik_leg_f.y

	var hip_origin_b := _b_hip.position + Vector2(-2.2, 0.0)
	var ik_leg_b := _solve_2bone_angles(hip_origin_b, _foot_b_cur, LEG_B_L1, LEG_B_L2, 1.0)
	_b_th_b.rotation = ik_leg_b.x - _b_hip.rotation
	_b_kn_b.rotation = ik_leg_b.y

	# 4. Bras en ressort amorti (follow-through) + IK analytique instantané en Aim_Hold / Strike
	var spine_rot: float = _b_hip.rotation + _b_spine_lo.rotation + _b_spine_hi.rotation + _b_clavicle.rotation
	var clav_pos: Vector2 = _b_hip.position + Vector2(0.0, -11.5).rotated(_b_spine_lo.rotation) + Vector2(0.0, -11.5).rotated(_b_spine_lo.rotation + _b_spine_hi.rotation)
	var sh_f_pos: Vector2 = clav_pos + Vector2(5.5, 1.5).rotated(spine_rot)
	var sh_b_pos: Vector2 = clav_pos + Vector2(-5.5, 1.5).rotated(spine_rot)

	var desired_hand_f: Vector2
	var desired_hand_b: Vector2

	if _dodge_fx_timer > 0.02:
		desired_hand_f = sh_f_pos + Vector2(-24.0, 8.0)
		desired_hand_b = sh_b_pos + Vector2(-28.0, 5.0)
	elif _strike_fx_timer > 0.0:
		var su: float = 1.0 - clampf(_strike_fx_timer / maxf(_strike_fx_dur, 0.01), 0.0, 1.0)
		var sw_y: float = lerpf(-10.0, 8.0, su) if (_strike_combo_idx % 2 == 1) else lerpf(10.0, -9.0, su)
		desired_hand_f = sh_f_pos + Vector2(35.0, sw_y)
		desired_hand_b = sh_b_pos + Vector2(-20.0, 11.0)
	elif _airborne:
		var vy_n: float = clampf(_local_vel.y / 600.0, -1.0, 1.0)
		desired_hand_f = sh_f_pos + Vector2(lerpf(-16.0, 16.0, (vy_n + 1.0) * 0.5), lerpf(16.0, -12.0, (vy_n + 1.0) * 0.5))
		desired_hand_b = sh_b_pos + Vector2(lerpf(-20.0, -16.0, (vy_n + 1.0) * 0.5), lerpf(14.0, -14.0, (vy_n + 1.0) * 0.5))
	elif _skid_blend > 0.15:
		desired_hand_f = sh_f_pos + Vector2(22.0, -8.0)
		desired_hand_b = sh_b_pos + Vector2(-22.0, -4.0)
	else:
		# Balancement athlétique opposé aux jambes en course + respiration flottante ouverte au repos
		var arm_swing: float = cos(_stride_phase) # Opposé à -cos(_stride_phase) de la jambe avant !
		var idle_sway: float = sin(_time * 2.2) * 1.8
		var run_hand_f := sh_f_pos + Vector2(arm_swing * 24.5 + 3.5, 11.5 - maxf(0.0, arm_swing) * 8.5 - maxf(0.0, -arm_swing) * 4.5)
		var run_hand_b := sh_b_pos + Vector2(-arm_swing * 23.0 + 1.5, 11.5 - maxf(0.0, -arm_swing) * 8.0 - maxf(0.0, arm_swing) * 4.5)
		var idle_hand_f := sh_f_pos + Vector2(11.5 + idle_sway, 25.0)
		var idle_hand_b := sh_b_pos + Vector2(-10.5 - idle_sway * 0.8, 24.5)
		desired_hand_f = idle_hand_f.lerp(run_hand_f, _run_blend)
		desired_hand_b = idle_hand_b.lerp(run_hand_b, _run_blend)
		if _aim_active:
			desired_hand_b = sh_b_pos + Vector2(-19.0, 12.0)

	# Ressort amorti follow-through sur les mains (sauf visée IK directe et frappe éclair)
	var arm_stiff: float = 950.0 if _strike_fx_timer > 0.0 else 420.0
	var arm_damp: float = 42.0 if _strike_fx_timer > 0.0 else 25.0
	_arm_f_vel += (arm_stiff * (desired_hand_f - _arm_f_pos) - arm_damp * _arm_f_vel) * delta
	_arm_f_pos += _arm_f_vel * delta
	_arm_b_vel += (380.0 * (desired_hand_b - _arm_b_pos) - 24.0 * _arm_b_vel) * delta
	_arm_b_pos += _arm_b_vel * delta

	if _aim_active:
		# IK analytique instantané : HandTipF verrouillé sur _aim_local_dir dès la frame 1
		var base_ang: float = atan2(-_aim_local_dir.x, _aim_local_dir.y)
		var bend_a: float = 0.14
		_b_sh_f.rotation = base_ang - spine_rot + bend_a
		_b_el_f.rotation = -2.0 * bend_a
		_arm_f_pos = sh_f_pos + _aim_local_dir * (ARM_F_L1 + ARM_F_L2 - 1.0)
		_arm_f_vel = Vector2.ZERO
	else:
		var ik_arm_f := _solve_2bone_angles(sh_f_pos, _arm_f_pos, ARM_F_L1, ARM_F_L2, -1.0)
		_b_sh_f.rotation = ik_arm_f.x - spine_rot
		_b_el_f.rotation = ik_arm_f.y

	var ik_arm_b := _solve_2bone_angles(sh_b_pos, _arm_b_pos, ARM_B_L1, ARM_B_L2, -1.0)
	_b_sh_b.rotation = ik_arm_b.x - spine_rot
	_b_el_b.rotation = ik_arm_b.y


func _solve_2bone_angles(origin: Vector2, target: Vector2, l1: float, l2: float, bend_sign: float) -> Vector2:
	## Résout l'IK 2-os analytique exact pour des os orientés en +Y au repos.
	## bend_sign = +1.0 -> genou plié vers l'avant (+X) ; bend_sign = -1.0 -> coude plié vers l'arrière (-X).
	var d: Vector2 = target - origin
	var r: float = clampf(d.length(), 4.0, l1 + l2 - 0.12)
	var base_rot: float = atan2(-d.x, d.y)
	var cos_a: float = clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)
	var cos_b: float = clampf((l1 * l1 + l2 * l2 - r * r) / (2.0 * l1 * l2), -1.0, 1.0)
	var a: float = acos(cos_a)
	var ext_bend: float = PI - acos(cos_b)
	return Vector2(base_rot - bend_sign * a, bend_sign * ext_bend)


func set_aim_context(active: bool, local_dir: Vector2, gauge_ratio: float) -> void:
	_aim_active = active
	if local_dir.length_squared() > 0.001:
		_aim_local_dir = local_dir.normalized()
	_aim_ratio = clampf(gauge_ratio, 0.0, 1.0)
	if _aim_active and is_instance_valid(_b_hip):
		_solve_procedural_pose(0.001)
		_refresh_bone_cache_and_sprites()


func trigger_jump_impulse(is_double_jump: bool) -> void:
	_hip_dy = 3.2
	_hip_vy = -165.0 if is_double_jump else -145.0
	if is_double_jump:
		# Smear arc courbe vif sous l'impulsion vectorielle (0.08 s)
		_spawn_smear(
			Vector2(-24.0 * facing_sign, -4.0),
			Vector2(0.0, -22.0),
			Vector2(24.0 * facing_sign, -4.0),
			COL_WHITE_FG,
			0.085
		)
	else:
		_spawn_smear(
			Vector2(-10.0 * facing_sign, 2.0),
			Vector2(4.0 * facing_sign, -26.0),
			Vector2(14.0 * facing_sign, -46.0),
			Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, 0.88),
			0.08
		)


func trigger_landing_compression(impact_speed: float) -> void:
	_hip_vy += clampf(impact_speed * 0.34, 75.0, 235.0)
	_landing_rings.append({
		"x": 0.0,
		"age": 0.0,
		"dur": 0.36,
		"max_rx": lerpf(18.0, 42.0, clampf(impact_speed / 820.0, 0.25, 1.0)),
	})
	if _landing_rings.size() > 3:
		_landing_rings.remove_at(0)


func trigger_dodge_fx() -> void:
	_dodge_fx_timer = 0.18
	_spawn_smear(
		Vector2(-38.0 * facing_sign, -38.0),
		Vector2(-12.0 * facing_sign, -46.0),
		Vector2(18.0 * facing_sign, -36.0),
		COL_WHITE_FG,
		0.08
	)


func trigger_strike_fx(is_parry: bool, combo_idx: int) -> void:
	_strike_is_parry = is_parry
	_strike_combo_idx = combo_idx
	_strike_fx_dur = 0.16 if is_parry else 0.12
	_strike_fx_timer = _strike_fx_dur
	var up_sgn: float = 1.0 if (combo_idx % 2 == 1) else -1.0
	_spawn_smear(
		Vector2(8.0 * facing_sign, (-66.0 if up_sgn > 0.0 else -22.0)),
		Vector2(46.0 * facing_sign, -44.0),
		Vector2(14.0 * facing_sign, (-20.0 if up_sgn > 0.0 else -66.0)),
		COL_GOLD if is_parry else COL_WHITE_FG,
		0.09 if is_parry else 0.08
	)


func _spawn_smear(p0: Vector2, ctrl: Vector2, p1: Vector2, col: Color, dur: float = 0.08) -> void:
	var sm: Dictionary = _smear_pool[_smear_cursor]
	_smear_cursor = (_smear_cursor + 1) % _smear_pool.size()
	sm["active"] = true
	sm["age"] = 0.0
	sm["dur"] = dur
	sm["p0"] = p0
	sm["ctrl"] = ctrl
	sm["p1"] = p1
	sm["col"] = col


func get_front_tip_global_position() -> Vector2:
	return to_global(_p_tip_f)


func get_front_foot_global_position() -> Vector2:
	return to_global(_p_ft_f)


func get_back_foot_global_position() -> Vector2:
	return to_global(_p_ft_b)


func _mir(b: Bone2D) -> Vector2:
	var p: Vector2 = to_local(b.global_position)
	p.x *= facing_sign
	return p


func _refresh_bone_cache_and_sprites() -> void:
	if not is_instance_valid(_b_hip):
		return
	# Force la mise à jour immédiate des Transform2D de Skeleton2D avant lecture !
	_p_hip = Vector2(_b_hip.position.x * facing_sign, _b_hip.position.y)
	var sp_lo_rot: float = _b_hip.rotation + _b_spine_lo.rotation
	var sp_hi_rot: float = sp_lo_rot + _b_spine_hi.rotation
	var clav_unmir: Vector2 = _b_hip.position + Vector2(0.0, -11.5).rotated(sp_lo_rot) + Vector2(0.0, -11.5).rotated(sp_hi_rot)
	_p_clav = Vector2(clav_unmir.x * facing_sign, clav_unmir.y)

	var head_unmir: Vector2 = clav_unmir + _b_head.position.rotated(sp_hi_rot * 0.35)
	_p_head = Vector2(head_unmir.x * facing_sign, head_unmir.y)

	var sh_f_unmir: Vector2 = clav_unmir + Vector2(5.5, 1.5).rotated(sp_hi_rot)
	var el_f_unmir: Vector2 = sh_f_unmir + Vector2(0.0, ARM_F_L1).rotated(sp_hi_rot + _b_sh_f.rotation)
	var tip_f_unmir: Vector2 = el_f_unmir + Vector2(0.0, ARM_F_L2).rotated(sp_hi_rot + _b_sh_f.rotation + _b_el_f.rotation)
	_p_sh_f = Vector2(sh_f_unmir.x * facing_sign, sh_f_unmir.y)
	_p_el_f = Vector2(el_f_unmir.x * facing_sign, el_f_unmir.y)
	_p_tip_f = Vector2(tip_f_unmir.x * facing_sign, tip_f_unmir.y)

	var sh_b_unmir: Vector2 = clav_unmir + Vector2(-5.5, 1.5).rotated(sp_hi_rot)
	var el_b_unmir: Vector2 = sh_b_unmir + Vector2(0.0, ARM_B_L1).rotated(sp_hi_rot + _b_sh_b.rotation)
	var tip_b_unmir: Vector2 = el_b_unmir + Vector2(0.0, ARM_B_L2).rotated(sp_hi_rot + _b_sh_b.rotation + _b_el_b.rotation)
	_p_sh_b = Vector2(sh_b_unmir.x * facing_sign, sh_b_unmir.y)
	_p_el_b = Vector2(el_b_unmir.x * facing_sign, el_b_unmir.y)
	_p_tip_b = Vector2(tip_b_unmir.x * facing_sign, tip_b_unmir.y)

	var th_f_unmir: Vector2 = _b_hip.position + Vector2(2.2, 0.0)
	var kn_f_unmir: Vector2 = th_f_unmir + Vector2(0.0, LEG_L1).rotated(_b_hip.rotation + _b_th_f.rotation)
	var ft_f_unmir: Vector2 = kn_f_unmir + Vector2(0.0, LEG_L2).rotated(_b_hip.rotation + _b_th_f.rotation + _b_kn_f.rotation)
	_p_th_f = Vector2(th_f_unmir.x * facing_sign, th_f_unmir.y)
	_p_kn_f = Vector2(kn_f_unmir.x * facing_sign, kn_f_unmir.y)
	_p_ft_f = Vector2(ft_f_unmir.x * facing_sign, ft_f_unmir.y)

	var th_b_unmir: Vector2 = _b_hip.position + Vector2(-2.2, 0.0)
	var kn_b_unmir: Vector2 = th_b_unmir + Vector2(0.0, LEG_B_L1).rotated(_b_hip.rotation + _b_th_b.rotation)
	var ft_b_unmir: Vector2 = kn_b_unmir + Vector2(0.0, LEG_B_L2).rotated(_b_hip.rotation + _b_th_b.rotation + _b_kn_b.rotation)
	_p_th_b = Vector2(th_b_unmir.x * facing_sign, th_b_unmir.y)
	_p_kn_b = Vector2(kn_b_unmir.x * facing_sign, kn_b_unmir.y)
	_p_ft_b = Vector2(ft_b_unmir.x * facing_sign, ft_b_unmir.y)

	var aim_world_dir := Vector2(_aim_local_dir.x * facing_sign, _aim_local_dir.y)
	var head_c := _p_head + ((aim_world_dir * 1.6) if _aim_active else Vector2.ZERO)

	if not _halos.is_empty():
		(_halos["head"] as Sprite2D).position = head_c
		(_halos["tip_f"] as Sprite2D).position = _p_tip_f
		(_halos["tip_b"] as Sprite2D).position = _p_tip_b
		(_halos["ft_f"] as Sprite2D).position = _p_ft_f
		(_halos["ft_b"] as Sprite2D).position = _p_ft_b
		(_halos["hip"] as Sprite2D).position = _p_hip
		var aim_sc: float = 0.26 if _aim_active else 0.21
		(_halos["tip_f"] as Sprite2D).scale = Vector2(aim_sc, aim_sc)

	if not _dots.is_empty():
		(_dots["head"] as Sprite2D).position = head_c
		(_dots["tip_f"] as Sprite2D).position = _p_tip_f
		(_dots["tip_b"] as Sprite2D).position = _p_tip_b
		(_dots["ft_f"] as Sprite2D).position = _p_ft_f
		(_dots["ft_b"] as Sprite2D).position = _p_ft_b
		(_dots["hip"] as Sprite2D).position = _p_hip
		(_dots["kn_f"] as Sprite2D).position = _p_kn_f
		(_dots["kn_b"] as Sprite2D).position = _p_kn_b
		(_dots["el_f"] as Sprite2D).position = _p_el_f
		(_dots["el_b"] as Sprite2D).position = _p_el_b
		(_dots["clav"] as Sprite2D).position = _p_clav


func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _eval_quad(p0: Vector2, c: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return (u * u) * p0 + (2.0 * u * t) * c + (t * t) * p1


func _append_quad_dashed(pts: PackedVector2Array, cols: PackedColorArray, p0: Vector2, ctrl: Vector2, p1: Vector2, pat_idx: int, c: Color) -> void:
	var spans: Array = DASH_PATTERNS[pat_idx % 5]
	for sp in spans:
		var t0: float = float(sp[0])
		var t1: float = float(sp[1])
		var segs: int = 2 if (t1 - t0) > 0.18 else 1
		var prev := _eval_quad(p0, ctrl, p1, t0)
		for s in range(1, segs + 1):
			var t: float = lerpf(t0, t1, float(s) / float(segs))
			var cur := _eval_quad(p0, ctrl, p1, t)
			_push_seg(pts, cols, prev, cur, c)
			prev = cur


func _append_quad_solid(pts: PackedVector2Array, cols: PackedColorArray, p0: Vector2, ctrl: Vector2, p1: Vector2, steps: int, c: Color) -> void:
	var prev := p0
	for s in range(1, steps + 1):
		var cur := _eval_quad(p0, ctrl, p1, float(s) / float(steps))
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _append_elliptical_arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	var lx0: float = cos(a0) * rx
	var ly0: float = sin(a0) * ry
	var prev := center + Vector2(lx0 * ct - ly0 * st, lx0 * st + ly0 * ct)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		var cur := center + Vector2(lx * ct - ly * st, lx * st + ly * ct)
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _append_limb(p0: Vector2, p1: Vector2, bow: float, c_main: Color, c_echo: Color, is_fg: bool, pat_id: int) -> void:
	var seg: Vector2 = p1 - p0
	if seg.length_squared() < 4.0:
		return
	var perp: Vector2 = seg.orthogonal().normalized() * facing_sign
	var mid: Vector2 = (p0 + p1) * 0.5 + perp * bow
	var echo_off := Vector2(-2.8 * facing_sign, 1.1)
	_append_quad_dashed(_thin_pts, _thin_col, p0 + echo_off, mid + echo_off, p1 + echo_off, pat_id + 4, c_echo)
	if is_fg:
		_append_quad_dashed(_fg_pts, _fg_col, p0, mid, p1, pat_id, c_main)
	else:
		_append_quad_dashed(_mid_pts, _mid_col, p0, mid, p1, pat_id, c_main)


func _append_interior_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, alpha_mult: float) -> void:
	var v_in: Vector2 = (p_prev - p_joint).normalized()
	var v_out: Vector2 = (p_next - p_joint).normalized()
	var inner_ang: float = acos(clampf(v_in.dot(v_out), -1.0, 1.0))
	var bend: float = clampf((PI - inner_ang) / (PI * 0.72), 0.0, 1.0)
	if bend < 0.14:
		return
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.28 + 0.54 * bend) * alpha_mult)
	_append_elliptical_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, a0 + signf(diff) * 0.14, a0 + diff * 0.86, 6, col)


func _draw() -> void:
	if not is_instance_valid(_b_hip):
		return

	_thin_pts.clear()
	_thin_col.clear()
	_mid_pts.clear()
	_mid_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	_opt_pts.clear()
	_opt_col.clear()

	var w_fg := COL_WHITE_FG * _invuln_tint
	var w_bg := COL_WHITE_BG * _invuln_tint
	var s_fg := COL_SLATE_FG * _invuln_tint
	var s_bg := COL_SLATE_BG * _invuln_tint

	# 0. Ondes d'appui, parabole de saut discrète & smear arcs 0.08 s dessinés à la main
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(5.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.22
		var c := Vector2(float(ring["x"]), _floor_y_f)
		var a: float = (1.0 - u) * 0.78
		_append_elliptical_arc(_thin_pts, _thin_col, c, rx, ry, 0.0, 0.0, TAU, 14, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a * 0.72))
		_append_elliptical_arc(_mid_pts, _mid_col, c, rx * 0.62, ry * 0.62, 0.0, 0.0, TAU, 12, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, a * 0.86))

	if _airborne:
		var vx: float = clampf(_local_vel.x * 0.075, -26.0, 32.0) * facing_sign
		var vy: float = clampf(_local_vel.y * 0.025, -12.0, 12.0)
		var p0 := Vector2(-28.0 * facing_sign - vx * 0.35, _p_hip.y + 52.0 - vy * 0.4)
		var ctrl := Vector2(0.0, _p_hip.y + 30.0)
		var p1 := Vector2(30.0 * facing_sign + vx * 0.35, _p_hip.y + 45.0 + vy * 0.4)
		for i in range(10):
			var u0: float = float(i) / 10.0
			var u1: float = (float(i) + 0.48) / 10.0
			var env: float = sin(clampf((u0 + u1) * 0.5, 0.0, 1.0) * PI)
			_push_seg(_thin_pts, _thin_col, _eval_quad(p0, ctrl, p1, u0), _eval_quad(p0, ctrl, p1, u1), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.52))

	# Smear arcs 2D ultra-rapides (0.08 s) : ruban courbé dédoublé (blanc vif + fin filet or)
	for sm in _smear_pool:
		if not bool(sm["active"]):
			continue
		var su: float = clampf(float(sm["age"]) / float(sm["dur"]), 0.0, 1.0)
		var fade: float = 1.0 - su * su
		var sc_col: Color = sm["col"]
		var c1 := Color(sc_col.r, sc_col.g, sc_col.b, sc_col.a * fade * 0.92)
		var c2 := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.65)
		var sp0: Vector2 = sm["p0"]
		var sctrl: Vector2 = sm["ctrl"]
		var sp1: Vector2 = sm["p1"]
		# Fenêtre glissante sur la courbe pour donner un vrai fouetté d'animation 2D !
		var t_a: float = su * 0.35
		var t_b: float = minf(1.0, 0.45 + su * 0.65)
		var prev_a := _eval_quad(sp0, sctrl, sp1, t_a)
		for k in range(1, 8):
			var tk: float = lerpf(t_a, t_b, float(k) / 7.0)
			var cur_a := _eval_quad(sp0, sctrl, sp1, tk)
			_push_seg(_opt_pts, _opt_col, prev_a, cur_a, c1)
			_push_seg(_thin_pts, _thin_col, prev_a + Vector2(-2.0 * facing_sign, 1.5), cur_a + Vector2(-2.0 * facing_sign, 1.5), c2)
			prev_a = cur_a

	# 1. Membres ARRIÈRE
	_append_limb(_p_sh_b, _p_el_b, 1.6, w_bg, s_bg, false, 1)
	_append_limb(_p_el_b, _p_tip_b, 1.4, w_bg, s_bg, false, 2)
	_append_limb(_p_th_b, _p_kn_b, 2.0, w_bg, s_bg, false, 3)
	_append_limb(_p_kn_b, _p_ft_b, 1.6, w_bg, s_bg, false, 0)
	_append_interior_joint_arc(_p_sh_b, _p_el_b, _p_tip_b, 4.4, 0.46)
	_append_interior_joint_arc(_p_th_b, _p_kn_b, _p_ft_b, 4.8, 0.50)

	# 2. Colonne vertébrale en vraie courbe de Bézier cambrée par l'accélération (ax) et vy
	var sp_perp: Vector2 = (_p_clav - _p_hip).orthogonal().normalized() * facing_sign
	var sp_ctrl: Vector2 = (_p_hip + _p_clav) * 0.5 + sp_perp * (-2.4 - _spine_camber)
	var sp_echo := Vector2(-2.8 * facing_sign, 1.1)
	_append_quad_dashed(_thin_pts, _thin_col, _p_hip + sp_echo, sp_ctrl + sp_echo, _p_clav + sp_echo, 4, s_fg)
	_append_quad_dashed(_fg_pts, _fg_col, _p_hip, sp_ctrl, _p_clav, 0, w_fg)
	_append_quad_solid(_thin_pts, _thin_col, _p_sh_b, _p_clav + Vector2(0.0, -2.0), _p_sh_f, 6, COL_GOLD_DIM)

	# 3. Membres AVANT
	_append_limb(_p_th_f, _p_kn_f, -2.0, w_fg, s_fg, true, 0)
	_append_limb(_p_kn_f, _p_ft_f, -1.6, w_fg, s_fg, true, 1)
	_append_limb(_p_sh_f, _p_el_f, -1.7, w_fg, s_fg, true, 2)
	_append_limb(_p_el_f, _p_tip_f, -1.4, w_fg, s_fg, true, 3)

	_append_interior_joint_arc(_p_clav, _p_hip, _p_kn_f, 6.0, 0.84)
	_append_interior_joint_arc(_p_th_f, _p_kn_f, _p_ft_f, 5.2, 0.88)
	_append_interior_joint_arc(_p_sh_f, _p_el_f, _p_tip_f, 4.8, 0.86)

	# 4. Tête Astrolabe épurée haute lisibilité (2 anneaux brisés nets + 4 traits cardinaux + point doré central)
	var sc: float = 1.0 - _head_tighten * 0.06
	var aim_world_dir := Vector2(_aim_local_dir.x * facing_sign, _aim_local_dir.y)
	var hc: Vector2 = _p_head + ((aim_world_dir * 1.6) if _aim_active else Vector2.ZERO)
	draw_circle(hc, 8.2 * sc, COL_VOID_INNER)

	# Discret écho ardoise 2.5D en arrière-plan
	var hc_echo := hc + Vector2(-1.6 * facing_sign, 1.0)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_echo, 9.2 * sc, 8.8 * sc, 0.16, _head_ring_outer + 0.45, _head_ring_outer + 2.15, 5, s_fg)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_echo, 9.2 * sc, 8.8 * sc, 0.16, _head_ring_outer + 3.55, _head_ring_outer + 5.15, 5, s_fg)

	# Anneau 1 (intérieur blanc craie lumineux : 2 arcs brisés ouverts et aérés comme sur ref_hero_astrolabe.png)
	var tilt_a: float = clampf(_spine_lean * facing_sign * 0.35, -0.22, 0.22)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, 6.9 * sc, 7.1 * sc, tilt_a, _head_ring_inner + 0.42, _head_ring_inner + 2.28, 6, w_fg)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, 6.9 * sc, 7.1 * sc, tilt_a, _head_ring_inner + 3.58, _head_ring_inner + 5.22, 6, w_fg)

	# Anneau 2 (extérieur or-champagne fin : 3 arcs brisés asymétriques ouverts)
	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.94)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, 10.4 * sc, 10.1 * sc, -tilt_a * 0.5, _head_ring_outer - 0.65, _head_ring_outer + 0.95, 5, g_col)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, 10.4 * sc, 10.1 * sc, -tilt_a * 0.5, _head_ring_outer + 1.70, _head_ring_outer + 3.30, 5, g_col)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 10.4 * sc, 10.1 * sc, -tilt_a * 0.5, _head_ring_outer + 4.05, _head_ring_outer + 5.10, 4, g_col)

	# 4 courts traits cardinaux nets (lisibles à 88 px comme au dézoom 0.44×)
	for i in range(4):
		var ca: float = float(CARDINAL_ANGLES[i]) + tilt_a * 0.65
		var cd := Vector2(cos(ca), sin(ca))
		_push_seg(_thin_pts, _thin_col, hc + cd * (8.4 * sc), hc + cd * (13.0 * sc), g_col if (i % 2 == 0) else w_fg)

	# 5. Arc géométrique de Frappe / Parade
	if _strike_fx_timer > 0.0:
		var u: float = 1.0 - clampf(_strike_fx_timer / maxf(_strike_fx_dur, 0.01), 0.0, 1.0)
		var alpha: float = sin(clampf(1.0 - u, 0.0, 1.0) * PI * 0.5)
		var arc_c: Vector2 = _p_tip_f - Vector2(12.0 * facing_sign, 0.0)
		var r_out: float = 38.0 if _strike_is_parry else (34.0 if _strike_combo_idx == 3 else 29.0)
		var base_dir_a: float = 0.0 if facing_sign > 0.0 else PI
		var a0: float = base_dir_a - (1.45 if _strike_is_parry else 1.08)
		var a1: float = base_dir_a + (1.45 if _strike_is_parry else 0.78)
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha * 0.94)
		var wc := Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, alpha * 0.92)
		_append_elliptical_arc(_opt_pts, _opt_col, arc_c, r_out, r_out, 0.0, a0, a1, 14, gc)
		_append_elliptical_arc(_fg_pts, _fg_col, arc_c, r_out - 5.5, r_out - 5.5, 0.0, a0 + 0.16, a1 - 0.16, 12, wc)

	# 6. Visée Tactique (jauge autour du point doré avant + rayon de visée doré)
	if _aim_active:
		var dir: Vector2 = aim_world_dir.normalized()
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92)
		var rem: float = maxf(0.03, 1.0 - _aim_ratio)
		_append_elliptical_arc(_mid_pts, _mid_col, _p_tip_f, 7.5, 7.5, 0.0, -PI * 0.5, -PI * 0.5 + TAU * rem, 14, gc)
		var d_cur: float = 40.0
		var ray_len: float = 420.0
		while d_cur < ray_len:
			var d_end: float = minf(ray_len, d_cur + 11.0)
			var fade: float = 1.0 - (d_cur / ray_len) * 0.78
			_push_seg(_mid_pts, _mid_col, _p_tip_f + dir * d_cur, _p_tip_f + dir * d_end, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.85 * fade))
			d_cur += 19.0

	if _thin_pts.size() >= 2:
		draw_multiline_colors(_thin_pts, _thin_col, 1.0, false)
	_vbatch.begin()
	_vbatch.add_lines(_mid_pts, _mid_col, 1.55)
	_vbatch.add_lines(_fg_pts, _fg_col, 2.05)
	_vbatch.add_lines(_opt_pts, _opt_col, 2.60)
	_vbatch.end_and_draw(self)
