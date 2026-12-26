class_name Acts13To15Reconciliation
extends ActBase

## ACTES 13 à 15 (11:55 -> 14:02 / 715.0 -> 842.0 s) — COORDONNÉES ÉCRAN 1280x720 EXACTES
## Synchronisé pixel-par-pixel sur la piste Mocap 24 FPS d'Astrolabe et le storyboard grid_08 :
##   - Acte 13 (715..752s) : Onde blanche qui s'éloigne (11:58..12:05) -> Trêve agenouillée (12:12)
##                           -> Astrolabe épelle 'e x i π' (12:30) !
##   - Acte 14 (752..808s) : Mur lumineux 'L' & 'i e^(iπ)' (12:36) -> Tristesse & empathie (12:42)
##                           -> Grille '= f(π)' (12:49) -> Descente poétique du Cercle (12:55)
##                           -> Astrolabe dans le Cercle (13:02) -> Formule Hypersphère 'e^π = Σ' (13:07)
##                           -> Orbe blanc incandescent (13:15..13:24) -> départ chez elle !
##   - Acte 15 (808..842s) : 'e^(iπ)' seul (13:32) -> retrouvailles 'φ, δ, ζ' + Colosse 'ℵ' Aleph (13:48)
##                           -> Carton minimaliste 'The + End' -> fondu au noir pur à 14:02 !

var _cur_act: int = 13


func evaluate(t: float, ctx: Dictionary) -> void:
	reset_actors(ctx, t)
	stage_ctx = ctx
	var hero: AstrolabeCinemaActor = ctx["hero"]
	var euler: EulerLivingActor = ctx["euler"]
	var cam: CinemaCamera = ctx["camera"]
	var bg: VoidBackdrop = ctx["backdrop"]
	var consts: Array = ctx["constants"]

	if t < 752.0:
		_cur_act = 13
		_eval_act13(t, euler, bg)
	elif t < 808.0:
		_cur_act = 14
		_eval_act14(t, hero, euler, bg)
	else:
		_cur_act = 15
		_eval_act15(t, hero, euler, consts, bg)


func _eval_act13(t: float, euler: EulerLivingActor, bg: VoidBackdrop) -> void:
	var hero: AstrolabeCinemaActor = stage_ctx["hero"] if stage_ctx.has("hero") else null
	bg.floor_horizon_ratio = 0.72
	if t < 721.5:
		# 11:55..12:01.5 (ref 11:58) : Sphère/onde blanche qui se retire doucement vers le noir pur !
		var fade_w: float = 1.0 - MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 715.5, 721.5))
		bg.whiteout_amount = fade_w
		bg.sphere_visibility = fade_w
		bg.sphere_progress = 0.95
		euler.visible = false
	elif t < 728.0:
		# 12:01.5..12:08 (ref 12:05) : Repos côte à côte dans le vide noir apaisé !
		euler.visible = true
		euler.aura_glow = 0.0
		euler.set_character("e", "iπ", 46)
		euler.position = Vector2(818.0, 505.0)
		euler.set_mood(EulerLivingActor.Mood.EXHAUSTED_LIE, t, 1.0)
	elif t < 744.5:
		# QA 12:12 (t=732.0) : Intime gros plan — e^(iπ) net sans halo + Astrolabe agenouillée à droite !
		if hero != null and hero.visible:
			hero.evaluate_mocap(t, 1.0, -1.0, "kneel_left")
		euler.visible = true
		euler.aura_glow = 0.0
		euler.set_character("e", "iπ", 104)
		euler.position = Vector2(535.0, 508.0)
		euler.chirp_t_hit = 731.8
		euler.set_mood(EulerLivingActor.Mood.TRUCE_NOD, t, 1.0, 0.65)
	else:
		# QA 12:30 (t=750.0) : Astrolabe agenouillée insère 'x' dans l'exposant -> e^(xiπ) !
		if hero != null and hero.visible:
			hero.evaluate_mocap(t, 1.0, -1.0, "kneel_left")
		euler.visible = true
		euler.aura_glow = 0.0
		euler.set_character("e", "xiπ" if t >= 746.5 else "iπ", 112)
		euler.position = Vector2(505.0, 510.0)
		euler.chirp_t_hit = 750.8
		euler.set_mood(EulerLivingActor.Mood.IDLE, t, 1.0)


