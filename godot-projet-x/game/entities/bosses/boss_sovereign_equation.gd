class_name AtlasBossSovereignEquation
extends BossBase

## Boss 1 (Ouest — Algèbre) : L'Équation Souveraine (ax + b = c) — 440 PV.
## Titan-Balance or & obsidienne : torse monumental '=' avec Œil-Juge couronné, deux bras articulés
## maniant un Marteau '+' enflammé et une Lame '−' qui frappent physiquement l'axe-corde élastique.
## Phase 1 (100→55 %) : Équilibre (frapper un côté penche la balance + onde physique sautable sur l'axe).
## Phase 2 (55→0 %)   : Transposition (le Marteau '+' et la Lame '−' bondissent par-dessus '=' !).
## Stun spectaculaire : le Titan s'effondre en pont doré horizontal `0 = 0` !
## Contres Maths : [−] déséquilibre massivement (`a − a = 0!`, 75 dmg + stun 2.2 s) ;
## [=] verrouille l'équation (`0 = 0`, 68 dmg + stun 1.65 s) ; ×i inverse le fléau (36 dmg + stun 0.95 s).

const SPREAD_EVEN := [-0.15, 0.0, 0.15]
const SPREAD_POS := [-0.24, -0.09, 0.0, 0.13]
const SPREAD_NEG := [-0.13, 0.0, 0.09, 0.24]

var _tilt: float = 0.0
var _target_tilt: float = 0.0
var _swapped: bool = false
var _transpose_t: float = 0.0
var _isolated_t: float = 0.0
var _collapse_y: float = 0.0
var _attack_idx: int = 0
var _tele_side: int = 1
var _tele_u: float = 0.0
var _slam_t: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "sovereign_equation"
	boss_name = "L'ÉQUATION SOUVERAINE"
	boss_subtitle = "Gardien de l'Équilibre"
	max_hp = 440
	radius = 122.0
	target_zoom = 0.62
	hits_all_k_planes = false


func reset_entity() -> void:
	_tilt = 0.0
	_target_tilt = 0.0
	_swapped = false
	_transpose_t = 0.0
	_isolated_t = 0.0
	_collapse_y = 0.0
	_attack_idx = 0
	_tele_side = 1
	_tele_u = 0.0
	_slam_t = 0.0
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_transpose_t = 0.0
	_isolated_t = 0.0
	_tele_u = 0.0
	_slam_t = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_transpose_t = 0.0
	_tele_u = 0.0
	if new_phase == 2:
		_target_tilt = 0.0
		_emit_callout("TRANSPOSITION!", COL_AMBER_HOT, true, Vector2(0.0, -110.0))
		if geometry_ref:
			geometry_ref.pluck_at(Vector2(arena_center.x, -40.0), 0, 440.0, 180.0)


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	if from_dir.x != 0.0 and _isolated_t <= 0.0:
		_target_tilt = clampf(_target_tilt + signf(from_dir.x) * 0.24, -0.46, 0.46)
	var eff_dmg: int = raw_dmg
	if _isolated_t > 0.0 and not is_math:
		eff_dmg = int(round(float(raw_dmg) * 1.25))
	var dealt := super.take_damage(eff_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive and phase == 1 and get_hp_ratio() <= 0.55:
		_enter_phase(2)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_target_tilt = 0.48 if _target_tilt <= 0.0 else -0.48
		_transpose_t = 0.0
		_tele_u = 0.0
		apply_stun(2.2)
		take_damage(75, dir, true, true)
		_emit_callout("a − a = 0!", COL_GOLD, true, Vector2(0.0, -108.0))
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 195.0, COL_GOLD, 0.48)
		return true
	if kind == "equal":
		_isolated_t = 2.6
		_transpose_t = 0.0
		_tele_u = 0.0
		_target_tilt = 0.0
		apply_stun(1.65)
		take_damage(68, dir, true, true)
		_emit_callout("0 = 0", COL_GOLD, true, Vector2(0.0, -108.0))
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 210.0, COL_GOLD, 0.46)
			hub.call("spawn_fx_ring", global_position + _get_term_pos(true), 12.0, 86.0, COL_WHITE, 0.36)
			hub.call("spawn_fx_ring", global_position + _get_term_pos(false), 12.0, 86.0, COL_WHITE, 0.36)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged:
		return false
	_target_tilt = -_target_tilt
	_tele_u = 0.0
	apply_stun(0.95)
	take_damage(36, Vector2.ZERO, true, true)
	_emit_callout("×i ↻ 90°", COL_CPLX, false, Vector2(0.0, -100.0))
	if hub:
		hub.call("spawn_fx_ring", global_position, 18.0, 145.0, COL_CPLX, 0.38)
	return true


