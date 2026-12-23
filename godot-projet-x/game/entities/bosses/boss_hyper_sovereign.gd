class_name BossHyperSovereign
extends BossBase

## Boss Final (Centre Origine — Synthèse & 4D) : L'Hyper-Souverain (e^{iπ} + 1 = 0) — 720 PV.
## Climax Animation vs. Math multi-phases se transformant visuellement à travers tous les Domaines :
## - Phase 1 (100→66 %) : Synthèse 2D — ailes de Balance '=', faux émeraude '∫' et glyphes 'Σ' !
## - Phase 2 (66→33 %)  : Rupture 3D k & ×i — lames-compas polaires 'e^{iπ}' + balayages plein-plan k !
## - Phase 3 (33→0 %)   : Couronne Tesseract 4D complète + jauge `w` + noyau 'X' doré incandescent
##                        appelant la résolution finale `[−]` ou `[=]` -> `X = 0!` !

var _rot: float = 0.0
var _attack_idx: int = 0
var _p1_mode: int = 0 # 0: balance '=', 1: onde analyse '∫', 2: chaîne récurrence 'Σ'
var _tele_u: float = 0.0
var _burst_left: int = 0
var _burst_cd: float = 0.0
var _burst_idx: int = 0
var _sweep_k: int = 0
var _sweep_tele_t: float = 0.0
var _sweep_fire_t: float = 0.0
var _sweep_hit_done: bool = false
var _was_w_locked: bool = false
var _ov := PackedVector2Array()
var _iv := PackedVector2Array()
var _tv := PackedVector2Array()


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "hyper_sovereign"
	boss_name = "L'HYPER-SOUVERAIN"
	boss_subtitle = "L'Équation Totale"
	max_hp = 720
	radius = 118.0
	target_zoom = 0.50
	hits_all_k_planes = false
	_ov.resize(4)
	_iv.resize(4)
	_tv.resize(16)


func reset_entity() -> void:
	_rot = 0.0
	_attack_idx = 0
	_p1_mode = 0
	_tele_u = 0.0
	_burst_left = 0
	_burst_cd = 0.0
	_burst_idx = 0
	uses_w_slice = false
	hits_all_k_planes = false
	current_w = 0.0
	w_locked = false
	_was_w_locked = false
	_sweep_tele_t = 0.0
	_sweep_fire_t = 0.0
	_sweep_hit_done = false
	if _ov.size() != 4:
		_ov.resize(4)
		_iv.resize(4)
	if _tv.size() != 16:
		_tv.resize(16)
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_sweep_tele_t = 0.0
	_sweep_fire_t = 0.0
	_burst_left = 0
	_tele_u = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_sweep_tele_t = 0.0
	_sweep_fire_t = 0.0
	_burst_left = 0
	_tele_u = 0.0
	if new_phase == 2:
		hits_all_k_planes = true
		_emit_callout("e^{iπ} + 1 = 0 | k ∈ ℤ", COL_CPLX, true, Vector2(0.0, -130.0))
	elif new_phase == 3:
		hits_all_k_planes = true
		uses_w_slice = true
		current_w = 0.0
		_emit_callout("X ∈ ℝ⁴ → 0", COL_GOLD, true, Vector2(0.0, -135.0))


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive:
		var r := get_hp_ratio()
		if phase < 2 and r <= 0.66:
			_enter_phase(2)
		if phase < 3 and r <= 0.33:
			uses_w_slice = true
			_enter_phase(3)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if (kind == "minus" or kind == "equal") and phase == 3 and w_locked:
		# Résolution finale monumentale de l'Équation Totale : X = 0 !
		_emit_callout("X = 0!", COL_GOLD, true, Vector2(0.0, -120.0))
		if hub:
			hub.call("spawn_fx_ring", global_position, 24.0, 560.0, COL_GOLD, 0.72)
			hub.call("spawn_fx_ring", global_position, 18.0, 340.0, COL_WHITE, 0.52)
			hub.call("play_sfx", "invert", -1.5)
		take_damage(999, dir, true, true)
		return true
	if kind == "minus" or kind == "equal":
		_sweep_tele_t = 0.0
		_burst_left = 0
		_tele_u = 0.0
		apply_stun(1.50)
		take_damage(72, dir, true, true)
		_emit_callout("e^{iπ} + 1 = 0", COL_GOLD, true, Vector2(0.0, -118.0))
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 220.0, COL_GOLD, 0.45)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged or phase < 2:
		return false
	_sweep_tele_t = 0.0
	_tele_u = 0.0
	apply_stun(1.25)
	take_damage(54, Vector2.ZERO, true, true)
	_emit_callout("i² = −1", COL_CPLX, true, Vector2(0.0, -118.0))
	if hub:
		hub.call("spawn_fx_ring", global_position, 20.0, 210.0, COL_CPLX, 0.40)
	return true


