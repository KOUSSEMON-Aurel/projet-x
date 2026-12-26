class_name Acts10To12TitanWhiteout
extends ActBase

## ACTES 10 à 12 (08:30 -> 11:55 / 510.0 -> 715.0 s) — COORDONNÉES ÉCRAN 1280x720 EXACTES
## Synchronisé pixel-par-pixel sur la piste Mocap 24 FPS d'Astrolabe et les storyboards grid_06..grid_08 :
##   - Acte 10 (510..585s) : Forge '= 9 × sin(•)/cos(•)' (08:32) -> armée e^(iπ) + '= f(•)'
##                           -> Essaim Σ_{n=2..12}^∞ dans la grille (09:10) -> '= f(∞)' & assemblage Titan (09:50)
##   - Acte 11 (585..668s) : Titan d'Euler bâton ∫ levé (10:00) -> aire intégrale (10:08) -> '9i+θ' (10:18)
##                           -> Titan garde horizontale basse + super-rayons (10:37) -> Gros plan incliné climax (11:02)
##   - Acte 12 (668..715s) : Whiteout (11:09) -> Grille inclinée '= f(π) 8294×' + roue cercle (11:15)
##                           -> Blast encre (11:22) -> Coin 'L' + panneau fissuré (11:27) -> Sphère (11:34)
##                           -> Course pure sur blanc (11:40) -> Fissures √(-n) (11:48) -> Sphère & brèche (11:52)

var _cur_act: int = 10


func evaluate(t: float, ctx: Dictionary) -> void:
	reset_actors(ctx, t)
	stage_ctx = ctx
	var hero: AstrolabeCinemaActor = ctx["hero"]
	var euler: EulerLivingActor = ctx["euler"]
	var titan: EulerTitanRig = ctx["titan"]
	var circle: UnitCircleRig = ctx["circle"]
	var cam: CinemaCamera = ctx["camera"]
	var bg: VoidBackdrop = ctx["backdrop"]

	if t < 585.0:
		_cur_act = 10
		_eval_act10(t, circle, cam, bg)
	elif t < 668.0:
		_cur_act = 11
		_eval_act11(t, titan, circle, cam, bg)
	else:
		_cur_act = 12
		_eval_act12(t, hero, euler, circle, cam, bg)


func _eval_act10(t: float, circle: UnitCircleRig, cam: CinemaCamera, bg: VoidBackdrop) -> void:
	bg.floor_horizon_ratio = 0.76
	if t < 518.0:
		# QA 08:32 (t=512.0) : Forge '= 9 × sin(•)/cos(•)' dans la grille cartésienne (exact ref grid_06 !)
		bg.bg_grid_alpha = 0.85
		bg.bg_grid_cell = 52.0
	elif t < 540.0:
		# 08:38..09:00 : Armée d'Euler déferlant depuis la gauche + bord du Cercle Unité !
		bg.bg_grid_alpha = 0.65
		bg.bg_grid_cell = 44.0
		circle.visible = true
		circle.position = Vector2(1140.0, 390.0) if t < 525.0 else Vector2(1320.0, 360.0)
		circle.circle_radius = 190.0 if t < 525.0 else 980.0
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.85 if t < 525.0 else 0.0
		circle.show_axes_labels = false
		circle.show_radius = false
		circle.queue_redraw()
		cam.set_screen_shake(2.2)
	elif t < 564.0:
		# QA 09:10 (t=550.0) : Essaim dense 3D en perspective de 32 Σ_{n=2..33}^∞ dans la grille !
		bg.bg_grid_alpha = 0.82
		bg.bg_grid_cell = 38.0
		bg.bg_grid_scroll = Vector2(t * 24.0, -t * 14.0)
		cam.set_screen_shake(2.4)
	elif t < 576.0:
		# 09:24..09:36 (ref 09:30 / 570s) : '= f(∞)' rayon laser horizontal blanc & asymptotes verticales !
		bg.bg_grid_alpha = 0.65 * (1.0 - MathTokenActor.seg(t, 573.0, 576.0))
		bg.bg_grid_cell = 44.0
		cam.set_screen_shake(5.5 if t >= 568.0 and t < 573.0 else 0.0)
	else:
		# 09:36..09:45 : Silence sombre puis assemblage des membres du Titan d'Euler (09:50) !
		bg.floor_horizon_ratio = 0.78


