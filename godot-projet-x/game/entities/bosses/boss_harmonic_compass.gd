class_name BossHarmonicCompass
extends BossBase

## Boss 3 (Est — Trigonométrie & Géométrie) : Le Compas Harmonique (500 PV).
## Deux longs bras monumentaux pivotant autour de l'anneau polaire central (r = 265 px).
## Phase 1 (100→50 %) : diamètres tranchants télégraphiés 0.48 s + ondes concentriques sautables.
## Phase 2 (50→0 %)   : dédouble un axe-miroir symétrique + attaque avec reflet + ondes polaires.
## Contres Maths : ×i (90°) pivote l'axe-miroir et renvoie le reflet sur le vrai Compas (90 dmg + stun 2.0 s) ;
## [−] inverse le sens des bras (58 dmg + stun 1.4 s) ; Contre Skill : parade de l'onde / attaque en orbite (×1.2).

const RING_R := 265.0
var _arm_a: float = 0.0
var _arm_b: float = 1.4
var _spin_sign: float = 1.0
var _mirror_angle: float = 0.0
var _slash_angle: float = 0.0
var _tele_u: float = 0.0
var _slash_flash_t: float = 0.0
var _reflect_flash_t: float = 0.0
var _attack_idx: int = 0
var _wave_active: bool = false
var _wave_r: float = 0.0
var _wave_hit_done: bool = false


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "harmonic_compass"
	boss_name = "LE COMPAS HARMONIQUE"
	boss_subtitle = "Architecte du Cercle"
	max_hp = 500
	radius = 84.0
	target_zoom = 0.58


func reset_entity() -> void:
	_arm_a = 0.0
	_arm_b = 1.4
	_spin_sign = 1.0
	_mirror_angle = 0.0
	_slash_angle = 0.0
	_tele_u = 0.0
	_slash_flash_t = 0.0
	_reflect_flash_t = 0.0
	_attack_idx = 0
	_wave_active = false
	_wave_r = 0.0
	_wave_hit_done = false
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_wave_active = false
	_slash_flash_t = 0.0
	_reflect_flash_t = 0.0
	_tele_u = 0.0


func _on_phase_entered(_new_phase: int) -> void:
	_wave_active = false
	_tele_u = 0.0


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var eff_dmg: int = raw_dmg
	var orbit_bonus: bool = false
	if not is_math and is_instance_valid(hero_ref) and hero_ref.on_polar_idx >= 0:
		eff_dmg = int(round(float(raw_dmg) * 1.20))
		orbit_bonus = true
	var dealt := super.take_damage(eff_dmg, from_dir, is_math or orbit_bonus, bypass_armor, propagate_link)
	if orbit_bonus and hub:
		hub.call("spawn_fx_ring", global_position, 18.0, 120.0, COL_TRI, 0.30)
	if alive and phase == 1 and get_hp_ratio() <= 0.50:
		_enter_phase(2)
	return dealt


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged:
		return false
	_mirror_angle += PI * 0.5
	_wave_active = false
	_tele_u = 0.0
	_reflect_flash_t = 0.48
	apply_stun(2.0)
	take_damage(90, Vector2.ZERO, true, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 22.0, 270.0, COL_GOLD, 0.48)
		hub.call("spawn_fx_ring", global_position, 18.0, 195.0, COL_CPLX, 0.36)
	return true


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_spin_sign = -_spin_sign
		_wave_active = false
		_tele_u = 0.0
		apply_stun(1.45)
		take_damage(58, dir, true, true)
		if hub:
			hub.call("play_sfx", "invert", -2.4)
			hub.call("spawn_fx_ring", global_position, 20.0, 185.0, COL_TRI, 0.40)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	if _slash_flash_t > 0.0:
		_slash_flash_t = maxf(0.0, _slash_flash_t - dt)
	if _reflect_flash_t > 0.0:
		_reflect_flash_t = maxf(0.0, _reflect_flash_t - dt)


func _step_ai(dt: float, _same_k: bool) -> void:
	global_position = arena_center
	if _slash_flash_t > 0.0:
		_slash_flash_t = maxf(0.0, _slash_flash_t - dt)
	if _reflect_flash_t > 0.0:
		_reflect_flash_t = maxf(0.0, _reflect_flash_t - dt)

	# Onde concentrique sautable / parable sur tout l'anneau polaire
	if _wave_active:
		var wave_spd: float = 430.0 if phase == 2 else 370.0
		_wave_r += wave_spd * dt
		if not _wave_hit_done and is_instance_valid(hero_ref) and hero_ref.k_plane == 0:
			var hc: Vector2 = hero_ref.get_center_global_position()
			var hd: float = hc.distance_to(arena_center)
			# Touche uniquement la couronne de l'onde (sautable hors de l'anneau ou parable sèchement !)
			if absf(hd - _wave_r) <= 18.0 and absf(hd - RING_R) <= 52.0:
				_wave_hit_done = true
				if hero_ref.try_parry_incoming(hc, 0):
					_wave_active = false
					apply_stun(1.25)
					take_damage(42, (arena_center - hc).normalized(), true, true)
					if hub:
						hub.call("spawn_fx_ring", arena_center, _wave_r, 34.0, COL_GOLD, 0.36)
					return
				elif hub:
					var kb: Vector2 = (hc - arena_center).normalized() * 340.0
					hub.call("damage_hero", 1, kb, 0)
		if _wave_r > RING_R + 70.0:
			_wave_active = false

	if state == "telegraph":
		# Les deux bras du compas convergent visuellement sur le diamètre tranchant
		_arm_a = lerp_angle(_arm_a, _slash_angle, 1.0 - exp(-9.0 * dt))
		_arm_b = lerp_angle(_arm_b, _slash_angle + PI, 1.0 - exp(-9.0 * dt))
	else:
		_arm_a += dt * _spin_sign * (1.2 if phase == 1 else 2.0)
		_arm_b -= dt * _spin_sign * (0.95 if phase == 1 else 1.7)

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
				if _attack_idx % 3 == 0:
					state = "wave_tele"
					_begin_telegraph(0.50, false, -3.2)
				else:
					state = "telegraph"
					_slash_angle = (hero_ref.get_center_global_position() - arena_center).angle()
					if phase == 2:
						_mirror_angle = _slash_angle + PI * 0.25
					_begin_telegraph(0.48, false, -3.2)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if telegraph_t <= 0.0:
				_fire_diameter_slash(_slash_angle)
				if phase == 2:
					_fire_diameter_slash(2.0 * _mirror_angle - _slash_angle)
				_slash_flash_t = 0.16
				squash_vel += 1.5
				state = "patrol"
				cooldown = 1.05 if phase == 2 else 1.38
		"wave_tele":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			squash_val = -0.10 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				_wave_active = true
				_wave_r = 46.0
				_wave_hit_done = false
				squash_vel += 2.0
				if hub:
					hub.call("play_sfx", "fire", -2.6)
				state = "patrol"
				cooldown = 1.18 if phase == 2 else 1.48


