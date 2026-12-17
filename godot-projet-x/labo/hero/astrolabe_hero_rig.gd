class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe (~88 px) — Architecture Finale de Fluidité 2D :
##   1. Vraie Motion Capture projetée en 2D (`res://labo/hero/hero_motion_clips.json`, 51 Ko, 13 clips CMU).
##   2. Membres en courbe de Bézier quadratique continue à épaisseur calligraphique variable + 1 coupure nette.
##   3. Écho temporel cinétique `#5C7394` sur ring-buffer pré-alloué (2–3 frames & 4 frames de retard en espace monde).
##   4. Dynamique du 2nd ordre (*t3ssel8r*) : `y'' = (x + k3*x' - y - k1*y') / k2` avec overlapping action
##      (bassin f=7.0, bras libre f=5.5, tête Astrolabe f=4.8), squash (-18 %) / stretch (+16 %) et smear arcs.
##   5. Zéro allocation heap par frame, zéro trigonométrie lourde, 100 % compatible `Slice02VectorBatch`.

signal foot_planted(foot_world_pos: Vector2, speed_ratio: float)

const CLIPS_JSON_PATH := "res://labo/hero/hero_motion_clips.json"
const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")

const COL_WHITE_FG := Color(0.97, 0.985, 1.00, 0.99)
const COL_WHITE_BG := Color(0.68, 0.77, 0.90, 0.70)
const COL_ECHO_A := Color(0.395, 0.505, 0.665, 0.74)   # #5C7394 rehaussé (2–3 frames retard)
const COL_ECHO_B := Color(0.275, 0.375, 0.525, 0.42)   # #3E5578 (4 frames retard, haute vitesse)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)      # #F2D29B
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.56)
const COL_VOID_INNER := Color(0.012, 0.016, 0.031, 0.96) # #030408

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
const ECHO_SLOTS := 6
const ECHO_STEP_DT := 1.0 / 60.0

# Cache statique partagé entre toutes les instances (0 re-parse JSON sur clones chronophoto)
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
var _p := PackedVector2Array() # Positions finales en espace local rig (+X droite, +Y bas)

# État de lecture & machine à crossfade (0.08–0.12 s)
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
# 1. Bassin (f=7.0, z=0.75, r=1.2)
var _d_hip_xp := Vector2.ZERO
var _d_hip_y := Vector2.ZERO
var _d_hip_yd := Vector2.ZERO
# 2. Colonne / Nuque (f=6.2, z=0.70, r=1.1)
var _d_nk_xp := Vector2.ZERO
var _d_nk_y := Vector2.ZERO
var _d_nk_yd := Vector2.ZERO
# 3. Tête Astrolabe (f=4.8, z=0.62, r=0.8) — retard souple & micro-overshoot
var _d_hd_xp := Vector2.ZERO
var _d_hd_y := Vector2.ZERO
var _d_hd_yd := Vector2.ZERO
# 4. Bras arrière / libre (f=5.5, z=0.68, r=1.1) — overlapping action
var _d_elb_xp := Vector2.ZERO
var _d_elb_y := Vector2.ZERO
var _d_elb_yd := Vector2.ZERO
var _d_tpb_xp := Vector2.ZERO
var _d_tpb_y := Vector2.ZERO
var _d_tpb_yd := Vector2.ZERO
# 5. Bras avant (f=6.4 en locomotion, f=13.5 en frappe/parade/visée/lancer)
var _d_elf_xp := Vector2.ZERO
var _d_elf_y := Vector2.ZERO
var _d_elf_yd := Vector2.ZERO
var _d_tpf_xp := Vector2.ZERO
var _d_tpf_y := Vector2.ZERO
var _d_tpf_yd := Vector2.ZERO
# 6. Squash & Stretch vertical sy (f=8.0, z=0.52, r=1.0) + impulsion atterrissage / saut
var _d_sy_xp: float = 1.0
var _d_sy_y: float = 1.0
var _d_sy_yd: float = 0.0
var _land_squash_bias: float = 0.0
# 7. Inclinaison d'élan (Line of Action subtile sur sprint/accélération)
var _lean_rad: float = 0.0
var _lean_vel: float = 0.0

var _prev_tip_f_local := Vector2.ZERO
var _head_ring_inner: float = 0.0
var _head_ring_outer: float = 0.0
var _head_tighten: float = 0.0
var _just_flipped: bool = false

# Ring-buffer pré-alloué des échos temporels cinétiques `#5C7394` (espace monde -> local au dessin)
var _echo_origins := PackedVector2Array()
var _echo_poses := PackedVector2Array()
var _echo_ring_in := PackedFloat32Array()
var _echo_ring_out := PackedFloat32Array()
var _echo_head: int = 0
var _echo_filled: int = 0
var _echo_accum: float = 0.0
var _echo_override_world_pos := Vector2.ZERO
var _use_override_world_pos: bool = false

# Pool d'effets calligraphiques (smear arcs 0.09 s + ondes d'atterrissage)
var _smear_pool: Array[Dictionary] = []
var _smear_cursor: int = 0
var _landing_rings: Array[Dictionary] = []
var _showcase_parabola: bool = false

# Mode chronophotographie / fantôme (pour 01_hero_motion_arcs.png)
var ghost_opacity: float = 1.0
var suppress_echoes: bool = false

var _halos: Dictionary = {}
var _dots: Dictionary = {}
var _halo_base_alpha: Dictionary = {}
var _dot_base_alpha: Dictionary = {}

# Buffers pré-alloués pour Slice02VectorBatch (intact, épaisseur calligraphique variable)
var _vbatch = VEC_BATCH_SCRIPT.new()
var _echo_pts := PackedVector2Array()
var _echo_col := PackedColorArray()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _taper_pts := PackedVector2Array()
var _taper_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _thick_pts := PackedVector2Array()
var _thick_col := PackedColorArray()


