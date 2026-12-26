class_name Acts06To09CircleTaylor
extends ActBase

## ACTES 6 à 9 (03:55 -> 08:30 / 235.0 -> 510.0 s) — COORDONNÉES ÉCRAN 1280x720 EXACTES
## Synchronisé pixel-par-pixel sur la piste Mocap 24 FPS d'Astrolabe et les storyboards grid_03..grid_06 :
##   - Acte 6 (235..310s) : '2i=i+i' -> 'i e^(iπ)=i×i×i' -> lancer lance 'i' (04:10) -> plaque '−e^(iπ)' (04:16)
##                          -> grand arc de lancer (04:24) -> duel épées '/' vs '+1' -> 'e^(iπ)/' (04:55) -> duel arc '2/5'
##   - Acte 7 (310..362s) : '=' & point '•' (05:16) -> axe imaginaire vertical 'i/0/−i' (05:25) -> axe réel '0-1-2-3' (05:30)
##                          -> Cercle Unité centré (640, 360) r=215 '1 rad..5 rad' (05:40) -> épluche arc & grille interne
##   - Acte 8 (362..438s) : 'θr =' + Cercle grille (06:15) -> 'θ/r = π' (06:40) -> outils 'cos'/'sin' en mains
##                          -> ondes orthogonales sin & cos (07:05) -> Hélice 3D ruban (07:12..18)
##   - Acte 9 (438..510s) : Retour e^(iπ) & duel Hélice -> Explosion Taylor Σ_{n=0}^∞ (iπ)^n/n! (07:35)
##                          -> Mitraillette Taylor & bouclier -> Arène Cercle Géant 'r+10' (08:07) -> '9 × =' (08:20) & Split d'Euler

var _cur_act: int = 6


func evaluate(t: float, ctx: Dictionary) -> void:
	reset_actors(ctx, t)
	var hero: AstrolabeCinemaActor = ctx["hero"]
	var euler: EulerLivingActor = ctx["euler"]
	var circle: UnitCircleRig = ctx["circle"]
	var cam: CinemaCamera = ctx["camera"]
	var bg: VoidBackdrop = ctx["backdrop"]

	if t < 310.0:
		_cur_act = 6
		_eval_act6(t, hero, euler, cam, bg)
	elif t < 362.0:
		_cur_act = 7
		_eval_act7(t, circle, bg)
	elif t < 438.0:
		_cur_act = 8
		_eval_act8(t, circle, bg)
	else:
		_cur_act = 9
		_eval_act9(t, hero, euler, circle, cam, bg)


