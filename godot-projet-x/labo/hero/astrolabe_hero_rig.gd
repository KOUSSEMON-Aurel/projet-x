class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe (~88 px) — Moteur Mocap 2D + Design Géométrique Net (`ref_hero_astrolabe.png` / `830c18e`) :
##   1. Vraie Motion Capture projetée en 2D (`res://labo/hero/hero_motion_clips.json`, 13 clips CMU).
##   2. Demi-membres géométriques nets et tendus (`Hanche->Genou`, `Genou->Pied`, `Épaule->Coude`, `Coude->Main`)
##      avec micro-courbure <= 2 %, tirets variés (1 long trait + espace + 1 court micro-tiret), contraste avant/arrière
##      (100 % blanc vs ~55 %), micro-arcs d'angles tangents aux plis et 4 points dorés lumineux aux extrémités.
##   3. Dynamique du 2nd ordre (*t3ssel8r*) avec overlapping action (bassin f=7.0, bras libre f=5.5, tête f=4.8)
##      et squash d'atterrissage maîtrisé (-10 % à -12 %) absorbé par les genoux (colonne sobre et droite).
##   4. Ombres cinétiques ultra-courtes & interpolées en temps réel (`#3B4F6E`, 0 % en Idle/Walk, <= 0.05 s / <= 14 %
##      en sprint, <= 0.09 s / <= 24 % sur actions explosives, fondu `(1 - u)^2.5` en opacité et épaisseur).
##   5. Zéro allocation heap par frame, 100 % compatible `Slice02VectorBatch`.

signal foot_planted(foot_world_pos: Vector2, speed_ratio: float)

const CLIPS_JSON_PATH := "res://labo/hero/hero_motion_clips.json"
const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")

const COL_WHITE_FG := Color(0.97, 0.985, 1.00, 0.99)     # Membres avant 100 % blanc craie pur
const COL_WHITE_BG := Color(0.56, 0.65, 0.78, 0.56)      # Membres arrière ~55 % plus doux et fins
const COL_SHADOW := Color(0.231, 0.310, 0.431, 1.0)      # #3B4F6E ombre cinétique bleu-nuit calme
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)        # #F2D29B
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.74)
const COL_VOID_INNER := Color(0.012, 0.016, 0.031, 0.96) # #030408

# Motifs de tirets variés signature de ref_hero_astrolabe.png / commit 830c18e (1 long trait + espace + 1 micro-tiret)
const DASH_PATTERNS := [
	[[0.09, 0.74], [0.83, 0.90]],
	[[0.10, 0.17], [0.26, 0.90]],
	[[0.09, 0.78], [0.86, 0.91]],
	[[0.10, 0.16], [0.25, 0.91]],
]

const J_HIP := 0
const J_SPINE := 1
const J_NECK := 2
const J_HEAD := 3
const J_SH_F := 4
const J_EL_F := 5
const J_TIP_F := 6
const J_SH_B := 7
const J_EL_B := 8
const J_TIP_B := 9
const J_TH_F := 10
const J_KN_F := 11
const J_FT_F := 12
const J_TH_B := 13
const J_KN_B := 14
const J_FT_B := 15
const J_COUNT := 16

enum ClipId {
	IDLE = 0,
	WALK = 1,
	RUN = 2,
	JUMP_RISE = 3,
	JUMP_FALL = 4,
	DOUBLE_JUMP = 5,
	LAND = 6,
	DODGE = 7,
	SKID = 8,
	STRIKE = 9,
	PARRY = 10,
	AIM_HOLD = 11,
	THROW = 12,
	COUNT = 13,
}

const CLIP_NAMES := [
	"idle", "walk", "run", "jump_rise", "jump_fall", "double_jump",
	"land", "dodge", "skid", "strike", "parry", "aim_hold", "throw",
]

enum AnimState {
	LOCO = 0,
	SKID = 1,
	JUMP_RISE = 2,
	JUMP_FALL = 3,
	DOUBLE_JUMP = 4,
	LAND = 5,
	DODGE = 6,
	STRIKE = 7,
	PARRY = 8,
	AIM_HOLD = 9,
	THROW = 10,
}

const CARDINAL_ANGLES := [0.0, PI * 0.5, PI, PI * 1.5]
const TRAIL_SLOTS := 14
const TRAIL_MIN_STEP_SEC := 0.008
const SHADOW_SLICE_U := [0.16, 0.44, 0.74]
const SHADOW_SLICE_W := [1.10, 0.72, 0.35]

# Cache statique partagé entre toutes les instances (0 re-parse JSON sur clones)
static var _shared_loaded: bool = false
static var _shared_frames: Array[PackedVector2Array] = []
static var _shared_counts := PackedInt32Array()
static var _shared_durations := PackedFloat32Array()
static var _shared_loops := PackedByteArray()
static var _shared_dists := PackedFloat32Array()
static var _shared_contact_b := PackedFloat32Array()
static var _shared_clip_total: int = 0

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

# Buffers de pose pré-alloués (16 Vector2 chacun, 0 allocation en jeu)
var _pose_tmp_a := PackedVector2Array()
var _pose_tmp_b := PackedVector2Array()
var _pose_loco := PackedVector2Array()
var _pose_target := PackedVector2Array()
var _pose_prev_snap := PackedVector2Array()
var _pose_blend := PackedVector2Array()
var _pose_interp := PackedVector2Array() # Buffer de travail pour interpolation des ombres temporelles
var _p := PackedVector2Array()           # Positions finales en espace local rig (+X droite, +Y bas)

# État de lecture & machine à crossfade (0.06–0.10 s)
var facing_sign: float = 1.0 # +1.0 ou -1.0 strict
var _prev_facing: int = 1
var _state: int = AnimState.LOCO
var _state_time: float = 0.0
var _idle_time: float = 0.0
var _aim_clip_time: float = 0.0
var _gait_cycle: float = 0.0
var _xfade_t: float = 1.0
var _xfade_dur: float = 0.10

var _move_blend: float = 0.0
var _sprint_blend: float = 0.0
var _cur_speed_ratio: float = 0.0
var _foot_sfx_cd: float = 0.0
var _time: float = 0.0

var _airborne: bool = false
var _is_skidding: bool = false
var _local_vel := Vector2.ZERO
var _world_vel := Vector2.ZERO
var _floor_y_f: float = 0.0
var _floor_y_b: float = 0.0
var _invuln_tint: Color = Color.WHITE

var _aim_active: bool = false
var _aim_local_dir := Vector2.RIGHT
var _aim_ratio: float = 0.0

var _strike_timer: float = 0.0
var _strike_dur: float = 0.22
var _strike_is_parry: bool = false
var _strike_combo_idx: int = 1
var _strike_smear_fired: bool = false
var _strike_fx_timer: float = 0.0
var _strike_fx_dur: float = 0.14
var _dodge_timer: float = 0.0
var _dodge_dur: float = 0.26
var _land_timer: float = 0.0
var _land_dur: float = 0.22
var _throw_timer: float = 0.0
var _throw_dur: float = 0.24
var _throw_smear_fired: bool = false
var _djump_timer: float = 0.0
var _djump_dur: float = 0.26

# --- Solveurs Dynamiques du 2nd Ordre (*t3ssel8r*) : y'' = (x + k3*x' - y - k1*y') / k2 ---
var _d_hip_xp := Vector2.ZERO
var _d_hip_y := Vector2.ZERO
var _d_hip_yd := Vector2.ZERO
var _d_nk_xp := Vector2.ZERO
var _d_nk_y := Vector2.ZERO
var _d_nk_yd := Vector2.ZERO
var _d_hd_xp := Vector2.ZERO
var _d_hd_y := Vector2.ZERO
var _d_hd_yd := Vector2.ZERO
var _d_elb_xp := Vector2.ZERO
var _d_elb_y := Vector2.ZERO
var _d_elb_yd := Vector2.ZERO
var _d_tpb_xp := Vector2.ZERO
var _d_tpb_y := Vector2.ZERO
var _d_tpb_yd := Vector2.ZERO
var _d_elf_xp := Vector2.ZERO
var _d_elf_y := Vector2.ZERO
var _d_elf_yd := Vector2.ZERO
var _d_tpf_xp := Vector2.ZERO
var _d_tpf_y := Vector2.ZERO
var _d_tpf_yd := Vector2.ZERO
var _d_sy_xp: float = 1.0
var _d_sy_y: float = 1.0
var _d_sy_yd: float = 0.0
var _land_squash_bias: float = 0.0
var _lean_rad: float = 0.0
var _lean_vel: float = 0.0

var _prev_tip_f_local := Vector2.ZERO
var _head_ring_inner: float = 0.0
var _head_ring_outer: float = 0.0
var _head_tighten: float = 0.0
var _just_flipped: bool = false

# Buffer temporel pré-alloué (timestamp, origin, pose) pour ombres cinétiques interpolées (indépendant du FPS !)
var _trail_times := PackedFloat32Array()
var _trail_origins := PackedVector2Array()
var _trail_poses := PackedVector2Array()
var _trail_head: int = 0
var _trail_count: int = 0
var _trail_clock: float = 0.0
var _trail_last_push_t: float = -1.0
var _shadow_ttl: float = 0.0
var _shadow_alpha: float = 0.0
var _override_world_pos := Vector2.ZERO
var _use_override_world_pos: bool = false

# Pool d'effets calligraphiques (smear arcs 0.09 s + ondes d'atterrissage)
var _smear_pool: Array[Dictionary] = []
var _smear_cursor: int = 0
var _landing_rings: Array[Dictionary] = []
var _showcase_parabola: bool = false

var ghost_opacity: float = 1.0
var suppress_echoes: bool = false
var compass_enabled: bool = false
var compass_angle_world: float = 0.0
var compass_color: Color = COL_GOLD

var _halos_canvas: Node2D = null
var _dots_canvas: Node2D = null
var _halo_scales := PackedFloat32Array()
var _halo_colors := PackedColorArray()
var _dot_scales := PackedFloat32Array()
var _dot_colors := PackedColorArray()
const _HALO_JOINTS := [J_HEAD, J_TIP_F, J_TIP_B, J_FT_F, J_FT_B, J_HIP]
const _DOT_JOINTS := [J_HEAD, J_TIP_F, J_TIP_B, J_FT_F, J_FT_B, J_HIP, J_KN_F, J_KN_B, J_EL_F, J_EL_B, J_NECK]

# Buffers pré-alloués pour Slice02VectorBatch (intact, 0 allocation heap)
var _vbatch = VEC_BATCH_SCRIPT.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _bg_pts := PackedVector2Array()
var _bg_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _opt_pts := PackedVector2Array()
var _opt_col := PackedColorArray()


