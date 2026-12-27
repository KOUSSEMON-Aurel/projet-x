class_name FixedCurvedRig
extends Node2D

## Squelette Fixe 11-Points à Membres Courbes Souples (Test 1 — Zéro mutation de topologie).
## Anatomie 100 % invariante sur chaque frame :
##   - 1 Tête elliptique (cx, cy, rx, ry, tilt)
##   - 1 Colonne quadratique (neck -> mid_spine -> hip)
##   - 2 Bras quadratiques (shoulder -> el_L/R -> hand_L/R)
##   - 2 Jambes quadratiques (hip -> kn_L/R -> foot_L/R)
##   - Canal optionnel smear_arcs (arcs balayés additifs sur 1 frame rapide, sans jamais effacer la tête).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")

enum VizMode {
	SUPERPOSED_LR = 0,   # REF assombrie + Squelette Cyan (G) / Magenta (D) / Or (Tête-Colonne) + 11 poignées
	ASTROLABE_FIXED = 1, # Astrolabe constant blanc/or (rubans Bézier continus + 4 extrémités dorées fixes)
	ORIGINAL_FIXED = 2,  # Stickman orange #FF6E00 pur issu uniquement des 11 points
}

const COL_LEFT := Color(0.0, 0.90, 1.0, 0.96)       # Cyan vif = Gauche (arm_L, leg_L)
const COL_RIGHT := Color(1.0, 0.18, 0.58, 0.96)     # Magenta vif = Droite (arm_R, leg_R)
const COL_CORE := Color(1.0, 0.84, 0.31, 0.96)      # Or vif = Tête + Colonne
const COL_SMEAR_DIAG := Color(0.55, 1.0, 0.25, 0.45)
const COL_ORANGE := Color(1.0, 0.4314, 0.0, 1.0)
const COL_WHITE := Color(0.97, 0.98, 1.0, 1.0)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)
const COL_SEP := Color(0.01, 0.012, 0.02, 0.92)
const CARDINAL_ANGLES := [0.0, PI * 0.5, PI, PI * 1.5]

var viz_mode: int = VizMode.SUPERPOSED_LR
var ring_phase: float = 0.0
var is_pinned_frame: bool = false
var is_hold_frame: bool = false
var selected_handle: int = -1

# Les 11 points canoniques (coordonnées écran 1280x720)
var head_c := Vector2(640.0, 300.0)
var head_rx: float = 24.0
var head_ry: float = 24.0
var head_tilt: float = 0.0
var stroke_w: float = 9.0

var p_neck := Vector2(640.0, 326.0)
var p_mid := Vector2(640.0, 355.0)
var p_hip := Vector2(640.0, 386.0)
var p_el_l := Vector2(616.0, 354.0)
var p_hand_l := Vector2(598.0, 382.0)
var p_el_r := Vector2(664.0, 354.0)
var p_hand_r := Vector2(682.0, 382.0)
var p_kn_l := Vector2(624.0, 424.0)
var p_foot_l := Vector2(612.0, 464.0)
var p_kn_r := Vector2(656.0, 424.0)
var p_foot_r := Vector2(668.0, 464.0)

# Canal smear séparé : [{from_pt, ctrl_pt, to_pt, width, limb}]
var smear_arcs: Array = []

# Pelure d'oignon optionnelle (prev/next poses en mode éditeur)
var onion_prev: Dictionary = {}
var onion_next: Dictionary = {}
var show_onion: bool = false

var _vbatch = VEC_BATCH_SCRIPT.new()
var _bg_pts := PackedVector2Array()
var _bg_col := PackedColorArray()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func get_shoulder_anchor() -> Vector2:
	return p_neck.lerp(p_mid, 0.28)


func get_handle_positions() -> PackedVector2Array:
	return PackedVector2Array([
		head_c, p_neck, p_mid, p_hip,
		p_el_l, p_hand_l, p_el_r, p_hand_r,
		p_kn_l, p_foot_l, p_kn_r, p_foot_r,
	])


func get_handle_names() -> PackedStringArray:
	return PackedStringArray([
		"head_c", "neck", "mid_spine", "hip",
		"el_L", "hand_L", "el_R", "hand_R",
		"kn_L", "foot_L", "kn_R", "foot_R",
	])


