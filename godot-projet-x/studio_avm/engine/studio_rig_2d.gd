class_name StudioRig2D
extends Node2D

## StudioRig2D — Rendu géométrique net d'un personnage 11-points (zéro scale.x/y négatif).
##   - style = "astrolabe"  : design AstrolabeHeroRig (364ca84) fidèle — demi-membres nets
##                            à tirets variés, contraste AV/AR, micro-arcs d'articulation,
##                            tête Astrolabe double-arc + 4 points dorés lumineux,
##                            ombres cinétiques #3B4F6E modulées par vélocité.
##   - style = "avm_orange" : stickman orange #FF6E00 pur issu des 11 points (parité AvM).
##   - Canal séparé `smear_arcs` (croissants Bézier 1 frame blanc/or sur frappes/dashs/lancers).
##   - Supporte `ink_invert` (0..1) pour les frames d'impact N&B inversées.

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")

const DASH_PATTERNS := [
	[[0.08, 0.72], [0.81, 0.90]],
	[[0.10, 0.18], [0.27, 0.91]],
	[[0.08, 0.76], [0.84, 0.92]],
	[[0.10, 0.17], [0.25, 0.91]],
]
const CARDINAL_ANGLES := [0.0, PI * 0.5, PI, PI * 1.5]

const COL_WHITE_FG := Color(0.97, 0.985, 1.00, 0.99)
const COL_WHITE_BG := Color(0.58, 0.68, 0.82, 0.60)
const COL_SHADOW := Color(0.231, 0.310, 0.431, 1.0)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.76)
const COL_VOID_INNER := Color(0.012, 0.016, 0.031, 0.96)
const COL_ORANGE := Color(1.0, 0.4314, 0.0, 1.0)
const COL_INK_DARK := Color(0.03, 0.035, 0.05, 1.0)

var actor_id: String = "astrolabe"
var visual_style: String = "astrolabe" # "astrolabe" | "avm_orange"
var accent_color: Color = COL_GOLD
var ring_phase: float = 0.0
var ink_invert: float = 0.0
var facing_sign: float = 1.0
var scale_f: float = 0.72
var stroke_scale: float = 1.0
var enable_secondary_spring: bool = true

var _pose: Dictionary = {}
var _trail: Array[Dictionary] = []
var _head_spring := StudioSecondOrderVec2.new(4.8, 0.62, 1.25)
var _vbatch = VEC_BATCH_SCRIPT.new()

var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _opt_pts := PackedVector2Array()
var _opt_col := PackedColorArray()


func reset_dynamics() -> void:
	_trail.clear()
	if not _pose.is_empty():
		_head_spring.reset(_pose.get("head_c", Vector2.ZERO))


func set_pose_world(pose_world: Dictionary, dt: float, facing: float, current_scale: float, locked_keys: Array = [], velocity_px_s: float = 0.0) -> void:
	facing_sign = 1.0 if facing >= 0.0 else -1.0
	scale_f = maxf(0.1, current_scale)
	var next_pose: Dictionary = StudioPoseLibrary.clone_pose(pose_world)

	# Ressort secondaire 2nd ordre appliqué uniquement à la tête (jamais aux pieds/mains IK verrouillés!)
	if enable_secondary_spring and dt > 0.0001 and not ("head_c" in locked_keys):
		var target_hc: Vector2 = next_pose["head_c"]
		var spring_hc: Vector2 = _head_spring.update(dt, target_hc)
		# Clamp pour garder le cou proprement aligné (max 6 px * scale)
		var delta: Vector2 = (spring_hc - target_hc).limit_length(7.0 * scale_f)
		next_pose["head_c"] = target_hc + delta
	else:
		_head_spring.reset(next_pose.get("head_c", Vector2.ZERO))

	_pose = next_pose
	if dt > 0.0001:
		ring_phase += dt * (1.25 + clampf(velocity_px_s / 600.0, 0.0, 1.8))
		_push_trail_sample(next_pose, velocity_px_s)
	queue_redraw()