func _eval_act6(t: float, hero: AstrolabeCinemaActor, euler: EulerLivingActor, cam: CinemaCamera, bg: VoidBackdrop) -> void:
	bg.floor_horizon_ratio = 0.72
	if t < 246.5:
		# 03:55..04:06 : '2i = i + i' puis 'i e^(iπ) = i × i × i'
		euler.visible = false
	elif t < 253.5:
		# QA 04:10 (t=250.0) : e^(iπ) surpris à (455, 525), Astrolabe saute & lance 'i' depuis la droite !
		euler.visible = true
		euler.set_character("e", "iπ", 102)
		euler.position = Vector2(455.0, 525.0)
		euler.chirp_t_hit = 249.8
		euler.set_mood(EulerLivingActor.Mood.STARTLED, t, -1.0, MathTokenActor.seg(t, 248.5, 251.0))
		if t >= 251.4 and t < 251.7:
			bg.impact_flash_alpha = 0.36
			cam.set_screen_shake(9.0)
	elif t < 260.0:
		# 04:16 : Gros plan '−e^(iπ)' plaqué au sol sous Astrolabe à (515, 515) !
		euler.visible = true
		euler.set_character("e", "iπ", 150)
		euler.position = Vector2(515.0, 520.0)
		euler.set_mood(EulerLivingActor.Mood.PINNED, t, 1.0)
	elif t < 270.0:
		# 04:24 : Grand arc parabolique lançant e^(iπ) de gauche vers droite !
		var arc_u: float = MathTokenActor.seg(t, 261.0, 267.5)
		euler.visible = true
		euler.set_character("e", "iπ", 42)
		euler.position = MathTokenActor.arc_pos(Vector2(110.0, 620.0), Vector2(1010.0, 340.0), arc_u, 520.0)
		euler.set_mood(EulerLivingActor.Mood.TUMBLE, t, 1.0, arc_u * TAU * 2.5)
	elif t < 292.0:
		# 04:32..04:52 : Duel large d'épées ('/' vs '+1') !
		var dlt: float = t - 270.0
		euler.visible = true
		euler.set_character("e", "iπ", 52 if t < 277.0 else 78)
		var ex: float = lerpf(620.0, 495.0, MathTokenActor.seg(t, 272.0, 282.0)) + sin(dlt * 2.2) * 45.0
		euler.position = Vector2(ex, 455.0 - absf(sin(dlt * 4.2)) * 28.0)
		euler.set_mood(EulerLivingActor.Mood.FIGHT_BOUNCE, t, 1.0)
		if fposmod(dlt, 3.8) > 1.4 and fposmod(dlt, 3.8) < 1.65:
			cam.set_screen_shake(6.0)
	elif t < 299.0:
		# QA 04:55 (t=295.0) : Gros plan théâtral 'e^(iπ)/' (128px incliné) derrière l'épée '/' !
		euler.visible = true
		euler.set_character("e", "iπ", 128)
		euler.position = Vector2(620.0, 502.0)
		euler.rotation = -0.14
		euler.set_mood(EulerLivingActor.Mood.FIGHT_BOUNCE, t, 1.0)
	else:
		# 04:59..05:10 : Duel large à l'arc (e^(iπ) en haut centre-gauche, Astrolabe à droite -> fuite !)
		var flee_u: float = MathTokenActor.seg(t, 306.5, 310.0)
		euler.visible = t < 309.5
		euler.set_character("e", "iπ", 38)
		euler.position = Vector2(lerpf(620.0, 120.0, flee_u), lerpf(210.0, 120.0, flee_u) + sin(t * 3.8) * 18.0)
		euler.set_mood(EulerLivingActor.Mood.HOP_FLEE if t >= 306.5 else EulerLivingActor.Mood.FIGHT_BOUNCE, t, -1.0)


func _eval_act7(t: float, circle: UnitCircleRig, bg: VoidBackdrop) -> void:
	bg.floor_horizon_ratio = 0.74
	if t >= 334.0:
		# 05:34..06:02 : Cercle Unité à (560, 360) r=215, tous secteurs '1 rad..6 rad' visibles à 05:40 !
		var draw_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 334.0, 338.0))
		circle.visible = true
		circle.position = Vector2(560.0, 360.0)
		circle.circle_radius = 215.0
		circle.draw_progress = draw_u
		circle.show_axes_labels = t < 355.0
		if t >= 338.0 and t < 345.0:
			var rad_n: int = clampi(int(floor(MathTokenActor.seg(t, 338.0, 340.0) * 6.0)) + 1, 1, 6)
			circle.show_radians_count = rad_n
			circle.radius_angle = -float(rad_n)
		else:
			circle.show_radians_count = 0
			circle.radius_angle = -draw_u * TAU if t < 338.0 else 0.0
		circle.grid_alpha = MathTokenActor.seg(t, 355.5, 361.0) * 0.92
		circle.grid_cell_px = 42.0
		circle.show_radius = true
		circle.queue_redraw()


