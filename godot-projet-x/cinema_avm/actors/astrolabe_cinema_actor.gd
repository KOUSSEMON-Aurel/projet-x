class_name AstrolabeCinemaActor
extends Node2D

## L'Entité Astrolabe — Moteur Mocap 2D 24 FPS GPU-Tracké + Design Géométrique Net (`364ca84`).
## Pilote intégralement l'acting cinéma depuis la piste de capture de mouvement 24 FPS
## (`res://cinema_avm/data/avm_hero_mocap.bin`, 20 208 frames, 00:00 -> 14:02) :
##   - Interpolation cubique Catmull-Rom respectant strictement les coupes de plans (0 glissement fantôme)
##   - Demi-membres géométriques droits et tendus à tirets variés (1 long + espace + 1 micro-tiret, ZÉRO nouille)
##   - Contraste avant/arrière (100 % blanc craie vs 55 % doux) + micro-arcs dorés aux plis articulaires
##   - Tête Astrolabe ouverte à 2 anneaux brisés + 4 traits cardinaux + noyau doré (#F2D29B),
##     scalée exactement sur le rayon tête mesuré à chaque frame (12 px plan large -> 70 px gros plan)
##   - Ombre cinétique brève (#3B4F6E) pilotée par la vitesse réelle mesurée des articulations
##   - Inversion d'encre noire rasoir sur le Whiteout (#FFFFFF).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const MOCAP_BIN_PATH := "res://cinema_avm/data/avm_hero_mocap.bin"
const PILOT_HERO_BIN_PATH := "res://cinema_avm/data/avm_hero_24fps.bin"

enum SkinMode {
	ORIGINAL_STICK = 0,
	ASTROLABE_THICK = 1,
}

const COL_ORIGINAL_ORANGE := Color(1.0, 0.4314, 0.0, 1.0)
const COL_WHITE_FG := Color(0.98, 0.99, 1.00, 1.00)
const COL_WHITE_BG := Color(0.56, 0.65, 0.78, 0.56)
const COL_DARK_FG := Color(0.05, 0.06, 0.09, 1.00)
const COL_DARK_BG := Color(0.28, 0.31, 0.38, 0.62)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)
const COL_GOLD_DARK := Color(0.74, 0.52, 0.16, 1.0)
const COL_SHADOW := Color(0.231, 0.310, 0.431, 1.0)

const DASH_PATTERNS := [
	[[0.08, 0.74], [0.83, 0.91]],
	[[0.09, 0.17], [0.26, 0.91]],
	[[0.08, 0.78], [0.86, 0.92]],
	[[0.09, 0.16], [0.25, 0.92]],
]
const CARDINAL_ANGLES := [0.0, PI * 0.5, PI, PI * 1.5]
const FRAME_BYTES := 55

# Cache statique partagé de la piste mocap décompressée
static var _track_loaded: bool = false
static var _track_fps: float = 24.0
static var _track_count: int = 0
static var _raw_data := PackedByteArray()

# Cache statique partagé de la piste vérité terrain v2 24 FPS (pilot_hero_24fps.bin, AVMHERO2)
static var _pilot_loaded: bool = false
static var _pilot_fps: float = 24.0
static var _pilot_count: int = 0
static var _pilot_raw := PackedByteArray()
static var _pilot_offsets := PackedInt32Array()

var skin_mode: int = SkinMode.ASTROLABE_THICK
var _pilot_active: bool = false
var _pilot_cached_frame: int = -1
var _pilot_is_smear: bool = false
var _pilot_head_rx: float = 22.0
var _pilot_head_ry: float = 22.0
var _pilot_head_ang: float = 0.0
var _pilot_stroke_w: float = 8.0
var _pilot_branches: Array = []
var _pilot_tips := PackedVector2Array()
var _pilot_mesh: ArrayMesh = null
var _pilot_has_mesh: bool = false
var _prev_pilot_head := Vector2.ZERO
var _prev_pilot_idx: int = -100

# Articulations courantes en coordonnées écran 1280x720
var j_head := Vector2(640.0, 320.0)
var j_neck := Vector2(640.0, 340.0)
var j_spine := Vector2(640.0, 365.0)
var j_hip := Vector2(640.0, 390.0)
var j_sh_f := Vector2(646.0, 348.0)
var j_el_f := Vector2(656.0, 372.0)
var j_tip_f := Vector2(666.0, 396.0)
var j_sh_b := Vector2(634.0, 348.0)
var j_el_b := Vector2(624.0, 372.0)
var j_tip_b := Vector2(614.0, 396.0)
var j_th_f := Vector2(644.0, 390.0)
var j_kn_f := Vector2(650.0, 422.0)
var j_ft_f := Vector2(656.0, 454.0)
var j_th_b := Vector2(636.0, 390.0)
var j_kn_b := Vector2(630.0, 422.0)
var j_ft_b := Vector2(624.0, 454.0)

var head_r: float = 22.0
var actor_alpha: float = 1.0
var ink_invert: float = 0.0
var bg_luma: float = 0.0
var horizon_y: float = 518.0
var is_whiteout: bool = false
var hero_visible_frame: bool = true
var head_tilt: float = 0.0
var ring_phase: float = 0.0
var echo_offset := Vector2.ZERO
var head_vel := Vector2.ZERO

var _vbatch = VEC_BATCH_SCRIPT.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _bg_pts := PackedVector2Array()
var _bg_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


static func ensure_mocap_loaded() -> bool:
	if _track_loaded:
		return _track_count > 0
	_track_loaded = true
	if not FileAccess.file_exists(MOCAP_BIN_PATH):
		push_warning("AstrolabeCinemaActor: mocap file missing at %s" % MOCAP_BIN_PATH)
		return false
	var f: FileAccess = FileAccess.open(MOCAP_BIN_PATH, FileAccess.READ)
	if f == null:
		return false
	var magic: String = f.get_buffer(8).get_string_from_ascii()
	if magic != "AVMMOCAP":
		push_warning("AstrolabeCinemaActor: bad magic '%s'" % magic)
		return false
	var _ver: int = f.get_16()
	_track_fps = float(f.get_16())
	_track_count = int(f.get_32())
	var raw_len: int = int(f.get_32())
	var comp: PackedByteArray = f.get_buffer(f.get_length() - 20)
	f.close()
	_raw_data = comp.decompress(raw_len, FileAccess.COMPRESSION_DEFLATE)
	if _raw_data.size() < _track_count * FRAME_BYTES:
		push_warning("AstrolabeCinemaActor: decompress failed (got %d expected %d)" % [_raw_data.size(), raw_len])
		_track_count = 0
		return false
	return true


