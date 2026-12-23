class_name BossAsymptote
extends BossBase

## Boss 6 Optionnel (Nord-Est — Topologie & Chaos) : L'Asymptote (1/x) — 460 PV.
## Fantôme de Möbius à Deux Visages fendu par une lame asymptotique turquoise brûlante,
## jaillissant de failles tourbillonnantes `vfx_portal_vortex.png` !
## FIX #31 Bug #5 : Passe `hero_ref.get_center_global_position()` à `try_parry_incoming()`
## afin que la parade de l'onde répulsive réussisse proprement (`lim → 0 | PARADE!`, 45 dmg + stun 1.45 s) !
## Contres Maths : [−] inverse les branches (`−1/x!`, 82 dmg + stun 2.0 s) ;
## ×i pivote les axes asymptotiques de 90° (`×i ↻ 90°`, 64 dmg + stun 1.55 s) ;
## Contre Skill : frappe en sortie de portail (`MÖBIUS ×1.25`).

var _rot: float = 0.0
var _attack_idx: int = 0
var _repulse_t: float = 0.0
var _branch_sign: float = 1.0
var _axis_rot_t: float = 0.0
var _tele_u: float = 0.0

# Mini-portails de Möbius temporaires pour attaques téléportées
var _portal_active: bool = false
var _mini_in := Vector2.ZERO
var _mini_out := Vector2.ZERO
var _mini_aim := Vector2.LEFT


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "asymptote_guardian"
	boss_name = "L'ASYMPTOTE"
	boss_subtitle = "Fantôme de Möbius"
	max_hp = 460
	radius = 92.0
	target_zoom = 0.56
	hits_all_k_planes = false


func reset_entity() -> void:
	_rot = 0.0
	_attack_idx = 0
	_repulse_t = 0.0
	_branch_sign = 1.0
	_axis_rot_t = 0.0
	_tele_u = 0.0
	_portal_active = false
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_repulse_t = 0.0
	_portal_active = false
	_tele_u = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_portal_active = false
	_tele_u = 0.0
	if new_phase == 2:
		_emit_callout("x → 0± : ±∞", MathField.COL_TOPO, true, Vector2(0.0, -104.0))


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var eff_dmg: int = raw_dmg
	var breach_bonus: bool = false
	if not is_math and is_instance_valid(hero_ref):
		if hero_ref._portal_cd > 0.0 or hero_ref._vec_dash_timer > 0.0:
			eff_dmg = int(round(float(raw_dmg) * 1.25))
			breach_bonus = true
	var dealt := super.take_damage(eff_dmg, from_dir, is_math or breach_bonus, bypass_armor, propagate_link)
	if breach_bonus:
		_emit_callout("MÖBIUS ×1.25", MathField.COL_TOPO, false, Vector2(0.0, -86.0))
		if hub:
			hub.call("spawn_fx_ring", global_position, 18.0, 130.0, MathField.COL_TOPO, 0.34)
	if alive and phase == 1 and get_hp_ratio() <= 0.52:
		_enter_phase(2)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_branch_sign = -_branch_sign
		_portal_active = false
		_tele_u = 0.0
		apply_stun(2.0)
		take_damage(82, dir, true, true)
		_emit_callout("−1/x!", MathField.COL_TOPO, true, Vector2(0.0, -102.0))
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 230.0, MathField.COL_TOPO, 0.46)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged:
		return false
	_axis_rot_t = 1.6
	_portal_active = false
	_tele_u = 0.0
	apply_stun(1.55)
	take_damage(64, Vector2.ZERO, true, true)
	_emit_callout("×i ↻ 90°", COL_CPLX, true, Vector2(0.0, -102.0))
	if hub:
		hub.call("spawn_fx_ring", global_position, 20.0, 210.0, COL_CPLX, 0.42)
	return true


func _step_while_stunned(dt: float) -> void:
	if _repulse_t > 0.0:
		_repulse_t = maxf(0.0, _repulse_t - dt)
	if _axis_rot_t > 0.0:
		_axis_rot_t = maxf(0.0, _axis_rot_t - dt)


