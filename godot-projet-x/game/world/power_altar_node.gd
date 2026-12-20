class_name PowerAltarNode
extends Node2D

## Autel d'Éveil physique (100 % vectoriel pur, zéro mur/boîte).
## Anneau géométrique doré pulsant + schéma vectoriel animé propre au pouvoir.
## Réutilise ImmediateMesh + Slice02VectorBatch (width <= 2.25) pour zéro surcoût GPU.

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_GOLD_DIM := Color(0.902, 0.776, 0.478, 0.34)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.42)

var id: String = ""
var power_key: String = ""
var power_name: String = ""
var key_hint: String = ""
var desc: String = ""
var domain: String = "origin"
var k_plane: int = 0
var accent: Color = COL_GOLD
var claimed: bool = false
var central_batched: bool = true

var _time: float = 0.0
var _claim_flash: float = 0.0
var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func setup(d: Dictionary) -> void:
	id = str(d.get("id", ""))
	power_key = str(d.get("power", ""))
	power_name = str(d.get("name", ""))
	key_hint = str(d.get("key_hint", ""))
	desc = str(d.get("desc", ""))
	domain = str(d.get("domain", "origin"))
	k_plane = clampi(int(d.get("k", 0)), -1, 1)
	global_position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	accent = MathField.domain_color(domain)
	z_index = 4
	if not central_batched:
		queue_redraw()


func trigger_claim_fx() -> void:
	claimed = true
	_claim_flash = 1.0
	if not central_batched:
		queue_redraw()


func step_altar(delta: float, is_claimed: bool) -> void:
	_time += delta
	if is_claimed and not claimed:
		claimed = true
	if _claim_flash > 0.0:
		_claim_flash = maxf(0.0, _claim_flash - delta * 1.4)


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, r: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var prev := center + Vector2(cos(a0), sin(a0)) * r
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := center + Vector2(cos(a), sin(a)) * r
		_push(pts, cols, prev, cur, c)
		prev = cur


func _arrow(a: Vector2, b: Vector2, c: Color, h: float = 6.5) -> void:
	var d := b - a
	if d.length_squared() < 4.0:
		return
	var nd := d.normalized()
	var np := Vector2(-nd.y, nd.x)
	_push(_fg_pts, _fg_col, a, b, c)
	_push(_fg_pts, _fg_col, b - nd * h + np * (h * 0.55), b, c)
	_push(_fg_pts, _fg_col, b - nd * h - np * (h * 0.55), b, c)


