class_name HyperspherePortal
extends RefCounted

## Accessoires poétiques & géométriques des Actes 12 à 14 :
##   - Coin protecteur en 'L' (Acte 12 Whiteout & Acte 14 porte biseautée lumineuse 'i e^(iπ)')
##   - Grille inclinée avec '= f(π)' (ref 11:15 & 12:46)
##   - Hypersphère N-dimensionnelle animée (2n = 0 -> 4 -> 14 -> 70 -> ∞) :
##     grands cercles 3D en rotation jusqu'à l'orbe blanc pur incandescent (refs 13:10..13:24 !)
##   - Équation dynamique sans chevauchement : e^π = Σ_{2n=K}^∞  π^(K/2) / Γ(K/2 + 1)


static func draw_l_corner(
	ci: CanvasItem,
	corner_pos: Vector2,
	arm_w: float,
	arm_h: float,
	thickness: float = 14.0,
	col: Color = Color.WHITE,
	glow_col: Color = Color(1.0, 1.0, 1.0, 0.20),
	beveled_glow: bool = false
) -> void:
	## Équerre protectrice en 'L' (ref 11:27 encre noire sur blanc, ref 12:36 cadre biseauté lumineux sur noir).
	if col.a <= 0.004:
		return
	var p_left := corner_pos + Vector2(-arm_w, 0.0)
	var p_top := corner_pos + Vector2(0.0, -arm_h)

	if beveled_glow:
		var half_t: float = thickness * 0.5
		var bevel: float = thickness * 1.35
		# Lueur douce alignée sans carré débordant (ref 12:36, ref_756)
		if glow_col.a > 0.008:
			var g_fade := Color(glow_col.r, glow_col.g, glow_col.b, 0.0)
			var gw: float = half_t * 1.75
			ci.draw_polygon(
				PackedVector2Array([
					p_left + Vector2(0.0, -gw),
					corner_pos + Vector2(gw, -gw),
					corner_pos + Vector2(gw, gw),
					p_left + Vector2(0.0, gw),
				]),
				PackedColorArray([g_fade, glow_col, glow_col, g_fade])
			)
			ci.draw_polygon(
				PackedVector2Array([
					corner_pos + Vector2(-gw, gw),
					corner_pos + Vector2(gw, gw),
					p_top + Vector2(gw, 0.0),
					p_top + Vector2(-gw, bevel),
				]),
				PackedColorArray([glow_col, glow_col, g_fade, g_fade])
			)

		# Poutre horizontale du bas (dégradé progressif depuis la gauche jusqu'au coin)
		var c_fade := Color(col.r, col.g, col.b, 0.0)
		var c_mid := Color(col.r, col.g, col.b, col.a * 0.58)
		var c_full := col
		var p_mid := p_left.lerp(corner_pos, 0.35)
		ci.draw_polygon(
			PackedVector2Array([
				p_left + Vector2(0.0, -half_t),
				p_mid + Vector2(0.0, -half_t),
				p_mid + Vector2(0.0, half_t),
				p_left + Vector2(0.0, half_t),
			]),
			PackedColorArray([c_fade, c_mid, c_mid, c_fade])
		)
		ci.draw_polygon(
			PackedVector2Array([
				p_mid + Vector2(0.0, -half_t),
				corner_pos + Vector2(half_t, -half_t),
				corner_pos + Vector2(half_t, half_t),
				p_mid + Vector2(0.0, half_t),
			]),
			PackedColorArray([c_mid, c_full, c_full, c_mid])
		)

		# Montant vertical droit avec biseau à 45° au sommet (ref_756)
		var jamb := PackedVector2Array([
			corner_pos + Vector2(-half_t, half_t),
			corner_pos + Vector2(half_t, half_t),
			p_top + Vector2(half_t, 0.0),
			p_top + Vector2(-half_t, bevel),
		])
		ci.draw_colored_polygon(jamb, c_full)
		# Subtil relief interne le long de l'arête
		ci.draw_line(
			corner_pos + Vector2(-half_t, -half_t * 0.2),
			p_top + Vector2(-half_t, bevel),
			Color(col.r * 0.78, col.g * 0.80, col.b * 0.86, col.a * 0.55),
			maxf(1.5, thickness * 0.14),
			true
		)
		return

	# Mode net classique (Acte 12 / 11:27 / 11:45)
	if glow_col.a > 0.01:
		ci.draw_line(p_left, corner_pos, glow_col, thickness * 2.2, true)
		ci.draw_line(corner_pos, p_top, glow_col, thickness * 2.2, true)
	ci.draw_line(p_left, corner_pos, col, thickness, true)
	ci.draw_line(corner_pos, p_top, col, thickness, true)
	ci.draw_rect(Rect2(corner_pos - Vector2(thickness * 0.5, thickness * 0.5), Vector2(thickness, thickness)), col, true)