func _eval_act11(t: float, titan: EulerTitanRig, circle: UnitCircleRig, cam: CinemaCamera, bg: VoidBackdrop) -> void:
	var hero: AstrolabeCinemaActor = stage_ctx["hero"] if stage_ctx.has("hero") else null
	bg.floor_horizon_ratio = 0.78
	if t < 612.0:
		# 09:45..10:12 (QA 10:00 = t=600.0 !) : Titan monumental ancré à gauche (x~440), show_crowd=false, vis=0 !
		if hero != null:
			hero.visible = false
		var asm: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 585.0, 594.0))
		var is_sweep: bool = t >= 604.0
		var sw_u: float = MathTokenActor.seg(t, 604.0, 611.0)
		titan.visible = true
		titan.show_crowd = false
		titan.position = Vector2(lerpf(435.0, 540.0, sw_u if is_sweep else 0.0), 710.0)
		titan.rotation = -0.32 if not is_sweep else lerpf(-0.32, 0.08, sw_u)
		titan.update_titan(t, asm, sin(t * 1.1) * 0.22 if not is_sweep else lerpf(-0.35, 0.80, sw_u), 0.30, 0.0, 0.96, 0 if not is_sweep else 2, sw_u if is_sweep else 0.0)
		cam.set_screen_shake(3.5 if t < 595.0 or is_sweep else 0.0)
	elif t < 624.0:
		# 10:12..10:24 (ref 10:18) : Gros plan Astrolabe dans le vaisseau Cercle Unité avec '9i + θ' !
		titan.visible = false
		bg.bg_grid_alpha = 0.42
		bg.bg_grid_cell = 48.0
	elif t < 653.0:
		# 10:24..10:53 (QA 10:37 = t=637.0 !) : Titan ancré à gauche (x~420) garde basse sur marée e^(iπ), ZÉRO rayon à 637s !
		if hero != null:
			hero.visible = false
		titan.visible = true
		titan.show_crowd = true
		var is_attack: bool = t >= 644.0
		titan.position = Vector2(420.0, 655.0) if not is_attack else Vector2(455.0, 725.0)
		titan.rotation = -0.08 if not is_attack else -0.20
		titan.update_titan(t, 1.0, sin(t * 1.4) * 0.18, 0.45 if not is_attack else 0.85, 0.0 if not is_attack else 0.50, 0.86 if not is_attack else 1.18, 1, 0.0)
		cam.set_screen_shake(2.4 if not is_attack else 6.0)
	elif t < 660.0:
		if t < 657.0:
			# 10:53..10:57 : Plan large vaisseau Cercle Unité quadrillé en haut-droite (1040, 235) !
			titan.visible = false
			circle.visible = true
			circle.position = Vector2(1040.0, 235.0)
			circle.circle_radius = 172.0
			circle.draw_progress = 1.0
			circle.grid_alpha = 0.92
			circle.grid_cell_px = 34.0
			circle.show_axes_labels = false
			circle.show_radius = false
			circle.queue_redraw()
		else:
			# 10:58 (657..660s) : Gros plan cockpit '= f(•)' + 'r = 10 × 10' (ref_658) !
			titan.visible = false
			bg.bg_grid_alpha = 0.88
			bg.bg_grid_tilt = -0.34
			bg.bg_grid_cell = 88.0
			if hero != null and hero.visible:
				hero.evaluate_mocap(t, 1.0, -1.0, "cockpit")
	elif t < 663.5:
		# QA 11:02 (t=662.0) : Gros plan dramatique incliné du Titan SEUL sur noir (show_crowd=false, vis=0, ZÉRO rayon) !
		if hero != null:
			hero.visible = false
		titan.visible = true
		titan.show_crowd = false
		titan.position = Vector2(540.0, 745.0)
		titan.rotation = -0.38 + sin(t * 4.5) * 0.02
		titan.update_titan(t, 1.0, -0.10, 0.90, 0.0, 1.24, 1, 0.0)
		cam.set_screen_shake(4.5, 40.0)
	elif t < 667.0:
		# 11:04..11:06 (ref_665) : Gros plan cockpit '= f(•)' + marteaux 'cos' & 'i sin' tirant le climax !
		titan.visible = false
		bg.bg_grid_alpha = 0.90
		bg.bg_grid_tilt = -0.40
		bg.bg_grid_cell = 78.0
		if hero != null and hero.visible:
			hero.evaluate_mocap(t, 1.0, -1.0, "cockpit")
		cam.set_screen_shake(6.5, 42.0)
	else:
		# 11:07..11:08.5 (ref_668) : Souffle d'explosion blanc diagonal (Whiteout Blast) !
		titan.visible = false
		if hero != null:
			hero.visible = false
		bg.bg_grid_alpha = 0.85 * (1.0 - MathTokenActor.seg(t, 667.4, 668.4))
		bg.bg_grid_tilt = -0.40
		var bu: float = MathTokenActor.ease_in_cubic(MathTokenActor.seg(t, 667.5, 668.6))
		bg.whiteout_amount = bu
		cam.set_screen_shake(10.0, 44.0)


