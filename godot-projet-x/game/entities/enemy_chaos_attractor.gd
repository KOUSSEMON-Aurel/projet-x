class_name EnemyChaosAttractor
extends EnemyBase

## 7. Lorenz Moth / Attracteur du Chaos (∞) — 105 PV = papillon de Lorenz aux 4 ailes lumineuses.
## Bat des ailes en lemniscate infinie et tire des paires d'arcs jumeaux convergents.
## Contres : observation quantique (viser F / [ ] / ralenti) le fige net dans une cage `[OBSERVÉ]` (stun 1.3 s) ;
## ×i retourne ses ailes (`×i ↻ 90°`, 40 dmg + stun 1.65 s) ; [−] inverse sa parité (`−∞!`).

var _lorenz_t: float = 0.0
var _observed_t: float = 0.0
var _observe_cd: float = 0.0
var _orbit_sign: float = 1.0
var _wing_flip_t: float = 0.0
var _tele_u: float = 0.0
var _aim_dir := Vector2.LEFT


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "chaos_attractor"
	max_hp = 105
	radius = 44.0
	engage_grace = 0.54


func reset_entity() -> void:
	_lorenz_t = 0.0
	_observed_t = 0.0
	_observe_cd = 0.0
	_orbit_sign = 1.0
	_wing_flip_t = 0.0
	_tele_u = 0.0
	_aim_dir = Vector2.LEFT
	super.reset_entity()
	cooldown = 1.45


func notify_observed() -> void:
	if not alive or _observed_t > 0.25 or _observe_cd > 0.0:
		return
	_observed_t = 1.45
	_observe_cd = 2.85
	_tele_u = 0.0
	math_counter_flash = 0.85
	apply_stun(1.30)
	_emit_callout("[OBSERVÉ]", MathField.COL_TOPO, true)
	if hub:
		hub.call("play_world_sfx", "stochastic_lock", global_position, -3.8)
		hub.call("spawn_fx_ring", global_position, 14.0, 80.0, MathField.COL_TOPO, 0.34)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	_wing_flip_t = 0.55
	_tele_u = 0.0
	apply_stun(1.65)
	take_damage(40, Vector2.ZERO, true, true)
	_emit_callout("×i ↻ 90°", COL_CPLX, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 16.0, 96.0, COL_CPLX, 0.36)
	return true


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_orbit_sign = -_orbit_sign
		_tele_u = 0.0
		apply_stun(1.25)
		take_damage(42, dir, true, true)
		_emit_callout("−∞!", MathField.COL_TOPO, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 88.0, MathField.COL_TOPO, 0.34)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	if _observed_t > 0.0:
		_observed_t = maxf(0.0, _observed_t - dt)
	if _observe_cd > 0.0:
		_observe_cd = maxf(0.0, _observe_cd - dt)
	if _wing_flip_t > 0.0:
		_wing_flip_t = maxf(0.0, _wing_flip_t - dt)