func build_lines() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()

	var center := Vector2(0.0, -56.0 + (sin(_time * 2.1) * 3.5 if not claimed else 0.0))
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.8)
	var base_c: Color = COL_GOLD_DIM if claimed else COL_GOLD.lerp(COL_WHITE, pulse * 0.30)
	var acc_c: Color = Color(accent.r, accent.g, accent.b, 0.24 if claimed else 0.65)

	# Socle fin ouvert sur l'axe (2 crochets dorés + tige verticale fine)
	_push(_thin_pts, _thin_col, Vector2(-24.0, 0.0), Vector2(24.0, 0.0), base_c)
	_push(_thin_pts, _thin_col, Vector2(-24.0, 0.0), Vector2(-24.0, -6.0), base_c)
	_push(_thin_pts, _thin_col, Vector2(24.0, 0.0), Vector2(24.0, -6.0), base_c)
	_push(_thin_pts, _thin_col, Vector2(0.0, 0.0), Vector2(0.0, center.y + 30.0), Color(base_c.r, base_c.g, base_c.b, 0.38 if not claimed else 0.16))

	# 2 anneaux brisés concentriques en contre-rotation
	var r_out: float = 34.0 + (pulse * 2.5 if not claimed else 0.0)
	var r_in: float = 25.0
	var a_out: float = _time * (0.55 if not claimed else 0.12)
	var a_in: float = -_time * (0.85 if not claimed else 0.18)
	if claimed:
		_arc(_thin_pts, _thin_col, center, r_out, a_out, a_out + PI * 0.82, 10, base_c)
		_arc(_thin_pts, _thin_col, center, r_out, a_out + PI, a_out + PI * 1.82, 10, base_c)
		_arc(_thin_pts, _thin_col, center, r_in, a_in, a_in + PI * 1.55, 12, acc_c)
	else:
		_arc(_fg_pts, _fg_col, center, r_out, a_out, a_out + PI * 0.82, 12, base_c)
		_arc(_fg_pts, _fg_col, center, r_out, a_out + PI, a_out + PI * 1.82, 12, base_c)
		_arc(_thin_pts, _thin_col, center, r_in, a_in, a_in + PI * 0.72, 10, acc_c)
		_arc(_thin_pts, _thin_col, center, r_in, a_in + PI, a_in + PI * 1.72, 10, acc_c)
		# Halo ondulant fin
		var wave_u: float = fmod(_time * 0.65, 1.0)
		var wc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, (1.0 - wave_u) * 0.48)
		_arc(_thin_pts, _thin_col, center, lerpf(r_out, r_out + 24.0, wave_u), 0.0, TAU, 20, wc)

	if _claim_flash > 0.0:
		var fu: float = 1.0 - _claim_flash
		var fc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, _claim_flash * 0.92)
		_arc(_fg_pts, _fg_col, center, lerpf(32.0, 120.0, fu), 0.0, TAU, 24, fc)

	# 4 traits cardinaux discrets
	for i in range(4):
		var d := Vector2.from_angle(float(i) * PI * 0.5)
		_push(_thin_pts, _thin_col, center + d * (r_out + 2.0), center + d * (r_out + 8.0), base_c)

	# Schéma vectoriel animé spécifique au pouvoir
	var ic: Color = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.45) if claimed else COL_WHITE
	var ica: Color = acc_c if claimed else accent.lerp(COL_WHITE, 0.25)
	match power_key:
		"j_flip":
			var flip_s: float = -1.0 if sin(_time * 2.2) >= 0.0 else 1.0
			_arrow(center + Vector2(-5.0, 10.0 * flip_s), center + Vector2(-5.0, -11.0 * flip_s), ic, 5.0)
			_arrow(center + Vector2(5.0, -10.0 * flip_s), center + Vector2(5.0, 11.0 * flip_s), ica, 5.0)
			_arc(_thin_pts, _thin_col, center, 15.0, -0.8, 0.8, 8, base_c)
		"vector":
			var ang: float = -0.62 + sin(_time * 1.9) * 0.22
			var p0 := center + Vector2(-12.0, 10.0)
			var p1 := center + Vector2(cos(ang), sin(ang)) * 15.0
			_push(_thin_pts, _thin_col, p0, Vector2(p1.x, p0.y), ica)
			_push(_thin_pts, _thin_col, Vector2(p1.x, p0.y), p1, ica)
			_arrow(p0, p1, ic, 6.0)
		"complex_rot":
			var ra: float = fmod(_time * 1.4, PI * 0.5)
			_push(_thin_pts, _thin_col, center + Vector2(-13.0, 0.0), center + Vector2(13.0, 0.0), ica)
			_push(_thin_pts, _thin_col, center + Vector2(0.0, -13.0), center + Vector2(0.0, 13.0), ica)
			_arrow(center, center + Vector2(cos(-ra), sin(-ra)) * 15.0, ic, 5.0)
			_arc(_fg_pts, _fg_col, center, 11.0, 0.0, -PI * 0.5, 8, base_c)
		"k_shift":
			var sh: float = sin(_time * 2.0) * 3.5
			for li in range(-1, 2):
				var off := Vector2(float(li) * 7.0 + sh * 0.4, float(li) * -4.0)
				var lc: Color = ic if li == 0 else ica
				_push(_thin_pts, _thin_col, center + off + Vector2(-9.0, 0.0), center + off + Vector2(0.0, -8.0), lc)
				_push(_thin_pts, _thin_col, center + off + Vector2(0.0, -8.0), center + off + Vector2(9.0, 0.0), lc)
				_push(_thin_pts, _thin_col, center + off + Vector2(9.0, 0.0), center + off + Vector2(0.0, 8.0), lc)
				_push(_thin_pts, _thin_col, center + off + Vector2(0.0, 8.0), center + off + Vector2(-9.0, 0.0), lc)
		"w_slice":
			var sc: float = 0.55 + 0.45 * absf(sin(_time * 1.8))
			var s1: float = 11.0
			var s2: float = 11.0 * sc
			for sq_i in range(2):
				var r: float = s1 if sq_i == 0 else s2
				var sc_c: Color = ic if sq_i == 0 else ica
				_push(_thin_pts, _thin_col, center + Vector2(-r, -r), center + Vector2(r, -r), sc_c)
				_push(_thin_pts, _thin_col, center + Vector2(r, -r), center + Vector2(r, r), sc_c)
				_push(_thin_pts, _thin_col, center + Vector2(r, r), center + Vector2(-r, r), sc_c)
				_push(_thin_pts, _thin_col, center + Vector2(-r, r), center + Vector2(-r, -r), sc_c)
			_push(_thin_pts, _thin_col, center + Vector2(-s1, -s1), center + Vector2(-s2, -s2), base_c)
			_push(_thin_pts, _thin_col, center + Vector2(s1, -s1), center + Vector2(s2, -s2), base_c)
			_push(_thin_pts, _thin_col, center + Vector2(s1, s1), center + Vector2(s2, s2), base_c)
			_push(_thin_pts, _thin_col, center + Vector2(-s1, s1), center + Vector2(-s2, s2), base_c)


func _draw() -> void:
	if central_batched:
		return
	build_lines()
	if AtlasRenderer.fill_line_mesh(_im_thin, _thin_pts, _thin_col):
		draw_mesh(_im_thin, null)
	if not _fg_pts.is_empty():
		_vbatch.begin()
		_vbatch.add_lines(_fg_pts, _fg_col, 2.15, 0.95)
		_vbatch.end_and_draw(self)