func _step_while_stunned(dt: float) -> void:
	if _isolated_t > 0.0:
		_isolated_t = maxf(0.0, _isolated_t - dt)
	if _slam_t > 0.0:
		_slam_t = maxf(0.0, _slam_t - dt)
	_collapse_y = lerpf(_collapse_y, 62.0, 1.0 - exp(-9.0 * dt))
	_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-8.0 * dt))
	global_position = arena_center + Vector2(0.0, _collapse_y)


func _step_ai(dt: float, _same_k: bool) -> void:
	if _isolated_t > 0.0:
		_isolated_t = maxf(0.0, _isolated_t - dt)
	if _slam_t > 0.0:
		_slam_t = maxf(0.0, _slam_t - dt)
	_collapse_y = lerpf(_collapse_y, 0.0, 1.0 - exp(-6.5 * dt))
	_tilt = lerpf(_tilt, _target_tilt, 1.0 - exp(-5.0 * dt))
	_target_tilt = move_toward(_target_tilt, 0.0, 0.08 * dt)
	if _transpose_t > 0.0:
		_transpose_t = maxf(0.0, _transpose_t - dt)
	global_position = arena_center + Vector2(sin(time_acc * 0.7) * 28.0, cos(time_acc * 1.1) * 14.0 + _collapse_y)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt) or _tick_phase_grace(dt):
		return

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				_attack_idx += 1
				if phase == 2 and _attack_idx % 2 == 0:
					state = "transpose"
					_transpose_t = 0.72
					_swapped = not _swapped
					_begin_telegraph(0.72, false, -3.2)
				else:
					state = "telegraph"
					_tele_side = -1 if _tilt > 0.0 else 1
					_begin_telegraph(0.50, false, -3.5)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			windup_off = Vector2(float(-_tele_side) * 8.0 * sin(_tele_u * PI), -10.0 * sin(_tele_u * PI))
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				_slam_t = 0.28
				squash_vel += 1.6
				if hub:
					var origin := global_position + Vector2(float(_tele_side) * 162.0, sin(_tilt) * float(_tele_side) * 90.0)
					var to_h: Vector2 = (hero_ref.get_center_global_position() - origin).normalized()
					var spreads: Array = SPREAD_EVEN
					if absf(_tilt) > 0.14:
						spreads = SPREAD_POS if _tilt > 0.0 else SPREAD_NEG
					var spd: float = 640.0 if phase == 2 else 540.0
					for i in range(spreads.size()):
						var d := to_h.rotated(float(spreads[i]))
						hub.call("spawn_projectile", origin, d * spd, 0, false, 30.0)
					var shock_dir: float = signf(hero_ref.global_position.x - arena_center.x)
					if shock_dir == 0.0:
						shock_dir = 1.0
					hub.call("spawn_projectile", Vector2(arena_center.x + float(_tele_side) * 150.0, -56.0), Vector2(shock_dir * 510.0, 0.0), 0, false, 44.0)
					if geometry_ref:
						geometry_ref.pluck_at(Vector2(arena_center.x + float(_tele_side) * 180.0, -40.0), 0, 380.0, 120.0)
					hub.call("play_sfx", "fire", -2.8)
				state = "patrol"
				cooldown = 1.08 if phase == 2 else 1.45
		"transpose":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if telegraph_t <= 0.0:
				_slam_t = 0.30
				squash_vel += 1.8
				if hub:
					for si in range(2):
						var sx: float = -1.0 if si == 0 else 1.0
						hub.call("spawn_projectile", Vector2(arena_center.x, -58.0), Vector2(sx * 590.0, 0.0), 0, false, 42.0)
					if geometry_ref:
						geometry_ref.pluck_at(Vector2(arena_center.x, -40.0), 0, 440.0, 150.0)
					hub.call("play_sfx", "fire", -2.4)
				state = "patrol"
				cooldown = 1.25