func _eval_act14(t: float, hero: AstrolabeCinemaActor, euler: EulerLivingActor, bg: VoidBackdrop) -> void:
	bg.floor_horizon_ratio = 0.72
	if t < 759.5:
		# 12:32..12:39.5 (ref 12:36) : Cadre porte biseauté lumineux 'L' autour de i e^(iπ) !
		euler.visible = true
		euler.aura_glow = 0.0
		euler.set_character("e", "iπ", 116)
		euler.position = Vector2(692.0, 530.0)
		euler.chirp_t_hit = 755.5
		euler.set_mood(EulerLivingActor.Mood.FIGHT_BOUNCE if t < 757.5 else EulerLivingActor.Mood.STARTLED, t, 1.0)
	elif t < 766.0:
		# QA 12:42 (t=762.0) : Astrolabe assise triste à gauche, e^(iπ) debout à droite !
		if hero.visible and t < 764.5:
			hero.evaluate_mocap(t, 1.0, -1.0, "sit_sad_left")
		euler.visible = true
		euler.aura_glow = 0.0
		euler.set_character("e", "iπ", 98)
		if t < 764.2:
			euler.position = Vector2(855.0, 532.0)
			euler.chirp_t_hit = 762.5
			euler.set_mood(EulerLivingActor.Mood.TRUCE_NOD, t, -1.0, 0.65)
		else:
			euler.position = MathTokenActor.hop_pos(855.0, 1420.0, 532.0, t, 764.2, 766.0, 3, 54.0)
			euler.set_mood(EulerLivingActor.Mood.HOP_FLEE, t, 1.0)
	elif t < 772.0:
		# 12:46..12:52 (ref 12:49) : Grille inclinée '= f(π)' + e^(iπ) rétrécissant le Cercle Unité !
		bg.bg_grid_alpha = 0.85
		bg.bg_grid_tilt = -0.35
		bg.bg_grid_cell = 54.0
		euler.visible = true
		euler.set_character("e", "iπ", 96)
		euler.position = Vector2(800.0, 480.0)
		euler.set_mood(EulerLivingActor.Mood.HAPPY_CHIRP, t, -1.0)
	elif t < 780.0:
		# QA 12:55 (t=775.0) : Descente haute depuis y~125 (t=775s) jusqu'au-dessus d'Astrolabe (t=779.5s) !
		var desc_u: float = MathTokenActor.ease_in_cubic(MathTokenActor.seg(t, 772.0, 779.5))
		euler.visible = true
		euler.set_character("e", "iπ", 24)
		euler.position = Vector2(635.0, lerpf(104.0, 486.0, desc_u))
		euler.set_mood(EulerLivingActor.Mood.IDLE, t, 1.0)
	elif t < 785.5:
		# 13:00..13:05.5 (ref 13:02) : e^(iπ) à gauche (425, 485), Astrolabe entre dans le Cercle à (845, 445) !
		euler.visible = true
		euler.set_character("e", "iπ", 84)
		euler.position = Vector2(425.0, 485.0)
		euler.set_mood(EulerLivingActor.Mood.TRUCE_NOD, t, 1.0, 0.7)
	elif t < 792.0:
		# QA 13:07 (t=787.0) : Formule Hypersphère 'e^π = Σ' à gauche, Astrolabe salue sur noir pur (ZÉRO cercle à 787s) !
		euler.visible = false
	elif t < 796.0:
		# 13:12..13:16 (ref 13:15) : Orbe blanc incandescent autour d'Astrolabe à droite !
		var orb_inv: float = MathTokenActor.seg(t, 792.0, 795.0)
		if hero.visible:
			hero.evaluate_mocap(t, 1.0, orb_inv)
		euler.visible = false
	elif t < 800.5:
		# 13:16..13:20.5 (ref_797) : Très gros plan sur l'équation e^π -> e^(iπ) = Σ !
		hero.visible = false
		euler.visible = false
	else:
		# 13:20.5..13:28 (ref_803) : Plan large final avec orbe blanc pur autour d'Astrolabe & départ chez elle !
		var vanish_u: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(t, 802.5, 806.5))
		if hero.visible:
			hero.evaluate_mocap(t, 1.0 - vanish_u, 1.0)
		euler.visible = t >= 806.0
		euler.aura_glow = 0.0
		euler.set_character("e", "iπ", 88)
		euler.position = Vector2(lerpf(360.0, 640.0, MathTokenActor.seg(t, 806.0, 808.0)), 485.0)
		euler.set_mood(EulerLivingActor.Mood.IDLE, t, 1.0)


