class_name EnemyCircleReaper
extends EnemyBase

## 1. Cercle-Faucheur (100 PV = 4 arcs concentriques ambre-rouge autour d'un losange instable).
## Orbite, trace une ligne tangente verrouillée 0.48 s puis tire une lance rapide.
## Contres : Parade sèche / Pogo ; [−] inverse polarité + stun 1.6 s (45 dmg) ;
## ×i dévie sa tangente de 90° (22 dmg + stun) ; [÷2] ralentit sa rotation.

var _ang_vel: float = 2.5
var _rot: float = 0.0
var _tangent := Vector2.LEFT
var _tele_u: float = 0.0
var _slow_spin_t: float = 0.0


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
	super.reset_entity()
	cooldown = 1.25


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_ang_vel = -_ang_vel
		_tele_u = 0.0
		apply_stun(1.60)
		take_damage(45, dir, true, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 96.0, COL_GOLD, 0.36)
		return true
	if kind == "div2":
		_slow_spin_t = 3.5
		_tele_u = 0.0
		apply_stun(0.90)
		take_damage(36, dir, true, true)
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
	if hub:
		hub.call("spawn_fx_ring", global_position, 12.0, 78.0, COL_CPLX, 0.32)
	return true


func _step_ai(dt: float, same_k: bool) -> void:
	if _slow_spin_t > 0.0:
		_slow_spin_t = maxf(0.0, _slow_spin_t - dt)
	var spin_mult: float = 0.45 if _slow_spin_t > 0.0 else 1.0
	var state_spin: float = 0.48 if state == "patrol" else (2.10 if state == "telegraph" else 0.70)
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
			# Suivi doux sur les 40 % initiaux puis verrouillage clair pour lecture d'esquive/parade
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
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 25.0)), 0, 4)

	# 4 arcs extérieurs (vie diégétique + encoches géométriques d'extrémité)
	for i in range(4):
		var a0: float = _rot + float(i) * PI * 0.5 + 0.14
		var a1: float = _rot + float(i + 1) * PI * 0.5 - 0.14
		if i < lit:
			_arc(_fg_pts, _fg_col, Vector2.ZERO, 42.0, a0, a1, 10, col)
			_arc(_thin_pts, _thin_col, Vector2(-2.0, 2.0), 42.0, a0, a1, 8, COL_CRIMSON)
			var tip0 := Vector2(cos(a0), sin(a0))
			_push(_thin_pts, _thin_col, tip0 * 38.0, tip0 * 46.0, COL_GOLD if stun_timer > 0.0 else COL_AMBER_HOT)
		else:
			_arc(_thin_pts, _thin_col, Vector2.ZERO, 42.0, a0, a1, 6, COL_SCAR)

	# Anneau interne contra-rotatif + noyau losange pulsant
	var inner_col: Color = COL_TRI if _slow_spin_t > 0.0 else (COL_AMBER_HOT if flash_frames_left <= 0 else COL_WHITE)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 24.0, -_rot * 1.4, -_rot * 1.4 + 2.4, 8, inner_col)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 24.0, -_rot * 1.4 + PI, -_rot * 1.4 + PI + 2.4, 8, col)
	var r: float = 11.0 + (4.0 * _tele_u if state == "telegraph" else 0.0)
	_push_diamond(_fg_pts, _fg_col, Vector2.ZERO, r * 0.80, r, COL_AMBER_HOT if (state == "telegraph" and _tele_u > 0.65) else col)

	# Ligne tangente télégraphiée + viseur de verrouillage
	if state == "telegraph" and _tele_u > 0.0:
		var locked: bool = _tele_u >= 0.40
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		var len_t: float = 520.0 * (0.42 + 0.58 * _tele_u)
		if locked:
			_push(_thin_pts, _thin_col, _tangent * 36.0, _tangent * len_t, tc)
		else:
			_push_dashed(_thin_pts, _thin_col, _tangent * 36.0, _tangent * len_t, 18.0, 10.0, tc, time_acc * 120.0)
		var p := Vector2(-_tangent.y, _tangent.x)
		var gate_r: float = lerpf(16.0, 4.5, _tele_u)
		var origin_t := _tangent * 42.0
		_push(_fg_pts, _fg_col, origin_t + p * gate_r, origin_t + _tangent * 12.0, tc)
		_push(_fg_pts, _fg_col, origin_t - p * gate_r, origin_t + _tangent * 12.0, tc)

	_draw_stun_crown(52.0)
	_flush_batch(2.3)
