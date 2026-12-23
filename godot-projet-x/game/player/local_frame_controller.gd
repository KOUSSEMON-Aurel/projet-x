class_name LocalFrameController
extends Node2D

## Rendu du Repère Local doré (O', i, j, k, v) et des épures d'action brèves (0.22–0.30 s) :
## - Vecteur v = Δx·i + Δy·j + triangle rectangle pointillé + silhouette fantôme bleu-ardoise #5C7394
## - Inversion j -> -j (mini-repère + flèche courbe 180°)
## - Glissement k ∈ {-1, 0, +1}
## - Rotation complexe ×i (arc gradué 90° + symbole ×i + onde)
## - Repère de Frenet (T, N) sur courbes d'Analyse et anneaux Polaires
## - Micro-réglette 4D w ∈ [-1, +1] près du héros pendant le réglage
## - Arcs d'attaque haut/bas (pogo) et traînée de projection éclair Vecteur v.

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const FONT_MATH: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_DARK_PILL := Color(0.018, 0.026, 0.052, 0.88)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.78)
const COL_ANA := Color(0.431, 0.839, 0.659, 0.94)
const COL_TRI := Color(0.431, 0.776, 0.902, 0.94)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.96)
const COL_TOPO := Color(0.490, 0.910, 0.847, 0.96)

# Vecteur v visée
var vector_aim_active: bool = false
var vector_origin := Vector2.ZERO
var vector_target := Vector2.ZERO
var vector_ratio: float = 0.0
var ghost_pose := PackedVector2Array()
var _has_ghost_pose: bool = false
var ghost_facing: float = 1.0

# Traînée de projection v (0.18 s)
var _streak_t: float = 0.0
var _streak_a := Vector2.ZERO
var _streak_b := Vector2.ZERO

# Épure inversion j -> -j (0.30 s)
var _j_flip_t: float = 0.0
var _j_flip_pos := Vector2.ZERO
var _j_flip_sign: float = -1.0

# Épure glissement k (0.26 s)
var _k_shift_t: float = 0.0
var _k_shift_pos := Vector2.ZERO
var _k_shift_dir: int = -1

# Épure rotation ×i (0.28 s)
var _rot_i_t: float = 0.0
var _rot_i_pos := Vector2.ZERO
var _rot_i_radius: float = 220.0

# Épure attaque verticale (pogo / haut) + rebond Pogo + portail Möbius
var _vert_atk_t: float = 0.0
var _vert_atk_pos := Vector2.ZERO
var _vert_atk_dir: float = 1.0 # +1 bas (pogo), -1 haut
var _pogo_reb_t: float = 0.0
var _pogo_reb_pos := Vector2.ZERO
var _portal_fx_t: float = 0.0
var _portal_src := Vector2.ZERO
var _portal_dst := Vector2.ZERO

# Repère de Frenet (T, N) actif sur courbe/polaire
var frenet_active: bool = false
var frenet_pos := Vector2.ZERO
var frenet_t := Vector2.RIGHT
var frenet_n := Vector2.UP
var frenet_col: Color = COL_ANA

# Micro-réglette 4D w
var w_gauge_timer: float = 0.0
var w_value: float = 0.0
var w_anchor := Vector2.ZERO

# Lien magnétique vers opérateur saisissable (rayon 210 px)
var tether_active: bool = false
var tether_origin := Vector2.ZERO
var tether_target := Vector2.ZERO
var tether_color: Color = COL_GOLD

# Arc / rayon de visée opérateur + réticule de verrouillage + aperçu formule AvM
var aim_arc_active: bool = false
var aim_arc_origin := Vector2.ZERO
var aim_arc_dir := Vector2.RIGHT
var aim_arc_color: Color = COL_GOLD
var aim_arc_locked: bool = false
var aim_arc_lock_pos := Vector2.ZERO
var aim_arc_slowmo_ratio: float = 0.0
var aim_preview_text: String = ""
var aim_preview_pos := Vector2.ZERO
var aim_preview_color: Color = COL_GOLD
var _anim_t: float = 0.0

var _vbatch = VEC_BATCH_SCRIPT.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func _ready() -> void:
	z_index = 9
	top_level = true
	ghost_pose.resize(16)
	_has_ghost_pose = false