func _ready() -> void:
	_ensure_clips_loaded()
	_pose_tmp_a.resize(J_COUNT)
	_pose_tmp_b.resize(J_COUNT)
	_pose_loco.resize(J_COUNT)
	_pose_target.resize(J_COUNT)
	_pose_prev_snap.resize(J_COUNT)
	_pose_blend.resize(J_COUNT)
	_p.resize(J_COUNT)

	_echo_origins.resize(ECHO_SLOTS)
	_echo_poses.resize(ECHO_SLOTS * J_COUNT)
	_echo_ring_in.resize(ECHO_SLOTS)
	_echo_ring_out.resize(ECHO_SLOTS)

	for _i in range(6):
		_smear_pool.append({
			"active": false, "age": 0.0, "dur": 0.09,
			"p0": Vector2.ZERO, "ctrl": Vector2.ZERO, "p1": Vector2.ZERO,
			"col": COL_WHITE_FG, "width_boost": false,
		})

	_build_sprites()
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

	# Pose de secours minimale si JSON absent (ne devrait jamais arriver)
	var fallback := PackedVector2Array([
		Vector2(0, -45), Vector2(-1.5, -56), Vector2(0.5, -67), Vector2(0.5, -77),
		Vector2(2, -65), Vector2(-2, -48), Vector2(3, -34),
		Vector2(-2, -65), Vector2(-4, -48), Vector2(-1, -35),
		Vector2(2, -44), Vector2(4, -22), Vector2(6, 0),
		Vector2(-2, -44), Vector2(-3, -22), Vector2(-6, 0),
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

	var halo_specs := {
		"head": [0.34, Color(1.0, 0.92, 0.74, 0.44)],
		"tip_f": [0.22, Color(1.0, 0.90, 0.68, 0.78)],
		"tip_b": [0.16, Color(1.0, 0.88, 0.65, 0.44)],
		"ft_f": [0.22, Color(1.0, 0.90, 0.68, 0.78)],
		"ft_b": [0.16, Color(1.0, 0.88, 0.65, 0.44)],
		"hip": [0.085, Color(1.0, 0.88, 0.65, 0.16)],
	}
	for key in halo_specs:
		var sp: Array = halo_specs[key]
		var spr := Sprite2D.new()
		spr.texture = TEX_GOLD_HALO
		spr.material = add_mat
		var sc: float = float(sp[0])
		spr.scale = Vector2(sc, sc)
		var c: Color = sp[1]
		spr.modulate = c
		halo_root.add_child(spr)
		_halos[key] = spr
		_halo_base_alpha[key] = c.a

	# 4 extrémités dorées lumineuses + tête ; joints intermédiaires très discrets (zéro effet charnière)
	var dot_specs := {
		"head": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_f": [0.23, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_b": [0.18, Color(1.0, 0.96, 0.88, 0.78)],
		"ft_f": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"ft_b": [0.18, Color(1.0, 0.96, 0.88, 0.78)],
		"hip": [0.095, Color(1.0, 0.95, 0.84, 0.52)],
		"kn_f": [0.085, Color(1.0, 0.95, 0.84, 0.46)],
		"kn_b": [0.070, Color(1.0, 0.92, 0.80, 0.30)],
		"el_f": [0.080, Color(1.0, 0.95, 0.84, 0.44)],
		"el_b": [0.066, Color(1.0, 0.92, 0.80, 0.28)],
		"clav": [0.085, Color(1.0, 0.95, 0.84, 0.50)],
	}
	for key in dot_specs:
		var sp: Array = dot_specs[key]
		var spr := Sprite2D.new()
		spr.texture = TEX_GOLD_DOT
		var sc: float = float(sp[0])
		spr.scale = Vector2(sc, sc)
		var c: Color = sp[1]
		spr.modulate = c
		dot_root.add_child(spr)
		_dots[key] = spr
		_dot_base_alpha[key] = c.a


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
	_use_override_world_pos = false

	_sample_clip(ClipId.IDLE, 0.0, _pose_target)
	_copy_vec_pose(_pose_target, _pose_blend)
	_copy_vec_pose(_pose_target, _pose_prev_snap)
	_snap_pose_and_dynamics_to_current()
	_clear_echoes()
	for sm in _smear_pool:
		sm["active"] = false
	_landing_rings.clear()
	_sync_skeleton_and_sprites()


func _clear_echoes() -> void:
	_echo_head = 0
	_echo_filled = 0
	_echo_accum = 0.0
	_push_echo_snapshot(global_position)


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


func _push_echo_snapshot(origin_world: Vector2) -> void:
	var slot: int = _echo_head
	_echo_origins[slot] = origin_world
	var base: int = slot * J_COUNT
	for i in range(J_COUNT):
		_echo_poses[base + i] = _p[i]
	_echo_ring_in[slot] = _head_ring_inner
	_echo_ring_out[slot] = _head_ring_outer
	_echo_head = (_echo_head + 1) % ECHO_SLOTS
	_echo_filled = mini(ECHO_SLOTS, _echo_filled + 1)


# Intégration 2nd ordre inconditionnellement stable (t3ssel8r) :
# Retourne le nouveau [y, yd] en mettant à jour directement via helper inline (0 alloc Array).
func _step_sod_v2_x(x: Vector2, xp: Vector2, y: Vector2, yd: Vector2, f: float, z: float, r: float, dt: float) -> Vector4:
	var k1: float = z / (PI * f)
	var w: float = TAU * f
	var k2: float = 1.0 / (w * w)
	var k3: float = r * z / w
	var k2_stable: float = maxf(k2, maxf(dt * dt * 0.5 + dt * k1 * 0.5, dt * k1))
	var xd: Vector2 = Vector2.ZERO if _just_flipped else ((x - xp) / dt)
	if xd.length_squared() > 144400.0: # Clamp 380 px/s pour éviter tout pic sur coupure d'état ou demi-tour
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
		# Légère compression et inertie de pivot lors du demi-tour (les dynamiques 2nd ordre décalent bassin/tête/bras !)
		if not _aim_active:
			_d_sy_yd -= 2.4
			_d_hd_yd.x -= float(new_f) * 32.0
			_d_tpb_yd.x -= float(new_f) * 48.0
			_lean_vel -= float(new_f) * 1.4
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
	_state_time += dt
	_idle_time += dt
	_aim_clip_time += dt * 0.72 # Balancement vivant et posé en visée (jamais figé)
	_foot_sfx_cd = maxf(0.0, _foot_sfx_cd - dt)
	_land_squash_bias = lerpf(_land_squash_bias, 0.0, 1.0 - exp(-14.0 * dt))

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

	# 1. Sélection d'état prioritaire avec crossfades fluides (0.08–0.12 s)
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

	# 2. Avance de foulée synchronisée sur ground_dx réel (zéro moonwalk !) + détection contact exact
	_cur_speed_ratio = clampf(absf(world_vel.x) / 430.0, 0.0, 1.0)
	var target_move: float = 0.0 if _airborne else smoothstep(0.03, 0.20, _cur_speed_ratio)
	var target_sprint: float = 0.0 if _airborne else smoothstep(0.42, 0.66, _cur_speed_ratio)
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

	# 3. Échantillonnage du clip Mocap 2D cible (espace canonique +X avant)
	_sample_state_target()

	# Crossfade cubique lisse (0.08–0.12 s)
	if _xfade_t < 1.0:
		_xfade_t = minf(1.0, _xfade_t + dt / _xfade_dur)
		var st: float = _xfade_t * _xfade_t * (3.0 - 2.0 * _xfade_t)
		_lerp_vec_pose(_pose_prev_snap, _pose_target, st, _pose_blend)
	else:
		_copy_vec_pose(_pose_target, _pose_blend)

	# 4. Déformation Squash & Stretch + Dynamique du 2nd Ordre (*t3ssel8r*) + Overlapping Action
	_apply_dynamics_and_squash(dt, fs, world_ax)

	# 5. Smear arcs calligraphiques dynamiques synchronisés sur le pic d'impulsion réel du clip Mocap !
	if _strike_timer > 0.0 and not _strike_smear_fired:
		var su: float = 1.0 - (_strike_timer / maxf(_strike_dur, 0.01))
		if su >= (0.20 if _strike_is_parry else 0.24):
			_strike_smear_fired = true
			_emit_dynamic_arm_smear(_prev_tip_f_local, _p[J_TIP_F], COL_GOLD if _strike_is_parry else COL_WHITE_FG, 0.095, true)
	if _throw_timer > 0.0 and not _throw_smear_fired:
		var tu: float = 1.0 - (_throw_timer / maxf(_throw_dur, 0.01))
		if tu >= 0.22:
			_throw_smear_fired = true
			_emit_dynamic_arm_smear(_prev_tip_f_local, _p[J_TIP_F] + Vector2(_aim_local_dir.x * fs, _aim_local_dir.y) * 20.0, COL_GOLD, 0.09, false)

	# 6. Anneaux Astrolabe + pools FX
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

	# 7. Enregistrement d'un écho temporel cinétique tous les 1/60 s de temps simulé (stable même en F4 0.25× !)
	var cur_world: Vector2 = _echo_override_world_pos if _use_override_world_pos else global_position
	_echo_accum += dt
	if _echo_accum >= ECHO_STEP_DT * 0.92 or _echo_filled == 0:
		_echo_accum = fmod(_echo_accum, ECHO_STEP_DT)
		_push_echo_snapshot(cur_world)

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
			# Micro-respiration verticale & ouverture douce pour que l'Idle respire organiquement
			var br: float = sin(_time * 2.1)
			_pose_target[J_NECK].y += br * 0.45
			_pose_target[J_HEAD].y += br * 0.65
			_pose_target[J_TIP_F].x += sin(_time * 2.1 - 0.5) * 0.7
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
			# Piloté par la vitesse verticale réelle vy (-840 -> 0) pour suivre l'élan exact du saut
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
			# Légère variation combo sur le bras avant (combo 2 = arc haut, combo 3 = fente appuyée)
			if _strike_combo_idx == 2:
				var w2: float = sin(clampf(ku, 0.0, 1.0) * PI)
				_pose_target[J_EL_F] += Vector2(-2.0, -7.5) * w2
				_pose_target[J_TIP_F] += Vector2(2.0, -14.0) * w2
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
			# Subtil balancement vivant de visée (respiration + transfert de poids)
			var sway: float = sin(_time * 2.3)
			_pose_target[J_HIP].x += sway * 0.9
			_pose_target[J_NECK].y += cos(_time * 2.3) * 0.55
			_pose_target[J_TIP_B] += Vector2(-sway * 1.4, sin(_time * 2.3 + 0.9) * 1.2)
			# IK analytique 2-os sur le bras avant pour verrouiller [ − ] exactement devant le point doré
			_apply_aim_front_arm(_pose_target)
		AnimState.THROW:
			var tu: float = 1.0 - clampf(_throw_timer / maxf(_throw_dur, 0.01), 0.0, 1.0)
			_sample_clip(ClipId.THROW, tu, _pose_target)
			# Légère orientation vers le vecteur de lancer + recul amorti du buste en fin de geste
			var aim_y_bias: float = clampf(_aim_local_dir.y, -0.75, 0.45) * 14.0 * (1.0 - tu)
			_pose_target[J_TIP_F].y += aim_y_bias
			_pose_target[J_EL_F].y += aim_y_bias * 0.55
			if tu > 0.45:
				var rec: float = sin(((tu - 0.45) / 0.55) * PI)
				_pose_target[J_NECK].x -= rec * 3.8
				_pose_target[J_HEAD].x -= rec * 4.5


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
	# Coude orienté vers le bas (+Y) et l'arrière (-X) pour une silhouette naturelle
	var perp_down := Vector2(-dir.y, dir.x)
	if perp_down.y < 0.0:
		perp_down = -perp_down
	var elbow: Vector2 = sh + (dir * cos_a + perp_down * sin_a) * l1
	pose[J_EL_F] = elbow
	pose[J_TIP_F] = target


func _apply_dynamics_and_squash(dt: float, fs: float, world_ax: float) -> void:
	# 1. Cible Squash & Stretch : étirement dynamique en saut (+16 %), compression à l'atterrissage (-18 %)
	var target_sy: float = 1.0 - _land_squash_bias
	if _airborne:
		if _djump_timer > _djump_dur * 0.45:
			target_sy = 0.90 # Regroupement vif du double-saut
		else:
			target_sy = 1.0 + clampf(absf(_world_vel.y) / 880.0, 0.0, 0.16)
	elif _dodge_timer > 0.0:
		target_sy = 0.90
	var k1_s: float = 0.52 / (PI * 8.0)
	var w_s: float = TAU * 8.0
	var k2_s: float = 1.0 / (w_s * w_s)
	var k3_s: float = 1.0 * 0.52 / w_s
	var k2_ss: float = maxf(k2_s, maxf(dt * dt * 0.5 + dt * k1_s * 0.5, dt * k1_s))
	var xd_s: float = (target_sy - _d_sy_xp) / dt
	_d_sy_xp = target_sy
	_d_sy_y = _d_sy_y + _d_sy_yd * dt
	_d_sy_yd = _d_sy_yd + dt * (target_sy + k3_s * xd_s - _d_sy_y - k1_s * _d_sy_yd) / k2_ss
	var sy: float = clampf(_d_sy_y, 0.78, 1.18)
	var sx: float = 1.0 / sqrt(sy)

	# 2. Subtile inclinaison d'élan (Line of Action en course / accélération)
	var target_lean: float = 0.0
	if _state == AnimState.LOCO and _move_blend > 0.05:
		target_lean = fs * (_sprint_blend * 0.12 + clampf(_local_ax_soft(world_ax, fs), -0.08, 0.09))
	elif _airborne:
		target_lean = clampf(_world_vel.x / 1800.0, -0.14, 0.14)
	_lean_vel += (140.0 * (target_lean - _lean_rad) - 18.0 * _lean_vel) * dt
	_lean_rad = clampf(_lean_rad + _lean_vel * dt, -0.22, 0.22)

	# 3. Projection miroir + squash & stretch autour du sol (ou bassin en l'air) + déflexion de la corde du sol
	var pivot_y: float = _pose_blend[J_HIP].y if _airborne else 0.0
	var floor_avg: float = (_floor_y_f + _floor_y_b) * 0.5 if not _airborne else 0.0
	var squash_amount: float = maxf(0.0, 1.0 - sy)

	for i in range(J_COUNT):
		var v: Vector2 = _pose_blend[i]
		var wx: float = v.x * fs
		var wy: float = v.y
		# Shear d'élan subtil au-dessus du bassin
		if wy < -28.0:
			wx += (-wy - 28.0) * _lean_rad
		# Squash & stretch conservant la surface
		var rx: float = wx * sx
		var ry: float = pivot_y + (wy - pivot_y) * sy + floor_avg
		_pose_tmp_b[i] = Vector2(rx, ry)

	# Flexion franche des genoux vers l'avant lors de l'écrasement d'atterrissage (au lieu d'aplatir latéralement)
	if not _airborne and squash_amount > 0.015:
		var knee_push: float = squash_amount * 34.0 * fs
		_pose_tmp_b[J_KN_F].x += knee_push
		_pose_tmp_b[J_KN_B].x += knee_push * 0.72
		_pose_tmp_b[J_HIP].x -= knee_push * 0.35

	# 4. Solveurs 2nd ordre (*t3ssel8r*) hiérarchiques — Overlapping Action !
	#    Bassin : f=7.0, z=0.75, r=1.2
	var t_hip: Vector2 = _pose_tmp_b[J_HIP]
	var r_hip := _step_sod_v2_x(t_hip, _d_hip_xp, _d_hip_y, _d_hip_yd, 7.0, 0.75, 1.2, dt)
	_d_hip_xp = t_hip
	_d_hip_y = Vector2(r_hip.x, r_hip.y)
	_d_hip_yd = Vector2(r_hip.z, r_hip.w)
	# Garde le décalage bassin dans une enveloppe propre (zéro décrochage sur téléport/reset)
	var hip_off := _d_hip_y - t_hip
	if hip_off.length() > 14.0:
		hip_off = hip_off.normalized() * 14.0
		_d_hip_y = t_hip + hip_off

	#    Nuque (relative au bassin) : f=6.2, z=0.70, r=1.1 + léger inertie d'accélération
	var t_nk: Vector2 = (_pose_tmp_b[J_NECK] - t_hip) + Vector2(clampf(-world_ax * 0.00055, -3.2, 3.2), 0.0)
	var r_nk := _step_sod_v2_x(t_nk, _d_nk_xp, _d_nk_y, _d_nk_yd, 6.2, 0.70, 1.1, dt)
	_d_nk_xp = t_nk
	_d_nk_y = Vector2(r_nk.x, r_nk.y)
	_d_nk_yd = Vector2(r_nk.z, r_nk.w)

	#    Tête Astrolabe (relative à la nuque) : f=4.8, z=0.62, r=0.8 (plus souple -> retard organique !)
	var aim_bias := Vector2(_aim_local_dir.x * fs, _aim_local_dir.y) * 2.2 if _aim_active else Vector2.ZERO
	var t_hd: Vector2 = (_pose_tmp_b[J_HEAD] - _pose_tmp_b[J_NECK]) + Vector2(clampf(-world_ax * 0.00045, -2.8, 2.8), clampf(-_world_vel.y * 0.0018, -2.2, 2.2)) + aim_bias
	var r_hd := _step_sod_v2_x(t_hd, _d_hd_xp, _d_hd_y, _d_hd_yd, 4.8, 0.62, 0.8, dt)
	_d_hd_xp = t_hd
	_d_hd_y = Vector2(r_hd.x, r_hd.y)
	_d_hd_yd = Vector2(r_hd.z, r_hd.w)
	# Assure un dégagement minimal entre la tête Astrolabe et la nuque
	if _d_hd_y.length() < 8.5:
		_d_hd_y = (_d_hd_y.normalized() if _d_hd_y.length() > 0.1 else Vector2.UP) * 8.5
	elif _d_hd_y.length() > 16.5:
		_d_hd_y = _d_hd_y.normalized() * 16.5

	#    Bras arrière / libre : f=5.5, z=0.68, r=1.1
	var t_elb: Vector2 = _pose_tmp_b[J_EL_B] - _pose_tmp_b[J_SH_B]
	var r_elb := _step_sod_v2_x(t_elb, _d_elb_xp, _d_elb_y, _d_elb_yd, 5.5, 0.68, 1.1, dt)
	_d_elb_xp = t_elb
	_d_elb_y = Vector2(r_elb.x, r_elb.y)
	_d_elb_yd = Vector2(r_elb.z, r_elb.w)

	var t_tpb: Vector2 = _pose_tmp_b[J_TIP_B] - _pose_tmp_b[J_EL_B]
	var r_tpb := _step_sod_v2_x(t_tpb, _d_tpb_xp, _d_tpb_y, _d_tpb_yd, 5.5, 0.68, 1.1, dt)
	_d_tpb_xp = t_tpb
	_d_tpb_y = Vector2(r_tpb.x, r_tpb.y)
	_d_tpb_yd = Vector2(r_tpb.z, r_tpb.w)

	#    Bras avant : souple en locomotion (f=6.4), ultra-réactif avec léger overshoot en action (f=13.5)
	var action_arm: bool = _aim_active or _strike_timer > 0.0 or _throw_timer > 0.0
	var fa_f: float = 13.5 if action_arm else 6.4
	var fa_z: float = 0.80 if action_arm else 0.68
	var fa_r: float = 1.45 if action_arm else 1.10
	var t_elf: Vector2 = _pose_tmp_b[J_EL_F] - _pose_tmp_b[J_SH_F]
	var r_elf := _step_sod_v2_x(t_elf, _d_elf_xp, _d_elf_y, _d_elf_yd, fa_f, fa_z, fa_r, dt)
	_d_elf_xp = t_elf
	_d_elf_y = Vector2(r_elf.x, r_elf.y)
	_d_elf_yd = Vector2(r_elf.z, r_elf.w)

	var t_tpf: Vector2 = _pose_tmp_b[J_TIP_F] - _pose_tmp_b[J_EL_F]
	var r_tpf := _step_sod_v2_x(t_tpf, _d_tpf_xp, _d_tpf_y, _d_tpf_yd, fa_f, fa_z, fa_r, dt)
	_d_tpf_xp = t_tpf
	_d_tpf_y = Vector2(r_tpf.x, r_tpf.y)
	_d_tpf_yd = Vector2(r_tpf.z, r_tpf.w)

	# 5. Reconstruction finale dans _p (les pieds restent fidèlement ancrés au sol pendant que le haut respire !)
	var live_hip: Vector2 = _d_hip_y
	var live_neck: Vector2 = live_hip + _d_nk_y
	var neck_delta: Vector2 = live_neck - _pose_tmp_b[J_NECK]
	var hip_delta: Vector2 = live_hip - t_hip

	_p[J_HIP] = live_hip
	_p[J_SPINE] = _pose_tmp_b[J_SPINE] + hip_delta * 0.55 + neck_delta * 0.45
	_p[J_NECK] = live_neck
	_p[J_HEAD] = live_neck + _d_hd_y

	_p[J_SH_F] = _pose_tmp_b[J_SH_F] + neck_delta
	_p[J_EL_F] = _p[J_SH_F] + _d_elf_y
	_p[J_TIP_F] = _p[J_EL_F] + _d_tpf_y
	if _aim_active:
		# Verrouillage précis au pixel sur le rayon de visée pour que [ − ] ne dérive jamais
		_p[J_TIP_F] = _p[J_SH_F] + Vector2(_aim_local_dir.x * fs, _aim_local_dir.y).normalized() * 31.5

	_p[J_SH_B] = _pose_tmp_b[J_SH_B] + neck_delta
	_p[J_EL_B] = _p[J_SH_B] + _d_elb_y
	_p[J_TIP_B] = _p[J_EL_B] + _d_tpb_y

	_p[J_TH_F] = _pose_tmp_b[J_TH_F] + hip_delta
	_p[J_KN_F] = _pose_tmp_b[J_KN_F] + hip_delta * 0.50
	_p[J_FT_F] = _pose_tmp_b[J_FT_F]
	_p[J_TH_B] = _pose_tmp_b[J_TH_B] + hip_delta
	_p[J_KN_B] = _pose_tmp_b[J_KN_B] + hip_delta * 0.50
	_p[J_FT_B] = _pose_tmp_b[J_FT_B]

	if not _airborne:
		# Empêche les points d'appui de traverser la corde élastique du sol
		_p[J_FT_F].y = minf(_p[J_FT_F].y, _floor_y_f + 0.5)
		_p[J_FT_B].y = minf(_p[J_FT_B].y, _floor_y_b + 0.5)


func _local_ax_soft(world_ax: float, fs: float) -> float:
	return (world_ax * fs) / 36000.0


func _sync_skeleton_and_sprites() -> void:
	if not is_instance_valid(_b_hip):
		return
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	# Maintient le Skeleton2D synchronisé (espace canonique interne, zéro trigonométrie lourde)
	_b_hip.position = Vector2(_p[J_HIP].x * fs, _p[J_HIP].y)
	_b_spine_lo.position = Vector2.ZERO
	_b_spine_hi.position = Vector2.ZERO
	_b_clavicle.position = Vector2((_p[J_NECK].x - _p[J_HIP].x) * fs, _p[J_NECK].y - _p[J_HIP].y)
	_b_head.position = Vector2((_p[J_HEAD].x - _p[J_NECK].x) * fs, _p[J_HEAD].y - _p[J_NECK].y)
	_b_spine_lo.rotation = 0.0
	_b_spine_hi.rotation = 0.0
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
	if not _halos.is_empty():
		var hp_map := {
			"head": _p[J_HEAD], "tip_f": _p[J_TIP_F], "tip_b": _p[J_TIP_B],
			"ft_f": _p[J_FT_F], "ft_b": _p[J_FT_B], "hip": _p[J_HIP],
		}
		for k in hp_map:
			var spr := _halos[k] as Sprite2D
			spr.position = hp_map[k]
			spr.visible = ga >= 0.45
			spr.modulate.a = float(_halo_base_alpha[k]) * ga * ga
		var aim_sc: float = 0.27 if _aim_active else 0.22
		(_halos["tip_f"] as Sprite2D).scale = Vector2(aim_sc, aim_sc)

	if not _dots.is_empty():
		var dp_map := {
			"head": _p[J_HEAD], "tip_f": _p[J_TIP_F], "tip_b": _p[J_TIP_B],
			"ft_f": _p[J_FT_F], "ft_b": _p[J_FT_B], "hip": _p[J_HIP],
			"kn_f": _p[J_KN_F], "kn_b": _p[J_KN_B], "el_f": _p[J_EL_F],
			"el_b": _p[J_EL_B], "clav": _p[J_NECK],
		}
		for k in dp_map:
			var spr := _dots[k] as Sprite2D
			spr.position = dp_map[k]
			spr.visible = ga > 0.14
			spr.modulate.a = float(_dot_base_alpha[k]) * ga


# ------------------------------------------------------------------------------
# API PUBLIQUE (CONTRAT STRICT AVEC Slice02Hero / Slice02WhitePiece / Slice02Stage)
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
	_d_hip_yd += Vector2(fs * 28.0, 12.0)
	_d_nk_yd += Vector2(-fs * 44.0, -8.0)
	_d_hd_yd += Vector2(-fs * 36.0, -10.0)
	_d_sy_yd += 1.6


func trigger_jump_impulse(is_double_jump: bool) -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_land_timer = 0.0
	_land_squash_bias = 0.0
	# Étirement dynamique (+16 %) le long du saut via impulsion du solveur 2nd ordre
	_d_sy_y = 0.94
	_d_sy_yd = 6.2 if is_double_jump else 5.2
	_d_hip_yd.y -= 95.0 if is_double_jump else 78.0
	_d_hd_yd.y += 28.0
	if is_double_jump:
		_djump_dur = _shared_durations[ClipId.DOUBLE_JUMP]
		_djump_timer = _djump_dur
		_force_restart_state(AnimState.DOUBLE_JUMP, 0.05)
		_spawn_smear(Vector2(-26.0 * fs, -4.0), Vector2(0.0, -24.0), Vector2(26.0 * fs, -4.0), COL_WHITE_FG, 0.09, true)
	else:
		_force_restart_state(AnimState.JUMP_RISE, 0.06)
		_spawn_smear(Vector2(-10.0 * fs, 2.0), Vector2(6.0 * fs, -28.0), Vector2(14.0 * fs, -54.0), Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, 0.90), 0.09, false)


func trigger_landing_compression(impact_speed: float) -> void:
	var strength: float = clampf(impact_speed / 820.0, 0.35, 1.0)
	# Impulsion verticale négative -> écrasement souple jusqu'à -18 % + rebond amorti naturel !
	_land_squash_bias = 0.13 * strength
	_d_sy_yd -= lerpf(3.4, 7.0, strength)
	_d_hip_yd.y += lerpf(95.0, 210.0, strength)
	_d_nk_yd.y += lerpf(42.0, 96.0, strength)
	_d_hd_yd.y += lerpf(36.0, 82.0, strength)
	_land_dur = _shared_durations[ClipId.LAND]
	_land_timer = _land_dur
	_force_restart_state(AnimState.LAND, 0.06)
	_landing_rings.append({
		"x": 0.0, "age": 0.0, "dur": 0.36,
		"max_rx": lerpf(18.0, 44.0, strength),
	})
	if _landing_rings.size() > 3:
		_landing_rings.remove_at(0)


func trigger_dodge_fx() -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	_dodge_dur = _shared_durations[ClipId.DODGE]
	_dodge_timer = _dodge_dur
	_force_restart_state(AnimState.DODGE, 0.05)
	_d_sy_yd -= 2.8
	_d_hip_yd.x += fs * 65.0
	_spawn_smear(Vector2(-42.0 * fs, -30.0), Vector2(-10.0 * fs, -42.0), Vector2(22.0 * fs, -28.0), COL_WHITE_FG, 0.09, true)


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
	_d_hip_yd += Vector2(fs * (48.0 if is_parry else 72.0), 18.0)
	_d_nk_yd.x += fs * 42.0
	_d_sy_yd -= 1.8


func _emit_dynamic_arm_smear(tip_prev: Vector2, tip_cur: Vector2, col: Color, dur: float, wide: bool) -> void:
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	var chord: Vector2 = tip_cur - tip_prev
	var p0: Vector2 = tip_prev
	var p1: Vector2 = tip_cur + Vector2(fs * 12.0, -4.0 if _strike_combo_idx == 2 else 2.0)
	if chord.length() < 16.0:
		p0 = _p[J_SH_F] + Vector2(fs * 8.0, -18.0 if (_strike_combo_idx % 2 == 1) else 16.0)
	var mid: Vector2 = (p0 + p1) * 0.5
	var nrm := Vector2(-(p1.y - p0.y), p1.x - p0.x)
	if nrm.length_squared() > 1.0:
		nrm = nrm.normalized() * fs
	else:
		nrm = Vector2(fs, -0.4).normalized()
	var ctrl: Vector2 = mid + nrm * (28.0 if wide else 20.0) + Vector2(fs * 20.0, 0.0)
	_spawn_smear(p0, ctrl, p1, col, dur, wide)
	if wide:
		_spawn_smear(p0 + Vector2(-fs * 8.0, 4.0), ctrl + Vector2(-fs * 6.0, 2.0), p1 + Vector2(-fs * 4.0, -5.0), COL_GOLD, dur * 0.92, false)


func _spawn_smear(p0: Vector2, ctrl: Vector2, p1: Vector2, col: Color, dur: float = 0.09, width_boost: bool = false) -> void:
	var sm: Dictionary = _smear_pool[_smear_cursor]
	_smear_cursor = (_smear_cursor + 1) % _smear_pool.size()
	sm["active"] = true
	sm["age"] = 0.0
	sm["dur"] = dur
	sm["p0"] = p0
	sm["ctrl"] = ctrl
	sm["p1"] = p1
	sm["col"] = col
	sm["width_boost"] = width_boost


func get_front_tip_global_position() -> Vector2:
	return to_global(_p[J_TIP_F]) if _p.size() == J_COUNT else global_position


func get_front_foot_global_position() -> Vector2:
	return to_global(_p[J_FT_F]) if _p.size() == J_COUNT else global_position


func get_back_foot_global_position() -> Vector2:
	return to_global(_p[J_FT_B]) if _p.size() == J_COUNT else global_position


func get_joint_local(idx: int) -> Vector2:
	return _p[idx] if idx >= 0 and idx < _p.size() else Vector2.ZERO


func set_simulation_world_pos_override(active: bool, wpos: Vector2) -> void:
	_use_override_world_pos = active
	_echo_override_world_pos = wpos


func copy_visual_state_from(src: AstrolabeHeroRig, opacity: float, keep_echoes: bool) -> void:
	## Utilisé par la planche chronophotographique (01_hero_motion_arcs.png) pour cloner l'état exact d'une frame simulée.
	facing_sign = src.facing_sign
	ghost_opacity = opacity
	suppress_echoes = not keep_echoes
	_invuln_tint = Color.WHITE
	_airborne = src._airborne
	_aim_active = src._aim_active
	_aim_local_dir = src._aim_local_dir
	_aim_ratio = src._aim_ratio
	_head_ring_inner = src._head_ring_inner
	_head_ring_outer = src._head_ring_outer
	_head_tighten = src._head_tighten
	_strike_fx_timer = src._strike_fx_timer if opacity >= 0.85 else 0.0
	_strike_fx_dur = src._strike_fx_dur
	_strike_is_parry = src._strike_is_parry
	_strike_combo_idx = src._strike_combo_idx
	_copy_vec_pose(src._p, _p)
	var src_world: Vector2 = src._echo_override_world_pos if src._use_override_world_pos else src.global_position
	var delta_origin: Vector2 = global_position - src_world
	for s in range(ECHO_SLOTS):
		_echo_origins[s] = src._echo_origins[s] + delta_origin
		_echo_ring_in[s] = src._echo_ring_in[s]
		_echo_ring_out[s] = src._echo_ring_out[s]
		var base: int = s * J_COUNT
		for j in range(J_COUNT):
			_echo_poses[base + j] = src._echo_poses[base + j]
	_echo_head = src._echo_head
	_echo_filled = src._echo_filled
	for i in range(mini(_smear_pool.size(), src._smear_pool.size())):
		var dst_sm: Dictionary = _smear_pool[i]
		var src_sm: Dictionary = src._smear_pool[i]
		for k in src_sm:
			dst_sm[k] = src_sm[k]
		if opacity < 0.55:
			dst_sm["active"] = false
	_landing_rings.clear()
	_sync_skeleton_and_sprites()
	queue_redraw()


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
		"squash_sy": _d_sy_y,
		"echo_filled": _echo_filled,
		"state": _state,
	}