func _push_trail_sample(p: Dictionary, vel_px_s: float) -> void:
	if vel_px_s < 190.0:
		if _trail.size() > 0:
			_trail.pop_back()
		return
	var snap: Dictionary = {}
	for k in StudioPoseLibrary.POINT_KEYS:
		snap[k] = p[k]
	snap["vel"] = vel_px_s
	_trail.push_front(snap)
	while _trail.size() > 3:
		_trail.pop_back()


func get_pose_world() -> Dictionary:
	return _pose


func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, col: Color) -> void:
	if col.a <= 0.006 or a.distance_squared_to(b) < 0.04:
		return
	pts.append(a)
	pts.append(b)
	cols.append(col)


func _append_half_limb(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, col: Color, pat_idx: int, curve_sign: float) -> void:
	var pat: Array = DASH_PATTERNS[pat_idx % DASH_PATTERNS.size()]
	var d: Vector2 = b - a
	var l: float = d.length()
	if l < 1.0:
		return
	var nrm := Vector2(-d.y, d.x) / l * (minf(l * 0.022, 1.8) * curve_sign)
	for seg in pat:
		var u0: float = float(seg[0])
		var u1: float = float(seg[1])
		var p0: Vector2 = a.lerp(b, u0) + nrm * sin(u0 * PI)
		var p1: Vector2 = a.lerp(b, u1) + nrm * sin(u1 * PI)
		_push_seg(pts, cols, p0, p1, col)


func _append_spine_dashed(pts: PackedVector2Array, cols: PackedColorArray, hip: Vector2, mid: Vector2, neck: Vector2, col: Color) -> void:
	_append_half_limb(pts, cols, hip, mid, col, 0, 0.7)
	_append_half_limb(pts, cols, mid, neck, col, 2, 0.7)


func _append_interior_joint_arc(pts: PackedVector2Array, cols: PackedColorArray, p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, col: Color) -> void:
	var v0: Vector2 = p_prev - p_joint
	var v1: Vector2 = p_next - p_joint
	if v0.length_squared() < 4.0 or v1.length_squared() < 4.0:
		return
	var a0: float = atan2(v0.y, v0.x)
	var a1: float = atan2(v1.y, v1.x)
	var diff: float = wrapf(a1 - a0, -PI, PI)
	if absf(diff) > 2.85 or absf(diff) < 0.25:
		return
	var steps: int = 5
	var prev_pt: Vector2 = p_joint + Vector2(cos(a0), sin(a0)) * radius
	for i in range(1, steps + 1):
		var ang: float = a0 + diff * (float(i) / float(steps))
		var cur_pt: Vector2 = p_joint + Vector2(cos(ang), sin(ang)) * radius
		_push_seg(pts, cols, prev_pt, cur_pt, col)
		prev_pt = cur_pt


func _append_elliptical_arc(pts: PackedVector2Array, cols: PackedColorArray, ctr: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, steps: int, col: Color) -> void:
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	var prev := ctr + Vector2(cos(a0) * rx * ct - sin(a0) * ry * st, cos(a0) * rx * st + sin(a0) * ry * ct)
	for i in range(1, steps + 1):
		var ang: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(ang) * rx
		var ly: float = sin(ang) * ry
		var cur := ctr + Vector2(lx * ct - ly * st, lx * st + ly * ct)
		_push_seg(pts, cols, prev, cur, col)
		prev = cur


func _draw_smear_crescent(sm: Dictionary, col_main: Color, col_rim: Color) -> void:
	var f_pt: Vector2 = sm.get("from_pt", Vector2.ZERO)
	var c_pt: Vector2 = sm.get("ctrl_pt", Vector2.ZERO)
	var t_pt: Vector2 = sm.get("to_pt", Vector2.ZERO)
	var max_w: float = maxf(4.0, float(sm.get("width", 18.0 * scale_f)))
	var steps: int = 14
	var poly := PackedVector2Array()
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var ctrl: Vector2 = 2.0 * c_pt - 0.5 * (f_pt + t_pt)
	for i in range(steps + 1):
		var u: float = float(i) / float(steps)
		var om: float = 1.0 - u
		var pt: Vector2 = om * om * f_pt + 2.0 * om * u * ctrl + u * u * t_pt
		var tang: Vector2 = 2.0 * om * (ctrl - f_pt) + 2.0 * u * (t_pt - ctrl)
		if tang.length_squared() < 0.01:
			tang = (t_pt - f_pt)
		var nrm := Vector2(-tang.y, tang.x).normalized()
		var w: float = max_w * pow(sin(u * PI), 0.72) * 0.5
		upper.append(pt + nrm * w)
		lower.append(pt - nrm * w * 0.45)
	for u_pt in upper:
		poly.append(u_pt)
	for i in range(lower.size() - 1, -1, -1):
		poly.append(lower[i])
	if poly.size() >= 3:
		draw_colored_polygon(poly, col_main)
		draw_polyline(upper, col_rim, maxf(1.6, 2.2 * scale_f), true)