func _step_ai(dt: float, _same_k: bool) -> void:
	_rot += dt * (0.95 if phase == 1 else 1.65)
	if _repulse_t > 0.0:
		_repulse_t = maxf(0.0, _repulse_t - dt)
	if _axis_rot_t > 0.0:
		_axis_rot_t = maxf(0.0, _axis_rot_t - dt)

	global_position = arena_center + Vector2(sin(time_acc * 0.9) * 140.0, -64.0 + cos(time_acc * 1.4) * 32.0)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt) or _tick_phase_grace(dt):
		return

	match state:
		"patrol":
			_tele_u = 0.0
			_portal_active = false
			cooldown -= dt
			if cooldown <= 0.0:
				_attack_idx += 1
				var mod3: int = _attack_idx % 3
				if mod3 == 0:
					state = "repulse_tele"
					_begin_telegraph(0.52, false, -3.0)
				elif mod3 == 1:
					var h_pos: Vector2 = hero_ref.get_center_global_position()
					var flank_s: float = -1.0 if h_pos.x >= arena_center.x else 1.0
					_mini_in = global_position + Vector2(flank_s * 96.0, 0.0)
					_mini_out = Vector2(clampf(h_pos.x + flank_s * 240.0, arena_center.x - 360.0, arena_center.x + 360.0), clampf(h_pos.y - 45.0, arena_center.y - 160.0, arena_center.y + 40.0))
					_mini_aim = (h_pos - _mini_out).normalized()
					_portal_active = true
					state = "portal_tele"
					_begin_telegraph(0.52, false, -3.2)
				else:
					_mini_aim = (hero_ref.get_center_global_position() - global_position).normalized()
					state = "hyper_tele"
					_begin_telegraph(0.46, false, -3.2)
		"repulse_tele":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			squash_val = -0.10 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				_repulse_t = 0.55
				squash_vel += 2.0
				var hc: Vector2 = hero_ref.get_center_global_position()
				var diff: Vector2 = hc - global_position
				var dist: float = diff.length()
				if dist < 350.0 and dist > 1.0:
					# FIX #31 Bug #5 : passer la position de l'onde au niveau du héros (`hc`) à try_parry_incoming !
					if hero_ref.try_parry_incoming(hc, 0):
						apply_stun(1.45)
						take_damage(45, -diff.normalized(), true, true)
						_emit_callout("lim → 0 | PARADE!", COL_GOLD, true, Vector2(0.0, -98.0))
						if hub:
							hub.call("spawn_fx_ring", global_position, 180.0, 24.0, COL_GOLD, 0.36)
						return
					elif hero_ref._dash_timer <= 0.0 and hero_ref._vec_dash_timer <= 0.0 and hero_ref._portal_cd <= 0.0:
						hero_ref.velocity += (diff / dist) * 320.0
				if hub:
					hub.call("spawn_fx_ring", global_position, 20.0, 320.0, MathField.COL_TOPO, 0.46)
					hub.call("play_sfx", "portal_whoosh", -2.6)
				state = "patrol"
				cooldown = 1.40 if phase == 2 else 1.72
		"portal_tele":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if _tele_u < 0.40:
				_mini_aim = (hero_ref.get_center_global_position() - _mini_out).normalized()
			if telegraph_t <= 0.0:
				if hub:
					var spd: float = 590.0 if phase == 2 else 530.0
					hub.call("spawn_projectile", _mini_out, _mini_aim.rotated(-0.18) * spd, 0, false, 32.0, 1.05)
					hub.call("spawn_projectile", _mini_out, _mini_aim.rotated(0.18) * spd, 0, false, 32.0, -1.05)
					if phase == 2:
						hub.call("spawn_projectile", _mini_out, _mini_aim * (spd + 40.0), 0, false, 34.0)
					hub.call("spawn_fx_ring", _mini_out, 12.0, 76.0, MathField.COL_TOPO, 0.34)
					hub.call("play_sfx", "portal_whoosh", -2.4)
				_portal_active = false
				state = "patrol"
				cooldown = 1.15 if phase == 2 else 1.48
		"hyper_tele":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if _tele_u < 0.45:
				_mini_aim = (hero_ref.get_center_global_position() - global_position).normalized()
			if telegraph_t <= 0.0:
				if hub:
					hub.call("spawn_projectile", global_position + _mini_aim * 48.0, _mini_aim.rotated(-0.28) * 560.0, 0, false, 32.0, 1.25)
					hub.call("spawn_projectile", global_position + _mini_aim * 48.0, _mini_aim.rotated(0.28) * 560.0, 0, false, 32.0, -1.25)
					hub.call("play_sfx", "fire", -2.8)
				state = "patrol"
				cooldown = 1.12 if phase == 2 else 1.45


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	if _portal_active and _tele_u > 0.0:
		var pc := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.45 + _tele_u * 0.55)
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.40 + _tele_u * 0.60)
		_arc(pts, cols, _mini_in, 26.0, _rot, _rot + TAU, 14, pc)
		_arc(pts, cols, _mini_out, lerpf(18.0, 38.0, _tele_u), -_rot, -_rot + TAU, 16, pc)
		_push_dashed(pts, cols, _mini_in, _mini_out, 14.0, 14.0, Color(pc.r, pc.g, pc.b, 0.36))
		_push_dashed(pts, cols, _mini_out + _mini_aim * 24.0, _mini_out + _mini_aim * (260.0 * _tele_u), 14.0, 10.0, gc, time_acc * 160.0)
	if state == "repulse_tele" and _tele_u > 0.0:
		var ac := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.40 + _tele_u * 0.60)
		_push(pts, cols, Vector2(global_position.x, arena_center.y - 240.0), Vector2(global_position.x, arena_center.y + 110.0), ac)
		_arc(pts, cols, global_position, lerpf(180.0, 52.0, _tele_u), 0.0, TAU, 22, COL_GOLD)


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(MathField.COL_TOPO)
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE
	var look := _get_look_dir_local()

	# 0. Faille tourbillonnante Blender `vfx_portal_vortex.png` derrière le Fantôme de Möbius !
	_draw_optical_aura(Vector2.ZERO, 320.0, Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.42 if phase == 1 else 0.56), _rot * 0.6, TEX_PORTAL_VORTEX)
	if _portal_active and _tele_u > 0.0:
		var rel_out: Vector2 = _mini_out - global_position
		_draw_optical_aura(rel_out, lerpf(64.0, 132.0, _tele_u), Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.55 * _tele_u), -_rot * 1.4, TEX_PORTAL_VORTEX)

	# 1. Deux Visages-Masques jumeaux de Möbius (fendus en deux moitiés symétriques par la lame asymptotique !)
	var ax_a: float = (PI * 0.5 * clampf(_axis_rot_t / 1.6, 0.0, 1.0))
	var ca := cos(ax_a)
	var sa := sin(ax_a)
	var split_gap: float = 12.0 + (10.0 * _tele_u if state == "repulse_tele" else 0.0)

	# Demi-masque droit (+1/x : haut-droit) & demi-masque gauche (-1/x : bas-gauche)
	for si in range(2):
		var sgn: float = 1.0 if si == 0 else -1.0
		var y_bias: float = -sgn * _branch_sign * 22.0
		var m_c := Vector2(sgn * (34.0 + split_gap), y_bias)
		var rm_c := Vector2(m_c.x * ca - m_c.y * sa, m_c.x * sa + m_c.y * ca)
		var v0 := rm_c + Vector2(0.0, -34.0)
		var v1 := rm_c + Vector2(sgn * 34.0, -6.0)
		var v2 := rm_c + Vector2(sgn * 14.0, 38.0)
		var v3 := rm_c + Vector2(-sgn * 16.0, 18.0)
		_draw_filled_quad(v0, v1, v2, v3, COL_OBSIDIAN if si == 0 else COL_OBSIDIAN_WARM)
		var mc: Color = col if si == 0 else COL_AMBER_HOT.lerp(col, 0.45)
		_push_glow_fg(v0, v1, mc, 0.32)
		_push_glow_fg(v1, v2, mc, 0.32)
		_push_glow_fg(v2, v3, gcol, 0.28)
		_push_glow_fg(v3, v0, mc, 0.32)

	# 2. Lame asymptotique verticale brûlante qui coupe le Fantôme en deux (pivote à 90° sous ×i)
	var blade_top := Vector2(138.0 * sa, -138.0 * ca)
	var blade_bot := Vector2(-138.0 * sa, 138.0 * ca)
	var blade_p := Vector2(ca, sa) * 5.0
	_draw_filled_quad(blade_top + blade_p, blade_top - blade_p, blade_bot - blade_p, blade_bot + blade_p, Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.28))
	_push_glow_fg(blade_top, blade_bot, COL_WHITE, 0.42)
	_push_glow_fg(Vector2(-128.0 * ca, -128.0 * sa), Vector2(128.0 * ca, 128.0 * sa), Color(gcol.r, gcol.g, gcol.b, 0.65), 0.22)

	# 3. Double branche hyperbolique 1/x tranchante
	for si in range(2):
		var sgn: float = -1.0 if si == 0 else 1.0
		var prev := Vector2.ZERO
		for i in range(1, 13):
			var u: float = float(i) / 12.0
			var x: float = sgn * lerpf(16.0, 118.0, u)
			var y: float = -sgn * _branch_sign * (2500.0 / maxf(18.0, absf(x)))
			y = clampf(y, -118.0, 118.0)
			var pt := Vector2(x * ca - y * sa, x * sa + y * ca)
			if i > 1:
				_push_glow_fg(prev, pt, col, 0.30)
			prev = pt

	# Foyer central + onde répulsive
	_arc_glow_fg(Vector2.ZERO, 34.0 + sin(_rot) * 4.0, _rot, _rot + 4.4, 18, gcol, 0.28)
	if _repulse_t > 0.0:
		var ru: float = 1.0 - clampf(_repulse_t / 0.55, 0.0, 1.0)
		_arc_glow_fg(Vector2.ZERO, lerpf(32.0, 200.0, ru), 0.0, TAU, 24, MathField.COL_TOPO, 0.34)

	if state == "hyper_tele" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.40 + _tele_u * 0.60)
		_push_dashed(_thin_pts, _thin_col, _mini_aim * 44.0, _mini_aim * 240.0, 14.0, 10.0, tc, time_acc * 160.0)

	# 6 segments d'intégrité diégétiques (zéro barre UI)
	_draw_integrity_ring(60.0, 6, gcol)
	_draw_phase_pulse(102.0)
	_draw_stun_crown(98.0)
	_flush_batch_v3(2.9, 6.4)

	# 4. Deux yeux fantômes asymétriques (un sur chaque demi-visage) + formule 1/x / −1/x
	var e_r := Vector2(36.0 + split_gap, -22.0 * _branch_sign)
	var e_l := Vector2(-(36.0 + split_gap), 22.0 * _branch_sign)
	_draw_avm_eyes(Vector2(e_r.x * ca - e_r.y * sa, e_r.x * sa + e_r.y * ca), 0.0, 6.2, MathField.COL_TOPO, look, 0.40 + _tele_u * 0.60, true)
	_draw_avm_eyes(Vector2(e_l.x * ca - e_l.y * sa, e_l.x * sa + e_l.y * ca), 0.0, 6.2, COL_AMBER_HOT, look, 0.40 + _tele_u * 0.60, true)
	_draw_glyph_centered(Vector2(0.0, -78.0), "1/x" if _branch_sign > 0.0 else "−1/x", 18, COL_GOLD if stun_timer > 0.0 else COL_WHITE)

	_end_draw_xform(use_xform)
