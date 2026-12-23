class_name BossRecurrenceSigma
extends BossBase

## Boss 5 (Sud-Ouest — Suites & Fractales) : La Récurrence (Σ / φ) — 520 PV.
## Wyrm de Fibonacci or & corail : tête de dragon cornue Σ féroce, 5 segments d'armure obsidienne
## numérotés (5—3—2—1—1) qui se fissurent sous [÷2] / [−], et crocs-satellites en Phase 2 !
## Phase 1 (100→50 %) : récurrence cumulative (vague courte -> onde large -> combinée, notes doriennes).
## Phase 2 (50→0 %)   : détache 2 segments en crocs-satellites autonomes avant réassemblage ;
## Contres Maths : [÷2] (`Σ ÷ 2!`), [−] (`F(n) − F(n−1)!`), [+] (`Σ + 1!`) -> 85 dmg + stun 2.1 s !

const SEG_SIZES := [38.0, 31.0, 26.0, 22.0, 18.0]
const FIB_NUMS := ["5", "3", "2", "1", "1"]
const FIB_BURST := [1, 1, 2, 3, 5]

var _segs := PackedVector2Array()
var _sat_pos := PackedVector2Array()
var _attack_idx: int = 0
var _attack_pattern: int = 0 # 0: vague courte, 1: onde large, 2: combinée
var _burst_left: int = 0
var _burst_cd: float = 0.0
var _note_step: int = 0
var _broken_t: float = 0.0
var _detached_t: float = 0.0
var _sat_fire_cd: float = 0.0
var _link_dmg_accum: int = 0
var _tele_u: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "recurrence_sigma"
	boss_name = "LA RÉCURRENCE Σ"
	boss_subtitle = "Wyrm de Fibonacci"
	max_hp = 520
	radius = 98.0
	target_zoom = 0.56
	hits_all_k_planes = false
	_segs.resize(5)
	_sat_pos.resize(2)


func reset_entity() -> void:
	if _segs.size() != 5:
		_segs.resize(5)
	if _sat_pos.size() != 2:
		_sat_pos.resize(2)
	for i in range(5):
		_segs[i] = Vector2(float(i) * -52.0, 0.0)
	_sat_pos[0] = Vector2(-140.0, -70.0)
	_sat_pos[1] = Vector2(140.0, -70.0)
	_attack_idx = 0
	_attack_pattern = 0
	_burst_left = 0
	_burst_cd = 0.0
	_note_step = 0
	_broken_t = 0.0
	_detached_t = 0.0
	_sat_fire_cd = 0.0
	_link_dmg_accum = 0
	_tele_u = 0.0
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_burst_left = 0
	_detached_t = 0.0
	_broken_t = 0.0
	_tele_u = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_burst_left = 0
	_tele_u = 0.0
	if new_phase == 2:
		_emit_callout("φ = 1.618...", COL_GOLD, true, Vector2(0.0, -96.0))
		_trigger_satellite_detach()


func _trigger_satellite_detach() -> void:
	_detached_t = 3.8
	_sat_fire_cd = 1.15
	_sat_pos[0] = _segs[3]
	_sat_pos[1] = _segs[4]
	if hub:
		hub.call("spawn_fx_ring", global_position + _segs[3], 12.0, 74.0, MathField.COL_SEQ, 0.36)
		hub.call("spawn_fx_ring", global_position + _segs[4], 12.0, 74.0, COL_GOLD, 0.36)


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive and phase == 1 and get_hp_ratio() <= 0.50:
		_enter_phase(2)
	elif alive and phase == 2 and _detached_t <= 0.0 and _broken_t <= 0.0:
		_link_dmg_accum += dealt
		if _link_dmg_accum >= 115:
			_link_dmg_accum = 0
			_trigger_satellite_detach()
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "div2" or kind == "minus" or kind == "plus":
		_broken_t = 2.8
		_detached_t = 0.0
		_burst_left = 0
		_tele_u = 0.0
		apply_stun(2.1)
		take_damage(85, dir, true, true)
		var lbl: String = "Σ ÷ 2!" if kind == "div2" else ("F(n) − F(n−1)!" if kind == "minus" else "Σ + 1!")
		_emit_callout(lbl, MathField.COL_SEQ if kind == "div2" else COL_GOLD, true, Vector2(0.0, -94.0))
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 220.0, MathField.COL_SEQ, 0.48)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	if _broken_t > 0.0:
		_broken_t = maxf(0.0, _broken_t - dt)
	_update_serpent_kinematics(dt * 0.25)


