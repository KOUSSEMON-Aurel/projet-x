class_name BossAsymptote
extends BossBase

## Boss 6 Optionnel (Nord-Est — Topologie & Chaos) : L'Asymptote (460 PV).
## Deux branches hyperboliques 1/x tranchantes séparées par un axe asymptotique vertical turquoise-ambre.
## Boucle unique : téléporte ses attaques à travers des mini-portails de Möbius autour de l'arène
## et crée une barrière asymptotique télégraphiée (franchissable via Esquive, Vecteur v, Portails, ou Parade sèche !).
## Contres Maths : [−] inverse les branches 1/x -> -1/x (82 dmg + stun 2.0 s) ;
## ×i pivote les axes asymptotiques de 90° (64 dmg + stun 1.55 s) ;
## Contre Skill : frapper après traversée d'un portail de l'arène (×1.25) ou parer la barrière (45 dmg + stun 1.45 s).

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
	boss_subtitle = "Gardien Optionnel de Möbius"
	max_hp = 460
	radius = 88.0
	target_zoom = 0.56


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


func _on_phase_entered(_new_phase: int) -> void:
	_portal_active = false
	_tele_u = 0.0


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var eff_dmg: int = raw_dmg
	var breach_bonus: bool = false
	if not is_math and is_instance_valid(hero_ref):
		if hero_ref._portal_cd > 0.0 or hero_ref._vec_dash_timer > 0.0:
			eff_dmg = int(round(float(raw_dmg) * 1.25))
			breach_bonus = true
	var dealt := super.take_damage(eff_dmg, from_dir, is_math or breach_bonus, bypass_armor, propagate_link)
	if breach_bonus and hub:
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
					# Ouvre une paire de mini-portails de Möbius pour contourner le héros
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
				var diff: Vector2 = hero_ref.get_center_global_position() - global_position
				var dist: float = diff.length()
				if dist < 350.0 and dist > 1.0:
					if hero_ref.try_parry_incoming(global_position, 0):
						# La parade sèche brise la limite asymptotique et retourne l'impulsion !
						apply_stun(1.45)
						take_damage(45, -diff.normalized(), true, true)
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
	# Mini-portails de Möbius + ligne de visée avant sortie de projectiles
	if _portal_active and _tele_u > 0.0:
		var pc := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.40 + _tele_u * 0.60)
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35 + _tele_u * 0.65)
		_arc(pts, cols, _mini_in, 24.0, _rot, _rot + TAU, 14, pc)
		_arc(pts, cols, _mini_out, lerpf(16.0, 34.0, _tele_u), -_rot, -_rot + TAU, 16, pc)
		_push_dashed(pts, cols, _mini_in, _mini_out, 14.0, 14.0, Color(pc.r, pc.g, pc.b, 0.32))
		_push_dashed(pts, cols, _mini_out + _mini_aim * 24.0, _mini_out + _mini_aim * (260.0 * _tele_u), 14.0, 10.0, gc, time_acc * 160.0)
	# Barrière asymptotique verticale télégraphiée avant répulsion
	if state == "repulse_tele" and _tele_u > 0.0:
		var ac := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.35 + _tele_u * 0.65)
		_push(pts, cols, Vector2(global_position.x, arena_center.y - 240.0), Vector2(global_position.x, arena_center.y + 110.0), ac)
		_arc(pts, cols, global_position, lerpf(180.0, 52.0, _tele_u), 0.0, TAU, 22, COL_GOLD)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(MathField.COL_TOPO)
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE

	# Axes asymptotiques lumineux (pivotent de 90° sous ×i)
	var ax_a: float = (PI * 0.5 * clampf(_axis_rot_t / 1.6, 0.0, 1.0))
	var ca := cos(ax_a)
	var sa := sin(ax_a)
	var ax_c := Color(gcol.r, gcol.g, gcol.b, 0.56)
	_push(_thin_pts, _thin_col, Vector2(-126.0 * ca, -126.0 * sa), Vector2(126.0 * ca, 126.0 * sa), ax_c)
	_push(_fg_pts, _fg_col, Vector2(126.0 * sa, -126.0 * ca), Vector2(-126.0 * sa, 126.0 * ca), Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.72))

	# Double branche hyperbolique 1/x symétrique (s'inverse avec [−])
	for si in range(2):
		var sgn: float = -1.0 if si == 0 else 1.0
		var prev := Vector2.ZERO
		for i in range(1, 13):
			var u: float = float(i) / 12.0
			var x: float = sgn * lerpf(16.0, 112.0, u)
			var y: float = -sgn * _branch_sign * (2400.0 / maxf(18.0, absf(x)))
			y = clampf(y, -114.0, 114.0)
			var pt := Vector2(x * ca - y * sa, x * sa + y * ca)
			if i > 1:
				_push(_fg_pts, _fg_col, prev, pt, col)
			prev = pt

	# Foyer central + onde répulsive
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 34.0 + sin(_rot) * 4.0, _rot, _rot + 4.4, 18, gcol)
	if _repulse_t > 0.0:
		var ru: float = 1.0 - clampf(_repulse_t / 0.55, 0.0, 1.0)
		_arc(_thin_pts, _thin_col, Vector2.ZERO, lerpf(32.0, 190.0, ru), 0.0, TAU, 24, MathField.COL_TOPO)

	if state == "hyper_tele" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		_push_dashed(_thin_pts, _thin_col, _mini_aim * 44.0, _mini_aim * 240.0, 14.0, 10.0, tc, time_acc * 160.0)

	# 6 segments d'intégrité diégétiques (zéro barre UI)
	_draw_integrity_ring(54.0, 6, gcol)
	_draw_phase_pulse(98.0)
	_draw_stun_crown(94.0)
	_flush_batch(2.25)