func _draw() -> void:
	if _pose.is_empty():
		return
	_thin_pts.clear(); _thin_col.clear()
	_mid_pts.clear(); _mid_col.clear()
	_fg_pts.clear(); _fg_col.clear()
	_opt_pts.clear(); _opt_col.clear()

	var inv: float = clampf(ink_invert, 0.0, 1.0)
	var hc: Vector2 = _pose["head_c"]
	var hrx: float = float(_pose.get("head_rx", 20.0 * scale_f))
	var hry: float = float(_pose.get("head_ry", 20.0 * scale_f))
	var htilt: float = float(_pose.get("head_tilt", 0.0))
	var nk: Vector2 = _pose["neck"]
	var md: Vector2 = _pose["mid_spine"]
	var hp: Vector2 = _pose["hip"]
	var sh: Vector2 = nk.lerp(md, 0.28)
	var el_l: Vector2 = _pose["el_L"]; var hn_l: Vector2 = _pose["hand_L"]
	var el_r: Vector2 = _pose["el_R"]; var hn_r: Vector2 = _pose["hand_R"]
	var kn_l: Vector2 = _pose["kn_L"]; var ft_l: Vector2 = _pose["foot_L"]
	var kn_r: Vector2 = _pose["kn_R"]; var ft_r: Vector2 = _pose["foot_R"]

	var w_main: float = clampf(3.3 * scale_f * stroke_scale, 2.1, 6.2)
	var w_back: float = clampf(2.4 * scale_f * stroke_scale, 1.6, 4.6)
	var w_gold: float = clampf(2.2 * scale_f * stroke_scale, 1.4, 4.2)
	var w_thin: float = clampf(1.5 * scale_f * stroke_scale, 1.1, 2.8)

	if visual_style == "avm_orange":
		var col_org: Color = COL_ORANGE.lerp(COL_INK_DARK, inv * 0.96)
		var w_org: float = clampf(7.5 * scale_f * stroke_scale, 3.2, 12.0)
		var smears_o: Array = _pose.get("smear_arcs", [])
		for sm in smears_o:
			if sm is Dictionary:
				_draw_smear_crescent(sm, Color(col_org.r, col_org.g, col_org.b, 0.52), Color(col_org.r, col_org.g, col_org.b, 0.88))
		for triplet in [
			[hp, kn_l, ft_l], [sh, el_l, hn_l],
			[hp, md, nk],
			[hp, kn_r, ft_r], [sh, el_r, hn_r],
		]:
			_push_seg(_fg_pts, _fg_col, triplet[0], triplet[1], col_org)
			_push_seg(_fg_pts, _fg_col, triplet[1], triplet[2], col_org)
		_append_elliptical_arc(_fg_pts, _fg_col, hc, hrx, hry, htilt, 0.0, TAU, 24, col_org)
		_vbatch.begin()
		_vbatch.add_lines(_fg_pts, _fg_col, w_org, 0.9)
		_vbatch.end_and_draw(self)
		for j in [hp, nk, md, sh, kn_l, kn_r, el_l, el_r, ft_l, ft_r, hn_l, hn_r]:
			draw_circle(j, w_org * 0.48, col_org)
		return

	# Style "astrolabe" — fidelité design 364ca84
	var fg_c: Color = COL_WHITE_FG.lerp(COL_INK_DARK, inv * 0.96)
	var bg_c: Color = COL_WHITE_BG.lerp(Color(0.28, 0.30, 0.36, 0.72), inv)
	var gold_c: Color = accent_color.lerp(COL_INK_DARK, inv * 0.92)
	var gold_dim_c: Color = Color(gold_c.r, gold_c.g, gold_c.b, 0.72)
	var void_in: Color = COL_VOID_INNER.lerp(Color(0.96, 0.97, 0.99, 0.96), inv)

	# 1. Smear arcs Bézier 1-frame (détachés des os nets)
	var smears: Array = _pose.get("smear_arcs", [])
	for sm in smears:
		if sm is Dictionary:
			var sc_main := Color(fg_c.r, fg_c.g, fg_c.b, 0.56)
			var sc_rim := Color(gold_c.r, gold_c.g, gold_c.b, 0.92)
			_draw_smear_crescent(sm, sc_main, sc_rim)

	# 2. Ombres cinétiques ultra-courtes (#3B4F6E, 0 % au repos)
	if inv < 0.3:
		for ti in range(_trail.size()):
			var snap: Dictionary = _trail[ti]
			var u: float = float(ti + 1) / float(_trail.size() + 1)
			var alpha: float = pow(1.0 - u, 2.3) * clampf((float(snap["vel"]) - 180.0) / 520.0, 0.0, 0.42)
			if alpha <= 0.02:
				continue
			var scol := Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, alpha)
			var tsh: Vector2 = (snap["neck"] as Vector2).lerp(snap["mid_spine"], 0.28)
			_push_seg(_thin_pts, _thin_col, snap["hip"], snap["mid_spine"], scol)
			_push_seg(_thin_pts, _thin_col, snap["mid_spine"], snap["neck"], scol)
			_push_seg(_thin_pts, _thin_col, snap["hip"], snap["kn_L"], scol)
			_push_seg(_thin_pts, _thin_col, snap["kn_L"], snap["foot_L"], scol)
			_push_seg(_thin_pts, _thin_col, snap["hip"], snap["kn_R"], scol)
			_push_seg(_thin_pts, _thin_col, snap["kn_R"], snap["foot_R"], scol)
			_push_seg(_thin_pts, _thin_col, tsh, snap["el_L"], scol)
			_push_seg(_thin_pts, _thin_col, snap["el_L"], snap["hand_L"], scol)
			_push_seg(_thin_pts, _thin_col, tsh, snap["el_R"], scol)
			_push_seg(_thin_pts, _thin_col, snap["el_R"], snap["hand_R"], scol)

	# 3. Demi-membres arrière (L, plus doux et fins)
	_append_half_limb(_mid_pts, _mid_col, sh, el_l, bg_c, 1, 1.0)
	_append_half_limb(_mid_pts, _mid_col, el_l, hn_l, bg_c, 2, 1.0)
	_append_half_limb(_mid_pts, _mid_col, hp, kn_l, bg_c, 3, 1.0)
	_append_half_limb(_mid_pts, _mid_col, kn_l, ft_l, bg_c, 0, 1.0)
	_append_interior_joint_arc(_thin_pts, _thin_col, sh, el_l, hn_l, 7.2 * scale_f, Color(gold_c.r, gold_c.g, gold_c.b, 0.42))
	_append_interior_joint_arc(_thin_pts, _thin_col, hp, kn_l, ft_l, 8.2 * scale_f, Color(gold_c.r, gold_c.g, gold_c.b, 0.42))

	# 4. Colonne vertébrale sobre & clavicule dorée
	_append_spine_dashed(_fg_pts, _fg_col, hp, md, nk, fg_c)
	var clav_off := Vector2(8.0 * scale_f, 0.0)
	_push_seg(_thin_pts, _thin_col, sh - clav_off, nk + Vector2(0.0, -1.5 * scale_f), gold_dim_c)
	_push_seg(_thin_pts, _thin_col, nk + Vector2(0.0, -1.5 * scale_f), sh + clav_off, gold_dim_c)

	# 5. Demi-membres avant (R, 100% blanc craie pur)
	_append_half_limb(_fg_pts, _fg_col, hp, kn_r, fg_c, 0, -1.0)
	_append_half_limb(_fg_pts, _fg_col, kn_r, ft_r, fg_c, 1, -1.0)
	_append_half_limb(_fg_pts, _fg_col, sh, el_r, fg_c, 2, -1.0)
	_append_half_limb(_fg_pts, _fg_col, el_r, hn_r, fg_c, 3, -1.0)
	_append_interior_joint_arc(_thin_pts, _thin_col, nk, hp, kn_r, 9.6 * scale_f, Color(gold_c.r, gold_c.g, gold_c.b, 0.78))
	_append_interior_joint_arc(_thin_pts, _thin_col, hp, kn_r, ft_r, 8.8 * scale_f, Color(gold_c.r, gold_c.g, gold_c.b, 0.80))
	_append_interior_joint_arc(_thin_pts, _thin_col, sh, el_r, hn_r, 7.8 * scale_f, Color(gold_c.r, gold_c.g, gold_c.b, 0.78))

	# 6. Tête Astrolabe ouverte double-arc (centre vide sombre + noyau doré + 4 encoches)
	draw_circle(hc, hrx * 0.78, void_in)
	var ri: float = ring_phase
	var ro: float = -ring_phase * 0.72
	_append_elliptical_arc(_fg_pts, _fg_col, hc, hrx * 0.86, hry * 0.86, htilt, ri + 0.34, ri + 2.55, 10, fg_c)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, hrx * 0.86, hry * 0.86, htilt, ri + 3.48, ri + 5.65, 10, fg_c)
	_append_elliptical_arc(_opt_pts, _opt_col, hc, hrx * 1.15, hry * 1.15, -htilt * 0.5, ro - 0.55, ro + 1.05, 8, gold_c)
	_append_elliptical_arc(_opt_pts, _opt_col, hc, hrx * 1.15, hry * 1.15, -htilt * 0.5, ro + 1.85, ro + 3.45, 8, gold_c)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, hrx * 1.15, hry * 1.15, -htilt * 0.5, ro + 4.18, ro + 5.18, 6, gold_c)
	for i in range(4):
		var ca: float = float(CARDINAL_ANGLES[i]) + htilt * 0.65
		var cd := Vector2(cos(ca), sin(ca))
		_push_seg(_thin_pts, _thin_col, hc + cd * (hrx * 0.78), hc + cd * (hrx * 1.32), gold_c if (i % 2 == 0) else fg_c)

	_vbatch.begin()
	_vbatch.add_lines(_thin_pts, _thin_col, w_thin, 0.85)
	_vbatch.add_lines(_mid_pts, _mid_col, w_back, 0.88)
	_vbatch.add_lines(_opt_pts, _opt_col, w_gold, 0.88)
	_vbatch.add_lines(_fg_pts, _fg_col, w_main, 0.92)
	_vbatch.end_and_draw(self)

	# 7. Halos doux + 4 extrémités dorées permanentes + noyau tête
	if TEX_GOLD_HALO != null and inv < 0.4:
		var halo_c := Color(1.0, 0.90, 0.66, 0.28 * (1.0 - inv))
		var r_hh: float = maxf(8.0, hrx * 1.05)
		draw_texture_rect(TEX_GOLD_HALO, Rect2(hc - Vector2(r_hh, r_hh), Vector2(r_hh * 2.0, r_hh * 2.0)), false, halo_c)
		var r_th: float = maxf(6.0, 12.0 * scale_f)
		for tip in [hn_l, hn_r, ft_l, ft_r]:
			draw_texture_rect(TEX_GOLD_HALO, Rect2(tip - Vector2(r_th, r_th), Vector2(r_th * 2.0, r_th * 2.0)), false, halo_c)

	draw_circle(hc, maxf(2.0, hrx * 0.20), gold_c)
	var tip_r: float = maxf(2.3, 4.0 * scale_f)
	for tip in [hn_l, hn_r, ft_l, ft_r]:
		draw_circle(tip, tip_r, gold_c)
	var joint_r: float = maxf(1.4, 2.2 * scale_f)
	for jt in [hp, sh, kn_l, kn_r, el_l, el_r]:
		draw_circle(jt, joint_r, gold_dim_c)
