class_name Acts01To05Foundations
extends ActBase

## ACTES 1 à 5 (00:00 -> 03:55 / 0.0 -> 235.0 s) — COORDONNÉES ÉCRAN 1280x720 EXACTES
## Synchronisé pixel-par-pixel sur la piste Mocap 24 FPS GPU-trackée d'Astrolabe (`avm_hero_mocap.bin`) :
##   - Acte 1 (0..24s)    : Éveil (00:05) -> chute '1' -> '1' (00:12) -> '1 = 1' (00:16) -> '1 + 1 = 2' (00:20..24)
##   - Acte 2 (24..72s)   : Chaîne vivante '1+1+1=3' (00:30) -> '+1+1=10' (00:37) -> '1=12' + '2' en main (00:45)
##                          -> '+2+2+2=20' (00:52) -> grand dézoom '=100' (01:02) -> contraction '+20=100' / '+40=100'
##   - Acte 3 (72..122s)  : '1+99=100' -> '100=100' arrachage barre '=' -> '100−1−1−98=98' -> '98−1=−1'
##                          -> naissance vivante 'e^(iπ)' (01:40..44) -> coin 'L' & fuite (01:48) -> seule à genoux (01:52) -> dézoom (01:58)
##   - Acte 4 (122..180s) : '60−60−1=' -> '−1=−1' -> '1+1+1=3' -> rotation '+' en '×' -> 2 rangées '(1+..)=2×(6)' (02:30)
##                          -> '3=6/2' -> '3=6÷2' (02:42) -> catastrophe '6=6÷0' tour infinie de '−0' (02:54)
##   - Acte 5 (180..235s) : '6=6' -> '6×6=36' -> '(6+)²=36' (03:07) -> grille 4×4 -> hypercube 4D '4^(2+1+1)' (03:18)
##                          -> '4^5=1024' -> '4^-1=1/4' -> '√4=2' -> '√2=1.414213...' (03:45) -> '√(-1)=i' (03:52)

var _cur_act: int = 1


func evaluate(t: float, ctx: Dictionary) -> void:
	reset_actors(ctx, t)
	var hero: AstrolabeCinemaActor = ctx["hero"]
	var euler: EulerLivingActor = ctx["euler"]
	var cam: CinemaCamera = ctx["camera"]
	var bg: VoidBackdrop = ctx["backdrop"]

	if t < 24.0:
		_cur_act = 1
		bg.floor_horizon_ratio = 0.72
		var shk: float = 0.0
		if t >= 12.6 and t < 12.95:
			shk = (1.0 - MathTokenActor.seg(t, 12.6, 12.95)) * 4.5
		elif t >= 19.6 and t < 19.95:
			shk = (1.0 - MathTokenActor.seg(t, 19.6, 19.95)) * 4.5
		cam.set_screen_shake(shk)
	elif t < 72.0:
		_cur_act = 2
		var wide_h: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 56.5, 60.0)) * (1.0 - MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 64.5, 66.2)))
		bg.floor_horizon_ratio = lerpf(0.72, 0.76, wide_h)
		var shk: float = 3.5 if (t >= 66.0 and t < 66.35) or (t >= 71.0 and t < 71.35) else 0.0
		cam.set_screen_shake(shk)
	elif t < 122.0:
		_cur_act = 3
		bg.floor_horizon_ratio = 0.72
		if t >= 98.5 and t < 107.2:
			euler.visible = true
			euler.set_character("e", "iπ", 98 if t < 102.0 else 108)
			if t < 101.8:
				var rec: float = MathTokenActor.ease_out_back(MathTokenActor.seg(t, 98.5, 99.6), 1.35)
				euler.position = Vector2(lerpf(765.0, 785.0, MathTokenActor.seg(t, 98.5, 101.8)), 425.0)
				euler.chirp_t_hit = 99.5
				euler.set_mood(EulerLivingActor.Mood.STARTLED if t < 100.4 else EulerLivingActor.Mood.IDLE, t, -1.0, rec)
			elif t < 106.2:
				var slide_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 101.8, 104.5))
				euler.position = Vector2(lerpf(785.0, 815.0, slide_u), 435.0)
				euler.chirp_t_hit = 103.5
				euler.set_mood(EulerLivingActor.Mood.IDLE, t, -1.0)
			else:
				euler.position = MathTokenActor.hop_pos(815.0, 1420.0, 445.0, t, 106.2, 107.2, 3, 52.0)
				euler.set_mood(EulerLivingActor.Mood.HOP_FLEE, t, 1.0)
		elif t >= 107.2 and t < 109.5:
			# Bref aperçu du coin 'L' avec i e^(iπ) puis fuite !
			euler.visible = true
			euler.set_character("e", "iπ", 112)
			euler.position = MathTokenActor.hop_pos(680.0, 1380.0, 480.0, t, 107.8, 109.4, 3, 46.0)
			euler.set_mood(EulerLivingActor.Mood.HOP_FLEE, t, 1.0)
		elif t >= 110.0 and t < 115.2:
			# QA 01:52 (t=112.0) : Astrolabe seule à genoux dans le vide noir pur
			hero.evaluate_mocap(t, 1.0, -1.0, "kneel_left")
		var shk: float = 5.5 if (t >= 79.6 and t < 80.0) or (t >= 98.5 and t < 99.0) else 0.0
		cam.set_screen_shake(shk)
	elif t < 180.0:
		_cur_act = 4
		bg.floor_horizon_ratio = 0.72
		if t >= 169.5 and t < 177.2:
			var chaos: float = MathTokenActor.ease_in_cubic(MathTokenActor.seg(t, 169.5, 174.5)) * (1.0 - MathTokenActor.seg(t, 175.8, 177.2))
			bg.divzero_vortex = chaos * 0.75
			bg.divzero_center_uv = Vector2(0.32, 0.56)
			cam.set_screen_shake(9.0 * chaos, 40.0)
	else:
		_cur_act = 5
		bg.floor_horizon_ratio = 0.74
		var shk: float = 4.2 if (t >= 186.5 and t < 186.9) or (t >= 224.2 and t < 224.7) or (t >= 231.0 and t < 231.5) else 0.0
		cam.set_screen_shake(shk)