# ------------------------------------------------------------------------------
# RENDU VECTORIEL ORGANIQUE (BÉZIER CONTINU CALLIGRAPHIQUE + ÉCHO TEMPOREL)
# ------------------------------------------------------------------------------
func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _eval_quad(p0: Vector2, c: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return (u * u) * p0 + (2.0 * u * t) * c + (t * t) * p1


func _limb_ctrl(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	## Point de contrôle quadratique adapté à l'angle (arrondi fluide organique, zéro charnière sèche en « V »).
	var d0: Vector2 = a - b
	var d1: Vector2 = c - b
	var l0: float = d0.length()
	var l1: float = d1.length()
	var pull: float = 0.68
	if l0 > 0.5 and l1 > 0.5:
		var cos_a: float = clampf(d0.dot(d1) / (l0 * l1), -1.0, 1.0)
		var sharp: float = clampf((cos_a + 0.15) / 1.15, 0.0, 1.0)
		pull = lerpf(0.72, 0.48, sharp)
	var pass_ctrl: Vector2 = 2.0 * b - 0.5 * (a + c)
	return b.lerp(pass_ctrl, pull)


func _append_calligraphic_limb(a: Vector2, b: Vector2, c: Vector2, col: Color, is_fg: bool, gap_t0: float, gap_t1: float) -> void:
	## Trace un membre entier comme UNE seule courbe de Bézier quadratique effilée + 1 seule coupure mathématique nette.
	var ctrl: Vector2 = _limb_ctrl(a, b, c)
	_append_tapered_span(a, ctrl, c, 0.05, gap_t0, 5, col, is_fg)
	_append_tapered_span(a, ctrl, c, gap_t1, 0.95, 3, col, is_fg)


func _append_tapered_span(p0: Vector2, ctrl: Vector2, p1: Vector2, t_start: float, t_end: float, segs: int, col: Color, is_fg: bool) -> void:
	if t_end <= t_start + 0.01:
		return
	var prev: Vector2 = _eval_quad(p0, ctrl, p1, t_start)
	for s in range(1, segs + 1):
		var t: float = lerpf(t_start, t_end, float(s) / float(segs))
		var tm: float = (t + lerpf(t_start, t_end, float(s - 1) / float(segs))) * 0.5
		var cur: Vector2 = _eval_quad(p0, ctrl, p1, t)
		if is_fg:
			if tm < 0.34:
				_push_seg(_thick_pts, _thick_col, prev, cur, col)
			elif tm < 0.68:
				_push_seg(_fg_pts, _fg_col, prev, cur, col)
			else:
				_push_seg(_mid_pts, _mid_col, prev, cur, col)
		else:
			if tm < 0.44:
				_push_seg(_mid_pts, _mid_col, prev, cur, col)
			else:
				_push_seg(_taper_pts, _taper_col, prev, cur, col)
		prev = cur


func _append_echo_quad(a: Vector2, b: Vector2, c: Vector2, steps: int, col: Color, use_thin_native: bool) -> void:
	var ctrl: Vector2 = _limb_ctrl(a, b, c)
	var prev: Vector2 = a
	for s in range(1, steps + 1):
		var cur: Vector2 = _eval_quad(a, ctrl, c, float(s) / float(steps))
		if use_thin_native:
			_push_seg(_thin_pts, _thin_col, prev, cur, col)
		else:
			_push_seg(_echo_pts, _echo_col, prev, cur, col)
		prev = cur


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


func _append_subtle_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, alpha_mult: float) -> void:
	var d_in: Vector2 = p_prev - p_joint
	var d_out: Vector2 = p_next - p_joint
	if d_in.length_squared() < 9.0 or d_out.length_squared() < 9.0:
		return
	var v_in: Vector2 = d_in.normalized()
	var v_out: Vector2 = d_out.normalized()
	var inner_ang: float = acos(clampf(v_in.dot(v_out), -1.0, 1.0))
	var bend: float = clampf((PI - inner_ang) / (PI * 0.68), 0.0, 1.0)
	if bend < 0.22:
		return
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.16 + 0.34 * bend) * alpha_mult)
	_append_elliptical_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, a0 + signf(diff) * 0.20, a0 + diff * 0.80, 4, col)