func _eval_act8(t: float, circle: UnitCircleRig, bg: VoidBackdrop) -> void:
	bg.floor_horizon_ratio = 0.74
	circle.visible = true
	if t < 393.0:
		# 06:02..06:33 (QA 06:15 = t=375.0 !) : Cercle Unité quadrillé à (895, 360) r=240 + 'θr =' à gauche !
		var big_u: float = 1.0 - MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 367.0, 371.0))
		circle.position = Vector2(lerpf(895.0, 960.0, big_u), 360.0)
		circle.circle_radius = lerpf(240.0, 395.0, big_u)
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.95
		circle.grid_cell_px = 46.0
		circle.show_axes_labels = false
		circle.radius_angle = 0.0
		circle.queue_redraw()
	elif t < 406.0:
		# 06:33..06:46 (QA 06:40 = t=400.0 !) : 'θ/r = π' + Cercle à (1060, 360) r=140 !
		var rot_pi: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 396.5, 400.0))
		circle.position = Vector2(1060.0, 360.0)
		circle.circle_radius = 140.0
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.25
		circle.show_axes_labels = false
		circle.radius_angle = -rot_pi * PI
		circle.queue_redraw()
	elif t < 413.0:
		# 06:46..06:53 : '= π' + Cercle à (640, 360) r=175 pendant qu'Astrolabe forge 'cos'/'sin' !
		circle.position = Vector2(640.0, 360.0)
		circle.circle_radius = 175.0
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.20
		circle.show_axes_labels = false
		circle.radius_angle = -PI
		circle.queue_redraw()
	elif t < 430.0:
		# 06:53..07:10 (QA 07:05 = t=425.0 !) : Cercle (625, 410) r=75 à côté d'Astrolabe + ondes sin/cos !
		var wave_u: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 415.0, 423.0))
		circle.position = Vector2(625.0, 410.0)
		circle.circle_radius = 75.0
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.15
		circle.show_axes_labels = false
		circle.show_trig_triangle = true
		circle.show_ortho_waves = wave_u
		circle.show_helix_3d = 0.0
		circle.radius_angle = -t * 2.0
		circle.queue_redraw()
	else:
		# 07:10..07:18 : Hélice 3D ruban réglé 'cos + i sin' montant verticalement !
		var h_zoom: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 434.0, 438.0))
		circle.position = Vector2(lerpf(650.0, 460.0, h_zoom), lerpf(580.0, 430.0, h_zoom))
		circle.circle_radius = lerpf(62.0, 128.0, h_zoom)
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.0
		circle.show_axes_labels = false
		circle.show_ortho_waves = 0.0
		circle.show_helix_3d = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 430.0, 432.0))
		circle.helix_perspective = 1.0
		circle.helix_phase = t * 2.2
		circle.radius_angle = -t * 2.2
		circle.queue_redraw()