func set_handle_position(idx: int, pos: Vector2) -> void:
	match idx:
		0: head_c = pos
		1: p_neck = pos
		2: p_mid = pos
		3: p_hip = pos
		4: p_el_l = pos
		5: p_hand_l = pos
		6: p_el_r = pos
		7: p_hand_r = pos
		8: p_kn_l = pos
		9: p_foot_l = pos
		10: p_kn_r = pos
		11: p_foot_r = pos
	queue_redraw()


func swap_arms_lr() -> void:
	var te: Vector2 = p_el_l; p_el_l = p_el_r; p_el_r = te
	var th: Vector2 = p_hand_l; p_hand_l = p_hand_r; p_hand_r = th
	queue_redraw()


func swap_legs_lr() -> void:
	var tk: Vector2 = p_kn_l; p_kn_l = p_kn_r; p_kn_r = tk
	var tf: Vector2 = p_foot_l; p_foot_l = p_foot_r; p_foot_r = tf
	queue_redraw()


func from_dict(d: Dictionary) -> void:
	head_c = Vector2(float(d.get("head_cx", 640.0)), float(d.get("head_cy", 300.0)))
	head_rx = maxf(3.0, float(d.get("head_rx", 24.0)))
	head_ry = maxf(3.0, float(d.get("head_ry", 24.0)))
	head_tilt = float(d.get("head_tilt", 0.0))
	stroke_w = clampf(float(d.get("stroke_w", 9.0)), 2.2, 22.0)
	p_neck = _v2(d, "neck", head_c + Vector2(0, head_ry))
	p_mid = _v2(d, "mid_spine", p_neck + Vector2(0, head_ry * 1.1))
	p_hip = _v2(d, "hip", p_mid + Vector2(0, head_ry * 1.1))
	p_el_l = _v2(d, "el_L", p_neck + Vector2(-20, 25))
	p_hand_l = _v2(d, "hand_L", p_el_l + Vector2(-18, 25))
	p_el_r = _v2(d, "el_R", p_neck + Vector2(20, 25))
	p_hand_r = _v2(d, "hand_R", p_el_r + Vector2(18, 25))
	p_kn_l = _v2(d, "kn_L", p_hip + Vector2(-14, 34))
	p_foot_l = _v2(d, "foot_L", p_kn_l + Vector2(-10, 34))
	p_kn_r = _v2(d, "kn_R", p_hip + Vector2(14, 34))
	p_foot_r = _v2(d, "foot_R", p_kn_r + Vector2(10, 34))
	is_hold_frame = bool(d.get("is_hold", false))
	smear_arcs = d.get("smear_arcs", [])
	queue_redraw()


func to_dict() -> Dictionary:
	return {
		"head_cx": snappedf(head_c.x, 0.05),
		"head_cy": snappedf(head_c.y, 0.05),
		"head_rx": snappedf(head_rx, 0.05),
		"head_ry": snappedf(head_ry, 0.05),
		"head_tilt": snappedf(head_tilt, 0.001),
		"stroke_w": snappedf(stroke_w, 0.05),
		"neck": [snappedf(p_neck.x, 0.05), snappedf(p_neck.y, 0.05)],
		"mid_spine": [snappedf(p_mid.x, 0.05), snappedf(p_mid.y, 0.05)],
		"hip": [snappedf(p_hip.x, 0.05), snappedf(p_hip.y, 0.05)],
		"el_L": [snappedf(p_el_l.x, 0.05), snappedf(p_el_l.y, 0.05)],
		"hand_L": [snappedf(p_hand_l.x, 0.05), snappedf(p_hand_l.y, 0.05)],
		"el_R": [snappedf(p_el_r.x, 0.05), snappedf(p_el_r.y, 0.05)],
		"hand_R": [snappedf(p_hand_r.x, 0.05), snappedf(p_hand_r.y, 0.05)],
		"kn_L": [snappedf(p_kn_l.x, 0.05), snappedf(p_kn_l.y, 0.05)],
		"foot_L": [snappedf(p_foot_l.x, 0.05), snappedf(p_foot_l.y, 0.05)],
		"kn_R": [snappedf(p_kn_r.x, 0.05), snappedf(p_kn_r.y, 0.05)],
		"foot_R": [snappedf(p_foot_r.x, 0.05), snappedf(p_foot_r.y, 0.05)],
		"is_hold": is_hold_frame,
		"smear_arcs": smear_arcs,
	}


