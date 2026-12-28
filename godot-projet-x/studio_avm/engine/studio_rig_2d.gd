class_name StudioRig2D
extends Node2D

## StudioRig2D v3 — Rendu Exact FixedCurvedRig (rubans Bézier quadratiques pleins passant
## exactement par coudes/genoux/milieu-dos via ctrl = 2*p1 - 0.5*(p0+p2)) :
##   - Proportions authentiques 3,4 têtes Alan Becker (head_r = 32 px, stroke_w = 13.2 px).
##   - Style "astrolabe"  : fidèle colonne 4 de test1_audit_sheet.png (rubans pleins blanc craie /
##                          blanc-bleuté AR + halo de séparation sombre + tête Astrolabe ouverte
##                          double-arc + 4 extrémités dorées permanentes).
##   - Style "avm_orange" : stickman orange #FF6E00 pur identique à test1/ref_frames/.
##   - Smear automatique ultra-bref (1 frame max) UNIQUEMENT quand une extrémité franchit > 40 px
##     en une frame hors hitstop (zéro banane grise figée!).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")

const COL_WHITE := Color(0.98, 0.99, 1.0, 1.0)
const COL_BACK := Color(0.82, 0.87, 0.95, 1.0)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)
const COL_SEP := Color(0.01, 0.012, 0.02, 0.92)
const COL_ORANGE := Color(1.0, 0.4314, 0.0, 1.0)
const CARDINAL_ANGLES := [0.0, PI * 0.5, PI, PI * 1.5]

var actor_id: String = "astrolabe"
var visual_style: String = "astrolabe" # "astrolabe" | "avm_orange"
var accent_color: Color = COL_GOLD
var ring_phase: float = 0.0
var facing_sign: float = 1.0
var scale_f: float = 1.0
var stroke_scale: float = 1.0
var enable_secondary_spring: bool = true

var _pose: Dictionary = {}
var _prev_pose: Dictionary = {}
var _has_motion_smear: bool = false
var _head_spring := StudioSecondOrderVec2.new(5.4, 0.68, 1.15)
var _vbatch = VEC_BATCH_SCRIPT.new()

var _bg_pts := PackedVector2Array()
var _bg_col := PackedColorArray()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func reset_dynamics() -> void:
	_prev_pose.clear()
	_has_motion_smear = false
	if not _pose.is_empty():
		_head_spring.reset(_pose.get("head_c", Vector2.ZERO))


func set_pose_world(pose_world: Dictionary, dt: float, facing: float, current_scale: float, locked_keys: Array = [], velocity_px_s: float = 0.0) -> void:
	facing_sign = 1.0 if facing >= 0.0 else -1.0
	scale_f = maxf(0.15, current_scale)
	var next_pose: Dictionary = StudioPoseLibrary.clone_pose(pose_world)

	if enable_secondary_spring and dt > 0.0001 and not ("head_c" in locked_keys):
		var th: Vector2 = next_pose["head_c"]
		next_pose["head_c"] = th + (_head_spring.update(dt, th) - th).limit_length(5.5 * scale_f)
	else:
		_head_spring.reset(next_pose.get("head_c", Vector2.ZERO))

	if dt > 0.0001:
		_prev_pose = _pose.duplicate(true) if not _pose.is_empty() else {}
		_has_motion_smear = not _prev_pose.is_empty()
		ring_phase += dt * (1.2 + clampf(velocity_px_s / 550.0, 0.0, 1.6))
	else:
		# En hitstop (dt == 0), jamais de smear figé!
		_has_motion_smear = false

	_pose = next_pose
	queue_redraw()


func get_pose_world() -> Dictionary:
	return _pose


static func _sample_quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 12) -> PackedVector2Array:
	## Passe exactement par p1 à t=0.5 (coude / genou / milieu-dos sur la courbe!)
	var ctrl: Vector2 = 2.0 * p1 - 0.5 * (p0 + p2)
	var out := PackedVector2Array()
	out.resize(steps + 1)
	for i in range(steps + 1):
		var u: float = float(i) / float(steps)
		var om: float = 1.0 - u
		out[i] = om * om * p0 + 2.0 * om * u * ctrl + u * u * p2
	return out


