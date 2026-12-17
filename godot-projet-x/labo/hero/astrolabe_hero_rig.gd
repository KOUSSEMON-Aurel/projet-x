class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe (~88–92 px) — Animation FK par Poses Clés (*Animator's Survival Kit*) + Splines Catmull-Rom.
## Invariants anatomiques stricts vérifiés mathématiquement (profil 2D canonique facing = +1, +X avant, +Y bas) :
##   - Genoux : kn_deg in [2°, 140°] (plient TOUJOURS vers l'avant +facing).
##   - Coudes : el_deg in [-135°, -2°] (plient TOUJOURS vers l'arrière/bas ; jamais au-dessus de l'épaule en marche/course/visée/fente/chute).
##   - Zéro écrasement 1D : facing_sign in {-1.0, +1.0} strict (longueurs d'os 100 % constantes) + pose de pivot dédiée de 0.07 s.
##   - Colonne : sp_lo/sp_hi > 0 = inclinaison avant ; camber > 0 = arche dorsale convexe vers l'arrière (jamais ventre en avant).
##   - Rendu épuré : 1 grand trait calligraphique blanc + 1 seul micro-tiret près du joint, joints intermédiaires discrets (-30 %).

signal foot_planted(foot_world_pos: Vector2, speed_ratio: float)

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")

const COL_WHITE_FG := Color(0.96, 0.98, 1.00, 0.99)
const COL_WHITE_BG := Color(0.68, 0.76, 0.88, 0.72)
const COL_SLATE_FG := Color(0.361, 0.451, 0.580, 0.62) # #5C7394 affiné pour ne pas épaissir les membres
const COL_SLATE_BG := Color(0.28, 0.36, 0.48, 0.36)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)      # #F2D29B
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.74)
const COL_VOID_INNER := Color(0.012, 0.016, 0.031, 0.96) # #030408

const LEG_L1 := 23.0
const LEG_L2 := 23.0
const LEG_B_L1 := 22.5
const LEG_B_L2 := 22.5
const ARM_F_L1 := 18.5
const ARM_F_L2 := 18.5
const ARM_B_L1 := 17.5
const ARM_B_L2 := 17.5

# Indices d'un vecteur pose FK (13 floats, 0 allocation Dictionary par frame) :
# [hip_x, flight_lift, sp_lo, sp_hi, camber, th_f, kn_f, th_b, kn_b, sh_f, el_f, sh_b, el_b]
const P_SIZE := 13
const P_HIP_X := 0
const P_LIFT := 1
const P_SP_LO := 2
const P_SP_HI := 3
const P_CAMBER := 4
const P_TH_F := 5
const P_KN_F := 6
const P_TH_B := 7
const P_KN_B := 8
const P_SH_F := 9
const P_EL_F := 10
const P_SH_B := 11
const P_EL_B := 12

# Durées des enveloppes non linéaires (Anticipation -> Snap -> Follow-Through)
const STRIKE_ANT_DUR := 0.035
const STRIKE_SNAP_DUR := 0.075
const STRIKE_REC_DUR := 0.140
const STRIKE_TOTAL_DUR := 0.250
const PIVOT_DUR := 0.070
const DODGE_ACTIVE_DUR := 0.140
const DODGE_RECOVER_DUR := 0.140
const DODGE_TOTAL_DUR := 0.280
const THROW_RECOIL_DUR := 0.220
const DJUMP_TUCK_DUR := 0.240