func _step_ai(dt: float, same_k: bool) -> void:
	_lorenz_t += dt * 1.35 * _orbit_sign
	if _observed_t > 0.0:
		_observed_t = maxf(0.0, _observed_t - dt)
	if _observe_cd > 0.0:
		_observe_cd = maxf(0.0, _observe_cd - dt)
	if _wing_flip_t > 0.0:
		_wing_flip_t = maxf(0.0, _wing_flip_t - dt)

	var lx: float = sin(_lorenz_t * 1.3) * 62.0
	var ly: float = sin(_lorenz_t * 2.6) * 28.0
	global_position = spawn_pos + Vector2(lx, ly)
	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		_was_in_range = false
		return

	var to_h: Vector2 = hero_ref.get_center_global_position() - global_position
	var dist: float = to_h.length()
	if (hero_ref.is_vector_aiming or hero_ref.is_aiming_hold) and dist < 640.0:
		notify_observed()
		return

	if not _check_approach_grace(dist, 740.0):
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		return

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				_aim_dir = (to_h / dist) if dist > 1.0 else Vector2.LEFT
				state = "telegraph"
				_begin_telegraph(0.48, true, -4.8)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if _tele_u < 0.42 and dist > 1.0:
				_aim_dir = _aim_dir.lerp(to_h / dist, 1.0 - exp(-10.0 * dt)).normalized()
			windup_off = -_aim_dir * (10.0 * sin(_tele_u * PI))
			squash_val = -0.14 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				recoil_vel -= _aim_dir * 160.0
				squash_vel += 3.0
				if hub:
					hub.call("spawn_projectile", global_position + _aim_dir * 30.0, _aim_dir.rotated(-0.24) * 520.0, k_plane, false, 28.0, 1.35)
					hub.call("spawn_projectile", global_position + _aim_dir * 30.0, _aim_dir.rotated(0.24) * 520.0, k_plane, false, 28.0, -1.35)
					hub.call("play_world_sfx", "fire", global_position, -3.8)
				state = "patrol"
				cooldown = 1.75


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(MathField.COL_TOPO.lerp(COL_AMBER, 0.34))
	var lit_lobes: int = clampi(int(ceil(float(hp) / 26.25)), 0, 4)
	var look := _get_look_dir_local()

	# 1. Ailes de papillon de Lorenz animées (4 lobes = 105 PV diégétiques, figés si [OBSERVÉ])
	var flap: float = 0.0 if _observed_t > 0.0 else sin(time_acc * 9.5) * 0.22
	var rot_wing: float = PI * 0.5 * clampf(_wing_flip_t / 0.55, 0.0, 1.0)
	var cw := cos(rot_wing)
	var sw := sin(rot_wing)

	# Remplissage translucide des ailes jumelles (gauche & droite)
	for side in range(2):
		var sx: float = -1.0 if side == 0 else 1.0
		var wing_s: float = 1.0 - flap * 0.35
		var top_alive: bool = (side * 2) < lit_lobes
		var bot_alive: bool = (side * 2 + 1) < lit_lobes
		if top_alive:
			var a := Vector2(sx * 6.0, -4.0)
			var b := Vector2(sx * 44.0 * wing_s, -28.0)
			var c := Vector2(sx * 38.0 * wing_s, 4.0)
			_draw_filled_tri(
				Vector2(a.x * cw - a.y * sw, a.x * sw + a.y * cw),
				Vector2(b.x * cw - b.y * sw, b.x * sw + b.y * cw),
				Vector2(c.x * cw - c.y * sw, c.x * sw + c.y * cw),
				Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.20)
			)
		if bot_alive:
			var a2 := Vector2(sx * 6.0, 4.0)
			var b2 := Vector2(sx * 34.0 * wing_s, 2.0)
			var c2 := Vector2(sx * 28.0 * wing_s, 28.0)
			_draw_filled_tri(
				Vector2(a2.x * cw - a2.y * sw, a2.x * sw + a2.y * cw),
				Vector2(b2.x * cw - b2.y * sw, b2.x * sw + b2.y * cw),
				Vector2(c2.x * cw - c2.y * sw, c2.x * sw + c2.y * cw),
				Color(col.r, col.g, col.b, 0.16)
			)

	# Courbe de Lorenz tracée en 4 lobes brillants (vie diégétique)
	for lobe in range(4):
		var lobe_alive: bool = lobe < lit_lobes
		var lc: Color = col if lobe_alive else COL_SCAR
		var a_start: float = float(lobe) * PI * 0.5 + 0.05
		var a_end: float = float(lobe + 1) * PI * 0.5 - 0.05
		var prev := Vector2.ZERO
		for s in range(7):
			var th: float = lerpf(a_start, a_end, float(s) / 6.0) + _lorenz_t * 0.22
			var den: float = 1.0 + sin(th) * sin(th)
			var bx: float = (44.0 * (1.0 - flap * 0.28)) * cos(th) / den
			var by: float = 31.0 * sin(th) * cos(th) / den * 2.0
			var pt := Vector2(bx * cw - by * sw, bx * sw + by * cw)
			if s > 0:
				if lobe_alive:
					_push_glow_fg(prev, pt, lc, 0.28)
				else:
					_push(_thin_pts, _thin_col, prev, pt, lc)
			prev = pt

	# 2. Thorax obsidienne du papillon + antennes courbes + deux yeux d'ocelle sur les ailes
	_draw_filled_diamond(Vector2.ZERO, 13.0, 24.0, COL_OBSIDIAN)
	_push_diamond_glow(Vector2.ZERO, 13.0, 24.0, MathField.COL_TOPO, 0.25)
	_push_glow_fg(Vector2(-4.0, -20.0), Vector2(-13.0, -34.0), COL_GOLD, 0.22)
	_push_glow_fg(Vector2(4.0, -20.0), Vector2(13.0, -34.0), COL_GOLD, 0.22)
	draw_circle(Vector2(-13.0, -34.0), 2.5, COL_GOLD)
	draw_circle(Vector2(13.0, -34.0), 2.5, COL_GOLD)

	var foc_col := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.85 if lit_lobes >= 2 else 0.28)
	_arc(_thin_pts, _thin_col, Vector2(-21.0, -3.0), 6.5, _lorenz_t, _lorenz_t + 3.8, 6, foc_col)
	_arc(_thin_pts, _thin_col, Vector2(21.0, -3.0), 6.5, -_lorenz_t, -_lorenz_t + 3.8, 6, foc_col)

	# 3. Pose figée `[OBSERVÉ]` ultra-lisible quand visé par le joueur !
	if _observed_t > 0.0:
		var oa: float = clampf(_observed_t * 1.2, 0.45, 0.98)
		var oc := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, oa)
		for si in range(2):
			var sgn: float = -1.0 if si == 0 else 1.0
			var bx: float = sgn * 48.0
			var in_x: float = bx - sgn * 13.0
			_push_glow_fg(Vector2(in_x, -36.0), Vector2(bx, -36.0), oc, 0.34)
			_push_glow_fg(Vector2(bx, -36.0), Vector2(bx, 36.0), oc, 0.34)
			_push_glow_fg(Vector2(bx, 36.0), Vector2(in_x, 36.0), oc, 0.34)

	# 4. Télégraphe des deux arcs jumeaux convergents
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.40 + _tele_u * 0.60)
		_arc(_thin_pts, _thin_col, Vector2.ZERO, lerpf(56.0, 26.0, _tele_u), 0.0, TAU, 14, tc)
		for si in range(2):
			var s_f: float = -1.0 if si == 0 else 1.0
			var v0: Vector2 = _aim_dir.rotated(s_f * 0.24) * 520.0
			var cr: float = -s_f * 1.35
			var pos_p: Vector2 = _aim_dir * 30.0
			for step in range(5):
				var next_p: Vector2 = pos_p + v0 * (0.075 * _tele_u)
				_push(_thin_pts, _thin_col, pos_p, next_p, tc)
				v0 = v0.rotated(cr * 0.075 * _tele_u)
				pos_p = next_p

	_draw_stun_crown(54.0)
	_flush_batch_v3(2.7, 5.8)

	# 5. Yeux expressifs du papillon + symbole ∞ + étiquette [OBSERVÉ]
	_draw_avm_eyes(Vector2(0.0, -7.0), 4.8, 3.6, MathField.COL_TOPO, look, 0.25 + _tele_u * 0.75)
	_draw_glyph_centered(Vector2(0.0, 12.0), "∞", 16, COL_GOLD if stun_timer > 0.0 else COL_WHITE)
	if _observed_t > 0.0:
		_draw_glyph_centered(Vector2(0.0, -48.0), "[OBSERVÉ]", 12, MathField.COL_TOPO)

	_end_draw_xform(use_xform)