func _eval_act12(t: float, _hero: AstrolabeCinemaActor, euler: EulerLivingActor, circle: UnitCircleRig, cam: CinemaCamera, bg: VoidBackdrop) -> void:
	bg.floor_visibility = 0.0
	if t < 672.0:
		# 11:08.5..11:12 (ref 11:09 & 11:10 ref_670) : Whiteout pur + traînée noire horizontale du Titan !
		bg.whiteout_amount = 1.0
		cam.set_screen_shake(8.0 * (1.0 - MathTokenActor.seg(t, 668.0, 672.0)))
	elif t < 680.0:
		# QA 11:15 (t=675.0) : Grille inclinée (-0.44), mur de lumière blanche bas-gauche + roue pointillée !
		bg.whiteout_amount = 0.0
		bg.white_wall_left_u = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 672.2, 678.5))
		bg.bg_grid_alpha = 0.92
		bg.bg_grid_tilt = -0.44
		bg.bg_grid_cell = 54.0
		bg.bg_grid_scroll = Vector2(t * 32.0, t * 14.0)
		circle.visible = true
		circle.position = Vector2(795.0, 255.0)
		circle.circle_radius = 122.0
		circle.draw_progress = 1.0
		circle.grid_alpha = 0.0
		circle.show_axes_labels = false
		circle.show_radius = false
		circle.show_dashed_wheel = true
		circle.wheel_grip_angle = -t * 3.5
		circle.queue_redraw()
		if t > 679.2:
			bg.whiteout_amount = MathTokenActor.ease_in_cubic(MathTokenActor.seg(t, 679.2, 680.0))
		cam.set_screen_shake(2.5 + MathTokenActor.seg(t, 676.0, 680.0) * 9.0)
	elif t < 684.5:
		# 11:20..11:24.5 (ref 11:22) : Explosion d'encre noire sur Whiteout blanc pur !
		var bu: float = MathTokenActor.seg(t, 680.0, 684.5)
		bg.whiteout_amount = 1.0
		bg.whiteout_blast_u = bu
		cam.set_screen_shake(12.0 * (1.0 - bu))
	elif t < 691.5:
		# QA 11:27 (t=687.0) : Vide blanc pur, coin 'L' collé à x=0.65 (832, 415) abritant petit e^(iπ) (58px) !
		bg.whiteout_amount = 1.0
		bg.whiteout_split_panel = 1.0
		euler.visible = true
		euler.ink_invert = 1.0
		euler.set_character("e", "iπ", 58)
		euler.position = Vector2(742.0, 382.0)
		euler.set_mood(EulerLivingActor.Mood.SHIVER_SCARED, t, 1.0)
	elif t < 698.0:
		# 11:31.5..11:38 (ref 11:34) : Sphère monumentale ombrée + horizon rasoir sur fond blanc pur !
		bg.whiteout_amount = 1.0
		bg.sphere_visibility = 1.0
		bg.sphere_progress = MathTokenActor.seg(t, 691.5, 698.0) * 0.45
	elif t < 703.5:
		# QA 11:40 (t=700.0) : Gros plan vif — Astrolabe en encre noire courant dans le vide BLANC PUR (ZÉRO parasite) !
		bg.whiteout_amount = 1.0
		cam.set_screen_shake(1.8)
	elif t < 709.5:
		# 11:43.5..11:49.5 (ref_705 & ref_708) : Plafond horizontal y=0.27 + débris + L + fissures √(-n) + chute e^(xiπ) !
		bg.whiteout_amount = 1.0
		bg.crack_ceiling_mode = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 703.5, 705.2))
		euler.visible = true
		euler.ink_invert = 1.0
		if t < 707.0:
			euler.set_character("e", "iπ", 34)
			euler.position = Vector2(655.0, lerpf(345.0, 415.0, MathTokenActor.seg(t, 703.5, 707.0)))
			euler.set_mood(EulerLivingActor.Mood.SHIVER_SCARED, t, -1.0)
		else:
			euler.set_character("e", "xiπ", 106)
			euler.position = Vector2(555.0, lerpf(420.0, 475.0, MathTokenActor.seg(t, 707.0, 709.5)))
			euler.rotation = -0.35
			euler.set_mood(EulerLivingActor.Mood.SHIVER_SCARED, t, -1.0)
		cam.set_screen_shake(6.5)
	else:
		# QA 11:52 (t=712.0) : Sphère shader lisse + ombre tangente + brèche noire bas-gauche & stries d'éclats !
		var cu: float = MathTokenActor.seg(t, 709.5, 715.0)
		bg.whiteout_amount = 1.0
		bg.sphere_visibility = 1.0
		bg.sphere_progress = 0.55 + cu * 0.45
		bg.chasm_open = clampf(0.58 + cu * 0.42, 0.0, 1.0)
		bg.crack_progress = 0.40 + cu * 0.35
		bg.crack_labels_alpha = 0.35 * (1.0 - cu * 0.5)
		cam.set_screen_shake(4.5 * cu)


