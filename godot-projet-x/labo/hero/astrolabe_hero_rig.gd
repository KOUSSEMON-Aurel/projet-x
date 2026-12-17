class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe (~88 px) — Animation Procédurale Organique Corps Entier (esprit Animation vs. Math).
## - Locomotion athlétique Marche -> Course : enjambée allongée (+70 %), courbe de pied asymétrique avec vraie
##   poussée au sol, suspension aérienne, fouetté rapide du talon sous le bassin et grand balancement opposé des bras.
## - Line of Action vivante : buste ~6° en marche, 28–33° en sprint, courbe Bézier dynamique, retournement fluide (~0.09 s).
## - Engagement COMPLET du corps (Anticipation 0.04 s -> Snap/Fente 0.07 s -> Follow-Through amorti 0.14 s) :
##   fentes complètes en Frappe/Parade, posture ancrée + recul de lancer sur Aim_Hold [ − ], saut étiré -> apex ->
##   regroupement acrobatique en double-saut '^' -> ouverture en chute, plongeon + sortie glissée fluide en esquive.
## - Synchronisation exacte des pas sur le contact réel du point doré avec l'axe du sol (signal foot_planted).
## - Batching Slice02VectorBatch zéro-allocation conservé intact (>= 400 FPS sans VSync, P99 <= 6 ms).

signal foot_planted(foot_world_pos: Vector2, speed_ratio: float)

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

# Enveloppe temporelle universelle des gestes corps entier (Anticipation -> Snap/Fente -> Follow-Through)
const STRIKE_ANT_DUR := 0.04
const STRIKE_SNAP_DUR := 0.07
const STRIKE_REC_DUR := 0.14
const STRIKE_TOTAL_DUR := 0.25

const DODGE_ACTIVE_DUR := 0.14
const DODGE_RECOVER_DUR := 0.14
const DODGE_TOTAL_DUR := 0.28

const THROW_RECOIL_DUR := 0.22
const DJUMP_TUCK_DUR := 0.24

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

var facing_sign: float = 1.0 # Direction logique (+1 droite, -1 gauche)
var _visual_facing: float = 1.0 # Direction visuelle lissée sur ~0.09 s (fini le snap sec 1 frame !)

# Locomotion & ressorts amortis
var _time: float = 0.0
var _gait_cycle: float = 0.0 # Phase normalisée [0.0, 1.0) calée sur la distance réelle
var _move_blend: float = 0.0
var _sprint_blend: float = 0.0
var _skid_blend: float = 0.0
var _aim_pose_blend: float = 0.0
var _foot_sfx_cd: float = 0.0

var _hip_dy: float = 0.0
var _hip_vy: float = 0.0
var _hip_dx_spring: float = 0.0
var _hip_vx_spring: float = 0.0
var _spine_lean: float = 0.0
var _spine_lean_v: float = 0.0
var _spine_camber: float = 0.0
var _land_recover_timer: float = 0.0

var _head_lag := Vector2.ZERO
var _head_lag_v := Vector2.ZERO
var _head_ring_inner: float = 0.0
var _head_ring_outer: float = 0.0
var _head_tighten: float = 0.0

var _arm_f_pos := Vector2(16.0, -34.0)
var _arm_f_vel := Vector2.ZERO
var _arm_b_pos := Vector2(-15.0, -32.0)
var _arm_b_vel := Vector2.ZERO

var _foot_f_cur := Vector2(11.5, 0.0)
var _foot_b_cur := Vector2(-9.5, 0.0)

var _aim_active: bool = false
var _aim_local_dir := Vector2.RIGHT
var _aim_ratio: float = 0.0

var _airborne: bool = false
var _local_vel := Vector2.ZERO
var _local_ax: float = 0.0
var _floor_y_f: float = 0.0
var _floor_y_b: float = 0.0
var _invuln_tint: Color = Color.WHITE

# Enveloppes temporelles des gestes corps entier
var _strike_elapsed: float = 99.0
var _strike_is_parry: bool = false
var _strike_combo_idx: int = 1
var _strike_fx_timer: float = 0.0
var _strike_fx_dur: float = 0.16

var _dodge_elapsed: float = 99.0
var _throw_recoil_elapsed: float = 99.0
var _throw_recoil_dir := Vector2.RIGHT
var _djump_tuck_elapsed: float = 99.0

# Pool pré-alloué de smear arcs rapides (0.08 s) + ondes d'appui
var _smear_pool: Array[Dictionary] = []
var _smear_cursor: int = 0
var _landing_rings: Array[Dictionary] = []
var _showcase_parabola: bool = false

var _halos: Dictionary = {}
var _dots: Dictionary = {}

# Buffers pré-alloués pour batching Slice02VectorBatch (0 allocation par frame, 1 seul objet CanvasCull)
var _vbatch = VEC_BATCH_SCRIPT.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _opt_pts := PackedVector2Array()
var _opt_col := PackedColorArray()