# Motifs calligraphiques épurés (1 grand trait fluide + 1 micro-tiret net, fini l'effet « perlé/haché »)
const DASH_PATTERNS := [
	[[0.09, 0.74], [0.83, 0.90]],
	[[0.10, 0.17], [0.26, 0.90]],
	[[0.09, 0.78], [0.86, 0.91]],
	[[0.10, 0.16], [0.25, 0.91]],
	[[0.10, 0.88]], # Écho ardoise continu et léger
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

# Bibliothèques de poses clés FK pré-allouées (0 allocation en jeu)
var _walk_keys: Array[PackedFloat32Array] = []
var _run_keys: Array[PackedFloat32Array] = []
var _k_idle: PackedFloat32Array
var _k_skid: PackedFloat32Array
var _k_pivot: PackedFloat32Array
var _k_aim: PackedFloat32Array
var _k_throw_whip: PackedFloat32Array
var _k_throw_rec: PackedFloat32Array
var _k_jump_rise: PackedFloat32Array
var _k_jump_apex: PackedFloat32Array
var _k_jump_fall: PackedFloat32Array
var _k_djump_tuck: PackedFloat32Array
var _k_strike_ant: PackedFloat32Array
var _k_strike_lunge: PackedFloat32Array
var _k_parry_lunge: PackedFloat32Array
var _k_dodge_dive: PackedFloat32Array
var _k_dodge_slide: PackedFloat32Array

# Buffers de travail pré-alloués pour l'interpolation de pose
var _p_walk := PackedFloat32Array()
var _p_run := PackedFloat32Array()
var _p_target := PackedFloat32Array()
var _p_cur := PackedFloat32Array()

var facing_sign: float = 1.0 # STRICTEMENT +1.0 ou -1.0 (0 écrasement 1D, longueurs d'os constantes !)
var _prev_facing: int = 1
var _pivot_elapsed: float = 99.0

var _time: float = 0.0
var _gait_cycle: float = 0.0 # [0.0, 1.0) -> 8 phases Catmull-Rom
var _move_blend: float = 0.0
var _sprint_blend: float = 0.0
var _skid_blend: float = 0.0
var _aim_pose_blend: float = 0.0
var _foot_sfx_cd: float = 0.0
var _cur_speed_ratio: float = 0.0

var _hip_dy: float = 0.0
var _hip_vy: float = 0.0
var _land_recover_timer: float = 0.0

var _head_lag := Vector2.ZERO
var _head_lag_v := Vector2.ZERO
var _head_ring_inner: float = 0.0
var _head_ring_outer: float = 0.0
var _head_tighten: float = 0.0

var _aim_active: bool = false
var _aim_local_dir := Vector2.RIGHT
var _aim_ratio: float = 0.0

var _airborne: bool = false
var _local_vel := Vector2.ZERO
var _local_ax: float = 0.0
var _floor_y_f: float = 0.0
var _floor_y_b: float = 0.0
var _invuln_tint: Color = Color.WHITE

var _strike_elapsed: float = 99.0
var _strike_is_parry: bool = false
var _strike_combo_idx: int = 1
var _strike_fx_timer: float = 0.0
var _strike_fx_dur: float = 0.16
var _dodge_elapsed: float = 99.0
var _throw_recoil_elapsed: float = 99.0
var _djump_tuck_elapsed: float = 99.0

var _smear_pool: Array[Dictionary] = []
var _smear_cursor: int = 0
var _landing_rings: Array[Dictionary] = []
var _showcase_parabola: bool = false

var _halos: Dictionary = {}
var _dots: Dictionary = {}

# Buffers pré-alloués pour Slice02VectorBatch (intact, 0 allocation heap)
var _vbatch = VEC_BATCH_SCRIPT.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _opt_pts := PackedVector2Array()
var _opt_col := PackedColorArray()

# Cache positions mirorées (+X droite écran, longueurs d'os 100 % exactes)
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
var _spine_ctrl_cached: Vector2


func _ready() -> void:
	_init_fk_pose_library()
	for _i in range(5):
		_smear_pool.append({
			"active": false, "age": 0.0, "dur": 0.08,
			"p0": Vector2.ZERO, "ctrl": Vector2.ZERO, "p1": Vector2.ZERO,
			"col": COL_WHITE_FG,
		})
	_build_sprites()
	reset_procedural_state()
	_copy_pose(_k_idle, _p_cur)
	_apply_fk_pose_to_skeleton(0.0)
	_refresh_bone_cache_and_sprites()
	queue_redraw()


func _mk(hip_x: float, lift: float, sp_lo: float, sp_hi: float, camber: float, th_f: float, kn_f: float, th_b: float, kn_b: float, sh_f: float, el_f: float, sh_b: float, el_b: float) -> PackedFloat32Array:
	return PackedFloat32Array([hip_x, lift, sp_lo, sp_hi, camber, th_f, kn_f, th_b, kn_b, sh_f, el_f, sh_b, el_b])


func _mirror_lr(p: PackedFloat32Array) -> PackedFloat32Array:
	return PackedFloat32Array([
		p[P_HIP_X], p[P_LIFT], p[P_SP_LO], p[P_SP_HI], p[P_CAMBER],
		p[P_TH_B], p[P_KN_B], p[P_TH_F], p[P_KN_F],
		p[P_SH_B], p[P_EL_B], p[P_SH_F], p[P_EL_F],
	])


func _init_fk_pose_library() -> void:
	_p_walk.resize(P_SIZE)
	_p_run.resize(P_SIZE)
	_p_target.resize(P_SIZE)
	_p_cur.resize(P_SIZE)

	# --- MARCHE (Animator's Survival Kit : Contact -> Down -> Passing -> Up, répétées F/B = 8 phases) ---
	# Buste ~5° quasi droit, bras en pur pendule opposé détendu, coudes strictement sous les épaules !
	var w0 := _mk(0.0,  0.0,  3.0,  2.0, 1.3,  -24.0,  5.0,  +22.0, 14.0,  +20.0, -16.0,  -16.0, -22.0) # Contact
	var w1 := _mk(0.5,  0.0,  3.5,  2.5, 1.5,  -24.0, 36.0,  +28.0, 26.0,  +18.0, -18.0,  -14.0, -26.0) # Down (bassin bas)
	var w2 := _mk(0.0,  0.0,  2.5,  1.5, 1.1,   -3.0,  6.0,  +12.0, 48.0,   +2.0, -18.0,   -2.0, -16.0) # Passing (bassin haut, jambe d'appui quasi droite)
	var w3 := _mk(0.5, -2.2,  3.0,  2.0, 1.3,  +16.0, 10.0,  -18.0, 30.0,  -12.0, -24.0,  +14.0, -14.0) # Up / Push-off
	_walk_keys = [w0, w1, w2, w3, _mirror_lr(w0), _mirror_lr(w1), _mirror_lr(w2), _mirror_lr(w3)]

	# --- COURSE (foulée féline Animation vs. Math : Contact -> Absorb -> Extension 170° -> Vol aérien) ---
	# Buste penché 24°–28°, bassin HAUT (zéro marche en canard), coudes TOUJOURS arrière/bas (sh <= +48° -> coude nettement sous l'épaule !)
	var r0 := _mk(1.5,  0.0, 13.0, 11.0, 2.8,  -30.0, 20.0,  +34.0, 74.0,  +40.0, -48.0,  -20.0, -76.0) # Contact
	var r1 := _mk(2.0,  0.0, 14.0, 12.0, 3.2,  -18.0, 38.0,   +2.0, 98.0,  +16.0, -56.0,   +2.0, -68.0) # Absorb
	var r2 := _mk(3.0, -3.5, 15.0, 13.0, 3.6,  +30.0, 10.0,  -62.0, 72.0,  -24.0, -78.0,  +48.0, -28.0) # Extension complète (170° arrière, genou haut devant)
	var r3 := _mk(2.5, -8.0, 13.0, 11.0, 2.6,  +42.0, 42.0,  -46.0, 38.0,  -26.0, -74.0,  +46.0, -52.0) # Phase de vol (2 appuis décollés)
	_run_keys = [r0, r1, r2, r3, _mirror_lr(r0), _mirror_lr(r1), _mirror_lr(r2), _mirror_lr(r3)]

	# --- POSES D'ÉTAT & D'ACTION ---
	# Idle : fier, détendu, micro-inclinaison avant +4°, genoux à peine déverrouillés (~8°), bras tombants naturels
	_k_idle        = _mk( 0.0,  0.0,  2.5,  1.5, 1.1,  -14.0, 10.0,  +10.0,  8.0,   -6.0, -14.0,  +10.0, -12.0)
	# Aim_Hold : buste penché EN AVANT (+15°), grande fente ancrée, bras arrière tendu en arrière-bas (sh_b=+36° -> coude BAS !)
	_k_aim         = _mk( 1.0,  0.0,  8.0,  7.0, 2.2,  -44.0, 34.0,  +26.0, 10.0,  -78.0, -32.0,  +36.0, -14.0)
	_k_throw_whip  = _mk( 6.0,  0.0, 16.0, 12.0, 3.2,  -46.0, 38.0,  +30.0,  8.0,  -84.0, -12.0,  +50.0, -18.0)
	_k_throw_rec   = _mk(-3.0,  0.0,  2.0,  1.0, 1.2,  -40.0, 30.0,  +24.0, 12.0,  -52.0, -24.0,  +18.0, -28.0)
	# Skid : freinage vif en arrière, pied avant planté loin devant
	_k_skid        = _mk(-4.5,  0.0, -11.0, -9.0, 1.4, -44.0, 18.0,  -10.0, 62.0,  -30.0, -40.0,  +44.0, -26.0)
	# Pivot (0.07 s) : pas croisé compact & compression souple — ZÉRO écrasement 1D !
	_k_pivot       = _mk( 0.0,  0.0, 10.0,  8.0, 2.8,  -26.0, 42.0,  +20.0, 36.0,  +22.0, -52.0,  -14.0, -46.0)
	# Saut / Apex / Double-Saut / Chute ouverte (jamais de piquet vertical '|' !)
	_k_jump_rise   = _mk( 2.0, -4.0,  9.0,  7.0, 1.8,  -62.0, 86.0,  +26.0, 12.0,  -52.0, -48.0,  +42.0, -24.0)
	_k_jump_apex   = _mk( 0.0, -2.0,  9.0,  7.0, 3.0,  -48.0, 74.0,   -6.0, 76.0,  -36.0, -52.0,  +40.0, -42.0)
	_k_djump_tuck  = _mk( 0.0, -3.0, 17.0, 15.0, 4.8,  -72.0,112.0,  -30.0,108.0,  -22.0, -86.0,  +36.0, -70.0)
	_k_jump_fall   = _mk( 1.0,  0.0, 10.0,  8.0, 2.4,  -32.0, 42.0,  +18.0, 56.0,  -44.0, -48.0,  +50.0, -40.0)
	# Frappe / Parade : armement bref -> GRANDE FENTE avant franche (+36°), bras arrière en arrière-bas (+50° -> coude BAS !)
	_k_strike_ant  = _mk(-6.5,  0.0, -8.0, -6.0, 1.2,  -18.0, 26.0,  +22.0, 36.0,  +38.0, -74.0,  -22.0, -42.0)
	_k_strike_lunge = _mk(13.0, 0.0, 20.0, 16.0, 4.2,  -56.0, 42.0,  +36.0, 10.0,  -82.0, -14.0,  +52.0, -16.0)
	_k_parry_lunge = _mk( 8.5,  0.0, 15.0, 12.0, 3.2,  -48.0, 38.0,  +30.0, 10.0,  -76.0, -32.0,  +46.0, -22.0)
	# Esquive : plongeon rasant profilé -> sortie glissée progressive
	_k_dodge_dive  = _mk( 6.0, -6.0, 26.0, 22.0, 4.4,  -50.0, 74.0,  +46.0, 22.0,  +46.0, -38.0,  +56.0, -26.0)
	_k_dodge_slide = _mk( 4.0,  0.0, 14.0, 10.0, 2.4,  -40.0, 42.0,  +30.0, 12.0,  -24.0, -36.0,  +40.0, -22.0)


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
		"head": [0.34, Color(1.0, 0.92, 0.74, 0.44)],
		"tip_f": [0.22, Color(1.0, 0.90, 0.68, 0.76)],
		"tip_b": [0.16, Color(1.0, 0.88, 0.65, 0.46)],
		"ft_f": [0.22, Color(1.0, 0.90, 0.68, 0.76)],
		"ft_b": [0.16, Color(1.0, 0.88, 0.65, 0.46)],
		"hip": [0.09, Color(1.0, 0.88, 0.65, 0.20)],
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

	# Joints intermédiaires réduits de ~30 % pour laisser briller les 4 extrémités et la tête Astrolabe
	var dot_specs := {
		"head": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_f": [0.23, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_b": [0.18, Color(1.0, 0.96, 0.88, 0.82)],
		"ft_f": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"ft_b": [0.18, Color(1.0, 0.96, 0.88, 0.82)],
		"hip": [0.11, Color(1.0, 0.95, 0.84, 0.68)],
		"kn_f": [0.105, Color(1.0, 0.95, 0.84, 0.66)],
		"kn_b": [0.085, Color(1.0, 0.92, 0.80, 0.46)],
		"el_f": [0.098, Color(1.0, 0.95, 0.84, 0.64)],
		"el_b": [0.078, Color(1.0, 0.92, 0.80, 0.44)],
		"clav": [0.092, Color(1.0, 0.95, 0.84, 0.64)],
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
	_prev_facing = 1 if facing_sign >= 0.0 else -1
	_pivot_elapsed = 99.0
	_gait_cycle = 0.0
	_move_blend = 0.0
	_sprint_blend = 0.0
	_skid_blend = 0.0
	_aim_pose_blend = 0.0
	_foot_sfx_cd = 0.0
	_cur_speed_ratio = 0.0
	_hip_dy = 0.0
	_hip_vy = 0.0
	_land_recover_timer = 0.0
	_head_lag = Vector2.ZERO
	_head_lag_v = Vector2.ZERO
	_strike_elapsed = 99.0
	_strike_fx_timer = 0.0
	_dodge_elapsed = 99.0
	_throw_recoil_elapsed = 99.0
	_djump_tuck_elapsed = 99.0
	_showcase_parabola = false
	if _k_idle.size() == P_SIZE:
		_copy_pose(_k_idle, _p_cur)
		_copy_pose(_k_idle, _p_target)
	for sm in _smear_pool:
		sm["active"] = false
	_landing_rings.clear()


func _copy_pose(src: PackedFloat32Array, dst: PackedFloat32Array) -> void:
	for i in range(P_SIZE):
		dst[i] = src[i]


func _blend_pose(a: PackedFloat32Array, b: PackedFloat32Array, w: float, dst: PackedFloat32Array) -> void:
	if w <= 0.0001:
		return
	var cw: float = clampf(w, 0.0, 1.0)
	for i in range(P_SIZE):
		dst[i] = lerpf(a[i], b[i], cw)


func _catmull_rom(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _sample_cycle_catmull_rom(keys: Array[PackedFloat32Array], cycle_01: float, out_pose: PackedFloat32Array) -> void:
	var n: int = keys.size()
	var f: float = fposmod(cycle_01, 1.0) * float(n)
	var i1: int = int(floor(f)) % n
	var t: float = f - floor(f)
	var k0: PackedFloat32Array = keys[(i1 - 1 + n) % n]
	var k1: PackedFloat32Array = keys[i1]
	var k2: PackedFloat32Array = keys[(i1 + 1) % n]
	var k3: PackedFloat32Array = keys[(i1 + 2) % n]
	for c in range(P_SIZE):
		out_pose[c] = _catmull_rom(k0[c], k1[c], k2[c], k3[c], t)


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
	var new_f: int = 1 if facing_dir >= 0 else -1
	if new_f != _prev_facing:
		_prev_facing = new_f
		facing_sign = float(new_f)
		# Pose de pivot dédiée de 0.07 s (longueurs d'os 100 % constantes, zéro écrasement 1D !)
		if not _aim_active:
			_pivot_elapsed = 0.0
			_hip_vy += 65.0
			_head_lag.x = -3.6
	else:
		facing_sign = float(new_f)

	_airborne = is_airborne
	_local_vel = Vector2(world_vel.x * facing_sign, world_vel.y)
	_local_ax = world_ax * facing_sign
	_floor_y_f = floor_dy_front
	_floor_y_b = floor_dy_back
	_invuln_tint = invuln_col

	_time += delta
	_foot_sfx_cd = maxf(0.0, _foot_sfx_cd - delta)
	_land_recover_timer = maxf(0.0, _land_recover_timer - delta)
	if _pivot_elapsed < PIVOT_DUR:
		_pivot_elapsed += delta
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

	_cur_speed_ratio = clampf(absf(world_vel.x) / 430.0, 0.0, 1.0)
	var target_move: float = 0.0 if _airborne else smoothstep(0.03, 0.22, _cur_speed_ratio)
	var target_sprint: float = 0.0 if _airborne else smoothstep(0.42, 0.62, _cur_speed_ratio)
	_move_blend = lerpf(_move_blend, target_move, 1.0 - exp(-14.0 * delta))
	_sprint_blend = lerpf(_sprint_blend, target_sprint, 1.0 - exp(-11.0 * delta))
	_skid_blend = lerpf(_skid_blend, 1.0 if is_skidding else 0.0, 1.0 - exp(-22.0 * delta))
	_aim_pose_blend = lerpf(_aim_pose_blend, 1.0 if _aim_active else 0.0, 1.0 - exp(-22.0 * delta))

	# Avance du cycle Catmull-Rom selon la distance réelle (114 px marche / 178 px course) + synchro exacte Contact (0.0 et 0.5)
	var planted_foot_idx: int = -1
	if not _airborne and not is_skidding and absf(ground_dx) > 0.08:
		var cycle_dist: float = lerpf(114.0, 178.0, _sprint_blend)
		var prev_cycle: float = _gait_cycle
		_gait_cycle = fmod(_gait_cycle + absf(ground_dx) / cycle_dist, 1.0)
		if _cur_speed_ratio > 0.08 and _foot_sfx_cd <= 0.0 and _dodge_elapsed > DODGE_ACTIVE_DUR:
			if prev_cycle > _gait_cycle:
				planted_foot_idx = 0
			elif prev_cycle < 0.5 and _gait_cycle >= 0.5:
				planted_foot_idx = 1

	# Ressort vertical d'amorti (atterrissage, saut, pivot)
	var hip_acc: float = -560.0 * _hip_dy - 24.0 * _hip_vy
	_hip_vy += hip_acc * delta
	_hip_dy = clampf(_hip_dy + _hip_vy * delta, -10.0, 11.5)

	# Follow-through souple de la tête Astrolabe
	var desired_lag := Vector2(
		clampf(-_local_ax * 0.0011 + sin(_time * 1.8) * 0.75 * (1.0 - _move_blend), -4.2, 4.2),
		clampf(-_hip_vy * 0.012 - _local_vel.y * 0.0028 + cos(_time * 2.0) * 0.65 * (1.0 - _move_blend), -3.8, 3.8)
	)
	if _aim_pose_blend > 0.05:
		desired_lag += _aim_local_dir * (2.6 * _aim_pose_blend)
	var head_acc: Vector2 = 460.0 * (desired_lag - _head_lag) - 25.0 * _head_lag_v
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

	_evaluate_target_fk_pose()
	var follow_rate: float = 34.0 if (_strike_elapsed < STRIKE_TOTAL_DUR or _dodge_elapsed < DODGE_ACTIVE_DUR or _aim_active) else 20.0
	var alpha: float = 1.0 - exp(-follow_rate * maxf(delta, 0.001))
	_blend_pose(_p_cur, _p_target, alpha, _p_cur)

	_apply_fk_pose_to_skeleton(delta)
	_refresh_bone_cache_and_sprites()
	queue_redraw()

	if planted_foot_idx >= 0:
		_foot_sfx_cd = 0.16
		var fpos: Vector2 = get_front_foot_global_position() if planted_foot_idx == 0 else get_back_foot_global_position()
		foot_planted.emit(fpos, _cur_speed_ratio)


func _evaluate_target_fk_pose() -> void:
	# 1. Base : Idle -> Walk (Catmull-Rom) -> Run (Catmull-Rom)
	_copy_pose(_k_idle, _p_target)
	# Respiration douce en Idle (strictement >= +2.5° avant, jamais cambré en arrière !)
	var br: float = sin(_time * 2.0)
	var br_arm: float = sin(_time * 2.0 - 0.35)
	_p_target[P_SP_LO] += br * 0.9
	_p_target[P_SP_HI] += br * 0.6
	_p_target[P_CAMBER] += br * 0.25
	_p_target[P_SH_F] += br_arm * 2.4
	_p_target[P_EL_F] -= br_arm * 2.2
	_p_target[P_SH_B] -= br_arm * 1.8

	if _airborne:
		if _djump_tuck_elapsed < DJUMP_TUCK_DUR:
			var tu: float = _djump_tuck_elapsed / DJUMP_TUCK_DUR
			var tw: float = sin(clampf(tu / 0.38, 0.0, 1.0) * PI * 0.5) if tu < 0.38 else (1.0 - (tu - 0.38) / 0.62)
			_copy_pose(_k_jump_rise, _p_target)
			_blend_pose(_p_target, _k_djump_tuck, tw, _p_target)
		else:
			var vy: float = _local_vel.y
			_copy_pose(_k_jump_apex, _p_target)
			if vy < 0.0:
				var up_u: float = clampf((-vy - 70.0) / 460.0, 0.0, 1.0)
				_blend_pose(_p_target, _k_jump_rise, up_u, _p_target)
			else:
				var dn_u: float = clampf((vy - 70.0) / 460.0, 0.0, 1.0)
				_blend_pose(_p_target, _k_jump_fall, dn_u, _p_target)
	else:
		if _move_blend > 0.01:
			_sample_cycle_catmull_rom(_walk_keys, _gait_cycle, _p_walk)
			if _sprint_blend > 0.01:
				_sample_cycle_catmull_rom(_run_keys, _gait_cycle, _p_run)
				_blend_pose(_p_walk, _p_run, _sprint_blend, _p_walk)
			_blend_pose(_p_target, _p_walk, _move_blend, _p_target)

		if _skid_blend > 0.01:
			_blend_pose(_p_target, _k_skid, _skid_blend, _p_target)

		if _pivot_elapsed < PIVOT_DUR:
			var pu: float = _pivot_elapsed / PIVOT_DUR
			var pw: float = sin(pu * PI)
			_blend_pose(_p_target, _k_pivot, pw * 0.85, _p_target)

	# 2. Actions prioritaires (Aim_Hold, Recul lancer, Frappe/Parade, Esquive)
	if _aim_pose_blend > 0.01:
		_blend_pose(_p_target, _k_aim, _aim_pose_blend, _p_target)
		var pitch_add: float = clampf(_aim_local_dir.y * 10.0, -3.5, 8.0) * _aim_pose_blend
		_p_target[P_SP_LO] += pitch_add * 0.55
		_p_target[P_SP_HI] += pitch_add * 0.45

	if _throw_recoil_elapsed < THROW_RECOIL_DUR:
		var rt: float = _throw_recoil_elapsed / THROW_RECOIL_DUR
		if rt < 0.28:
			var fw: float = sin((rt / 0.28) * PI * 0.5)
			_blend_pose(_p_target, _k_throw_whip, fw, _p_target)
		else:
			var bu: float = (rt - 0.28) / 0.72
			var rw: float = (1.0 - bu) * (1.0 - bu)
			_blend_pose(_p_target, _k_throw_rec, rw, _p_target)

	if _strike_elapsed < STRIKE_TOTAL_DUR:
		if _strike_elapsed < STRIKE_ANT_DUR:
			var au: float = _strike_elapsed / STRIKE_ANT_DUR
			_blend_pose(_p_target, _k_strike_ant, sin(au * PI * 0.5), _p_target)
		elif _strike_elapsed < STRIKE_ANT_DUR + STRIKE_SNAP_DUR:
			var su: float = (_strike_elapsed - STRIKE_ANT_DUR) / STRIKE_SNAP_DUR
			var sw: float = 1.0 - pow(1.0 - clampf(su * 2.4, 0.0, 1.0), 3.0)
			var lunge_k: PackedFloat32Array = _k_parry_lunge if _strike_is_parry else _k_strike_lunge
			_blend_pose(_p_target, lunge_k, sw, _p_target)
			# Légère variation combo sur l'angle du bras avant
			if not _strike_is_parry and _strike_combo_idx == 2:
				_p_target[P_SH_F] = lerpf(_p_target[P_SH_F], -72.0, sw)
				_p_target[P_EL_F] = lerpf(_p_target[P_EL_F], -44.0, sw)
		else:
			var ru: float = (_strike_elapsed - STRIKE_ANT_DUR - STRIKE_SNAP_DUR) / STRIKE_REC_DUR
			var rw: float = maxf(0.0, (1.0 - ru) * (1.0 - ru) * cos(ru * PI * 0.55))
			var lunge_k: PackedFloat32Array = _k_parry_lunge if _strike_is_parry else _k_strike_lunge
			_blend_pose(_p_target, lunge_k, rw, _p_target)

	if _dodge_elapsed < DODGE_TOTAL_DUR:
		if _dodge_elapsed <= DODGE_ACTIVE_DUR:
			var du: float = clampf(_dodge_elapsed / 0.04, 0.0, 1.0)
			_blend_pose(_p_target, _k_dodge_dive, du, _p_target)
		else:
			var ru: float = (_dodge_elapsed - DODGE_ACTIVE_DUR) / DODGE_RECOVER_DUR
			var rw: float = (1.0 - ru) * (1.0 - ru)
			_blend_pose(_p_target, _k_dodge_slide, rw, _p_target)


func _apply_fk_pose_to_skeleton(_delta: float) -> void:
	if not is_instance_valid(_b_hip):
		return

	# Garde-fous anatomiques absolus (impossibilité mathématique d'inverser un genou ou un coude !)
	var sp_lo_deg: float = clampf(_p_cur[P_SP_LO], -16.0, 32.0)
	var sp_hi_deg: float = clampf(_p_cur[P_SP_HI], -14.0, 28.0)
	var th_f_deg: float = clampf(_p_cur[P_TH_F], -85.0, 62.0)
	var kn_f_deg: float = clampf(_p_cur[P_KN_F], 2.0, 140.0)
	var th_b_deg: float = clampf(_p_cur[P_TH_B], -85.0, 62.0)
	var kn_b_deg: float = clampf(_p_cur[P_KN_B], 2.0, 140.0)
	var sh_f_deg: float = clampf(_p_cur[P_SH_F], -88.0, 64.0)
	var el_f_deg: float = clampf(_p_cur[P_EL_F], -135.0, -2.0)
	var sh_b_deg: float = clampf(_p_cur[P_SH_B], -86.0, 64.0)
	var el_b_deg: float = clampf(_p_cur[P_EL_B], -135.0, -2.0)

	# IK analytique précis UNIQUEMENT sur le bras avant en visée Aim_Hold (coude toujours sous l'épaule et sous la corde !)
	if _aim_active:
		var base_deg: float = rad_to_deg(atan2(-_aim_local_dir.x, _aim_local_dir.y))
		var reach: float = 33.2
		var cos_a: float = clampf(reach / (ARM_F_L1 + ARM_F_L2), -1.0, 1.0)
		var a_deg: float = rad_to_deg(acos(cos_a))
		sh_f_deg = base_deg + a_deg
		if _aim_local_dir.y > -0.45:
			sh_f_deg = maxf(sh_f_deg, -85.0)
		el_f_deg = clampf((base_deg - sh_f_deg) * 2.0, -110.0, -8.0)

	# Ancrage au sol exact par le pied FK le plus bas + lift de phase de vol (bassin haut, zéro canard, zéro enfoncement !)
	var fy_f: float = LEG_L1 * cos(deg_to_rad(th_f_deg)) + LEG_L2 * cos(deg_to_rad(th_f_deg + kn_f_deg))
	var fy_b: float = LEG_B_L1 * cos(deg_to_rad(th_b_deg)) + LEG_B_L2 * cos(deg_to_rad(th_b_deg + kn_b_deg))
	var lowest_y: float = maxf(fy_f, fy_b)
	var avg_floor_y: float = (_floor_y_f + _floor_y_b) * 0.5 if not _airborne else 0.0
	var lift: float = _p_cur[P_LIFT]
	var hip_y: float = (-42.0 if _airborne else -lowest_y) + lift + avg_floor_y + _hip_dy
	if not _airborne:
		hip_y = minf(hip_y, -28.0 + avg_floor_y)

	_b_hip.position = Vector2(_p_cur[P_HIP_X], hip_y)
	_b_hip.rotation = 0.0

	var sp_lo_rad: float = deg_to_rad(sp_lo_deg)
	var sp_hi_rad: float = deg_to_rad(sp_hi_deg)
	var spine_world_rad: float = sp_lo_rad + sp_hi_rad
	_b_spine_lo.rotation = sp_lo_rad
	_b_spine_hi.rotation = sp_hi_rad
	_b_clavicle.rotation = 0.0
	_b_head.position = Vector2(_head_lag.x, -12.0 + _head_lag.y)

	_b_th_f.rotation = deg_to_rad(th_f_deg)
	_b_kn_f.rotation = deg_to_rad(kn_f_deg)
	_b_th_b.rotation = deg_to_rad(th_b_deg)
	_b_kn_b.rotation = deg_to_rad(kn_b_deg)

	# Angles d'épaules exprimés en monde canonique (soustraction de spine_world_rad pour Skeleton2D)
	_b_sh_f.rotation = deg_to_rad(sh_f_deg) - spine_world_rad
	_b_el_f.rotation = deg_to_rad(el_f_deg)
	_b_sh_b.rotation = deg_to_rad(sh_b_deg) - spine_world_rad
	_b_el_b.rotation = deg_to_rad(el_b_deg)


func set_aim_context(active: bool, local_dir: Vector2, gauge_ratio: float) -> void:
	_aim_active = active
	if local_dir.length_squared() > 0.001:
		_aim_local_dir = local_dir.normalized()
	_aim_ratio = clampf(gauge_ratio, 0.0, 1.0)
	if _aim_active and is_instance_valid(_b_hip):
		_aim_pose_blend = maxf(_aim_pose_blend, 0.85)
		_evaluate_target_fk_pose()
		_blend_pose(_p_cur, _p_target, 0.85, _p_cur)
		_apply_fk_pose_to_skeleton(0.016)
		_refresh_bone_cache_and_sprites()


func trigger_throw_recoil(_local_aim_dir: Vector2) -> void:
	_throw_recoil_elapsed = 0.0
	_hip_vy += 40.0
	_head_lag_v += Vector2(-28.0, -10.0)
	var vf: float = facing_sign
	_spawn_smear(
		Vector2(14.0 * vf, -56.0),
		Vector2(42.0 * vf, -56.0 + _aim_local_dir.y * 22.0),
		Vector2(58.0 * vf, -56.0 + _aim_local_dir.y * 36.0),
		COL_GOLD,
		0.085
	)


func trigger_jump_impulse(is_double_jump: bool) -> void:
	_hip_dy = 3.2
	_hip_vy = -180.0 if is_double_jump else -150.0
	var vf: float = facing_sign
	if is_double_jump:
		_djump_tuck_elapsed = 0.0
		_spawn_smear(Vector2(-26.0 * vf, -4.0), Vector2(0.0, -24.0), Vector2(26.0 * vf, -4.0), COL_WHITE_FG, 0.085)
	else:
		_spawn_smear(Vector2(-10.0 * vf, 2.0), Vector2(5.0 * vf, -28.0), Vector2(15.0 * vf, -50.0), Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, 0.88), 0.08)


func trigger_landing_compression(impact_speed: float) -> void:
	_hip_vy += clampf(impact_speed * 0.36, 85.0, 240.0)
	_land_recover_timer = 0.20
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
	var vf: float = facing_sign
	_spawn_smear(Vector2(-38.0 * vf, -32.0), Vector2(-10.0 * vf, -40.0), Vector2(20.0 * vf, -30.0), COL_WHITE_FG, 0.085)


func trigger_strike_fx(is_parry: bool, combo_idx: int) -> void:
	_strike_is_parry = is_parry
	_strike_combo_idx = combo_idx
	_strike_elapsed = 0.0 if not is_parry else STRIKE_ANT_DUR
	_strike_fx_dur = 0.17 if is_parry else 0.13
	_strike_fx_timer = _strike_fx_dur
	var vf: float = facing_sign
	var up_sgn: float = 1.0 if (combo_idx % 2 == 1) else -1.0
	_spawn_smear(
		Vector2(30.0 * vf, (-62.0 if up_sgn > 0.0 else -16.0)),
		Vector2(68.0 * vf, -38.0),
		Vector2(36.0 * vf, (-14.0 if up_sgn > 0.0 else -62.0)),
		COL_GOLD if is_parry else COL_WHITE_FG,
		0.095 if is_parry else 0.08
	)


func apply_showcase_pose(pose_name: StringName, cycle_u: float = 0.0) -> void:
	reset_procedural_state()
	facing_sign = 1.0
	_prev_facing = 1
	_airborne = false
	_aim_active = false
	_showcase_parabola = false
	match pose_name:
		&"Idle":
			_copy_pose(_k_idle, _p_cur)
		&"Walk_Cycle":
			_sample_cycle_catmull_rom(_walk_keys, cycle_u, _p_cur)
		&"Walk_Passing":
			_sample_cycle_catmull_rom(_walk_keys, 0.25, _p_cur)
		&"Run_Cycle":
			_sample_cycle_catmull_rom(_run_keys, cycle_u, _p_cur)
		&"Sprint_Extension":
			_sample_cycle_catmull_rom(_run_keys, 0.25, _p_cur)
		&"Strike_Lunge":
			_copy_pose(_k_strike_lunge, _p_cur)
			_strike_is_parry = false
			_strike_fx_dur = 0.16
			_strike_fx_timer = 0.10
			_spawn_smear(Vector2(32.0, -60.0), Vector2(70.0, -38.0), Vector2(38.0, -14.0), COL_WHITE_FG, 0.12)
			_smear_pool[0]["age"] = 0.03
		&"Parry_Lunge":
			_copy_pose(_k_parry_lunge, _p_cur)
			_strike_is_parry = true
			_strike_fx_dur = 0.17
			_strike_fx_timer = 0.11
		&"Jump_Rise":
			_airborne = true
			_showcase_parabola = true
			_copy_pose(_k_jump_rise, _p_cur)
		&"Jump_Apex":
			_airborne = true
			_copy_pose(_k_jump_apex, _p_cur)
		&"Jump_Fall":
			_airborne = true
			_copy_pose(_k_jump_fall, _p_cur)
		&"DJump_Tuck":
			_airborne = true
			_copy_pose(_k_djump_tuck, _p_cur)
		&"Dodge_Dive":
			_copy_pose(_k_dodge_dive, _p_cur)
		&"Pivot":
			_copy_pose(_k_pivot, _p_cur)
		&"Aim_Hold":
			_aim_active = true
			_aim_pose_blend = 1.0
			_aim_local_dir = Vector2(0.95, -0.30).normalized()
			_aim_ratio = 0.24
			_copy_pose(_k_aim, _p_cur)
	_apply_fk_pose_to_skeleton(0.016)
	_refresh_bone_cache_and_sprites()
	queue_redraw()


func get_anatomy_snapshot() -> Dictionary:
	## Retourne toutes les métriques géométriques exactes pour l'audit anatomique automatisé.
	var xs := [_p_hip.x, _p_clav.x, _p_sh_f.x, _p_el_f.x, _p_tip_f.x, _p_sh_b.x, _p_el_b.x, _p_tip_b.x, _p_kn_f.x, _p_ft_f.x, _p_kn_b.x, _p_ft_b.x]
	var min_x: float = float(xs[0])
	var max_x: float = float(xs[0])
	for xv in xs:
		var x: float = float(xv)
		min_x = minf(min_x, x)
		max_x = maxf(max_x, x)
	var mid_sp: Vector2 = (_p_hip + _p_clav) * 0.5
	var spine_ctrl_fwd: float = (_spine_ctrl_cached.x - mid_sp.x) * facing_sign
	var max_len_err: float = maxf(
		absf(_p_kn_f.distance_to(_p_th_f) - LEG_L1),
		maxf(
			absf(_p_ft_f.distance_to(_p_kn_f) - LEG_L2),
			maxf(absf(_p_el_f.distance_to(_p_sh_f) - ARM_F_L1), absf(_p_tip_f.distance_to(_p_el_f) - ARM_F_L2))
		)
	)
	return {
		"el_f_above_sh_f": _p_el_f.y < _p_sh_f.y - 0.5,
		"el_b_above_sh_b": _p_el_b.y < _p_sh_b.y - 0.5,
		"kn_f_deg": rad_to_deg(_b_kn_f.rotation),
		"kn_b_deg": rad_to_deg(_b_kn_b.rotation),
		"el_f_deg": rad_to_deg(_b_el_f.rotation),
		"el_b_deg": rad_to_deg(_b_el_b.rotation),
		"spine_total_deg": rad_to_deg(_b_spine_lo.rotation + _b_spine_hi.rotation),
		"spine_ctrl_fwd": spine_ctrl_fwd,
		"silhouette_width": max_x - min_x,
		"max_bone_len_err": max_len_err,
	}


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
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_p_hip = Vector2(_b_hip.position.x * fs, _b_hip.position.y)
	var sp_lo_rot: float = _b_spine_lo.rotation
	var sp_hi_rot: float = sp_lo_rot + _b_spine_hi.rotation
	var clav_u: Vector2 = _b_hip.position + Vector2(0.0, -11.5).rotated(sp_lo_rot) + Vector2(0.0, -11.5).rotated(sp_hi_rot)
	_p_clav = Vector2(clav_u.x * fs, clav_u.y)

	var head_u: Vector2 = clav_u + _b_head.position.rotated(sp_hi_rot * 0.35)
	_p_head = Vector2(head_u.x * fs, head_u.y)

	var sh_f_u: Vector2 = clav_u + Vector2(5.0, 1.5).rotated(sp_hi_rot)
	var el_f_u: Vector2 = sh_f_u + Vector2(0.0, ARM_F_L1).rotated(sp_hi_rot + _b_sh_f.rotation)
	var tip_f_u: Vector2 = el_f_u + Vector2(0.0, ARM_F_L2).rotated(sp_hi_rot + _b_sh_f.rotation + _b_el_f.rotation)
	_p_sh_f = Vector2(sh_f_u.x * fs, sh_f_u.y)
	_p_el_f = Vector2(el_f_u.x * fs, el_f_u.y)
	_p_tip_f = Vector2(tip_f_u.x * fs, tip_f_u.y)

	var sh_b_u: Vector2 = clav_u + Vector2(-5.0, 1.5).rotated(sp_hi_rot)
	var el_b_u: Vector2 = sh_b_u + Vector2(0.0, ARM_B_L1).rotated(sp_hi_rot + _b_sh_b.rotation)
	var tip_b_u: Vector2 = el_b_u + Vector2(0.0, ARM_B_L2).rotated(sp_hi_rot + _b_sh_b.rotation + _b_el_b.rotation)
	_p_sh_b = Vector2(sh_b_u.x * fs, sh_b_u.y)
	_p_el_b = Vector2(el_b_u.x * fs, el_b_u.y)
	_p_tip_b = Vector2(tip_b_u.x * fs, tip_b_u.y)

	var th_f_u: Vector2 = _b_hip.position + Vector2(2.0, 0.0)
	var kn_f_u: Vector2 = th_f_u + Vector2(0.0, LEG_L1).rotated(_b_th_f.rotation)
	var ft_f_u: Vector2 = kn_f_u + Vector2(0.0, LEG_L2).rotated(_b_th_f.rotation + _b_kn_f.rotation)
	_p_th_f = Vector2(th_f_u.x * fs, th_f_u.y)
	_p_kn_f = Vector2(kn_f_u.x * fs, kn_f_u.y)
	_p_ft_f = Vector2(ft_f_u.x * fs, ft_f_u.y)

	var th_b_u: Vector2 = _b_hip.position + Vector2(-2.0, 0.0)
	var kn_b_u: Vector2 = th_b_u + Vector2(0.0, LEG_B_L1).rotated(_b_th_b.rotation)
	var ft_b_u: Vector2 = kn_b_u + Vector2(0.0, LEG_B_L2).rotated(_b_th_b.rotation + _b_kn_b.rotation)
	_p_th_b = Vector2(th_b_u.x * fs, th_b_u.y)
	_p_kn_b = Vector2(kn_b_u.x * fs, kn_b_u.y)
	_p_ft_b = Vector2(ft_b_u.x * fs, ft_b_u.y)

	# Normale dorsale exacte (pointe vers l'arrière -facing pour une arche C athlétique, jamais ventre en avant !)
	var sp_vec: Vector2 = _p_clav - _p_hip
	var back_nrm: Vector2 = (Vector2(sp_vec.y, -sp_vec.x).normalized() * fs) if sp_vec.length_squared() > 1.0 else Vector2(-fs, 0.0)
	var camber_val: float = maxf(0.0, _p_cur[P_CAMBER])
	_spine_ctrl_cached = (_p_hip + _p_clav) * 0.5 + back_nrm * camber_val

	var aim_world_dir := Vector2(_aim_local_dir.x * fs, _aim_local_dir.y)
	var head_c := _p_head + ((aim_world_dir * 2.0) if _aim_active else Vector2.ZERO)

	if not _halos.is_empty():
		(_halos["head"] as Sprite2D).position = head_c
		(_halos["tip_f"] as Sprite2D).position = _p_tip_f
		(_halos["tip_b"] as Sprite2D).position = _p_tip_b
		(_halos["ft_f"] as Sprite2D).position = _p_ft_f
		(_halos["ft_b"] as Sprite2D).position = _p_ft_b
		(_halos["hip"] as Sprite2D).position = _p_hip
		var aim_sc: float = 0.27 if _aim_active else 0.22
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
		var segs: int = 3 if (t1 - t0) > 0.40 else 1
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
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	var perp: Vector2 = seg.orthogonal().normalized() * fs
	var mid: Vector2 = (p0 + p1) * 0.5 + perp * bow
	var echo_off := Vector2(-2.1 * fs, 0.85)
	_append_quad_dashed(_thin_pts, _thin_col, p0 + echo_off, mid + echo_off, p1 + echo_off, 4, c_echo)
	if is_fg:
		_append_quad_dashed(_fg_pts, _fg_col, p0, mid, p1, pat_id % 4, c_main)
	else:
		_append_quad_dashed(_mid_pts, _mid_col, p0, mid, p1, pat_id % 4, c_main)


func _append_interior_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, alpha_mult: float) -> void:
	var d_in: Vector2 = p_prev - p_joint
	var d_out: Vector2 = p_next - p_joint
	if d_in.length_squared() < 4.0 or d_out.length_squared() < 4.0:
		return
	var v_in: Vector2 = d_in.normalized()
	var v_out: Vector2 = d_out.normalized()
	var inner_ang: float = acos(clampf(v_in.dot(v_out), -1.0, 1.0))
	var bend: float = clampf((PI - inner_ang) / (PI * 0.72), 0.0, 1.0)
	if bend < 0.16:
		return
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.24 + 0.46 * bend) * alpha_mult)
	_append_elliptical_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, a0 + signf(diff) * 0.16, a0 + diff * 0.84, 5, col)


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
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0

	# 0. Ondes d'appui, parabole de saut & smear arcs rapides (0.08 s)
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(5.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.22
		var c := Vector2(float(ring["x"]), _floor_y_f)
		var a: float = (1.0 - u) * 0.76
		_append_elliptical_arc(_thin_pts, _thin_col, c, rx, ry, 0.0, 0.0, TAU, 12, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a * 0.70))
		_append_elliptical_arc(_mid_pts, _mid_col, c, rx * 0.62, ry * 0.62, 0.0, 0.0, TAU, 10, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, a * 0.84))

	if _airborne or _showcase_parabola:
		var vx: float = clampf(_local_vel.x * 0.07, -26.0, 32.0) * fs
		var vy: float = clampf(_local_vel.y * 0.025, -12.0, 12.0)
		var p0 := Vector2(-28.0 * fs - vx * 0.35, _p_hip.y + 52.0 - vy * 0.4)
		var ctrl := Vector2(0.0, _p_hip.y + 30.0)
		var p1 := Vector2(30.0 * fs + vx * 0.35, _p_hip.y + 45.0 + vy * 0.4)
		for i in range(9):
			var u0: float = float(i) / 9.0
			var u1: float = (float(i) + 0.45) / 9.0
			var env: float = sin(clampf((u0 + u1) * 0.5, 0.0, 1.0) * PI)
			_push_seg(_thin_pts, _thin_col, _eval_quad(p0, ctrl, p1, u0), _eval_quad(p0, ctrl, p1, u1), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.50))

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
			_push_seg(_thin_pts, _thin_col, prev_a + Vector2(-2.0 * fs, 1.5), cur_a + Vector2(-2.0 * fs, 1.5), c2)
			prev_a = cur_a

	# 1. Membres ARRIÈRE (1 grand trait calligraphique + 1 micro-tiret)
	_append_limb(_p_sh_b, _p_el_b, 1.3, w_bg, s_bg, false, 1)
	_append_limb(_p_el_b, _p_tip_b, 1.1, w_bg, s_bg, false, 2)
	_append_limb(_p_th_b, _p_kn_b, 1.6, w_bg, s_bg, false, 3)
	_append_limb(_p_kn_b, _p_ft_b, 1.3, w_bg, s_bg, false, 0)
	_append_interior_joint_arc(_p_sh_b, _p_el_b, _p_tip_b, 4.0, 0.40)
	_append_interior_joint_arc(_p_th_b, _p_kn_b, _p_ft_b, 4.4, 0.42)

	# 2. Colonne vertébrale en courbe de Bézier athlétique (arche dorsale convexe vers l'arrière !)
	var sp_echo := Vector2(-2.1 * fs, 0.85)
	_append_quad_dashed(_thin_pts, _thin_col, _p_hip + sp_echo, _spine_ctrl_cached + sp_echo, _p_clav + sp_echo, 4, s_fg)
	_append_quad_dashed(_fg_pts, _fg_col, _p_hip, _spine_ctrl_cached, _p_clav, 0, w_fg)
	_append_quad_solid(_thin_pts, _thin_col, _p_sh_b, _p_clav + Vector2(0.0, -1.8), _p_sh_f, 4, COL_GOLD_DIM)

	# 3. Membres AVANT
	_append_limb(_p_th_f, _p_kn_f, -1.6, w_fg, s_fg, true, 0)
	_append_limb(_p_kn_f, _p_ft_f, -1.3, w_fg, s_fg, true, 1)
	_append_limb(_p_sh_f, _p_el_f, -1.3, w_fg, s_fg, true, 2)
	_append_limb(_p_el_f, _p_tip_f, -1.1, w_fg, s_fg, true, 3)

	_append_interior_joint_arc(_p_clav, _p_hip, _p_kn_f, 5.4, 0.72)
	_append_interior_joint_arc(_p_th_f, _p_kn_f, _p_ft_f, 4.8, 0.76)
	_append_interior_joint_arc(_p_sh_f, _p_el_f, _p_tip_f, 4.4, 0.72)

	# 4. Tête Astrolabe épurée haute lisibilité (2 anneaux brisés ouverts + 4 traits cardinaux + point doré central)
	var sc: float = 1.0 - _head_tighten * 0.06
	var aim_world_dir := Vector2(_aim_local_dir.x * fs, _aim_local_dir.y)
	var hc: Vector2 = _p_head + ((aim_world_dir * 2.0) if _aim_active else Vector2.ZERO)
	draw_circle(hc, 8.2 * sc, COL_VOID_INNER)

	var hc_echo := hc + Vector2(-1.5 * fs, 0.9)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_echo, 9.2 * sc, 8.8 * sc, 0.16 * fs, _head_ring_outer + 0.45, _head_ring_outer + 2.15, 5, s_fg)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_echo, 9.2 * sc, 8.8 * sc, 0.16 * fs, _head_ring_outer + 3.55, _head_ring_outer + 5.15, 5, s_fg)

	var sp_tot_rad: float = _b_spine_lo.rotation + _b_spine_hi.rotation
	var tilt_a: float = clampf(sp_tot_rad * fs * 0.35 + (_aim_local_dir.y * 0.25 if _aim_active else 0.0), -0.26, 0.26)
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
		var arc_c: Vector2 = _p_tip_f - Vector2(12.0 * fs, 0.0)
		var r_out: float = 40.0 if _strike_is_parry else (36.0 if _strike_combo_idx == 3 else 31.0)
		var base_dir_a: float = 0.0 if fs > 0.0 else PI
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