func _eval_act9(t: float, _hero: AstrolabeCinemaActor, euler: EulerLivingActor, circle: UnitCircleRig, cam: CinemaCamera, bg: VoidBackdrop) -> void:
	bg.floor_horizon_ratio = 0.74
	if t < 452.0:
		# 07:18..07:32 : Retour de e^(iπ) & combat sur l'Hélice !
		if t < 447.5:
			circle.visible = true
			circle.position = Vector2(460.0, 430.0)
			circle.circle_radius = 115.0
			circle.show_axes_labels = false
			circle.show_helix_3d = 1.0
			circle.helix_phase = t * 2.1
			circle.radius_angle = -t * 2.1
			circle.queue_redraw()
			if t >= 442.0:
				euler.visible = true
				euler.set_character("e", "iπ", 96)
				euler.position = Vector2(845.0, 505.0)
				euler.chirp_t_hit = 443.5
				euler.set_mood(EulerLivingActor.Mood.FIGHT_BOUNCE, t, -1.0)
		else:
			# 07:30 : Gros plan 'e^(iπ − 1π)' !
			euler.visible = true
			euler.set_character("e", "iπ − 1π", 136)
			euler.position = Vector2(740.0, 345.0)
			euler.set_mood(EulerLivingActor.Mood.STARTLED, t, -1.0, 0.5)
	elif t < 460.0:
		# QA 07:35 (t=455.0) : Plan iconique centré Σ_{n=0}^∞ (iπ)^n / n! (vis=0, zéro héros) !
		_hero.visible = false
		var morph_u: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 452.2, 454.5))
		euler.visible = true
		euler.set_character("e", "iπ", 144)
		euler.position = Vector2(640.0, 405.0)
		euler.set_mood(EulerLivingActor.Mood.TAYLOR_MORPH, t, -1.0, morph_u)
	elif t < 472.0:
		# 07:40..07:52 : Rafale Taylor + tours de décimales !
		if t < 465.5:
			circle.visible = true
			circle.position = Vector2(760.0, 575.0)
			circle.circle_radius = 58.0
			circle.show_axes_labels = false
			circle.show_helix_3d = 1.0
			circle.helix_phase = t * 2.2
			circle.queue_redraw()
		cam.set_screen_shake(3.8 if t >= 466.0 else 0.0)
	elif t < 478.0:
		# 07:54 : 'r − θ e^(iπ) = r + θ' + petit Cercle Unité à droite !
		circle.visible = true
		circle.position = Vector2(1110.0, 415.0)
		circle.circle_radius = 95.0
		circle.grid_alpha = 0.0
		circle.show_axes_labels = false
		circle.radius_angle = 0.0
		circle.queue_redraw()
	elif t < 498.0:
		# 07:58..08:18 (QA 08:07 = t=487.0 !) : Arène Cercle Géant (-140, 540) r=1280 + rayon diagonal !
		bg.bg_grid_alpha = 0.72
		bg.bg_grid_cell = 48.0
		circle.visible = true
		circle.position = Vector2(-140.0, 540.0)
		circle.circle_radius = 1280.0
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.0
		circle.show_axes_labels = false
		circle.line_width = 4.5
		circle.radius_angle = -0.46 + sin((t - 480.0) * 0.35) * 0.08
		circle.queue_redraw()
	else:
		# 08:18..08:30 (QA 08:20 = t=500.0 !) : Grille cartésienne '9 ×' et '=' (08:20) puis Split d'Euler (08:26) !
		bg.bg_grid_alpha = 0.80
		bg.bg_grid_cell = 50.0


