class_name UnitCircleRig
extends Node2D

## Cercle Unité complet fidèle à Animation vs. Math (Actes 7, 8, 9, 10, 11, 12) :
##   - Droite graduée '0 — 1 — 2 — 3' -> rotation du rayon pour tracer le Cercle Unité
##   - Secteurs grisés '1 rad..6 rad' + repères axes '1, i, -1, -i' + centre '0'
##   - Fine grille cartésienne gris-blanc STRICTEMENT CLIPPÉE à l'intérieur du cercle
##   - Roue pointillée & encoches cardinales (show_dashed_wheel / wheel_grip_angle, Acte 12 11:15)
##   - Projection des ondes orthogonales cos (verticale π, 2π, 3π) et sin (horizontale π, 2π, 3π, t)
##   - Ruban hélicoïdal 3D réglé trié en profondeur 'cos(θ) + i sin(θ)' (6π, 7π, 8π) !

var circle_radius: float = 190.0
var draw_progress: float = 1.0        # 0..1 tracé progressif du cercle
var show_radians_count: int = 0       # 0..6 secteurs 1 rad..6 rad
var show_axes_labels: bool = true     # 1, i, -1, -i, 0
var grid_alpha: float = 0.0           # 0..1 grille cartésienne masquée à l'intérieur du cercle
var grid_cell_px: float = 44.0
var radius_angle: float = 0.0         # Angle courant du rayon (rad, 0 = droite, -PI/2 = haut)
var show_radius: bool = true
var show_trig_triangle: bool = false  # Projections cos (horizontal) et sin (vertical)
var show_ortho_waves: float = 0.0     # 0..1 ondes sin (horizontale) + cos (verticale) ref 07:05
var show_helix_3d: float = 0.0        # 0..1 ruban hélicoïdal 3D cos + i sin montant vers le haut
var helix_phase: float = 0.0
var helix_perspective: float = 1.0    # 0..1 profondeur perspective 3D de l'hélice
var show_dashed_wheel: bool = false   # Roue pointillée + encoches cardinales (Acte 12 ref 11:15)
var wheel_grip_angle: float = 0.0     # Angle de prise sur la roue pointillée
var circle_alpha: float = 1.0
var line_width: float = 2.8


func get_radius_point_world(frac: float = 1.0) -> Vector2:
	var p_local := Vector2(cos(radius_angle), sin(radius_angle)) * (circle_radius * frac)
	return to_global(p_local)


