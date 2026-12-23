class_name EnemyCircleReaper
extends EnemyBase

## 1. Compass-Ronin / Pi-Spinner (π) — 100 PV = 4 lames-arcs de compas autour d'un corps obsidienne.
## Orbite, plisse son regard de ronin en verrouillant une tangente (0.48 s), puis décoche une lance rapide.
## Contres : Parade sèche / Pogo ; [−] inverse son spin + étourdit 1.6 s (`−π!`, 45 dmg) ;
## ×i dévie sa tangente de 90° (`π × i ↻ 90°`, 24 dmg + stun) ; [÷2] ralentit sa rotation (`π / 2`).

var _ang_vel: float = 2.5
var _rot: float = 0.0
var _tangent := Vector2.LEFT
var _tele_u: float = 0.0
var _slow_spin_t: float = 0.0
var _pi_invert_t: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "circle_reaper"
	max_hp = 100
	radius = 44.0
	engage_grace = 0.50


func reset_entity() -> void:
	_ang_vel = 2.5
	_rot = 0.0
	_tangent = Vector2.LEFT
	_tele_u = 0.0
	_slow_spin_t = 0.0
	_pi_invert_t = 0.0
	super.reset_entity()
	cooldown = 1.25


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_ang_vel = -_ang_vel
		_pi_invert_t = 1.65
		_tele_u = 0.0
		apply_stun(1.60)
		take_damage(45, dir, true, true)
		_emit_callout("−π!", COL_GOLD, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 96.0, COL_GOLD, 0.36)
		return true
	if kind == "div2":
		_slow_spin_t = 3.5
		_tele_u = 0.0
		apply_stun(0.90)
		take_damage(36, dir, true, true)
		_emit_callout("π / 2", COL_TRI, false)
		if hub:
			hub.call("spawn_fx_ring", global_position, 12.0, 80.0, COL_TRI, 0.32)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	_tangent = Vector2(-_tangent.y, _tangent.x).normalized()
	_tele_u = 0.0
	apply_stun(0.95)
	take_damage(24, _tangent, true, true)
	_emit_callout("π × i ↻ 90°", COL_CPLX, false)
	if hub:
		hub.call("spawn_fx_ring", global_position, 12.0, 78.0, COL_CPLX, 0.32)
	return true


func _step_while_stunned(dt: float) -> void:
	_rot += _ang_vel * dt * 0.32
	if _pi_invert_t > 0.0:
		_pi_invert_t = maxf(0.0, _pi_invert_t - dt)
	if _slow_spin_t > 0.0:
		_slow_spin_t = maxf(0.0, _slow_spin_t - dt)