func _ready() -> void:
	_ensure_clips_loaded()
	_pose_tmp_a.resize(J_COUNT)
	_pose_tmp_b.resize(J_COUNT)
	_pose_loco.resize(J_COUNT)
	_pose_target.resize(J_COUNT)
	_pose_prev_snap.resize(J_COUNT)
	_pose_blend.resize(J_COUNT)
	_pose_interp.resize(J_COUNT)
	_p.resize(J_COUNT)

	_trail_times.resize(TRAIL_SLOTS)
	_trail_origins.resize(TRAIL_SLOTS)
	_trail_poses.resize(TRAIL_SLOTS * J_COUNT)

	for _i in range(6):
		_smear_pool.append({
			"active": false, "age": 0.0, "dur": 0.09,
			"p0": Vector2.ZERO, "ctrl": Vector2.ZERO, "p1": Vector2.ZERO,
			"col": COL_WHITE_FG,
		})

	_build_sprites()
	_b_spine_lo.position = Vector2.ZERO
	_b_spine_hi.position = Vector2.ZERO
	_b_spine_lo.rotation = 0.0
	_b_spine_hi.rotation = 0.0
	reset_procedural_state()
	queue_redraw()


static func _ensure_clips_loaded() -> void:
	if _shared_loaded:
		return
	_shared_loaded = true
	_shared_frames.resize(ClipId.COUNT)
	_shared_counts.resize(ClipId.COUNT)
	_shared_durations.resize(ClipId.COUNT)
	_shared_loops.resize(ClipId.COUNT)
	_shared_dists.resize(ClipId.COUNT)
	_shared_contact_b.resize(ClipId.COUNT)

	var fallback := PackedVector2Array([
		Vector2(0, -45), Vector2(-0.8, -56), Vector2(1.0, -67), Vector2(1.2, -77),
		Vector2(4.2, -65), Vector2(6.0, -49), Vector2(9.5, -34),
		Vector2(-3.8, -65), Vector2(-6.5, -49), Vector2(-9.5, -34),
		Vector2(2.2, -44), Vector2(6.2, -22), Vector2(8.5, 0),
		Vector2(-2.2, -44), Vector2(-2.2, -22), Vector2(-8.0, 0),
	])
	for cid in range(ClipId.COUNT):
		_shared_frames[cid] = fallback.duplicate()
		_shared_counts[cid] = 1
		_shared_durations[cid] = 1.0
		_shared_loops[cid] = 1
		_shared_dists[cid] = 120.0
		_shared_contact_b[cid] = 0.5

	if not FileAccess.file_exists(CLIPS_JSON_PATH):
		push_error("AstrolabeHeroRig: %s introuvable !" % CLIPS_JSON_PATH)
		return
	var txt := FileAccess.get_file_as_string(CLIPS_JSON_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("AstrolabeHeroRig: JSON Mocap invalide dans %s" % CLIPS_JSON_PATH)
		return
	var clips_dict: Dictionary = (parsed as Dictionary).get("clips", {})
	var loaded := 0
	for cid in range(ClipId.COUNT):
		var cname: String = str(CLIP_NAMES[cid])
		if not clips_dict.has(cname):
			continue
		var cd: Dictionary = clips_dict[cname]
		var fr_arr: Array = cd.get("frames", [])
		var nf: int = fr_arr.size()
		if nf <= 0:
			continue
		var flat := PackedVector2Array()
		flat.resize(nf * J_COUNT)
		for fi in range(nf):
			var row: Array = fr_arr[fi]
			var base: int = fi * J_COUNT
			for ji in range(J_COUNT):
				flat[base + ji] = Vector2(float(row[ji * 2]), float(row[ji * 2 + 1]))
		_shared_frames[cid] = flat
		_shared_counts[cid] = nf
		_shared_durations[cid] = maxf(0.04, float(cd.get("duration", 1.0)))
		_shared_loops[cid] = 1 if bool(cd.get("loop", false)) else 0
		_shared_dists[cid] = maxf(24.0, float(cd.get("cycle_dist_px", 120.0)))
		var contacts: Array = cd.get("contacts", [])
		_shared_contact_b[cid] = float(contacts[1]) if contacts.size() >= 2 else 0.5
		loaded += 1
	_shared_clip_total = loaded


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

	# 1 seul CanvasItem additif pour les 6 halos dorés (zéro culling de 6 Sprite2D par frame)
	halo_root.material = add_mat
	halo_root.draw.connect(_draw_additive_halos.bind(halo_root))
	_halos_canvas = halo_root

	var halo_specs := [
		[0.34, Color(1.0, 0.92, 0.74, 0.44)],
		[0.22, Color(1.0, 0.90, 0.68, 0.78)],
		[0.16, Color(1.0, 0.88, 0.65, 0.42)],
		[0.22, Color(1.0, 0.90, 0.68, 0.78)],
		[0.16, Color(1.0, 0.88, 0.65, 0.42)],
		[0.09, Color(1.0, 0.88, 0.65, 0.18)],
	]
	for sp_v in halo_specs:
		var sp: Array = sp_v
		_halo_scales.append(float(sp[0]))
		_halo_colors.append(sp[1])

	# 1 seul CanvasItem de rendu pour les 11 points dorés (zéro coût de culling de 11 Sprite2D par frame)
	dot_root.draw.connect(_draw_focal_dots.bind(dot_root))
	_dots_canvas = dot_root

	var dot_specs := [
		[0.22, Color(1.0, 1.0, 1.0, 1.0)],
		[0.23, Color(1.0, 1.0, 1.0, 1.0)],
		[0.17, Color(1.0, 0.96, 0.88, 0.70)],
		[0.22, Color(1.0, 1.0, 1.0, 1.0)],
		[0.17, Color(1.0, 0.96, 0.88, 0.70)],
		[0.112, Color(1.0, 0.95, 0.84, 0.74)],
		[0.106, Color(1.0, 0.95, 0.84, 0.72)],
		[0.082, Color(1.0, 0.92, 0.80, 0.42)],
		[0.098, Color(1.0, 0.95, 0.84, 0.70)],
		[0.076, Color(1.0, 0.92, 0.80, 0.40)],
		[0.094, Color(1.0, 0.95, 0.84, 0.68)],
	]
	for sp_v in dot_specs:
		var sp: Array = sp_v
		_dot_scales.append(float(sp[0]))
		_dot_colors.append(sp[1])


func reset_procedural_state() -> void:
	_prev_facing = 1 if facing_sign >= 0.0 else -1
	facing_sign = float(_prev_facing)
	_state = AnimState.LOCO
	_state_time = 0.0
	_idle_time = 0.0
	_aim_clip_time = 0.0
	_gait_cycle = 0.0
	_xfade_t = 1.0
	_xfade_dur = 0.10
	_move_blend = 0.0
	_sprint_blend = 0.0
	_cur_speed_ratio = 0.0
	_foot_sfx_cd = 0.0
	_airborne = false
	_is_skidding = false
	_local_vel = Vector2.ZERO
	_world_vel = Vector2.ZERO
	_strike_timer = 0.0
	_strike_fx_timer = 0.0
	_strike_smear_fired = false
	_dodge_timer = 0.0
	_land_timer = 0.0
	_throw_timer = 0.0
	_throw_smear_fired = false
	_djump_timer = 0.0
	_showcase_parabola = false
	_land_squash_bias = 0.0
	_lean_rad = 0.0
	_lean_vel = 0.0
	_shadow_ttl = 0.0
	_shadow_alpha = 0.0
	_use_override_world_pos = false

	_sample_clip(ClipId.IDLE, 0.0, _pose_target)
	_copy_vec_pose(_pose_target, _pose_blend)
	_copy_vec_pose(_pose_target, _pose_prev_snap)
	_snap_pose_and_dynamics_to_current()
	_clear_trail()
	for sm in _smear_pool:
		sm["active"] = false
	_landing_rings.clear()
	_sync_skeleton_and_sprites()


func _clear_trail() -> void:
	_trail_head = 0
	_trail_count = 0
	_trail_clock = 0.0
	_trail_last_push_t = -1.0
	_push_trail_snapshot(global_position)


func _snap_pose_and_dynamics_to_current() -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	for i in range(J_COUNT):
		var v: Vector2 = _pose_blend[i]
		_p[i] = Vector2(v.x * fs, v.y)
	_d_hip_xp = _p[J_HIP]
	_d_hip_y = _p[J_HIP]
	_d_hip_yd = Vector2.ZERO
	_d_nk_xp = _p[J_NECK] - _p[J_HIP]
	_d_nk_y = _d_nk_xp
	_d_nk_yd = Vector2.ZERO
	_d_hd_xp = _p[J_HEAD] - _p[J_NECK]
	_d_hd_y = _d_hd_xp
	_d_hd_yd = Vector2.ZERO
	_d_elb_xp = _p[J_EL_B] - _p[J_SH_B]
	_d_elb_y = _d_elb_xp
	_d_elb_yd = Vector2.ZERO
	_d_tpb_xp = _p[J_TIP_B] - _p[J_EL_B]
	_d_tpb_y = _d_tpb_xp
	_d_tpb_yd = Vector2.ZERO
	_d_elf_xp = _p[J_EL_F] - _p[J_SH_F]
	_d_elf_y = _d_elf_xp
	_d_elf_yd = Vector2.ZERO
	_d_tpf_xp = _p[J_TIP_F] - _p[J_EL_F]
	_d_tpf_y = _d_tpf_xp
	_d_tpf_yd = Vector2.ZERO
	_d_sy_xp = 1.0
	_d_sy_y = 1.0
	_d_sy_yd = 0.0
	_prev_tip_f_local = _p[J_TIP_F]
	_just_flipped = false


func _copy_vec_pose(src: PackedVector2Array, dst: PackedVector2Array) -> void:
	for i in range(J_COUNT):
		dst[i] = src[i]


func _lerp_vec_pose(a: PackedVector2Array, b: PackedVector2Array, w: float, dst: PackedVector2Array) -> void:
	var cw: float = clampf(w, 0.0, 1.0)
	for i in range(J_COUNT):
		dst[i] = a[i].lerp(b[i], cw)


func _sample_clip(cid: int, u_norm: float, out_pose: PackedVector2Array) -> void:
	var nf: int = _shared_counts[cid]
	var flat: PackedVector2Array = _shared_frames[cid]
	if nf <= 1:
		for i in range(J_COUNT):
			out_pose[i] = flat[i]
		return
	var is_loop: bool = _shared_loops[cid] == 1
	var f_idx: float
	var i0: int
	var i1: int
	if is_loop:
		f_idx = fposmod(u_norm, 1.0) * float(nf)
		i0 = int(floor(f_idx)) % nf
		i1 = (i0 + 1) % nf
	else:
		f_idx = clampf(u_norm, 0.0, 1.0) * float(nf - 1)
		i0 = mini(nf - 1, int(floor(f_idx)))
		i1 = mini(nf - 1, i0 + 1)
	var t: float = f_idx - floor(f_idx)
	var b0: int = i0 * J_COUNT
	var b1: int = i1 * J_COUNT
	for i in range(J_COUNT):
		out_pose[i] = flat[b0 + i].lerp(flat[b1 + i], t)


func _enter_state(new_state: int, xfade_sec: float) -> void:
	if _state == new_state:
		return
	_copy_vec_pose(_pose_blend, _pose_prev_snap)
	_state = new_state
	_state_time = 0.0
	_xfade_t = 0.0
	_xfade_dur = maxf(0.03, xfade_sec)


func _force_restart_state(new_state: int, xfade_sec: float) -> void:
	_copy_vec_pose(_pose_blend, _pose_prev_snap)
	_state = new_state
	_state_time = 0.0
	_xfade_t = 0.0
	_xfade_dur = maxf(0.03, xfade_sec)


func _push_trail_snapshot(origin_world: Vector2) -> void:
	var slot: int = _trail_head
	_trail_times[slot] = _trail_clock
	_trail_origins[slot] = origin_world
	var base: int = slot * J_COUNT
	for i in range(J_COUNT):
		_trail_poses[base + i] = _p[i]
	_trail_head = (_trail_head + 1) % TRAIL_SLOTS
	_trail_count = mini(TRAIL_SLOTS, _trail_count + 1)
	_trail_last_push_t = _trail_clock


func _step_sod_v2(x: Vector2, xp: Vector2, y: Vector2, yd: Vector2, f: float, z: float, r: float, dt: float) -> Vector4:
	var k1: float = z / (PI * f)
	var w: float = TAU * f
	var k2: float = 1.0 / (w * w)
	var k3: float = r * z / w
	var k2_stable: float = maxf(k2, maxf(dt * dt * 0.5 + dt * k1 * 0.5, dt * k1))
	var xd: Vector2 = Vector2.ZERO if _just_flipped else ((x - xp) / dt)
	if xd.length_squared() > 144400.0: # Clamp 380 px/s
		xd = xd.normalized() * 380.0
	var ny: Vector2 = y + yd * dt
	var nyd: Vector2 = yd + dt * (x + k3 * xd - ny - k1 * yd) / k2_stable
	return Vector4(ny.x, ny.y, nyd.x, nyd.y)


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
	if delta <= 0.00001:
		return
	var dt: float = minf(delta, 0.033)
	var new_f: int = 1 if facing_dir >= 0 else -1
	_just_flipped = false
	if new_f != _prev_facing:
		_prev_facing = new_f
		facing_sign = float(new_f)
		_just_flipped = true
		if not _aim_active:
			_d_sy_yd -= 1.6
			_d_hd_yd.x -= float(new_f) * 26.0
			_d_tpb_yd.x -= float(new_f) * 40.0
			_lean_vel -= float(new_f) * 1.1
	else:
		facing_sign = float(new_f)

	var fs: float = facing_sign
	_airborne = is_airborne
	_is_skidding = is_skidding
	_world_vel = world_vel
	_local_vel = Vector2(world_vel.x * fs, world_vel.y)
	_floor_y_f = floor_dy_front
	_floor_y_b = floor_dy_back
	_invuln_tint = invuln_col
	_prev_tip_f_local = _p[J_TIP_F]

	_time += dt
	_trail_clock += dt
	_state_time += dt
	_idle_time += dt
	_aim_clip_time += dt * 0.72
	_foot_sfx_cd = maxf(0.0, _foot_sfx_cd - dt)
	_land_squash_bias = lerpf(_land_squash_bias, 0.0, 1.0 - exp(-15.0 * dt))

	if _strike_timer > 0.0:
		_strike_timer = maxf(0.0, _strike_timer - dt)
	if _strike_fx_timer > 0.0:
		_strike_fx_timer = maxf(0.0, _strike_fx_timer - dt)
	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - dt)
	if _land_timer > 0.0:
		_land_timer = maxf(0.0, _land_timer - dt)
	if _throw_timer > 0.0:
		_throw_timer = maxf(0.0, _throw_timer - dt)
	if _djump_timer > 0.0:
		_djump_timer = maxf(0.0, _djump_timer - dt)

	# 1. Sélection d'état prioritaire avec crossfades fluides
	if _dodge_timer > 0.0:
		_enter_state(AnimState.DODGE, 0.07)
	elif _strike_timer > 0.0:
		_enter_state(AnimState.PARRY if _strike_is_parry else AnimState.STRIKE, 0.06)
	elif _aim_active:
		_enter_state(AnimState.AIM_HOLD, 0.08)
	elif _throw_timer > 0.0:
		_enter_state(AnimState.THROW, 0.07)
	elif _airborne:
		if _djump_timer > 0.0:
			_enter_state(AnimState.DOUBLE_JUMP, 0.06)
		elif world_vel.y < 85.0:
			_enter_state(AnimState.JUMP_RISE, 0.08)
		else:
			_enter_state(AnimState.JUMP_FALL, 0.10)
	elif _is_skidding:
		_enter_state(AnimState.SKID, 0.08)
	elif _land_timer > 0.0 and absf(world_vel.x) < 310.0:
		_enter_state(AnimState.LAND, 0.08)
	else:
		_enter_state(AnimState.LOCO, 0.10)

	# 2. Avance de foulée synchronisée sur ground_dx réel (zéro moonwalk) + contact pied
	_cur_speed_ratio = clampf(absf(world_vel.x) / 430.0, 0.0, 1.0)
	var target_move: float = 0.0 if _airborne else smoothstep(0.03, 0.20, _cur_speed_ratio)
	var target_sprint: float = 0.0 if _airborne else smoothstep(0.42, 0.68, _cur_speed_ratio)
	_move_blend = lerpf(_move_blend, target_move, 1.0 - exp(-14.0 * dt))
	_sprint_blend = lerpf(_sprint_blend, target_sprint, 1.0 - exp(-10.5 * dt))

	var planted_foot_idx: int = -1
	if not _airborne and not _is_skidding and _dodge_timer <= 0.0 and absf(ground_dx) > 0.05:
		var cycle_dist: float = lerpf(_shared_dists[ClipId.WALK], _shared_dists[ClipId.RUN], _sprint_blend)
		var prev_c: float = _gait_cycle
		_gait_cycle = fmod(_gait_cycle + absf(ground_dx) / cycle_dist, 1.0)
		var cb: float = lerpf(_shared_contact_b[ClipId.WALK], _shared_contact_b[ClipId.RUN], _sprint_blend)
		if _cur_speed_ratio > 0.08 and _foot_sfx_cd <= 0.0:
			if prev_c > _gait_cycle:
				planted_foot_idx = 0
			elif prev_c < cb and _gait_cycle >= cb:
				planted_foot_idx = 1

	# 3. Échantillonnage du clip Mocap 2D cible + crossfade cubique
	_sample_state_target()
	if _xfade_t < 1.0:
		_xfade_t = minf(1.0, _xfade_t + dt / _xfade_dur)
		var st: float = _xfade_t * _xfade_t * (3.0 - 2.0 * _xfade_t)
		_lerp_vec_pose(_pose_prev_snap, _pose_target, st, _pose_blend)
	else:
		_copy_vec_pose(_pose_target, _pose_blend)

	# 4. Dynamique du 2nd ordre + squash maîtrisé (-10..-12 %) dans les genoux (colonne droite !)
	_apply_dynamics_and_squash(dt, fs, world_ax)

	# 5. Enveloppe temporelle des ombres cinétiques (0 % Idle/Walk, <= 14 % Run, <= 24 % Explosif)
	var tgt_ttl: float = 0.0
	var tgt_alpha: float = 0.0
	var explosive: bool = _dodge_timer > 0.0 or _djump_timer > 0.0 or _strike_timer > 0.0 or _throw_timer > 0.0
	if explosive:
		tgt_ttl = 0.088
		tgt_alpha = 0.22
	elif _airborne and _world_vel.length() > 260.0:
		var air_u: float = smoothstep(260.0, 720.0, _world_vel.length())
		tgt_ttl = lerpf(0.045, 0.070, air_u)
		tgt_alpha = 0.14 * air_u
	elif _sprint_blend > 0.28 and not _is_skidding:
		var sp_u: float = smoothstep(0.28, 0.80, _sprint_blend)
		tgt_ttl = lerpf(0.032, 0.050, sp_u)
		tgt_alpha = 0.13 * sp_u
	var env_rate: float = 22.0 if tgt_alpha > _shadow_alpha else 14.0
	_shadow_ttl = lerpf(_shadow_ttl, tgt_ttl, 1.0 - exp(-env_rate * dt))
	_shadow_alpha = lerpf(_shadow_alpha, tgt_alpha, 1.0 - exp(-env_rate * dt))
	if _shadow_alpha < 0.002 and tgt_alpha == 0.0:
		_shadow_alpha = 0.0
		_shadow_ttl = 0.0

	# 6. Smear arcs calligraphiques brefs (0.09 s) synchronisés sur le pic d'impulsion
	if _strike_timer > 0.0 and not _strike_smear_fired:
		var su: float = 1.0 - (_strike_timer / maxf(_strike_dur, 0.01))
		if su >= (0.20 if _strike_is_parry else 0.24):
			_strike_smear_fired = true
			_emit_dynamic_arm_smear(_prev_tip_f_local, _p[J_TIP_F], COL_GOLD if _strike_is_parry else COL_WHITE_FG, 0.09, true)
	if _throw_timer > 0.0 and not _throw_smear_fired:
		var tu: float = 1.0 - (_throw_timer / maxf(_throw_dur, 0.01))
		if tu >= 0.22:
			_throw_smear_fired = true
			_emit_dynamic_arm_smear(_prev_tip_f_local, _p[J_TIP_F] + Vector2(_aim_local_dir.x * fs, _aim_local_dir.y) * 18.0, COL_GOLD, 0.085, false)

	# 7. Anneaux Astrolabe + pools FX
	var spin_mult: float = 1.70 if (_sprint_blend > 0.35 or _dodge_timer > 0.0) else (0.50 if _aim_active else 1.0)
	_head_ring_inner += dt * 0.64 * spin_mult
	_head_ring_outer -= dt * 0.46 * spin_mult
	_head_tighten = lerpf(_head_tighten, 1.0 if (_aim_active or _dodge_timer > 0.0) else 0.0, 1.0 - exp(-14.0 * dt))

	for sm in _smear_pool:
		if bool(sm["active"]):
			sm["age"] = float(sm["age"]) + dt
			if float(sm["age"]) >= float(sm["dur"]):
				sm["active"] = false
	for i in range(_landing_rings.size() - 1, -1, -1):
		_landing_rings[i]["age"] = float(_landing_rings[i]["age"]) + dt
		if float(_landing_rings[i]["age"]) >= float(_landing_rings[i]["dur"]):
			_landing_rings.remove_at(i)

	# 8. Capture horodatée pour interpolation continue des ombres cinétiques (indépendant du FPS)
	var cur_world: Vector2 = _override_world_pos if _use_override_world_pos else global_position
	if _trail_count == 0 or (_trail_clock - _trail_last_push_t) >= TRAIL_MIN_STEP_SEC:
		_push_trail_snapshot(cur_world)

	_sync_skeleton_and_sprites()
	queue_redraw()

	if planted_foot_idx >= 0:
		_foot_sfx_cd = 0.17
		var fpos: Vector2 = get_front_foot_global_position() if planted_foot_idx == 0 else get_back_foot_global_position()
		foot_planted.emit(fpos, _cur_speed_ratio)


