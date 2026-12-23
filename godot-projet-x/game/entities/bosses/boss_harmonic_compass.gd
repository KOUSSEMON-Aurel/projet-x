class_name BossHarmonicCompass
extends BossBase

## Boss 3 (Est — Trigonométrie & Géométrie) : Le Compas Harmonique (e^{iθ}) — 500 PV.
## Duelliste-Astrolabe céleste géant aux jambes de compas dorées articulées qui arpentent et fendent
## l'anneau polaire `polar_arena_ring` (r = 265 px) !
## FIX #31 Bug #4 : Son noyau + jambes avancent activement vers le bord de l'anneau (r = 148..172 px
## vers le héros) et sa hurtbox (radius = 148 px) permet TOUJOURS de le frapper au corps-à-corps
## tout en orbitant sur l'anneau (déclenchant pleinement le bonus orbital `+20 %` `e^{iθ} ×1.2` !).
## Contres Maths : ×i (90°) pivote l'axe-miroir (`i² = −1!`, 90 dmg + stun 2.0 s) ;
## [−] inverse la rotation (`e^{−iθ}!`, 58 dmg + stun 1.45 s) ; Parade de l'onde (`PARADE! cos θ`).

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
var _stride_angle: float = -PI * 0.5
var _stride_dist: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "harmonic_compass"
	boss_name = "LE COMPAS HARMONIQUE"
	boss_subtitle = "Architecte du Cercle"
	max_hp = 500
	# Rayon généreux couvrant le corps + hampes articulées afin que la mêlée depuis r=265 touche toujours !
	radius = 148.0
	target_zoom = 0.58
	hits_all_k_planes = false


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
	_stride_angle = -PI * 0.5
	_stride_dist = 0.0
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_wave_active = false
	_slash_flash_t = 0.0
	_reflect_flash_t = 0.0
	_tele_u = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_wave_active = false
	_tele_u = 0.0
	if new_phase == 2:
		_emit_callout("e^{iθ} = cos θ + i sin θ", COL_TRI, true, Vector2(0.0, -96.0))


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var eff_dmg: int = raw_dmg
	var orbit_bonus: bool = false
	if not is_math and is_instance_valid(hero_ref) and hero_ref.on_polar_idx >= 0:
		eff_dmg = int(round(float(raw_dmg) * 1.20))
		orbit_bonus = true
	var dealt := super.take_damage(eff_dmg, from_dir, is_math or orbit_bonus, bypass_armor, propagate_link)
	if orbit_bonus:
		_emit_callout("e^{iθ} ×1.2", COL_TRI, false, Vector2(0.0, -76.0))
		if hub:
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
	_reflect_flash_t = 0.52
	apply_stun(2.0)
	take_damage(90, Vector2.ZERO, true, true)
	_emit_callout("i² = −1!", COL_GOLD, true, Vector2(0.0, -92.0))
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
		_emit_callout("e^{−iθ}!", COL_TRI, true, Vector2(0.0, -92.0))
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
	# Reste proche du bord de l'anneau pendant le stun pour punition corps-à-corps facile !
	_stride_dist = lerpf(_stride_dist, 168.0, 1.0 - exp(-5.0 * dt))
	global_position = arena_center + Vector2.from_angle(_stride_angle) * _stride_dist