func _draw_temporal_echo_slot(frames_back: int, base_col: Color, thin_only: bool, cur_world: Vector2, ga: float, sc: float) -> void:
	if _echo_filled <= frames_back:
		return
	var slot: int = (_echo_head - 1 - frames_back + ECHO_SLOTS * 2) % ECHO_SLOTS
	var off: Vector2 = _echo_origins[slot] - cur_world
	var base: int = slot * J_COUNT
	# Mesure le déplacement réel (au repos en Idle -> 0 écho dessiné, silhouette ultra-pure !)
	var disp: float = (
		(_echo_poses[base + J_HEAD] + off).distance_to(_p[J_HEAD])
		+ (_echo_poses[base + J_TIP_F] + off).distance_to(_p[J_TIP_F])
		+ (_echo_poses[base + J_FT_F] + off).distance_to(_p[J_FT_F])
		+ (_echo_poses[base + J_FT_B] + off).distance_to(_p[J_FT_B])
	) * 0.25
	var min_d: float = 5.5 if thin_only else 1.2
	var max_d: float = 16.0 if thin_only else 6.0
	if disp < min_d:
		return
	var alpha: float = smoothstep(min_d, max_d, disp) * base_col.a * ga
	var c := Color(base_col.r, base_col.g, base_col.b, alpha)
	var c_bg := Color(base_col.r, base_col.g, base_col.b, alpha * 0.65)
	_append_echo_quad(_echo_poses[base + J_SH_B] + off, _echo_poses[base + J_EL_B] + off, _echo_poses[base + J_TIP_B] + off, 5, c_bg, true)
	_append_echo_quad(_echo_poses[base + J_TH_B] + off, _echo_poses[base + J_KN_B] + off, _echo_poses[base + J_FT_B] + off, 5, c_bg, true)
	_append_echo_quad(_echo_poses[base + J_HIP] + off, _echo_poses[base + J_SPINE] + off, _echo_poses[base + J_NECK] + off, 4, c, thin_only)
	_append_echo_quad(_echo_poses[base + J_TH_F] + off, _echo_poses[base + J_KN_F] + off, _echo_poses[base + J_FT_F] + off, 5, c, thin_only)
	_append_echo_quad(_echo_poses[base + J_SH_F] + off, _echo_poses[base + J_EL_F] + off, _echo_poses[base + J_TIP_F] + off, 5, c, thin_only)
	var hc: Vector2 = _echo_poses[base + J_HEAD] + off
	var ro: float = _echo_ring_out[slot]
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 9.4 * sc, 9.0 * sc, 0.14 * facing_sign, ro + 0.45, ro + 2.25, 4, c)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 9.4 * sc, 9.0 * sc, 0.14 * facing_sign, ro + 3.55, ro + 5.20, 4, c)


