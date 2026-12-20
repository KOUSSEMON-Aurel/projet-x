class_name AnchorBeacon
extends Node2D

## Balise-Sanctuaire d'Ancrage (fin obélisque vectoriel ouvert, zéro mur/boîte).
## Bleu-ardoise #5C7394 tant qu'éteinte -> Or champagne lumineux #F2D29B une fois allumée.
## Sert de checkpoint (soin + sauvegarde + respawn) et de nœud de voyage rapide depuis le Carnet.

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.68)

var id: String = ""
var label: String = ""
var domain: String = "origin"
var accent: Color = COL_GOLD
var k_plane: int = 0
var is_lit: bool = false
var is_active: bool = false
var central_batched: bool = true

var _time: float = 0.0
var _ignite_flash: float = 0.0
var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func setup(d: Dictionary) -> void:
	id = str(d.get("id", ""))
	label = str(d.get("label", id))
	domain = str(d.get("domain", "origin"))
	accent = MathField.domain_color(domain)
	k_plane = clampi(int(d.get("k", 0)), -1, 1)
	is_lit = bool(d.get("starts_lit", false))
	global_position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	z_index = 3
	if not central_batched:
		queue_redraw()


func trigger_ignite_fx() -> void:
	is_lit = true
	_ignite_flash = 1.0
	if not central_batched:
		queue_redraw()


func step_beacon(delta: float, lit: bool, active: bool) -> void:
	_time += delta
	is_lit = lit
	is_active = active
	if _ignite_flash > 0.0:
		_ignite_flash = maxf(0.0, _ignite_flash - delta * 1.6)


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, r: float, steps: int, c: Color) -> void:
	var prev := center + Vector2(r, 0.0)
	for i in range(1, steps + 1):
		var a: float = (float(i) / float(steps)) * TAU
		var cur := center + Vector2(cos(a), sin(a)) * r
		_push(pts, cols, prev, cur, c)
		prev = cur


func build_lines() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()

	var pulse: float = 0.5 + 0.5 * sin(_time * 2.4)
	var col: Color = COL_GOLD.lerp(COL_WHITE, pulse * 0.25 if is_active else 0.0) if is_lit else COL_SLATE
	var dim := Color(col.r, col.g, col.b, 0.42 if is_lit else 0.28)
	var is_orig: bool = (id == "beacon_origin")
	var h: float = 52.0 if is_orig else 82.0
	var hw: float = 8.0 if is_orig else 11.0

	# Base fine ouverte (2 ailettes obliques)
	_push(_thin_pts, _thin_col, Vector2(-hw * 2.0, 0.0), Vector2(hw * 2.0, 0.0), col)
	_push(_thin_pts, _thin_col, Vector2(-hw, 0.0), Vector2(-hw * 0.35, -h * 0.72), dim)
	_push(_thin_pts, _thin_col, Vector2(hw, 0.0), Vector2(hw * 0.35, -h * 0.72), dim)
	# Pointe d'obélisque ouvert (losange effilé)
	var tip := Vector2(0.0, -h)
	var mid := Vector2(0.0, -h * 0.72)
	var pts_arr: PackedVector2Array = _fg_pts if is_lit else _thin_pts
	var col_arr: PackedColorArray = _fg_col if is_lit else _thin_col
	_push(pts_arr, col_arr, mid + Vector2(-hw * 0.65, 0.0), tip, col)
	_push(pts_arr, col_arr, tip, mid + Vector2(hw * 0.65, 0.0), col)
	_push(_thin_pts, _thin_col, Vector2(0.0, -4.0), mid + Vector2(0.0, 4.0), dim)

	# Petit noyau losange flottant au sommet
	var bob: float = sin(_time * 2.8) * (2.5 if is_lit else 0.6)
	var core := Vector2(0.0, -h - 14.0 + bob)
	var cr: float = 5.5 if is_lit else 3.5
	var cc: Color = COL_WHITE if (is_lit and is_active) else col
	_push(pts_arr, col_arr, core + Vector2(0, -cr), core + Vector2(cr, 0), cc)
	_push(pts_arr, col_arr, core + Vector2(cr, 0), core + Vector2(0, cr), cc)
	_push(pts_arr, col_arr, core + Vector2(0, cr), core + Vector2(-cr, 0), cc)
	_push(pts_arr, col_arr, core + Vector2(-cr, 0), core + Vector2(0, -cr), cc)

	if is_lit:
		var u: float = fmod(_time * 0.52, 1.0)
		var ring_base: Color = COL_GOLD if is_orig else COL_GOLD.lerp(accent, 0.36)
		var wc := Color(ring_base.r, ring_base.g, ring_base.b, (1.0 - u) * (0.48 if is_active else 0.30))
		_arc(_thin_pts, _thin_col, core, lerpf(cr + 3.0, 26.0, u), 16, wc)
		if is_active:
			_push(_thin_pts, _thin_col, core + Vector2(0, -cr - 4.0), core + Vector2(0, -34.0), Color(ring_base.r, ring_base.g, ring_base.b, 0.30))

	if _ignite_flash > 0.0:
		var fu: float = 1.0 - _ignite_flash
		var fc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, _ignite_flash * 0.90)
		_arc(_fg_pts, _fg_col, core, lerpf(10.0, 96.0, fu), 22, fc)
		_push(_thin_pts, _thin_col, Vector2(0, 0), Vector2(0, -260.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, _ignite_flash * 0.65))


func _draw() -> void:
	if central_batched:
		return
	build_lines()
	if AtlasRenderer.fill_line_mesh(_im_thin, _thin_pts, _thin_col):
		draw_mesh(_im_thin, null)
	if not _fg_pts.is_empty():
		_vbatch.begin()
		_vbatch.add_lines(_fg_pts, _fg_col, 2.0, 0.95)
		_vbatch.end_and_draw(self)