static func _v2(d: Dictionary, key: String, fallback: Vector2) -> Vector2:
	if d.has(key) and d[key] is Array and (d[key] as Array).size() >= 2:
		var arr: Array = d[key]
		return Vector2(float(arr[0]), float(arr[1]))
	return fallback


static func _sample_quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 10) -> PackedVector2Array:
	## Passe par p1 au milieu (t=0.5) via contrôle Bézier exact ctrl = 2*p1 - 0.5*(p0+p2)
	## afin que les poignées coude/genou/milieu-dos soient exactement SUR la courbe !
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


func _draw_onion(d: Dictionary, tint: Color) -> void:
	if d.is_empty():
		return
	var hc := Vector2(float(d.get("head_cx", 0)), float(d.get("head_cy", 0)))
	var hrx: float = float(d.get("head_rx", 20.0))
	var nk := _v2(d, "neck", hc); var md := _v2(d, "mid_spine", nk); var hp := _v2(d, "hip", md)
	var sh: Vector2 = nk.lerp(md, 0.28)
	draw_arc(hc, hrx, 0.0, TAU, 20, tint, 2.0, true)
	for triplet in [
		[nk, md, hp],
		[sh, _v2(d, "el_L", sh), _v2(d, "hand_L", sh)],
		[sh, _v2(d, "el_R", sh), _v2(d, "hand_R", sh)],
		[hp, _v2(d, "kn_L", hp), _v2(d, "foot_L", hp)],
		[hp, _v2(d, "kn_R", hp), _v2(d, "foot_R", hp)],
	]:
		var curve: PackedVector2Array = _sample_quad_bezier(triplet[0], triplet[1], triplet[2], 8)
		draw_polyline(curve, tint, 2.2, true)


func _draw_smear_arcs(col: Color) -> void:
	for sm in smear_arcs:
		if not (sm is Dictionary):
			continue
		var f_pt: Vector2 = _v2(sm, "from_pt", Vector2.ZERO)
		var c_pt: Vector2 = _v2(sm, "ctrl_pt", Vector2.ZERO)
		var t_pt: Vector2 = _v2(sm, "to_pt", Vector2.ZERO)
		var sw: float = maxf(3.0, float(sm.get("width", stroke_w * 1.4)))
		var curve: PackedVector2Array = _sample_quad_bezier(f_pt, c_pt, t_pt, 10)
		_draw_ribbon_poly(curve, sw * 0.5, col)