func _step_while_stunned(dt: float) -> void:
	_rot += dt * 0.35


func _step_ai(dt: float, _same_k: bool) -> void:
	_rot += dt * (0.72 + float(phase) * 0.44)
	global_position = arena_center + Vector2(sin(time_acc * 0.65) * 44.0, cos(time_acc * 0.95) * 20.0)
	if phase == 3:
		if not w_locked:
			var s_w: float = sin(time_acc * 0.58)
			current_w = clampf((s_w * 0.75) if absf(s_w) > 0.22 else 0.0, -0.75, 0.75)
			_was_w_locked = false
		elif not _was_w_locked:
			_was_w_locked = true
			_emit_callout("w LOCK! → X = 0", COL_GOLD, true, Vector2(0.0, -125.0))
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt) or _tick_phase_grace(dt):
		return

	if _sweep_tele_t > 0.0:
		_sweep_tele_t = maxf(0.0, _sweep_tele_t - dt)
		if _sweep_tele_t <= 0.0:
			_sweep_fire_t = 0.24
			_sweep_hit_done = false
			squash_vel += 1.8
			if hub:
				hub.call("play_sfx", "fire", -2.0)
		return
	if _sweep_fire_t > 0.0:
		_sweep_fire_t = maxf(0.0, _sweep_fire_t - dt)
		if not _sweep_hit_done and hero_ref.k_plane == _sweep_k and absf(hero_ref.global_position.y - (-60.0)) < 260.0 and hub:
			_sweep_hit_done = true
			hub.call("damage_hero", 1, Vector2(signf(hero_ref.global_position.x - arena_center.x) * 320.0, -220.0), _sweep_k)
		return

	if _burst_left > 0:
		_burst_cd -= dt
		if _burst_cd <= 0.0:
			_burst_left -= 1
			_burst_cd = 0.22
			if hub:
				var d: Vector2 = (hero_ref.get_center_global_position() - global_position).normalized()
				var off_a: float = (float(_burst_idx % 3) - 1.0) * 0.14
				hub.call("spawn_projectile", global_position + d * 68.0, d.rotated(off_a) * 580.0, 0, false, 30.0)
				hub.call("play_sfx", "note_%d" % ((_burst_idx * 2) % 5), -3.0)
			_burst_idx += 1
			if _burst_left <= 0:
				state = "patrol"
				cooldown = 1.32
		return

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				_attack_idx += 1
				if phase >= 2 and _attack_idx % 2 == 0:
					_sweep_k = 0 if ((_attack_idx % 4) == 0) else -1
					_sweep_tele_t = 0.68
					if hub:
						hub.call("play_sfx", "telegraph", -2.8)
					cooldown = 1.25
				else:
					_p1_mode = _attack_idx % 3
					state = "telegraph"
					_begin_telegraph(0.48, false, -3.0)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if telegraph_t <= 0.0:
				squash_vel += 1.6
				_release_synthesis_attack()