# Cache positions mirorées dans l'espace local du rig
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
	_visual_facing = facing_sign
	_gait_cycle = 0.0
	_move_blend = 0.0
	_sprint_blend = 0.0
	_skid_blend = 0.0
	_aim_pose_blend = 0.0
	_foot_sfx_cd = 0.0
	_hip_dy = 0.0
	_hip_vy = 0.0
	_hip_dx_spring = 0.0
	_hip_vx_spring = 0.0
	_spine_lean = 0.06
	_spine_lean_v = 0.0
	_spine_camber = 0.0
	_land_recover_timer = 0.0
	_head_lag = Vector2.ZERO
	_head_lag_v = Vector2.ZERO
	_foot_f_cur = Vector2(11.5, 0.0)
	_foot_b_cur = Vector2(-9.5, 0.0)
	_arm_f_pos = Vector2(16.0, -34.0)
	_arm_f_vel = Vector2.ZERO
	_arm_b_pos = Vector2(-15.0, -32.0)
	_arm_b_vel = Vector2.ZERO
	_strike_elapsed = 99.0
	_strike_fx_timer = 0.0
	_dodge_elapsed = 99.0
	_throw_recoil_elapsed = 99.0
	_djump_tuck_elapsed = 99.0
	_showcase_parabola = false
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
	# Retournement fluide sur ~0.09 s (vitesse 22/s entre -1 et +1), plus vif en visée pour verrouiller [ − ]
	var turn_speed: float = 36.0 if _aim_active else 22.0
	_visual_facing = move_toward(_visual_facing, facing_sign, turn_speed * delta)

	_airborne = is_airborne
	_local_vel = Vector2(world_vel.x * facing_sign, world_vel.y)
	_local_ax = world_ax * facing_sign
	_floor_y_f = floor_dy_front
	_floor_y_b = floor_dy_back
	_invuln_tint = invuln_col

	_time += delta
	_foot_sfx_cd = maxf(0.0, _foot_sfx_cd - delta)
	_land_recover_timer = maxf(0.0, _land_recover_timer - delta)

	var speed_ratio: float = clampf(absf(world_vel.x) / 430.0, 0.0, 1.0)
	var target_move: float = 0.0 if _airborne else smoothstep(0.03, 0.22, speed_ratio)
	var target_sprint: float = 0.0 if _airborne else smoothstep(0.42, 0.68, speed_ratio)
	_move_blend = lerpf(_move_blend, target_move, 1.0 - exp(-14.0 * delta))
	_sprint_blend = lerpf(_sprint_blend, target_sprint, 1.0 - exp(-11.0 * delta))
	_skid_blend = lerpf(_skid_blend, 1.0 if is_skidding else 0.0, 1.0 - exp(-22.0 * delta))
	_aim_pose_blend = lerpf(_aim_pose_blend, 1.0 if _aim_active else 0.0, 1.0 - exp(-20.0 * delta))

	# Avance la phase de foulée selon la distance réelle : ~112 px/cycle en marche, ~178 px/cycle en course (+74 % vs avant !)
	var planted_foot_idx: int = -1 # 0 = pied avant, 1 = pied arrière
	if not _airborne and not is_skidding and absf(ground_dx) > 0.08:
		var cycle_dist: float = lerpf(112.0, 178.0, _sprint_blend)
		var prev_cycle: float = _gait_cycle
		_gait_cycle = fmod(_gait_cycle + absf(ground_dx) / cycle_dist, 1.0)
		# Détection stricte du franchissement exact de pose d'appui (u = 0.0 avant, u = 0.5 arrière)
		if speed_ratio > 0.08 and _foot_sfx_cd <= 0.0 and _dodge_elapsed > DODGE_ACTIVE_DUR:
			if prev_cycle > _gait_cycle:
				planted_foot_idx = 0
			elif prev_cycle < 0.5 and _gait_cycle >= 0.5:
				planted_foot_idx = 1

	# Timers des enveloppes corps entier
	if _strike_elapsed < STRIKE_TOTAL_DUR:
		_strike_elapsed += delta
	if _strike_fx_timer > 0.0:
		_strike_fx_timer = maxf(0.0, _strike_fx_timer - delta)
	if _dodge_elapsed < DODGE_TOTAL_DUR:
		_dodge_elapsed += delta
	if _throw_recoil_elapsed < THROW_RECOIL_DUR:
		_throw_recoil_elapsed += delta
	if _djump_tuck_elapsed < DJUMP_TUCK_DUR:
		_djump_tuck_elapsed += delta

	# Ressorts amortis bassin (vertical squash/stretch + horizontal élan/recul)
	var hip_acc: float = -580.0 * _hip_dy - 24.0 * _hip_vy
	_hip_vy += hip_acc * delta
	_hip_dy = clampf(_hip_dy + _hip_vy * delta, -12.0, 14.0)

	var hip_x_acc: float = -480.0 * _hip_dx_spring - 26.0 * _hip_vx_spring
	_hip_vx_spring += hip_x_acc * delta
	_hip_dx_spring = clampf(_hip_dx_spring + _hip_vx_spring * delta, -10.0, 12.0)

	# Calcul de la Line of Action cible (buste, courbure Bézier, tête)
	var target_lean: float = 0.05 + sin(_time * 2.1) * 0.025 # Idle vivant légèrement posé
	var target_camber: float = 0.6 + sin(_time * 2.1 - 0.4) * 0.45

	if _dodge_elapsed < DODGE_TOTAL_DUR:
		var dw: float = _get_dodge_weight()
		target_lean = lerpf(target_lean, 0.80, dw)
		target_camber = lerpf(target_camber, 4.4, dw)
	elif _airborne:
		if _djump_tuck_elapsed < DJUMP_TUCK_DUR:
			var tu: float = _djump_tuck_elapsed / DJUMP_TUCK_DUR
			var tuck_w: float = sin(clampf(tu / 0.42, 0.0, 1.0) * PI * 0.5) if tu < 0.42 else (1.0 - (tu - 0.42) / 0.58)
			target_lean = lerpf(0.18, 0.48, tuck_w)
			target_camber = lerpf(-2.4, 5.2, tuck_w)
		else:
			var vy_n: float = clampf(_local_vel.y / 680.0, -1.0, 1.0)
			if vy_n < -0.18:
				# Montée étirée vers le haut le long du vecteur vitesse
				target_lean = clampf(_local_vel.x * 0.00058, -0.12, 0.34)
				target_camber = -3.4 * clampf(-vy_n, 0.0, 1.0)
			elif vy_n > 0.18:
				# Descente ouverte préparant l'amorti
				target_lean = 0.22 + clampf(_local_vel.x * 0.00028, -0.10, 0.14)
				target_camber = 2.2 * clampf(vy_n, 0.0, 1.0)
			else:
				# Apex suspendu en apesanteur
				target_lean = 0.09
				target_camber = 1.1
	else:
		# Marche souple (~6°) -> Sprint penché franchement en avant (28°–33° = 0.50–0.58 rad !)
		var loco_lean: float = lerpf(0.11, 0.52, _sprint_blend) + clampf(_local_ax * 0.00012, -0.14, 0.16)
		target_lean = lerpf(target_lean, loco_lean, _move_blend)
		var loco_camber: float = lerpf(0.8, 3.8, _sprint_blend) - clampf(_local_ax * 0.0011, -2.0, 2.0)
		target_camber = lerpf(target_camber, loco_camber, _move_blend)

		if _skid_blend > 0.02:
			target_lean = lerpf(target_lean, -0.38, _skid_blend)
			target_camber = lerpf(target_camber, -4.0, _skid_blend)

	# Superposition corps entier : Aim_Hold, Recul de lancer, ou Fente de Frappe/Parade
	if _aim_pose_blend > 0.02:
		var aim_lean: float = 0.26 + clampf(_aim_local_dir.y * 0.28, -0.18, 0.22)
		target_lean = lerpf(target_lean, aim_lean, _aim_pose_blend)
		target_camber = lerpf(target_camber, 2.8, _aim_pose_blend)

	if _throw_recoil_elapsed < THROW_RECOIL_DUR:
		var rt: float = _throw_recoil_elapsed / THROW_RECOIL_DUR
		if rt < 0.28:
			# Fouetté avant de projection
			var fw: float = sin((rt / 0.28) * PI * 0.5)
			target_lean += 0.26 * fw
			target_camber += 3.2 * fw
		else:
			# Vague de recul élastique avec overshoot amorti
			var bu: float = (rt - 0.28) / 0.72
			var recoil_wave: float = -sin(bu * PI) * exp(-2.2 * bu)
			target_lean += 0.28 * recoil_wave
			target_camber += 3.6 * recoil_wave

	var strike_env := _eval_strike_envelope()
	if strike_env.x > 0.001 or strike_env.y > 0.001:
		var ant_w: float = strike_env.x
		var lng_w: float = strike_env.y
		var strike_lean: float = 0.42 if _strike_is_parry else 0.56
		target_lean = lerpf(target_lean, -0.24, ant_w)
		target_lean = lerpf(target_lean, strike_lean, clampf(lng_w, 0.0, 1.0)) + (lng_w - clampf(lng_w, 0.0, 1.0)) * 0.30
		target_camber = lerpf(target_camber, -3.5, ant_w)
		target_camber = lerpf(target_camber, 5.2, clampf(lng_w, 0.0, 1.0))

	var lean_stiff: float = 640.0 if _strike_elapsed < STRIKE_TOTAL_DUR else 430.0
	var lean_damp: float = 29.0 if _strike_elapsed < STRIKE_TOTAL_DUR else 24.0
	var lean_acc: float = lean_stiff * (target_lean - _spine_lean) - lean_damp * _spine_lean_v
	_spine_lean_v += lean_acc * delta
	_spine_lean = clampf(_spine_lean + _spine_lean_v * delta, -0.52, 0.86)
	_spine_camber = lerpf(_spine_camber, target_camber, 1.0 - exp(-18.0 * delta))

	# Follow-through élastique de la tête Astrolabe détachée
	var desired_lag := Vector2(
		clampf(-_local_ax * 0.0012 - _spine_lean_v * 0.75 + sin(_time * 1.9) * 0.9 * (1.0 - _move_blend), -4.8, 5.0),
		clampf(-_hip_vy * 0.014 - _local_vel.y * 0.0032 + cos(_time * 2.1) * 0.75 * (1.0 - _move_blend), -4.4, 4.4)
	)
	if strike_env.y > 0.05:
		desired_lag += Vector2(3.6 * strike_env.y, 1.2 * strike_env.y)
	elif _aim_pose_blend > 0.05:
		desired_lag += _aim_local_dir * (3.0 * _aim_pose_blend)

	var head_acc: Vector2 = 500.0 * (desired_lag - _head_lag) - 26.0 * _head_lag_v
	_head_lag_v += head_acc * delta
	_head_lag += _head_lag_v * delta

	var spin_mult: float = 1.65 if (_sprint_blend > 0.35 or _dodge_elapsed < DODGE_ACTIVE_DUR) else (0.50 if _aim_active else 1.0)
	_head_ring_inner += delta * 0.62 * spin_mult
	_head_ring_outer -= delta * 0.44 * spin_mult
	_head_tighten = lerpf(_head_tighten, 1.0 if (_aim_active or _dodge_elapsed < DODGE_ACTIVE_DUR) else 0.0, 1.0 - exp(-14.0 * delta))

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

	if planted_foot_idx >= 0:
		_foot_sfx_cd = 0.145
		var fpos: Vector2 = get_front_foot_global_position() if planted_foot_idx == 0 else get_back_foot_global_position()
		foot_planted.emit(fpos, speed_ratio)