func _draw() -> void:
	if _p.size() != J_COUNT:
		return

	_echo_pts.clear()
	_echo_col.clear()
	_thin_pts.clear()
	_thin_col.clear()
	_taper_pts.clear()
	_taper_col.clear()
	_mid_pts.clear()
	_mid_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	_thick_pts.clear()
	_thick_col.clear()

	var ga: float = clampf(ghost_opacity, 0.0, 1.0)
	var tint := Color(_invuln_tint.r, _invuln_tint.g, _invuln_tint.b, _invuln_tint.a * ga)
	var w_fg := COL_WHITE_FG * tint
	var w_bg := COL_WHITE_BG * tint
	var fs: float = 1.0 if facing_sign >= 0.0 else -1.0
	var sc: float = 1.0 - _head_tighten * 0.06
	var cur_world: Vector2 = _echo_override_world_pos if _use_override_world_pos else global_position

	# 0. Ondes d'appui & parabole discrète de saut
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(5.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.22
		var c := Vector2(float(ring["x"]), _floor_y_f)
		var a: float = (1.0 - u) * 0.72 * ga
		_append_elliptical_arc(_thin_pts, _thin_col, c, rx, ry, 0.0, 0.0, TAU, 12, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a * 0.68))
		_append_elliptical_arc(_mid_pts, _mid_col, c, rx * 0.62, ry * 0.62, 0.0, 0.0, TAU, 10, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, a * 0.80))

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
			_push_seg(_thin_pts, _thin_col, _eval_quad(p0, ctrl, p1, u0), _eval_quad(p0, ctrl, p1, u1), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.44 * ga))

	# 1. VRAIS échos temporels cinétiques `#5C7394` (zéro rail collé au repos !)
	if not suppress_echoes:
		var high_speed: bool = _sprint_blend > 0.30 or _airborne or _dodge_timer > 0.0 or _strike_timer > 0.0 or _throw_timer > 0.0
		if high_speed:
			_draw_temporal_echo_slot(4, COL_ECHO_B * _invuln_tint, true, cur_world, ga, sc)
		_draw_temporal_echo_slot(2, COL_ECHO_A * _invuln_tint, false, cur_world, ga, sc)

	# 2. Smear arcs calligraphiques (0.09 s) — blanc + or
	for sm in _smear_pool:
		if not bool(sm["active"]):
			continue
		var su: float = clampf(float(sm["age"]) / float(sm["dur"]), 0.0, 1.0)
		var fade: float = (1.0 - su * su) * ga
		var sc_col: Color = sm["col"]
		var c1 := Color(sc_col.r, sc_col.g, sc_col.b, sc_col.a * fade * 0.94)
		var c2 := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.72)
		var sp0: Vector2 = sm["p0"]
		var sctrl: Vector2 = sm["ctrl"]
		var sp1: Vector2 = sm["p1"]
		var t_a: float = su * 0.38
		var t_b: float = minf(1.0, 0.48 + su * 0.62)
		var prev_a: Vector2 = _eval_quad(sp0, sctrl, sp1, t_a)
		for k in range(1, 8):
			var tk: float = lerpf(t_a, t_b, float(k) / 7.0)
			var cur_a: Vector2 = _eval_quad(sp0, sctrl, sp1, tk)
			_push_seg(_thick_pts, _thick_col, prev_a, cur_a, c1)
			_push_seg(_taper_pts, _taper_col, prev_a + Vector2(-2.4 * fs, 1.8), cur_a + Vector2(-2.4 * fs, 1.8), c2)
			prev_a = cur_a

	# 3. Membres ARRIÈRE en courbe de Bézier continue effilée (+ 1 coupure nette)
	_append_calligraphic_limb(_p[J_SH_B], _p[J_EL_B], _p[J_TIP_B], w_bg, false, 0.34, 0.41)
	_append_calligraphic_limb(_p[J_TH_B], _p[J_KN_B], _p[J_FT_B], w_bg, false, 0.60, 0.67)
	if ga >= 0.45:
		_append_subtle_joint_arc(_p[J_SH_B], _p[J_EL_B], _p[J_TIP_B], 3.8, 0.36 * ga)
		_append_subtle_joint_arc(_p[J_TH_B], _p[J_KN_B], _p[J_FT_B], 4.2, 0.38 * ga)

	# 4. Colonne vertébrale en courbe de Bézier continue calligraphique + clavicule dorée fine
	var sp_ctrl: Vector2 = _limb_ctrl(_p[J_HIP], _p[J_SPINE], _p[J_NECK])
	_append_tapered_span(_p[J_HIP], sp_ctrl, _p[J_NECK], 0.04, 0.72, 4, w_fg, true)
	_append_tapered_span(_p[J_HIP], sp_ctrl, _p[J_NECK], 0.79, 0.96, 2, w_fg, true)
	_push_seg(_thin_pts, _thin_col, _p[J_SH_B], _p[J_NECK] + Vector2(0.0, -1.2), Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, 0.55 * ga))
	_push_seg(_thin_pts, _thin_col, _p[J_NECK] + Vector2(0.0, -1.2), _p[J_SH_F], Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, 0.55 * ga))

	# 5. Membres AVANT en courbe de Bézier continue calligraphique (+ 1 coupure nette)
	_append_calligraphic_limb(_p[J_TH_F], _p[J_KN_F], _p[J_FT_F], w_fg, true, 0.62, 0.69)
	_append_calligraphic_limb(_p[J_SH_F], _p[J_EL_F], _p[J_TIP_F], w_fg, true, 0.36, 0.43)
	if ga >= 0.45:
		_append_subtle_joint_arc(_p[J_NECK], _p[J_HIP], _p[J_KN_F], 5.0, 0.58 * ga)
		_append_subtle_joint_arc(_p[J_TH_F], _p[J_KN_F], _p[J_FT_F], 4.6, 0.64 * ga)
		_append_subtle_joint_arc(_p[J_SH_F], _p[J_EL_F], _p[J_TIP_F], 4.2, 0.58 * ga)

	# 6. Tête Astrolabe épurée (2 anneaux brisés + 4 traits cardinaux + point doré central)
	var hc: Vector2 = _p[J_HEAD]
	if ga >= 0.35:
		draw_circle(hc, 8.0 * sc, Color(COL_VOID_INNER.r, COL_VOID_INNER.g, COL_VOID_INNER.b, COL_VOID_INNER.a * ga))

	var sp_vec: Vector2 = _p[J_NECK] - _p[J_HIP]
	var sp_ang: float = atan2(sp_vec.x, -sp_vec.y) if sp_vec.length_squared() > 1.0 else 0.0
	var tilt_a: float = clampf(sp_ang * 0.38 + (_aim_local_dir.y * 0.25 if _aim_active else 0.0), -0.30, 0.30)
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
		_append_elliptical_arc(_thick_pts, _thick_col, arc_c, r_out, r_out, 0.0, a0, a1, 12, gc)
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
	_vbatch.add_lines(_echo_pts, _echo_col, 1.65, 1.25)
	_vbatch.add_lines(_taper_pts, _taper_col, 1.18, 0.85)
	_vbatch.add_lines(_mid_pts, _mid_col, 1.55, 0.90)
	_vbatch.add_lines(_fg_pts, _fg_col, 2.05, 0.90)
	_vbatch.add_lines(_thick_pts, _thick_col, 2.55, 0.95)
	_vbatch.end_and_draw(self)
