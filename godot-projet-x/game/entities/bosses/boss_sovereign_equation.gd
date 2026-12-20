class_name AtlasBossSovereignEquation
extends BossBase

## Boss 1 (Ouest — Algèbre) : L'Équation Souveraine (440 PV).
## Deux membres symétriques (+ gauche, − droite) articulés autour d'un monumental '=' horizontal doré.
## Phase 1 (100→55 %) : Équilibre (frapper un côté penche la balance '=' + onde physique sautable sur l'axe-corde).
## Phase 2 (55→0 %)   : Transposition (arcs lumineux '+'/'−' sautant par-dessus '=' + double onde d'axe).
## Stun spectaculaire : la barre '=' s'effondre temporairement à l'horizontale en pont vulnérable !
## Contres Maths : [−] déséquilibre massivement '=' (75 dmg + stun 2.2 s) ;
## [=] isole et verrouille l'équation (68 dmg + stun 1.65 s) ; ×i perturbe l'équilibre (36 dmg + stun 0.9 s).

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


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "sovereign_equation"
	boss_name = "L'ÉQUATION SOUVERAINE"
	boss_subtitle = "Gardien de l'Équilibre"
	max_hp = 440
	radius = 120.0
	target_zoom = 0.62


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
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_transpose_t = 0.0
	_isolated_t = 0.0
	_tele_u = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_transpose_t = 0.0
	_tele_u = 0.0
	if new_phase == 2:
		_target_tilt = 0.0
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
	if hub:
		hub.call("spawn_fx_ring", global_position, 18.0, 145.0, COL_CPLX, 0.38)
	return true


func _step_while_stunned(dt: float) -> void:
	if _isolated_t > 0.0:
		_isolated_t = maxf(0.0, _isolated_t - dt)
	# La barre '=' s'effondre temporairement en pont horizontal lumineux au-dessus de l'axe
	_collapse_y = lerpf(_collapse_y, 62.0, 1.0 - exp(-9.0 * dt))
	_tilt = lerpf(_tilt, 0.0, 1.0 - exp(-8.0 * dt))
	global_position = arena_center + Vector2(0.0, _collapse_y)