static func ensure_pilot_loaded() -> bool:
	if _pilot_loaded:
		return _pilot_count > 0
	_pilot_loaded = true
	if not FileAccess.file_exists(PILOT_HERO_BIN_PATH):
		return false
	var f: FileAccess = FileAccess.open(PILOT_HERO_BIN_PATH, FileAccess.READ)
	if f == null:
		return false
	var magic: String = f.get_buffer(8).get_string_from_ascii()
	if magic != "AVMHERO2":
		push_warning("AstrolabeCinemaActor: bad pilot magic '%s'" % magic)
		f.close()
		return false
	var _ver: int = f.get_16()
	_pilot_fps = float(f.get_16())
	_pilot_count = int(f.get_32())
	var raw_len: int = int(f.get_32())
	var _res: int = int(f.get_32())
	var comp: PackedByteArray = f.get_buffer(f.get_length() - 24)
	f.close()
	_pilot_raw = comp.decompress(raw_len, FileAccess.COMPRESSION_DEFLATE)
	if _pilot_raw.size() < _pilot_count * 4:
		push_warning("AstrolabeCinemaActor: pilot decompress failed (%d / %d)" % [_pilot_raw.size(), raw_len])
		_pilot_count = 0
		return false
	_pilot_offsets.resize(_pilot_count)
	for i in range(_pilot_count):
		_pilot_offsets[i] = int(_pilot_raw.decode_u32(i * 4))
	return true


static func has_pilot_frame(t_sec: float) -> bool:
	if not ensure_pilot_loaded():
		return false
	var idx: int = clampi(int(round(t_sec * _pilot_fps)), 0, _pilot_count - 1)
	return idx >= 0 and idx < _pilot_count


func _resolve_pilot_non_hold(idx: int) -> int:
	var cur: int = clampi(idx, 0, _pilot_count - 1)
	var guard: int = 0
	while cur > 0 and guard < 4000:
		var off: int = _pilot_offsets[cur]
		var fl: int = _pilot_raw.decode_u8(off)
		if (fl & 2) == 0:
			break
		cur -= 1
		guard += 1
	return cur


func _evaluate_pilot_v2(t_sec: float, alpha_override: float, ink_override: float) -> bool:
	if not has_pilot_frame(t_sec):
		_pilot_active = false
		return false
	_pilot_active = true
	actor_alpha = clampf(alpha_override, 0.0, 1.0)
	var idx: int = clampi(int(round(t_sec * _pilot_fps)), 0, _pilot_count - 1)
	var off_cur: int = _pilot_offsets[idx]
	var fl_cur: int = _pilot_raw.decode_u8(off_cur)
	bg_luma = float(_pilot_raw.decode_u8(off_cur + 1)) / 255.0
	horizon_y = float(_pilot_raw.decode_u16(off_cur + 2))
	is_whiteout = (fl_cur & 4) != 0
	ink_invert = ink_override if ink_override >= 0.0 else clampf((bg_luma - 0.42) / 0.18, 0.0, 1.0)

	hero_visible_frame = (fl_cur & 1) != 0
	if not hero_visible_frame or actor_alpha <= 0.004:
		visible = false
		_pilot_tips.clear()
		queue_redraw()
		return true

	visible = true
	var resolved: int = _resolve_pilot_non_hold(idx)
	if resolved != _pilot_cached_frame:
		_load_pilot_frame_geometry(resolved)

	# Respecte la cadence exacte on-1s/on-2s d'Alan Becker : l'Astrolabe ne vibre pas sur une pose tenue !
	ring_phase = (float(resolved) / _pilot_fps) * 1.15
	queue_redraw()
	return true


func _load_pilot_frame_geometry(resolved: int) -> void:
	_pilot_cached_frame = resolved
	var off: int = _pilot_offsets[resolved]
	var fl: int = _pilot_raw.decode_u8(off)
	_pilot_is_smear = (fl & 8) != 0

	var hx: float = float(_pilot_raw.decode_s16(off + 4)) * 0.25
	var hy_c: float = float(_pilot_raw.decode_s16(off + 6)) * 0.25
	_pilot_head_rx = maxf(2.5, float(_pilot_raw.decode_s16(off + 8)) * 0.25)
	_pilot_head_ry = maxf(2.5, float(_pilot_raw.decode_s16(off + 10)) * 0.25)
	_pilot_head_ang = float(_pilot_raw.decode_s16(off + 12)) * 0.001
	_pilot_stroke_w = maxf(2.4, float(_pilot_raw.decode_s16(off + 14)) * 0.25)
	var n_branches: int = _pilot_raw.decode_u8(off + 16)

	var new_head := Vector2(hx, hy_c)
	if abs(resolved - _prev_pilot_idx) <= 4 and _prev_pilot_head != Vector2.ZERO:
		var dt_frames: float = float(maxi(1, abs(resolved - _prev_pilot_idx))) / _pilot_fps
		head_vel = (new_head - _prev_pilot_head) / dt_frames
	else:
		head_vel = Vector2.ZERO
	_prev_pilot_head = new_head
	_prev_pilot_idx = resolved

	j_head = new_head
	head_r = 0.5 * (_pilot_head_rx + _pilot_head_ry)
	head_tilt = _pilot_head_ang
	var speed_norm: float = head_vel.length() / maxf(10.0, head_r)
	if speed_norm > 16.0 and ink_invert < 0.5:
		var echo_mag: float = clampf((speed_norm - 16.0) / 36.0, 0.0, 1.0) * head_r * 0.55
		echo_offset = -head_vel.normalized() * echo_mag
	else:
		echo_offset = Vector2.ZERO

	_pilot_branches.clear()
	_pilot_tips.clear()
	var cur: int = off + 17
	for _bi in range(n_branches):
		var role: int = _pilot_raw.decode_u8(cur)
		var tip_flags: int = _pilot_raw.decode_u8(cur + 1)
		var n_pts: int = _pilot_raw.decode_u8(cur + 2)
		cur += 3
		var pts: Array[Vector3] = []
		pts.resize(n_pts)
		for pi in range(n_pts):
			var px: float = float(_pilot_raw.decode_s16(cur)) * 0.25
			var py: float = float(_pilot_raw.decode_s16(cur + 2)) * 0.25
			var hw: float = maxf(1.2, float(_pilot_raw.decode_u8(cur + 4)) * 0.25)
			pts[pi] = Vector3(px, py, hw)
			cur += 5
		_pilot_branches.append({"role": role, "tip_flags": tip_flags, "pts": pts})
		if n_pts >= 1:
			if (tip_flags & 1) != 0:
				_pilot_tips.append(Vector2(pts[0].x, pts[0].y))
			if (tip_flags & 2) != 0:
				_pilot_tips.append(Vector2(pts[n_pts - 1].x, pts[n_pts - 1].y))

	if _pilot_tips.size() >= 1:
		j_tip_f = _pilot_tips[0]
		j_tip_b = _pilot_tips[1] if _pilot_tips.size() >= 2 else _pilot_tips[0]
	else:
		j_tip_f = j_head
		j_tip_b = j_head

	var n_verts: int = _pilot_raw.decode_u16(cur)
	var n_tris: int = _pilot_raw.decode_u16(cur + 2)
	cur += 4
	if n_verts > 0 and n_tris > 0:
		var verts := PackedVector2Array()
		verts.resize(n_verts)
		for vi in range(n_verts):
			verts[vi] = Vector2(
				float(_pilot_raw.decode_s16(cur)) * 0.25,
				float(_pilot_raw.decode_s16(cur + 2)) * 0.25
			)
			cur += 4
		var indices := PackedInt32Array()
		indices.resize(n_tris * 3)
		for ti in range(n_tris * 3):
			indices[ti] = int(_pilot_raw.decode_u16(cur))
			cur += 2
		if _pilot_mesh == null:
			_pilot_mesh = ArrayMesh.new()
		else:
			_pilot_mesh.clear_surfaces()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_INDEX] = indices
		_pilot_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_pilot_has_mesh = true
	else:
		_pilot_has_mesh = false


