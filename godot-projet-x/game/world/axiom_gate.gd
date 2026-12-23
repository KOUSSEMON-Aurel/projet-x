class_name AxiomGate
extends Node2D

## Barrière d'Axiome traversable une fois son puzzle mathématique résolu.
## Fines lignes laser/pointillées ambre-or avec StaticBody2D (ZÉRO mur opaque).
## Réutilise ImmediateMesh + Slice02VectorBatch (width <= 2.25).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const COL_AMBER := Color(0.949, 0.640, 0.360, 0.96)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.94)

var id: String = ""
var puzzle_id: String = ""
var domain: String = "origin"
var accent: Color = COL_AMBER
var half_span: float = 220.0
var horizontal: bool = false
var k_plane: int = 0
var is_open: bool = false
var central_batched: bool = true

var _time: float = 0.0
var _open_blend: float = 0.0 # 0 = fermé, 1 = dissous
var _body: StaticBody2D = null
var _cs: CollisionShape2D = null

var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func setup(d: Dictionary) -> void:
	id = str(d.get("id", ""))
	puzzle_id = str(d.get("puzzle_id", ""))
	domain = str(d.get("domain", "origin"))
	accent = MathField.domain_color(domain)
	half_span = maxf(60.0, float(d.get("half_span", 220.0)))
	horizontal = bool(d.get("horizontal", false))
	k_plane = clampi(int(d.get("k", 0)), -1, 1)
	global_position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	z_index = 5

	_body = StaticBody2D.new()
	_body.name = "GateBody_" + id
	# Bloque le héros (layer 1/2/4 -> tous les plans k pour éviter contournement par C tant que le puzzle n'est pas résolu)
	_body.collision_layer = 7
	_body.collision_mask = 0
	_cs = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(half_span * 2.0, 12.0) if horizontal else Vector2(12.0, half_span * 2.0)
	_cs.shape = sh
	_body.add_child(_cs)
	add_child(_body)
	if not central_batched:
		queue_redraw()


func open_gate(instant: bool = false) -> void:
	if is_open and not instant:
		return
	is_open = true
	if is_instance_valid(_cs):
		_cs.set_deferred("disabled", true)
		_cs.disabled = true
	if instant:
		_open_blend = 1.0
	if not central_batched:
		queue_redraw()


func close_gate() -> void:
	is_open = false
	_open_blend = 0.0
	if is_instance_valid(_cs):
		_cs.disabled = false
	if not central_batched:
		queue_redraw()


func step_gate(delta: float) -> void:
	_time += delta
	if is_open and _open_blend < 1.0:
		_open_blend = minf(1.0, _open_blend + delta * 1.9)


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func build_lines() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	if _open_blend >= 0.999:
		return

	var alpha: float = 1.0 - _open_blend
	var dir := Vector2.RIGHT if horizontal else Vector2.DOWN
	var nrm := Vector2.DOWN if horizontal else Vector2.RIGHT
	var cur_span: float = half_span * (1.0 - _open_blend * 0.25)
	var gap_mid: float = half_span * _open_blend * 0.92
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.2)
	var col_main: Color = COL_AMBER.lerp(accent, 0.42).lerp(COL_GOLD, pulse * 0.45)
	col_main.a = 0.94 * alpha
	var col_side := Color(accent.r, accent.g, accent.b, 0.48 * alpha)

	# 2 bornes ouvertes aux extrémités
	for sgn_i in range(2):
		var sgn: float = -1.0 if sgn_i == 0 else 1.0
		var ep: Vector2 = dir * (sgn * half_span)
		_push(_fg_pts, _fg_col, ep - nrm * 12.0, ep + nrm * 12.0, col_main)
		_push(_thin_pts, _thin_col, ep - nrm * 12.0, ep - nrm * 12.0 - dir * (sgn * 8.0), col_side)
		_push(_thin_pts, _thin_col, ep + nrm * 12.0, ep + nrm * 12.0 - dir * (sgn * 8.0), col_side)

	# Lignes pointillées laser mobiles (double brin parallèle fin)
	var dash: float = 16.0
	var gap: float = 12.0
	var step: float = dash + gap
	var scroll: float = fmod(_time * 48.0, step)
	var s: float = -cur_span + scroll - step
	while s < cur_span:
		var a0: float = maxf(-cur_span, s)
		var a1: float = minf(cur_span, s + dash)
		if a1 > a0 and (absf((a0 + a1) * 0.5) >= gap_mid):
			var p0 := dir * a0
			var p1 := dir * a1
			_push(_fg_pts, _fg_col, p0, p1, col_main)
			_push(_thin_pts, _thin_col, p0 + nrm * 5.0, p1 + nrm * 5.0, col_side)
			_push(_thin_pts, _thin_col, p0 - nrm * 5.0, p1 - nrm * 5.0, col_side)
		s += step

	# Sceau-losange central + double halo géométrique qui se brise à l'ouverture
	if not is_open:
		var r: float = 12.0 + pulse * 2.4
		var cc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.94 * alpha)
		_push(_fg_pts, _fg_col, Vector2(0, -r), Vector2(r, 0), cc)
		_push(_fg_pts, _fg_col, Vector2(r, 0), Vector2(0, r), cc)
		_push(_fg_pts, _fg_col, Vector2(0, r), Vector2(-r, 0), cc)
		_push(_fg_pts, _fg_col, Vector2(-r, 0), Vector2(0, -r), cc)
		var r2: float = r + 7.5
		var c2 := Color(col_main.r, col_main.g, col_main.b, 0.62 * alpha)
		_push(_thin_pts, _thin_col, Vector2(0, -r2), Vector2(r2, 0), c2)
		_push(_thin_pts, _thin_col, Vector2(r2, 0), Vector2(0, r2), c2)
		_push(_thin_pts, _thin_col, Vector2(0, r2), Vector2(-r2, 0), c2)
		_push(_thin_pts, _thin_col, Vector2(-r2, 0), Vector2(0, -r2), c2)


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