func _eval_strike_envelope() -> Vector2:
	## Retourne Vector2(anticipation_weight, lunge_weight_with_overshoot).
	if _strike_elapsed >= STRIKE_TOTAL_DUR:
		return Vector2.ZERO
	if _strike_elapsed < STRIKE_ANT_DUR:
		var u: float = _strike_elapsed / STRIKE_ANT_DUR
		return Vector2(sin(u * PI * 0.5), 0.0)
	if _strike_elapsed < STRIKE_ANT_DUR + STRIKE_SNAP_DUR:
		var u: float = (_strike_elapsed - STRIKE_ANT_DUR) / STRIKE_SNAP_DUR
		var snap: float = 1.0 - pow(1.0 - clampf(u * 2.1, 0.0, 1.0), 3.0)
		return Vector2(0.0, snap)
	var u_rec: float = (_strike_elapsed - STRIKE_ANT_DUR - STRIKE_SNAP_DUR) / STRIKE_REC_DUR
	# Retour amorti avec léger overshoot négatif puis stabilisation
	var decay: float = (1.0 - u_rec) * (1.0 - u_rec) * cos(u_rec * PI * 0.78)
	return Vector2(0.0, decay)


func _get_dodge_weight() -> float:
	if _dodge_elapsed >= DODGE_TOTAL_DUR:
		return 0.0
	if _dodge_elapsed <= DODGE_ACTIVE_DUR:
		return 1.0
	var u: float = (_dodge_elapsed - DODGE_ACTIVE_DUR) / DODGE_RECOVER_DUR
	return (1.0 - u) * (1.0 - u)


func _eval_walk_foot(u: float, floor_y: float) -> Vector2:
	if u < 0.56:
		var s: float = u / 0.56
		return Vector2(lerpf(18.0, -18.5, s), floor_y)
	var sw: float = (u - 0.56) / 0.44
	var sx: float = sw * sw * (3.0 - 2.0 * sw)
	var lift: float = sin(pow(sw, 0.78) * PI) * 10.5
	return Vector2(lerpf(-18.5, 18.0, sx), floor_y - lift)


func _eval_sprint_foot(u: float, floor_y: float) -> Vector2:
	# Courbe athlétique asymétrique : appui ferme & poussée loin derrière -> fouetté rapide du talon sous le bassin -> lancer du genou loin devant
	if u < 0.38:
		var s: float = u / 0.38
		var x: float = lerpf(25.0, -33.0, pow(s, 0.92))
		var peel: float = 0.0 if s < 0.84 else lerpf(0.0, 2.5, (s - 0.84) / 0.16)
		return Vector2(x, floor_y - peel)
	if u < 0.66:
		var s: float = (u - 0.38) / 0.28
		var e: float = s * s * (3.0 - 2.0 * s)
		var x: float = lerpf(-33.0, -2.5, e)
		var y: float = floor_y - lerpf(2.5, 25.5, sin(s * PI * 0.5))
		return Vector2(x, y)
	var s: float = (u - 0.66) / 0.34
	if s < 0.58:
		var k: float = s / 0.58
		var ek: float = 1.0 - (1.0 - k) * (1.0 - k)
		return Vector2(lerpf(-2.5, 31.5, ek), floor_y - lerpf(25.5, 13.0, k))
	var k: float = (s - 0.58) / 0.42
	var ek: float = k * k
	return Vector2(lerpf(31.5, 25.0, ek), floor_y - lerpf(13.0, 0.0, ek))


func _eval_sprint_pelvis_bob(cycle: float) -> float:
	# Rebond asymétrique de course : absorption lourde à l'appui -> détente haute en suspension aérienne
	var h: float = fmod(cycle * 2.0, 1.0)
	if h < 0.22:
		var u: float = h / 0.22
		return lerpf(1.8, 7.6, sin(u * PI * 0.5))
	if h < 0.68:
		var u: float = (h - 0.22) / 0.46
		var e: float = u * u * (3.0 - 2.0 * u)
		return lerpf(7.6, -4.2, e)
	var u: float = (h - 0.68) / 0.32
	return lerpf(-4.2, 1.8, u * u)