func _get_term_pos(is_left_orig: bool) -> Vector2:
	var s: float = (-1.0 if is_left_orig else 1.0) * (-1.0 if _swapped else 1.0)
	var arc_y: float = 0.0
	if _transpose_t > 0.0:
		var u: float = 1.0 - clampf(_transpose_t / 0.72, 0.0, 1.0)
		s = lerpf(-s, s, u)
		arc_y = -sin(u * PI) * (120.0 if is_left_orig else -96.0)
	var slam_y: float = 0.0
	if state == "telegraph" and signf(s) == float(_tele_side):
		slam_y = -34.0 * sin(_tele_u * PI)
	elif _slam_t > 0.0 and signf(s) == float(_tele_side):
		slam_y = 44.0 * (_slam_t / 0.28)
	return Vector2(s * 165.0, sin(_tilt) * s * 92.0 + arc_y + slam_y)


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	if (state == "telegraph" or state == "transpose") and _tele_u > 0.0:
		var wc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		var base_x: float = arena_center.x if state == "transpose" else (arena_center.x + float(_tele_side) * 150.0)
		var span: float = lerpf(40.0, 260.0, _tele_u)
		_push(pts, cols, Vector2(base_x - span, -43.0), Vector2(base_x + span, -43.0), wc)
		_push(pts, cols, Vector2(base_x, -82.0), Vector2(base_x, -43.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, wc.a))
	if stun_timer > 0.0:
		var bc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, clampf(stun_timer, 0.28, 0.94))
		var y_b: float = global_position.y
		_push(pts, cols, Vector2(global_position.x - 118.0, y_b - 16.0), Vector2(global_position.x - 118.0, y_b + 16.0), bc)
		_push(pts, cols, Vector2(global_position.x + 118.0, y_b - 16.0), Vector2(global_position.x + 118.0, y_b + 16.0), bc)


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_AMBER)
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE
	var look := _get_look_dir_local()

	# 0. Aura optique Blender or-ambre derrière le Titan-Balance
	var aura_a: float = 0.28 if phase == 1 else 0.42
	_draw_optical_aura(Vector2.ZERO, 330.0, Color(gcol.r, gcol.g, gcol.b, aura_a), time_acc * 0.16)

	# 1. Silhouette monumentale du Titan-Balance (torse blindé obsidienne + tête-couronne de juge)
	var dir := Vector2(cos(_tilt), sin(_tilt))
	var nrm := Vector2(-dir.y, dir.x)
	# Pilier-torse obsidienne trapézoïdal + épaulières de balance
	_draw_filled_quad(
		Vector2(-48.0, -56.0), Vector2(48.0, -56.0),
		Vector2(34.0, 56.0), Vector2(-34.0, 56.0),
		COL_OBSIDIAN_WARM
	)
	_push_glow_fg(Vector2(-48.0, -56.0), Vector2(48.0, -56.0), gcol, 0.30)
	_push_glow_fg(Vector2(48.0, -56.0), Vector2(34.0, 56.0), col, 0.28)
	_push_glow_fg(Vector2(34.0, 56.0), Vector2(-34.0, 56.0), gcol, 0.28)
	_push_glow_fg(Vector2(-34.0, 56.0), Vector2(-48.0, -56.0), col, 0.28)

	# Tête-Couronne de Juge Algébrique au sommet du pilier
	var head_c := Vector2(0.0, -86.0 + (18.0 if stun_timer > 0.0 else 0.0))
	_draw_filled_diamond(head_c, 34.0, 28.0, COL_OBSIDIAN)
	_push_diamond_glow(head_c, 34.0, 28.0, gcol, 0.32)
	# Diadème tranchant à 3 pointes
	_push_glow_fg(head_c + Vector2(-26.0, -18.0), head_c + Vector2(-14.0, -38.0), gcol, 0.28)
	_push_glow_fg(head_c + Vector2(-14.0, -38.0), head_c + Vector2(0.0, -26.0), gcol, 0.28)
	_push_glow_fg(head_c + Vector2(0.0, -26.0), head_c + Vector2(14.0, -38.0), gcol, 0.28)
	_push_glow_fg(head_c + Vector2(14.0, -38.0), head_c + Vector2(26.0, -18.0), gcol, 0.28)

	# 2. Barre monumentale '=' dorée inclinable (fléau d'épaules, s'effondre en pont doré `0 = 0` si stun)
	var bar_hw: float = 116.0 if stun_timer > 0.0 else 104.0
	_draw_filled_quad(-dir * bar_hw - nrm * 15.0, dir * bar_hw - nrm * 15.0, dir * bar_hw - nrm * 6.0, -dir * bar_hw - nrm * 6.0, Color(gcol.r, gcol.g, gcol.b, 0.24))
	_draw_filled_quad(-dir * bar_hw + nrm * 6.0, dir * bar_hw + nrm * 6.0, dir * bar_hw + nrm * 15.0, -dir * bar_hw + nrm * 15.0, Color(gcol.r, gcol.g, gcol.b, 0.24))
	_push_glow_fg(-dir * bar_hw - nrm * 11.0, dir * bar_hw - nrm * 11.0, gcol, 0.38)
	_push_glow_fg(-dir * bar_hw + nrm * 11.0, dir * bar_hw + nrm * 11.0, gcol, 0.38)

	# Arcs de transposition Phase 2
	if _transpose_t > 0.0 or phase == 2:
		var ta: float = 0.85 if _transpose_t > 0.0 else 0.24
		for arc_i in range(2):
			var ry: float = 120.0 if arc_i == 0 else 96.0
			var a0: float = (-PI + 0.15) if arc_i == 0 else 0.15
			var a1: float = -0.15 if arc_i == 0 else (PI - 0.15)
			var base_ac: Color = gcol if arc_i == 0 else col
			var ac := Color(base_ac.r, base_ac.g, base_ac.b, ta)
			var prev := Vector2(cos(a0) * 165.0, sin(a0) * ry)
			for i in range(1, 17):
				var aa: float = lerpf(a0, a1, float(i) / 16.0)
				var cur := Vector2(cos(aa) * 165.0, sin(aa) * ry)
				_push(_thin_pts, _thin_col, prev, cur, ac)
				prev = cur

	# 3. Deux bras articulés + plateaux-armes : Marteau '+' enflammé & Lame '−' tranchante !
	var p_left := _get_term_pos(true)
	var p_right := _get_term_pos(false)
	for ti in range(2):
		var p: Vector2 = p_left if ti == 0 else p_right
		var is_p: bool = (not _swapped) if ti == 0 else _swapped
		var shoulder: Vector2 = (-dir if p.x < 0.0 else dir) * 96.0 + Vector2(0.0, -18.0)
		var elbow: Vector2 = (shoulder + p) * 0.5 + Vector2(0.0, -26.0)
		var tc: Color = COL_SLATE if stun_timer > 0.0 else (COL_AMBER_HOT if is_p else col)
		# Bras géométrique articulé épaule -> coude -> poignet
		_push_glow_fg(shoulder, elbow, gcol, 0.24)
		_push_glow_fg(elbow, p, tc, 0.28)
		draw_circle(elbow, 6.5, COL_OBSIDIAN)
		_arc(_fg_pts, _fg_col, elbow, 6.5, 0.0, TAU, 8, gcol)

		# Arme-Plateau : Marteau '+' massif ou Lame-Épée '−' acérée
		if is_p:
			# Marteau '+' en croix obsidienne bordée feu-or
			_draw_filled_quad(p + Vector2(-30.0, -14.0), p + Vector2(30.0, -14.0), p + Vector2(30.0, 14.0), p + Vector2(-30.0, 14.0), COL_OBSIDIAN_WARM)
			_draw_filled_quad(p + Vector2(-14.0, -34.0), p + Vector2(14.0, -34.0), p + Vector2(14.0, 34.0), p + Vector2(-14.0, 34.0), COL_OBSIDIAN_WARM)
			_push_glow_fg(p + Vector2(-30.0, -14.0), p + Vector2(30.0, -14.0), tc, 0.30)
			_push_glow_fg(p + Vector2(-30.0, 14.0), p + Vector2(30.0, 14.0), tc, 0.30)
			_push_glow_fg(p + Vector2(-14.0, -34.0), p + Vector2(-14.0, 34.0), tc, 0.30)
			_push_glow_fg(p + Vector2(14.0, -34.0), p + Vector2(14.0, 34.0), tc, 0.30)
			_push_glow_fg(p + Vector2(-16.0, 0.0), p + Vector2(16.0, 0.0), COL_WHITE, 0.32)
			_push_glow_fg(p + Vector2(0.0, -18.0), p + Vector2(0.0, 18.0), COL_WHITE, 0.32)
		else:
			# Grande Lame horizontale '−' profilée
			_draw_filled_diamond(p, 46.0, 18.0, COL_OBSIDIAN_WARM)
			_push_diamond_glow(p, 46.0, 18.0, tc, 0.34)
			_push_glow_fg(p + Vector2(-24.0, 0.0), p + Vector2(24.0, 0.0), COL_WHITE, 0.34)
		if _isolated_t > 0.0:
			_arc_glow_fg(p, 48.0, 0.0, TAU, 16, COL_GOLD, 0.28)

	if state == "telegraph" and _tele_u > 0.0:
		var o := Vector2(float(_tele_side) * 165.0, sin(_tilt) * float(_tele_side) * 90.0)
		_arc_glow_fg(o, lerpf(72.0, 26.0, _tele_u), 0.0, TAU, 16, COL_AMBER_HOT, 0.34)

	# 6 segments d'intégrité diégétiques (zéro barre UI)
	_draw_integrity_ring(68.0, 6, gcol)
	_draw_phase_pulse(102.0)
	_draw_stun_crown(98.0)
	_flush_batch_v3(3.0, 6.8)

	# 4. Œil-Juge perçant + équation gravée / `0 = 0` en stun !
	_draw_avm_eyes(head_c + Vector2(0.0, 2.0), 0.0, 10.5, COL_GOLD if phase == 1 else COL_AMBER_HOT, look, 0.35 + _tele_u * 0.65, true)
	if stun_timer > 0.0:
		_draw_glyph_centered(Vector2(0.0, 42.0), "0 = 0", 20, COL_GOLD)
	else:
		_draw_glyph_centered(Vector2(0.0, 42.0), "ax + b = c", 13, Color(gcol.r, gcol.g, gcol.b, 0.85))

	_end_draw_xform(use_xform)