func _step_ai(dt: float, same_k: bool) -> void:
	if _slow_spin_t > 0.0:
		_slow_spin_t = maxf(0.0, _slow_spin_t - dt)
	if _pi_invert_t > 0.0:
		_pi_invert_t = maxf(0.0, _pi_invert_t - dt)
	var spin_mult: float = 0.45 if _slow_spin_t > 0.0 else 1.0
	var state_spin: float = 0.55 if state == "patrol" else (2.25 if state == "telegraph" else 0.72)
	_rot += _ang_vel * dt * spin_mult * state_spin

	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		_was_in_range = false
		return

	var to_h: Vector2 = hero_ref.get_center_global_position() - global_position
	var dist: float = to_h.length()
	match state:
		"patrol":
			_tele_u = 0.0
			var target := spawn_pos + Vector2(sin(time_acc * 1.15) * 72.0, cos(time_acc * 1.65) * 18.0)
			velocity = velocity.lerp((target - global_position) * 3.2, 1.0 - exp(-6.0 * dt))
			global_position += velocity * dt
			if _check_approach_grace(dist, 680.0):
				cooldown -= dt
				if cooldown <= 0.0:
					state = "telegraph"
					_tangent = to_h.normalized() if dist > 1.0 else Vector2.LEFT
					_begin_telegraph(0.48, true, -5.0)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if _tele_u < 0.40 and dist > 1.0:
				_tangent = _tangent.lerp(to_h.normalized(), 1.0 - exp(-12.0 * dt)).normalized()
			windup_off = -_tangent * (14.0 * sin(_tele_u * PI))
			squash_val = -0.14 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				recoil_vel -= _tangent * 180.0
				squash_vel += 3.4
				if hub:
					var proj_spd: float = 540.0 if _slow_spin_t > 0.0 else 660.0
					hub.call("spawn_projectile", global_position + _tangent * 40.0, _tangent * proj_spd, k_plane, false, 28.0)
					hub.call("play_world_sfx", "fire", global_position, -3.8)
				state = "recover"
				state_timer = 0.68
		"recover":
			state_timer -= dt
			_tele_u = 0.0
			velocity = velocity.lerp((spawn_pos - global_position) * 1.6, 1.0 - exp(-4.0 * dt))
			global_position += velocity * dt
			if state_timer <= 0.0:
				state = "patrol"
				cooldown = 1.35


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 25.0)), 0, 4)
	var look := _tangent if state == "telegraph" else _get_look_dir_local()

	# 1. Silhouette Ronin obsidienne (chapeau conique de compas + noyau circulaire plein)
	var core_fill := COL_OBSIDIAN_WARM.lerp(COL_GOLD, 0.14 if stun_timer > 0.0 else 0.0)
	draw_circle(Vector2.ZERO, 33.0, Color(col.r, col.g, col.b, 0.14))
	draw_circle(Vector2.ZERO, 26.5, core_fill)
	# Chapeau conique Ronin-Compas qui oscille légèrement
	var hat_tilt: float = sin(time_acc * 2.4) * 0.06 + (0.16 if stun_timer > 0.0 else 0.0)
	var hat_top := Vector2(sin(hat_tilt) * 8.0, -34.0)
	var hat_l := Vector2(-34.0, -16.0).rotated(hat_tilt)
	var hat_r := Vector2(34.0, -16.0).rotated(hat_tilt)
	_draw_filled_tri(hat_top, hat_r, hat_l, COL_OBSIDIAN)
	_push_glow_fg(hat_l, hat_top, COL_GOLD if stun_timer > 0.0 else col, 0.30)
	_push_glow_fg(hat_top, hat_r, COL_GOLD if stun_timer > 0.0 else col, 0.30)
	_push(_fg_pts, _fg_col, hat_l, hat_r, COL_AMBER_HOT if state == "telegraph" else COL_GOLD)

	# 2. 4 lames-arcs rotatives de compas (intégrité diégétique 4/4 -> 0/4)
	var blade_r: float = 43.0 + (3.5 * _tele_u if state == "telegraph" else 0.0)
	for i in range(4):
		var a0: float = _rot + float(i) * PI * 0.5 + 0.16
		var a1: float = _rot + float(i + 1) * PI * 0.5 - 0.16
		if i < lit:
			_arc_glow_fg(Vector2.ZERO, blade_r, a0, a1, 9, col, 0.30)
			# Dents / pointes de lame de faucheur aux extrémités de l'arc
			var tip_a := Vector2(cos(a1), sin(a1))
			var tan_a := Vector2(-tip_a.y, tip_a.x) * signf(_ang_vel)
			_draw_filled_tri(tip_a * (blade_r - 5.0), tip_a * (blade_r + 8.0), tip_a * (blade_r + 1.0) + tan_a * 11.0, col)
			_push(_thin_pts, _thin_col, tip_a * (blade_r - 5.0), tip_a * (blade_r + 8.0), COL_WHITE)
		else:
			_arc(_thin_pts, _thin_col, Vector2.ZERO, blade_r, a0, a1, 5, COL_SCAR)

	# Anneau interne d'armure + cercle central
	var inner_col: Color = COL_TRI if _slow_spin_t > 0.0 else (COL_GOLD if stun_timer > 0.0 else COL_AMBER_HOT)
	_arc_glow_fg(Vector2.ZERO, 26.5, 0.0, TAU, 18, inner_col, 0.20)

	# 3. Ligne tangente télégraphiée + viseur Ronin
	if state == "telegraph" and _tele_u > 0.0:
		var locked: bool = _tele_u >= 0.40
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.40 + _tele_u * 0.60)
		var len_t: float = 520.0 * (0.42 + 0.58 * _tele_u)
		if locked:
			_push_glow_fg(_tangent * 38.0, _tangent * len_t, tc, 0.25)
		else:
			_push_dashed(_thin_pts, _thin_col, _tangent * 38.0, _tangent * len_t, 18.0, 10.0, tc, time_acc * 120.0)
		var p := Vector2(-_tangent.y, _tangent.x)
		var gate_r: float = lerpf(18.0, 5.0, _tele_u)
		var origin_t := _tangent * 44.0
		_push_glow_fg(origin_t + p * gate_r, origin_t + _tangent * 14.0, tc, 0.25)
		_push_glow_fg(origin_t - p * gate_r, origin_t + _tangent * 14.0, tc, 0.25)

	_draw_stun_crown(55.0)
	_flush_batch_v3(2.8, 6.2)

	# 4. Visière sombre + yeux expressifs Ronin + glyphe calligraphique π
	_draw_filled_quad(Vector2(-18.0, -7.0), Vector2(18.0, -7.0), Vector2(16.0, 5.0), Vector2(-16.0, 5.0), COL_VOID)
	_draw_avm_eyes(Vector2(0.0, -1.5), 8.0, 4.4, COL_AMBER_HOT if state == "telegraph" else col, look, 0.25 + _tele_u * 0.75)
	var pi_txt: String = "−π" if _pi_invert_t > 0.0 else ("π/2" if _slow_spin_t > 0.0 else "π")
	var pi_col: Color = COL_GOLD if _pi_invert_t > 0.0 else (COL_TRI if _slow_spin_t > 0.0 else COL_WHITE)
	_draw_glyph_centered(Vector2(0.0, 16.5), pi_txt, 17, pi_col)

	_end_draw_xform(use_xform)