func _draw() -> void:
	if circle_alpha <= 0.005 or draw_progress <= 0.005:
		return

	var r: float = circle_radius
	var a: float = clampf(circle_alpha, 0.0, 1.0)
	var col_main := Color(1.0, 1.0, 1.0, a)
	var col_soft := Color(1.0, 1.0, 1.0, 0.42 * a)

	# Si l'hélice 3D est active, le ruban 3D gère le socle en perspective + ruban réglé
	if show_helix_3d > 0.01:
		_draw_helix_3d_ribbon(r, a)
		return

	# 1. Fine grille cartésienne STRICTEMENT CLIPPÉE à l'intérieur du cercle
	if grid_alpha > 0.008 and draw_progress > 0.85:
		var ga: float = clampf(grid_alpha, 0.0, 1.0) * a
		var step: float = maxf(24.0, grid_cell_px)
		var g_col := Color(1.0, 1.0, 1.0, 0.13 * ga)
		var p_col := Color(1.0, 1.0, 1.0, 0.34 * ga)
		var n_max: int = int(floor(r / step))
		for ix in range(-n_max, n_max + 1):
			var x: float = float(ix) * step
			var rem: float = r * r - x * x
			if rem <= 1.0:
				continue
			var hy: float = sqrt(rem)
			draw_line(Vector2(x, -hy), Vector2(x, hy), g_col, 1.1, true)
		for iy in range(-n_max, n_max + 1):
			var y: float = float(iy) * step
			var rem: float = r * r - y * y
			if rem <= 1.0:
				continue
			var hx: float = sqrt(rem)
			draw_line(Vector2(-hx, y), Vector2(hx, y), g_col, 1.1, true)
		for ix in range(-n_max, n_max + 1):
			var x: float = float(ix) * step
			for iy in range(-n_max, n_max + 1):
				var y: float = float(iy) * step
				if x * x + y * y < (r - 6.0) * (r - 6.0):
					draw_circle(Vector2(x, y), 1.65, p_col)

	# 2. Secteurs grisés '1 rad .. 6 rad' (fidèle ref 05:40 !)
	if show_radians_count > 0:
		var rad_cnt: int = clampi(show_radians_count, 0, 6)
		for k in range(rad_cnt):
			var a0: float = -float(k) * 1.0
			var a1: float = -float(k + 1) * 1.0
			var poly := PackedVector2Array([Vector2.ZERO])
			var segs: int = 14
			for s in range(segs + 1):
				var ang: float = lerpf(a0, a1, float(s) / float(segs))
				poly.append(Vector2(cos(ang), sin(ang)) * (r - 1.5))
			var shade: float = 0.24 if (k % 2 == 0) else 0.15
			draw_colored_polygon(poly, Color(0.85, 0.87, 0.92, shade * a))
			var tick_dir := Vector2(cos(a1), sin(a1))
			draw_line(Vector2.ZERO, tick_dir * r, Color(1.0, 1.0, 1.0, 0.46 * a), 1.3, true)
			draw_line(tick_dir * (r - 8.0), tick_dir * (r + 10.0), Color(1.0, 1.0, 1.0, 0.78 * a), 1.6, true)
			var mid_a: float = (a0 + a1) * 0.5
			var lbl_p := Vector2(cos(mid_a), sin(mid_a)) * (r * 0.74)
			var lsz: int = clampi(int(round(r * 0.115)), 14, 28)
			MathGlyphEngine.draw_glyph(self, "%d rad" % (k + 1), lbl_p, lsz, Color(1.0, 1.0, 1.0, 0.92 * a))
		# Petit arc d'angle intérieur
		draw_arc(Vector2.ZERO, r * 0.20, 0.0, -float(rad_cnt), 36, Color(1.0, 1.0, 1.0, 0.58 * a), 1.6, true)

	# 3. Axes principaux discrets et contour razor-sharp du Cercle Unité
	if not show_dashed_wheel:
		draw_line(Vector2(-r, 0.0), Vector2(r, 0.0), Color(1.0, 1.0, 1.0, 0.24 * a), 1.3, true)
		draw_line(Vector2(0.0, -r), Vector2(0.0, r), Color(1.0, 1.0, 1.0, 0.24 * a), 1.3, true)
		var arc_span: float = TAU * clampf(draw_progress, 0.0, 1.0)
		draw_arc(Vector2.ZERO, r, 0.0, -arc_span, 96, col_main, line_width, true)
	else:
		# Roue pointillée + 4 encoches cardinales + prise tangente (Acte 12 11:15, ref_675)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, Color(1.0, 1.0, 1.0, 0.88 * a), maxf(1.8, line_width * 0.72), true)
		var r_inner: float = r * 0.82
		var dashes: int = 28
		for di in range(dashes):
			var da0: float = wheel_grip_angle + float(di) * (TAU / float(dashes))
			var da1: float = da0 + (TAU / float(dashes)) * 0.48
			draw_arc(Vector2.ZERO, r_inner, da0, da1, 4, Color(1.0, 1.0, 1.0, 0.42 * a), 1.5, true)
		for ci in range(4):
			var ca: float = wheel_grip_angle + float(ci) * (PI * 0.5)
			var cdir := Vector2(cos(ca), sin(ca))
			draw_line(cdir * (r - 12.0), cdir * (r + 8.0), Color(1.0, 1.0, 1.0, 0.92 * a), 2.0, true)
		var grip_p := Vector2(cos(wheel_grip_angle), sin(wheel_grip_angle)) * r
		draw_circle(grip_p, 4.8, col_main)

	# 4. Repères d'axes '1, i, -1, -i, 0'
	if show_axes_labels:
		var lbl_sz: int = clampi(int(round(r * 0.145)), 18, 34)
		var pad: float = maxf(22.0, r * 0.13)
		MathGlyphEngine.draw_glyph(self, "1", Vector2(r + pad, 0.0), lbl_sz, col_main)
		MathGlyphEngine.draw_glyph(self, "−1", Vector2(-r - pad * 1.15, 0.0), lbl_sz, col_main)
		MathGlyphEngine.draw_glyph(self, "i", Vector2(0.0, -r - pad), lbl_sz, col_main, true)
		MathGlyphEngine.draw_glyph(self, "−i", Vector2(0.0, r + pad), lbl_sz, col_main, true)
		MathGlyphEngine.draw_glyph(self, "0", Vector2(14.0, 16.0), maxi(14, int(round(float(lbl_sz) * 0.78))), col_soft)

	# 5. Rayon actif + triangle cos/sin + point lumineux sur la circonférence
	var tip := Vector2(cos(radius_angle), sin(radius_angle)) * r
	if show_radius and not show_dashed_wheel:
		draw_line(Vector2.ZERO, tip, col_main, maxf(2.4, line_width * 0.95), true)
		draw_circle(Vector2.ZERO, 4.2, col_main)
		draw_circle(tip, 5.8, col_main)

		if show_trig_triangle:
			var proj_x := Vector2(tip.x, 0.0)
			var proj_y := Vector2(0.0, tip.y)
			draw_line(Vector2.ZERO, proj_x, Color(0.95, 0.97, 1.0, 0.92 * a), 2.8, true)
			draw_line(proj_x, tip, Color(0.95, 0.97, 1.0, 0.92 * a), 2.8, true)
			draw_line(tip, proj_y, Color(1.0, 1.0, 1.0, 0.36 * a), 1.3, true)
			if show_ortho_waves <= 0.05:
				var tsz: int = clampi(int(round(r * 0.14)), 15, 26)
				MathGlyphEngine.draw_glyph(self, "cos", Vector2(tip.x * 0.5, 20.0), tsz, Color(1.0, 1.0, 1.0, 0.88 * a))
				MathGlyphEngine.draw_glyph(self, "sin", Vector2(tip.x + (24.0 if tip.x >= 0.0 else -24.0), tip.y * 0.5), tsz, Color(1.0, 1.0, 1.0, 0.88 * a))

	# 6. Ondes sinusoïdales orthogonales (horizontale = sin, verticale = cos) calibrées sur ref 07:05 (625, 410), r=75
	if show_ortho_waves > 0.01:
		var wu: float = clampf(show_ortho_waves, 0.0, 1.0)
		var wave_len_x: float = maxf(r * 6.4, 480.0) * wu
		var wave_len_y: float = maxf(r * 4.8, 360.0) * wu
		var half_period_x: float = maxf(r * 1.95, 146.0)
		var half_period_y: float = maxf(r * 1.75, 132.0)
		var c_axis := Color(1.0, 1.0, 1.0, 0.38 * a * wu)
		var c_wave := Color(1.0, 1.0, 1.0, 0.94 * a * wu)
		var g_sz: int = clampi(int(round(r * 0.24)), 16, 24)

		# Petites encoches cardinales sur le cercle (ref_425)
		for ci in range(8):
			var ca: float = float(ci) * (PI * 0.25)
			var cd := Vector2(cos(ca), sin(ca))
			draw_line(cd * (r - 5.0), cd * (r + 5.0), Color(1.0, 1.0, 1.0, 0.48 * a), 1.2, true)

		# Axe horizontal (sin -> 3π, 2π, π, t)
		draw_line(Vector2(-r * 1.25, 0.0), Vector2(r + wave_len_x, 0.0), c_axis, 1.4, true)
		var prev_h := Vector2(r, sin(radius_angle) * r)
		draw_line(tip, prev_h, Color(1.0, 1.0, 1.0, 0.38 * a * wu), 1.2, true)
		var steps_h: int = 96
		for s in range(1, steps_h + 1):
			var u: float = float(s) / float(steps_h)
			var dx: float = u * wave_len_x
			var wx: float = r + dx
			var theta: float = radius_angle - (dx / half_period_x) * PI
			var wy: float = sin(theta) * r
			var cur := Vector2(wx, wy)
			draw_line(prev_h, cur, c_wave, 2.2, true)
			prev_h = cur

		var h_ticks := [[0.25, "3π"], [1.45, "2π"], [2.65, "π"]]
		for tk in h_ticks:
			var mx: float = r + float(tk[0]) * half_period_x * 0.85
			if mx < r + wave_len_x - 22.0:
				draw_line(Vector2(mx, -4.0), Vector2(mx, 4.0), c_axis, 1.2, true)
				MathGlyphEngine.draw_glyph(self, str(tk[1]), Vector2(mx, 20.0), g_sz, Color(1.0, 1.0, 1.0, 0.82 * a * wu))
		if wave_len_x > 80.0:
			MathGlyphEngine.draw_glyph(self, "t", Vector2(r + wave_len_x + 14.0, 0.0), g_sz, Color(1.0, 1.0, 1.0, 0.82 * a * wu), true)

		# Axe vertical (cos montant vers le haut : 3π, 2π, π)
		draw_line(Vector2(0.0, r * 1.25), Vector2(0.0, -r - wave_len_y), c_axis, 1.4, true)
		var prev_v := Vector2(cos(radius_angle) * r, -r)
		draw_line(tip, prev_v, Color(1.0, 1.0, 1.0, 0.38 * a * wu), 1.2, true)
		var steps_v: int = 84
		for s in range(1, steps_v + 1):
			var u: float = float(s) / float(steps_v)
			var dy: float = u * wave_len_y
			var wy: float = -r - dy
			var theta: float = radius_angle - (dy / half_period_y) * PI
			var wx: float = cos(theta) * r
			var cur := Vector2(wx, wy)
			draw_line(prev_v, cur, c_wave, 2.2, true)
			prev_v = cur

		var v_ticks := [[0.25, "3π"], [1.45, "2π"], [2.65, "π"]]
		for tk in v_ticks:
			var my: float = -r - float(tk[0]) * half_period_y * 0.85
			if my > -r - wave_len_y + 18.0:
				draw_line(Vector2(-4.0, my), Vector2(4.0, my), c_axis, 1.2, true)
				MathGlyphEngine.draw_glyph(self, str(tk[1]), Vector2(-24.0, my), g_sz, Color(1.0, 1.0, 1.0, 0.82 * a * wu))