func _sample_state_target() -> void:
	match _state:
		AnimState.LOCO:
			var iu: float = fposmod(_idle_time / _shared_durations[ClipId.IDLE], 1.0)
			_sample_clip(ClipId.IDLE, iu, _pose_target)
			var br: float = sin(_time * 2.0)
			_pose_target[J_NECK].y += br * 0.40
			_pose_target[J_HEAD].y += br * 0.58
			_pose_target[J_TIP_F].x += sin(_time * 2.0 - 0.5) * 0.55
			if _move_blend > 0.01:
				_sample_clip(ClipId.WALK, _gait_cycle, _pose_loco)
				if _sprint_blend > 0.01:
					_sample_clip(ClipId.RUN, _gait_cycle, _pose_tmp_a)
					_lerp_vec_pose(_pose_loco, _pose_tmp_a, _sprint_blend, _pose_loco)
				_lerp_vec_pose(_pose_target, _pose_loco, _move_blend, _pose_target)
		AnimState.SKID:
			var su: float = clampf(_state_time / _shared_durations[ClipId.SKID], 0.0, 0.72)
			_sample_clip(ClipId.SKID, su, _pose_target)
		AnimState.JUMP_RISE:
			var ju: float = clampf(1.0 - (-_local_vel.y / 840.0), 0.0, 1.0)
			_sample_clip(ClipId.JUMP_RISE, ju * 0.92, _pose_target)
		AnimState.JUMP_FALL:
			var fu: float = clampf((_local_vel.y - 40.0) / 760.0, 0.0, 1.0)
			_sample_clip(ClipId.JUMP_FALL, fu, _pose_target)
		AnimState.DOUBLE_JUMP:
			var dju: float = 1.0 - clampf(_djump_timer / maxf(_djump_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.DOUBLE_JUMP, dju, _pose_target)
		AnimState.LAND:
			var lu: float = 1.0 - clampf(_land_timer / maxf(_land_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.LAND, lu, _pose_target)
		AnimState.DODGE:
			var du: float = 1.0 - clampf(_dodge_timer / maxf(_dodge_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.DODGE, du, _pose_target)
		AnimState.STRIKE:
			var ku: float = 1.0 - clampf(_strike_timer / maxf(_strike_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.STRIKE, ku, _pose_target)
			if _strike_combo_idx == 2:
				var w2: float = sin(clampf(ku, 0.0, 1.0) * PI)
				_pose_target[J_EL_F] += Vector2(-2.0, -7.0) * w2
				_pose_target[J_TIP_F] += Vector2(2.0, -13.0) * w2
			elif _strike_combo_idx == 3:
				var w3: float = sin(clampf(ku, 0.0, 1.0) * PI)
				_pose_target[J_TIP_F].x += 5.0 * w3
				_pose_target[J_HIP].x += 3.5 * w3
		AnimState.PARRY:
			var pu: float = 1.0 - clampf(_strike_timer / maxf(_strike_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.PARRY, pu, _pose_target)
		AnimState.AIM_HOLD:
			var au: float = fposmod(_aim_clip_time / _shared_durations[ClipId.AIM_HOLD], 1.0)
			_sample_clip(ClipId.AIM_HOLD, au, _pose_target)
			var sway: float = sin(_time * 2.2)
			_pose_target[J_HIP].x += sway * 0.8
			_pose_target[J_NECK].y += cos(_time * 2.2) * 0.45
			_pose_target[J_TIP_B] += Vector2(-sway * 1.2, sin(_time * 2.2 + 0.9) * 1.0)
			_apply_aim_front_arm(_pose_target)
		AnimState.THROW:
			var tu: float = 1.0 - clampf(_throw_timer / maxf(_throw_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.THROW, tu, _pose_target)
			var aim_y_bias: float = clampf(_aim_local_dir.y, -0.75, 0.45) * 14.0 * (1.0 - tu)
			_pose_target[J_TIP_F].y += aim_y_bias
			_pose_target[J_EL_F].y += aim_y_bias * 0.55
			if tu > 0.45:
				var rec: float = sin(((tu - 0.45) / 0.55) * PI)
				_pose_target[J_NECK].x -= rec * 3.2
				_pose_target[J_HEAD].x -= rec * 3.8


func _apply_aim_front_arm(pose: PackedVector2Array) -> void:
	var sh: Vector2 = pose[J_SH_F]
	var dir: Vector2 = _aim_local_dir.normalized() if _aim_local_dir.length_squared() > 0.001 else Vector2.RIGHT
	var l1: float = 17.5
	var l2: float = 17.5
	var reach: float = 31.5
	var target: Vector2 = sh + dir * reach
	var d: float = clampf(reach, 4.0, l1 + l2 - 0.5)
	var cos_a: float = clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var perp_down := Vector2(-dir.y, dir.x)
	if perp_down.y < 0.0:
		perp_down = -perp_down
	pose[J_EL_F] = sh + (dir * cos_a + perp_down * sin_a) * l1
	pose[J_TIP_F] = target


func _apply_dynamics_and_squash(dt: float, fs: float, world_ax: float) -> void:
	# 1. Squash & Stretch maîtrisé : -10 % à -12 % à l'atterrissage (absorbé par les genoux !), +12 % en saut
	var target_sy: float = 1.0 - _land_squash_bias
	if _airborne:
		if _djump_timer > _djump_dur * 0.45:
			target_sy = 0.94
		else:
			target_sy = 1.0 + clampf(absf(_world_vel.y) / 960.0, 0.0, 0.12)
	elif _dodge_timer > 0.0:
		target_sy = 0.94
	var k1_s: float = 0.58 / (PI * 8.4)
	var w_s: float = TAU * 8.4
	var k2_s: float = 1.0 / (w_s * w_s)
	var k3_s: float = 0.95 * 0.58 / w_s
	var k2_ss: float = maxf(k2_s, maxf(dt * dt * 0.5 + dt * k1_s * 0.5, dt * k1_s))
	var xd_s: float = (target_sy - _d_sy_xp) / dt
	_d_sy_xp = target_sy
	_d_sy_y = _d_sy_y + _d_sy_yd * dt
	_d_sy_yd = _d_sy_yd + dt * (target_sy + k3_s * xd_s - _d_sy_y - k1_s * _d_sy_yd) / k2_ss
	var sy: float = clampf(_d_sy_y, 0.875, 1.14)
	var squash_amount: float = maxf(0.0, 1.0 - sy)

	# 2. Inclinaison d'élan sobre et franche en sprint (jamais de cambrure en « S »)
	var target_lean: float = 0.0
	if _state == AnimState.LOCO and _move_blend > 0.05:
		target_lean = fs * (_sprint_blend * 0.13 + clampf((world_ax * fs) / 38000.0, -0.07, 0.08))
	elif _airborne:
		target_lean = clampf(_world_vel.x / 1900.0, -0.12, 0.12)
	_lean_vel += (140.0 * (target_lean - _lean_rad) - 18.0 * _lean_vel) * dt
	_lean_rad = clampf(_lean_rad + _lean_vel * dt, -0.20, 0.20)

	# 3. Projection miroir : les jambes absorbent 100 % du squash (descente bassin), le buste garde sa longueur nette (25 %)
	var floor_avg: float = (_floor_y_f + _floor_y_b) * 0.5 if not _airborne else 0.0
	var hip_raw_y: float = _pose_blend[J_HIP].y
	var hip_drop_y: float = 0.0 if _airborne else (hip_raw_y * (sy - 1.0)) # Positif = bassin descend vers le sol
	var torso_sy: float = lerpf(1.0, sy, 0.25)
	var sx_body: float = 1.0 / sqrt(lerpf(1.0, sy, 0.35))

	for i in range(J_COUNT):
		var v: Vector2 = _pose_blend[i]
		var wx: float = v.x * fs
		var wy: float = v.y
		var is_upper: bool = (i >= J_SPINE and i <= J_TIP_B)
		if is_upper:
			wx += maxf(0.0, hip_raw_y - wy) * _lean_rad
			var ry_u: float = (hip_raw_y + hip_drop_y) + (wy - hip_raw_y) * torso_sy + floor_avg
			_pose_tmp_b[i] = Vector2(wx * sx_body, ry_u)
		else:
			var leg_t: float = 1.0 if (i == J_HIP or i == J_TH_F or i == J_TH_B) else (0.50 if (i == J_KN_F or i == J_KN_B) else 0.0)
			var ry_l: float = (wy + hip_drop_y * leg_t + floor_avg) if not _airborne else (hip_raw_y + (wy - hip_raw_y) * sy)
			_pose_tmp_b[i] = Vector2(wx, ry_l)

	# Flexion franche des genoux vers l'avant (+facing) lors de l'atterrissage (jamais le dos en banane !)
	if not _airborne and squash_amount > 0.01:
		var knee_push: float = squash_amount * 44.0 * fs
		_pose_tmp_b[J_KN_F].x += knee_push
		_pose_tmp_b[J_KN_B].x += knee_push * 0.78
		_pose_tmp_b[J_HIP].x -= knee_push * 0.22

	# 4. Solveurs 2nd ordre (*t3ssel8r*) hiérarchiques — Overlapping Action !
	var t_hip: Vector2 = _pose_tmp_b[J_HIP]
	var r_hip := _step_sod_v2(t_hip, _d_hip_xp, _d_hip_y, _d_hip_yd, 7.0, 0.75, 1.2, dt)
	_d_hip_xp = t_hip
	_d_hip_y = Vector2(r_hip.x, r_hip.y)
	_d_hip_yd = Vector2(r_hip.z, r_hip.w)
	var hip_off := _d_hip_y - t_hip
	if hip_off.length() > 11.0:
		_d_hip_y = t_hip + hip_off.normalized() * 11.0

	var t_nk: Vector2 = (_pose_tmp_b[J_NECK] - t_hip) + Vector2(clampf(-world_ax * 0.00042, -2.5, 2.5), 0.0)
	var r_nk := _step_sod_v2(t_nk, _d_nk_xp, _d_nk_y, _d_nk_yd, 6.6, 0.74, 1.1, dt)
	_d_nk_xp = t_nk
	_d_nk_y = Vector2(r_nk.x, r_nk.y)
	_d_nk_yd = Vector2(r_nk.z, r_nk.w)

	var aim_bias := Vector2(_aim_local_dir.x * fs, _aim_local_dir.y) * 2.0 if _aim_active else Vector2.ZERO
	var t_hd: Vector2 = (_pose_tmp_b[J_HEAD] - _pose_tmp_b[J_NECK]) + Vector2(clampf(-world_ax * 0.00040, -2.4, 2.4), clampf(-_world_vel.y * 0.0014, -1.8, 1.8)) + aim_bias
	var r_hd := _step_sod_v2(t_hd, _d_hd_xp, _d_hd_y, _d_hd_yd, 4.8, 0.62, 0.8, dt)
	_d_hd_xp = t_hd
	_d_hd_y = Vector2(r_hd.x, r_hd.y)
	_d_hd_yd = Vector2(r_hd.z, r_hd.w)
	if _d_hd_y.length() < 9.0:
		_d_hd_y = (_d_hd_y.normalized() if _d_hd_y.length() > 0.1 else Vector2.UP) * 9.0
	elif _d_hd_y.length() > 15.5:
		_d_hd_y = _d_hd_y.normalized() * 15.5

	var t_elb: Vector2 = _pose_tmp_b[J_EL_B] - _pose_tmp_b[J_SH_B]
	var r_elb := _step_sod_v2(t_elb, _d_elb_xp, _d_elb_y, _d_elb_yd, 5.5, 0.68, 1.1, dt)
	_d_elb_xp = t_elb
	_d_elb_y = Vector2(r_elb.x, r_elb.y)
	_d_elb_yd = Vector2(r_elb.z, r_elb.w)

	var t_tpb: Vector2 = _pose_tmp_b[J_TIP_B] - _pose_tmp_b[J_EL_B]
	var r_tpb := _step_sod_v2(t_tpb, _d_tpb_xp, _d_tpb_y, _d_tpb_yd, 5.5, 0.68, 1.1, dt)
	_d_tpb_xp = t_tpb
	_d_tpb_y = Vector2(r_tpb.x, r_tpb.y)
	_d_tpb_yd = Vector2(r_tpb.z, r_tpb.w)

	var action_arm: bool = _aim_active or _strike_timer > 0.0 or _throw_timer > 0.0
	var fa_f: float = 13.5 if action_arm else 6.4
	var fa_z: float = 0.80 if action_arm else 0.70
	var fa_r: float = 1.40 if action_arm else 1.08
	var t_elf: Vector2 = _pose_tmp_b[J_EL_F] - _pose_tmp_b[J_SH_F]
	var r_elf := _step_sod_v2(t_elf, _d_elf_xp, _d_elf_y, _d_elf_yd, fa_f, fa_z, fa_r, dt)
	_d_elf_xp = t_elf
	_d_elf_y = Vector2(r_elf.x, r_elf.y)
	_d_elf_yd = Vector2(r_elf.z, r_elf.w)

	var t_tpf: Vector2 = _pose_tmp_b[J_TIP_F] - _pose_tmp_b[J_EL_F]
	var r_tpf := _step_sod_v2(t_tpf, _d_tpf_xp, _d_tpf_y, _d_tpf_yd, fa_f, fa_z, fa_r, dt)
	_d_tpf_xp = t_tpf
	_d_tpf_y = Vector2(r_tpf.x, r_tpf.y)
	_d_tpf_yd = Vector2(r_tpf.z, r_tpf.w)

	# 5. Reconstruction finale dans _p
	var live_hip: Vector2 = _d_hip_y
	var live_neck: Vector2 = live_hip + _d_nk_y
	var neck_delta: Vector2 = live_neck - _pose_tmp_b[J_NECK]
	var hip_delta: Vector2 = live_hip - t_hip

	_p[J_HIP] = live_hip
	_p[J_NECK] = live_neck
	_p[J_HEAD] = live_neck + _d_hd_y
	# Colonne sobre et tendue : borne stricte à <= 1.2 px d'arche dorsale vers -facing (zéro dos en banane !)
	var sp_vec: Vector2 = live_neck - live_hip
	var chord_mid: Vector2 = (live_hip + live_neck) * 0.5
	var back_nrm: Vector2 = Vector2(-fs, 0.0)
	if sp_vec.length_squared() > 1.0:
		back_nrm = Vector2(sp_vec.y, -sp_vec.x).normalized()
		if back_nrm.x * fs > 0.0:
			back_nrm = -back_nrm
	var raw_sp: Vector2 = _pose_tmp_b[J_SPINE] + hip_delta * 0.5 + neck_delta * 0.5
	var camber: float = clampf((raw_sp - chord_mid).dot(back_nrm), 0.0, 1.2)
	_p[J_SPINE] = chord_mid + back_nrm * camber

	_p[J_SH_F] = _pose_tmp_b[J_SH_F] + neck_delta
	_p[J_EL_F] = _p[J_SH_F] + _d_elf_y
	_p[J_TIP_F] = _p[J_EL_F] + _d_tpf_y
	if _aim_active:
		_p[J_TIP_F] = _p[J_SH_F] + Vector2(_aim_local_dir.x * fs, _aim_local_dir.y).normalized() * 31.5

	_p[J_SH_B] = _pose_tmp_b[J_SH_B] + neck_delta
	_p[J_EL_B] = _p[J_SH_B] + _d_elb_y
	_p[J_TIP_B] = _p[J_EL_B] + _d_tpb_y

	_p[J_TH_F] = _pose_tmp_b[J_TH_F] + hip_delta
	_p[J_KN_F] = _pose_tmp_b[J_KN_F] + hip_delta * 0.45
	_p[J_FT_F] = _pose_tmp_b[J_FT_F]
	_p[J_TH_B] = _pose_tmp_b[J_TH_B] + hip_delta
	_p[J_KN_B] = _pose_tmp_b[J_KN_B] + hip_delta * 0.45
	_p[J_FT_B] = _pose_tmp_b[J_FT_B]

	if not _airborne:
		_p[J_FT_F].y = minf(_p[J_FT_F].y, _floor_y_f + 0.5)
		_p[J_FT_B].y = minf(_p[J_FT_B].y, _floor_y_b + 0.5)


func _sync_skeleton_and_sprites() -> void:
	if not is_instance_valid(_b_hip):
		return
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_b_hip.position = Vector2(_p[J_HIP].x * fs, _p[J_HIP].y)
	_b_clavicle.position = Vector2((_p[J_NECK].x - _p[J_HIP].x) * fs, _p[J_NECK].y - _p[J_HIP].y)
	_b_head.position = Vector2((_p[J_HEAD].x - _p[J_NECK].x) * fs, _p[J_HEAD].y - _p[J_NECK].y)
	_b_sh_f.position = Vector2((_p[J_SH_F].x - _p[J_NECK].x) * fs, _p[J_SH_F].y - _p[J_NECK].y)
	_b_el_f.position = Vector2((_p[J_EL_F].x - _p[J_SH_F].x) * fs, _p[J_EL_F].y - _p[J_SH_F].y)
	_b_tip_f.position = Vector2((_p[J_TIP_F].x - _p[J_EL_F].x) * fs, _p[J_TIP_F].y - _p[J_EL_F].y)
	_b_sh_b.position = Vector2((_p[J_SH_B].x - _p[J_NECK].x) * fs, _p[J_SH_B].y - _p[J_NECK].y)
	_b_el_b.position = Vector2((_p[J_EL_B].x - _p[J_SH_B].x) * fs, _p[J_EL_B].y - _p[J_SH_B].y)
	_b_tip_b.position = Vector2((_p[J_TIP_B].x - _p[J_EL_B].x) * fs, _p[J_TIP_B].y - _p[J_EL_B].y)
	_b_th_f.position = Vector2((_p[J_TH_F].x - _p[J_HIP].x) * fs, _p[J_TH_F].y - _p[J_HIP].y)
	_b_kn_f.position = Vector2((_p[J_KN_F].x - _p[J_TH_F].x) * fs, _p[J_KN_F].y - _p[J_TH_F].y)
	_b_ft_f.position = Vector2((_p[J_FT_F].x - _p[J_KN_F].x) * fs, _p[J_FT_F].y - _p[J_KN_F].y)
	_b_th_b.position = Vector2((_p[J_TH_B].x - _p[J_HIP].x) * fs, _p[J_TH_B].y - _p[J_HIP].y)
	_b_kn_b.position = Vector2((_p[J_KN_B].x - _p[J_TH_B].x) * fs, _p[J_KN_B].y - _p[J_TH_B].y)
	_b_ft_b.position = Vector2((_p[J_FT_B].x - _p[J_KN_B].x) * fs, _p[J_FT_B].y - _p[J_KN_B].y)

	var ga: float = clampf(ghost_opacity, 0.0, 1.0)
	if is_instance_valid(_halos_canvas):
		var show_h: bool = ga >= 0.45
		if _halos_canvas.visible != show_h:
			_halos_canvas.visible = show_h
		if show_h:
			_halos_canvas.queue_redraw()
	if is_instance_valid(_dots_canvas):
		var show_d: bool = ga > 0.14
		if _dots_canvas.visible != show_d:
			_dots_canvas.visible = show_d
		if show_d:
			_dots_canvas.queue_redraw()


func _draw_additive_halos(canvas: Node2D) -> void:
	if _p.size() != J_COUNT:
		return
	var ga2: float = ghost_opacity * ghost_opacity
	var tex_sz: Vector2 = TEX_GOLD_HALO.get_size()
	for i in range(_halo_scales.size()):
		var sc: float = (0.27 if (i == 1 and _aim_active) else _halo_scales[i])
		var sz: Vector2 = tex_sz * sc
		var c: Color = _halo_colors[i]
		c.a *= ga2
		canvas.draw_texture_rect(TEX_GOLD_HALO, Rect2(_p[int(_HALO_JOINTS[i])] - sz * 0.5, sz), false, c)


func _draw_focal_dots(canvas: Node2D) -> void:
	if _p.size() != J_COUNT:
		return
	var ga: float = clampf(ghost_opacity, 0.0, 1.0)
	var tex_sz: Vector2 = TEX_GOLD_DOT.get_size()
	for i in range(_dot_scales.size()):
		var sz: Vector2 = tex_sz * _dot_scales[i]
		var c: Color = _dot_colors[i]
		c.a *= ga
		canvas.draw_texture_rect(TEX_GOLD_DOT, Rect2(_p[int(_DOT_JOINTS[i])] - sz * 0.5, sz), false, c)


# ------------------------------------------------------------------------------
# API PUBLIQUE
# ------------------------------------------------------------------------------
func set_aim_context(active: bool, local_dir: Vector2, gauge_ratio: float) -> void:
	var was_active: bool = _aim_active
	_aim_active = active
	if local_dir.length_squared() > 0.001:
		_aim_local_dir = local_dir.normalized()
	_aim_ratio = clampf(gauge_ratio, 0.0, 1.0)
	if _aim_active and not was_active and is_instance_valid(_b_hip):
		var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
		_force_restart_state(AnimState.AIM_HOLD, 0.08)
		_p[J_TIP_F] = _p[J_SH_F] + Vector2(_aim_local_dir.x * fs, _aim_local_dir.y).normalized() * 31.5
		_d_tpf_y = _p[J_TIP_F] - _p[J_EL_F]
		_d_tpf_xp = _d_tpf_y
		_sync_skeleton_and_sprites()


func trigger_throw_recoil(_local_aim_dir: Vector2) -> void:
	_throw_dur = _shared_durations[ClipId.THROW]
	_throw_timer = _throw_dur
	_throw_smear_fired = false
	_force_restart_state(AnimState.THROW, 0.05)
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_d_hip_yd += Vector2(fs * 22.0, 8.0)
	_d_nk_yd += Vector2(-fs * 34.0, -6.0)
	_d_hd_yd += Vector2(-fs * 28.0, -8.0)
	_d_sy_yd += 1.2


func trigger_jump_impulse(is_double_jump: bool) -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_land_timer = 0.0
	_land_squash_bias = 0.0
	_d_sy_y = 0.96
	_d_sy_yd = 4.2 if is_double_jump else 3.6
	_d_hip_yd.y -= 72.0 if is_double_jump else 58.0
	_d_hd_yd.y += 20.0
	if is_double_jump:
		_djump_dur = _shared_durations[ClipId.DOUBLE_JUMP]
		_djump_timer = _djump_dur
		_force_restart_state(AnimState.DOUBLE_JUMP, 0.05)
		_spawn_smear(Vector2(-24.0 * fs, -4.0), Vector2(0.0, -22.0), Vector2(24.0 * fs, -4.0), COL_WHITE_FG, 0.09)
	else:
		_force_restart_state(AnimState.JUMP_RISE, 0.06)
		_spawn_smear(Vector2(-9.0 * fs, 2.0), Vector2(5.0 * fs, -26.0), Vector2(12.0 * fs, -48.0), Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, 0.88), 0.085)


func trigger_landing_compression(impact_speed: float) -> void:
	var strength: float = clampf(impact_speed / 820.0, 0.35, 1.0)
	# Squash global maîtrisé (-10 % à -12 %), absorbé par la flexion des genoux et le bassin (jamais le dos !)
	_land_squash_bias = 0.068 * strength
	_d_sy_yd -= lerpf(2.0, 4.2, strength)
	_d_hip_yd.y += lerpf(55.0, 125.0, strength)
	_d_nk_yd.y += lerpf(12.0, 26.0, strength)
	_d_hd_yd.y += lerpf(14.0, 30.0, strength)
	_land_dur = _shared_durations[ClipId.LAND]
	_land_timer = _land_dur
	_force_restart_state(AnimState.LAND, 0.06)
	_landing_rings.append({
		"x": 0.0, "age": 0.0, "dur": 0.36,
		"max_rx": lerpf(18.0, 42.0, strength),
	})
	if _landing_rings.size() > 3:
		_landing_rings.remove_at(0)


func trigger_dodge_fx() -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_dodge_dur = _shared_durations[ClipId.DODGE]
	_dodge_timer = _dodge_dur
	_force_restart_state(AnimState.DODGE, 0.05)
	_d_sy_yd -= 1.8
	_d_hip_yd.x += fs * 52.0
	_spawn_smear(Vector2(-38.0 * fs, -30.0), Vector2(-10.0 * fs, -40.0), Vector2(20.0 * fs, -28.0), COL_WHITE_FG, 0.09)


func trigger_strike_fx(is_parry: bool, combo_idx: int) -> void:
	_strike_is_parry = is_parry
	_strike_combo_idx = combo_idx
	var cid: int = ClipId.PARRY if is_parry else ClipId.STRIKE
	_strike_dur = _shared_durations[cid]
	_strike_timer = _strike_dur
	_strike_smear_fired = false
	_strike_fx_dur = 0.16 if is_parry else 0.12
	_strike_fx_timer = _strike_fx_dur
	_force_restart_state(AnimState.PARRY if is_parry else AnimState.STRIKE, 0.05)
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_d_hip_yd += Vector2(fs * (40.0 if is_parry else 58.0), 12.0)
	_d_nk_yd.x += fs * 32.0
	_d_sy_yd -= 1.2


func _emit_dynamic_arm_smear(tip_prev: Vector2, tip_cur: Vector2, col: Color, dur: float, wide: bool) -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	var p0: Vector2 = tip_prev
	var p1: Vector2 = tip_cur + Vector2(fs * 12.0, -4.0 if _strike_combo_idx == 2 else 2.0)
	if (tip_cur - tip_prev).length() < 16.0:
		p0 = _p[J_SH_F] + Vector2(fs * 8.0, -18.0 if (_strike_combo_idx % 2 == 1) else 16.0)
	var mid: Vector2 = (p0 + p1) * 0.5
	var nrm := Vector2(-(p1.y - p0.y), p1.x - p0.x)
	if nrm.length_squared() > 1.0:
		nrm = nrm.normalized() * fs
	else:
		nrm = Vector2(fs, -0.4).normalized()
	var ctrl: Vector2 = mid + nrm * (26.0 if wide else 18.0) + Vector2(fs * 18.0, 0.0)
	_spawn_smear(p0, ctrl, p1, col, dur)
	if wide:
		_spawn_smear(p0 + Vector2(-fs * 7.0, 4.0), ctrl + Vector2(-fs * 5.0, 2.0), p1 + Vector2(-fs * 4.0, -4.0), COL_GOLD, dur * 0.90)


func _spawn_smear(p0: Vector2, ctrl: Vector2, p1: Vector2, col: Color, dur: float = 0.09) -> void:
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
	return to_global(_p[J_TIP_F]) if _p.size() == J_COUNT else global_position


func get_front_foot_global_position() -> Vector2:
	return to_global(_p[J_FT_F]) if _p.size() == J_COUNT else global_position


func get_back_foot_global_position() -> Vector2:
	return to_global(_p[J_FT_B]) if _p.size() == J_COUNT else global_position


func set_simulation_world_pos_override(active: bool, wpos: Vector2) -> void:
	_use_override_world_pos = active
	_override_world_pos = wpos


func copy_visual_state_from(src: AstrolabeHeroRig, opacity: float = 1.0, keep_shadows: bool = true) -> void:
	facing_sign = src.facing_sign
	ghost_opacity = opacity
	suppress_echoes = not keep_shadows
	_invuln_tint = Color.WHITE
	_airborne = src._airborne
	_aim_active = src._aim_active
	_aim_local_dir = src._aim_local_dir
	_aim_ratio = src._aim_ratio
	_head_ring_inner = src._head_ring_inner
	_head_ring_outer = src._head_ring_outer
	_head_tighten = src._head_tighten
	_strike_fx_timer = src._strike_fx_timer
	_strike_fx_dur = src._strike_fx_dur
	_strike_is_parry = src._strike_is_parry
	_strike_combo_idx = src._strike_combo_idx
	_shadow_ttl = src._shadow_ttl
	_shadow_alpha = src._shadow_alpha
	_trail_clock = src._trail_clock
	_trail_head = src._trail_head
	_trail_count = src._trail_count
	_copy_vec_pose(src._p, _p)
	var src_world: Vector2 = src._override_world_pos if src._use_override_world_pos else src.global_position
	var delta_origin: Vector2 = global_position - src_world
	for s in range(TRAIL_SLOTS):
		_trail_times[s] = src._trail_times[s]
		_trail_origins[s] = src._trail_origins[s] + delta_origin
		var base: int = s * J_COUNT
		for j in range(J_COUNT):
			_trail_poses[base + j] = src._trail_poses[base + j]
	for i in range(mini(_smear_pool.size(), src._smear_pool.size())):
		var dst_sm: Dictionary = _smear_pool[i]
		var src_sm: Dictionary = src._smear_pool[i]
		for k in src_sm:
			dst_sm[k] = src_sm[k]
	_landing_rings.clear()
	_sync_skeleton_and_sprites()
	queue_redraw()


func get_head_global_position() -> Vector2:
	return to_global(_p[J_HEAD]) if _p.size() == J_COUNT else global_position + Vector2(0.0, -77.0)


func clear_motion_trail() -> void:
	_trail_head = 0
	_trail_count = 0
	_trail_last_push_t = -1.0


func get_rig_health_snapshot() -> Dictionary:
	var has_nan := false
	for i in range(J_COUNT):
		if not _p[i].is_finite():
			has_nan = true
			break
	var lowest_y: float = maxf(_p[J_FT_F].y, _p[J_FT_B].y)
	var visual_h: float = (lowest_y - _p[J_HEAD].y) + 10.5
	return {
		"clips_loaded": _shared_clip_total,
		"expected_clips": ClipId.COUNT,
		"has_nan": has_nan,
		"visual_height_px": visual_h,
		"foot_sep_px": absf(_p[J_FT_F].x - _p[J_FT_B].x),
		"squash_sy": _d_sy_y,
		"shadow_alpha": _shadow_alpha,
		"trail_count": _trail_count,
		"state": _state,
	}


# ------------------------------------------------------------------------------
# RENDU GÉOMÉTRIQUE NET (DEMI-MEMBRES TENDUS + OMBRES TEMPORELLES INTERPOLÉES)
# ------------------------------------------------------------------------------
func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _eval_quad(p0: Vector2, c: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return (u * u) * p0 + (2.0 * u * t) * c + (t * t) * p1


func _append_quad_dashed(pts: PackedVector2Array, cols: PackedColorArray, p0: Vector2, ctrl: Vector2, p1: Vector2, pat_idx: int, c: Color, segs_long: int = 1) -> void:
	var spans: Array = DASH_PATTERNS[pat_idx % 4]
	for sp in spans:
		var t0: float = float(sp[0])
		var t1: float = float(sp[1])
		var segs: int = segs_long if (t1 - t0) > 0.40 else 1
		var prev := _eval_quad(p0, ctrl, p1, t0)
		for s in range(1, segs + 1):
			var t: float = lerpf(t0, t1, float(s) / float(segs))
			var cur := _eval_quad(p0, ctrl, p1, t)
			_push_seg(pts, cols, prev, cur, c)
			prev = cur


func _append_half_limb(p0: Vector2, p1: Vector2, _bow_sign: float, col: Color, is_fg: bool, pat_idx: int) -> void:
	## Demi-membre géométrique net et tendu (droit, tirets variés 1 long + 1 court, zéro courbe nouille, zéro sqrt).
	if p0.distance_squared_to(p1) < 2.5:
		return
	var spans: Array = DASH_PATTERNS[pat_idx % 4]
	if is_fg:
		for sp in spans:
			_fg_pts.append(p0.lerp(p1, float(sp[0])))
			_fg_pts.append(p0.lerp(p1, float(sp[1])))
			_fg_col.append(col)
	else:
		for sp in spans:
			_bg_pts.append(p0.lerp(p1, float(sp[0])))
			_bg_pts.append(p0.lerp(p1, float(sp[1])))
			_bg_col.append(col)


func _append_elliptical_arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	var prev := center + Vector2(cos(a0) * rx * ct - sin(a0) * ry * st, cos(a0) * rx * st + sin(a0) * ry * ct)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		var cur := center + Vector2(lx * ct - ly * st, lx * st + ly * ct)
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _append_interior_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, alpha_mult: float) -> void:
	## Micro-arc d'angle géométrique ultra-fin strictement tangent à l'angle intérieur du pli (zéro « cils »).
	var d_in: Vector2 = p_prev - p_joint
	var d_out: Vector2 = p_next - p_joint
	if d_in.length_squared() < 9.0 or d_out.length_squared() < 9.0:
		return
	var v_in: Vector2 = d_in.normalized()
	var v_out: Vector2 = d_out.normalized()
	var inner_ang: float = acos(clampf(v_in.dot(v_out), -1.0, 1.0))
	var bend: float = clampf((PI - inner_ang) / (PI * 0.72), 0.0, 1.0)
	if bend < 0.16:
		return
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.24 + 0.44 * bend) * alpha_mult)
	_append_elliptical_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, a0 + signf(diff) * 0.16, a0 + diff * 0.84, 5, col)


func _sample_trail_at(t_query: float, cur_world: Vector2) -> bool:
	## Interpole continûment (origin, pose) à l'instant t_query dans le ring-buffer horodaté (0 effet stroboscopique).
	if _trail_count < 1:
		return false
	var newest_slot: int = (_trail_head - 1 + TRAIL_SLOTS) % TRAIL_SLOTS
	var newest_t: float = _trail_times[newest_slot]

	var inv_rot: float = -global_rotation
	var has_rot: bool = absf(inv_rot) > 0.001

	# Cas 1 : entre le dernier snapshot et la pose live actuelle (_trail_clock)
	if t_query >= newest_t:
		var span: float = maxf(0.0001, _trail_clock - newest_t)
		var f: float = clampf((t_query - newest_t) / span, 0.0, 1.0)
		var off0: Vector2 = _trail_origins[newest_slot] - cur_world
		if has_rot:
			off0 = off0.rotated(inv_rot)
		var b0: int = newest_slot * J_COUNT
		for j in range(J_COUNT):
			_pose_interp[j] = (_trail_poses[b0 + j] + off0).lerp(_p[j], f)
		return true

	# Cas 2 : parcours chronologique décroissant sur les _trail_count snapshots stockés
	var s_hi: int = newest_slot
	var t_hi: float = newest_t
	for step in range(1, _trail_count):
		var s_lo: int = (_trail_head - 1 - step + TRAIL_SLOTS * 2) % TRAIL_SLOTS
		var t_lo: float = _trail_times[s_lo]
		if t_query >= t_lo:
			var span: float = maxf(0.0001, t_hi - t_lo)
			var f: float = clampf((t_query - t_lo) / span, 0.0, 1.0)
			var off_lo: Vector2 = _trail_origins[s_lo] - cur_world
			var off_hi: Vector2 = _trail_origins[s_hi] - cur_world
			if has_rot:
				off_lo = off_lo.rotated(inv_rot)
				off_hi = off_hi.rotated(inv_rot)
			var b_lo: int = s_lo * J_COUNT
			var b_hi: int = s_hi * J_COUNT
			for j in range(J_COUNT):
				_pose_interp[j] = (_trail_poses[b_lo + j] + off_lo).lerp(_trail_poses[b_hi + j] + off_hi, f)
			return true
		s_hi = s_lo
		t_hi = t_lo

	# Cas 3 : antérieur au plus ancien snapshot -> clamp propre sur s_hi
	var off_old: Vector2 = _trail_origins[s_hi] - cur_world
	if has_rot:
		off_old = off_old.rotated(inv_rot)
	var b_old: int = s_hi * J_COUNT
	for j in range(J_COUNT):
		_pose_interp[j] = _trail_poses[b_old + j] + off_old
	return true


func _push_sh(_use_aa: bool, a: Vector2, b: Vector2, c: Color) -> void:
	_thin_pts.append(a)
	_thin_pts.append(b)
	_thin_col.append(c)


func _append_silky_shadows(cur_world: Vector2, ga: float, sc: float) -> void:
	## 3 micro-tranches interpolées en temps réel, fondu `(1 - u)^2.5` en opacité ET amincissement optique (1.10 -> 0.35 px).
	## Squelette simplifié uniquement (#3B4F6E) batché en GL_LINES natif (zéro surcoût ImmediateMesh, zéro point doré/arc/cardinal).
	if suppress_echoes or _shadow_alpha < 0.008 or _shadow_ttl < 0.010 or _trail_count < 2:
		return
	for si in range(2, -1, -1):
		var u: float = float(SHADOW_SLICE_U[si])
		var decay: float = pow(1.0 - u, 2.5)
		var width_fade: float = float(SHADOW_SLICE_W[si]) / 1.10
		var a_max: float = _shadow_alpha * decay * width_fade * ga
		if a_max < 0.005:
			continue
		var t_q: float = _trail_clock - _shadow_ttl * u
		if not _sample_trail_at(t_q, cur_world):
			continue
		var disp: float = (
			_pose_interp[J_HEAD].distance_to(_p[J_HEAD])
			+ _pose_interp[J_TIP_F].distance_to(_p[J_TIP_F])
			+ _pose_interp[J_FT_F].distance_to(_p[J_FT_F])
		) * 0.3333
		if disp < 1.8:
			continue
		var a: float = a_max * smoothstep(1.8, 7.5, disp)
		if a < 0.005:
			continue
		var c_fg := Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, a)
		var c_bg := Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, a * 0.65)
		var c_hd := Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, a * 0.78)
		_push_sh(false, _pose_interp[J_SH_B], _pose_interp[J_EL_B], c_bg)
		_push_sh(false, _pose_interp[J_EL_B], _pose_interp[J_TIP_B], c_bg)
		_push_sh(false, _pose_interp[J_TH_B], _pose_interp[J_KN_B], c_bg)
		_push_sh(false, _pose_interp[J_KN_B], _pose_interp[J_FT_B], c_bg)
		_push_sh(false, _pose_interp[J_HIP], _pose_interp[J_NECK], c_fg)
		_push_sh(false, _pose_interp[J_TH_F], _pose_interp[J_KN_F], c_fg)
		_push_sh(false, _pose_interp[J_KN_F], _pose_interp[J_FT_F], c_fg)
		_push_sh(false, _pose_interp[J_SH_F], _pose_interp[J_EL_F], c_fg)
		_push_sh(false, _pose_interp[J_EL_F], _pose_interp[J_TIP_F], c_fg)
		var hc: Vector2 = _pose_interp[J_HEAD]
		var r_x: float = 10.0 * sc
		var r_y: float = 9.8 * sc
		var prev := hc + Vector2(r_x, 0.0)
		for k in range(1, 9):
			var ang: float = TAU * float(k) / 8.0
			var cur := hc + Vector2(cos(ang) * r_x, sin(ang) * r_y)
			_push_sh(false, prev, cur, c_hd)
			prev = cur