func _step_ai(dt: float, _same_k: bool) -> void:
	if _isolated_t > 0.0:
		_isolated_t = maxf(0.0, _isolated_t - dt)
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
			windup_off = Vector2(float(-_tele_side) * 8.0 * sin(_tele_u * PI), -8.0 * sin(_tele_u * PI))
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				squash_vel += 1.6
				if hub:
					var origin := global_position + Vector2(float(_tele_side) * 155.0, sin(_tilt) * float(_tele_side) * 90.0)
					var to_h: Vector2 = (hero_ref.get_center_global_position() - origin).normalized()
					var spreads: Array = SPREAD_EVEN
					if absf(_tilt) > 0.14:
						spreads = SPREAD_POS if _tilt > 0.0 else SPREAD_NEG
					var spd: float = 640.0 if phase == 2 else 540.0
					for i in range(spreads.size()):
						var d := to_h.rotated(float(spreads[i]))
						hub.call("spawn_projectile", origin, d * spd, 0, false, 30.0)
					# Onde physique sautable propagée sur l'axe-corde (y = -56, 16 px au-dessus de l'axe y = -40)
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
		arc_y = -sin(u * PI) * (112.0 if is_left_orig else -90.0)
	return Vector2(s * 155.0, sin(_tilt) * s * 95.0 + arc_y)


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	# Télégraphe d'onde sautable sur l'axe-corde (y = -40) avant claquement / transposition
	if (state == "telegraph" or state == "transpose") and _tele_u > 0.0:
		var wc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.30 + _tele_u * 0.65)
		var base_x: float = arena_center.x if state == "transpose" else (arena_center.x + float(_tele_side) * 150.0)
		var span: float = lerpf(40.0, 260.0, _tele_u)
		_push(pts, cols, Vector2(base_x - span, -43.0), Vector2(base_x + span, -43.0), wc)
		_push(pts, cols, Vector2(base_x, -76.0), Vector2(base_x, -43.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, wc.a))
	# Surbrillance du pont '=' effondré pendant le stun
	if stun_timer > 0.0:
		var bc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, clampf(stun_timer, 0.25, 0.90))
		var y_b: float = global_position.y
		_push(pts, cols, Vector2(global_position.x - 108.0, y_b - 14.0), Vector2(global_position.x - 108.0, y_b + 14.0), bc)
		_push(pts, cols, Vector2(global_position.x + 108.0, y_b - 14.0), Vector2(global_position.x + 108.0, y_b + 14.0), bc)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE

	# Barre monumentale '=' dorée inclinable (s'aplatit en pont doré quand étourdi)
	var dir := Vector2(cos(_tilt), sin(_tilt))
	var nrm := Vector2(-dir.y, dir.x)
	var bar_hw: float = 104.0 if stun_timer > 0.0 else 96.0
	_push(_fg_pts, _fg_col, -dir * bar_hw - nrm * 11.0, dir * bar_hw - nrm * 11.0, gcol)
	_push(_fg_pts, _fg_col, -dir * bar_hw + nrm * 11.0, dir * bar_hw + nrm * 11.0, gcol)
	_push(_thin_pts, _thin_col, -dir * 155.0, dir * 155.0, Color(gcol.r, gcol.g, gcol.b, 0.36))

	# Arcs de transposition visibles en Phase 2 quand '+' et '−' sautent par-dessus '='
	if _transpose_t > 0.0 or phase == 2:
		var ta: float = 0.78 if _transpose_t > 0.0 else 0.18
		for arc_i in range(2):
			var ry: float = 112.0 if arc_i == 0 else 90.0
			var a0: float = (-PI + 0.15) if arc_i == 0 else 0.15
			var a1: float = -0.15 if arc_i == 0 else (PI - 0.15)
			var base_ac: Color = gcol if arc_i == 0 else col
			var ac := Color(base_ac.r, base_ac.g, base_ac.b, ta)
			var prev := Vector2(cos(a0) * 155.0, sin(a0) * ry)
			for i in range(1, 17):
				var aa: float = lerpf(a0, a1, float(i) / 16.0)
				var cur := Vector2(cos(aa) * 155.0, sin(aa) * ry)
				_push(_thin_pts, _thin_col, prev, cur, ac)
				prev = cur

	# Membres '+' et '−' (glyphes toujours droits à l'endroit !)
	var p_left := _get_term_pos(true)
	var p_right := _get_term_pos(false)
	for ti in range(2):
		var p: Vector2 = p_left if ti == 0 else p_right
		var is_p: bool = (not _swapped) if ti == 0 else _swapped
		var tc: Color = COL_SLATE if stun_timer > 0.0 else col
		_push_diamond(_fg_pts, _fg_col, p, 28.0, 34.0, tc)
		_push(_fg_pts, _fg_col, p + Vector2(-12.0, 0.0), p + Vector2(12.0, 0.0), COL_WHITE)
		if is_p:
			_push(_fg_pts, _fg_col, p + Vector2(0.0, -12.0), p + Vector2(0.0, 12.0), COL_WHITE)
		if _isolated_t > 0.0:
			_arc(_thin_pts, _thin_col, p, 42.0, 0.0, TAU, 14, COL_GOLD)

	if state == "telegraph" and _tele_u > 0.0:
		var o := Vector2(float(_tele_side) * 155.0, sin(_tilt) * float(_tele_side) * 90.0)
		_arc(_fg_pts, _fg_col, o, lerpf(64.0, 24.0, _tele_u), 0.0, TAU, 16, COL_AMBER_HOT)

	# 6 segments d'intégrité diégétiques autour du centre '=' (zéro barre UI)
	_draw_integrity_ring(62.0, 6, gcol)
	_draw_phase_pulse(94.0)
	_draw_stun_crown(84.0)
	_flush_batch(2.25)