func set_ghost_pose(src_pose: PackedVector2Array, facing_val: float, pivot_rot: float = 0.0) -> void:
	ghost_facing = facing_val
	if src_pose.size() < 16:
		_has_ghost_pose = false
		return
	if ghost_pose.size() != 16:
		ghost_pose.resize(16)
	var use_rot: bool = absf(pivot_rot) > 0.02
	var cr: float = cos(pivot_rot) if use_rot else 1.0
	var sr: float = sin(pivot_rot) if use_rot else 0.0
	for i in range(16):
		var p: Vector2 = src_pose[i]
		if use_rot:
			var rel := p - Vector2(0.0, -44.0)
			ghost_pose[i] = Vector2(rel.x * cr - rel.y * sr, rel.x * sr + rel.y * cr - 44.0)
		else:
			ghost_pose[i] = p
	_has_ghost_pose = true


func trigger_pogo_rebound(pos: Vector2) -> void:
	_pogo_reb_pos = pos
	_pogo_reb_t = 0.20


func trigger_portal_flash(src_pos: Vector2, dst_pos: Vector2) -> void:
	_portal_src = src_pos
	_portal_dst = dst_pos
	_portal_fx_t = 0.26


func trigger_vector_streak(a: Vector2, b: Vector2) -> void:
	_streak_a = a
	_streak_b = b
	_streak_t = 0.18


func trigger_j_flip(pos: Vector2, new_sign: float) -> void:
	_j_flip_pos = pos
	_j_flip_sign = new_sign
	_j_flip_t = 0.30


func trigger_k_shift(pos: Vector2, dir_k: int) -> void:
	_k_shift_pos = pos
	_k_shift_dir = dir_k
	_k_shift_t = 0.26


func trigger_complex_rot(pos: Vector2, radius: float) -> void:
	_rot_i_pos = pos
	_rot_i_radius = radius
	_rot_i_t = 0.28


func trigger_vertical_attack(pos: Vector2, dir_y: float) -> void:
	_vert_atk_pos = pos
	_vert_atk_dir = dir_y
	_vert_atk_t = 0.18


func show_w_gauge(val: float, anchor: Vector2) -> void:
	w_value = val
	w_anchor = anchor
	w_gauge_timer = 1.6


func set_pickup_tether(active: bool, origin: Vector2 = Vector2.ZERO, target: Vector2 = Vector2.ZERO, col: Color = COL_GOLD) -> void:
	tether_active = active
	if active:
		tether_origin = origin
		tether_target = target
		tether_color = col


func set_aim_trajectory(active: bool, origin: Vector2 = Vector2.ZERO, dir: Vector2 = Vector2.RIGHT, col: Color = COL_GOLD, locked: bool = false, lock_pos: Vector2 = Vector2.ZERO, slowmo_ratio: float = 0.0) -> void:
	aim_arc_active = active
	if active:
		aim_arc_origin = origin
		aim_arc_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
		aim_arc_color = col
		aim_arc_locked = locked
		aim_arc_lock_pos = lock_pos
		aim_arc_slowmo_ratio = clampf(slowmo_ratio, 0.0, 1.0)
	else:
		aim_arc_locked = false
		aim_arc_slowmo_ratio = 0.0
		aim_preview_text = ""


func set_aim_preview_text(txt: String, world_pos: Vector2 = Vector2.ZERO, col: Color = COL_GOLD) -> void:
	aim_preview_text = txt
	if world_pos != Vector2.ZERO:
		aim_preview_pos = world_pos
	aim_preview_color = col


func step_visuals(delta: float, hero_pos: Vector2) -> void:
	_anim_t += delta
	w_anchor = hero_pos + Vector2(0.0, 26.0)
	var dirty: bool = vector_aim_active or frenet_active or tether_active or aim_arc_active or not aim_preview_text.is_empty()
	if _streak_t > 0.0:
		_streak_t = maxf(0.0, _streak_t - delta)
		dirty = true
	if _j_flip_t > 0.0:
		_j_flip_t = maxf(0.0, _j_flip_t - delta)
		dirty = true
	if _k_shift_t > 0.0:
		_k_shift_t = maxf(0.0, _k_shift_t - delta)
		dirty = true
	if _rot_i_t > 0.0:
		_rot_i_t = maxf(0.0, _rot_i_t - delta)
		dirty = true
	if _vert_atk_t > 0.0:
		_vert_atk_t = maxf(0.0, _vert_atk_t - delta)
		dirty = true
	if _pogo_reb_t > 0.0:
		_pogo_reb_t = maxf(0.0, _pogo_reb_t - delta)
		dirty = true
	if _portal_fx_t > 0.0:
		_portal_fx_t = maxf(0.0, _portal_fx_t - delta)
		dirty = true
	if w_gauge_timer > 0.0:
		w_gauge_timer = maxf(0.0, w_gauge_timer - delta)
		dirty = true
	if dirty or _fg_pts.size() > 0 or _thin_pts.size() > 0:
		queue_redraw()


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _arrow(a: Vector2, b: Vector2, c: Color, head_len: float = 8.0) -> void:
	var d: Vector2 = b - a
	if d.length_squared() < 4.0:
		return
	var nd: Vector2 = d.normalized()
	var np := Vector2(-nd.y, nd.x)
	_push(_fg_pts, _fg_col, a, b, c)
	_push(_fg_pts, _fg_col, b - nd * head_len + np * (head_len * 0.5), b, c)
	_push(_fg_pts, _fg_col, b - nd * head_len - np * (head_len * 0.5), b, c)