func draw_back(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	match _cur_act:
		1: _draw_act1(ci, t)
		2: _draw_act2(ci, t, ctx)
		3: _draw_act3(ci, t)
		4: _draw_act4(ci, t, ctx)
		5: _draw_act5(ci, t)


func draw_front(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	if _cur_act == 1:
		CinemaVFX.draw_impact_burst(ci, Vector2(650.0, 315.0), t, 12.6, 0.34, 62.0, Color.WHITE, 10, 1.0)
		CinemaVFX.draw_impact_burst(ci, Vector2(775.0, 320.0), t, 19.6, 0.36, 72.0, Color(0.95, 0.85, 0.62, 1.0), 10, 2.0)
	elif _cur_act == 2:
		# Entre 43.0 et 47.0 (ref 00:45), Astrolabe tient le '2' arraché de '12' directement dans ses mains !
		if t >= 43.0 and t < 47.0 and hero.visible:
			var hp: Vector2 = hero.get_front_hand_screen().lerp(hero.get_back_hand_screen(), 0.45) + Vector2(12.0, 0.0)
			MathGlyphEngine.draw_glyph(ci, "2", hp, 118, Color.WHITE)
		CinemaVFX.draw_impact_burst(ci, Vector2(680.0, 320.0), t, 48.0, 0.30, 68.0, Color.WHITE, 10, 12.0)
		CinemaVFX.draw_impact_burst(ci, Vector2(640.0, 355.0), t, 71.0, 0.36, 82.0, Color.WHITE, 12, 15.0)
	elif _cur_act == 3:
		# Barre supérieure du '=' arrachée par la main d'Astrolabe à 01:20 (t=79.5..81.5) !
		if t >= 79.4 and t < 82.0 and hero.visible:
			var hp: Vector2 = hero.get_front_hand_screen()
			ci.draw_line(hp + Vector2(-28.0, -8.0), hp + Vector2(28.0, 8.0), Color.WHITE, 9.0, true)
		CinemaVFX.draw_impact_burst(ci, Vector2(640.0, 355.0), t, 79.6, 0.36, 74.0, Color.WHITE, 10, 41.0)
		CinemaVFX.draw_impact_burst(ci, Vector2(745.0, 360.0), t, 98.5, 0.48, 96.0, Color.WHITE, 12, 42.0)
	elif _cur_act == 4:
		# À 02:20 (t=138.0..142.5), Astrolabe fait pivoter '+' en '×' dans ses mains !
		if t >= 138.0 and t < 142.5 and hero.visible:
			var rot_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 139.0, 141.8))
			var hp: Vector2 = hero.get_front_hand_screen().lerp(hero.get_back_hand_screen(), 0.5)
			MathGlyphEngine.draw_glyph(ci, "+", hp, 92, Color.WHITE, false, Vector2.ONE, rot_u * PI * 0.25)
		CinemaVFX.draw_impact_burst(ci, Vector2(440.0, 415.0), t, 176.2, 0.42, 92.0, Color.WHITE, 12, 55.0)
	elif _cur_act == 5:
		# QA 03:07 (t=187.0) : '+' tenu entre les mains d'Astrolabe et inséré dans '(6     )² = 36' !
		if t >= 185.6 and t < 190.2 and hero.visible:
			var hp: Vector2 = hero.get_front_hand_screen().lerp(hero.get_back_hand_screen(), 0.45)
			MathGlyphEngine.draw_glyph(ci, "+", hp, 108, Color.WHITE)
		CinemaVFX.draw_impact_burst(ci, Vector2(740.0, 340.0), t, 186.5, 0.34, 72.0, Color.WHITE, 10, 61.0)
		CinemaVFX.draw_impact_burst(ci, Vector2(560.0, 345.0), t, 231.0, 0.55, 98.0, Color.WHITE, 12, 62.0)