func _eval_act15(t: float, hero: AstrolabeCinemaActor, euler: EulerLivingActor, consts: Array, bg: VoidBackdrop) -> void:
	hero.visible = false
	bg.floor_horizon_ratio = 0.72
	var lt: float = t - 808.0 # 0..34s

	# Apparition & marche lente du Colosse d'ombre 'ℵ' (Aleph) pleine hauteur à gauche (ref 13:48 & 13:55 !)
	if lt >= 10.5 and lt < 29.0:
		var a_in: float = MathTokenActor.seg(lt, 10.5, 13.8)
		var a_out: float = 1.0 - MathTokenActor.seg(lt, 25.5, 29.0)
		bg.aleph_alpha = a_in * a_out
		bg.aleph_progress = MathTokenActor.seg(lt, 10.5, 27.5)

	if lt < 24.5:
		# QA 13:32 (lt=4.0) : e^(iπ) seul au centre (78px, zéro halo) -> retrouvailles φ, δ, ζ -> départ sous ℵ (QA 13:48 = lt=20.0 !)
		var zoom_out: float = MathTokenActor.ease_in_out_cubic(MathTokenActor.seg(lt, 14.5, 20.0))
		var e_sz: int = int(round(lerpf(78.0, 28.0, zoom_out)))
		euler.visible = true
		euler.aura_glow = 0.0
		euler.set_character("e", "iπ", e_sz)
		if lt < 14.5:
			euler.position = Vector2(lerpf(640.0, 665.0, MathTokenActor.seg(lt, 6.0, 10.0)), 485.0)
			euler.chirp_t_hit = 815.0
			euler.set_mood(EulerLivingActor.Mood.IDLE if lt < 6.5 else EulerLivingActor.Mood.HAPPY_CHIRP, t, 1.0)
		else:
			euler.position = MathTokenActor.hop_pos(665.0, 355.0, lerpf(485.0, 626.0, zoom_out), lt, 14.5, 24.0, 7, 22.0)
			euler.set_mood(EulerLivingActor.Mood.HOP_FLEE, t, -1.0)

		if lt >= 6.5:
			var arr_u: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(lt, 6.5, 10.0))
			var specs := [
				["φ", 470.0, 120.0, 185.0, 78, 26],
				["δ", 560.0, 240.0, 265.0, 66, 22],
				["ζ", 815.0, 1180.0, 465.0, 92, 30],
			]
			for i in range(mini(consts.size(), specs.size())):
				var c_act: EulerLivingActor = consts[i]
				var sp: Array = specs[i]
				c_act.visible = true
				c_act.aura_glow = 0.0
				var sz_now: int = int(round(lerpf(float(sp[4]), float(sp[5]), zoom_out)))
				c_act.set_character(str(sp[0]), "", sz_now)
				var gy: float = lerpf(485.0, 626.0, zoom_out)
				if lt < 14.5:
					c_act.position = MathTokenActor.hop_pos(float(sp[2]), float(sp[1]), gy, lt, 6.5 + float(i) * 0.5, 10.0 + float(i) * 0.5, 4, 42.0)
					c_act.set_mood(EulerLivingActor.Mood.HAPPY_CHIRP, t + float(i) * 0.7, 1.0)
				else:
					c_act.position = MathTokenActor.hop_pos(float(sp[1]), float(sp[3]), gy, lt, 14.5, 24.0, 7, 20.0)
					c_act.set_mood(EulerLivingActor.Mood.HOP_FLEE, t + float(i) * 0.5, -1.0)
				c_act.actor_alpha = arr_u
	else:
		# 13:52.5..14:02 : Carton minimaliste 'The + End' (~34px tout blanc) puis fondu doux au noir pur à 842s !
		euler.visible = false
		bg.floor_visibility = (1.0 - MathTokenActor.seg(lt, 30.0, 33.8)) * 0.72