func _draw() -> void:
	if _p.size() != J_COUNT:
		return

	_thin_pts.clear()
	_thin_col.clear()
	_bg_pts.clear()
	_bg_col.clear()
	_mid_pts.clear()
	_mid_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	_opt_pts.clear()
	_opt_col.clear()

	var ga: float = clampf(ghost_opacity, 0.0, 1.0)
	var tint := Color(_invuln_tint.r, _invuln_tint.g, _invuln_tint.b, _invuln_tint.a * ga)
	var w_fg := COL_WHITE_FG * tint
	var w_bg := COL_WHITE_BG * tint
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	var sc: float = 1.0 - _head_tighten * 0.06
	var cur_world: Vector2 = _override_world_pos if _use_override_world_pos else global_position

	# 0. Ondes d'appui & parabole discrète de saut
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(5.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.22
		var c := Vector2(float(ring["x"]), _floor_y_f)
		var a: float = (1.0 - u) * 0.74 * ga
		_append_elliptical_arc(_thin_pts, _thin_col, c, rx, ry, 0.0, 0.0, TAU, 12, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a * 0.68))
		_append_elliptical_arc(_mid_pts, _mid_col, c, rx * 0.62, ry * 0.62, 0.0, 0.0, TAU, 10, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, a * 0.82))

	if (_airborne or _showcase_parabola) and ga >= 0.85:
		var vx: float = clampf(_local_vel.x * 0.07, -26.0, 32.0) * fs
		var vy: float = clampf(_local_vel.y * 0.025, -12.0, 12.0)
		var p0 := Vector2(-28.0 * fs - vx * 0.35, _p[J_HIP].y + 52.0 - vy * 0.4)
		var ctrl := Vector2(0.0, _p[J_HIP].y + 30.0)
		var p1 := Vector2(30.0 * fs + vx * 0.35, _p[J_HIP].y + 45.0 + vy * 0.4)
		for i in range(8):
			var u0: float = float(i) / 8.0
			var u1: float = (float(i) + 0.44) / 8.0
			var env: float = sin(clampf((u0 + u1) * 0.5, 0.0, 1.0) * PI)
			_push_seg(_thin_pts, _thin_col, _eval_quad(p0, ctrl, p1, u0), _eval_quad(p0, ctrl, p1, u1), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.46 * ga))

	# 1. Ombres cinétiques ultra-courtes et interpolées en temps réel (#3B4F6E) — 0 % en Idle/Walk !
	_append_silky_shadows(cur_world, ga, sc)

	# 2. Smear arcs brefs (0.09 s) sur saut / esquive / frappe / parade / lancer
	for sm in _smear_pool:
		if not bool(sm["active"]):
			continue
		var su: float = clampf(float(sm["age"]) / float(sm["dur"]), 0.0, 1.0)
		var fade: float = (1.0 - su * su) * ga
		var sc_col: Color = sm["col"]
		var c1 := Color(sc_col.r, sc_col.g, sc_col.b, sc_col.a * fade * 0.92)
		var c2 := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.68)
		var sp0: Vector2 = sm["p0"]
		var sctrl: Vector2 = sm["ctrl"]
		var sp1: Vector2 = sm["p1"]
		var t_a: float = su * 0.38
		var t_b: float = minf(1.0, 0.48 + su * 0.62)
		var prev_a: Vector2 = _eval_quad(sp0, sctrl, sp1, t_a)
		for k in range(1, 8):
			var tk: float = lerpf(t_a, t_b, float(k) / 7.0)
			var cur_a: Vector2 = _eval_quad(sp0, sctrl, sp1, tk)
			_push_seg(_opt_pts, _opt_col, prev_a, cur_a, c1)
			_push_seg(_thin_pts, _thin_col, prev_a + Vector2(-2.2 * fs, 1.6), cur_a + Vector2(-2.2 * fs, 1.6), c2)
			prev_a = cur_a

	# 3. Demi-membres ARRIÈRE (~55 % contraste, plus fins, tirets variés nets)
	_append_half_limb(_p[J_SH_B], _p[J_EL_B], 1.0, w_bg, false, 1)
	_append_half_limb(_p[J_EL_B], _p[J_TIP_B], 1.0, w_bg, false, 2)
	_append_half_limb(_p[J_TH_B], _p[J_KN_B], 1.0, w_bg, false, 3)
	_append_half_limb(_p[J_KN_B], _p[J_FT_B], 1.0, w_bg, false, 0)
	_append_interior_joint_arc(_p[J_SH_B], _p[J_EL_B], _p[J_TIP_B], 4.0, 0.38 * ga)
	_append_interior_joint_arc(_p[J_TH_B], _p[J_KN_B], _p[J_FT_B], 4.4, 0.40 * ga)

	# 4. Colonne vertébrale sobre et tendue (cambrure dorsale <= 1.2 px) + clavicule dorée fine
	_append_quad_dashed(_fg_pts, _fg_col, _p[J_HIP], _p[J_SPINE], _p[J_NECK], 0, w_fg, 2)
	var clav_c := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, 0.68 * ga)
	_push_seg(_thin_pts, _thin_col, _p[J_SH_B], _p[J_NECK] + Vector2(0.0, -1.2), clav_c)
	_push_seg(_thin_pts, _thin_col, _p[J_NECK] + Vector2(0.0, -1.2), _p[J_SH_F], clav_c)

	# 5. Demi-membres AVANT (100 % blanc craie pur, tirets variés nets)
	_append_half_limb(_p[J_TH_F], _p[J_KN_F], -1.0, w_fg, true, 0)
	_append_half_limb(_p[J_KN_F], _p[J_FT_F], -1.0, w_fg, true, 1)
	_append_half_limb(_p[J_SH_F], _p[J_EL_F], -1.0, w_fg, true, 2)
	_append_half_limb(_p[J_EL_F], _p[J_TIP_F], -1.0, w_fg, true, 3)

	_append_interior_joint_arc(_p[J_NECK], _p[J_HIP], _p[J_KN_F], 5.4, 0.72 * ga)
	_append_interior_joint_arc(_p[J_TH_F], _p[J_KN_F], _p[J_FT_F], 4.8, 0.76 * ga)
	_append_interior_joint_arc(_p[J_SH_F], _p[J_EL_F], _p[J_TIP_F], 4.4, 0.72 * ga)

	# 6. Tête Astrolabe (2 anneaux brisés nets + 4 traits cardinaux + point doré central)
	var hc: Vector2 = _p[J_HEAD]
	draw_circle(hc, 8.0 * sc, Color(COL_VOID_INNER.r, COL_VOID_INNER.g, COL_VOID_INNER.b, COL_VOID_INNER.a * ga))

	var sp_vec: Vector2 = _p[J_NECK] - _p[J_HIP]
	var sp_ang: float = atan2(sp_vec.x, -sp_vec.y) if sp_vec.length_squared() > 1.0 else 0.0
	var tilt_a: float = clampf(sp_ang * 0.36 + (_aim_local_dir.y * 0.25 if _aim_active else 0.0), -0.28, 0.28)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, 6.8 * sc, 7.0 * sc, tilt_a, _head_ring_inner + 0.42, _head_ring_inner + 2.28, 6, w_fg)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, 6.8 * sc, 7.0 * sc, tilt_a, _head_ring_inner + 3.58, _head_ring_inner + 5.22, 6, w_fg)

	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.94 * ga)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, 10.2 * sc, 9.9 * sc, -tilt_a * 0.5, _head_ring_outer - 0.65, _head_ring_outer + 0.95, 5, g_col)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, 10.2 * sc, 9.9 * sc, -tilt_a * 0.5, _head_ring_outer + 1.70, _head_ring_outer + 3.30, 5, g_col)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 10.2 * sc, 9.9 * sc, -tilt_a * 0.5, _head_ring_outer + 4.05, _head_ring_outer + 5.10, 4, g_col)

	for i in range(4):
		var ca: float = float(CARDINAL_ANGLES[i]) + tilt_a * 0.65
		var cd := Vector2(cos(ca), sin(ca))
		_push_seg(_thin_pts, _thin_col, hc + cd * (8.2 * sc), hc + cd * (12.6 * sc), g_col if (i % 2 == 0) else w_fg)

	# 6b. Astrolabe-boussole diégétique (activée uniquement en monde ouvert Atlas, 0 coût en Labo_Slice02)
	if compass_enabled and ga >= 0.50:
		var c_ang: float = compass_angle_world - global_rotation
		var c_dir := Vector2(cos(c_ang), sin(c_ang))
		var c_perp := Vector2(-c_dir.y, c_dir.x)
		var cc := Color(compass_color.r, compass_color.g, compass_color.b, 0.96 * ga)
		var tip := hc + c_dir * (17.2 * sc)
		var base_l := hc + c_dir * (12.8 * sc) - c_perp * (2.6 * sc)
		var base_r := hc + c_dir * (12.8 * sc) + c_perp * (2.6 * sc)
		_push_seg(_mid_pts, _mid_col, base_l, tip, cc)
		_push_seg(_mid_pts, _mid_col, base_r, tip, cc)

	# 7. Arc géométrique de Frappe / Parade
	if _strike_fx_timer > 0.0:
		var u: float = 1.0 - clampf(_strike_fx_timer / maxf(_strike_fx_dur, 0.01), 0.0, 1.0)
		var alpha: float = sin(clampf(1.0 - u, 0.0, 1.0) * PI * 0.5) * ga
		var arc_c: Vector2 = _p[J_TIP_F] - Vector2(12.0 * fs, 0.0)
		var r_out: float = 40.0 if _strike_is_parry else (36.0 if _strike_combo_idx == 3 else 30.0)
		var base_dir_a: float = 0.0 if fs > 0.0 else PI
		var a0: float = base_dir_a - (1.42 if _strike_is_parry else 1.04)
		var a1: float = base_dir_a + (1.42 if _strike_is_parry else 0.76)
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha * 0.94)
		var wc := Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, alpha * 0.92)
		_append_elliptical_arc(_opt_pts, _opt_col, arc_c, r_out, r_out, 0.0, a0, a1, 12, gc)
		_append_elliptical_arc(_fg_pts, _fg_col, arc_c, r_out - 5.2, r_out - 5.2, 0.0, a0 + 0.16, a1 - 0.16, 10, wc)

	# 8. Visée Tactique (jauge autour du point doré avant + rayon de visée doré)
	if _aim_active and ga >= 0.60:
		var dir := Vector2(_aim_local_dir.x * fs, _aim_local_dir.y).normalized()
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92 * ga)
		var rem: float = maxf(0.03, 1.0 - _aim_ratio)
		_append_elliptical_arc(_mid_pts, _mid_col, _p[J_TIP_F], 7.5, 7.5, 0.0, -PI * 0.5, -PI * 0.5 + TAU * rem, 14, gc)
		var d_cur: float = 40.0
		var ray_len: float = 420.0
		while d_cur < ray_len:
			var d_end: float = minf(ray_len, d_cur + 11.0)
			var fade: float = 1.0 - (d_cur / ray_len) * 0.78
			_push_seg(_mid_pts, _mid_col, _p[J_TIP_F] + dir * d_cur, _p[J_TIP_F] + dir * d_end, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.85 * fade * ga))
			d_cur += 19.0

	if _thin_pts.size() >= 2:
		draw_multiline_colors(_thin_pts, _thin_col, 1.0, false)
	_vbatch.begin()
	_vbatch.add_lines(_bg_pts, _bg_col, 1.38, 0.88)
	_vbatch.add_lines(_mid_pts, _mid_col, 1.55, 0.90)
	_vbatch.add_lines(_fg_pts, _fg_col, 2.05, 0.90)
	_vbatch.add_lines(_opt_pts, _opt_col, 2.55, 0.95)
	_vbatch.end_and_draw(self)