func _solve_procedural_pose(delta: float) -> void:
	if not is_instance_valid(_b_hip):
		return

	var strike_env := _eval_strike_envelope()
	var ant_w: float = strike_env.x
	var lng_w: float = clampf(strike_env.y, 0.0, 1.0)
	var dodge_w: float = _get_dodge_weight()
	var turn_twist: float = 1.0 - absf(_visual_facing)
	var avg_floor_y: float = (_floor_y_f + _floor_y_b) * 0.5 if not _airborne else 0.0

	# 1. Bassin vivant (poids, asymétrie marche/sprint, suspension, fentes & esquive)
	var idle_bob: float = sin(_time * 2.1) * 1.15
	var walk_bob: float = cos(_gait_cycle * TAU * 2.0) * 2.4 - 0.6
	var sprint_bob: float = _eval_sprint_pelvis_bob(_gait_cycle) + 2.8
	var loco_bob: float = lerpf(walk_bob, sprint_bob, _sprint_blend)
	var base_bob: float = lerpf(idle_bob, loco_bob, _move_blend) if not _airborne else 0.0

	var hip_x: float = lerpf(-2.0, lerpf(1.5, 4.5, _sprint_blend), _move_blend)
	var hip_y: float = -42.4 + base_bob + _hip_dy + avg_floor_y + turn_twist * 3.4

	if _skid_blend > 0.01:
		hip_x = lerpf(hip_x, -5.5, _skid_blend)
		hip_y += 6.2 * _skid_blend

	if _aim_pose_blend > 0.01:
		hip_x = lerpf(hip_x, -1.5, _aim_pose_blend)
		hip_y = lerpf(hip_y, -38.5 + avg_floor_y + idle_bob * 0.6, _aim_pose_blend)

	if ant_w > 0.01:
		hip_x = lerpf(hip_x, -7.5, ant_w)
		hip_y += 4.5 * ant_w
	elif lng_w > 0.01:
		hip_x = lerpf(hip_x, 12.5 if not _strike_is_parry else 7.5, lng_w)
		hip_y += (7.5 if not _strike_is_parry else 5.0) * lng_w

	if dodge_w > 0.01:
		hip_x = lerpf(hip_x, 4.0, dodge_w)
		hip_y += 13.5 * dodge_w

	if _throw_recoil_elapsed < THROW_RECOIL_DUR:
		var rt: float = _throw_recoil_elapsed / THROW_RECOIL_DUR
		var kick_x: float = 5.5 * sin((rt / 0.28) * PI * 0.5) if rt < 0.28 else -4.5 * sin(((rt - 0.28) / 0.72) * PI)
		hip_x += kick_x

	_b_hip.position = Vector2(hip_x + _hip_dx_spring, hip_y)

	# 2. Colonne & tête Astrolabe
	_b_spine_lo.rotation = _spine_lean * 0.54
	_b_spine_hi.rotation = _spine_lean * 0.46
	_b_head.position = Vector2(_head_lag.x, -12.0 + _head_lag.y)

	# 3. Cibles des deux pieds en IK 2-os
	var target_ft_f: Vector2
	var target_ft_b: Vector2

	if _airborne:
		if _djump_tuck_elapsed < DJUMP_TUCK_DUR:
			# Regroupement acrobatique éclair sur le double-saut '^' puis ouverture nette
			var tu: float = _djump_tuck_elapsed / DJUMP_TUCK_DUR
			var tuck_w: float = sin(clampf(tu / 0.38, 0.0, 1.0) * PI * 0.5) if tu < 0.38 else (1.0 - (tu - 0.38) / 0.62)
			var rise_f := Vector2(14.5, -18.5)
			var rise_b := Vector2(-24.5, 5.5)
			var tuck_f := Vector2(13.0, -27.0)
			var tuck_b := Vector2(-7.0, -24.0)
			target_ft_f = rise_f.lerp(tuck_f, tuck_w)
			target_ft_b = rise_b.lerp(tuck_b, tuck_w)
		else:
			var vy: float = _local_vel.y
			var rise_f := Vector2(14.5, -18.5)
			var rise_b := Vector2(-24.5, 5.5)
			var apex_f := Vector2(13.5, -14.5)
			var apex_b := Vector2(-12.5, -11.5)
			var fall_f := Vector2(14.5, 4.0)
			var fall_b := Vector2(-12.5, 1.0)
			if vy < 0.0:
				var up_u: float = clampf((-vy - 60.0) / 480.0, 0.0, 1.0)
				target_ft_f = apex_f.lerp(rise_f, up_u)
				target_ft_b = apex_b.lerp(rise_b, up_u)
			else:
				var dn_u: float = clampf((vy - 60.0) / 520.0, 0.0, 1.0)
				target_ft_f = apex_f.lerp(fall_f, dn_u)
				target_ft_b = apex_b.lerp(fall_b, dn_u)
	else:
		# Au sol : Idle asymétrique vivant -> Marche souple -> Sprint ample à suspension -> Skid
		var idle_f := Vector2(12.5, _floor_y_f)
		var idle_b := Vector2(-10.5, _floor_y_b)

		var u_f: float = _gait_cycle
		var u_b: float = fmod(_gait_cycle + 0.5, 1.0)
		var walk_f := _eval_walk_foot(u_f, _floor_y_f)
		var walk_b := _eval_walk_foot(u_b, _floor_y_b)
		var sprint_f := _eval_sprint_foot(u_f, _floor_y_f)
		var sprint_b := _eval_sprint_foot(u_b, _floor_y_b)

		var loco_f := walk_f.lerp(sprint_f, _sprint_blend)
		var loco_b := walk_b.lerp(sprint_b, _sprint_blend)

		target_ft_f = idle_f.lerp(loco_f, _move_blend)
		target_ft_b = idle_b.lerp(loco_b, _move_blend)

		# Amorti d'atterrissage élargissant brièvement l'assise
		if _land_recover_timer > 0.0 and _move_blend < 0.4:
			var lw: float = clampf(_land_recover_timer / 0.22, 0.0, 1.0)
			target_ft_f = target_ft_f.lerp(Vector2(16.0, _floor_y_f), lw * 0.65)
			target_ft_b = target_ft_b.lerp(Vector2(-14.5, _floor_y_b), lw * 0.65)

		if _skid_blend > 0.02:
			target_ft_f = target_ft_f.lerp(Vector2(25.0, _floor_y_f), _skid_blend)
			target_ft_b = target_ft_b.lerp(Vector2(-12.5, _floor_y_b), _skid_blend)

		# Posture d'ancrage large Aim_Hold (tireur / chef d'orchestre) + maintien d'appui pendant le recul de lancer
		var aim_foot_w: float = _aim_pose_blend
		if _throw_recoil_elapsed < THROW_RECOIL_DUR:
			var rw: float = 1.0 - (_throw_recoil_elapsed / THROW_RECOIL_DUR)
			aim_foot_w = maxf(aim_foot_w, rw * rw)
		if aim_foot_w > 0.02:
			target_ft_f = target_ft_f.lerp(Vector2(22.5, _floor_y_f), aim_foot_w)
			target_ft_b = target_ft_b.lerp(Vector2(-20.5, _floor_y_b), aim_foot_w)

	# Engagement complet des jambes sur Frappe / Parade et Esquive (y compris glissade de sortie)
	if ant_w > 0.02 and not _airborne:
		target_ft_f = target_ft_f.lerp(Vector2(6.0, _floor_y_f), ant_w)
		target_ft_b = target_ft_b.lerp(Vector2(-19.0, _floor_y_b), ant_w)
	elif lng_w > 0.02:
		if _airborne:
			target_ft_f = target_ft_f.lerp(Vector2(22.0, -14.0), lng_w)
			target_ft_b = target_ft_b.lerp(Vector2(-24.0, -4.0), lng_w)
		else:
			var lf_x: float = 24.0 if _strike_is_parry else 31.0
			var lb_x: float = -22.0 if _strike_is_parry else -27.5
			target_ft_f = target_ft_f.lerp(Vector2(lf_x, _floor_y_f), lng_w)
			target_ft_b = target_ft_b.lerp(Vector2(lb_x, _floor_y_b), lng_w)

	if dodge_w > 0.02:
		if _dodge_elapsed <= DODGE_ACTIVE_DUR:
			target_ft_f = target_ft_f.lerp(Vector2(3.0, -14.0), dodge_w)
			target_ft_b = target_ft_b.lerp(Vector2(-32.0, -8.0), dodge_w)
		else:
			# Sortie fluide en pas glissé de réception (zéro redressement brutal)
			target_ft_f = target_ft_f.lerp(Vector2(23.0, _floor_y_f), dodge_w)
			target_ft_b = target_ft_b.lerp(Vector2(-24.0, _floor_y_b - 3.0 * dodge_w), dodge_w)

	var foot_follow: float = 1.0 - exp(-38.0 * maxf(delta, 0.001))
	_foot_f_cur = _foot_f_cur.lerp(target_ft_f, foot_follow)
	_foot_b_cur = _foot_b_cur.lerp(target_ft_b, foot_follow)

	var hip_origin_f := _b_hip.position + Vector2(2.2, 0.0)
	var ik_leg_f := _solve_2bone_angles(hip_origin_f, _foot_f_cur, LEG_L1, LEG_L2, 1.0)
	_b_th_f.rotation = ik_leg_f.x - _b_hip.rotation
	_b_kn_f.rotation = ik_leg_f.y

	var hip_origin_b := _b_hip.position + Vector2(-2.2, 0.0)
	var ik_leg_b := _solve_2bone_angles(hip_origin_b, _foot_b_cur, LEG_B_L1, LEG_B_L2, 1.0)
	_b_th_b.rotation = ik_leg_b.x - _b_hip.rotation
	_b_kn_b.rotation = ik_leg_b.y

	# 4. Bras en ressort amorti (grand balancier athlétique en course + contrepoids expressifs sur chaque geste)
	var spine_rot: float = _b_hip.rotation + _b_spine_lo.rotation + _b_spine_hi.rotation + _b_clavicle.rotation
	var clav_pos: Vector2 = _b_hip.position + Vector2(0.0, -11.5).rotated(_b_spine_lo.rotation) + Vector2(0.0, -11.5).rotated(_b_spine_lo.rotation + _b_spine_hi.rotation)
	var sh_f_pos: Vector2 = clav_pos + Vector2(5.5, 1.5).rotated(spine_rot)
	var sh_b_pos: Vector2 = clav_pos + Vector2(-5.5, 1.5).rotated(spine_rot)

	var desired_hand_f: Vector2
	var desired_hand_b: Vector2

	if dodge_w > 0.25:
		desired_hand_f = sh_f_pos + Vector2(-31.0, 4.0)
		desired_hand_b = sh_b_pos + Vector2(-34.0, -1.0)
	elif ant_w > 0.02:
		# Armement de frappe/parade
		desired_hand_f = sh_f_pos + Vector2(-16.0, 3.0)
		desired_hand_b = sh_b_pos + Vector2(15.0, 10.0)
	elif lng_w > 0.02:
		# Extension totale + bras arrière projeté loin en contrepoids !
		var su: float = clampf((_strike_elapsed - STRIKE_ANT_DUR) / maxf(STRIKE_SNAP_DUR + 0.06, 0.01), 0.0, 1.0)
		var sw_y: float = -10.0 if _strike_is_parry else (lerpf(-12.0, 10.0, su) if (_strike_combo_idx % 2 == 1) else lerpf(11.0, -12.0, su))
		desired_hand_f = sh_f_pos + Vector2(36.0, sw_y)
		desired_hand_b = sh_b_pos + Vector2(-33.0, -5.0)
	elif _airborne:
		if _djump_tuck_elapsed < DJUMP_TUCK_DUR:
			var tu: float = _djump_tuck_elapsed / DJUMP_TUCK_DUR
			var tuck_w: float = sin(clampf(tu / 0.38, 0.0, 1.0) * PI * 0.5) if tu < 0.38 else (1.0 - (tu - 0.38) / 0.62)
			var rise_hf := sh_f_pos + Vector2(28.5, -13.0)
			var rise_hb := sh_b_pos + Vector2(-30.0, 10.5)
			desired_hand_f = rise_hf.lerp(sh_f_pos + Vector2(15.0, 13.0), tuck_w)
			desired_hand_b = rise_hb.lerp(sh_b_pos + Vector2(-21.0, 9.0), tuck_w)
		else:
			var vy: float = _local_vel.y
			var rise_hf := sh_f_pos + Vector2(28.5, -13.0)
			var rise_hb := sh_b_pos + Vector2(-30.0, 10.5)
			var apex_hf := sh_f_pos + Vector2(27.0, -4.0)
			var apex_hb := sh_b_pos + Vector2(-27.0, -4.0)
			var fall_hf := sh_f_pos + Vector2(26.0, -16.5)
			var fall_hb := sh_b_pos + Vector2(-27.0, -15.5)
			if vy < 0.0:
				var up_u: float = clampf((-vy - 60.0) / 480.0, 0.0, 1.0)
				desired_hand_f = apex_hf.lerp(rise_hf, up_u)
				desired_hand_b = apex_hb.lerp(rise_hb, up_u)
			else:
				var dn_u: float = clampf((vy - 60.0) / 520.0, 0.0, 1.0)
				desired_hand_f = apex_hf.lerp(fall_hf, dn_u)
				desired_hand_b = apex_hb.lerp(fall_hb, dn_u)
	elif _skid_blend > 0.15:
		desired_hand_f = sh_f_pos + Vector2(27.0, -10.0)
		desired_hand_b = sh_b_pos + Vector2(-28.0, -5.0)
	else:
		# Idle asymétrique détendu (bras avant prêt et souple, bras arrière relâché naturellement sans coude cassé)
		var breathe: float = sin(_time * 2.1 - 0.35)
		var idle_hf := sh_f_pos + Vector2(12.5 + breathe * 1.6, 29.5 - breathe * 1.4)
		var idle_hb := sh_b_pos + Vector2(-10.5 - breathe * 1.2, 31.0 + breathe * 1.0)

		# Phase opposée à la jambe : u_f = 0 (jambe avant devant) -> bras avant loin derrière !
		var arm_phase_f: float = cos(_gait_cycle * TAU) # +1 à u=0 -> on inverse (-cos) pour opposition exacte
		var sw_f: float = -arm_phase_f # -1 à u=0 (derrière), +1 à u=0.5 (devant)
		var sw_b: float = arm_phase_f

		var walk_hf := sh_f_pos + Vector2(sw_f * 18.0 + 2.0, 26.5 - absf(sw_f) * 3.5)
		var walk_hb := sh_b_pos + Vector2(sw_b * 17.0 - 1.0, 26.5 - absf(sw_b) * 3.5)

		# Vrai grand balancier de sprint en arc pendulaire : bras arrière étiré loin derrière (-31, +7.5), bras avant loin devant (+29, -6.5) !
		var spr_hf := sh_f_pos + Vector2(
			lerpf(-31.5, 29.5, (sw_f + 1.0) * 0.5),
			lerpf(7.5, -6.5, (sw_f + 1.0) * 0.5) + (1.0 - absf(sw_f)) * 14.5
		)
		var spr_hb := sh_b_pos + Vector2(
			lerpf(-30.5, 27.5, (sw_b + 1.0) * 0.5),
			lerpf(7.0, -6.0, (sw_b + 1.0) * 0.5) + (1.0 - absf(sw_b)) * 14.0
		)

		var loco_hf := walk_hf.lerp(spr_hf, _sprint_blend)
		var loco_hb := walk_hb.lerp(spr_hb, _sprint_blend)

		desired_hand_f = idle_hf.lerp(loco_hf, _move_blend)
		desired_hand_b = idle_hb.lerp(loco_hb, _move_blend)

		if _aim_pose_blend > 0.02:
			desired_hand_b = desired_hand_b.lerp(sh_b_pos + Vector2(-31.0, -3.5), _aim_pose_blend)

	# Recul du bras lanceur & équilibrage du bras arrière au lâcher de [ − ]
	if _throw_recoil_elapsed < THROW_RECOIL_DUR and not _aim_active:
		var rt: float = _throw_recoil_elapsed / THROW_RECOIL_DUR
		if rt < 0.30:
			desired_hand_f = sh_f_pos + _throw_recoil_dir * 36.0
			desired_hand_b = sh_b_pos + Vector2(-31.0, -6.0)
		else:
			var bu: float = (rt - 0.30) / 0.70
			var w: float = (1.0 - bu) * (1.0 - bu)
			desired_hand_f = desired_hand_f.lerp(sh_f_pos + Vector2(18.0, 18.0), w * 0.75)
			desired_hand_b = desired_hand_b.lerp(sh_b_pos + Vector2(8.0, 14.0), w * 0.55)

	var is_fast_arm: bool = (_strike_elapsed < STRIKE_TOTAL_DUR) or (_throw_recoil_elapsed < 0.08)
	var arm_stiff: float = 1100.0 if is_fast_arm else 460.0
	var arm_damp: float = 44.0 if is_fast_arm else 25.0
	_arm_f_vel += (arm_stiff * (desired_hand_f - _arm_f_pos) - arm_damp * _arm_f_vel) * delta
	_arm_f_pos += _arm_f_vel * delta
	_arm_b_vel += (420.0 * (desired_hand_b - _arm_b_pos) - 24.0 * _arm_b_vel) * delta
	_arm_b_pos += _arm_b_vel * delta

	if _aim_active:
		var base_ang: float = atan2(-_aim_local_dir.x, _aim_local_dir.y)
		var bend_a: float = 0.13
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
		_visual_facing = facing_sign
		_aim_pose_blend = maxf(_aim_pose_blend, 0.65)
		_solve_procedural_pose(0.016)
		_refresh_bone_cache_and_sprites()


