class_name MathGlyphEngine
extends RefCounted

## Moteur typographique mathématique haute netteté (STIXTwoMath + traits vectoriels AA).
## Rendu 100 % déterministe, zéro glyphe manquant, support blanc pur (#FFFFFF) ou encre noire (#08090D) pour le Whiteout.

static var _font_math: FontFile = null
static var _font_italic: FontFile = null
static var _font_text: FontFile = null


static func ensure_fonts() -> void:
	if _font_math == null:
		var f: FontFile = load("res://cinema_avm/assets/fonts/NotoSans-Regular.ttf") as FontFile
		var f_math: FontFile = load("res://cinema_avm/assets/fonts/NotoSansMath-Regular.ttf") as FontFile
		if f != null:
			_font_math = f.duplicate() as FontFile
			_font_math.oversampling = 2.0
			if f_math != null:
				var fm_dup: FontFile = f_math.duplicate() as FontFile
				fm_dup.oversampling = 2.0
				_font_math.fallbacks = [fm_dup]
		else:
			var fallback_stix: FontFile = load("res://assets/fonts/STIXTwoMath-Regular.ttf") as FontFile
			if fallback_stix != null:
				_font_math = fallback_stix.duplicate() as FontFile
				_font_math.oversampling = 2.0
	if _font_italic == null:
		var fi: FontFile = load("res://cinema_avm/assets/fonts/NotoSans-Italic.ttf") as FontFile
		if fi != null:
			_font_italic = fi.duplicate() as FontFile
			_font_italic.oversampling = 2.0
			if _font_math != null and _font_math.fallbacks.size() > 0:
				_font_italic.fallbacks = _font_math.fallbacks
		else:
			_font_italic = _font_math
	if _font_text == null:
		var ft: FontFile = load("res://cinema_avm/assets/fonts/NotoSans-Regular.ttf") as FontFile
		if ft != null:
			_font_text = ft.duplicate() as FontFile
			_font_text.oversampling = 2.0
			if _font_math != null and _font_math.fallbacks.size() > 0:
				_font_text.fallbacks = _font_math.fallbacks
		else:
			_font_text = _font_math


static func get_math_font() -> FontFile:
	ensure_fonts()
	return _font_math


static func get_italic_font() -> FontFile:
	ensure_fonts()
	return _font_italic


static func get_text_font() -> FontFile:
	ensure_fonts()
	return _font_text


static func measure(text: String, font_size: int, use_italic: bool = false) -> Vector2:
	ensure_fonts()
	var f: FontFile = _font_italic if use_italic else _font_math
	if f == null:
		return Vector2(float(text.length() * font_size) * 0.55, float(font_size))
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