func _dashed(a: Vector2, b: Vector2, dash: float, gap: float, c: Color) -> void:
	var d: Vector2 = b - a
	var total: float = d.length()
	if total < 1.0:
		return
	var nd: Vector2 = d / total
	var cur: float = 0.0
	while cur < total:
		var nxt: float = minf(total, cur + dash)
		_push(_thin_pts, _thin_col, a + nd * cur, a + nd * nxt, c)
		cur += dash + gap


func _arc(pts: PackedVector2Array, cols: PackedColorArray, c: Vector2, r: float, a0: float, a1: float, steps: int, col: Color) -> void:
	var prev := c + Vector2(cos(a0), sin(a0)) * r
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := c + Vector2(cos(a), sin(a)) * r
		_push(pts, cols, prev, cur, col)
		prev = cur


func _ghost_half_limb(a: Vector2, b: Vector2, col: Color, is_front: bool) -> void:
	# Reproduit fidèlement le motif de tirets variés d'AstrolabeHeroRig (1 long trait + espace net + 1 micro-tiret)
	var d := b - a
	var l: float = d.length()
	if l < 2.0:
		return
	var p0: Vector2 = a.lerp(b, 0.06)
	var p1: Vector2 = a.lerp(b, 0.64)
	var p2: Vector2 = a.lerp(b, 0.76)
	var p3: Vector2 = a.lerp(b, 0.94)
	if is_front:
		_push(_fg_pts, _fg_col, p0, p1, col)
		_push(_fg_pts, _fg_col, p2, p3, col)
	else:
		_push(_thin_pts, _thin_col, p0, p1, col)
		_push(_thin_pts, _thin_col, p2, p3, col)