func _draw_ribbon_poly(pts: PackedVector2Array, hw: float, col: Color) -> void:
	var n: int = pts.size()
	if n < 2:
		return
	var quad := PackedVector2Array()
	quad.resize(4)
	for i in range(n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d: Vector2 = b - a
		var lsq: float = d.length_squared()
		if lsq < 0.02:
			continue
		var dir: Vector2 = d / sqrt(lsq)
		var nrm := Vector2(-dir.y, dir.x)
		quad[0] = a + nrm * hw
		quad[1] = a - nrm * hw
		quad[2] = b - nrm * hw
		quad[3] = b + nrm * hw
		draw_colored_polygon(quad, col)
		draw_circle(a, hw, col)
	draw_circle(pts[n - 1], hw, col)


func _append_arc(pts: PackedVector2Array, cols: PackedColorArray, ctr: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	var prev := ctr + Vector2(cos(a0) * rx * ct - sin(a0) * ry * st, cos(a0) * rx * st + sin(a0) * ry * ct)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		var cur := ctr + Vector2(lx * ct - ly * st, lx * st + ly * ct)
		pts.append(prev); pts.append(cur); cols.append(c)
		prev = cur


func _draw_auto_limb_smear(sh: Vector2, prev_tip: Vector2, cur_tip: Vector2, col: Color) -> void:
	var dist: float = prev_tip.distance_to(cur_tip)
	if dist < 44.0 * scale_f or dist > 220.0 * scale_f:
		return
	var poly := PackedVector2Array([sh, prev_tip, cur_tip])
	draw_colored_polygon(poly, Color(col.r, col.g, col.b, 0.16))


func _draw() -> void:
	if _pose.is_empty():
		return
	var hc: Vector2 = _pose["head_c"]
	var hrx: float = float(_pose.get("head_rx", 32.0 * scale_f))
	var hry: float = float(_pose.get("head_ry", 32.0 * scale_f))
	var htilt: float = float(_pose.get("head_tilt", 0.0))
	var nk: Vector2 = _pose["neck"]
	var md: Vector2 = _pose["mid_spine"]
	var hp: Vector2 = _pose["hip"]
	var sh: Vector2 = nk.lerp(md, 0.28)
	var el_l: Vector2 = _pose["el_L"]; var hn_l: Vector2 = _pose["hand_L"]
	var el_r: Vector2 = _pose["el_R"]; var hn_r: Vector2 = _pose["hand_R"]
	var kn_l: Vector2 = _pose["kn_L"]; var ft_l: Vector2 = _pose["foot_L"]
	var kn_r: Vector2 = _pose["kn_R"]; var ft_r: Vector2 = _pose["foot_R"]

	var stroke_w: float = clampf(13.2 * scale_f * stroke_scale, 5.5, 22.0)
	var hw: float = stroke_w * 0.5

	var c_spine: PackedVector2Array = _sample_quad_bezier(nk, md, hp, 12)
	var c_arm_l: PackedVector2Array = _sample_quad_bezier(sh, el_l, hn_l, 12)
	var c_arm_r: PackedVector2Array = _sample_quad_bezier(sh, el_r, hn_r, 12)
	var c_leg_l: PackedVector2Array = _sample_quad_bezier(hp, kn_l, ft_l, 12)
	var c_leg_r: PackedVector2Array = _sample_quad_bezier(hp, kn_r, ft_r, 12)

	# Smear ultra-bref 1-frame UNIQUEMENT sur déplacement rapide hors hitstop
	if _has_motion_smear and _prev_pose.has("hand_R"):
		var sm_col: Color = COL_ORANGE if visual_style == "avm_orange" else COL_WHITE
		_draw_auto_limb_smear(sh, _prev_pose["hand_R"], hn_r, sm_col)
		_draw_auto_limb_smear(hp, _prev_pose["foot_R"], ft_r, sm_col)

	if visual_style == "avm_orange":
		for curve in [c_leg_l, c_arm_l, c_spine, c_leg_r, c_arm_r]:
			_draw_ribbon_poly(curve, hw, COL_ORANGE)
		_fg_pts.clear(); _fg_col.clear()
		_append_arc(_fg_pts, _fg_col, hc, hrx, hry, htilt, 0.0, TAU, 32, COL_ORANGE)
		_vbatch.begin()
		_vbatch.add_lines(_fg_pts, _fg_col, stroke_w, 0.95)
		_vbatch.end_and_draw(self)
		return

	# Style "astrolabe" — Exact FixedCurvedRig.ASTROLABE_FIXED (colonne 4 de test1_audit_sheet.png!)
	var r_avg: float = 0.5 * (hrx + hry)
	var hw_sep: float = hw * 1.34
	for curve in [c_leg_l, c_arm_l, c_spine, c_leg_r, c_arm_r]:
		_draw_ribbon_poly(curve, hw_sep, COL_SEP)

	_draw_ribbon_poly(c_leg_l, hw * 0.95, COL_BACK)
	_draw_ribbon_poly(c_arm_l, hw * 0.95, COL_BACK)
	_draw_ribbon_poly(c_spine, hw, COL_WHITE)
	_draw_ribbon_poly(c_leg_r, hw, COL_WHITE)
	_draw_ribbon_poly(c_arm_r, hw, COL_WHITE)

	_thin_pts.clear(); _thin_col.clear()
	_bg_pts.clear(); _bg_col.clear()
	_mid_pts.clear(); _mid_col.clear()
	_fg_pts.clear(); _fg_col.clear()

	# Fin filet doré dans la colonne
	var g_soft := Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	for si in range(c_spine.size() - 1):
		_thin_pts.append(c_spine[si]); _thin_pts.append(c_spine[si + 1]); _thin_col.append(g_soft)

	# Tête Astrolabe ouverte double-arc
	var ct: float = cos(htilt); var st: float = sin(htilt)
	var ipoly := PackedVector2Array()
	for ei in range(24):
		var ea: float = TAU * float(ei) / 24.0
		var lx: float = cos(ea) * hrx * 0.78
		var ly: float = sin(ea) * hry * 0.78
		ipoly.append(hc + Vector2(lx * ct - ly * st, lx * st + ly * ct))
	draw_colored_polygon(ipoly, Color(0.0, 0.0, 0.0, 0.55))

	var ri: float = ring_phase
	var ro: float = -ring_phase * 0.72
	_append_arc(_bg_pts, _bg_col, hc, hrx, hry, htilt, ri + 0.24, ri + 2.78, 16, COL_SEP)
	_append_arc(_bg_pts, _bg_col, hc, hrx, hry, htilt, ri + 3.38, ri + 5.92, 16, COL_SEP)
	_append_arc(_fg_pts, _fg_col, hc, hrx, hry, htilt, ri + 0.28, ri + 2.74, 16, COL_WHITE)
	_append_arc(_fg_pts, _fg_col, hc, hrx, hry, htilt, ri + 3.42, ri + 5.88, 16, COL_WHITE)
	_append_arc(_mid_pts, _mid_col, hc, hrx * 1.13, hry * 1.13, htilt, ro - 0.52, ro + 1.08, 12, accent_color)
	_append_arc(_mid_pts, _mid_col, hc, hrx * 1.13, hry * 1.13, htilt, ro + 1.80, ro + 3.38, 12, accent_color)
	_append_arc(_mid_pts, _mid_col, hc, hrx * 1.13, hry * 1.13, htilt, ro + 4.12, ro + 5.18, 10, accent_color)
	for ci in range(4):
		var ca: float = float(CARDINAL_ANGLES[ci]) + htilt * 0.6
		var p0 := hc + Vector2(cos(ca) * hrx * 0.80 * ct - sin(ca) * hry * 0.80 * st, cos(ca) * hrx * 0.80 * st + sin(ca) * hry * 0.80 * ct)
		var p1 := hc + Vector2(cos(ca) * hrx * 1.24 * ct - sin(ca) * hry * 1.24 * st, cos(ca) * hrx * 1.24 * st + sin(ca) * hry * 1.24 * ct)
		_thin_pts.append(p0); _thin_pts.append(p1); _thin_col.append(accent_color if (ci % 2 == 0) else COL_WHITE)

	var w_main: float = clampf(stroke_w * 0.82, 4.5, 16.0)
	var w_sep: float = w_main + clampf(stroke_w * 0.34, 2.0, 5.4)
	var w_gold: float = clampf(stroke_w * 0.38, 1.8, 7.2)
	var w_thin: float = clampf(stroke_w * 0.24, 1.3, 4.0)
	_vbatch.begin()
	_vbatch.add_lines(_bg_pts, _bg_col, w_sep, 0.90)
	_vbatch.add_lines(_thin_pts, _thin_col, w_thin, 0.85)
	_vbatch.add_lines(_mid_pts, _mid_col, w_gold, 0.90)
	_vbatch.add_lines(_fg_pts, _fg_col, w_main, 0.95)
	_vbatch.end_and_draw(self)

	# 4 extrémités dorées permanentes + noyau tête
	var halo_r: float = clampf(r_avg * 0.78, 8.0, 28.0)
	if TEX_GOLD_HALO != null:
		var hc_col := Color(1.0, 0.90, 0.66, 0.22)
		draw_texture_rect(TEX_GOLD_HALO, Rect2(hc - Vector2(halo_r, halo_r), Vector2(halo_r * 2.0, halo_r * 2.0)), false, hc_col)
		for tip in [hn_l, hn_r, ft_l, ft_r]:
			var hr: float = halo_r * 0.56
			draw_texture_rect(TEX_GOLD_HALO, Rect2(tip - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, hc_col)
	draw_circle(hc, clampf(r_avg * 0.20, 2.5, 7.5), accent_color)
	var tip_r: float = clampf(hw * 1.06, 3.0, 7.4)
	for tip in [hn_l, hn_r, ft_l, ft_r]:
		draw_circle(tip, tip_r, accent_color)
	draw_circle(hp, clampf(hw * 0.60, 2.0, 4.2), Color(accent_color.r, accent_color.g, accent_color.b, 0.78))
	draw_circle(sh, clampf(hw * 0.60, 2.0, 4.2), Color(accent_color.r, accent_color.g, accent_color.b, 0.78))