func draw_back(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	if _cur_act == 10:
		if t < 518.0:
			# QA 08:32 (t=512.0) : '= 9 × sin(•)/cos(•)' ancré à la main d'Astrolabe dans la grille !
			var hand_p: Vector2 = hero.get_front_hand_screen() if hero.visible else Vector2(785.0, 388.0)
			var cy: float = clampf(hand_p.y, 330.0, 440.0)
			if t < 515.0:
				var frac_cx: float = hand_p.x - 105.0 if hero.visible else 615.0
				MathGlyphEngine.draw_glyph(ci, "= 9 ×", Vector2(frac_cx - 215.0, cy), 82, Color.WHITE)
				MathGlyphEngine.draw_fraction(ci, "sin(•)", "cos(•)", Vector2(frac_cx, cy), 66, Color.WHITE, 14.0)
			else:
				MathGlyphEngine.draw_glyph(ci, "= f(•)", Vector2(hand_p.x - 180.0, cy), 96, Color.WHITE)
		elif t < 540.0:
			# Armée dense de e^(iπ) + Σ chargeant depuis la gauche !
			var adv: float = (t - 518.0) * 26.0
			for i in range(28):
				var fi: float = float(i)
				var row: int = i % 3
				var col_i: int = int(i / 3)
				var ax: float = 40.0 + float(col_i) * 130.0 + float(row) * 32.0 + fposmod(adv, 260.0)
				var ay: float = 460.0 - float(row) * 78.0 - absf(sin(t * 4.5 + fi * 0.8)) * 22.0
				if i % 3 == 0:
					MathGlyphEngine.draw_sigma_series(ci, Vector2(ax, ay), 64, "n=2", "∞", "(iπ)ⁿ", "n!", Color.WHITE, 0.82)
				else:
					MathGlyphEngine.draw_power(ci, "e", "iπ", Vector2(ax, ay), 78 if t >= 525.0 else 44, Color.WHITE, true)
		elif t < 564.0:
			# QA 09:10 (t=550.0) : Essaim 3D en perspective trié en profondeur (32 unités Σ) !
			var units: Array[Dictionary] = []
			for iz in range(4):
				for ix in range(8):
					var idx: int = iz * 8 + ix
					var fidx: float = float(idx)
					var px: float = (float(ix) - 3.6) * 145.0 + sin(t * 1.15 + fidx * 1.37) * 34.0
					var pz: float = (float(iz) - 1.4) * 185.0 + cos(t * 0.85 + fidx * 0.91) * 26.0
					var py: float = -35.0 - float(iz) * 48.0 + sin(t * 1.7 + fidx * 1.9) * 32.0
					var p3 := MathTokenActor.rotate_3d(Vector3(px, py, pz), -0.18, 0.24)
					var prj: Dictionary = MathGlyphEngine.project_3d(p3, Vector2(540.0, 385.0), 540.0, 640.0)
					units.append({
						"n": 2 + (idx % 14),
						"pos": prj["pos"],
						"scale": float(prj["scale"]),
						"depth": float(prj["depth"]),
					})
			units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["depth"]) < float(b["depth"]))
			for un in units:
				var d_norm: float = clampf((float(un["depth"]) + 360.0) / 680.0, 0.0, 1.0)
				var col_u := Color(1.0, 1.0, 1.0, lerpf(0.32, 0.98, d_norm))
				var s_u: float = clampf(float(un["scale"]) * 0.88, 0.36, 1.25)
				MathGlyphEngine.draw_sigma_series(ci, un["pos"], 58, "n=%d" % int(un["n"]), "∞", "(iπ)ⁿ", "n!", col_u, s_u)
		elif t < 576.0:
			# 09:30 (t=570s) : Rangée d'e^(iπ) à gauche + faisceau horizontal '= f(∞)' sur asymptotes !
			var bu: float = MathTokenActor.seg(t, 566.5, 571.0) * (1.0 - MathTokenActor.seg(t, 573.0, 576.0))
			if bu > 0.02:
				for ei in range(6):
					var ex: float = 75.0 + float(ei) * 95.0
					MathGlyphEngine.draw_power(ci, "e", "iπ", Vector2(ex, 415.0), 62, Color(1.0, 1.0, 1.0, 0.90 * bu), true)
		else:
			# 09:50 : Assemblage des grandes formules du Titan !
			var au: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 577.0, 585.0))
			MathGlyphEngine.draw_euler_split_formatted(ci, Vector2(640.0, 395.0), 54, Color(1.0, 1.0, 1.0, au), 0.95)
	elif _cur_act == 11:
		if t >= 612.0 and t < 624.0:
			# 10:18 : '9i + θ' net à droite du visage d'Astrolabe (exact ref grid_07 !)
			MathGlyphEngine.draw_glyph(ci, "9i + θ", Vector2(825.0, 295.0), 104, Color.WHITE)
		elif t >= 657.0 and t < 660.0:
			# 10:58 (658s) : Cockpit '= f(•)' à gauche et 'r = 10 × 10' à droite (ref_658) !
			MathGlyphEngine.draw_glyph(ci, "f(•)", Vector2(125.0, 420.0), 136, Color.WHITE, false, Vector2.ONE, -0.34)
			MathGlyphEngine.draw_glyph(ci, "r", Vector2(735.0, 240.0), 136, Color.WHITE, true)
			MathGlyphEngine.draw_glyph(ci, "r = 10 × 10", Vector2(810.0, 480.0), 64, Color.WHITE)
		elif t >= 663.5 and t < 667.0:
			# 11:05 (665s) : Gros plan cockpit '= f(•)' incliné (ref_665) !
			MathGlyphEngine.draw_glyph(ci, "= f(•)", Vector2(465.0, 425.0), 144, Color.WHITE, false, Vector2.ONE, -0.40)
	elif _cur_act == 12:
		if t >= 668.5 and t < 672.0:
			# 11:10 (ref_670) : Traînée d'encre noire conique de la désintégration du Titan sur Whiteout !
			var su: float = MathTokenActor.seg(t, 668.5, 672.0)
			var head_x: float = lerpf(320.0, 720.0, su)
			var base_y: float = 475.0
			var ink_a: float = 0.94 * (1.0 - su * 0.30)
			var ink_col := Color(0.03, 0.03, 0.05, ink_a)
			var wedge := PackedVector2Array([
				Vector2(-40.0, base_y + 115.0),
				Vector2(-40.0, base_y + 25.0),
				Vector2(head_x - 35.0, base_y - 115.0),
				Vector2(head_x + 45.0, base_y - 90.0),
				Vector2(head_x + 85.0, base_y + 5.0),
				Vector2(head_x + 25.0, base_y + 105.0),
			])
			ci.draw_colored_polygon(wedge, ink_col)
			for si in range(14):
				var sy: float = base_y - 105.0 + float(si) * 16.0
				var spike_x: float = head_x + 55.0 + MathTokenActor.hash11(float(si) * 17.3) * 145.0
				var sw: float = 3.0 + MathTokenActor.hash11(float(si) * 7.1) * 9.0
				ci.draw_line(Vector2(head_x - 90.0, sy), Vector2(spike_x, sy - 6.0), ink_col, sw, true)
			var wc := Color(0.96, 0.97, 0.99, 0.88 * (1.0 - su * 0.35))
			MathGlyphEngine.draw_glyph(ci, "M", Vector2(head_x - 10.0, base_y - 10.0), 146, wc)
			MathGlyphEngine.draw_power(ci, "e", "iπ", Vector2(head_x - 75.0, base_y - 12.0), 42, wc, true)
			MathGlyphEngine.draw_glyph(ci, "cos(π)", Vector2(head_x - 35.0, base_y - 112.0), 38, wc)
		elif t >= 672.0 and t < 680.0:
			# QA 11:15 (t=675.0) : '= f(π)' et '8294 ×' inclinés sur la grille noire (exact ref 11:15 !)
			MathGlyphEngine.draw_glyph(ci, "= f(π)", Vector2(355.0, 425.0), 116, Color.WHITE, false, Vector2.ONE, -0.44)
			MathGlyphEngine.draw_glyph(ci, "8294 ×", Vector2(510.0, 525.0), 62, Color.WHITE, false, Vector2.ONE, -0.06)
		elif t >= 684.5 and t < 691.5:
			# QA 11:27 (t=687.0) : Coin protecteur 'L' noir collé au mur x=0.65 (832, 415) !
			HyperspherePortal.draw_l_corner(ci, Vector2(832.0, 415.0), 185.0, 235.0, 14.0, Color(0.05, 0.05, 0.07, 1.0), Color(0.05, 0.05, 0.07, 0.16), false)


