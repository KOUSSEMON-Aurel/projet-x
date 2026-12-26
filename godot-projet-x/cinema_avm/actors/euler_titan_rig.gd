class_name EulerTitanRig
extends Node2D

## Le Titan d'Euler (Acte 11 : 09:45 -> 11:08) — Fidèle aux références exactes (10:00, 10:37, 11:02) :
##   - Marée animée optionnelle (`show_crowd`) de 22 mini 'e^(iπ)' sautillant à la base (10:37)
##   - Pilier jambes compact : colonne serrée '/ 2 / 2 / 2 / 2'
##   - Torse V lisible sans chevauchement : '((-1)ⁿ / (2n)!) π²ⁿ  +  (π²ⁿ⁺¹ (-1)ⁿ) / (2n+1)!'
##   - Tête colossale 'M' (Σ pivoté) avec 'n = ∞' niché dans le creux et couronne 'e^(iπ)' au sommet
##   - Deux bras formules à vrais exposants ('i sin(π) + e^(2i² log...)' et '−i² log(1−i) cos(π)')
##     terminés par deux mains 'Σ' tenant le bâton intégral monumental '∫' (∞ -> 0)
##   - Modes dynamiques : 0 = levé au-dessus (10:00), 1 = garde diagonale basse (10:37 / 11:02), 2 = frappe ∫.

var assemble_u: float = 1.0
var titan_scale: float = 1.0
var anim_t: float = 0.0
var roar_intensity: float = 0.0
var staff_mode: int = 0
var staff_swing: float = 0.0
var charge_beam: float = 0.0
var integral_sweep_u: float = 0.0
var ink_invert: float = 0.0
var titan_alpha: float = 1.0
var show_crowd: bool = true


func update_titan(
	t: float,
	assemble: float = 1.0,
	swing: float = 0.0,
	roar: float = 0.0,
	charge: float = 0.0,
	sc: float = 1.0,
	mode: int = 0,
	sweep_u: float = 0.0
) -> void:
	anim_t = t
	assemble_u = clampf(assemble, 0.0, 1.0)
	staff_swing = swing
	roar_intensity = clampf(roar, 0.0, 1.0)
	charge_beam = clampf(charge, 0.0, 1.0)
	titan_scale = sc
	staff_mode = mode
	integral_sweep_u = clampf(sweep_u, 0.0, 1.0)
	queue_redraw()