func get_all_tips_screen() -> PackedVector2Array:
	if _pilot_active:
		return _pilot_tips
	return PackedVector2Array([j_tip_f, j_tip_b, j_ft_f, j_ft_b])


static func _read_frame_flags(idx: int) -> int:
	return _raw_data.decode_u8(idx * FRAME_BYTES)


static func _read_frame_joint(idx: int, j_idx: int) -> Vector2:
	var off: int = idx * FRAME_BYTES + 7 + j_idx * 4
	return Vector2(float(_raw_data.decode_s16(off)) * 0.25, float(_raw_data.decode_s16(off + 2)) * 0.25)


static func _read_frame_head_r(idx: int) -> float:
	return float(_raw_data.decode_s16(idx * FRAME_BYTES + 5)) * 0.1


static func _catmull_vec2(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, u: float) -> Vector2:
	var u2: float = u * u
	var u3: float = u2 * u
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * u
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3
	)


func sample_frame_telemetry(t_sec: float) -> Dictionary:
	ensure_mocap_loaded()
	if _track_count <= 0:
		return {"visible": false, "ink_invert": 0.0, "bg_luma": 0.0, "horizon_y": 518.0, "is_whiteout": false}
	var fi: int = clampi(int(round(t_sec * _track_fps)), 0, _track_count - 1)
	var base: int = fi * FRAME_BYTES
	var fl: int = _raw_data.decode_u8(base)
	return {
		"visible": (fl & 1) != 0,
		"cut": (fl & 2) != 0,
		"is_whiteout": (fl & 4) != 0,
		"ink_invert": float(_raw_data.decode_u8(base + 1)) / 255.0,
		"bg_luma": float(_raw_data.decode_u8(base + 2)) / 255.0,
		"horizon_y": float(_raw_data.decode_s16(base + 3)),
		"head_r": float(_raw_data.decode_s16(base + 5)) * 0.1,
	}


func evaluate_mocap(t_sec: float, alpha_override: float = 1.0, ink_override: float = -1.0, pose_hint: String = "") -> void:
	if _evaluate_pilot_v2(t_sec, alpha_override, ink_override):
		return
	_pilot_active = false
	ensure_mocap_loaded()
	actor_alpha = clampf(alpha_override, 0.0, 1.0)
	if _track_count <= 0:
		visible = false
		return

	var f_pos: float = clampf(t_sec * _track_fps, 0.0, float(_track_count - 1))
	var i0: int = int(floor(f_pos))
	var i1: int = mini(i0 + 1, _track_count - 1)
	var u: float = f_pos - float(i0)

	var fl0: int = _read_frame_flags(i0)
	var fl1: int = _read_frame_flags(i1)
	var vis0: bool = (fl0 & 1) != 0
	var vis1: bool = (fl1 & 1) != 0
	var cut1: bool = (fl1 & 2) != 0

	var base0: int = i0 * FRAME_BYTES
	var base1: int = i1 * FRAME_BYTES
	bg_luma = lerpf(float(_raw_data.decode_u8(base0 + 2)) / 255.0, float(_raw_data.decode_u8(base1 + 2)) / 255.0, 0.0 if cut1 else u)
	horizon_y = lerpf(float(_raw_data.decode_s16(base0 + 3)), float(_raw_data.decode_s16(base1 + 3)), 0.0 if cut1 else u)
	is_whiteout = ((fl0 & 4) != 0) if (u < 0.5 or cut1) else ((fl1 & 4) != 0)

	# Choix propre sur coupe de plan ou disparition
	if cut1 or (vis0 != vis1):
		var pick: int = i0 if u < 0.5 else i1
		var flp: int = _read_frame_flags(pick)
		hero_visible_frame = (flp & 1) != 0
		if not hero_visible_frame or actor_alpha <= 0.004:
			visible = false
			return
		visible = true
		ink_invert = ink_override if ink_override >= 0.0 else float(_raw_data.decode_u8(pick * FRAME_BYTES + 1)) / 255.0
		head_r = maxf(3.0, _read_frame_head_r(pick))
		_apply_raw_joints(pick, pick, pick, pick, 0.0)
		head_vel = Vector2.ZERO
		echo_offset = Vector2.ZERO
	else:
		hero_visible_frame = vis0
		if not hero_visible_frame or actor_alpha <= 0.004:
			visible = false
			return
		visible = true
		var inv0: float = float(_raw_data.decode_u8(base0 + 1)) / 255.0
		var inv1: float = float(_raw_data.decode_u8(base1 + 1)) / 255.0
		ink_invert = ink_override if ink_override >= 0.0 else lerpf(inv0, inv1, u)
		head_r = maxf(3.0, lerpf(_read_frame_head_r(i0), _read_frame_head_r(i1), u))

		# Indices Catmull-Rom bornés au plan continu (zéro dépassement à travers une coupe !)
		var im1: int = i0
		if i0 > 0 and ((_read_frame_flags(i0) & 2) == 0) and ((_read_frame_flags(i0 - 1) & 1) != 0):
			im1 = i0 - 1
		var i2: int = i1
		if i1 + 1 < _track_count and ((_read_frame_flags(i1 + 1) & 2) == 0) and ((_read_frame_flags(i1 + 1) & 1) != 0):
			i2 = i1 + 1
		_apply_raw_joints(im1, i0, i1, i2, u)

		# Vitesse réelle mesurée -> ombre cinétique subtile #3B4F6E uniquement sur mouvements très rapides !
		var h0: Vector2 = _read_frame_joint(i0, 0)
		var h1: Vector2 = _read_frame_joint(i1, 0)
		head_vel = (h1 - h0) * _track_fps
		var speed_norm: float = head_vel.length() / maxf(10.0, head_r)
		if speed_norm > 16.0 and ink_invert < 0.5:
			var echo_mag: float = clampf((speed_norm - 16.0) / 36.0, 0.0, 1.0) * head_r * 0.65
			echo_offset = -head_vel.normalized() * echo_mag
		else:
			echo_offset = Vector2.ZERO

	if not pose_hint.is_empty():
		_apply_pose_hint(pose_hint)
	_enforce_anatomical_guard()

	# Phase douce des anneaux de la tête Astrolabe
	var spin_boost: float = clampf(head_vel.length() / maxf(18.0, head_r * 8.0), 0.0, 2.5)
	ring_phase = t_sec * (1.15 + spin_boost * 0.25)
	queue_redraw()