func trigger_throw_recoil(local_aim_dir: Vector2) -> void:
	_throw_recoil_elapsed = 0.0
	_throw_recoil_dir = local_aim_dir.normalized() if local_aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	_hip_vx_spring -= 78.0
	_hip_vy += 45.0
	_spine_lean_v += 4.2
	_head_lag_v += Vector2(-32.0, -12.0)
	var vf: float = facing_sign
	_spawn_smear(
		Vector2(10.0 * vf, -58.0),
		Vector2(36.0 * vf, -58.0 + _throw_recoil_dir.y * 26.0),
		Vector2(54.0 * vf, -58.0 + _throw_recoil_dir.y * 44.0),
		COL_GOLD,
		0.085
	)


func trigger_jump_impulse(is_double_jump: bool) -> void:
	_hip_dy = 3.8
	_hip_vy = -195.0 if is_double_jump else -165.0
	var vf: float = facing_sign
	if is_double_jump:
		_djump_tuck_elapsed = 0.0
		_spawn_smear(
			Vector2(-26.0 * vf, -4.0),
			Vector2(0.0, -24.0),
			Vector2(26.0 * vf, -4.0),
			COL_WHITE_FG,
			0.085
		)
	else:
		_spawn_smear(
			Vector2(-10.0 * vf, 2.0),
			Vector2(5.0 * vf, -28.0),
			Vector2(15.0 * vf, -50.0),
			Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, 0.88),
			0.08
		)