func _draw_arm_formula(p_from: Vector2, p_to: Vector2, is_left: bool, sc: float, col: Color) -> void:
	var d: Vector2 = p_to - p_from
	var dist: float = d.length()
	if dist < 16.0:
		return
	var ang: float = d.angle()
	var flip_readable: bool = absf(ang) > PI * 0.5
	var draw_ang: float = ang + PI if flip_readable else ang
	var mid: Vector2 = p_from.lerp(p_to, 0.48)

	var base_sz: int = maxi(12, int(round(18.0 * sc)))
	var exp_sz: int = maxi(9, int(round(10.5 * sc)))
	var fit_scale: float = 1.0

	if is_left:
		var t_pre := "i sin(π) + e"
		var t_exp := "2i² log((1−i)/(1+i))"
		var w_pre: float = MathGlyphEngine.measure(t_pre, base_sz, false).x
		var w_exp: float = MathGlyphEngine.measure(t_exp, exp_sz, false).x
		var total_w: float = w_pre + w_exp * 0.90
		fit_scale = minf(1.0, maxf(32.0, dist - 34.0 * sc) / maxf(total_w, 1.0))
		var xf := Transform2D(draw_ang, mid) * Transform2D(0.0, Vector2(fit_scale, fit_scale), 0.0, Vector2.ZERO)
		draw_set_transform_matrix(xf)
		var x0: float = -total_w * 0.5
		MathGlyphEngine.draw_glyph(self, t_pre, Vector2(x0 + w_pre * 0.5, 0.0), base_sz, col, false)
		MathGlyphEngine.draw_glyph(self, t_exp, Vector2(x0 + w_pre + w_exp * 0.45, -float(base_sz) * 0.40), exp_sz, col, false)
	else:
		var t_e := "e"
		var t_exp := "−i² log(1−i)"
		var t_post := " cos(π)"
		var w_e: float = MathGlyphEngine.measure(t_e, base_sz, true).x
		var w_exp: float = MathGlyphEngine.measure(t_exp, exp_sz, false).x
		var w_post: float = MathGlyphEngine.measure(t_post, base_sz, false).x
		var total_w: float = w_e + w_exp * 0.90 + w_post
		fit_scale = minf(1.0, maxf(32.0, dist - 34.0 * sc) / maxf(total_w, 1.0))
		var xf := Transform2D(draw_ang, mid) * Transform2D(0.0, Vector2(fit_scale, fit_scale), 0.0, Vector2.ZERO)
		draw_set_transform_matrix(xf)
		var x0: float = -total_w * 0.5
		MathGlyphEngine.draw_glyph(self, t_e, Vector2(x0 + w_e * 0.5, 0.0), base_sz, col, true)
		MathGlyphEngine.draw_glyph(self, t_exp, Vector2(x0 + w_e + w_exp * 0.45, -float(base_sz) * 0.40), exp_sz, col, false)
		MathGlyphEngine.draw_glyph(self, t_post, Vector2(x0 + w_e + w_exp * 0.90 + w_post * 0.5, 0.0), base_sz, col, false)

	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw() -> void:
	if titan_alpha <= 0.005 or assemble_u <= 0.01:
		return

	var col: Color = Color.WHITE.lerp(Color(0.05, 0.06, 0.08, 1.0), clampf(ink_invert, 0.0, 1.0))
	col.a *= clampf(titan_alpha, 0.0, 1.0)
	var u: float = MathTokenActor.ease_out_cubic(assemble_u)
	var sc: float = titan_scale
	var breath: float = sin(anim_t * 2.5) * 4.0 * sc
	var roar_j: Vector2 = MathTokenActor.jitter_vec(anim_t, 28.0, 4.0 * roar_intensity * sc, 9.4)

	# 1. Marée optionnelle de 22 mini 'e^(iπ)' sautillant à la base (active en 10:37, désactivable en 10:00 / 11:02)
	if show_crowd:
		for i in range(22):
			var fi: float = float(i)
			var sx: float = (fi - 10.5) * 38.0 * sc + sin(anim_t * 2.8 + fi * 1.3) * 7.0 * sc
			var hop: float = absf(sin(anim_t * 4.8 + fi * 0.85))
			var sy: float = -hop * 14.0 * sc - 12.0 * sc
			var c_mini := Color(col.r, col.g, col.b, col.a * u * 0.90)
			MathGlyphEngine.draw_power(self, "e", "iπ", Vector2(sx, sy), int(round(23.0 * sc)), c_mini, true)

	# 2. Pilier jambes compact & serré : '/ 2 / 2 / 2 / 2'
	var tower_base_y: float = -46.0 * sc if show_crowd else -24.0 * sc
	var step_h: float = 31.0 * sc * u
	for lv in range(4):
		var lu: float = float(lv) / 3.0
		var ty: float = tower_base_y - float(lv) * step_h
		var bw: float = lerpf(82.0, 108.0, lu) * sc
		MathGlyphEngine.draw_glyph(self, "2", Vector2(0.0, ty), int(round(29.0 * sc)), col)
		draw_line(Vector2(-bw * 0.5, ty - 15.5 * sc), Vector2(bw * 0.5, ty - 15.5 * sc), col, 2.8 * sc, true)
	var tower_top_y: float = tower_base_y - 3.0 * step_h - 15.5 * sc

	# 3. Torse en V centré directement au-dessus de la barre supérieure, zéro chevauchement
	var torso_c := Vector2(0.0, tower_top_y - 54.0 * sc + breath) + roar_j * 0.35
	var f_sz: int = int(round(19.0 * sc))
	MathGlyphEngine.draw_fraction(self, "(−1)ⁿ", "(2n)!", torso_c + Vector2(-58.0 * sc, -16.0 * sc), f_sz, col, 4.0 * sc)
	MathGlyphEngine.draw_power(self, "π", "2n", torso_c + Vector2(-8.0 * sc, -16.0 * sc), int(round(26.0 * sc)), col, false)
	MathGlyphEngine.draw_glyph(self, "+", torso_c + Vector2(36.0 * sc, -16.0 * sc), int(round(28.0 * sc)), col)
	MathGlyphEngine.draw_fraction(self, "π²ⁿ⁺¹ (−1)ⁿ", "(2n+1)!", torso_c + Vector2(10.0 * sc, 28.0 * sc), int(round(17.5 * sc)), col, 5.0 * sc)

	# 4. Tête colossale 'M' (Σ retourné) + 'n = ∞' dans le creux + couronne 'e^(iπ)'
	var head_c := torso_c + Vector2(0.0, -96.0 * sc - roar_intensity * 8.0 * sc) + roar_j
	var head_rot: float = sin(anim_t * 1.9) * 0.05 - roar_intensity * 0.07
	MathGlyphEngine.draw_glyph(self, "M", head_c, int(round(134.0 * sc)), col, false, Vector2(1.18, 0.96 + roar_intensity * 0.12), head_rot)
	MathGlyphEngine.draw_glyph(self, "n = ∞", head_c + Vector2(0.0, 44.0 * sc).rotated(head_rot), int(round(19.0 * sc)), col, false, Vector2.ONE, head_rot)
	MathGlyphEngine.draw_power(self, "e", "iπ", head_c + Vector2(0.0, -76.0 * sc).rotated(head_rot), int(round(46.0 * sc)), col, true)

	# 5. Bras articulés dégagés vers l'extérieur -> deux mains 'Σ' tenant le bâton ∫ !
	var sh_l := torso_c + Vector2(-96.0 * sc, -64.0 * sc)
	var sh_r := torso_c + Vector2(96.0 * sc, -64.0 * sc)
	var hand_l: Vector2
	var hand_r: Vector2

	if staff_mode == 0:
		# Mode levé majestueux au-dessus de la tête (ref 10:00)
		hand_l = head_c + Vector2(-235.0 * sc, -110.0 * sc + staff_swing * 34.0 * sc) * u
		hand_r = head_c + Vector2(210.0 * sc, -165.0 * sc - staff_swing * 34.0 * sc) * u
	elif staff_mode == 1:
		# Mode garde diagonale basse devant le bassin (ref 10:37 & 11:02 — ne coupe ni visage ni torse)
		hand_l = torso_c + Vector2(-230.0 * sc, 36.0 * sc + staff_swing * 22.0 * sc) * u
		hand_r = torso_c + Vector2(230.0 * sc, 72.0 * sc - staff_swing * 22.0 * sc) * u
	else:
		# Mode frappe / balayage intégral ∫ sur la droite
		var sw: float = staff_swing
		hand_l = torso_c + Vector2(-175.0 * sc, -85.0 * sc + sw * 88.0 * sc) * u
		hand_r = torso_c + Vector2(255.0 * sc, -45.0 * sc + sw * 120.0 * sc) * u

	_draw_arm_formula(sh_l, hand_l, true, sc, col)
	_draw_arm_formula(sh_r, hand_r, false, sc, col)

	var staff_dir: Vector2 = (hand_r - hand_l).normalized()
	if staff_dir.length_squared() < 0.01:
		staff_dir = Vector2.RIGHT
	var staff_ang: float = staff_dir.angle()
	MathGlyphEngine.draw_glyph(self, "Σ", hand_l, int(round(42.0 * sc)), col, false, Vector2.ONE, staff_ang * 0.35)
	MathGlyphEngine.draw_glyph(self, "Σ", hand_r, int(round(42.0 * sc)), col, false, Vector2.ONE, staff_ang * 0.35)

	# 6. Bâton intégral monumental ∫ (∞ -> 0) dégagé du visage et du torse
	var staff_p0: Vector2 = hand_l - staff_dir * (155.0 * sc)
	var staff_p1: Vector2 = hand_r + staff_dir * (155.0 * sc)
	MathGlyphEngine.draw_integral_staff(self, staff_p0, staff_p1, 9.0 * sc, col, "∞", "0")

	# 7. Aire intégrale balayée (bandes verticales sous courbe quand le Titan fauche avec ∫)
	if integral_sweep_u > 0.01:
		var su: float = clampf(integral_sweep_u, 0.0, 1.0)
		var base_sweep_y: float = tower_base_y + 18.0 * sc
		for bi in range(14):
			var bu: float = float(bi) / 13.0
			if bu > su:
				break
			var bx: float = lerpf(150.0 * sc, 520.0 * sc, bu)
			var bh: float = (115.0 + 135.0 * sin(bu * PI)) * sc
			draw_rect(Rect2(Vector2(bx - 10.0 * sc, base_sweep_y - bh), Vector2(18.0 * sc, bh)), Color(col.r, col.g, col.b, 0.14 * su), true)
			draw_line(Vector2(bx, base_sweep_y), Vector2(bx, base_sweep_y - bh), Color(col.r, col.g, col.b, 0.55 * su), 1.6 * sc, true)

	# 8. Charge blanche douce au climax
	if charge_beam > 0.02:
		var cb: float = clampf(charge_beam, 0.0, 1.0)
		var core := head_c + Vector2(0.0, -18.0 * sc)
		var halo_tex: Texture2D = preload("res://labo/assets/soft_halo.png")
		var hr: float = 195.0 * sc * cb
		draw_texture_rect(halo_tex, Rect2(core - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, Color(1.0, 1.0, 1.0, cb * 0.30))