static func draw_glyph(
	ci: CanvasItem,
	text: String,
	center_pos: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	use_italic: bool = false,
	scale_xy: Vector2 = Vector2.ONE,
	rot_rad: float = 0.0
) -> void:
	if col.a <= 0.004 or text.is_empty() or font_size < 4:
		return
	ensure_fonts()
	var f: FontFile = _font_italic if use_italic else _font_math
	if f == null:
		return
	var sz: Vector2 = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var asc: float = f.get_ascent(font_size)
	var desc: float = f.get_descent(font_size)
	var draw_pos := Vector2(-sz.x * 0.5, (asc - desc) * 0.5 - desc * 0.15)
	if scale_xy == Vector2.ONE and absf(rot_rad) < 0.0005:
		ci.draw_string(f, center_pos + draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
	else:
		var xf := Transform2D(rot_rad, center_pos) * Transform2D(0.0, scale_xy, 0.0, Vector2.ZERO)
		ci.draw_set_transform_matrix(xf)
		ci.draw_string(f, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw_glyph_left(
	ci: CanvasItem,
	text: String,
	baseline_left: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	use_italic: bool = false
) -> float:
	if col.a <= 0.004 or text.is_empty() or font_size < 4:
		return 0.0
	ensure_fonts()
	var f: FontFile = _font_italic if use_italic else _font_math
	if f == null:
		return 0.0
	ci.draw_string(f, baseline_left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


static func project_3d(
	p3: Vector3,
	origin: Vector2,
	fov: float = 480.0,
	cam_dist: float = 520.0
) -> Dictionary:
	## Projection perspective 3D -> 2D (p3.z > 0 = devant, p3.z < 0 = derrière).
	var denom: float = maxf(48.0, cam_dist - p3.z)
	var sc: float = fov / denom
	return {
		"pos": origin + Vector2(p3.x, p3.y) * sc,
		"scale": sc,
		"depth": p3.z,
	}


static func draw_power(
	ci: CanvasItem,
	base_txt: String,
	exp_txt: String,
	center_pos: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	base_italic: bool = false,
	exp_offset: Vector2 = Vector2.ZERO
) -> void:
	if col.a <= 0.004:
		return
	var base_sz: Vector2 = measure(base_txt, font_size, base_italic)
	var exp_ratio: float = 0.50 if exp_txt.length() <= 2 else 0.45
	var exp_size: int = maxi(9, int(round(float(font_size) * exp_ratio)))
	var exp_sz: Vector2 = measure(exp_txt, exp_size, false)
	var kern_gap: float = float(font_size) * (0.015 if base_italic else 0.035)
	var total_w: float = base_sz.x + kern_gap + exp_sz.x
	var base_cx: float = center_pos.x - total_w * 0.5 + base_sz.x * 0.5
	draw_glyph(ci, base_txt, Vector2(base_cx, center_pos.y), font_size, col, base_italic)
	var exp_cx: float = base_cx + base_sz.x * 0.5 + kern_gap + exp_sz.x * 0.5
	var exp_cy: float = center_pos.y - float(font_size) * (0.39 if exp_txt.length() <= 2 else 0.41)
	draw_glyph(ci, exp_txt, Vector2(exp_cx, exp_cy) + exp_offset, exp_size, col, false)


static func draw_fraction(
	ci: CanvasItem,
	num_txt: String,
	den_txt: String,
	center_pos: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	bar_pad: float = 12.0,
	rot_rad: float = 0.0,
	scale_val: float = 1.0
) -> float:
	if col.a <= 0.004:
		return 0.0
	var f: FontFile = get_math_font()
	var num_sz: Vector2 = measure(num_txt, font_size, false)
	var den_sz: Vector2 = measure(den_txt, font_size, false)
	var bar_w: float = maxf(num_sz.x, den_sz.x) + bar_pad * 2.0
	var line_w: float = clampf(float(font_size) * 0.072, 2.0, 6.2)
	var asc: float = f.get_ascent(font_size) if f != null else float(font_size) * 0.72
	var desc: float = f.get_descent(font_size) if f != null else float(font_size) * 0.22
	var y_top: float = maxf(float(font_size) * 0.56, asc * 0.54 + line_w * 1.15)
	var y_bot: float = maxf(float(font_size) * 0.60, asc * 0.60 + line_w * 1.15)
	if absf(rot_rad) < 0.0005 and absf(scale_val - 1.0) < 0.001:
		ci.draw_line(
			center_pos + Vector2(-bar_w * 0.5, 0.0),
			center_pos + Vector2(bar_w * 0.5, 0.0),
			col, line_w, true
		)
		draw_glyph(ci, num_txt, center_pos + Vector2(0.0, -y_top), font_size, col)
		draw_glyph(ci, den_txt, center_pos + Vector2(0.0, y_bot), font_size, col)
	else:
		var xf := Transform2D(rot_rad, center_pos) * Transform2D(0.0, Vector2(scale_val, scale_val), 0.0, Vector2.ZERO)
		ci.draw_set_transform_matrix(xf)
		ci.draw_line(Vector2(-bar_w * 0.5, 0.0), Vector2(bar_w * 0.5, 0.0), col, line_w, true)
		var dy: float = (asc - desc) * 0.5 - desc * 0.15
		if f != null:
			ci.draw_string(f, Vector2(-num_sz.x * 0.5, -y_top + dy), num_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
			ci.draw_string(f, Vector2(-den_sz.x * 0.5, y_bot + dy), den_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return bar_w * scale_val


static func draw_radical(
	ci: CanvasItem,
	radicand: String,
	center_pos: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	open_ratio: float = 1.0
) -> float:
	if col.a <= 0.004:
		return 0.0
	var r_sz: Vector2 = measure(radicand, font_size, false)
	var pad_x: float = float(font_size) * 0.18
	var hook_w: float = float(font_size) * 0.54
	var total_w: float = hook_w + r_sz.x + pad_x * 1.4
	var x0: float = center_pos.x - total_w * 0.5
	var top_y: float = center_pos.y - float(font_size) * 0.52
	var bot_y: float = center_pos.y + float(font_size) * 0.42
	var mid_y: float = center_pos.y + float(font_size) * 0.02
	var lw: float = clampf(float(font_size) * 0.068, 2.4, 6.8)

	var p_tick := Vector2(x0, mid_y + float(font_size) * 0.03)
	var p_start := Vector2(x0 + hook_w * 0.22, mid_y - float(font_size) * 0.06)
	var p_bot := Vector2(x0 + hook_w * 0.50, bot_y)
	var p_top := Vector2(x0 + hook_w, top_y)
	var bar_len: float = (r_sz.x + pad_x * 1.25) * clampf(open_ratio, 0.0, 1.0)
	var p_end := Vector2(x0 + hook_w + bar_len, top_y)

	# Trait continu sans rupture entre crochet et barre supérieure
	var poly := PackedVector2Array([p_tick, p_start, p_bot, p_top, p_end])
	ci.draw_polyline(poly, col, lw, true)
	# Renfort calligraphique de la branche descendante + raccords nets
	ci.draw_line(p_start, p_bot, col, lw * 1.22, true)
	ci.draw_circle(p_bot, lw * 0.52, col)
	ci.draw_circle(p_top, lw * 0.48, col)

	if open_ratio > 0.15:
		var inner_x: float = x0 + hook_w + pad_x * 0.45 + r_sz.x * 0.5
		draw_glyph(ci, radicand, Vector2(inner_x, center_pos.y + float(font_size) * 0.04), font_size, col)
	return total_w


static func draw_sigma_series(
	ci: CanvasItem,
	center_pos: Vector2,
	sigma_size: int,
	lower_txt: String,
	upper_txt: String,
	num_txt: String,
	den_txt: String,
	col: Color = Color.WHITE,
	scale_val: float = 1.0,
	rot_rad: float = 0.0
) -> void:
	if col.a <= 0.004:
		return
	var s_px: float = maxf(10.0, float(sigma_size) * scale_val)
	var sig_i: int = int(round(s_px))
	var sub_sz: int = maxi(9, int(round(s_px * 0.34)))
	var frac_sz: int = maxi(10, int(round(s_px * 0.44)))

	var sig_sz: Vector2 = measure("Σ", sig_i, false)
	var up_sz: Vector2 = measure(upper_txt, sub_sz, false) if not upper_txt.is_empty() else Vector2.ZERO
	var low_sz: Vector2 = measure(lower_txt, sub_sz, false) if not lower_txt.is_empty() else Vector2.ZERO
	var left_w: float = maxf(sig_sz.x, maxf(up_sz.x, low_sz.x))

	var right_w: float = 0.0
	if not num_txt.is_empty():
		var num_sz: Vector2 = measure(num_txt, frac_sz, false)
		if den_txt.is_empty():
			right_w = num_sz.x
		else:
			var den_sz: Vector2 = measure(den_txt, frac_sz, false)
			right_w = maxf(num_sz.x, den_sz.x) + 14.0 * scale_val

	var gap: float = maxf(s_px * 0.14, 6.0 * scale_val) if right_w > 0.0 else 0.0
	var total_w: float = left_w + gap + right_w
	var sig_x: float = -total_w * 0.5 + left_w * 0.5

	var sig_pos := center_pos + Vector2(sig_x, 0.0).rotated(rot_rad)
	draw_glyph(ci, "Σ", sig_pos, sig_i, col, false, Vector2.ONE, rot_rad)
	if not upper_txt.is_empty():
		draw_glyph(ci, upper_txt, sig_pos + Vector2(0.0, -s_px * 0.58).rotated(rot_rad), sub_sz, col, false, Vector2.ONE, rot_rad)
	if not lower_txt.is_empty():
		draw_glyph(ci, lower_txt, sig_pos + Vector2(0.0, s_px * 0.58).rotated(rot_rad), sub_sz, col, false, Vector2.ONE, rot_rad)

	if not num_txt.is_empty():
		var frac_x: float = sig_x + left_w * 0.5 + gap + right_w * 0.5
		var frac_pos := center_pos + Vector2(frac_x, 0.0).rotated(rot_rad)
		if den_txt.is_empty():
			draw_glyph(ci, num_txt, frac_pos, frac_sz, col, false, Vector2.ONE, rot_rad)
		else:
			draw_fraction(ci, num_txt, den_txt, frac_pos, frac_sz, col, 7.0 * scale_val, rot_rad, 1.0)


static func draw_euler_split(
	ci: CanvasItem,
	center_pos: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	spread: float = 1.0
) -> void:
	if col.a <= 0.004:
		return
	var dx: float = float(font_size) * 3.55 * spread
	var left_c := center_pos + Vector2(-dx, 0.0)
	var right_c := center_pos + Vector2(dx, 0.0)
	draw_fraction(ci, "e^(iπ) + e^(−iπ)", "2", left_c, font_size, col, 10.0)
	draw_glyph(ci, "+", center_pos, int(round(float(font_size) * 1.1)), col)
	draw_fraction(ci, "e^(iπ) − e^(−iπ)", "2i", right_c, font_size, col, 10.0)


static func draw_euler_split_formatted(
	ci: CanvasItem,
	center_pos: Vector2,
	font_size: int,
	col: Color = Color.WHITE,
	spread: float = 1.0
) -> void:
	## Version calligraphique authentique avec vrais exposants iπ / −iπ (zéro caret '^').
	if col.a <= 0.004:
		return
	var fs: float = float(font_size)
	var half_span: float = fs * 3.15 * spread
	var bar_w: float = fs * 4.4
	var lw: float = clampf(fs * 0.07, 2.2, 5.5)
	var y_num: float = -fs * 0.56
	var y_den: float = fs * 0.62

	# Terme gauche : (e^{iπ} + e^{-iπ}) / 2
	var lc := center_pos + Vector2(-half_span, 0.0)
	ci.draw_line(lc + Vector2(-bar_w * 0.5, 0.0), lc + Vector2(bar_w * 0.5, 0.0), col, lw, true)
	draw_power(ci, "e", "iπ", lc + Vector2(-fs * 1.15, y_num), font_size, col, true)
	draw_glyph(ci, "+", lc + Vector2(0.0, y_num), font_size, col)
	draw_power(ci, "e", "−iπ", lc + Vector2(fs * 1.20, y_num), font_size, col, true)
	draw_glyph(ci, "2", lc + Vector2(0.0, y_den), font_size, col)

	# Plus central
	draw_glyph(ci, "+", center_pos, int(round(fs * 1.18)), col)

	# Terme droit : (e^{iπ} - e^{-iπ}) / (2i)
	var rc := center_pos + Vector2(half_span, 0.0)
	ci.draw_line(rc + Vector2(-bar_w * 0.5, 0.0), rc + Vector2(bar_w * 0.5, 0.0), col, lw, true)
	draw_power(ci, "e", "iπ", rc + Vector2(-fs * 1.15, y_num), font_size, col, true)
	draw_glyph(ci, "−", rc + Vector2(0.0, y_num), font_size, col)
	draw_power(ci, "e", "−iπ", rc + Vector2(fs * 1.20, y_num), font_size, col, true)
	draw_glyph(ci, "2i", rc + Vector2(0.0, y_den), font_size, col)


static func draw_integral_staff(
	ci: CanvasItem,
	p0: Vector2,
	p1: Vector2,
	thickness: float,
	col: Color,
	lower_lbl: String = "0",
	upper_lbl: String = "∞"
) -> void:
	## Bâton intégral monumental ∫ (0 -> ∞) manié par le Titan d'Euler (ref 10:00, 10:37, 11:02).
	var d: Vector2 = p1 - p0
	var length: float = d.length()
	if length < 4.0 or col.a <= 0.004:
		return
	var dir: Vector2 = d / length
	var perp := Vector2(-dir.y, dir.x)
	var hook_r: float = clampf(length * 0.045, 9.0, 22.0)

	# Corps droit élancé
	ci.draw_line(p0 + dir * hook_r, p1 - dir * hook_r, col, thickness, true)

	# Crochet bas (sens -perp)
	var prev0: Vector2 = p0 + dir * hook_r
	for k in range(1, 9):
		var a: float = float(k) / 8.0 * PI * 1.12
		var cur: Vector2 = (p0 + dir * hook_r - perp * hook_r) + (-dir * sin(a) + perp * cos(a)) * hook_r
		ci.draw_line(prev0, cur, col, thickness * 0.88, true)
		prev0 = cur
	ci.draw_circle(prev0, thickness * 0.72, col)

	# Crochet haut (sens +perp)
	var prev1: Vector2 = p1 - dir * hook_r
	for k in range(1, 9):
		var a: float = float(k) / 8.0 * PI * 1.12
		var cur: Vector2 = (p1 - dir * hook_r + perp * hook_r) + (dir * sin(a) - perp * cos(a)) * hook_r
		ci.draw_line(prev1, cur, col, thickness * 0.88, true)
		prev1 = cur
	ci.draw_circle(prev1, thickness * 0.72, col)

	var lbl_sz: int = clampi(int(round(length * 0.075)), 18, 36)
	if not lower_lbl.is_empty():
		draw_glyph(ci, lower_lbl, p0 + perp * (hook_r * 1.55) + dir * (hook_r * 0.4), lbl_sz, col)
	if not upper_lbl.is_empty():
		draw_glyph(ci, upper_lbl, p1 - perp * (hook_r * 1.55) - dir * (hook_r * 0.4), lbl_sz, col)
