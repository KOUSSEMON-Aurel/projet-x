class_name MathWeapons
extends RefCounted

## Bibliothèque d'armes mathématiques physiques dessinées sur un CanvasItem :
##   1. Arc mathématique '2 / 3 / 5' + corde tendue + flèches '×' et 'i' (Acte 6 : 04:55)
##   2. Marteaux en 'T' trigonométriques 'cos', 'sin', 'i sin' (Acte 8 : 07:05, 07:12)
##   3. Double pistolet 'cos' et 'sin' + rafales d'ondes (Acte 8)
##   4. Arme canon '= f(•)' / '= f(∞)' / '= f(π)' + rayon harmonique (Actes 10, 11, 14)
##   5. Nappes de rayons blancs diagonaux tranchant tout l'écran (Acte 11 : 10:37)


static func draw_math_bow(
	ci: CanvasItem,
	hand_front: Vector2,
	hand_back: Vector2,
	facing: float,
	pull_u: float,
	arrow_glyph: String = "×",
	col: Color = Color.WHITE
) -> void:
	## Arc forgé avec les courbes de '2' (haut) et '3' (bas) + corde tendue + flèche '×' ou 'i'.
	var bow_h: float = 56.0
	var top_tip := hand_front + Vector2(-12.0 * facing, -bow_h)
	var bot_tip := hand_front + Vector2(-12.0 * facing, bow_h)
	var mid_grip := hand_front + Vector2(10.0 * facing, 0.0)

	var pts_top := PackedVector2Array()
	var pts_bot := PackedVector2Array()
	var ctrl_t := hand_front + Vector2(22.0 * facing, -bow_h * 0.54)
	var ctrl_b := hand_front + Vector2(22.0 * facing, bow_h * 0.54)
	for k in range(17):
		var u: float = float(k) / 16.0
		var mu: float = 1.0 - u
		pts_top.append(mu * mu * top_tip + 2.0 * mu * u * ctrl_t + u * u * mid_grip)
		pts_bot.append(mu * mu * mid_grip + 2.0 * mu * u * ctrl_b + u * u * bot_tip)
	ci.draw_polyline(pts_top, col, 4.4, true)
	ci.draw_polyline(pts_bot, col, 4.4, true)

	# Glyphes '2' et '3' intégrés sur les branches de l'arc
	MathGlyphEngine.draw_glyph(ci, "2", hand_front + Vector2(16.0 * facing, -30.0), 26, Color(col.r, col.g, col.b, col.a * 0.90))
	MathGlyphEngine.draw_glyph(ci, "3", hand_front + Vector2(16.0 * facing, 30.0), 26, Color(col.r, col.g, col.b, col.a * 0.90))

	# Corde tendue jusqu'à la main arrière
	var nock: Vector2 = hand_front.lerp(hand_back, clampf(pull_u, 0.0, 1.0))
	var str_col := Color(col.r, col.g, col.b, col.a * 0.84)
	ci.draw_line(top_tip, nock, str_col, 2.0, true)
	ci.draw_line(nock, bot_tip, str_col, 2.0, true)

	if not arrow_glyph.is_empty():
		var dir := (hand_front - nock).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2(facing, 0.0)
		var tip := nock + dir * 74.0
		ci.draw_line(nock, tip, col, 3.0, true)
		MathGlyphEngine.draw_glyph(ci, arrow_glyph, tip + dir * 10.0, 34, col, arrow_glyph == "i")


static func draw_flying_arrow(
	ci: CanvasItem,
	pos: Vector2,
	dir: Vector2,
	glyph: String,
	col: Color = Color.WHITE,
	trail_len: float = 85.0
) -> void:
	var n: Vector2 = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	ci.draw_line(pos - n * trail_len, pos, Color(col.r, col.g, col.b, col.a * 0.38), 2.4, true)
	ci.draw_line(pos - n * 34.0, pos, col, 3.2, true)
	MathGlyphEngine.draw_glyph(ci, glyph, pos + n * 10.0, 38, col, glyph == "i", Vector2.ONE, n.angle())


static func draw_trig_hammer(
	ci: CanvasItem,
	pos: Vector2,
	angle: float,
	label: String,
	col: Color = Color.WHITE,
	scale_val: float = 1.0
) -> void:
	## Marteau en T trigonométrique ('cos', 'sin', 'i sin') tenu par Astrolabe (ref 07:05 & 07:12).
	if col.a <= 0.004 or scale_val <= 0.05:
		return
	var sc: float = clampf(scale_val, 0.35, 3.0)
	var shaft_len: float = 34.0 * sc
	var shaft_w: float = 7.5 * sc
	var head_w: float = maxf(34.0, float(label.length()) * 11.5 + 12.0) * sc
	var head_h: float = 14.0 * sc

	var dir := Vector2(cos(angle), sin(angle))
	var perp := Vector2(-dir.y, dir.x)
	var head_c := pos + dir * shaft_len

	# Manche du marteau
	ci.draw_line(pos - dir * (6.0 * sc), head_c, col, shaft_w, true)

	# Tête rectangulaire du marteau en T
	var p0 := head_c - perp * (head_w * 0.5) - dir * (head_h * 0.5)
	var p1 := head_c + perp * (head_w * 0.5) - dir * (head_h * 0.5)
	var p2 := head_c + perp * (head_w * 0.5) + dir * (head_h * 0.5)
	var p3 := head_c - perp * (head_w * 0.5) + dir * (head_h * 0.5)
	ci.draw_colored_polygon(PackedVector2Array([p0, p1, p2, p3]), col)

	# Étiquette contrastée gravée sur la tête du marteau (orientée lisiblement le long de la tête)
	var luma: float = (col.r + col.g + col.b) / 3.0
	var txt_col := Color(0.03, 0.03, 0.05, col.a) if luma > 0.5 else Color(0.98, 0.98, 1.0, col.a)
	var head_ang: float = angle + PI * 0.5
	if cos(head_ang) < 0.0:
		head_ang += PI
	var lbl_sz: int = clampi(int(round(11.5 * sc)), 9, 26)
	MathGlyphEngine.draw_glyph(ci, label, head_c, lbl_sz, txt_col, false, Vector2.ONE, head_ang)