func trigger_landing_compression(impact_speed: float) -> void:
	_hip_vy += clampf(impact_speed * 0.42, 95.0, 285.0)
	_land_recover_timer = 0.22
	_landing_rings.append({
		"x": 0.0,
		"age": 0.0,
		"dur": 0.36,
		"max_rx": lerpf(18.0, 42.0, clampf(impact_speed / 820.0, 0.25, 1.0)),
	})
	if _landing_rings.size() > 3:
		_landing_rings.remove_at(0)


func trigger_dodge_fx() -> void:
	_dodge_elapsed = 0.0
	_hip_vx_spring += 95.0
	var vf: float = facing_sign
	_spawn_smear(
		Vector2(-40.0 * vf, -34.0),
		Vector2(-12.0 * vf, -42.0),
		Vector2(20.0 * vf, -32.0),
		COL_WHITE_FG,
		0.085
	)


func trigger_strike_fx(is_parry: bool, combo_idx: int) -> void:
	_strike_is_parry = is_parry
	_strike_combo_idx = combo_idx
	_strike_elapsed = 0.0 if not is_parry else STRIKE_ANT_DUR # Parade claque instantanément en fente !
	_strike_fx_dur = 0.17 if is_parry else 0.13
	_strike_fx_timer = _strike_fx_dur
	_hip_vx_spring += 110.0 if not is_parry else -45.0
	var vf: float = facing_sign
	var up_sgn: float = 1.0 if (combo_idx % 2 == 1) else -1.0
	_spawn_smear(
		Vector2(28.0 * vf, (-66.0 if up_sgn > 0.0 else -18.0)),
		Vector2(66.0 * vf, -40.0),
		Vector2(34.0 * vf, (-16.0 if up_sgn > 0.0 else -66.0)),
		COL_GOLD if is_parry else COL_WHITE_FG,
		0.095 if is_parry else 0.08
	)