func _draw_act1(ci: CanvasItem, t: float) -> void:
	if t < 6.8:
		return
	if t < 12.6:
		# Chute du '1' (00:07 -> 00:10) puis immobile à (760, 305) à 00:12 (exact ref grid_01 !)
		var drop_u: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 6.8, 10.2))
		var y1: float = lerpf(-90.0, 305.0, drop_u)
		var x1: float = lerpf(640.0, 760.0, MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 10.2, 11.6)))
		var sc1: Vector2 = MathTokenActor.pulse_bump(t, 10.2, 0.24, 0.16)
		MathGlyphEngine.draw_glyph(ci, "1", Vector2(x1, y1), 132, Color.WHITE, false, sc1)
		CinemaVFX.draw_shockwave_ring(ci, Vector2(640.0, 305.0), t, 10.2, 0.40, 68.0, Color(1.0, 1.0, 1.0, 0.50), 2.0)
	elif t < 18.8:
		# '1 = 1' centré à (640, 315) (exact ref 00:16 grid_01 !)
		MathGlyphEngine.draw_glyph(ci, "1", Vector2(538.0, 315.0), 132, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "=", Vector2(640.0, 315.0), 124, Color.WHITE, false, MathTokenActor.pop_scale(t, 12.6, 0.24))
		MathGlyphEngine.draw_glyph(ci, "1", Vector2(742.0, 315.0), 132, Color.WHITE, false, MathTokenActor.pop_scale(t, 12.78, 0.26))
	else:
		# '1 + 1 = 2' centré à (640, 320) (exact ref 00:20 & 00:24 grid_01 !)
		var sc2: Vector2 = MathTokenActor.pop_scale(t, 19.6, 0.28)
		MathGlyphEngine.draw_glyph(ci, "1 + 1 =", Vector2(556.0, 320.0), 136, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "2", Vector2(820.0, 320.0), 140, Color.WHITE, false, sc2)


