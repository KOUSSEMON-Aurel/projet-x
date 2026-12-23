class_name EnemyFractalEcho
extends EnemyBase

## 6. Sierpinski Trickster / Fractale-Écho (Σ) — 95 PV = lutin-triangle corail à 3 sous-triangles.
## Bondit avec malice et laisse un clone fantôme translucide `f(n-1)` qui salue avant de rejouer son tir !
## Contres : Pogo + parade ; [÷2] efface son clone (`f(n) ÷ 2`, 45 dmg + stun 1.65 s) ;
## [−] retourne son propre clone contre lui (`−f(n−1)!`, onde alliée + 38 dmg + stun 1.4 s).

var _echo_pos := Vector2.ZERO
var _echo_active: bool = false
var _echo_timer: float = 0.0
var _echo_dir := Vector2.LEFT
var _hop_active: bool = false
var _hop_t: float = 0.0
var _hop_dur: float = 0.38
var _hop_start := Vector2.ZERO
var _hop_end := Vector2.ZERO
var _hop_side: float = 1.0
var _rot: float = 0.0
var _dash_cd: float = 1.8
var _tele_u: float = 0.0
var _aim_dir := Vector2.LEFT
var _tri_v := PackedVector2Array()


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "fractal_echo"
	max_hp = 95
	radius = 40.0
	engage_grace = 0.52
	_tri_v.resize(3)


func reset_entity() -> void:
	_echo_active = false
	_echo_timer = 0.0
	_hop_active = false
	_hop_t = 0.0
	_hop_side = 1.0
	_dash_cd = 1.65
	_rot = 0.0
	_tele_u = 0.0
	_aim_dir = Vector2.LEFT
	if _tri_v.size() != 3:
		_tri_v.resize(3)
	super.reset_entity()
	cooldown = 1.45


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "div2":
		_echo_active = false
		_echo_timer = 0.0
		_hop_active = false
		_tele_u = 0.0
		apply_stun(1.65)
		take_damage(45, dir, true, true)
		_emit_callout("f(n) ÷ 2", MathField.COL_SEQ, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 96.0, MathField.COL_SEQ, 0.38)
		return true
	if kind == "minus":
		if _echo_active and hub:
			var back_d: Vector2 = (global_position - _echo_pos)
			var bdir: Vector2 = back_d.normalized() if back_d.length_squared() > 4.0 else -_echo_dir
			hub.call("spawn_projectile", _echo_pos, bdir * 720.0, k_plane, true, 32.0)
			hub.call("spawn_fx_ring", _echo_pos, 10.0, 82.0, COL_GOLD, 0.34)
		_echo_active = false
		_echo_timer = 0.0
		_hop_active = false
		_tele_u = 0.0
		apply_stun(1.40)
		take_damage(38, dir, true, true)
		_emit_callout("−f(n−1)!", COL_GOLD, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 90.0, COL_GOLD, 0.34)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	_rot += dt * 0.45
	if _echo_active:
		_echo_timer = maxf(0.0, _echo_timer - dt)
		if _echo_timer <= 0.0:
			_echo_active = false