func _apply_raw_joints(im1: int, i0: int, i1: int, i2: int, u: float) -> void:
	# 12 joints enregistrés : 0=head, 1=neck, 2=hip, 3=sh, 4=el_f, 5=tp_f, 6=el_b, 7=tp_b, 8=kn_f, 9=ft_f, 10=kn_b, 11=ft_b
	var pts: Array[Vector2] = []
	pts.resize(12)
	if u <= 0.0001 or i0 == i1:
		for k in range(12):
			pts[k] = _read_frame_joint(i0, k)
	else:
		for k in range(12):
			pts[k] = _catmull_vec2(
				_read_frame_joint(im1, k),
				_read_frame_joint(i0, k),
				_read_frame_joint(i1, k),
				_read_frame_joint(i2, k),
				u
			)

	j_head = pts[0]
	j_neck = pts[1]
	j_hip = pts[2]
	j_spine = j_neck.lerp(j_hip, 0.5)
	var sh_center: Vector2 = pts[3]
	j_el_f = pts[4]
	j_tip_f = pts[5]
	j_el_b = pts[6]
	j_tip_b = pts[7]
	j_kn_f = pts[8]
	j_ft_f = pts[9]
	j_kn_b = pts[10]
	j_ft_b = pts[11]

	# Direction colonne & perpendiculaire pour clavicule et bassin géométriques Astrolabe
	var torso_vec: Vector2 = j_hip - j_neck
	var torso_dir: Vector2 = torso_vec.normalized() if torso_vec.length_squared() > 1.0 else Vector2.DOWN
	var perp := Vector2(-torso_dir.y, torso_dir.x)

	# Oriente sh_f vers le côté du coude avant (el_f) pour des clavicules naturelles
	var side_f: float = 1.0 if (j_el_f - sh_center).dot(perp) >= 0.0 else -1.0
	var sh_off: float = head_r * 0.22
	j_sh_f = sh_center + perp * (sh_off * side_f)
	j_sh_b = sh_center - perp * (sh_off * side_f)

	var leg_side_f: float = 1.0 if (j_kn_f - j_hip).dot(perp) >= 0.0 else -1.0
	var hip_off: float = head_r * 0.13
	j_th_f = j_hip + perp * (hip_off * leg_side_f)
	j_th_b = j_hip - perp * (hip_off * leg_side_f)

	var head_vec: Vector2 = j_head - j_neck
	head_tilt = atan2(head_vec.x, -head_vec.y) if head_vec.length_squared() > 1.0 else 0.0


func _clamp_seg(p_from: Vector2, p_to: Vector2, min_len: float, max_len: float, fallback_dir: Vector2) -> Vector2:
	var v: Vector2 = p_to - p_from
	var len_sq: float = v.length_squared()
	if len_sq < 0.01:
		return p_from + fallback_dir.normalized() * min_len
	var d: float = sqrt(len_sq)
	return p_from + (v / d) * clampf(d, min_len, max_len)


func _enforce_anatomical_guard() -> void:
	var r: float = maxf(3.0, head_r)
	var torso_raw: Vector2 = j_hip - j_neck
	var torso_dir: Vector2 = torso_raw.normalized() if torso_raw.length_squared() > 1.0 else Vector2.DOWN

	j_neck = _clamp_seg(j_head, j_neck, 0.85 * r, 1.25 * r, torso_dir)
	j_hip = _clamp_seg(j_neck, j_hip, 1.70 * r, 2.50 * r, torso_dir)
	j_spine = j_neck.lerp(j_hip, 0.5)
	var sh_center: Vector2 = j_neck.lerp(j_hip, 0.16)

	var tv: Vector2 = j_hip - j_neck
	var td: Vector2 = tv.normalized() if tv.length_squared() > 1.0 else Vector2.DOWN
	var perp := Vector2(-td.y, td.x)

	var side_f: float = 1.0 if (j_el_f - sh_center).dot(perp) >= 0.0 else -1.0
	var sh_off: float = r * 0.22
	j_sh_f = sh_center + perp * (sh_off * side_f)
	j_sh_b = sh_center - perp * (sh_off * side_f)

	j_el_f = _clamp_seg(j_sh_f, j_el_f, 1.00 * r, 1.70 * r, td + perp * 0.3 * side_f)
	j_tip_f = _clamp_seg(j_el_f, j_tip_f, 1.00 * r, 1.70 * r, (j_el_f - j_sh_f).normalized())
	j_el_b = _clamp_seg(j_sh_b, j_el_b, 1.00 * r, 1.70 * r, td - perp * 0.3 * side_f)
	j_tip_b = _clamp_seg(j_el_b, j_tip_b, 1.00 * r, 1.70 * r, (j_el_b - j_sh_b).normalized())

	var leg_side_f: float = 1.0 if (j_kn_f - j_hip).dot(perp) >= 0.0 else -1.0
	var hip_off: float = r * 0.13
	j_th_f = j_hip + perp * (hip_off * leg_side_f)
	j_th_b = j_hip - perp * (hip_off * leg_side_f)

	j_kn_f = _clamp_seg(j_th_f, j_kn_f, 1.15 * r, 1.90 * r, td + perp * 0.18 * leg_side_f)
	j_ft_f = _clamp_seg(j_kn_f, j_ft_f, 1.15 * r, 1.90 * r, td)
	j_kn_b = _clamp_seg(j_th_b, j_kn_b, 1.15 * r, 1.90 * r, td - perp * 0.18 * leg_side_f)
	j_ft_b = _clamp_seg(j_kn_b, j_ft_b, 1.15 * r, 1.90 * r, td)

	var hv: Vector2 = j_head - j_neck
	head_tilt = atan2(hv.x, -hv.y) if hv.length_squared() > 1.0 else 0.0