func apply_showcase_pose(pose_name: StringName) -> void:
	## Évalue une pose authentique issue directement du solveur procédural pour 01_hero_dynamic_poses.png.
	reset_procedural_state()
	facing_sign = 1.0
	_visual_facing = 1.0
	_airborne = false
	_aim_active = false
	_aim_pose_blend = 0.0
	_showcase_parabola = false

	match pose_name:
		&"Idle":
			_time = 0.45
			_spine_lean = 0.07
			_spine_camber = 0.9
			for _i in range(20):
				_solve_procedural_pose(0.03)
		&"Sprint":
			_move_blend = 1.0
			_sprint_blend = 1.0
			_gait_cycle = 0.40 # Pleine poussée/fouetté arrière + jambe avant lancée + grand balancier opposé des bras !
			_spine_lean = 0.54
			_spine_camber = 4.0
			_head_lag = Vector2(1.5, 0.5)
			for _i in range(24):
				_solve_procedural_pose(0.03)
		&"Strike_Parry":
			_strike_is_parry = false
			_strike_combo_idx = 1
			_strike_elapsed = STRIKE_ANT_DUR + 0.035 # Pic exact de la fente corps entier !
			_strike_fx_dur = 0.16
			_strike_fx_timer = 0.10
			_spine_lean = 0.55
			_spine_camber = 5.2
			_head_lag = Vector2(3.5, 1.2)
			for _i in range(24):
				_solve_procedural_pose(0.03)
			_spawn_smear(Vector2(30.0, -64.0), Vector2(68.0, -40.0), Vector2(36.0, -16.0), COL_GOLD, 0.12)
			_smear_pool[0]["age"] = 0.03
		&"Jump_Rise":
			_airborne = true
			_showcase_parabola = true
			_local_vel = Vector2(360.0, -560.0)
			_spine_lean = 0.34
			_spine_camber = -3.8
			_hip_dy = -4.0
			for _i in range(24):
				_solve_procedural_pose(0.03)
		&"Aim_Hold":
			_aim_active = true
			_aim_pose_blend = 1.0
			_aim_local_dir = Vector2(0.95, -0.30).normalized()
			_aim_ratio = 0.24
			_spine_lean = 0.22
			_spine_camber = 2.8
			for _i in range(24):
				_solve_procedural_pose(0.03)

	_refresh_bone_cache_and_sprites()
	queue_redraw()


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


func _refresh_bone_cache_and_sprites() -> void:
	if not is_instance_valid(_b_hip):
		return
	var vf: float = _visual_facing
	_p_hip = Vector2(_b_hip.position.x * vf, _b_hip.position.y)
	var sp_lo_rot: float = _b_hip.rotation + _b_spine_lo.rotation
	var sp_hi_rot: float = sp_lo_rot + _b_spine_hi.rotation
	var clav_unmir: Vector2 = _b_hip.position + Vector2(0.0, -11.5).rotated(sp_lo_rot) + Vector2(0.0, -11.5).rotated(sp_hi_rot)
	_p_clav = Vector2(clav_unmir.x * vf, clav_unmir.y)

	var head_unmir: Vector2 = clav_unmir + _b_head.position.rotated(sp_hi_rot * 0.35)
	_p_head = Vector2(head_unmir.x * vf, head_unmir.y)

	var sh_f_unmir: Vector2 = clav_unmir + Vector2(5.5, 1.5).rotated(sp_hi_rot)
	var el_f_unmir: Vector2 = sh_f_unmir + Vector2(0.0, ARM_F_L1).rotated(sp_hi_rot + _b_sh_f.rotation)
	var tip_f_unmir: Vector2 = el_f_unmir + Vector2(0.0, ARM_F_L2).rotated(sp_hi_rot + _b_sh_f.rotation + _b_el_f.rotation)
	_p_sh_f = Vector2(sh_f_unmir.x * vf, sh_f_unmir.y)
	_p_el_f = Vector2(el_f_unmir.x * vf, el_f_unmir.y)
	_p_tip_f = Vector2(tip_f_unmir.x * vf, tip_f_unmir.y)

	var sh_b_unmir: Vector2 = clav_unmir + Vector2(-5.5, 1.5).rotated(sp_hi_rot)
	var el_b_unmir: Vector2 = sh_b_unmir + Vector2(0.0, ARM_B_L1).rotated(sp_hi_rot + _b_sh_b.rotation)
	var tip_b_unmir: Vector2 = el_b_unmir + Vector2(0.0, ARM_B_L2).rotated(sp_hi_rot + _b_sh_b.rotation + _b_el_b.rotation)
	_p_sh_b = Vector2(sh_b_unmir.x * vf, sh_b_unmir.y)
	_p_el_b = Vector2(el_b_unmir.x * vf, el_b_unmir.y)
	_p_tip_b = Vector2(tip_b_unmir.x * vf, tip_b_unmir.y)

	var th_f_unmir: Vector2 = _b_hip.position + Vector2(2.2, 0.0)
	var kn_f_unmir: Vector2 = th_f_unmir + Vector2(0.0, LEG_L1).rotated(_b_hip.rotation + _b_th_f.rotation)
	var ft_f_unmir: Vector2 = kn_f_unmir + Vector2(0.0, LEG_L2).rotated(_b_hip.rotation + _b_th_f.rotation + _b_kn_f.rotation)
	_p_th_f = Vector2(th_f_unmir.x * vf, th_f_unmir.y)
	_p_kn_f = Vector2(kn_f_unmir.x * vf, kn_f_unmir.y)
	_p_ft_f = Vector2(ft_f_unmir.x * vf, ft_f_unmir.y)

	var th_b_unmir: Vector2 = _b_hip.position + Vector2(-2.2, 0.0)
	var kn_b_unmir: Vector2 = th_b_unmir + Vector2(0.0, LEG_B_L1).rotated(_b_hip.rotation + _b_th_b.rotation)
	var ft_b_unmir: Vector2 = kn_b_unmir + Vector2(0.0, LEG_B_L2).rotated(_b_hip.rotation + _b_th_b.rotation + _b_kn_b.rotation)
	_p_th_b = Vector2(th_b_unmir.x * vf, th_b_unmir.y)
	_p_kn_b = Vector2(kn_b_unmir.x * vf, kn_b_unmir.y)
	_p_ft_b = Vector2(ft_b_unmir.x * vf, ft_b_unmir.y)

	var aim_world_dir := Vector2(_aim_local_dir.x * facing_sign, _aim_local_dir.y)
	var head_c := _p_head + ((aim_world_dir * 2.0) if _aim_active else Vector2.ZERO)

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
	var vf_dir: float = _visual_facing
	var perp: Vector2 = seg.orthogonal().normalized() * vf_dir
	var mid: Vector2 = (p0 + p1) * 0.5 + perp * bow
	var echo_off := Vector2(-2.8 * vf_dir, 1.1)
	_append_quad_dashed(_thin_pts, _thin_col, p0 + echo_off, mid + echo_off, p1 + echo_off, pat_id + 4, c_echo)
	if is_fg:
		_append_quad_dashed(_fg_pts, _fg_col, p0, mid, p1, pat_id, c_main)
	else:
		_append_quad_dashed(_mid_pts, _mid_col, p0, mid, p1, pat_id, c_main)