func _release_synthesis_attack() -> void:
	if hub == null:
		state = "patrol"
		cooldown = 1.25
		return

	if phase == 1:
		if _p1_mode == 0:
			for si in range(2):
				var sx: float = -1.0 if si == 0 else 1.0
				hub.call("spawn_projectile", Vector2(0.0, -20.0), Vector2(sx * 560.0, 0.0), 0, false, 44.0)
			var to_h: Vector2 = (hero_ref.get_center_global_position() - global_position).normalized()
			hub.call("spawn_projectile", global_position + to_h * 64.0, to_h.rotated(-0.14) * 560.0, 0, false, 32.0)
			hub.call("spawn_projectile", global_position + to_h * 64.0, to_h.rotated(0.14) * 560.0, 0, false, 32.0)
			if geometry_ref:
				geometry_ref.pluck_at(Vector2(0.0, 0.0), 0, 380.0, 160.0)
			hub.call("play_sfx", "fire", -2.6)
			state = "patrol"
			cooldown = 1.38
		elif _p1_mode == 1:
			var base_a: float = (hero_ref.get_center_global_position() - global_position).angle()
			for i in range(-2, 3):
				var d := Vector2.from_angle(base_a + float(i) * 0.22)
				var spd: float = 520.0 + absf(sin(float(i) * 0.9)) * 90.0
				hub.call("spawn_projectile", global_position + d * 68.0, d * spd, 0, false, 32.0)
			hub.call("play_sfx", "fire", -2.8)
			state = "patrol"
			cooldown = 1.35
		else:
			_burst_left = 3
			_burst_cd = 0.02
			_burst_idx = 0
			state = "burst"
	elif phase == 2:
		var to_h2: Vector2 = (hero_ref.get_center_global_position() - global_position).normalized()
		hub.call("spawn_projectile", global_position + to_h2 * 64.0, to_h2.rotated(-0.30) * 540.0, 0, false, 34.0, 1.15)
		hub.call("spawn_projectile", global_position + to_h2 * 64.0, to_h2.rotated(0.30) * 540.0, 0, false, 34.0, -1.15)
		for i in range(6):
			var a: float = _rot + TAU * float(i) / 6.0
			var d := Vector2.from_angle(a)
			hub.call("spawn_projectile", global_position + d * 74.0, d * 540.0, 0, false, 28.0)
		hub.call("play_sfx", "fire", -2.6)
		state = "patrol"
		cooldown = 1.28
	else:
		var to_h3: Vector2 = (hero_ref.get_center_global_position() - global_position).normalized()
		hub.call("spawn_projectile", global_position + to_h3 * 68.0, to_h3.rotated(-0.24) * 560.0, 0, false, 32.0, 1.1)
		hub.call("spawn_projectile", global_position + to_h3 * 68.0, to_h3.rotated(0.24) * 560.0, 0, false, 32.0, -1.1)
		for i in range(8):
			var a: float = _rot + TAU * float(i) / 8.0
			var d := Vector2.from_angle(a)
			hub.call("spawn_projectile", global_position + d * 78.0, d * 560.0, 0, false, 30.0)
		hub.call("play_sfx", "fire", -2.5)
		state = "patrol"
		cooldown = 1.08