static func draw_hypersphere_orb(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	dim_progress: float,
	t: float,
	alpha: float = 1.0
) -> void:
	## Évolution fidèle du Cercle Unité vers l'Hypersphère 3D/N-D puis Orbe Blanc Pur (13:00 -> 13:24) :
	##   dim_progress 0.00..0.15 : simple Cercle Unité fin + axes discrets
	##   dim_progress 0.15..0.82 : grands cercles 3D en rotation avec tri avant/arrière
	##   dim_progress 0.60..1.00 : incandescence blanche pure rayonnante (ref 13:15..13:24, ref_803 !)
	if alpha <= 0.005 or radius <= 0.5:
		return
	var a: float = clampf(alpha, 0.0, 1.0)
	var dp: float = clampf(dim_progress, 0.0, 1.0)

	# 1. Halo blanc extérieur sans banding
	if dp > 0.16:
		var halo_tex: Texture2D = preload("res://labo/assets/soft_halo.png")
		var ha: float = clampf((dp - 0.16) / 0.84, 0.0, 1.0)
		var hr: float = radius * lerpf(1.42, 2.65, ha)
		ci.draw_texture_rect(halo_tex, Rect2(center - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, Color(1.0, 1.0, 1.0, ha * 0.72 * a))

	# 2. Remplissage blanc progressif vers l'orbe incandescent
	if dp > 0.52:
		var fill_u: float = clampf((dp - 0.52) / 0.36, 0.0, 1.0)
		var r_pulse: float = radius * (0.98 + 0.03 * sin(t * 8.0) * fill_u)
		ci.draw_circle(center, r_pulse, Color(1.0, 1.0, 1.0, MathTokenActor.ease_in_out_cubic(fill_u) * 0.98 * a))

	# 3. Axes fins intérieurs quand encore proche du Cercle 2D
	if dp < 0.72:
		var ax_a: float = (1.0 - dp / 0.72) * 0.25 * a
		ci.draw_line(center + Vector2(-radius, 0.0), center + Vector2(radius, 0.0), Color(1.0, 1.0, 1.0, ax_a), 1.2, true)
		ci.draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, radius), Color(1.0, 1.0, 1.0, ax_a), 1.2, true)

	# 4. Grands cercles 3D en rotation réelle (yaw/pitch) avec atténuation de profondeur z
	if dp > 0.12 and dp < 0.94:
		var ring_vis: float = minf(1.0, (dp - 0.12) / 0.16) * minf(1.0, (0.94 - dp) / 0.20)
		var n_rings: int = clampi(int(round(lerpf(3.0, 9.0, dp))), 3, 9)
		var segs: int = 44
		for ri in range(n_rings):
			var fr: float = float(ri)
			var plane_yaw: float = fr * (PI / float(n_rings)) + t * (0.95 + fr * 0.16) * (1.0 if ri % 2 == 0 else -1.0)
			var plane_pitch: float = 0.42 + fr * 0.37 + sin(t * (1.15 + fr * 0.19)) * 0.48
			var cy: float = cos(plane_yaw); var sy: float = sin(plane_yaw)
			var cp: float = cos(plane_pitch); var sp: float = sin(plane_pitch)
			for s in range(segs):
				var a0: float = TAU * float(s) / float(segs)
				var a1: float = TAU * float(s + 1) / float(segs)
				var q0 := Vector3(cos(a0) * radius, sin(a0) * radius, 0.0)
				var q1 := Vector3(cos(a1) * radius, sin(a1) * radius, 0.0)
				# Rotation pitch autour X puis yaw autour Y
				var r0y := Vector3(q0.x, q0.y * cp - q0.z * sp, q0.y * sp + q0.z * cp)
				var r1y := Vector3(q1.x, q1.y * cp - q1.z * sp, q1.y * sp + q1.z * cp)
				var p0 := Vector3(r0y.x * cy + r0y.z * sy, r0y.y, -r0y.x * sy + r0y.z * cy)
				var p1 := Vector3(r1y.x * cy + r1y.z * sy, r1y.y, -r1y.x * sy + r1y.z * cy)
				var z_norm: float = clampf(((p0.z + p1.z) * 0.5 / maxf(1.0, radius) + 1.0) * 0.5, 0.0, 1.0)
				var seg_a: float = lerpf(0.18, 0.88, z_norm) * ring_vis * a
				var seg_w: float = lerpf(1.1, 2.2, z_norm)
				ci.draw_line(center + Vector2(p0.x, p0.y), center + Vector2(p1.x, p1.y), Color(1.0, 1.0, 1.0, seg_a), seg_w, true)

	# 5. Contour net du cercle extérieur
	ci.draw_arc(center, radius, 0.0, TAU, 84, Color(1.0, 1.0, 1.0, 0.96 * a), 2.8, true)