func _step_ai(dt: float, same_k: bool) -> void:
	_rot += dt * (2.1 if _hop_active else 0.65)

	if _echo_active:
		_echo_timer -= dt
		if _echo_timer <= 0.0:
			_echo_active = false
			if hub and same_k:
				hub.call("spawn_projectile", _echo_pos, _echo_dir * 570.0, k_plane, false, 26.0)
				hub.call("spawn_fx_ring", _echo_pos, 8.0, 48.0, MathField.COL_SEQ, 0.28)
				hub.call("play_world_sfx", "fire", _echo_pos, -4.6)

	if _hop_active:
		_hop_t += dt
		var u: float = clampf(_hop_t / _hop_dur, 0.0, 1.0)
		var arc_y: float = -sin(u * PI) * 68.0
		global_position = _hop_start.lerp(_hop_end, u) + Vector2(0.0, arc_y)
		squash_val = -0.14 * sin(u * PI)
		if u >= 1.0:
			_hop_active = false
			squash_vel += 2.6

	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		_was_in_range = false
		return

	var to_h: Vector2 = hero_ref.get_center_global_position() - global_position
	var dist: float = to_h.length()
	if not _check_approach_grace(dist, 740.0):
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		return

	if not _hop_active and state == "patrol":
		_dash_cd -= dt
		if _dash_cd <= 0.0:
			_dash_cd = 2.45
			_echo_pos = global_position
			_echo_active = true
			_echo_timer = 0.45
			_echo_dir = (to_h / dist) if dist > 1.0 else Vector2.LEFT
			_hop_start = global_position
			_hop_side = -_hop_side
			_hop_end = spawn_pos + Vector2(_hop_side * 106.0, sin(time_acc * 1.9) * 38.0)
			_hop_t = 0.0
			_hop_active = true
			squash_vel -= 2.8
			if hub:
				hub.call("spawn_fx_ring", _echo_pos, 10.0, 58.0, MathField.COL_SEQ, 0.35)
				hub.call("play_world_sfx", "telegraph", global_position, -4.8)

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0 and not _hop_active:
				_aim_dir = (to_h / dist) if dist > 1.0 else Vector2.LEFT
				state = "telegraph"
				_begin_telegraph(0.42, true, -4.8)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if _tele_u < 0.45 and dist > 1.0:
				_aim_dir = _aim_dir.lerp(to_h / dist, 1.0 - exp(-10.0 * dt)).normalized()
			windup_off = -_aim_dir * (11.0 * sin(_tele_u * PI))
			squash_val = -0.12 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				recoil_vel -= _aim_dir * 160.0
				squash_vel += 2.6
				if hub:
					hub.call("spawn_projectile", global_position + _aim_dir * 28.0, _aim_dir * 560.0, k_plane, false, 24.0)
					hub.call("play_world_sfx", "fire", global_position, -4.0)
				state = "patrol"
				cooldown = 1.65


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(MathField.COL_SEQ.lerp(COL_AMBER, 0.28))
	var lit: int = clampi(int(ceil(float(hp) / 31.7)), 0, 3)
	var look := _get_look_dir_local()

	# 1. Silhouette lutin Sierpinski droite avec léger balancement espiègle
	var sway: float = sin(_rot * 1.4) * 0.14
	var r_out: float = 38.0
	for i in range(3):
		var a: float = sway + float(i) * (TAU / 3.0) - PI * 0.5
		_tri_v[i] = Vector2(cos(a), sin(a)) * r_out
	var m01 := (_tri_v[0] + _tri_v[1]) * 0.5
	var m12 := (_tri_v[1] + _tri_v[2]) * 0.5
	var m20 := (_tri_v[2] + _tri_v[0]) * 0.5

	# Remplissage obsidienne chaud + 3 sous-triangles de Sierpinski (vie diégétique 3/3 -> 0/3)
	_draw_filled_tri(_tri_v[0], _tri_v[1], _tri_v[2], COL_OBSIDIAN_WARM)
	for sub in range(3):
		var p0: Vector2 = _tri_v[sub]
		var p1: Vector2 = m01 if sub == 0 else (m12 if sub == 1 else m20)
		var p2: Vector2 = m20 if sub == 0 else (m01 if sub == 1 else m12)
		var alive_sub: bool = sub < lit
		if alive_sub:
			_draw_filled_tri(p0, p1, p2, Color(col.r, col.g, col.b, 0.14))
			_push_glow_fg(p0, p1, col, 0.28)
			_push_glow_fg(p1, p2, col, 0.28)
			_push_glow_fg(p2, p0, col, 0.28)
		else:
			_push(_thin_pts, _thin_col, p0, p1, COL_SCAR)
			_push(_thin_pts, _thin_col, p1, p2, COL_SCAR)
			_push(_thin_pts, _thin_col, p2, p0, COL_SCAR)

	# Petit bras-zigzags espiègles sur les côtés
	var arm_wave: float = sin(time_acc * 7.5) * 6.0
	_push_glow_fg(m20, m20 + Vector2(-14.0, -4.0 + arm_wave), COL_GOLD, 0.22)
	_push_glow_fg(m01, m01 + Vector2(14.0, -4.0 - arm_wave), COL_GOLD, 0.22)

	# Triangle central doré
	var ic := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.80 if lit >= 2 else 0.30)
	_push(_thin_pts, _thin_col, m01, m12, ic)
	_push(_thin_pts, _thin_col, m12, m20, ic)
	_push(_thin_pts, _thin_col, m20, m01, ic)

	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.40 + _tele_u * 0.60)
		_push_dashed(_thin_pts, _thin_col, _aim_dir * 32.0, _aim_dir * 310.0, 14.0, 10.0, tc, time_acc * 150.0)

	# 2. Clone fantôme translucide `f(n-1)` qui agite le bras avant son tir !
	if _echo_active:
		var rel: Vector2 = _echo_pos - global_position
		var eu: float = 1.0 - clampf(_echo_timer / 0.45, 0.0, 1.0)
		var ec := Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.55 + eu * 0.40)
		_push_dashed(_thin_pts, _thin_col, Vector2.ZERO, rel, 10.0, 10.0, Color(ec.r, ec.g, ec.b, 0.42))
		var er: float = lerpf(30.0, 20.0, eu)
		var ev0 := rel + Vector2(0.0, -er)
		var ev1 := rel + Vector2(er * 0.866, er * 0.5)
		var ev2 := rel + Vector2(-er * 0.866, er * 0.5)
		_draw_filled_tri(ev0, ev1, ev2, Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.16))
		_push_glow_fg(ev0, ev1, ec, 0.30)
		_push_glow_fg(ev1, ev2, ec, 0.30)
		_push_glow_fg(ev2, ev0, ec, 0.30)
		# Petit bras qui fait coucou sur le clone f(n-1) !
		var wave_y: float = -12.0 + sin(time_acc * 22.0) * 6.0
		_push_glow_fg(rel + Vector2(er * 0.55, 0.0), rel + Vector2(er * 0.95, wave_y), COL_GOLD, 0.24)
		_push(_thin_pts, _thin_col, rel + _echo_dir * 18.0, rel + _echo_dir * (180.0 * (0.35 + 0.65 * eu)), COL_GOLD)

	_draw_stun_crown(50.0)
	_flush_batch_v3(2.7, 5.8)

	# 3. Yeux espiègles + badge Σ + visage et label `f(n−1)` sur le clone
	_draw_avm_eyes(Vector2(0.0, -2.0), 7.0, 4.0, COL_GOLD, look, 0.25 + _tele_u * 0.75)
	_draw_glyph_centered(Vector2(0.0, 15.0), "Σ", 15, COL_GOLD if stun_timer > 0.0 else COL_WHITE)
	if _echo_active:
		var rel2: Vector2 = _echo_pos - global_position
		draw_circle(rel2 + Vector2(-5.0, -2.0), 2.4, COL_WHITE)
		draw_circle(rel2 + Vector2(5.0, -2.0), 2.4, COL_WHITE)
		_draw_glyph_centered(rel2 + Vector2(0.0, -34.0), "f(n−1)", 11, COL_GOLD)

	_end_draw_xform(use_xform)