func _update_serpent_kinematics(dt_scale_time: float) -> void:
	var spd: float = 1.02 if phase == 1 else 1.48
	var t_cur: float = time_acc * spd
	var intro_u: float = get_intro_progress()
	var amp_x: float = 215.0 * intro_u
	var amp_y: float = 82.0 * intro_u
	global_position = arena_center + Vector2(cos(t_cur) * amp_x, -42.0 + sin(t_cur * 1.6) * amp_y)

	for i in range(5):
		var seg_unfold: float = clampf((intro_u - float(i) * 0.14) / 0.35, 0.0, 1.0)
		var ph: float = t_cur - float(i) * 0.42 * seg_unfold
		var world_s := arena_center + Vector2(cos(ph) * amp_x, -42.0 + sin(ph * 1.6) * amp_y)
		var target_rel: Vector2 = world_s - global_position
		if _detached_t > 0.0 and i >= 3:
			var si: int = i - 3
			var ang: float = time_acc * (2.2 if si == 0 else -2.0) + float(si) * PI
			var orbit_t := Vector2(cos(ang) * 168.0, sin(ang) * 94.0)
			_sat_pos[si] = _sat_pos[si].lerp(orbit_t, 1.0 - exp(-5.0 * maxf(0.016, dt_scale_time)))
			_segs[i] = _sat_pos[si]
		else:
			_segs[i] = target_rel