func _apply_pose_hint(hint: String) -> void:
	var r: float = maxf(3.0, head_r)
	var floor_y: float = maxf(maxf(j_ft_f.y, j_ft_b.y), j_head.y + 3.2 * r)
	var ax: float = j_head.x

	match hint:
		"kneel_right", "kneel_left":
			var dir_x: float = 1.0 if hint == "kneel_right" else -1.0
			j_hip = Vector2(ax - 0.24 * r * dir_x, floor_y - 1.52 * r)
			j_neck = j_hip + Vector2(0.42 * r * dir_x, -1.92 * r)
			j_head = j_neck + Vector2(0.22 * r * dir_x, -0.96 * r)
			var sh_c: Vector2 = j_neck.lerp(j_hip, 0.16)
			j_kn_b = Vector2(j_hip.x - 0.22 * r * dir_x, floor_y - 0.10 * r)
			j_ft_b = Vector2(j_kn_b.x - 1.32 * r * dir_x, floor_y - 0.06 * r)
			j_kn_f = Vector2(j_hip.x + 1.24 * r * dir_x, floor_y - 0.92 * r)
			j_ft_f = Vector2(j_kn_f.x + 0.12 * r * dir_x, floor_y)
			j_el_f = sh_c + Vector2(0.95 * r * dir_x, 0.78 * r)
			j_tip_f = j_el_f + Vector2(1.15 * r * dir_x, 0.28 * r)
			j_el_b = sh_c + Vector2(0.58 * r * dir_x, 0.96 * r)
			j_tip_b = j_el_b + Vector2(0.88 * r * dir_x, 0.42 * r)
		"sit_sad_left":
			j_hip = Vector2(ax - 0.36 * r, floor_y - 1.15 * r)
			j_neck = j_hip + Vector2(0.56 * r, -1.78 * r)
			j_head = j_neck + Vector2(0.48 * r, -0.80 * r)
			var sh_c: Vector2 = j_neck.lerp(j_hip, 0.16)
			j_kn_f = j_hip + Vector2(1.22 * r, -0.28 * r)
			j_ft_f = Vector2(j_kn_f.x + 0.22 * r, floor_y)
			j_kn_b = j_hip + Vector2(0.92 * r, -0.14 * r)
			j_ft_b = Vector2(j_kn_b.x + 0.26 * r, floor_y)
			j_el_f = sh_c + Vector2(0.36 * r, 1.14 * r)
			j_tip_f = j_el_f + Vector2(0.16 * r, 1.16 * r)
			j_el_b = sh_c + Vector2(0.14 * r, 1.12 * r)
			j_tip_b = j_el_b + Vector2(0.10 * r, 1.08 * r)
		"surf":
			j_hip = j_head + Vector2(-0.18 * r, 2.75 * r)
			j_neck = j_hip + Vector2(0.14 * r, -1.90 * r)
			var sh_c: Vector2 = j_neck.lerp(j_hip, 0.16)
			j_kn_f = j_hip + Vector2(0.98 * r, 1.10 * r)
			j_ft_f = j_kn_f + Vector2(0.28 * r, 1.32 * r)
			j_kn_b = j_hip + Vector2(-0.92 * r, 1.05 * r)
			j_ft_b = j_kn_b + Vector2(-0.42 * r, 1.32 * r)
			j_el_f = sh_c + Vector2(1.05 * r, -0.35 * r)
			j_tip_f = j_el_f + Vector2(1.10 * r, -0.38 * r)
			j_el_b = sh_c + Vector2(-1.05 * r, -0.25 * r)
			j_tip_b = j_el_b + Vector2(-1.12 * r, -0.32 * r)
		"cockpit":
			j_hip = j_head + Vector2(0.55 * r, 2.55 * r)
			j_neck = j_hip + Vector2(-0.38 * r, -1.85 * r)
			var sh_c: Vector2 = j_neck.lerp(j_hip, 0.16)
			j_kn_f = j_hip + Vector2(-1.12 * r, 0.65 * r)
			j_ft_f = j_kn_f + Vector2(0.15 * r, 1.35 * r)
			j_kn_b = j_hip + Vector2(-0.85 * r, 0.85 * r)
			j_ft_b = j_kn_b + Vector2(0.30 * r, 1.30 * r)
			j_el_f = sh_c + Vector2(-1.15 * r, 0.35 * r)
			j_tip_f = j_el_f + Vector2(-1.22 * r, -0.15 * r)
			j_el_b = sh_c + Vector2(-0.95 * r, 0.65 * r)
			j_tip_b = j_el_b + Vector2(-1.18 * r, 0.05 * r)
		"dive_left":
			var dir := Vector2(-0.86, 0.51)
			var perp := Vector2(-dir.y, dir.x)
			j_neck = j_head - dir * (1.02 * r)
			j_hip = j_neck - dir * (2.05 * r)
			var sh_c: Vector2 = j_neck.lerp(j_hip, 0.16)
			j_el_f = sh_c + dir * (1.28 * r) + perp * (0.28 * r)
			j_tip_f = j_el_f + dir * (1.35 * r) + perp * (0.10 * r)
			j_el_b = sh_c - dir * (0.88 * r) - perp * (0.72 * r)
			j_tip_b = j_el_b - dir * (1.05 * r) - perp * (0.40 * r)
			j_kn_f = j_hip - dir * (1.35 * r) + perp * (0.22 * r)
			j_ft_f = j_kn_f - dir * (1.42 * r) + perp * (0.12 * r)
			j_kn_b = j_hip - dir * (1.25 * r) - perp * (0.42 * r)
			j_ft_b = j_kn_b - dir * (1.38 * r) - perp * (0.28 * r)
		_:
			return


func get_front_hand_screen() -> Vector2:
	return j_tip_f


func get_back_hand_screen() -> Vector2:
	return j_tip_b


func get_head_screen() -> Vector2:
	return j_head


func get_hip_screen() -> Vector2:
	return j_hip


func get_feet_y_screen() -> float:
	return maxf(j_ft_f.y, j_ft_b.y)


func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _append_half_limb(p0: Vector2, p1: Vector2, col: Color, is_fg: bool, pat_idx: int) -> void:
	if p0.distance_squared_to(p1) < 2.2:
		return
	if head_r < 11.0:
		var a: Vector2 = p0.lerp(p1, 0.04)
		var b: Vector2 = p0.lerp(p1, 0.96)
		if is_fg:
			_fg_pts.append(a)
			_fg_pts.append(b)
			_fg_col.append(col)
		else:
			_bg_pts.append(a)
			_bg_pts.append(b)
			_bg_col.append(col)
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


func _append_arc(pts: PackedVector2Array, cols: PackedColorArray, ctr: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	var prev := ctr + Vector2(cos(a0) * rx * ct - sin(a0) * ry * st, cos(a0) * rx * st + sin(a0) * ry * ct)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		var cur := ctr + Vector2(lx * ct - ly * st, lx * st + ly * ct)
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _append_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, col: Color) -> void:
	var d_in: Vector2 = p_prev - p_joint
	var d_out: Vector2 = p_next - p_joint
	if d_in.length_squared() < 12.0 or d_out.length_squared() < 12.0:
		return
	var v_in: Vector2 = d_in.normalized()
	var v_out: Vector2 = d_out.normalized()
	var inner_ang: float = acos(clampf(v_in.dot(v_out), -1.0, 1.0))
	var bend: float = clampf((PI - inner_ang) / (PI * 0.72), 0.0, 1.0)
	if bend < 0.18:
		return
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var c := Color(col.r, col.g, col.b, col.a * (0.28 + 0.50 * bend))
	_append_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, a0 + signf(diff) * 0.16, a0 + diff * 0.84, 5, c)