func draw_front(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	if _cur_act == 10:
		if t >= 518.0 and t < 564.0 and hero.visible:
			# Arme '= f(•)' ancrée dans les mains trackées d'Astrolabe + anneaux '0' !
			MathWeapons.draw_function_cannon(ci, hero.get_front_hand_screen(), Vector2(-0.98, -0.08), "•", 48, 0.0, 620.0, Color.WHITE)
			for si in range(3):
				var ph: float = fposmod(t * 1.45 + float(si) * 0.33, 1.0)
				var p0: Vector2 = hero.get_front_hand_screen() + Vector2(-95.0, -8.0)
				var p1 := Vector2(180.0 + float(si) * 140.0, 220.0 + float(si) * 115.0)
				CinemaVFX.draw_function_shot(ci, p0, p1, ph, Color.WHITE)
		elif t >= 564.0 and t < 576.0:
			# 09:30 (t=570s) : Canon '= f(∞)' tirant un rayon laser horizontal à travers les asymptotes !
			var bu: float = MathTokenActor.seg(t, 566.5, 571.0) * (1.0 - MathTokenActor.seg(t, 573.0, 576.0))
			var cannon_p: Vector2 = hero.get_front_hand_screen() if hero.visible else Vector2(650.0, 395.0)
			if hero.visible:
				MathWeapons.draw_function_cannon(ci, cannon_p, Vector2.RIGHT, "∞", 46, 0.0, 640.0, Color.WHITE)
			else:
				MathGlyphEngine.draw_glyph(ci, "f(∞) =", cannon_p, 52, Color.WHITE)
			CinemaVFX.draw_asymptote_laser_beam(ci, cannon_p + Vector2(92.0, 0.0), Vector2.RIGHT, 650.0, t, bu)
	elif _cur_act == 11:
		if t >= 644.0 and t < 657.0:
			# Super-rayons hélicoïdaux cos/i·sin sur la phase d'attaque (10:44..10:57, PAS à 10:37 !)
			MathWeapons.draw_diagonal_beam_barrage(ci, Vector2(640.0, 360.0), t, 0.62, Color.WHITE)
			var p0 := Vector2(1180.0, 120.0)
			var p1 := Vector2(740.0, 430.0)
			CinemaVFX.draw_helix_beam(ci, p0, p1, t, 28.0, 0.85, Color.WHITE)
			CinemaVFX.draw_impact_burst(ci, p1, fposmod(t * 2.5, 1.0), 0.0, 0.32, 68.0, Color.WHITE, 10, floor(t * 2.5))
		elif t >= 663.5 and t < 667.0 and hero.visible:
			# 11:05 (665s) : Marteaux en T 'cos' et 'i sin' dans les mains d'Astrolabe (ref_665) !
			var sc_h: float = clampf(hero.head_r / 20.0, 0.85, 1.65)
			var hf: Vector2 = hero.get_front_hand_screen()
			var hb: Vector2 = hero.get_back_hand_screen()
			MathWeapons.draw_trig_hammer(ci, hf, (hf - hero.j_el_f).angle(), "i sin", Color.WHITE, sc_h)
			MathWeapons.draw_trig_hammer(ci, hb, (hb - hero.j_el_b).angle(), "cos", Color.WHITE, sc_h)
		elif t >= 667.0 and t < 668.5:
			# 11:08 (668s) : Whiteout Blast radial !
			CinemaVFX.draw_whiteout_blast(ci, Vector2(360.0, 520.0), t, MathTokenActor.seg(t, 667.0, 668.5), Color.WHITE)
