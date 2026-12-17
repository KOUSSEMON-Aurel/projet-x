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
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.78)
const COL_ANA := Color(0.431, 0.839, 0.659, 0.94)
const COL_TRI := Color(0.431, 0.776, 0.902, 0.94)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.96)

# Vecteur v visée
var vector_aim_active: bool = false
var vector_origin := Vector2.ZERO
var vector_target := Vector2.ZERO
var vector_ratio: float = 0.0
var ghost_pose := PackedVector2Array()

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
var _rot_i_radius: float = 190.0

# Épure attaque verticale (pogo / haut)
var _vert_atk_t: float = 0.0
var _vert_atk_pos := Vector2.ZERO
var _vert_atk_dir: float = 1.0 # +1 bas (pogo), -1 haut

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

var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func _ready() -> void:
	z_index = 9
	top_level = true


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


func step_visuals(delta: float, hero_pos: Vector2) -> void:
	w_anchor = hero_pos + Vector2(0.0, 26.0)
	var dirty: bool = vector_aim_active or frenet_active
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


func _draw_ghost_astrolabe(origin: Vector2, col: Color) -> void:
	if ghost_pose.size() >= 16:
		var pairs := [
			[0, 2], [4, 5], [5, 6], [7, 8], [8, 9],
			[10, 11], [11, 12], [13, 14], [14, 15],
		]
		for pr in pairs:
			_push(_thin_pts, _thin_col, origin + ghost_pose[int(pr[0])], origin + ghost_pose[int(pr[1])], col)
		_arc(_thin_pts, _thin_col, origin + ghost_pose[3], 9.8, 0.0, TAU, 12, col)
	else:
		_push(_thin_pts, _thin_col, origin + Vector2(-8, 0), origin + Vector2(0, -42), col)
		_push(_thin_pts, _thin_col, origin + Vector2(8, 0), origin + Vector2(0, -42), col)
		_push(_thin_pts, _thin_col, origin + Vector2(0, -42), origin + Vector2(0, -66), col)
		_arc(_thin_pts, _thin_col, origin + Vector2(0, -76), 9.8, 0.0, TAU, 12, col)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()

	# 1. Repère de Frenet (T, N)
	if frenet_active:
		_arrow(frenet_pos, frenet_pos + frenet_t * 36.0, frenet_col, 6.5)
		_arrow(frenet_pos, frenet_pos + frenet_n * 36.0, COL_GOLD, 6.5)
		# Petit carré d'angle droit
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
		# Mini-repère local (O', i, j)
		_arrow(o, o + Vector2(30.0, 0.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.75), 5.5)
		_arrow(o, o + Vector2(0.0, -30.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.75), 5.5)
		# Triangle rectangle pointillé (Δx, Δy)
		var dc := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.85)
		_dashed(o, corner, 6.0, 5.0, dc)
		_dashed(corner, t, 6.0, 5.0, dc)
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
		# Silhouette fantôme #5C7394 à l'arrivée + marqueur d'appui
		_draw_ghost_astrolabe(t, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.82))
		_arc(_fg_pts, _fg_col, t, 5.0, 0.0, TAU, 10, COL_GOLD)

	# 3. Traînée dorée rétractable de projection v
	if _streak_t > 0.0:
		var u: float = 1.0 - (_streak_t / 0.18)
		var start_p: Vector2 = _streak_a.lerp(_streak_b, u * u)
		var c := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, (1.0 - u) * 0.96)
		_push(_fg_pts, _fg_col, start_p, _streak_b, c)
		_arc(_thin_pts, _thin_col, _streak_b, lerpf(6.0, 26.0, u), 0.0, TAU, 14, c)

	# 4. Épure j -> -j (flèche courbe 180°)
	if _j_flip_t > 0.0:
		var u: float = 1.0 - (_j_flip_t / 0.30)
		var fade: float = 1.0 - u
		var c := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.95)
		_arrow(_j_flip_pos, _j_flip_pos + Vector2(28, 0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.7), 5.0)
		_arrow(_j_flip_pos, _j_flip_pos + Vector2(0, _j_flip_sign * 34.0), c, 6.5)
		_arc(_fg_pts, _fg_col, _j_flip_pos, 26.0, -PI * 0.5, PI * 0.5, 14, c)
		_push(_fg_pts, _fg_col, _j_flip_pos + Vector2(-4, _j_flip_sign * 26 - 4), _j_flip_pos + Vector2(0, _j_flip_sign * 26), c)

	# 5. Épure glissement k ∈ {-1, 0, +1}
	if _k_shift_t > 0.0:
		var u: float = 1.0 - (_k_shift_t / 0.26)
		var fade: float = 1.0 - u
		var c := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, fade * 0.9).lerp(COL_WHITE, fade * 0.5)
		var r0: float = lerpf(16.0, 38.0, u) if _k_shift_dir > 0 else lerpf(38.0, 16.0, u)
		_arc(_fg_pts, _fg_col, _k_shift_pos + Vector2(0, -40), r0, 0.0, TAU, 16, c)
		_arrow(_k_shift_pos + Vector2(-18, -28), _k_shift_pos + Vector2(float(_k_shift_dir) * 24.0, -52), COL_GOLD * Color(1, 1, 1, fade), 6.0)

	# 6. Épure rotation complexe ×i (arc gradué 90° + symbole ×i + onde 190 px)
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

	# 7. Arc d'attaque verticale (pogo bas / haut)
	if _vert_atk_t > 0.0:
		var u: float = 1.0 - (_vert_atk_t / 0.18)
		var fade: float = 1.0 - u
		var base_a: float = PI * 0.5 if _vert_atk_dir > 0.0 else -PI * 0.5
		_arc(_fg_pts, _fg_col, _vert_atk_pos, 34.0, base_a - 1.15, base_a + 1.15, 12, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.95))
		_arc(_thin_pts, _thin_col, _vert_atk_pos, 28.0, base_a - 1.0, base_a + 1.0, 10, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.90))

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

	if AtlasRenderer.fill_line_mesh(_im_thin, _thin_pts, _thin_col):
		draw_mesh(_im_thin, null)
	_vbatch.begin()
	_vbatch.add_lines(_fg_pts, _fg_col, 2.0, 0.95)
	_vbatch.end_and_draw(self)