func _append_interior_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, alpha_mult: float) -> void:
	var d_in: Vector2 = p_prev - p_joint
	var d_out: Vector2 = p_next - p_joint
	if d_in.length_squared() < 4.0 or d_out.length_squared() < 4.0:
		return
	var v_in: Vector2 = d_in.normalized()
	var v_out: Vector2 = d_out.normalized()
	var inner_ang: float = acos(clampf(v_in.dot(v_out), -1.0, 1.0))
	var bend: float = clampf((PI - inner_ang) / (PI * 0.72), 0.0, 1.0)
	if bend < 0.14:
		return
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.28 + 0.54 * bend) * alpha_mult)
	_append_elliptical_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, a0 + signf(diff) * 0.14, a0 + diff * 0.86, 5, col)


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
	var vf: float = _visual_facing

	# 0. Ondes d'appui, parabole de saut discrète & smear arcs rapides (0.08 s)
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(5.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.22
		var c := Vector2(float(ring["x"]), _floor_y_f)
		var a: float = (1.0 - u) * 0.78
		_append_elliptical_arc(_thin_pts, _thin_col, c, rx, ry, 0.0, 0.0, TAU, 12, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a * 0.72))
		_append_elliptical_arc(_mid_pts, _mid_col, c, rx * 0.62, ry * 0.62, 0.0, 0.0, TAU, 10, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, a * 0.86))

	if _airborne or _showcase_parabola:
		var vx: float = clampf(_local_vel.x * 0.075, -26.0, 32.0) * facing_sign
		var vy: float = clampf(_local_vel.y * 0.025, -12.0, 12.0)
		var p0 := Vector2(-28.0 * facing_sign - vx * 0.35, _p_hip.y + 54.0 - vy * 0.4)
		var ctrl := Vector2(0.0, _p_hip.y + 32.0)
		var p1 := Vector2(30.0 * facing_sign + vx * 0.35, _p_hip.y + 47.0 + vy * 0.4)
		for i in range(10):
			var u0: float = float(i) / 10.0
			var u1: float = (float(i) + 0.48) / 10.0
			var env: float = sin(clampf((u0 + u1) * 0.5, 0.0, 1.0) * PI)
			_push_seg(_thin_pts, _thin_col, _eval_quad(p0, ctrl, p1, u0), _eval_quad(p0, ctrl, p1, u1), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.54))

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

	# 2. Colonne vertébrale en vraie courbe de Bézier (Line of Action)
	var sp_vec: Vector2 = _p_clav - _p_hip
	var sp_perp: Vector2 = (sp_vec.orthogonal().normalized() * vf) if sp_vec.length_squared() > 1.0 else Vector2(vf, 0.0)
	var sp_ctrl: Vector2 = (_p_hip + _p_clav) * 0.5 + sp_perp * (-2.2 - _spine_camber)
	var sp_echo := Vector2(-2.8 * vf, 1.1)
	_append_quad_dashed(_thin_pts, _thin_col, _p_hip + sp_echo, sp_ctrl + sp_echo, _p_clav + sp_echo, 4, s_fg)
	_append_quad_dashed(_fg_pts, _fg_col, _p_hip, sp_ctrl, _p_clav, 0, w_fg)
	_append_quad_solid(_thin_pts, _thin_col, _p_sh_b, _p_clav + Vector2(0.0, -2.0), _p_sh_f, 5, COL_GOLD_DIM)

	# 3. Membres AVANT
	_append_limb(_p_th_f, _p_kn_f, -2.0, w_fg, s_fg, true, 0)
	_append_limb(_p_kn_f, _p_ft_f, -1.6, w_fg, s_fg, true, 1)
	_append_limb(_p_sh_f, _p_el_f, -1.7, w_fg, s_fg, true, 2)
	_append_limb(_p_el_f, _p_tip_f, -1.4, w_fg, s_fg, true, 3)

	_append_interior_joint_arc(_p_clav, _p_hip, _p_kn_f, 6.0, 0.84)
	_append_interior_joint_arc(_p_th_f, _p_kn_f, _p_ft_f, 5.2, 0.88)
	_append_interior_joint_arc(_p_sh_f, _p_el_f, _p_tip_f, 4.8, 0.86)

	# 4. Tête Astrolabe épurée haute lisibilité (ne s'aplatit JAMAIS pendant le retournement !)
	var sc: float = 1.0 - _head_tighten * 0.06
	var aim_world_dir := Vector2(_aim_local_dir.x * facing_sign, _aim_local_dir.y)
	var hc: Vector2 = _p_head + ((aim_world_dir * 2.0) if _aim_active else Vector2.ZERO)
	draw_circle(hc, 8.2 * sc, COL_VOID_INNER)

	var hc_echo := hc + Vector2(-1.6 * vf, 1.0)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_echo, 9.2 * sc, 8.8 * sc, 0.16 * vf, _head_ring_outer + 0.45, _head_ring_outer + 2.15, 5, s_fg)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_echo, 9.2 * sc, 8.8 * sc, 0.16 * vf, _head_ring_outer + 3.55, _head_ring_outer + 5.15, 5, s_fg)

	var tilt_a: float = clampf(_spine_lean * vf * 0.35 + (_aim_local_dir.y * 0.25 if _aim_active else 0.0), -0.26, 0.26)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, 6.9 * sc, 7.1 * sc, tilt_a, _head_ring_inner + 0.42, _head_ring_inner + 2.28, 6, w_fg)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, 6.9 * sc, 7.1 * sc, tilt_a, _head_ring_inner + 3.58, _head_ring_inner + 5.22, 6, w_fg)

	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.94)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, 10.4 * sc, 10.1 * sc, -tilt_a * 0.5, _head_ring_outer - 0.65, _head_ring_outer + 0.95, 5, g_col)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, 10.4 * sc, 10.1 * sc, -tilt_a * 0.5, _head_ring_outer + 1.70, _head_ring_outer + 3.30, 5, g_col)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 10.4 * sc, 10.1 * sc, -tilt_a * 0.5, _head_ring_outer + 4.05, _head_ring_outer + 5.10, 4, g_col)

	for i in range(4):
		var ca: float = float(CARDINAL_ANGLES[i]) + tilt_a * 0.65
		var cd := Vector2(cos(ca), sin(ca))
		_push_seg(_thin_pts, _thin_col, hc + cd * (8.4 * sc), hc + cd * (13.0 * sc), g_col if (i % 2 == 0) else w_fg)

	# 5. Arc géométrique de Frappe / Parade
	if _strike_fx_timer > 0.0:
		var u: float = 1.0 - clampf(_strike_fx_timer / maxf(_strike_fx_dur, 0.01), 0.0, 1.0)
		var alpha: float = sin(clampf(1.0 - u, 0.0, 1.0) * PI * 0.5)
		var arc_c: Vector2 = _p_tip_f - Vector2(12.0 * facing_sign, 0.0)
		var r_out: float = 40.0 if _strike_is_parry else (36.0 if _strike_combo_idx == 3 else 31.0)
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