func _draw() -> void:
	if show_onion and viz_mode == VizMode.SUPERPOSED_LR:
		_draw_onion(onion_prev, Color(1.0, 0.35, 0.35, 0.32))
		_draw_onion(onion_next, Color(0.35, 1.0, 0.45, 0.32))

	var sh: Vector2 = get_shoulder_anchor()
	var c_spine: PackedVector2Array = _sample_quad_bezier(p_neck, p_mid, p_hip, 10)
	var c_arm_l: PackedVector2Array = _sample_quad_bezier(sh, p_el_l, p_hand_l, 10)
	var c_arm_r: PackedVector2Array = _sample_quad_bezier(sh, p_el_r, p_hand_r, 10)
	var c_leg_l: PackedVector2Array = _sample_quad_bezier(p_hip, p_kn_l, p_foot_l, 10)
	var c_leg_r: PackedVector2Array = _sample_quad_bezier(p_hip, p_kn_r, p_foot_r, 10)
	var hw: float = stroke_w * 0.5

	if viz_mode == VizMode.SUPERPOSED_LR:
		# Mode audit : Cyan = Gauche, Magenta = Droite, Or = Tête & Colonne, Vert = Smear
		_draw_smear_arcs(COL_SMEAR_DIAG)
		_draw_ribbon_poly(c_leg_l, hw * 0.55, COL_LEFT)
		_draw_ribbon_poly(c_arm_l, hw * 0.55, COL_LEFT)
		_draw_ribbon_poly(c_spine, hw * 0.62, COL_CORE)
		_draw_ribbon_poly(c_leg_r, hw * 0.55, COL_RIGHT)
		_draw_ribbon_poly(c_arm_r, hw * 0.55, COL_RIGHT)

		_fg_pts.clear(); _fg_col.clear()
		_append_arc(_fg_pts, _fg_col, head_c, head_rx, head_ry, head_tilt, 0.0, TAU, 28, COL_CORE)
		_vbatch.begin()
		_vbatch.add_lines(_fg_pts, _fg_col, maxf(2.6, stroke_w * 0.45), 0.9)
		_vbatch.end_and_draw(self)

		# Poignées des 11 points (plus tête)
		var handles: PackedVector2Array = get_handle_positions()
		for hi in range(handles.size()):
			var hc: Color = COL_CORE
			if hi in [4, 5, 8, 9]:
				hc = COL_LEFT
			elif hi in [6, 7, 10, 11]:
				hc = COL_RIGHT
			var r_dot: float = 6.0 if hi == selected_handle else (4.5 if hi in [0, 5, 7, 9, 11] else 3.4)
			draw_circle(handles[hi], r_dot + 1.5, Color(0, 0, 0, 0.85))
			draw_circle(handles[hi], r_dot, Color.WHITE if hi == selected_handle else hc)
		return

	if viz_mode == VizMode.ORIGINAL_FIXED:
		_draw_smear_arcs(Color(COL_ORANGE.r, COL_ORANGE.g, COL_ORANGE.b, 0.62))
		for curve in [c_leg_l, c_arm_l, c_spine, c_leg_r, c_arm_r]:
			_draw_ribbon_poly(curve, hw, COL_ORANGE)
		_fg_pts.clear(); _fg_col.clear()
		_append_arc(_fg_pts, _fg_col, head_c, head_rx, head_ry, head_tilt, 0.0, TAU, 28, COL_ORANGE)
		_vbatch.begin()
		_vbatch.add_lines(_fg_pts, _fg_col, stroke_w, 0.95)
		_vbatch.end_and_draw(self)
		return

	# Mode ASTROLABE_FIXED : Topologie 100 % constante, membres courbes pleins, 4 extrémités dorées fixes
	_draw_smear_arcs(Color(0.96, 0.90, 0.76, 0.48))
	var r_avg: float = 0.5 * (head_rx + head_ry)
	var use_sep: bool = r_avg >= 7.5
	var hw_sep: float = hw * 1.36

	# Passe séparation sombre (contraste sur équations blanches)
	if use_sep:
		for curve in [c_leg_l, c_arm_l, c_spine, c_leg_r, c_arm_r]:
			_draw_ribbon_poly(curve, hw_sep, COL_SEP)

	# Membres arrière légèrement adoucis (88% blanc bleuté) vs avant 100% blanc craie -> lecture L/R immédiate !
	var col_back := Color(0.84, 0.88, 0.95, 1.0)
	_draw_ribbon_poly(c_leg_l, hw * 0.96, col_back)
	_draw_ribbon_poly(c_arm_l, hw * 0.96, col_back)
	_draw_ribbon_poly(c_spine, hw, COL_WHITE)
	_draw_ribbon_poly(c_leg_r, hw, COL_WHITE)
	_draw_ribbon_poly(c_arm_r, hw, COL_WHITE)

	# Filet doré subtil dans la colonne
	_thin_pts.clear(); _thin_col.clear()
	_bg_pts.clear(); _bg_col.clear()
	_mid_pts.clear(); _mid_col.clear()
	_fg_pts.clear(); _fg_col.clear()
	var g_soft := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.44)
	for si in range(c_spine.size() - 1):
		_thin_pts.append(c_spine[si]); _thin_pts.append(c_spine[si + 1]); _thin_col.append(g_soft)

	# Tête Astrolabe ouverte double-arc épousant (head_rx, head_ry, head_tilt)
	var ct: float = cos(head_tilt); var st: float = sin(head_tilt)
	if use_sep:
		var ipoly := PackedVector2Array()
		for ei in range(20):
			var ea: float = TAU * float(ei) / 20.0
			var lx: float = cos(ea) * head_rx * 0.80
			var ly: float = sin(ea) * head_ry * 0.80
			ipoly.append(head_c + Vector2(lx * ct - ly * st, lx * st + ly * ct))
		draw_colored_polygon(ipoly, Color(0.0, 0.0, 0.0, 0.48))

	var ri: float = ring_phase
	var ro: float = -ring_phase * 0.72
	if use_sep:
		_append_arc(_bg_pts, _bg_col, head_c, head_rx, head_ry, head_tilt, ri + 0.24, ri + 2.78, 14, COL_SEP)
		_append_arc(_bg_pts, _bg_col, head_c, head_rx, head_ry, head_tilt, ri + 3.38, ri + 5.92, 14, COL_SEP)
	_append_arc(_fg_pts, _fg_col, head_c, head_rx, head_ry, head_tilt, ri + 0.28, ri + 2.74, 14, COL_WHITE)
	_append_arc(_fg_pts, _fg_col, head_c, head_rx, head_ry, head_tilt, ri + 3.42, ri + 5.88, 14, COL_WHITE)
	_append_arc(_mid_pts, _mid_col, head_c, head_rx * 1.13, head_ry * 1.13, head_tilt, ro - 0.52, ro + 1.08, 10, COL_GOLD)
	_append_arc(_mid_pts, _mid_col, head_c, head_rx * 1.13, head_ry * 1.13, head_tilt, ro + 1.80, ro + 3.38, 10, COL_GOLD)
	_append_arc(_mid_pts, _mid_col, head_c, head_rx * 1.13, head_ry * 1.13, head_tilt, ro + 4.12, ro + 5.18, 8, COL_GOLD)
	for ci in range(4):
		var ca: float = float(CARDINAL_ANGLES[ci]) + head_tilt * 0.6
		var p0 := head_c + Vector2(cos(ca) * head_rx * 0.80 * ct - sin(ca) * head_ry * 0.80 * st, cos(ca) * head_rx * 0.80 * st + sin(ca) * head_ry * 0.80 * ct)
		var p1 := head_c + Vector2(cos(ca) * head_rx * 1.24 * ct - sin(ca) * head_ry * 1.24 * st, cos(ca) * head_rx * 1.24 * st + sin(ca) * head_ry * 1.24 * ct)
		_thin_pts.append(p0); _thin_pts.append(p1); _thin_col.append(COL_GOLD if (ci % 2 == 0) else COL_WHITE)

	var w_main: float = clampf(stroke_w * 0.84, maxf(1.2, r_avg * 0.34), 15.5)
	var w_sep: float = w_main + clampf(stroke_w * 0.36, 1.2, 5.2)
	var w_gold: float = clampf(stroke_w * 0.42, 0.9, 7.5)
	var w_thin: float = clampf(stroke_w * 0.28, 0.8, 4.2)
	_vbatch.begin()
	if use_sep:
		_vbatch.add_lines(_bg_pts, _bg_col, w_sep, 0.90)
	_vbatch.add_lines(_thin_pts, _thin_col, w_thin, 0.85)
	_vbatch.add_lines(_mid_pts, _mid_col, w_gold, 0.90)
	_vbatch.add_lines(_fg_pts, _fg_col, w_main, 0.95)
	_vbatch.end_and_draw(self)

	# 4 extrémités dorées PERMANENTES (jamais de disparition ni de saut !) + noyau tête
	var halo_r: float = clampf(r_avg * 0.85, 5.0, 26.0)
	if TEX_GOLD_HALO != null and r_avg >= 7.0:
		var hc := Color(1.0, 0.90, 0.66, 0.24)
		draw_texture_rect(TEX_GOLD_HALO, Rect2(head_c - Vector2(halo_r, halo_r), Vector2(halo_r * 2.0, halo_r * 2.0)), false, hc)
		for tip in [p_hand_l, p_hand_r, p_foot_l, p_foot_r]:
			var hr: float = halo_r * 0.62
			draw_texture_rect(TEX_GOLD_HALO, Rect2(tip - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, hc)
	draw_circle(head_c, clampf(r_avg * 0.22, 1.6, 7.5), COL_GOLD)
	var tip_r: float = clampf(hw * 1.12, 1.8, 7.2)
	for tip in [p_hand_l, p_hand_r, p_foot_l, p_foot_r]:
		draw_circle(tip, tip_r, COL_GOLD)
	draw_circle(p_hip, clampf(hw * 0.65, 1.4, 4.2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.82))
	draw_circle(sh, clampf(hw * 0.65, 1.4, 4.2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.82))