func _draw_act2(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	if t < 32.5:
		# 00:24..00:32 : '1 + 1 + 1 = 3' (exact ref 00:30 grid_01 !)
		var n_ones: int = clampi(2 + int(floor((t - 24.0) / 3.2)), 2, 4)
		var txt: String = "1 + 1 = 2"
		if n_ones == 3:
			txt = "1 + 1 + 1 = 3"
		elif n_ones >= 4:
			txt = "1 + 1 + 1 + 1 = 4"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(640.0, 320.0), 132, Color.WHITE)
	elif t < 41.5:
		# 00:32..00:41 (QA 00:37 = t=37.0 !) : Chaîne complète '1+1+...+1 = 10' ancrée à la main d'Astrolabe !
		var sum_n: int = clampi(5 + int(floor((t - 32.5) * 1.55)), 5, 10)
		var chain_parts := PackedStringArray()
		for _i in range(sum_n):
			chain_parts.append("1")
		var txt: String = "+".join(chain_parts) + (" = %d" % sum_n)
		var fsz: int = 92 if sum_n >= 8 else 118
		var sz_px: Vector2 = MathGlyphEngine.measure(txt, fsz, false)
		var reach_x: float = minf(hero.get_front_hand_screen().x, hero.get_back_hand_screen().x) if hero.visible else 840.0
		var right_anchor: float = clampf(reach_x + 4.0, 760.0, 855.0)
		var cx: float = right_anchor - sz_px.x * 0.5
		var bump: Vector2 = MathTokenActor.pulse_bump(t, 36.2, 0.22, 0.14)
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(cx, 336.0), fsz, Color.WHITE, false, bump)
	elif t < 48.0:
		# 00:41..00:48 (ref 00:45) : '1 = 12' sur la gauche pendant qu'Astrolabe examine le '2' dans ses mains !
		var txt: String = "+ 1 = 11" if t < 43.0 else "1 = 12"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(225.0, 320.0), 130, Color.WHITE)
	elif t < 56.5:
		# 00:48..00:56 (ref 00:52) : '+2+2+2=20' -> '+20+20+20+20=100'
		var txt: String = "+ 2 + 2 + 2 = 20" if t < 53.5 else "+ 20 + 20 + 20 = 80"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(465.0, 320.0), 126, Color.WHITE)
	elif t < 66.2:
		# 00:56.5..01:06.2 (QA 01:02 = t=62.0 !) : GRAND DÉZOOM révélant toute la chaîne '=100' (120..920px) !
		var zoom_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 56.5, 60.0))
		var back_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 64.5, 66.2))
		var wide: float = zoom_u * (1.0 - back_u)
		var fsz: int = int(round(lerpf(110.0, 29.0, wide)))
		var full_str: String = "1+1+1+1+1+1+1+1+1+1+1+1+2+2+2+2+20+20+20+20=100"
		var w_str: float = MathGlyphEngine.measure(full_str, fsz, false).x
		var right_end: float = lerpf(880.0, 922.0, wide)
		MathGlyphEngine.draw_glyph(ci, full_str, Vector2(right_end - w_str * 0.5, 358.0), fsz, Color.WHITE)
	else:
		# 01:06.2..01:12.0 (ref 01:08 & 01:12) : '+20 = 100' -> '0 + 40 = 100'
		var txt: String = "+ 20 = 100" if t < 70.0 else "0 + 40 = 100"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(360.0, 355.0), 138, Color.WHITE)


func _draw_act3(ci: CanvasItem, t: float) -> void:
	if t < 78.0:
		# 01:12..01:18 (ref 01:16) : '1 + 99 = 100'
		var txt: String = "1 + 1 + 86 = 100" if t < 74.5 else "1 + 99 = 100"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(620.0, 355.0), 134, Color.WHITE)
	elif t < 82.0:
		# 01:18..01:22 (ref 01:20) : '100 = 100' dont la barre haute du '=' est arrachée !
		MathGlyphEngine.draw_glyph(ci, "100", Vector2(405.0, 355.0), 144, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "100", Vector2(885.0, 355.0), 144, Color.WHITE)
		# Barre inférieure fixe du '='
		ci.draw_line(Vector2(602.0, 375.0), Vector2(678.0, 375.0), Color.WHITE, 9.0, true)
		if t < 79.4:
			ci.draw_line(Vector2(602.0, 338.0), Vector2(678.0, 338.0), Color.WHITE, 9.0, true)
	elif t < 87.5:
		# 01:24 : '100 − 1 = 100' / '100 − 1 = 99'
		MathGlyphEngine.draw_glyph(ci, "100 − 1 = 99", Vector2(540.0, 355.0), 136, Color.WHITE)
	elif t < 93.5:
		# 01:30 : '100 − 1 − 1 − 98 = 98' -> '= 0'
		var txt: String = "100 − 1 − 1 = 98" if t < 91.5 else "− 1 − 1 − 98 = 0"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(580.0, 355.0), 112, Color.WHITE)
	elif t < 98.5:
		# 01:36 : '98 − 1 = −1'
		MathGlyphEngine.draw_glyph(ci, "98 − 1 = −1", Vector2(445.0, 355.0), 144, Color.WHITE)
	elif t < 102.0:
		# QA 01:40 (t=100.0) : '98 − 1 =' sur la gauche, EulerLivingActor vivant 'e^(iπ)' (98px) à (785, 425) !
		MathGlyphEngine.draw_glyph(ci, "98 − 1 =", Vector2(252.0, 365.0), 146, Color.WHITE)
	elif t < 106.2:
		# 01:44 : '−1 =' à gauche, 'e^(iπ)' à droite !
		MathGlyphEngine.draw_glyph(ci, "−1 =", Vector2(275.0, 365.0), 156, Color.WHITE)
	elif t < 109.6:
		# 01:48 : '=' à gauche + apparition brève du coin protecteur lumineux 'L' (foreshadowing Acte 14 !)
		if t < 107.4:
			MathGlyphEngine.draw_glyph(ci, "=", Vector2(140.0, 365.0), 152, Color.WHITE)
		else:
			HyperspherePortal.draw_l_corner(ci, Vector2(855.0, 540.0), 285.0, 340.0, 14.0, Color.WHITE, Color(1.0, 1.0, 1.0, 0.25))
			MathGlyphEngine.draw_glyph(ci, "i", Vector2(545.0, 465.0), 132, Color.WHITE, true)
	elif t < 115.2:
		# QA 01:52 (t=112.0) : Vide noir pur sur Astrolabe seule à genoux (ZÉRO équation à l'écran, exact ref 01:52 !)
		pass
	else:
		# 01:58 : Grand dézoom '100−1−1−98−1=' tout à gauche !
		var z_in: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 118.5, 122.0))
		var fsz: int = int(round(lerpf(28.0, 96.0, z_in)))
		MathGlyphEngine.draw_glyph(ci, "100−1−1−98−1=", Vector2(lerpf(145.0, 445.0, z_in), 355.0), fsz, Color.WHITE)