static func _draw_mini_frac(
	ci: CanvasItem,
	pos: Vector2,
	num_txt: String,
	den_txt: String,
	font_size: int,
	col: Color
) -> float:
	var fs: float = float(font_size)
	var num_sz: Vector2 = MathGlyphEngine.measure(num_txt, font_size, false)
	var den_sz: Vector2 = MathGlyphEngine.measure(den_txt, font_size, false)
	var bar_w: float = maxf(num_sz.x, den_sz.x) + fs * 0.35
	var lw: float = clampf(fs * 0.09, 1.4, 3.2)
	ci.draw_line(pos + Vector2(-bar_w * 0.5, 0.0), pos + Vector2(bar_w * 0.5, 0.0), col, lw, true)
	MathGlyphEngine.draw_glyph(ci, num_txt, pos + Vector2(0.0, -fs * 0.56), font_size, col)
	MathGlyphEngine.draw_glyph(ci, den_txt, pos + Vector2(0.0, fs * 0.60), font_size, col)
	return bar_w


static func draw_hypersphere_equation(
	ci: CanvasItem,
	center: Vector2,
	size_px: int,
	n_label: String = "∞",
	include_i: bool = false,
	reveal_u: float = 1.0,
	col: Color = Color.WHITE
) -> void:
	## Formule fidèle à ref 13:07 & 13:23 (ref_787, ref_803), zéro chevauchement :
	##   e^π = Σ_{2n=K}^∞  π^(K/2) / Γ(K/2 + 1)   (ou e^(iπ) = ... (iπ)^(K/2) ...)
	if reveal_u <= 0.01 or col.a <= 0.004:
		return
	var fs: float = float(size_px)
	var u: float = clampf(reveal_u, 0.0, 1.0)

	# Mesures exactes de chaque bloc pour placement dynamique sans collision
	var exp_str: String = "iπ" if include_i else "π"
	var base_sz: Vector2 = MathGlyphEngine.measure("e", size_px, true)
	var exp_sz: Vector2 = MathGlyphEngine.measure(exp_str, maxi(10, int(round(fs * 0.50))), false)
	var w1: float = base_sz.x + exp_sz.x + fs * 0.06

	var eq_sz: Vector2 = MathGlyphEngine.measure("=", size_px, false)
	var w2: float = eq_sz.x

	var sig_i: int = int(round(fs * 1.54))
	var sup_i: int = maxi(10, int(round(fs * 0.44)))
	var sub_i: int = maxi(10, int(round(fs * 0.36)))
	var lower_str: String = "2n = %s" % n_label
	var sig_sz: Vector2 = MathGlyphEngine.measure("Σ", sig_i, false)
	var low_sz: Vector2 = MathGlyphEngine.measure(lower_str, sub_i, false)
	var w3: float = maxf(sig_sz.x, low_sz.x)

	var num_base: String = "(iπ)" if include_i else "π"
	var num_fs: int = maxi(12, int(round(fs * 0.86)))
	var mini_fs: int = maxi(9, int(round(fs * 0.30)))
	var num_base_sz: Vector2 = MathGlyphEngine.measure(num_base, num_fs, false)
	var mini_w: float = maxf(MathGlyphEngine.measure(n_label, mini_fs, false).x, MathGlyphEngine.measure("2", mini_fs, false).x) + float(mini_fs) * 0.35
	var w_num: float = num_base_sz.x + mini_w + fs * 0.06

	var den_fs: int = maxi(12, int(round(fs * 0.72)))
	var gamma_sz: Vector2 = MathGlyphEngine.measure("Γ(", den_fs, false)
	var plus1_sz: Vector2 = MathGlyphEngine.measure("+ 1)", den_fs, false)
	var w_den: float = gamma_sz.x + mini_w + plus1_sz.x + fs * 0.14

	var bar_w: float = maxf(w_num, w_den) + fs * 0.36
	var gap12: float = fs * 0.24
	var gap23: float = fs * 0.26
	var gap34: float = fs * 0.26
	var total_w: float = w1 + gap12 + w2 + gap23 + w3 + gap34 + bar_w
	var x_cursor: float = center.x - total_w * 0.5

	# 1. e^π = (ou e^(iπ) =)
	var a1: float = clampf(u * 3.0, 0.0, 1.0)
	var c1 := Color(col.r, col.g, col.b, col.a * a1)
	MathGlyphEngine.draw_power(ci, "e", exp_str, Vector2(x_cursor + w1 * 0.5, center.y), size_px, c1, true)
	x_cursor += w1 + gap12
	MathGlyphEngine.draw_glyph(ci, "=", Vector2(x_cursor + w2 * 0.5, center.y), size_px, c1)
	x_cursor += w2 + gap23

	# 2. Σ_{2n=K}^∞
	var a2: float = clampf((u - 0.15) * 2.5, 0.0, 1.0)
	if a2 > 0.01:
		var c2 := Color(col.r, col.g, col.b, col.a * a2)
		var sig_c := Vector2(x_cursor + w3 * 0.5, center.y)
		MathGlyphEngine.draw_glyph(ci, "Σ", sig_c, sig_i, c2)
		MathGlyphEngine.draw_glyph(ci, "∞", sig_c + Vector2(0.0, -fs * 0.90), sup_i, c2)
		MathGlyphEngine.draw_glyph(ci, lower_str, sig_c + Vector2(0.0, fs * 0.92), sub_i, c2)
	x_cursor += w3 + gap34

	# 3. π^(K/2) / Γ(K/2 + 1)
	var a3: float = clampf((u - 0.35) * 2.2, 0.0, 1.0)
	if a3 > 0.01:
		var c3 := Color(col.r, col.g, col.b, col.a * a3)
		var frac_cx: float = x_cursor + bar_w * 0.5
		ci.draw_line(Vector2(frac_cx - bar_w * 0.5, center.y), Vector2(frac_cx + bar_w * 0.5, center.y), c3, clampf(fs * 0.065, 2.2, 5.5), true)

		# Numérateur : π^(K/2) ou (iπ)^(K/2)
		var num_y: float = center.y - fs * 0.58
		var num_x0: float = frac_cx - w_num * 0.5
		MathGlyphEngine.draw_glyph(ci, num_base, Vector2(num_x0 + num_base_sz.x * 0.5, num_y), num_fs, c3)
		_draw_mini_frac(ci, Vector2(num_x0 + num_base_sz.x + fs * 0.04 + mini_w * 0.5, num_y - fs * 0.38), n_label, "2", mini_fs, c3)

		# Dénominateur : Γ(K/2 + 1)
		var den_y: float = center.y + fs * 0.68
		var den_x0: float = frac_cx - w_den * 0.5
		MathGlyphEngine.draw_glyph(ci, "Γ(", Vector2(den_x0 + gamma_sz.x * 0.5, den_y), den_fs, c3)
		var mf_x: float = den_x0 + gamma_sz.x + fs * 0.05 + mini_w * 0.5
		_draw_mini_frac(ci, Vector2(mf_x, den_y - fs * 0.02), n_label, "2", mini_fs, c3)
		MathGlyphEngine.draw_glyph(ci, "+ 1)", Vector2(den_x0 + gamma_sz.x + fs * 0.10 + mini_w + plus1_sz.x * 0.5, den_y), den_fs, c3)
