class_name EnemyChaosAttractor
extends EnemyBase

## 7. Attracteur du Chaos (105 PV = 4 lobes d'attracteur de Lorenz turquoise-ambre en mouvement continu).
## Télégraphie 0.48 s deux trajectoires courbes convergentes puis tire 2 projectiles jumeaux.
## Contres : observation quantique (viser F / [ ] / ralenti) le fige en trajectoire prévisible (stun 1.3 s) ;
## ×i retourne ses ailes et projectiles (40 dmg + stun 1.65 s) ; [−] inverse sa parité orbitale.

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
	apply_stun(1.30)
	if hub:
		hub.call("play_world_sfx", "stochastic_lock", global_position, -3.8)
		hub.call("spawn_fx_ring", global_position, 14.0, 80.0, MathField.COL_TOPO, 0.34)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	_wing_flip_t = 0.45
	_tele_u = 0.0
	apply_stun(1.65)
	take_damage(40, Vector2.ZERO, true, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 16.0, 96.0, COL_CPLX, 0.36)
	return true


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_orbit_sign = -_orbit_sign
		_tele_u = 0.0
		apply_stun(1.25)
		take_damage(42, dir, true, true)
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
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(MathField.COL_TOPO.lerp(COL_AMBER, 0.42))
	var lit_lobes: int = clampi(int(ceil(float(hp) / 26.25)), 0, 4)

	# Double aile d'attracteur de Lorenz découpée en 4 lobes diégétiques (4 lobes = 105 PV)
	var rot_wing: float = PI * 0.5 * clampf(_wing_flip_t / 0.45, 0.0, 1.0)
	var cw := cos(rot_wing)
	var sw := sin(rot_wing)
	for lobe in range(4):
		var lobe_alive: bool = lobe < lit_lobes
		var lc: Color = col if lobe_alive else COL_SCAR
		var dst_pts: PackedVector2Array = _fg_pts if lobe_alive else _thin_pts
		var dst_col: PackedColorArray = _fg_col if lobe_alive else _thin_col
		var a_start: float = float(lobe) * PI * 0.5 + 0.06
		var a_end: float = float(lobe + 1) * PI * 0.5 - 0.06
		var prev := Vector2.ZERO
		for s in range(7):
			var th: float = lerpf(a_start, a_end, float(s) / 6.0) + _lorenz_t * 0.25
			var den: float = 1.0 + sin(th) * sin(th)
			var bx: float = 38.0 * cos(th) / den
			var by: float = 28.0 * sin(th) * cos(th) / den * 2.0
			var pt := Vector2(bx * cw - by * sw, bx * sw + by * cw)
			if s > 0:
				_push(dst_pts, dst_col, prev, pt, lc)
			prev = pt

	# Deux foyers étranges internes
	var foc_col := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.82 if lit_lobes >= 2 else 0.28)
	_arc(_thin_pts, _thin_col, Vector2(-17.0, 0.0), 7.0, _lorenz_t, _lorenz_t + 3.6, 6, foc_col)
	_arc(_thin_pts, _thin_col, Vector2(17.0, 0.0), 7.0, -_lorenz_t, -_lorenz_t + 3.6, 6, foc_col)

	# Crochets d'observation quantique [ ] quand figé par F / [ ]
	if _observed_t > 0.0:
		var oa: float = clampf(_observed_t * 1.2, 0.35, 0.96)
		var oc := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, oa)
		for si in range(2):
			var sgn: float = -1.0 if si == 0 else 1.0
			var bx: float = sgn * 44.0
			var in_x: float = bx - sgn * 11.0
			_push(_fg_pts, _fg_col, Vector2(in_x, -34.0), Vector2(bx, -34.0), oc)
			_push(_fg_pts, _fg_col, Vector2(bx, -34.0), Vector2(bx, 34.0), oc)
			_push(_fg_pts, _fg_col, Vector2(bx, 34.0), Vector2(in_x, 34.0), oc)

	# Télégraphe des deux arcs courbes jumeaux convergents
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.36 + _tele_u * 0.64)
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

	_draw_stun_crown(52.0)
	_flush_batch(2.2)