func _draw_ghost_astrolabe(origin: Vector2, col: Color) -> void:
	var c_front: Color = col.lerp(COL_WHITE, 0.22)
	c_front.a = 0.88
	var c_back := Color(col.r, col.g, col.b, 0.48)
	var c_gold := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72)
	var head_c: Vector2
	if _has_ghost_pose and ghost_pose.size() >= 16:
		# Membres arrière (plus fins/sombres)
		_ghost_half_limb(origin + ghost_pose[13], origin + ghost_pose[14], c_back, false)
		_ghost_half_limb(origin + ghost_pose[14], origin + ghost_pose[15], c_back, false)
		_ghost_half_limb(origin + ghost_pose[7], origin + ghost_pose[8], c_back, false)
		_ghost_half_limb(origin + ghost_pose[8], origin + ghost_pose[9], c_back, false)
		# Colonne & membres avant (nets, tirets variés)
		_ghost_half_limb(origin + ghost_pose[0], origin + ghost_pose[1], c_front, true)
		_ghost_half_limb(origin + ghost_pose[1], origin + ghost_pose[2], c_front, true)
		_ghost_half_limb(origin + ghost_pose[10], origin + ghost_pose[11], c_front, true)
		_ghost_half_limb(origin + ghost_pose[11], origin + ghost_pose[12], c_front, true)
		_ghost_half_limb(origin + ghost_pose[4], origin + ghost_pose[5], c_front, true)
		_ghost_half_limb(origin + ghost_pose[5], origin + ghost_pose[6], c_front, true)
		# Petits points d'extrémité dorés fantômes
		for tip_i in [6, 9, 12, 15]:
			var tp: Vector2 = origin + ghost_pose[tip_i]
			_push(_fg_pts, _fg_col, tp + Vector2(-1.6, 0), tp + Vector2(1.6, 0), c_gold)
		head_c = origin + ghost_pose[3]
	else:
		# Pose Astrolabe athlétique de repli (jamais de stickman raide)
		var f: float = ghost_facing
		_ghost_half_limb(origin + Vector2(-4 * f, -38), origin + Vector2(-9 * f, -20), c_back, false)
		_ghost_half_limb(origin + Vector2(-9 * f, -20), origin + Vector2(-11 * f, -2), c_back, false)
		_ghost_half_limb(origin + Vector2(3 * f, -38), origin + Vector2(10 * f, -20), c_front, true)
		_ghost_half_limb(origin + Vector2(10 * f, -20), origin + Vector2(7 * f, -2), c_front, true)
		_ghost_half_limb(origin + Vector2(0, -38), origin + Vector2(3 * f, -63), c_front, true)
		_ghost_half_limb(origin + Vector2(3 * f, -61), origin + Vector2(13 * f, -52), c_front, true)
		_ghost_half_limb(origin + Vector2(13 * f, -52), origin + Vector2(19 * f, -42), c_front, true)
		_ghost_half_limb(origin + Vector2(1 * f, -61), origin + Vector2(-9 * f, -50), c_back, false)
		_ghost_half_limb(origin + Vector2(-9 * f, -50), origin + Vector2(-13 * f, -39), c_back, false)
		head_c = origin + Vector2(4 * f, -76)

	# Tête Astrolabe 2 anneaux brisés + 4 traits cardinaux + point focal doré
	_arc(_fg_pts, _fg_col, head_c, 10.6, -2.15, -0.35, 8, c_front)
	_arc(_fg_pts, _fg_col, head_c, 10.6, 0.85, 2.55, 8, c_front)
	_arc(_thin_pts, _thin_col, head_c, 7.2, -0.85, 1.35, 7, c_gold)
	_arc(_thin_pts, _thin_col, head_c, 7.2, 2.25, 4.35, 7, c_gold)
	for ci in range(4):
		var cd := Vector2.from_angle(float(ci) * PI * 0.5)
		_push(_thin_pts, _thin_col, head_c + cd * 11.4, head_c + cd * 14.5, c_gold)
	_push(_fg_pts, _fg_col, head_c + Vector2(-1.6, 0), head_c + Vector2(1.6, 0), c_gold)
	# Petit cercle d'atterrissage doré au pied + repère fin
	_arc(_fg_pts, _fg_col, origin, 10.5, 0.0, TAU, 16, COL_GOLD)
	_push(_thin_pts, _thin_col, origin + Vector2(-15.0, 0.0), origin + Vector2(15.0, 0.0), c_gold)
	_push(_thin_pts, _thin_col, origin + Vector2(0.0, -5.0), origin + Vector2(0.0, 5.0), c_gold)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()

	# 1. Repère de Frenet (T, N)
	if frenet_active:
		_arrow(frenet_pos, frenet_pos + frenet_t * 38.0, frenet_col, 6.5)
		_arrow(frenet_pos, frenet_pos + frenet_n * 38.0, COL_GOLD, 6.5)
		# Graduations mi-vecteur + petit carré d'angle droit
		var t_mid := frenet_pos + frenet_t * 19.0
		var n_mid := frenet_pos + frenet_n * 19.0
		_push(_thin_pts, _thin_col, t_mid - frenet_n * 2.5, t_mid + frenet_n * 2.5, Color(frenet_col.r, frenet_col.g, frenet_col.b, 0.72))
		_push(_thin_pts, _thin_col, n_mid - frenet_t * 2.5, n_mid + frenet_t * 2.5, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72))
		var sq: float = 7.0
		var c0 := frenet_pos + frenet_t * sq
		var c1 := c0 + frenet_n * sq
		var c2 := frenet_pos + frenet_n * sq
		_push(_thin_pts, _thin_col, c0, c1, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.7))
		_push(_thin_pts, _thin_col, c1, c2, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.7))

	# 2. Visée Vecteur v = Δx·i + Δy·j + triangle rectangle + fantôme bleu-ardoise #5C7394
	if vector_aim_active:
		var o := vector_origin
		var t := vector_target
		var corner := Vector2(t.x, o.y)
		# Mini-repère local (O', i, j) + losange origine net
		_arrow(o, o + Vector2(30.0, 0.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78), 5.5)
		_arrow(o, o + Vector2(0.0, -30.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78), 5.5)
		_push(_fg_pts, _fg_col, o + Vector2(0.0, -3.5), o + Vector2(3.5, 0.0), COL_GOLD)
		_push(_fg_pts, _fg_col, o + Vector2(3.5, 0.0), o + Vector2(0.0, 3.5), COL_GOLD)
		_push(_fg_pts, _fg_col, o + Vector2(0.0, 3.5), o + Vector2(-3.5, 0.0), COL_GOLD)
		_push(_fg_pts, _fg_col, o + Vector2(-3.5, 0.0), o + Vector2(0.0, -3.5), COL_GOLD)
		# Triangle rectangle pointillé (Δx, Δy) + tirets de mesure médians
		var dc := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.85)
		_dashed(o, corner, 6.0, 5.0, dc)
		_dashed(corner, t, 6.0, 5.0, dc)
		if absf(t.x - o.x) > 36.0:
			var mx: float = (o.x + corner.x) * 0.5
			_push(_thin_pts, _thin_col, Vector2(mx, o.y - 3.5), Vector2(mx, o.y + 3.5), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65))
		if absf(t.y - o.y) > 36.0:
			var my: float = (corner.y + t.y) * 0.5
			_push(_thin_pts, _thin_col, Vector2(corner.x - 3.5, my), Vector2(corner.x + 3.5, my), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65))
		# Petit carré d'angle droit au sommet (t.x, o.y)
		if absf(t.x - o.x) > 14.0 and absf(t.y - o.y) > 14.0:
			var sx: float = -signf(t.x - o.x) * 8.0
			var sy: float = signf(t.y - o.y) * 8.0
			_push(_thin_pts, _thin_col, corner + Vector2(sx, 0), corner + Vector2(sx, sy), COL_GOLD)
			_push(_thin_pts, _thin_col, corner + Vector2(sx, sy), corner + Vector2(0, sy), COL_GOLD)
		# Flèche dorée v
		_arrow(o, t, COL_GOLD, 9.5)
		# Jauge de ralenti autour de O'
		var rem: float = maxf(0.04, 1.0 - vector_ratio)
		_arc(_thin_pts, _thin_col, o, 14.0, -PI * 0.5, -PI * 0.5 + TAU * rem, 16, COL_GOLD)
		# Silhouette fantôme Astrolabe #5C7394 à l'arrivée + cercle d'atterrissage doré au pied
		_draw_ghost_astrolabe(t, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.84))

	# 3. Traînée dorée rétractable de projection v
	if _streak_t > 0.0:
		var u: float = 1.0 - (_streak_t / 0.18)
		var start_p: Vector2 = _streak_a.lerp(_streak_b, u * u)
		var c := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, (1.0 - u) * 0.96)
		var cw := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, (1.0 - u) * 0.82)
		var sd: Vector2 = _streak_b - _streak_a
		var sn: Vector2 = Vector2(-sd.y, sd.x).normalized() if sd.length_squared() > 4.0 else Vector2.UP
		_push(_fg_pts, _fg_col, start_p, _streak_b, c)
		_push(_thin_pts, _thin_col, start_p + sn * 3.0, _streak_b + sn * 3.0, cw)
		_push(_thin_pts, _thin_col, start_p - sn * 3.0, _streak_b - sn * 3.0, cw)
		_arc(_thin_pts, _thin_col, _streak_b, lerpf(6.0, 28.0, u), 0.0, TAU, 14, c)

	# 4. Épure j -> -j (flèche courbe 180° animée)
	if _j_flip_t > 0.0:
		var u: float = 1.0 - (_j_flip_t / 0.30)
		var fade: float = 1.0 - u
		var sweep_u: float = 1.0 - pow(1.0 - minf(1.0, u * 1.8), 2.0)
		var c := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.95)
		_arrow(_j_flip_pos, _j_flip_pos + Vector2(28, 0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.7), 5.0)
		_arrow(_j_flip_pos, _j_flip_pos + Vector2(0, _j_flip_sign * 34.0), c, 6.5)
		var a_start: float = -PI * 0.5 if _j_flip_sign > 0.0 else PI * 0.5
		var a_end: float = lerpf(a_start, a_start + PI * _j_flip_sign, sweep_u)
		_arc(_fg_pts, _fg_col, _j_flip_pos, 26.0, a_start, a_end, 14, c)
		var tip_a: Vector2 = _j_flip_pos + Vector2(cos(a_end), sin(a_end)) * 26.0
		var tang_a: Vector2 = Vector2(-sin(a_end), cos(a_end)) * signf(_j_flip_sign)
		var rad_a := Vector2(cos(a_end), sin(a_end))
		_push(_fg_pts, _fg_col, tip_a, tip_a - tang_a * 6.5 + rad_a * 3.5, c)
		_push(_fg_pts, _fg_col, tip_a, tip_a - tang_a * 6.5 - rad_a * 3.5, c)

	# 5. Épure glissement k ∈ {-1, 0, +1} + ligne de fuite orthogonale
	if _k_shift_t > 0.0:
		var u: float = 1.0 - (_k_shift_t / 0.26)
		var fade: float = 1.0 - u
		var c := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, fade * 0.92).lerp(COL_WHITE, fade * 0.42)
		var r0: float = lerpf(16.0, 38.0, u) if _k_shift_dir > 0 else lerpf(38.0, 16.0, u)
		var k_ctr: Vector2 = _k_shift_pos + Vector2(0.0, -42.0)
		_arc(_fg_pts, _fg_col, k_ctr, r0, 0.0, TAU, 16, c)
		var vdir := Vector2(float(_k_shift_dir) * 26.0, -16.0)
		_push(_thin_pts, _thin_col, k_ctr - vdir, k_ctr + vdir, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, fade * 0.52))
		for ki in [-1, 0, 1]:
			var kp: Vector2 = k_ctr + vdir * (float(ki) * 0.65)
			_push(_thin_pts, _thin_col, kp + Vector2(0.0, -4.0), kp + Vector2(0.0, 4.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * (0.95 if ki == _k_shift_dir else 0.45)))
		_arrow(k_ctr - Vector2(float(_k_shift_dir) * 16.0, -10.0), k_ctr + Vector2(float(_k_shift_dir) * 24.0, -14.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade), 6.0)

	# 6. Épure rotation complexe ×i (arc gradué 90° + angle droit + onde 190 px)
	if _rot_i_t > 0.0:
		var u: float = 1.0 - (_rot_i_t / 0.28)
		var fade: float = 1.0 - u
		var c := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, fade * 0.95)
		var cg := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.92)
		var rad: float = lerpf(36.0, _rot_i_radius, 1.0 - pow(1.0 - u, 2.4))
		_arc(_fg_pts, _fg_col, _rot_i_pos, rad, 0.0, -PI * 0.5, 16, c)
		_arc(_thin_pts, _thin_col, _rot_i_pos, rad, 0.0, TAU, 32, Color(c.r, c.g, c.b, fade * 0.35))
		_arrow(_rot_i_pos, _rot_i_pos + Vector2(44, 0), cg, 6.0)
		_arrow(_rot_i_pos, _rot_i_pos + Vector2(0, -44), cg, 6.0)
		_arc(_fg_pts, _fg_col, _rot_i_pos, 24.0, 0.0, -PI * 0.5, 10, cg)
		_push(_thin_pts, _thin_col, _rot_i_pos + Vector2(9.0, 0.0), _rot_i_pos + Vector2(9.0, -9.0), cg)
		_push(_thin_pts, _thin_col, _rot_i_pos + Vector2(9.0, -9.0), _rot_i_pos + Vector2(0.0, -9.0), cg)
		for ti in [1, 2, 3]:
			var ta: float = -PI * 0.5 * (float(ti) / 4.0)
			var td := Vector2(cos(ta), sin(ta))
			_push(_thin_pts, _thin_col, _rot_i_pos + td * 21.0, _rot_i_pos + td * 27.5, cg)

	# 7. Arc d'attaque verticale (pogo bas + chevron doré 'v' / haut)
	if _vert_atk_t > 0.0:
		var u: float = 1.0 - (_vert_atk_t / 0.18)
		var fade: float = 1.0 - u
		var base_a: float = PI * 0.5 if _vert_atk_dir > 0.0 else -PI * 0.5
		var c_g := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.96)
		var c_w := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.90)
		_arc(_fg_pts, _fg_col, _vert_atk_pos, 34.0, base_a - 1.15, base_a + 1.15, 12, c_g)
		_arc(_thin_pts, _thin_col, _vert_atk_pos, 28.0, base_a - 1.0, base_a + 1.0, 10, c_w)
		if _vert_atk_dir > 0.0:
			var tip_v := _vert_atk_pos + Vector2(0.0, 24.0 + u * 6.0)
			_push(_fg_pts, _fg_col, tip_v + Vector2(-15.0, -14.0), tip_v, c_g)
			_push(_fg_pts, _fg_col, tip_v + Vector2(15.0, -14.0), tip_v, c_g)

	# 7b. Rebond Pogo doré + onde de ressort
	if _pogo_reb_t > 0.0:
		var u: float = 1.0 - (_pogo_reb_t / 0.20)
		var fade: float = 1.0 - u * u
		var c_g := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.95)
		var sp: float = lerpf(14.0, 32.0, u)
		var vt := _pogo_reb_pos + Vector2(0.0, 12.0 + u * 8.0)
		_push(_fg_pts, _fg_col, vt + Vector2(-sp, -12.0), vt, c_g)
		_push(_fg_pts, _fg_col, vt + Vector2(sp, -12.0), vt, c_g)
		_arc(_thin_pts, _thin_col, _pogo_reb_pos + Vector2(0.0, 4.0), lerpf(8.0, 36.0, u), 0.0, TAU, 14, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.72))

	# 7c. Épure de traversée Portail de Möbius (turquoise)
	if _portal_fx_t > 0.0:
		var u: float = 1.0 - (_portal_fx_t / 0.26)
		var fade: float = 1.0 - u
		var ct := Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, fade * 0.92)
		var ctw := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.70)
		_arc(_fg_pts, _fg_col, _portal_dst, lerpf(14.0, 56.0, 1.0 - pow(1.0 - u, 2.2)), 0.0, TAU, 18, ct)
		_arc(_thin_pts, _thin_col, _portal_dst, lerpf(28.0, 10.0, u), 0.0, TAU, 14, ctw)
		if _portal_src.distance_squared_to(_portal_dst) < 1600000.0:
			_arc(_thin_pts, _thin_col, _portal_src, lerpf(38.0, 8.0, u), 0.0, TAU, 14, Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, fade * 0.55))

	# 8. Micro-réglette 4D w ∈ [-1, +1]
	if w_gauge_timer > 0.0:
		var fade: float = clampf(w_gauge_timer * 1.4, 0.0, 1.0)
		var hw: float = 48.0
		var y: float = w_anchor.y
		var cx: float = w_anchor.x
		var bc := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.55 * fade)
		_push(_thin_pts, _thin_col, Vector2(cx - hw, y), Vector2(cx + hw, y), bc)
		for tk in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var tx: float = cx + float(tk) * hw
			_push(_thin_pts, _thin_col, Vector2(tx, y - 3.0), Vector2(tx, y + 3.0), bc)
		var cur_x: float = cx + clampf(w_value, -1.0, 1.0) * hw
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.96 * fade)
		_push(_fg_pts, _fg_col, Vector2(cur_x, y - 6.0), Vector2(cur_x + 4.0, y), gc)
		_push(_fg_pts, _fg_col, Vector2(cur_x + 4.0, y), Vector2(cur_x, y + 6.0), gc)
		_push(_fg_pts, _fg_col, Vector2(cur_x, y + 6.0), Vector2(cur_x - 4.0, y), gc)
		_push(_fg_pts, _fg_col, Vector2(cur_x - 4.0, y), Vector2(cur_x, y - 6.0), gc)

	# 9. Lien magnétique lumineux vers opérateur à portée (<= 210 px)
	if tether_active:
		var td: Vector2 = tether_target - tether_origin
		var tlen: float = td.length()
		if tlen > 14.0:
			var tnd: Vector2 = td / tlen
			var tperp := Vector2(-tnd.y, tnd.x)
			var tc_dim := Color(tether_color.r, tether_color.g, tether_color.b, 0.34)
			var tc_hi := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.88)
			var segs: int = 8
			var prev_p: Vector2 = tether_origin
			for si in range(1, segs + 1):
				var u: float = float(si) / float(segs)
				var wave: float = sin(u * PI) * sin(_anim_t * 5.6 + u * 4.2) * 5.5
				var cur_p: Vector2 = tether_origin.lerp(tether_target, u) + tperp * wave
				if (si & 1) == 1:
					_push(_thin_pts, _thin_col, prev_p, cur_p, tc_dim)
				else:
					_push(_thin_pts, _thin_col, prev_p, cur_p, Color(tc_hi.r, tc_hi.g, tc_hi.b, 0.56))
				prev_p = cur_p
			# 2 étincelles voyageant vers le héros
			for bi in range(2):
				var bu: float = fposmod(1.0 - _anim_t * 1.15 + float(bi) * 0.5, 1.0)
				var bw: float = sin(bu * PI) * sin(_anim_t * 5.6 + bu * 4.2) * 5.5
				var bp: Vector2 = tether_origin.lerp(tether_target, bu) + tperp * bw
				_push(_fg_pts, _fg_col, bp - tnd * 3.5, bp + tnd * 3.5, tc_hi)
			# Micro-anneau d'accroche sur l'opérateur
			_arc(_thin_pts, _thin_col, tether_target, 22.0 + sin(_anim_t * 5.0) * 1.8, 0.0, TAU, 16, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.42))

	# 10. Trajectoire de lancer d'opérateur + réticule verrouillé (±20° aim-assist)
	if aim_arc_active:
		var a_orig: Vector2 = aim_arc_origin
		var a_dir: Vector2 = aim_arc_dir
		var a_end: Vector2 = aim_arc_lock_pos if aim_arc_locked else (a_orig + a_dir * 290.0)
		var ad: Vector2 = a_end - a_orig
		var alen: float = clampf(ad.length(), 24.0, 760.0)
		var andir: Vector2 = ad / maxf(ad.length(), 0.001)
		var aperp := Vector2(-andir.y, andir.x)
		var ray_col := Color(aim_arc_color.r, aim_arc_color.g, aim_arc_color.b, 0.88 if aim_arc_locked else 0.56)
		var gold_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.96 if aim_arc_locked else 0.72)
		# Tirets animés le long de la trajectoire
		var step_d: float = 16.0
		var dash_d: float = 8.0
		var phase_off: float = fposmod(_anim_t * 78.0, step_d)
		var cur_d: float = 14.0 + phase_off
		while cur_d < alen - 10.0:
			var nxt_d: float = minf(alen - 8.0, cur_d + dash_d)
			var alpha_u: float = clampf(1.0 - (cur_d / maxf(alen, 1.0)) * (0.18 if aim_arc_locked else 0.55), 0.25, 1.0)
			var c_seg := Color(ray_col.r, ray_col.g, ray_col.b, ray_col.a * alpha_u)
			_push(_fg_pts if aim_arc_locked else _thin_pts, _fg_col if aim_arc_locked else _thin_col, a_orig + andir * cur_d, a_orig + andir * nxt_d, c_seg)
			cur_d += step_d
		# Pointe de trajectoire
		var tip_p: Vector2 = a_orig + andir * (alen - (16.0 if aim_arc_locked else 0.0))
		_push(_fg_pts, _fg_col, tip_p - andir * 9.0 + aperp * 4.5, tip_p, gold_col)
		_push(_fg_pts, _fg_col, tip_p - andir * 9.0 - aperp * 4.5, tip_p, gold_col)
		# Jauge radiale si ralenti maintien actif
		if aim_arc_slowmo_ratio > 0.005:
			var rem_a: float = maxf(0.04, 1.0 - aim_arc_slowmo_ratio)
			_arc(_thin_pts, _thin_col, a_orig, 18.0, -PI * 0.5, -PI * 0.5 + TAU * rem_a, 16, gold_col)
		# Réticule losange verrouillé sur cible
		if aim_arc_locked:
			var lr: float = 24.0 + sin(_anim_t * 7.0) * 2.2
			var rot_a: float = _anim_t * 0.85
			for ci in range(4):
				var ca0: float = rot_a + float(ci) * (PI * 0.5)
				var d0 := Vector2(cos(ca0), sin(ca0))
				var t0 := Vector2(-d0.y, d0.x)
				var corner_p: Vector2 = aim_arc_lock_pos + d0 * lr
				_push(_fg_pts, _fg_col, corner_p, corner_p - d0 * 6.5 + t0 * 5.5, gold_col)
				_push(_fg_pts, _fg_col, corner_p, corner_p - d0 * 6.5 - t0 * 5.5, gold_col)
			_arc(_thin_pts, _thin_col, aim_arc_lock_pos, lr * 0.72, 0.0, TAU, 18, Color(aim_arc_color.r, aim_arc_color.g, aim_arc_color.b, 0.42))

	_vbatch.begin()
	_vbatch.add_lines(_thin_pts, _thin_col, 1.0, 0.70)
	_vbatch.add_lines(_fg_pts, _fg_col, 2.0, 0.95)
	_vbatch.end_and_draw(self)

	# 11. Aperçu formule AvM optionnel (uniquement si explicitement renseigné via set_aim_preview_text)
	if aim_arc_active and not aim_preview_text.is_empty():
		var fpos: Vector2 = aim_preview_pos if aim_preview_pos != Vector2.ZERO else ((aim_arc_lock_pos if aim_arc_locked else (aim_arc_origin + aim_arc_dir * 165.0)) + Vector2(0.0, -44.0))
		var fsize: int = 16
		var tsize: Vector2 = FONT_MATH.get_string_size(aim_preview_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var pad := Vector2(10.0, 5.0)
		var rect := Rect2(fpos - Vector2(tsize.x * 0.5 + pad.x, tsize.y + pad.y), Vector2(tsize.x + pad.x * 2.0, tsize.y + pad.y * 2.0))
		draw_rect(rect, COL_DARK_PILL, true)
		draw_rect(rect, Color(aim_preview_color.r, aim_preview_color.g, aim_preview_color.b, 0.85), false, 1.2)
		draw_string(FONT_MATH, Vector2(rect.position.x + pad.x, rect.position.y + pad.y + tsize.y * 0.78), aim_preview_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, aim_preview_color)