func _draw_act4(ci: CanvasItem, t: float, _ctx: Dictionary) -> void:
	if t < 128.0:
		# 02:04 : '60 − 60 − 1 ='
		MathGlyphEngine.draw_glyph(ci, "60 − 60 − 1 =", Vector2(465.0, 355.0), 110, Color.WHITE)
	elif t < 136.0:
		# 02:12 : '−1 = −1' -> '−1 − 1 − 1 = −3'
		var txt: String = "−1 = −1" if t < 133.5 else "−1 − 1 − 1 = −3"
		MathGlyphEngine.draw_glyph(ci, txt, Vector2(605.0, 355.0), 124, Color.WHITE)
	elif t < 143.5:
		# 02:20 : '1 + 1 + 1 = 3'
		MathGlyphEngine.draw_glyph(ci, "1 + 1 + 1 = 3", Vector2(585.0, 355.0), 122, Color.WHITE)
	elif t < 153.5:
		# QA 02:30 (t=150.0) : Deux rangées '(1+1+1+1+1+1)' empilées '= 2 × (6)' (exact ref grid_02 !)
		if t < 147.2:
			var r3: String = "(1+1+1)"
			MathGlyphEngine.draw_glyph(ci, r3, Vector2(440.0, 265.0), 66, Color.WHITE)
			MathGlyphEngine.draw_glyph(ci, "+ " + r3, Vector2(415.0, 340.0), 66, Color.WHITE)
			MathGlyphEngine.draw_glyph(ci, "+ " + r3 + " = 3 × (1+1+1)", Vector2(635.0, 415.0), 66, Color.WHITE)
		else:
			var row_txt: String = "(1+1+1+1+1+1)"
			var row_w: float = MathGlyphEngine.measure(row_txt, 60, false).x
			var x_start: float = 190.0
			MathGlyphEngine.draw_glyph_left(ci, row_txt, Vector2(x_start, 355.0), 60, Color.WHITE)
			MathGlyphEngine.draw_glyph(ci, "+", Vector2(x_start - 48.0, 412.0), 54, Color(1.0, 1.0, 1.0, 0.58))
			MathGlyphEngine.draw_glyph_left(ci, row_txt + " = 2 × (6)", Vector2(x_start, 430.0), 60, Color.WHITE)
	elif t < 159.5:
		# 02:36 : '3 = 6 / 2'
		MathGlyphEngine.draw_glyph(ci, "3 = 6 / 2", Vector2(640.0, 355.0), 138, Color.WHITE)
	elif t < 166.0:
		# QA 02:42 (t=162.0) : '3 = 6 ÷ 2' (exact ref grid_02 — tête Astrolabe juste sur '÷' !)
		MathGlyphEngine.draw_glyph(ci, "3 = 6 ÷ 2", Vector2(675.0, 405.0), 102, Color.WHITE)
	elif t < 170.0:
		# 02:48 : '6 = 6 ÷ (11)'
		MathGlyphEngine.draw_glyph(ci, "6 = 6 ÷ (11)", Vector2(465.0, 442.0), 46, Color.WHITE)
	elif t < 177.2:
		# 02:54 : CATASTROPHE '6 = 6 ÷ 0' + tour infinie verticale de '− 0' fusant vers le ciel !
		var chaos: float = MathTokenActor.seg(t, 170.0, 175.0) * (1.0 - MathTokenActor.seg(t, 176.0, 177.2))
		var j: Vector2 = MathTokenActor.jitter_vec(t, 40.0, 7.0 * chaos, 5.1)
		MathGlyphEngine.draw_glyph(ci, "6 = 6 ÷ 0", Vector2(415.0, 415.0) + j, 102, Color.WHITE)
		var scroll: float = fposmod(t * (5.0 + chaos * 16.0), 1.0)
		for k in range(14):
			var ky: float = 345.0 - (float(k) + scroll) * 66.0
			if ky < -60.0:
				continue
			var ka: float = clampf(1.0 - float(k) / 14.0, 0.25, 0.96)
			MathGlyphEngine.draw_glyph(ci, "− 0", Vector2(225.0, ky) + j * 0.5, 76, Color(1.0, 1.0, 1.0, ka))
	else:
		MathGlyphEngine.draw_glyph(ci, "6 = 6", Vector2(620.0, 325.0), 108, Color.WHITE)