func _step_ai(dt: float, _same_k: bool) -> void:
	if _broken_t > 0.0:
		_broken_t = maxf(0.0, _broken_t - dt)
	if _detached_t > 0.0:
		_detached_t = maxf(0.0, _detached_t - dt)

	_update_serpent_kinematics(dt)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt) or _tick_phase_grace(dt):
		return

	if _detached_t > 0.0 and _broken_t <= 0.0:
		_sat_fire_cd -= dt
		if _sat_fire_cd <= 0.0 and hub:
			_sat_fire_cd = 1.35
			var si: int = int(time_acc * 2.0) % 2
			var sat_w: Vector2 = global_position + _sat_pos[si]
			var sd: Vector2 = (hero_ref.get_center_global_position() - sat_w).normalized()
			hub.call("spawn_projectile", sat_w, sd * 480.0, 0, false, 24.0)
			hub.call("play_sfx", "note_%d" % (3 + si), -3.8)

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				_attack_idx += 1
				_attack_pattern = _attack_idx % 3
				_note_step = 0
				state = "telegraph"
				_begin_telegraph(0.48, false, -3.2)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if telegraph_t <= 0.0:
				if _attack_pattern == 0:
					_burst_left = 2 if phase == 1 else 3
				elif _attack_pattern == 1:
					_burst_left = 1
				else:
					_burst_left = int(FIB_BURST[_attack_idx % 5]) if phase == 2 else 3
				_burst_cd = 0.02
				state = "burst"
		"burst":
			_burst_cd -= dt
			if _burst_cd <= 0.0:
				_burst_left -= 1
				_burst_cd = 0.21
				if hub:
					var d: Vector2 = (hero_ref.get_center_global_position() - global_position).normalized()
					if _attack_pattern == 1 or (_attack_pattern == 2 and _note_step == 0):
						for k in range(-1, 2):
							hub.call("spawn_projectile", global_position + d * 36.0, d.rotated(float(k) * 0.28) * 560.0, 0, false, 30.0)
					else:
						var jitter: float = (float(_note_step % 3) - 1.0) * 0.08
						hub.call("spawn_projectile", global_position + d * 36.0, d.rotated(jitter) * 610.0, 0, false, 30.0)
					hub.call("play_sfx", "note_%d" % (_note_step % 5), -3.2)
				_note_step += 1
				if _burst_left <= 0:
					state = "patrol"
					cooldown = 1.32 if phase == 2 else 1.62


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(MathField.COL_SEQ.lerp(COL_AMBER, 0.25))
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE
	var lit: int = clampi(int(ceil(get_hp_ratio() * 5.0)), 0, 5)
	var look := _get_look_dir_local()
	var h: Vector2 = _segs[0]

	# 0. Aura optique Blender or-corail autour de la tête du Wyrm
	_draw_optical_aura(h, 290.0, Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.34 if phase == 1 else 0.48), time_acc * 0.20)

	# 1. Colonne vertébrale lumineuse reliant les 5 écailles (ou fissurée par ÷2 / −)
	for i in range(4):
		var link_detached: bool = _broken_t > 0.0 or (_detached_t > 0.0 and i >= 2)
		if link_detached:
			_push_dashed(_thin_pts, _thin_col, _segs[i], _segs[i + 1], 8.0, 9.0, COL_SCAR)
		else:
			var lc: Color = COL_AMBER_HOT if (state == "telegraph" and i + 1 < lit) else (gcol if i + 1 < lit else COL_SCAR)
			_push_glow_fg(_segs[i], _segs[i + 1], lc, 0.26)

	# 2. 4 segments de corps blindés Fibonacci (3—2—1—1) du fond vers la tête !
	for rev_i in range(4):
		var i: int = 4 - rev_i
		var p: Vector2 = _segs[i]
		var r: float = float(SEG_SIZES[i])
		var pulse_hit: bool = false
		if state == "telegraph" and _tele_u > 0.0:
			var wave_idx: float = lerpf(4.2, -0.2, _tele_u)
			if absf(float(i) - wave_idx) < 0.75:
				r += 6.0
				pulse_hit = true
		var alive_seg: bool = i < lit
		var is_sat: bool = _detached_t > 0.0 and i >= 3
		var c: Color = COL_AMBER_HOT if (pulse_hit and alive_seg) else ((COL_GOLD if is_sat else col) if alive_seg else COL_SCAR)
		var seg_dir: Vector2 = (_segs[i - 1] - p).normalized() if (_segs[i - 1] - p).length_squared() > 4.0 else Vector2.RIGHT
		var seg_perp := Vector2(-seg_dir.y, seg_dir.x)

		if alive_seg:
			# Écaille hexagonale obsidienne-corail + crête dorsale de dragon
			_draw_filled_reg_poly(p, r, 6, seg_dir.angle(), COL_OBSIDIAN_WARM)
			# Pointes / nageoires de wyrm sur les flancs
			var fin_l: Vector2 = p + seg_perp * (r + 12.0) - seg_dir * 8.0
			var fin_r: Vector2 = p - seg_perp * (r + 12.0) - seg_dir * 8.0
			_draw_filled_tri(p + seg_perp * (r * 0.65), fin_l, p - seg_dir * (r * 0.7), Color(col.r, col.g, col.b, 0.25))
			_draw_filled_tri(p - seg_perp * (r * 0.65), fin_r, p - seg_dir * (r * 0.7), Color(col.r, col.g, col.b, 0.25))
			_push_glow_fg(p + seg_perp * (r * 0.65), fin_l, gcol, 0.24)
			_push_glow_fg(p - seg_perp * (r * 0.65), fin_r, gcol, 0.24)
			# Contour de l'armure
			var step_a: float = TAU / 6.0
			var base_a: float = seg_dir.angle()
			for vi in range(6):
				var va := p + Vector2.from_angle(base_a + float(vi) * step_a) * r
				var vb := p + Vector2.from_angle(base_a + float(vi + 1) * step_a) * r
				_push_glow_fg(va, vb, c, 0.30)
			# Fissures lumineuses si la récurrence est brisée par [÷2] ou [−] !
			if _broken_t > 0.0:
				_push(_thin_pts, _thin_col, p + Vector2(-r * 0.55, -r * 0.4), p + Vector2(r * 0.15, 0.0), COL_WHITE)
				_push(_thin_pts, _thin_col, p + Vector2(r * 0.15, 0.0), p + Vector2(r * 0.55, r * 0.45), COL_GOLD)
			# Crocs-satellites orbitants en Phase 2
			if is_sat:
				_arc_glow_fg(p, r + 9.0, time_acc * 3.5, time_acc * 3.5 + 3.8, 10, COL_GOLD, 0.28)
		else:
			_push_diamond(_thin_pts, _thin_col, p, r * 0.85, r * 0.85, COL_SCAR)

	# 3. Tête de Dragon-Wyrm cornue Σ féroce (segment 0) !
	var hr: float = float(SEG_SIZES[0]) + (5.0 * sin(_tele_u * PI) if state == "telegraph" else 0.0)
	var jaw_open: float = (10.0 * _tele_u) if state == "telegraph" else (8.0 if state == "burst" else 0.0)
	# Crâne de dragon obsidienne + mâchoire inférieure articulée
	_draw_filled_diamond(h, hr * 1.15, hr * 0.92, COL_OBSIDIAN_WARM)
	_draw_filled_tri(h + Vector2(-28.0, 14.0), h + Vector2(28.0, 14.0), h + Vector2(0.0, hr + 12.0 + jaw_open), COL_OBSIDIAN)
	_push_diamond_glow(h, hr * 1.15, hr * 0.92, col, 0.36)
	# Deux grandes cornes dorées balayées vers le haut
	var horn_l0 := h + Vector2(-24.0, -24.0)
	var horn_l1 := h + Vector2(-56.0, -64.0)
	var horn_l2 := h + Vector2(-10.0, -34.0)
	var horn_r0 := h + Vector2(24.0, -24.0)
	var horn_r1 := h + Vector2(56.0, -64.0)
	var horn_r2 := h + Vector2(10.0, -34.0)
	_draw_filled_tri(horn_l0, horn_l1, horn_l2, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.30))
	_draw_filled_tri(horn_r0, horn_r1, horn_r2, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.30))
	_push_glow_fg(horn_l0, horn_l1, gcol, 0.34)
	_push_glow_fg(horn_l2, horn_l1, gcol, 0.28)
	_push_glow_fg(horn_r0, horn_r1, gcol, 0.34)
	_push_glow_fg(horn_r2, horn_r1, gcol, 0.28)
	# Crocs de mâchoire brillants
	_push_glow_fg(h + Vector2(-18.0, 18.0), h + Vector2(-12.0, 32.0 + jaw_open), COL_WHITE, 0.26)
	_push_glow_fg(h + Vector2(18.0, 18.0), h + Vector2(12.0, 32.0 + jaw_open), COL_WHITE, 0.26)

	if state == "telegraph" and _tele_u > 0.0:
		_arc_glow_fg(h, lerpf(74.0, 44.0, _tele_u), 0.0, TAU, 16, COL_GOLD, 0.32)

	_draw_phase_pulse(102.0)
	_draw_stun_crown(84.0)
	_flush_batch_v3(3.0, 6.6)

	# 4. Yeux de dragon féroces + glyphe Σ monumental + chiffres Fibonacci (3, 2, 1, 1) sur le corps !
	_draw_avm_eyes(h + Vector2(0.0, -8.0), 14.0, 5.6, COL_GOLD if state == "burst" else MathField.COL_SEQ, look, 0.45 + _tele_u * 0.55)
	_draw_glyph_centered(h + Vector2(0.0, 16.0), "Σ", 22, COL_WHITE)
	for i in range(1, 5):
		if i < lit:
			_draw_glyph_centered(_segs[i], str(FIB_NUMS[i]), 18 if i <= 2 else 15, COL_GOLD if (_detached_t > 0.0 and i >= 3) else COL_WHITE)

	_end_draw_xform(use_xform)