func draw_back(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	if _cur_act == 6:
		if t < 241.5:
			MathGlyphEngine.draw_glyph(ci, "2i = i + i", Vector2(640.0, 360.0), 124, Color.WHITE)
		elif t < 246.5:
			MathGlyphEngine.draw_glyph(ci, "i", Vector2(560.0, 360.0), 128, Color.WHITE, true)
			MathGlyphEngine.draw_power(ci, "e", "iπ", Vector2(665.0, 360.0), 128, Color.WHITE, true)
			MathGlyphEngine.draw_glyph(ci, "=  i × i × i", Vector2(960.0, 360.0), 124, Color.WHITE)
		elif t < 253.5:
			MathGlyphEngine.draw_glyph(ci, "=", Vector2(1215.0, 345.0), 96, Color.WHITE)
		elif t < 260.0:
			MathGlyphEngine.draw_glyph(ci, "−", Vector2(360.0, 465.0), 148, Color.WHITE)
		elif t < 270.0:
			# Grand arc de trajectoire parabolique (ref 04:24 grid_03 !)
			var pts := PackedVector2Array()
			for k in range(41):
				var u: float = float(k) / 40.0
				pts.append(MathTokenActor.arc_pos(Vector2(110.0, 620.0), Vector2(1010.0, 340.0), u, 520.0))
			ci.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.55), 2.0, true)
	elif _cur_act == 7:
		if t < 320.0:
			# 05:16 : '=' en haut à gauche + petit point blanc '•' !
			MathGlyphEngine.draw_glyph(ci, "=", Vector2(230.0, 180.0), 110, Color.WHITE)
			ci.draw_circle(Vector2(475.0, 480.0), 7.5, Color.WHITE)
		elif t < 328.0:
			# QA 05:25 (t=325.0) : Axe imaginaire vertical 'i — 0 — −i •' ancré à la main d'Astrolabe !
			var pull_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 320.0, 323.5))
			MathGlyphEngine.draw_glyph(ci, "=", Vector2(405.0, 220.0), 108, Color.WHITE)
			var bot_p: Vector2 = hero.get_front_hand_screen() + Vector2(6.0, 4.0) if hero.visible else Vector2(665.0, 465.0)
			var y_top: float = lerpf(bot_p.y, 110.0, pull_u)
			var y_mid: float = lerpf(bot_p.y, y_top, 0.5)
			ci.draw_line(bot_p, Vector2(bot_p.x, y_top), Color(1.0, 1.0, 1.0, 0.72), 2.4, true)
			ci.draw_circle(bot_p, 6.5, Color.WHITE)
			MathGlyphEngine.draw_glyph(ci, "−i", Vector2(bot_p.x - 28.0, bot_p.y - 3.0), 28, Color.WHITE, true)
			if pull_u > 0.3:
				MathGlyphEngine.draw_glyph(ci, "0", Vector2(bot_p.x - 22.0, y_mid), 26, Color(1.0, 1.0, 1.0, pull_u))
				MathGlyphEngine.draw_glyph(ci, "i", Vector2(bot_p.x - 22.0, y_top + 12.0), 28, Color(1.0, 1.0, 1.0, pull_u), true)
		elif t < 334.0:
			# 05:30 : Axe réel horizontal '0 — 1 — 2 — 3' à y=400 !
			MathGlyphEngine.draw_glyph(ci, "=", Vector2(45.0, 365.0), 104, Color.WHITE)
			ci.draw_line(Vector2(240.0, 400.0), Vector2(860.0, 400.0), Color.WHITE, 2.6, true)
			ci.draw_circle(Vector2(860.0, 400.0), 6.5, Color.WHITE)
			for k in range(4):
				var kx: float = 240.0 + float(k) * 206.0
				ci.draw_line(Vector2(kx, 392.0), Vector2(kx, 408.0), Color.WHITE, 2.0, true)
				MathGlyphEngine.draw_glyph(ci, str(k), Vector2(kx, 434.0), 30, Color.WHITE)
	elif _cur_act == 8:
		if t < 393.0:
			# QA 06:15 (t=375.0) : 'θr =' à gauche du Cercle Unité quadrillé (exact ref grid_05 !)
			var big_u: float = 1.0 - MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 367.0, 371.0))
			MathGlyphEngine.draw_glyph(ci, "θr =", Vector2(lerpf(500.0, 620.0, big_u), 360.0), 76, Color.WHITE)
		elif t < 406.0:
			# QA 06:40 (t=400.0) : 'θ/r = 0' -> 'θ/r = π' (exact ref grid_05 !)
			var txt: String = "θ/r = 0" if t < 398.0 else "θ/r = π"
			MathGlyphEngine.draw_glyph(ci, txt, Vector2(470.0, 355.0), 104, Color.WHITE)
			if t >= 398.5 and t < 402.0:
				var slash_p: Vector2 = hero.get_front_hand_screen() if hero.visible else Vector2(405.0, 355.0)
				ci.draw_line(slash_p + Vector2(-24.0, 34.0), slash_p + Vector2(24.0, -34.0), Color(0.95, 0.82, 0.61, 0.88), 4.2, true)
		elif t < 413.0:
			MathGlyphEngine.draw_glyph(ci, "= π", Vector2(145.0, 355.0), 96, Color.WHITE)
		elif t < 436.0:
			# QA 07:05 (t=425.0) : 'θ/r = π' net à gauche des ondes !
			var pos_l := Vector2(340.0, 360.0) if t < 430.0 else Vector2(380.0, 520.0)
			MathGlyphEngine.draw_glyph(ci, "θ/r = π", pos_l, 62 if t < 430.0 else 44, Color.WHITE)
	elif _cur_act == 9:
		if t >= 460.0 and t < 472.0:
			# Rafale de fractions Taylor + tours verticales de décimales (ref 07:42 & 07:48 grid_05 !)
			MathGlyphEngine.draw_sigma_series(ci, Vector2(1010.0, 420.0), 92, "n=20", "∞", "(iπ)ⁿ", "n!", Color.WHITE, 0.92)
			for ti in range(4):
				var ph: float = fposmod(t * 0.95 + float(ti) * 0.25, 1.0)
				var px: float = lerpf(890.0, 410.0, ph)
				var py: float = 360.0 + float(ti - 1.5) * 48.0
				MathGlyphEngine.draw_fraction(ci, "(iπ)²", "2!", Vector2(px, py), 34, Color.WHITE, 6.0, -0.15)
			if t >= 465.5:
				var decs := ["-0.00", "000002", "994  289", "972698", "731i"]
				for di in range(decs.size()):
					MathGlyphEngine.draw_glyph(ci, decs[di], Vector2(480.0, 395.0 + float(di) * 32.0), 26, Color(1.0, 1.0, 1.0, 0.85))
		elif t >= 472.0 and t < 478.0:
			MathGlyphEngine.draw_glyph(ci, "r − θ", Vector2(560.0, 415.0), 92, Color.WHITE)
			MathGlyphEngine.draw_power(ci, "e", "iπ", Vector2(725.0, 415.0), 92, Color.WHITE, true)
			MathGlyphEngine.draw_glyph(ci, "= r + θ", Vector2(910.0, 415.0), 92, Color.WHITE)
		elif t >= 478.0 and t < 498.0:
			# QA 08:07 (t=487.0) : 'r + 10' net à gauche dans l'Arène Cercle Géant (exact ref 08:07 !)
			if t < 484.0:
				MathGlyphEngine.draw_glyph(ci, "r − θ e^(iπ) = r + θ", Vector2(590.0, 385.0), 110, Color.WHITE)
			else:
				MathGlyphEngine.draw_glyph(ci, "r + 10", Vector2(125.0, 310.0), 54, Color.WHITE)
				if t >= 491.0:
					MathGlyphEngine.draw_glyph(ci, "-0.59\n9264\n5293", Vector2(685.0, 470.0), 34, Color(1.0, 1.0, 1.0, 0.82))
		elif t >= 498.0:
			if t < 504.5:
				# QA 08:20 (t=500.0) : '9 ×' et '=' ancrés aux mains/tête d'Astrolabe dans la grille !
				var p_9: Vector2 = hero.get_back_hand_screen() + Vector2(-18.0, 16.0) if hero.visible else Vector2(575.0, 455.0)
				var p_x: Vector2 = hero.get_front_hand_screen() + Vector2(10.0, 24.0) if hero.visible else Vector2(655.0, 470.0)
				var p_eq: Vector2 = hero.get_head_screen() + Vector2(48.0, 8.0) if hero.visible else Vector2(722.0, 360.0)
				MathGlyphEngine.draw_glyph(ci, "9", p_9, 48, Color.WHITE)
				MathGlyphEngine.draw_glyph(ci, "×", p_x, 46, Color.WHITE)
				MathGlyphEngine.draw_glyph(ci, "=", p_eq, 68, Color.WHITE)
			else:
				# 08:26 : Split d'Euler centré en plein écran !
				MathGlyphEngine.draw_euler_split_formatted(ci, Vector2(640.0, 365.0), 58, Color.WHITE, 1.05)