static func draw_trig_gun(
	ci: CanvasItem,
	hand_pos: Vector2,
	aim_dir: Vector2,
	label: String,
	flash_u: float = 0.0,
	col: Color = Color.WHITE
) -> void:
	## Pistolet mathématique 'cos' ou 'sin' tenu au bout de la main dorée.
	var d: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else Vector2.RIGHT
	var ang: float = d.angle() if d.x >= 0.0 else atan2(-d.y, -d.x)
	var barrel_pos: Vector2 = hand_pos + d * 32.0
	MathGlyphEngine.draw_glyph(ci, label, barrel_pos, 32, col, false, Vector2.ONE, ang)
	var muzzle: Vector2 = hand_pos + d * 64.0
	if flash_u > 0.02:
		var r: float = 16.0 * flash_u
		ci.draw_circle(muzzle, r * 0.55, Color(col.r, col.g, col.b, flash_u * 0.92))
		for k in range(5):
			var a: float = d.angle() + (float(k) - 2.0) * 0.36
			var dd := Vector2(cos(a), sin(a))
			ci.draw_line(muzzle, muzzle + dd * (26.0 * flash_u), Color(col.r, col.g, col.b, flash_u * 0.85), 2.2, true)


static func draw_function_cannon(
	ci: CanvasItem,
	origin: Vector2,
	aim_dir: Vector2,
	arg_glyph: String = "•",
	size_px: int = 62,
	beam_power: float = 0.0,
	beam_len: float = 900.0,
	col: Color = Color.WHITE
) -> void:
	## L'arme iconique '= f(•)' / '= f(∞)' / '= f(π)' tenue par l'Astrolabe.
	var d: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else Vector2.RIGHT
	var text_ang: float = d.angle() if d.x >= 0.0 else atan2(-d.y, -d.x)
	var weapon_txt: String = "= f(%s)" % arg_glyph
	var w_sz: Vector2 = MathGlyphEngine.measure(weapon_txt, size_px, false)
	var center: Vector2 = origin + d * (w_sz.x * 0.56 + float(size_px) * 0.25)
	MathGlyphEngine.draw_glyph(ci, weapon_txt, center, size_px, col, false, Vector2.ONE, text_ang)

	if beam_power > 0.02:
		var bp: float = clampf(beam_power, 0.0, 1.0)
		var muzzle: Vector2 = origin + d * (w_sz.x + float(size_px) * 0.38)
		var end_p: Vector2 = muzzle + d * (beam_len * MathTokenActor.ease_out_cubic(minf(1.0, bp * 1.6)))
		ci.draw_line(muzzle, end_p, Color(col.r, col.g, col.b, 0.22 * bp), (28.0 + 36.0 * bp), true)
		ci.draw_line(muzzle, end_p, Color(col.r, col.g, col.b, 0.58 * bp), (12.0 + 16.0 * bp), true)
		ci.draw_line(muzzle, end_p, Color(col.r, col.g, col.b, 0.99 * bp), (5.0 + 6.5 * bp), true)
		ci.draw_circle(muzzle, (10.0 + 12.0 * bp), Color(col.r, col.g, col.b, 0.90 * bp))
		var perp := Vector2(-d.y, d.x)
		for k in range(1, 6):
			var p_ring: Vector2 = muzzle.lerp(end_p, float(k) / 6.0)
			var rw: float = (18.0 + float(k) * 5.0) * bp
			ci.draw_line(p_ring - perp * rw, p_ring + perp * rw, Color(col.r, col.g, col.b, 0.60 * bp), 2.0, true)


static func draw_diagonal_beam_barrage(
	ci: CanvasItem,
	center: Vector2,
	t: float,
	intensity: float,
	col: Color = Color.WHITE
) -> void:
	## Nappes de rayons blancs diagonaux tranchant tout l'écran (Acte 11 : 10:37).
	if intensity <= 0.01:
		return
	var beam_specs := [
		[-520.0, -340.0, 0.52, 22.0],
		[-180.0, -380.0, 0.56, 36.0],
		[220.0, -320.0, 0.48, 16.0],
		[-420.0, 160.0, -0.46, 26.0],
		[140.0, 210.0, -0.52, 18.0],
		[480.0, -240.0, 0.62, 28.0],
		[-60.0, -40.0, 0.54, 42.0],
	]
	for i in range(beam_specs.size()):
		var sp: Array = beam_specs[i]
		var ph: float = fposmod(t * 1.45 + float(i) * 0.27, 1.0)
		var pulse: float = sin(ph * PI)
		var b_a: float = clampf((0.28 + 0.72 * pulse) * intensity, 0.0, 1.0)
		var origin := center + Vector2(float(sp[0]), float(sp[1]))
		var ang: float = float(sp[2])
		var w: float = float(sp[3]) * (0.45 + 0.75 * pulse) * intensity
		var dir := Vector2(cos(ang), sin(ang))
		var p0 := origin - dir * 1400.0
		var p1 := origin + dir * 1400.0
		ci.draw_line(p0, p1, Color(col.r, col.g, col.b, b_a * 0.22), w * 2.4, true)
		ci.draw_line(p0, p1, Color(col.r, col.g, col.b, b_a * 0.92), w * 0.55, true)