func _has_topology_mastery() -> bool:
	if hub == null:
		return false
	var gs_var: Variant = hub.get("game_state")
	if gs_var is GameState:
		return (gs_var as GameState).topology_mastered
	return false


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	if _sweep_tele_t > 0.0 or _sweep_fire_t > 0.0:
		var firing := _sweep_fire_t > 0.0
		var c := COL_AMBER if (_sweep_k == 0) else COL_CPLX
		c.a = 0.96 if firing else (0.38 + 0.44 * sin(time_acc * 24.0))
		for gi in range(7):
			var gy: float = -260.0 + float(gi) * 64.0
			_push(pts, cols, Vector2(arena_center.x - 760.0, gy), Vector2(arena_center.x + 760.0, gy), c)
		var bc := COL_GOLD if firing else c
		for si in range(2):
			var sx: float = -720.0 if si == 0 else 720.0
			_push(pts, cols, Vector2(arena_center.x + sx, -260.0), Vector2(arena_center.x + sx, 125.0), bc)
	if phase == 1 and state == "telegraph" and _p1_mode == 0 and _tele_u > 0.0:
		var wc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.40 + _tele_u * 0.60)
		var span: float = lerpf(48.0, 320.0, _tele_u)
		_push(pts, cols, Vector2(-span, -4.0), Vector2(span, -4.0), wc)


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_AMBER if phase == 1 else (COL_TRI if phase == 2 else COL_CPLX))
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE
	var look := _get_look_dir_local()

	# 0. Auras optiques Blender maîtrisées (évite tout voile blanc sur le cœur 'X' doré !)
	_draw_optical_aura(Vector2.ZERO, 390.0, Color(gcol.r, gcol.g, gcol.b, 0.20 + float(phase) * 0.04), time_acc * 0.14)
	if phase == 3 and w_locked:
		_draw_optical_aura(Vector2.ZERO, 310.0 + sin(time_acc * 7.0) * 20.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.30), -time_acc * 0.35, TEX_ANNIHILATION)

	# 1. Silhouette Souveraine obsidienne-or (manteau impérial + châssis octogonal d'astrolabe)
	_draw_filled_reg_poly(Vector2.ZERO, 92.0, 8, _rot * 0.25, COL_OBSIDIAN)
	_draw_filled_diamond(Vector2.ZERO, 62.0, 68.0, COL_OBSIDIAN_WARM if phase < 3 else Color(0.08, 0.05, 0.16, 0.96))

	# 2. Métamorphose visuelle multi-phases Animation vs. Math !
	if phase == 1:
		# Phase 1 : Ailes-Balances '=' dorées + croissants d'Analyse '∫' ou orbes 'Σ' selon le motif actif
		var wing_y: float = sin(time_acc * 2.2) * 14.0
		for si in range(2):
			var sx: float = -1.0 if si == 0 else 1.0
			var wc: Color = COL_GOLD if _p1_mode == 0 else (COL_ANA if _p1_mode == 1 else MathField.COL_SEQ)
			_draw_filled_tri(Vector2(sx * 72.0, -34.0), Vector2(sx * 168.0, -76.0 + wing_y), Vector2(sx * 144.0, 26.0 - wing_y * 0.5), Color(wc.r, wc.g, wc.b, 0.14))
			_push_glow_fg(Vector2(sx * 72.0, -34.0), Vector2(sx * 168.0, -76.0 + wing_y), wc, 0.32)
			_push_glow_fg(Vector2(sx * 168.0, -76.0 + wing_y), Vector2(sx * 144.0, 26.0 - wing_y * 0.5), gcol, 0.28)
			_push_glow_fg(Vector2(sx * 144.0, 26.0 - wing_y * 0.5), Vector2(sx * 72.0, 28.0), wc, 0.26)
	elif phase == 2:
		# Phase 2 : 4 Lames-Compas polaires 'e^{iπ}' rayonnantes en rotation
		for bi in range(4):
			var ba: float = _rot * 0.9 + float(bi) * PI * 0.5
			var bd := Vector2.from_angle(ba)
			var bp := Vector2(-bd.y, bd.x) * 14.0
			_draw_filled_tri(bd * 86.0 + bp, bd * 86.0 - bp, bd * 176.0, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.20))
			_push_glow_fg(bd * 86.0 + bp, bd * 176.0, COL_TRI, 0.34)
			_push_glow_fg(bd * 86.0 - bp, bd * 176.0, COL_CPLX, 0.34)
	else:
		# Phase 3 : Vraie Couronne Tesseract 4D complète en rotation autour du cœur X !
		var aw: float = time_acc * 0.95 + current_w * 1.4
		var cw := cos(aw)
		var sw := sin(aw)
		for i in range(16):
			var x: float = -1.0 if (i & 1) == 0 else 1.0
			var y: float = -1.0 if (i & 2) == 0 else 1.0
			var z: float = -1.0 if (i & 4) == 0 else 1.0
			var w: float = -1.0 if (i & 8) == 0 else 1.0
			var nx: float = x * cw - w * sw
			var nw: float = x * sw + w * cw
			var k4: float = 2.2 / (3.0 - nw)
			_tv[i] = Vector2((nx + z * 0.28) * k4 * 96.0, (y - z * 0.22) * k4 * 96.0)
		for i in range(16):
			for bit in range(4):
				var j: int = i | (1 << bit)
				if j != i:
					if bit == 3:
						_push_glow_fg(_tv[i], _tv[j], COL_GOLD if w_locked else COL_CPLX, 0.30)
					else:
						_push(_thin_pts, _thin_col, _tv[i], _tv[j], Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.45))

	# 3. Double cadre Astrolabe monumental rotatif
	var r_out: float = 98.0
	var r_in: float = 54.0 + sin(time_acc * 2.5) * 7.0
	for i in range(4):
		_ov[i] = Vector2.from_angle(_rot + float(i) * PI * 0.5) * r_out
		_iv[i] = Vector2.from_angle(-_rot * 1.15 + float(i) * PI * 0.5 + 0.3) * r_in
	for i in range(4):
		_push_glow_fg(_ov[i], _ov[(i + 1) % 4], COL_WHITE if phase == 3 else col, 0.32)
		_push_glow_fg(_iv[i], _iv[(i + 1) % 4], gcol, 0.30)
		_push(_thin_pts, _thin_col, _ov[i], _iv[i], col)

	# Anneaux concentriques souverains + 6e anneau turquoise d'harmonie si Topologie maîtrisée (100 %)
	_arc_glow_fg(Vector2.ZERO, 130.0, _rot * 0.5, _rot * 0.5 + 2.4, 18, gcol, 0.32)
	_arc_glow_fg(Vector2.ZERO, 130.0, _rot * 0.5 + PI, _rot * 0.5 + PI + 2.4, 18, gcol, 0.32)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 152.0, -_rot * 0.4, -_rot * 0.4 + TAU, 32, Color(col.r, col.g, col.b, 0.48))
	if _has_topology_mastery():
		var tc := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.85)
		_arc_glow_fg(Vector2.ZERO, 162.0, _rot * 0.35, _rot * 0.35 + 2.6, 18, tc, 0.28)
		_arc_glow_fg(Vector2.ZERO, 162.0, _rot * 0.35 + PI, _rot * 0.35 + PI + 2.6, 18, tc, 0.28)

	if state == "telegraph" and _tele_u > 0.0:
		var tc_col: Color = COL_GOLD if (phase == 1 and _p1_mode == 0) else (COL_ANA if (phase == 1 and _p1_mode == 1) else COL_AMBER_HOT)
		_arc_glow_fg(Vector2.ZERO, lerpf(122.0, 62.0, _tele_u), 0.0, TAU, 22, Color(tc_col.r, tc_col.g, tc_col.b, 0.42 + _tele_u * 0.58), 0.32)

	if phase == 3 and w_locked:
		_arc_glow_fg(Vector2.ZERO, 174.0, 0.0, TAU, 32, COL_GOLD, 0.42)
		_arc(_thin_pts, _thin_col, Vector2.ZERO, 194.0, 0.0, TAU, 32, COL_WHITE)

	# 9 segments d'intégrité diégétiques de l'Astrolabe Souverain (zéro barre UI)
	_draw_integrity_ring(112.0, 9, gcol)
	_draw_phase_pulse(136.0)
	_draw_stun_crown(148.0)
	_flush_batch_v3(3.1, 7.0)

	# 4. Œil Souverain couronné + Cœur `X` doré incandescent + formule de phase & cadran `w` Phase 3 !
	var angry: float = 0.85 if (_sweep_tele_t > 0.0 or state == "telegraph") else 0.35
	_draw_avm_eyes(Vector2(0.0, -48.0), 0.0, 11.5, COL_GOLD if phase == 3 else col, look, angry, true)
	var x_col: Color = COL_WHITE if (phase == 3 and w_locked) else COL_GOLD
	_draw_glyph_centered(Vector2(0.0, 2.0), "X", 44, x_col)
	if phase == 1:
		var m_lbl: String = "=" if _p1_mode == 0 else ("∫" if _p1_mode == 1 else "Σ")
		_draw_glyph_centered(Vector2(-124.0, -18.0), m_lbl, 24, COL_GOLD)
		_draw_glyph_centered(Vector2(124.0, -18.0), m_lbl, 24, COL_GOLD)
		_draw_glyph_centered(Vector2(0.0, 48.0), "e^{iπ} + 1 = 0", 14, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.88))
	elif phase == 2:
		_draw_glyph_centered(Vector2(0.0, 48.0), "e^{iπ} · k", 15, COL_TRI)
	else:
		_draw_w_alignment_bar(Vector2(0.0, 56.0), 56.0, _last_hero_w)
		if w_locked:
			_draw_glyph_centered(Vector2(0.0, -108.0), "X − X = 0  [− / =]", 16, COL_GOLD)

	_end_draw_xform(use_xform)