func _draw_act5(ci: CanvasItem, t: float) -> void:
	if t < 182.5:
		# 03:00 : '6 = 6'
		MathGlyphEngine.draw_glyph(ci, "6 = 6", Vector2(620.0, 315.0), 112, Color.WHITE)
	elif t < 185.6:
		# 03:04 : '6 × 6 = 36'
		MathGlyphEngine.draw_glyph(ci, "6 × 6 = 36", Vector2(685.0, 360.0), 124, Color.WHITE)
	elif t < 190.2:
		# QA 03:07 (t=187.0) : '(6     )² = 36' avec espace libre pour le '+' tenu par Astrolabe !
		MathGlyphEngine.draw_glyph(ci, "(6     )", Vector2(545.0, 360.0), 124, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "2", Vector2(704.0, 292.0), 74, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "= 36", Vector2(855.0, 360.0), 124, Color.WHITE)
	elif t < 195.0:
		# 03:12 : '(6−2)² =' + grille 4×4 de '1 + 1 + 1 + 1 +'
		MathGlyphEngine.draw_glyph(ci, "(6−2)² =", Vector2(515.0, 505.0), 46, Color.WHITE)
		for row in range(4):
			MathGlyphEngine.draw_glyph(ci, "1 + 1 + 1 + 1 +", Vector2(840.0, 220.0 + float(row) * 95.0), 44, Color(1.0, 1.0, 1.0, 0.85))
	elif t < 202.0:
		# 03:18 : '4^(2+1+1) =' + HYPERCUBE 4D->3D->2D DE '1' ET '+' (exact ref 03:18 !)
		MathGlyphEngine.draw_power(ci, "4", "2+1+1", Vector2(405.0, 415.0), 46, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "=", Vector2(490.0, 415.0), 46, Color.WHITE)
		_draw_hypercube_of_ones(ci, Vector2(815.0, 355.0), MathTokenActor.seg(t, 195.0, 202.0), t)
	elif t < 209.0:
		# 03:24 : '4^5 = 1024'
		MathGlyphEngine.draw_power(ci, "4", "5", Vector2(500.0, 360.0), 128, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "= 1024", Vector2(785.0, 360.0), 128, Color.WHITE)
	elif t < 217.5:
		# 03:32 : '4^(-1) = 1 / 4'
		MathGlyphEngine.draw_power(ci, "4", "−1", Vector2(465.0, 360.0), 124, Color.WHITE)
		MathGlyphEngine.draw_glyph(ci, "=", Vector2(615.0, 360.0), 120, Color.WHITE)
		MathGlyphEngine.draw_fraction(ci, "1", "4", Vector2(725.0, 360.0), 74, Color.WHITE, 16.0)
	elif t < 222.5:
		# 03:40 : '√4 = 2'
		MathGlyphEngine.draw_radical(ci, "4", Vector2(530.0, 360.0), 126, Color.WHITE, 1.0)
		MathGlyphEngine.draw_glyph(ci, "= 2", Vector2(725.0, 360.0), 126, Color.WHITE)
	elif t < 229.5:
		# QA 03:45 (t=225.0) : '√2 = 1.414213562373095048801688724209...' aligné sur la ligne de base !
		var dec_full: String = "1.41421356237309504880168872420969807856967187537694807"
		var rev: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 222.8, 225.0))
		var n_chars: int = clampi(int(round(rev * float(dec_full.length()))), 1, dec_full.length())
		MathGlyphEngine.draw_radical(ci, "2", Vector2(168.0, 378.0), 56, Color.WHITE, 1.0)
		MathGlyphEngine.draw_glyph_left(ci, "= " + dec_full.substr(0, n_chars), Vector2(216.0, 396.0), 54, Color.WHITE)
	else:
		# 03:52 : '√(−1) = i' !
		var open_u: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(t, 229.5, 231.2))
		var i_pop: Vector2 = MathTokenActor.pop_scale(t, 231.0, 0.42)
		MathGlyphEngine.draw_radical(ci, "−1", Vector2(360.0, 345.0), 140, Color.WHITE, open_u)
		MathGlyphEngine.draw_glyph(ci, "=", Vector2(540.0, 345.0), 132, Color.WHITE)
		if t >= 231.0:
			var i_pos := Vector2(648.0, 345.0)
			var halo_tex: Texture2D = preload("res://labo/assets/soft_halo.png")
			var glow: float = 0.34 + 0.08 * sin(t * 5.0)
			ci.draw_texture_rect(halo_tex, Rect2(i_pos - Vector2(125.0, 125.0), Vector2(250.0, 250.0)), false, Color(1.0, 1.0, 1.0, glow))
			MathGlyphEngine.draw_glyph(ci, "i", i_pos, 152, Color.WHITE, true, i_pop)