func _draw_helix_3d_ribbon(r: float, a: float) -> void:
	## Ruban hélicoïdal 3D réglé et trié en profondeur (fidèle ref 07:12, ref_432).
	var hu: float = clampf(show_helix_3d, 0.0, 1.0)
	var persp_u: float = clampf(helix_perspective, 0.0, 1.0)
	var h_height: float = maxf(r * 5.2, 420.0) * hu
	var h_rx: float = r
	var tilt_y: float = 0.28 * persp_u
	var turns: float = 3.2 * hu
	var steps_3d: int = 120

	# 1. Socle Cercle Unité en perspective à y=0
	var base_pts := PackedVector2Array()
	for bi in range(65):
		var ba: float = TAU * float(bi) / 64.0
		var bp3 := Vector3(cos(ba) * h_rx, sin(ba) * h_rx * tilt_y, sin(ba) * h_rx * persp_u)
		var prj: Dictionary = MathGlyphEngine.project_3d(bp3, Vector2.ZERO, 760.0, 760.0)
		base_pts.append(prj["pos"])
	draw_polyline(base_pts, Color(1.0, 1.0, 1.0, 0.48 * a * hu), 1.6, true)

	# 2. Quads réglés entre l'axe central (0, -y, 0) et le bord externe (r cos θ, -y, r sin θ)
	var quads: Array[Dictionary] = []
	for s in range(steps_3d):
		var u0: float = float(s) / float(steps_3d)
		var u1: float = float(s + 1) / float(steps_3d)
		var ang0: float = helix_phase + u0 * TAU * turns
		var ang1: float = helix_phase + u1 * TAU * turns

		var ax0_3d := Vector3(0.0, -u0 * h_height, 0.0)
		var ax1_3d := Vector3(0.0, -u1 * h_height, 0.0)
		var out0_3d := Vector3(cos(ang0) * h_rx, -u0 * h_height + sin(ang0) * h_rx * tilt_y, sin(ang0) * h_rx * persp_u)
		var out1_3d := Vector3(cos(ang1) * h_rx, -u1 * h_height + sin(ang1) * h_rx * tilt_y, sin(ang1) * h_rx * persp_u)

		var p_ax0: Dictionary = MathGlyphEngine.project_3d(ax0_3d, Vector2.ZERO, 760.0, 760.0)
		var p_ax1: Dictionary = MathGlyphEngine.project_3d(ax1_3d, Vector2.ZERO, 760.0, 760.0)
		var p_out0: Dictionary = MathGlyphEngine.project_3d(out0_3d, Vector2.ZERO, 760.0, 760.0)
		var p_out1: Dictionary = MathGlyphEngine.project_3d(out1_3d, Vector2.ZERO, 760.0, 760.0)

		var z_mid: float = (float(p_out0["depth"]) + float(p_out1["depth"])) * 0.5
		quads.append({
			"z": z_mid,
			"ax0": p_ax0["pos"],
			"ax1": p_ax1["pos"],
			"out0": p_out0["pos"],
			"out1": p_out1["pos"],
			"u": (u0 + u1) * 0.5,
		})

	quads.sort_custom(func(q0: Dictionary, q1: Dictionary) -> bool: return float(q0["z"]) < float(q1["z"]))

	# Axe central vertical derrière/au cœur du ruban
	draw_line(Vector2(0.0, 20.0), Vector2(0.0, -h_height - 56.0), Color(1.0, 1.0, 1.0, 0.34 * a * hu), 1.5, true)

	for q in quads:
		var z_norm: float = clampf((float(q["z"]) / maxf(1.0, h_rx) + 1.0) * 0.5, 0.0, 1.0)
		var fill_a: float = lerpf(0.14, 0.34, z_norm) * a * hu
		var col_fill := Color(0.90, 0.92, 0.96, fill_a)
		var ax0: Vector2 = q["ax0"]
		var ax1: Vector2 = q["ax1"]
		var out0: Vector2 = q["out0"]
		var out1: Vector2 = q["out1"]
		# Deux triangles explicites avec test d'aire non-nulle (zéro erreur de triangulation Godot)
		if absf((out0 - ax0).cross(out1 - ax0)) > 0.25:
			draw_colored_polygon(PackedVector2Array([ax0, out0, out1]), col_fill)
		if absf((out1 - ax0).cross(ax1 - ax0)) > 0.25:
			draw_colored_polygon(PackedVector2Array([ax0, out1, ax1]), col_fill)
		var edge_a: float = lerpf(0.36, 0.98, z_norm) * a * hu
		var edge_w: float = lerpf(1.4, 3.0, z_norm)
		draw_line(out0, out1, Color(1.0, 1.0, 1.0, edge_a), edge_w, true)

	# 3. Rayon actif de base + repères 6π, 7π, 8π & étiquette cos(θ) + i sin(θ)
	var base_tip3 := Vector3(cos(helix_phase) * h_rx, sin(helix_phase) * h_rx * tilt_y, sin(helix_phase) * h_rx * persp_u)
	var base_tip: Vector2 = MathGlyphEngine.project_3d(base_tip3, Vector2.ZERO, 760.0, 760.0)["pos"]
	draw_line(Vector2.ZERO, base_tip, Color(1.0, 1.0, 1.0, 0.90 * a * hu), 2.4, true)
	draw_circle(base_tip, 4.8, Color(1.0, 1.0, 1.0, a * hu))

	var h_sz: int = clampi(int(round(r * 0.18)), 18, 30)
	var labels := ["6π", "7π", "8π"]
	for li in range(labels.size()):
		var ly: float = -h_height * (0.24 + float(li) * 0.28)
		if absf(ly) < h_height:
			MathGlyphEngine.draw_glyph(self, labels[li], Vector2(h_rx + 36.0, ly), h_sz, Color(1.0, 1.0, 1.0, 0.86 * a * hu))
	MathGlyphEngine.draw_glyph(self, "cos(θ) + i sin(θ)", Vector2(0.0, -h_height - 52.0), h_sz + 4, Color(1.0, 1.0, 1.0, 0.95 * a * hu))