func _step_ai(dt: float, _same_k: bool) -> void:
	if _slash_flash_t > 0.0:
		_slash_flash_t = maxf(0.0, _slash_flash_t - dt)
	if _reflect_flash_t > 0.0:
		_reflect_flash_t = maxf(0.0, _reflect_flash_t - dt)

	# Le Duelliste-Compas arpente activement l'intérieur de l'anneau en se rapprochant du héros !
	var target_stride_r: float = 0.0
	if is_instance_valid(hero_ref):
		var rel_h: Vector2 = hero_ref.get_center_global_position() - arena_center
		if rel_h.length_squared() > 16.0:
			var hero_ang: float = rel_h.angle()
			var track_spd: float = 4.6 if state == "patrol" else 2.0
			_stride_angle = lerp_angle(_stride_angle, hero_ang, 1.0 - exp(-track_spd * dt))
		if engaged:
			if state == "wave_tele":
				target_stride_r = 72.0
			elif state == "telegraph":
				target_stride_r = 118.0
			else:
				target_stride_r = 156.0 + sin(time_acc * 2.4) * 14.0
		elif rel_h.length() < arena_radius * 1.05:
			target_stride_r = 115.0
	_stride_dist = lerpf(_stride_dist, target_stride_r, 1.0 - exp(-6.2 * dt))
	global_position = arena_center + Vector2.from_angle(_stride_angle) * _stride_dist

	# Onde concentrique sautable / parable sur tout l'anneau polaire
	if _wave_active:
		var wave_spd: float = 430.0 if phase == 2 else 370.0
		_wave_r += wave_spd * dt
		if not _wave_hit_done and is_instance_valid(hero_ref) and hero_ref.k_plane == 0:
			var hc: Vector2 = hero_ref.get_center_global_position()
			var hd: float = hc.distance_to(arena_center)
			if absf(hd - _wave_r) <= 18.0 and absf(hd - RING_R) <= 52.0:
				_wave_hit_done = true
				if hero_ref.try_parry_incoming(hc, 0):
					_wave_active = false
					apply_stun(1.25)
					take_damage(42, (arena_center - hc).normalized(), true, true)
					_emit_callout("PARADE! cos θ", COL_GOLD, true, Vector2(0.0, -88.0))
					if hub:
						hub.call("spawn_fx_ring", arena_center, _wave_r, 34.0, COL_GOLD, 0.36)
					return
				elif hub:
					var kb: Vector2 = (hc - arena_center).normalized() * 340.0
					hub.call("damage_hero", 1, kb, 0)
		if _wave_r > RING_R + 70.0:
			_wave_active = false

	if state == "telegraph":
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
		var wc_in := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.78)
		_arc(pts, cols, arena_center, _wave_r, 0.0, TAU, 36, wc)
		if _wave_r > 24.0:
			_arc(pts, cols, arena_center, _wave_r - 12.0, 0.0, TAU, 28, wc_in)
	elif state == "wave_tele" and _tele_u > 0.0:
		var tc := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.38 + _tele_u * 0.62)
		_arc(pts, cols, arena_center, lerpf(118.0, 44.0, _tele_u), 0.0, TAU, 24, tc)
	# Projections trigonométriques cos θ / sin θ reliant l'astrolabe au centre de l'anneau
	var c_to_boss: Vector2 = global_position - arena_center
	if c_to_boss.length_squared() > 100.0:
		var cos_p := Vector2(global_position.x, arena_center.y)
		var tc_proj := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.42)
		_push_dashed(pts, cols, arena_center, cos_p, 10.0, 8.0, tc_proj)
		_push_dashed(pts, cols, cos_p, global_position, 10.0, 8.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.48))
	# Télégraphe de diamètre tranchant + axe-miroir Phase 2 centrés sur arena_center
	if phase == 2:
		var md := Vector2.from_angle(_mirror_angle)
		_push(pts, cols, arena_center - md * (RING_R + 40.0), arena_center + md * (RING_R + 40.0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.82))
	if state == "telegraph" or _slash_flash_t > 0.0:
		var sd := Vector2.from_angle(_slash_angle)
		var tc_s := COL_WHITE if _slash_flash_t > 0.0 else Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.42 + _tele_u * 0.58)
		_push(pts, cols, arena_center - sd * (RING_R + 24.0), arena_center + sd * (RING_R + 24.0), tc_s)
		if phase == 2:
			var rsd := Vector2.from_angle(2.0 * _mirror_angle - _slash_angle)
			_push(pts, cols, arena_center - rsd * (RING_R + 24.0), arena_center + rsd * (RING_R + 24.0), tc_s)


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_TRI.lerp(COL_AMBER, 0.42))
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE
	var look := _get_look_dir_local()
	var center_rel: Vector2 = arena_center - global_position

	# 0. Aura optique Blender cyan-or derrière le Duelliste-Astrolabe
	_draw_optical_aura(Vector2.ZERO, 300.0, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.32 if phase == 1 else 0.46), time_acc * 0.25)

	# 1. Deux longues jambes de compas dorées articulées reliant le noyau duelliste au pivot central & à la jante !
	var foot_pivot: Vector2 = center_rel
	var foot_rim: Vector2 = center_rel + Vector2.from_angle(_stride_angle + sin(time_acc * 3.2) * 0.22) * RING_R
	for li in range(2):
		var target_f: Vector2 = foot_pivot if li == 0 else foot_rim
		var knee: Vector2 = target_f * 0.48 + Vector2(-target_f.y, target_f.x).normalized() * (34.0 if li == 0 else -34.0)
		var leg_c: Color = gcol if li == 0 else col
		# Cuisse blindée + pointe de compas acérée
		var d_up: Vector2 = (knee).normalized() if knee.length_squared() > 4.0 else Vector2.DOWN
		var p_up := Vector2(-d_up.y, d_up.x) * 10.0
		_draw_filled_tri(p_up, -p_up, knee, COL_OBSIDIAN)
		_draw_filled_tri(knee + p_up * 0.7, knee - p_up * 0.7, target_f, COL_OBSIDIAN_WARM)
		_push_glow_fg(Vector2.ZERO, knee, leg_c, 0.30)
		_push_glow_fg(knee, target_f, leg_c, 0.34)
		_push(_thin_pts, _thin_col, Vector2.ZERO, target_f, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.38))
		draw_circle(knee, 7.5, COL_OBSIDIAN)
		_arc_glow_fg(knee, 7.5, 0.0, TAU, 10, gcol, 0.24)
		# Pointe métallique brillante sur la jante / pivot
		_draw_filled_diamond(target_f, 7.0, 7.0, COL_GOLD if li == 0 else COL_WHITE)

	# 2. Lames-compas rotatives autour du pivot d'arène (harmonie circulaire)
	for ai in range(2):
		var a: float = _arm_a if ai == 0 else _arm_b
		var d := Vector2.from_angle(a)
		var tip_w: Vector2 = center_rel + d * RING_R
		_push(_thin_pts, _thin_col, center_rel, tip_w, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.42))
		_arc_glow_fg(center_rel, RING_R, a - 0.24, a + 0.24, 7, COL_TRI, 0.24)

	# 3. Torse-Astrolabe céleste couronné (obsidienne-cyan + rapporteur doré + épaulières)
	draw_circle(Vector2.ZERO, 52.0, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.14))
	draw_circle(Vector2.ZERO, 44.0, COL_OBSIDIAN)
	_arc_glow_fg(Vector2.ZERO, 44.0, 0.0, TAU, 22, gcol, 0.34)
	_arc_glow_fg(Vector2.ZERO, 56.0, _arm_a, _arm_a + 2.1, 14, col, 0.28)
	_arc_glow_fg(Vector2.ZERO, 56.0, _arm_a + PI, _arm_a + PI + 2.1, 14, COL_TRI, 0.28)
	# Crête d'astrolabe au sommet de la tête
	var crest_a: float = -PI * 0.5
	var cd_top := Vector2.from_angle(crest_a)
	_draw_filled_tri(cd_top * 42.0 + Vector2(-18.0, 6.0), cd_top * 42.0 + Vector2(18.0, 6.0), cd_top * 76.0, COL_OBSIDIAN)
	_push_glow_fg(cd_top * 42.0 + Vector2(-18.0, 6.0), cd_top * 76.0, gcol, 0.32)
	_push_glow_fg(cd_top * 42.0 + Vector2(18.0, 6.0), cd_top * 76.0, gcol, 0.32)

	if _reflect_flash_t > 0.0:
		var rf: float = clampf(_reflect_flash_t / 0.52, 0.0, 1.0)
		var rd := Vector2.from_angle(_mirror_angle + PI * 0.5)
		var rc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, rf)
		_push_glow_fg(center_rel + rd * (RING_R + 20.0), Vector2.ZERO, rc, 0.36)
		_push_glow_fg(center_rel - rd * (RING_R + 20.0), Vector2.ZERO, rc, 0.36)

	# 8 segments d'intégrité diégétiques en rose des vents (zéro barre UI)
	_draw_integrity_ring(68.0, 8, gcol)
	_draw_phase_pulse(94.0)
	_draw_stun_crown(88.0)
	_flush_batch_v3(2.9, 6.4)

	# 4. Visière de Duelliste + yeux perçants + formule e^{iθ}
	_draw_filled_quad(Vector2(-26.0, -14.0), Vector2(26.0, -14.0), Vector2(22.0, 4.0), Vector2(-22.0, 4.0), COL_VOID)
	_draw_avm_eyes(Vector2(0.0, -5.0), 11.0, 5.4, COL_TRI if phase == 1 else COL_AMBER_HOT, look, 0.35 + _tele_u * 0.65)
	_draw_glyph_centered(Vector2(0.0, 22.0), "e^{iθ}", 17, COL_GOLD if stun_timer > 0.0 else COL_WHITE)

	_end_draw_xform(use_xform)