func _fire_diameter_slash(ang: float) -> void:
	if hub == null:
		return
	var d := Vector2.from_angle(ang)
	hub.call("spawn_projectile", arena_center - d * RING_R, d * 840.0, 0, false, 44.0)
	hub.call("spawn_projectile", arena_center + d * RING_R, -d * 840.0, 0, false, 44.0)
	hub.call("play_sfx", "fire", -2.8)


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	# Onde concentrique physique sautable autour de l'anneau polaire
	if _wave_active:
		var wc := COL_AMBER_HOT
		var wc_in := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.72)
		_arc(pts, cols, arena_center, _wave_r, 0.0, TAU, 36, wc)
		if _wave_r > 24.0:
			_arc(pts, cols, arena_center, _wave_r - 12.0, 0.0, TAU, 28, wc_in)
	elif state == "wave_tele" and _tele_u > 0.0:
		var tc := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.35 + _tele_u * 0.65)
		_arc(pts, cols, arena_center, lerpf(110.0, 44.0, _tele_u), 0.0, TAU, 24, tc)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_TRI.lerp(COL_AMBER, 0.58))
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE

	# Noyau compas central + 2 longs bras monumentaux (~262 px)
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 34.0, 0.0, TAU, 18, gcol)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 48.0, _arm_a, _arm_b, 14, Color(gcol.r, gcol.g, gcol.b, 0.48))
	for ai in range(2):
		var a: float = _arm_a if ai == 0 else _arm_b
		var d := Vector2.from_angle(a)
		var p := Vector2(-d.y, d.x)
		_push(_fg_pts, _fg_col, p * 12.0, d * 262.0, col)
		_push(_fg_pts, _fg_col, -p * 12.0, d * 262.0, col)
		_push(_thin_pts, _thin_col, Vector2.ZERO, d * 262.0, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.42))
		_push(_thin_pts, _thin_col, Vector2.ZERO, -d * 92.0, gcol)
		# Arc lumineux tracé par la pointe du compas sur le cercle
		_arc(_thin_pts, _thin_col, Vector2.ZERO, RING_R, a - 0.32, a + 0.32, 8, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.52))

	if phase == 2 and engaged:
		var md := Vector2.from_angle(_mirror_angle)
		var mp := Vector2(-md.y, md.x) * 4.5
		_push(_fg_pts, _fg_col, -md * (RING_R + 40.0), md * (RING_R + 40.0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.88))
		_push(_thin_pts, _thin_col, -md * (RING_R + 40.0) + mp, md * (RING_R + 40.0) + mp, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.55))
		_push(_thin_pts, _thin_col, -md * (RING_R + 40.0) - mp, md * (RING_R + 40.0) - mp, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.55))

	if _reflect_flash_t > 0.0:
		var rf: float = clampf(_reflect_flash_t / 0.48, 0.0, 1.0)
		var rd := Vector2.from_angle(_mirror_angle + PI * 0.5)
		var rc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, rf)
		_push(_fg_pts, _fg_col, rd * (RING_R + 20.0), Vector2.ZERO, rc)
		_push(_fg_pts, _fg_col, -rd * (RING_R + 20.0), Vector2.ZERO, rc)
		_arc(_fg_pts, _fg_col, Vector2.ZERO, lerpf(16.0, 86.0, 1.0 - rf), 0.0, TAU, 16, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, rf))

	if state == "telegraph" or _slash_flash_t > 0.0:
		var sd := Vector2.from_angle(_slash_angle)
		var tc := COL_WHITE if _slash_flash_t > 0.0 else Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		_push(_thin_pts, _thin_col, -sd * (RING_R + 20.0), sd * (RING_R + 20.0), tc)
		if phase == 2:
			var rsd := Vector2.from_angle(2.0 * _mirror_angle - _slash_angle)
			_push(_thin_pts, _thin_col, -rsd * (RING_R + 20.0), rsd * (RING_R + 20.0), tc)

	# 8 segments d'intégrité diégétiques en rose des vents (zéro barre UI)
	_draw_integrity_ring(64.0, 8, gcol)
	_draw_phase_pulse(98.0)
	_draw_stun_crown(88.0)
	_flush_batch(2.25)