func draw_front(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	var euler: EulerLivingActor = ctx["euler"]
	if _cur_act == 6:
		if t >= 248.5 and t < 252.0:
			# Lance 'i' filant depuis la main d'Astrolabe vers e^(iπ) à 04:10 !
			var u: float = MathTokenActor.seg(t, 249.0, 250.3)
			var h_pos: Vector2 = hero.get_front_hand_screen() if hero.visible else Vector2(705.0, 415.0)
			var sp_p: Vector2 = h_pos.lerp(Vector2(500.0, 495.0), u)
			ci.draw_line(h_pos, sp_p, Color(1.0, 1.0, 1.0, 0.42 * (1.0 - u * 0.5)), 2.8, true)
			MathGlyphEngine.draw_glyph(ci, "i", sp_p, 110, Color.WHITE, true, Vector2.ONE, -0.35 + 0.12 * u)
			if t >= 250.25:
				CinemaVFX.draw_impact_burst(ci, Vector2(500.0, 495.0), t, 250.3, 0.36, 110.0, Color.WHITE, 12, 71.0)
		elif t >= 270.0 and t < 292.0:
			# Lame '/' sur e^(iπ) + '1' en main d'Astrolabe !
			MathGlyphEngine.draw_glyph(ci, "/", euler.position + Vector2(36.0, -35.0), 82, Color.WHITE, false, Vector2.ONE, 0.18)
			if hero.visible:
				MathGlyphEngine.draw_glyph(ci, "1", hero.get_front_hand_screen() + Vector2(-12.0, -14.0), 58, Color.WHITE)
		elif t >= 292.0 and t < 299.0:
			# QA 04:55 (t=295.0) : Grande lame '/' sur e^(iπ) (128px incliné) !
			MathGlyphEngine.draw_glyph(ci, "0", euler.position + Vector2(-72.0, -36.0), 88, Color(1.0, 1.0, 1.0, 0.22))
			MathGlyphEngine.draw_glyph(ci, "/", euler.position + Vector2(34.0, -44.0), 160, Color.WHITE, false, Vector2.ONE, 0.08)
		elif t >= 299.0 and t < 309.0 and hero.visible:
			# Duel à l'arc '2/5' tenu directement par les mains trackées d'Astrolabe !
			MathWeapons.draw_math_bow(ci, hero.get_front_hand_screen(), hero.get_back_hand_screen(), -1.0, 0.72, "×", Color.WHITE)
			for ai in range(2):
				var ph: float = fposmod((t - 299.0) * 1.1 + float(ai) * 0.5, 1.0)
				var ap: Vector2 = hero.get_front_hand_screen().lerp(euler.position + Vector2(0.0, -25.0), ph)
				MathWeapons.draw_flying_arrow(ci, ap, (euler.position - hero.get_front_hand_screen()).normalized(), "×", Color.WHITE, 64.0)
	elif _cur_act == 8:
		# Marteaux en T 'cos' & 'sin' (06:46..07:10) puis 'i sin' sur l'Hélice 3D (07:10..07:18) !
		if t >= 406.0 and t < 430.0 and hero.visible:
			var sc_h: float = clampf(hero.head_r / 15.0, 0.55, 1.45)
			var hf: Vector2 = hero.get_front_hand_screen()
			var hb: Vector2 = hero.get_back_hand_screen()
			var ang_f: float = (hf - hero.j_el_f).angle()
			var ang_b: float = (hb - hero.j_el_b).angle()
			MathWeapons.draw_trig_hammer(ci, hf, ang_f, "cos", Color.WHITE, sc_h)
			MathWeapons.draw_trig_hammer(ci, hb, ang_b, "sin", Color.WHITE, sc_h)
		elif t >= 430.0 and t < 438.0 and hero.visible:
			var sc_h: float = clampf(hero.head_r / 14.0, 0.65, 1.50)
			var hf: Vector2 = hero.get_front_hand_screen()
			var ang_f: float = (hf - hero.j_el_f).angle()
			MathWeapons.draw_trig_hammer(ci, hf, ang_f, "i sin", Color.WHITE, sc_h)
	elif _cur_act == 9:
		if t >= 464.0 and t < 471.0 and hero.visible:
			CinemaVFX.draw_oval_shield(ci, hero.get_front_hand_screen() + Vector2(18.0, 0.0), Vector2.RIGHT, 52.0, 0.65, Color.WHITE)