func _draw_hypercube_of_ones(ci: CanvasItem, center: Vector2, u_dim: float, t: float) -> void:
	## Réseau 4D -> 3D -> 2D en perspective réelle de '1' et d'opérateurs '+' (ref 03:18, ref_198).
	var yaw: float = 0.42 + sin(t * 0.85) * 0.28
	var pitch: float = 0.32 + cos(t * 0.65) * 0.08
	var w_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(u_dim, 0.15, 0.85))
	var nodes: Array[Dictionary] = []
	var n_w: int = 2 if w_u > 0.08 else 1
	for wi in range(n_w):
		var w_scale: float = 1.0 if wi == 0 else lerpf(1.0, 0.68, w_u)
		var w_off3 := Vector3.ZERO if wi == 0 else Vector3(32.0, -18.0, -76.0) * w_u
		for zi in range(4):
			var z: float = (float(zi) - 1.5) * 76.0 * w_scale
			for yi in range(4):
				var y: float = (float(yi) - 1.5) * 68.0 * w_scale
				for xi in range(4):
					var x: float = (float(xi) - 1.5) * 68.0 * w_scale
					var p3: Vector3 = MathTokenActor.rotate_3d(Vector3(x, y, z) + w_off3, yaw, pitch)
					var prj: Dictionary = MathGlyphEngine.project_3d(p3, center, 520.0, 560.0)
					nodes.append({
						"glyph": "1",
						"pos": prj["pos"],
						"scale": float(prj["scale"]) * w_scale,
						"depth": float(prj["depth"]),
						"alpha_mul": 1.0 if wi == 0 else 0.72,
					})
					if xi < 3 and wi == 0:
						var p3_plus: Vector3 = MathTokenActor.rotate_3d(Vector3(x + 34.0 * w_scale, y, z) + w_off3, yaw, pitch)
						var prj_p: Dictionary = MathGlyphEngine.project_3d(p3_plus, center, 520.0, 560.0)
						nodes.append({
							"glyph": "+",
							"pos": prj_p["pos"],
							"scale": float(prj_p["scale"]) * 0.85,
							"depth": float(prj_p["depth"]) - 1.0,
							"alpha_mul": 0.48,
						})
	nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["depth"]) < float(b["depth"]))
	for nd in nodes:
		var d_norm: float = clampf((float(nd["depth"]) + 180.0) / 340.0, 0.0, 1.0)
		var a: float = lerpf(0.22, 1.0, d_norm) * float(nd["alpha_mul"])
		var gsz: int = maxi(10, int(round(34.0 * float(nd["scale"]))))
		MathGlyphEngine.draw_glyph(ci, str(nd["glyph"]), nd["pos"], gsz, Color(1.0, 1.0, 1.0, a))