func _draw_pilot_v2() -> void:
	var inv: float = clampf(ink_invert, 0.0, 1.0)
	var a: float = clampf(actor_alpha, 0.0, 1.0)

	# Mode 1 : ORIGINAL_STICK (parité 1:1 exacte avec le stickman orange courbe d'Alan Becker)
	if skin_mode == SkinMode.ORIGINAL_STICK:
		if _pilot_has_mesh and _pilot_mesh != null:
			var col_o: Color = COL_ORIGINAL_ORANGE.lerp(COL_DARK_FG, inv)
			col_o.a *= a
			draw_mesh(_pilot_mesh, null, Transform2D.IDENTITY, col_o)
		return

	# Mode 2 : ASTROLABE_THICK (rubans courbes pleins épaisseur exacte + tête Astrolabe ouverte)
	var w_fg: Color = COL_WHITE_FG.lerp(COL_DARK_FG, inv)
	w_fg.a *= a
	var g_col: Color = COL_GOLD.lerp(COL_GOLD_DARK, inv)
	g_col.a *= a
	var g_soft := Color(g_col.r, g_col.g, g_col.b, 0.42 * a)
	var inner_void: Color = Color(0.0, 0.0, 0.0, 0.46).lerp(Color(1.0, 1.0, 1.0, 0.46), inv)
	inner_void.a *= a

	# Sur smear très rapide ou branche vide, rend le maillage de silhouette en smear calligraphique craie-or !
	if _pilot_is_smear or _pilot_branches.is_empty():
		if _pilot_has_mesh and _pilot_mesh != null:
			var col_sm: Color = Color(0.97, 0.94, 0.87, 0.94).lerp(COL_DARK_FG, inv)
			col_sm.a *= a
			draw_mesh(_pilot_mesh, null, Transform2D.IDENTITY, col_sm)
		return

	# 1. Ombre cinétique brève #3B4F6E uniquement sur vitesses rapides + contour sombre de séparation
	# (garantit que l'Astrolabe blanc/or reste 100 % lisible même lorsqu'il croise des équations blanches !)
	var has_echo: bool = echo_offset.length_squared() > 6.0 and inv < 0.5
	var sh_col := Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, 0.30 * a)
	var sep_col: Color = Color(0.01, 0.012, 0.02, 0.94).lerp(Color(0.99, 0.99, 1.00, 0.94), inv)
	sep_col.a *= a

	# 2. Rubans courbes continus à épaisseur calibrée (zéro segment cassé, zéro pointillé maigre)
	_thin_pts.clear(); _thin_col.clear()
	_bg_pts.clear(); _bg_col.clear()
	_mid_pts.clear(); _mid_col.clear()
	_fg_pts.clear(); _fg_col.clear()

	var rx: float = _pilot_head_rx
	var ry: float = _pilot_head_ry
	var ang: float = _pilot_head_ang
	var r_avg: float = 0.5 * (rx + ry)
	var use_sep: bool = r_avg >= 7.5
	var hw_floor: float = clampf(r_avg * 0.14, 0.75, 1.5)

	var sub_branches: Array = []
	for br in _pilot_branches:
		var pts: Array = br["pts"]
		if pts.size() < 2:
			continue
		var sub: Array[Vector3] = _subdivide_branch_catmull(pts, 3)
		sub_branches.append({"sub": sub, "is_core": int(br["role"]) == 0})
		# Passe 0 : contour sombre de séparation sous les rubans (invisible sur fond noir, net sur équations blanches)
		if use_sep:
			_draw_tapered_ribbon(sub, sep_col, Vector2.ZERO, 1.36, hw_floor)
		if has_echo:
			_draw_tapered_ribbon(sub, sh_col, echo_offset, 0.86, hw_floor)

	for entry in sub_branches:
		var sub: Array[Vector3] = entry["sub"]
		_draw_tapered_ribbon(sub, w_fg, Vector2.ZERO, 1.0, hw_floor)
		if bool(entry["is_core"]) and _pilot_stroke_w >= 4.5 and r_avg >= 9.0:
			for si in range(sub.size() - 1):
				_push_seg(_thin_pts, _thin_col, Vector2(sub[si].x, sub[si].y), Vector2(sub[si + 1].x, sub[si + 1].y), g_soft)

	# 3. Tête Astrolabe ouverte épaisse calée sur l'ellipse exacte (head_rx, head_ry, head_angle) — préserve le squash & stretch !
	# Masque intérieur translucide de la tête (laisse deviner la géométrie derrière l'instrument optique ouvert)
	var ct: float = cos(ang)
	var st: float = sin(ang)
	if use_sep:
		var inner_poly := PackedVector2Array()
		var irx: float = rx * 0.80
		var iry: float = ry * 0.80
		for ei in range(20):
			var ea: float = TAU * float(ei) / 20.0
			var lx: float = cos(ea) * irx
			var ly: float = sin(ea) * iry
			inner_poly.append(j_head + Vector2(lx * ct - ly * st, lx * st + ly * ct))
		draw_colored_polygon(inner_poly, inner_void)

	# Anneau principal blanc craie épais (2 arcs brisés amples) + anneau extérieur or champagne
	var ri: float = ring_phase
	var ro: float = -ring_phase * 0.72
	# Sous-couche sombre de séparation derrière les 2 arcs principaux de la tête
	if use_sep:
		_append_arc(_bg_pts, _bg_col, j_head, rx, ry, ang, ri + 0.24, ri + 2.78, 14, sep_col)
		_append_arc(_bg_pts, _bg_col, j_head, rx, ry, ang, ri + 3.38, ri + 5.92, 14, sep_col)
	_append_arc(_fg_pts, _fg_col, j_head, rx, ry, ang, ri + 0.28, ri + 2.74, 14, w_fg)
	_append_arc(_fg_pts, _fg_col, j_head, rx, ry, ang, ri + 3.42, ri + 5.88, 14, w_fg)
	_append_arc(_mid_pts, _mid_col, j_head, rx * 1.13, ry * 1.13, ang, ro - 0.52, ro + 1.08, 10, g_col)
	_append_arc(_mid_pts, _mid_col, j_head, rx * 1.13, ry * 1.13, ang, ro + 1.80, ro + 3.38, 10, g_col)
	_append_arc(_mid_pts, _mid_col, j_head, rx * 1.13, ry * 1.13, ang, ro + 4.12, ro + 5.18, 8, g_col)
	if r_avg >= 6.0:
		for ci in range(4):
			var ca: float = float(CARDINAL_ANGLES[ci]) + ang * 0.6
			var lx0: float = cos(ca) * rx * 0.80
			var ly0: float = sin(ca) * ry * 0.80
			var lx1: float = cos(ca) * rx * 1.24
			var ly1: float = sin(ca) * ry * 1.24
			var p0 := j_head + Vector2(lx0 * ct - ly0 * st, lx0 * st + ly0 * ct)
			var p1 := j_head + Vector2(lx1 * ct - ly1 * st, lx1 * st + ly1 * ct)
			_push_seg(_thin_pts, _thin_col, p0, p1, g_col if (ci % 2 == 0) else w_fg)

	var w_main: float = clampf(_pilot_stroke_w * 0.84, maxf(1.1, r_avg * 0.34), 15.5)
	var w_sep: float = w_main + clampf(_pilot_stroke_w * 0.36, maxf(1.0, r_avg * 0.22), 5.2)
	var w_gold: float = clampf(_pilot_stroke_w * 0.42, maxf(0.8, r_avg * 0.18), 7.5)
	var w_thin: float = clampf(_pilot_stroke_w * 0.28, maxf(0.7, r_avg * 0.12), 4.2)
	_vbatch.begin()
	if use_sep:
		_vbatch.add_lines(_bg_pts, _bg_col, w_sep, 0.90)
	_vbatch.add_lines(_thin_pts, _thin_col, w_thin, 0.85)
	_vbatch.add_lines(_mid_pts, _mid_col, w_gold, 0.90)
	_vbatch.add_lines(_fg_pts, _fg_col, w_main, 0.95)
	_vbatch.end_and_draw(self)

	# 4. Points focaux dorés (#F2D29B) sur extrémités libres, articulations et centre de tête + halo discret
	var halo_r: float = clampf(r_avg * 0.88, 5.0, 28.0)
	if inv < 0.6 and TEX_GOLD_HALO != null and r_avg >= 7.0:
		var hc := Color(1.0, 0.90, 0.66, (1.0 - inv) * 0.24 * a)
		draw_texture_rect(TEX_GOLD_HALO, Rect2(j_head - Vector2(halo_r, halo_r), Vector2(halo_r * 2.0, halo_r * 2.0)), false, hc)
		for tip in _pilot_tips:
			var hr: float = halo_r * 0.68
			draw_texture_rect(TEX_GOLD_HALO, Rect2(tip - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, hc)

	draw_circle(j_head, clampf(r_avg * 0.22, maxf(1.0, r_avg * 0.18), 7.5), g_col)
	var tip_min_r: float = clampf(r_avg * 0.16, 0.9, 2.2)
	for br in _pilot_branches:
		var pts: Array = br["pts"]
		if pts.is_empty():
			continue
		var tf: int = int(br["tip_flags"])
		var p_start: Vector3 = pts[0]
		var p_end: Vector3 = pts[pts.size() - 1]
		if (tf & 1) != 0:
			draw_circle(Vector2(p_start.x, p_start.y), clampf(p_start.z * 1.12, tip_min_r, 7.5), g_col)
		elif (tf & 4) != 0 and r_avg >= 10.0:
			draw_circle(Vector2(p_start.x, p_start.y), clampf(p_start.z * 0.68, 1.5, 4.5), Color(g_col.r, g_col.g, g_col.b, 0.80 * a))
		if (tf & 2) != 0:
			draw_circle(Vector2(p_end.x, p_end.y), clampf(p_end.z * 1.12, tip_min_r, 7.5), g_col)
		elif (tf & 8) != 0 and r_avg >= 10.0:
			draw_circle(Vector2(p_end.x, p_end.y), clampf(p_end.z * 0.68, 1.5, 4.5), Color(g_col.r, g_col.g, g_col.b, 0.80 * a))


func _subdivide_branch_catmull(pts: Array, steps: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var n: int = pts.size()
	if n <= 2:
		for p in pts:
			out.append(p as Vector3)
		return out
	for i in range(n - 1):
		var p0: Vector3 = pts[maxi(0, i - 1)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(n - 1, i + 2)]
		for s in range(steps):
			var u: float = float(s) / float(steps)
			var xy: Vector2 = _catmull_vec2(Vector2(p0.x, p0.y), Vector2(p1.x, p1.y), Vector2(p2.x, p2.y), Vector2(p3.x, p3.y), u)
			var hw: float = lerpf(p1.z, p2.z, u)
			out.append(Vector3(xy.x, xy.y, hw))
	out.append(pts[n - 1] as Vector3)
	return out


func _draw_tapered_ribbon(sub: Array[Vector3], col: Color, offset: Vector2, width_scale: float, hw_floor: float = 1.4) -> void:
	var n: int = sub.size()
	if n < 2:
		return
	var quad := PackedVector2Array()
	quad.resize(4)
	for i in range(n - 1):
		var a := Vector2(sub[i].x, sub[i].y) + offset
		var b := Vector2(sub[i + 1].x, sub[i + 1].y) + offset
		var d: Vector2 = b - a
		var lsq: float = d.length_squared()
		if lsq < 0.04:
			continue
		var dir: Vector2 = d / sqrt(lsq)
		var nrm := Vector2(-dir.y, dir.x)
		var hw0: float = clampf(sub[i].z * width_scale, hw_floor, 11.5)
		var hw1: float = clampf(sub[i + 1].z * width_scale, hw_floor, 11.5)
		quad[0] = a + nrm * hw0
		quad[1] = a - nrm * hw0
		quad[2] = b - nrm * hw1
		quad[3] = b + nrm * hw1
		draw_colored_polygon(quad, col)
		draw_circle(a, hw0, col)
	var last_p := Vector2(sub[n - 1].x, sub[n - 1].y) + offset
	draw_circle(last_p, clampf(sub[n - 1].z * width_scale, hw_floor, 11.5), col)


func _draw() -> void:
	if not visible or actor_alpha <= 0.005:
		return
	if _pilot_active:
		_draw_pilot_v2()
		return
	if head_r < 2.0:
		return

	_thin_pts.clear(); _thin_col.clear()
	_bg_pts.clear(); _bg_col.clear()
	_mid_pts.clear(); _mid_col.clear()
	_fg_pts.clear(); _fg_col.clear()

	var inv: float = clampf(ink_invert, 0.0, 1.0)
	var a: float = clampf(actor_alpha, 0.0, 1.0)
	var w_fg: Color = COL_WHITE_FG.lerp(COL_DARK_FG, inv)
	w_fg.a *= a
	var w_bg: Color = COL_WHITE_BG.lerp(COL_DARK_BG, inv)
	w_bg.a *= a
	var g_col: Color = COL_GOLD.lerp(COL_GOLD_DARK, inv)
	g_col.a *= a
	var g_dim := Color(g_col.r, g_col.g, g_col.b, 0.68 * a)
	var inner_void: Color = Color(0.01, 0.012, 0.02, 0.94).lerp(Color(0.99, 0.99, 1.00, 0.94), inv)
	inner_void.a *= a

	var r: float = head_r

	# 1. Ombre cinétique brève #3B4F6E uniquement sur vitesses extrêmes (sprints, sauts, frappes)
	if echo_offset.length_squared() > 4.0 and inv < 0.5:
		var sh_c := Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, 0.26 * a)
		var eo := echo_offset
		_push_seg(_thin_pts, _thin_col, j_hip + eo, j_neck + eo, sh_c)
		_push_seg(_thin_pts, _thin_col, j_th_f + eo, j_kn_f + eo, sh_c)
		_push_seg(_thin_pts, _thin_col, j_kn_f + eo, j_ft_f + eo, sh_c)
		_push_seg(_thin_pts, _thin_col, j_sh_f + eo, j_el_f + eo, sh_c)
		_push_seg(_thin_pts, _thin_col, j_el_f + eo, j_tip_f + eo, sh_c)
		_append_arc(_thin_pts, _thin_col, j_head + eo, r * 0.96, r * 0.96, 0.0, 0.0, TAU, 10, sh_c)

	# 2. Demi-membres ARRIÈRE (55 % cool slate, tirets variés nets)
	_append_half_limb(j_sh_b, j_el_b, w_bg, false, 1)
	_append_half_limb(j_el_b, j_tip_b, w_bg, false, 2)
	_append_half_limb(j_th_b, j_kn_b, w_bg, false, 3)
	_append_half_limb(j_kn_b, j_ft_b, w_bg, false, 0)
	if r >= 10.0:
		_append_joint_arc(j_sh_b, j_el_b, j_tip_b, r * 0.36, Color(g_dim.r, g_dim.g, g_dim.b, 0.42 * a))
		_append_joint_arc(j_th_b, j_kn_b, j_ft_b, r * 0.40, Color(g_dim.r, g_dim.g, g_dim.b, 0.44 * a))

	# 3. Colonne + clavicule dorée
	_append_half_limb(j_hip, j_neck, w_fg, true, 0)
	_push_seg(_thin_pts, _thin_col, j_sh_b, j_neck, g_dim)
	_push_seg(_thin_pts, _thin_col, j_neck, j_sh_f, g_dim)

	# 4. Demi-membres AVANT (100 % blanc craie / noir rasoir sur Whiteout)
	_append_half_limb(j_th_f, j_kn_f, w_fg, true, 0)
	_append_half_limb(j_kn_f, j_ft_f, w_fg, true, 1)
	_append_half_limb(j_sh_f, j_el_f, w_fg, true, 2)
	_append_half_limb(j_el_f, j_tip_f, w_fg, true, 3)
	if r >= 10.0:
		_append_joint_arc(j_neck, j_hip, j_kn_f, r * 0.46, Color(g_dim.r, g_dim.g, g_dim.b, 0.72 * a))
		_append_joint_arc(j_th_f, j_kn_f, j_ft_f, r * 0.42, Color(g_dim.r, g_dim.g, g_dim.b, 0.76 * a))
		_append_joint_arc(j_sh_f, j_el_f, j_tip_f, r * 0.38, Color(g_dim.r, g_dim.g, g_dim.b, 0.72 * a))

	# 5. Tête Astrolabe ouverte à 2 anneaux brisés + 4 traits cardinaux + noyau doré
	draw_circle(j_head, r * 0.78, inner_void)
	var ri: float = ring_phase
	var ro: float = -ring_phase * 0.72
	_append_arc(_fg_pts, _fg_col, j_head, r * 0.68, r * 0.70, head_tilt, ri + 0.42, ri + 2.34, 8, w_fg)
	_append_arc(_fg_pts, _fg_col, j_head, r * 0.68, r * 0.70, head_tilt, ri + 3.58, ri + 5.26, 8, w_fg)
	_append_arc(_mid_pts, _mid_col, j_head, r * 0.98, r * 0.96, -head_tilt * 0.5, ro - 0.65, ro + 0.98, 7, g_col)
	_append_arc(_mid_pts, _mid_col, j_head, r * 0.98, r * 0.96, -head_tilt * 0.5, ro + 1.72, ro + 3.32, 7, g_col)
	_append_arc(_thin_pts, _thin_col, j_head, r * 0.98, r * 0.96, -head_tilt * 0.5, ro + 4.06, ro + 5.12, 6, g_col)
	for i in range(4):
		var ca: float = float(CARDINAL_ANGLES[i]) + head_tilt * 0.65
		var cd := Vector2(cos(ca), sin(ca))
		_push_seg(_thin_pts, _thin_col, j_head + cd * (r * 0.80), j_head + cd * (r * 1.22), g_col if (i % 2 == 0) else w_fg)

	# Épaisseur de trait proportionnelle à la taille réelle du héros (plancher >= 1.10 en plan large)
	var ws: float = clampf(r / 11.5, 1.10, 3.60)
	_vbatch.begin()
	_vbatch.add_lines(_thin_pts, _thin_col, 1.05 * ws, 0.75)
	_vbatch.add_lines(_bg_pts, _bg_col, 1.55 * ws, 0.88)
	_vbatch.add_lines(_mid_pts, _mid_col, 1.78 * ws, 0.90)
	_vbatch.add_lines(_fg_pts, _fg_col, 2.45 * ws, 0.92)
	_vbatch.end_and_draw(self)

	# 6. Les 4 extrémités dorées (#F2D29B) + noyau tête + halos dorés discrets
	var tip_r_fg: float = clampf(r * 0.22, 1.6, 8.5)
	var tip_r_bg: float = clampf(r * 0.17, 1.3, 6.5)
	var halo_r: float = clampf(r * 0.95, 5.0, 32.0)
	if inv < 0.6 and TEX_GOLD_HALO != null and r >= 8.0:
		var h_a: float = (1.0 - inv) * 0.30 * a
		var hc_col := Color(1.0, 0.90, 0.66, h_a)
		for pt in [j_head, j_tip_f, j_ft_f]:
			draw_texture_rect(TEX_GOLD_HALO, Rect2(pt - Vector2(halo_r, halo_r), Vector2(halo_r * 2.0, halo_r * 2.0)), false, hc_col)

	draw_circle(j_head, clampf(r * 0.23, 1.6, 8.0), g_col)
	draw_circle(j_tip_f, tip_r_fg, g_col)
	draw_circle(j_ft_f, tip_r_fg, g_col)
	draw_circle(j_tip_b, tip_r_bg, Color(g_col.r, g_col.g, g_col.b, 0.74 * a))
	draw_circle(j_ft_b, tip_r_bg, Color(g_col.r, g_col.g, g_col.b, 0.74 * a))
	if r >= 12.0:
		var jr: float = clampf(r * 0.11, 1.1, 4.0)
		for pt_j in [j_hip, j_kn_f, j_el_f, j_neck]:
			draw_circle(pt_j, jr, Color(g_col.r, g_col.g, g_col.b, 0.70 * a))