func draw_back(ci: CanvasItem, t: float, ctx: Dictionary) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	if _cur_act == 13:
		if t >= 744.5 and t < 746.5 and hero.visible:
			# Main d'Astrolabe présentant 'x' avant son insertion dans l'exposant de e^(xiπ)
			MathGlyphEngine.draw_glyph(ci, "x", hero.get_front_hand_screen() + Vector2(-8.0, -4.0), 50, Color.WHITE)
	elif _cur_act == 14:
		if t < 759.5:
			# 12:36 : Porte biseautée lumineuse 'L' autour de i e^(iπ) (ref_756) !
			HyperspherePortal.draw_l_corner(ci, Vector2(825.0, 565.0), 265.0, 340.0, 18.0, Color.WHITE, Color(1.0, 1.0, 1.0, 0.28), true)
			MathGlyphEngine.draw_glyph(ci, "i", Vector2(598.0, 492.0), 116, Color.WHITE, true)
		elif t >= 766.0 and t < 772.0:
			# 12:49 : Grille inclinée '= f(π)' !
			MathGlyphEngine.draw_glyph(ci, "= f(π)", Vector2(595.0, 415.0), 106, Color.WHITE, false, Vector2.ONE, -0.35)
		elif t >= 772.0 and t < 780.0:
			# QA 12:55 (t=775.0) : Petit Cercle Unité portant e^(iπ) descendant depuis y~125 + éclats bas-gauche !
			var desc_u: float = MathTokenActor.ease_in_cubic(MathTokenActor.seg(t, 772.0, 779.5))
			var orb_c := Vector2(635.0, lerpf(95.0, 475.0, desc_u))
			HyperspherePortal.draw_hypersphere_orb(ci, orb_c, lerpf(24.0, 48.0, desc_u), 0.05, t, 1.0)
			for k in range(5):
				var yk: float = 596.0 + float(k) * 7.5
				ci.draw_line(Vector2(0.0, yk), Vector2(240.0 - float(k) * 28.0, yk + 3.0), Color(1.0, 1.0, 1.0, 0.55 - float(k) * 0.08), 2.0, true)
		elif t >= 780.0 and t < 785.5:
			# 13:02 : Astrolabe dans le Cercle Unité à (845, 445) r=76 !
			HyperspherePortal.draw_hypersphere_orb(ci, Vector2(845.0, 445.0), 76.0, 0.05, t, 1.0)
		elif t >= 785.5 and t < 792.0:
			# QA 13:07 (t=787.0) : Formule Hypersphère 'e^π = Σ' à gauche sur noir pur, anneaux 3D seulement à 13:10+ !
			var n_lbl: String = "0"
			if t >= 791.0:
				n_lbl = "14"
			elif t >= 789.8:
				n_lbl = "4"
			elif t >= 788.6:
				n_lbl = "2"
			HyperspherePortal.draw_hypersphere_equation(ci, Vector2(495.0, 435.0), 54, n_lbl, false, 1.0, Color.WHITE)
			if t >= 789.5:
				var ring_u: float = MathTokenActor.seg(t, 789.5, 792.0) * 0.25
				HyperspherePortal.draw_hypersphere_orb(ci, Vector2(855.0, 425.0), 86.0, ring_u, t, ring_u * 3.5)
		elif t >= 792.0 and t < 796.0:
			# 13:12..13:16 : Progression orbe lumineux blanc autour d'Astrolabe + 'e^π = Σ' !
			var dim_u: float = MathTokenActor.seg(t, 792.0, 795.5)
			HyperspherePortal.draw_hypersphere_orb(ci, Vector2(855.0, 425.0), 108.0, lerpf(0.25, 0.96, dim_u), t, 1.0)
			HyperspherePortal.draw_hypersphere_equation(ci, Vector2(365.0, 435.0), 50, "70" if t >= 794.0 else "14", false, 1.0, Color.WHITE)
		elif t >= 796.0 and t < 800.5:
			# 13:16..13:20.5 (ref_797) : Très gros plan e^π -> e^(iπ) = Σ !
			var inc_i: bool = t >= 798.8
			HyperspherePortal.draw_hypersphere_equation(ci, Vector2(685.0, 415.0), 132, "∞", inc_i, 1.0, Color.WHITE)
		elif t >= 800.5:
			# 13:20.5..13:28 (ref_803) : Plan large final avec orbe blanc incandescent + 'e^(iπ) = Σ' !
			var orb_a: float = 1.0 - MathTokenActor.seg(t, 804.8, 807.6)
			if orb_a > 0.01:
				HyperspherePortal.draw_hypersphere_orb(ci, Vector2(855.0, 425.0), 108.0, 0.98, t, orb_a)
			if t < 806.0:
				HyperspherePortal.draw_hypersphere_equation(ci, Vector2(365.0, 435.0), 50, "∞", true, 1.0, Color.WHITE)
			else:
				var eq_a: float = 1.0 - MathTokenActor.seg(t, 806.8, 808.0)
				if eq_a > 0.01:
					MathGlyphEngine.draw_glyph(ci, "= −1", Vector2(735.0, 470.0), 96, Color(1.0, 1.0, 1.0, eq_a))
	elif _cur_act == 15:
		var lt: float = t - 808.0
		if lt >= 24.5:
			# Carton minimaliste centré 'The + End' (~34px tout blanc, ref_835) -> noir pur à 842s !
			var fade_in: float = MathTokenActor.ease_out_cubic(MathTokenActor.seg(lt, 25.0, 26.8))
			var fade_out: float = 1.0 - MathTokenActor.ease_in_cubic(MathTokenActor.seg(lt, 31.0, 33.9))
			var a: float = clampf(fade_in * fade_out, 0.0, 1.0)
			if a > 0.004:
				MathGlyphEngine.draw_glyph(ci, "The + End", Vector2(640.0, 360.0), 34, Color(1.0, 1.0, 1.0, a), false)
