class_name BossRecurrenceSigma
extends BossBase

## Boss 5 (Sud-Ouest — Suites & Fractales) : La Récurrence Σ (520 PV).
## S'assemble en direct en colosse-serpent articulé de 5 maillons Fibonacci (5—3—2—1—1) mené par Σ.
## Phase 1 (100→50 %) : récurrence cumulative lisible (vague courte -> onde large -> combinaison vague + onde)
##                      rythmée par les notes pentatoniques doriennes (note_0..note_4).
## Phase 2 (50→0 %)   : briser un palier détache 2 maillons en satellites autonomes avant réassemblage ;
##                      lancer [÷2], [−] ou [+] brise sa récurrence (85 dmg + stun 2.1 s) !

const SEG_SIZES := [34.0, 27.0, 22.0, 18.0, 15.0]
const FIB_TICKS := [5, 3, 2, 1, 1]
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
	boss_subtitle = "Serpent de Fibonacci"
	max_hp = 520
	radius = 96.0
	target_zoom = 0.56
	_segs.resize(5)
	_sat_pos.resize(2)


func reset_entity() -> void:
	if _segs.size() != 5:
		_segs.resize(5)
	if _sat_pos.size() != 2:
		_sat_pos.resize(2)
	for i in range(5):
		_segs[i] = Vector2(float(i) * -48.0, 0.0)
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
		# Assemblage en direct 1 -> 1 -> 2 -> 3 -> 5 pendant l'intro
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

	# Satellites autonomes détachés en Phase 2 (1 tir parable espacé)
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
						# Onde large en éventail (3 lances)
						for k in range(-1, 2):
							hub.call("spawn_projectile", global_position + d * 36.0, d.rotated(float(k) * 0.28) * 560.0, 0, false, 30.0)
					else:
						# Vague courte ciblée
						var jitter: float = (float(_note_step % 3) - 1.0) * 0.08
						hub.call("spawn_projectile", global_position + d * 36.0, d.rotated(jitter) * 610.0, 0, false, 30.0)
					hub.call("play_sfx", "note_%d" % (_note_step % 5), -3.2)
				_note_step += 1
				if _burst_left <= 0:
					state = "patrol"
					cooldown = 1.32 if phase == 2 else 1.62


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(MathField.COL_SEQ.lerp(COL_AMBER, 0.35))
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE
	var lit: int = clampi(int(ceil(get_hp_ratio() * 5.0)), 0, 5)

	# Liens de colonne vertébrale (ou liens brisés en pointillés quand fracturé/détaché)
	for i in range(4):
		var link_detached: bool = _broken_t > 0.0 or (_detached_t > 0.0 and i >= 2)
		if link_detached:
			_push_dashed(_thin_pts, _thin_col, _segs[i], _segs[i + 1], 8.0, 9.0, COL_SCAR)
		else:
			var lc: Color = COL_AMBER_HOT if (state == "telegraph" and i + 1 < lit) else (gcol if i + 1 < lit else COL_SCAR)
			_push(_fg_pts if state == "telegraph" else _thin_pts, _fg_col if state == "telegraph" else _thin_col, _segs[i], _segs[i + 1], lc)

	# 5 segments Fibonacci articulés (intégrité diégétique directe sur les 5 maillons, zéro UI)
	for i in range(5):
		var p: Vector2 = _segs[i]
		var r: float = float(SEG_SIZES[i])
		# Impulsion lumineuse qui remonte de la queue (4) vers la tête Σ (0) pendant le télégraphe
		var pulse_hit: bool = false
		if state == "telegraph" and _tele_u > 0.0:
			var wave_idx: float = lerpf(4.2, -0.2, _tele_u)
			if absf(float(i) - wave_idx) < 0.75:
				r += 5.5
				pulse_hit = true
		var alive_seg: bool = i < lit
		var c: Color = COL_AMBER_HOT if (pulse_hit and alive_seg) else (col if alive_seg else COL_SCAR)
		var dst_p: PackedVector2Array = _fg_pts if alive_seg else _thin_pts
		var dst_c: PackedColorArray = _fg_col if alive_seg else _thin_col
		_push_diamond(dst_p, dst_c, p, r, r, c)

		# Encoches internes Fibonacci (1, 1, 2, 3) dans les 4 maillons de corps
		if i > 0 and alive_seg:
			var ticks: int = int(FIB_TICKS[i])
			for t in range(ticks):
				var tx: float = p.x + (float(t) - float(ticks - 1) * 0.5) * 4.5
				_push(_thin_pts, _thin_col, Vector2(tx, p.y - 5.0), Vector2(tx, p.y + 5.0), COL_GOLD if _detached_t > 0.0 and i >= 3 else COL_WHITE)

	# Glyphe Σ monumental dans le maillon de tête
	var h: Vector2 = _segs[0]
	_push(_fg_pts, _fg_col, h + Vector2(13.0, -15.0), h + Vector2(-13.0, -15.0), COL_WHITE)
	_push(_fg_pts, _fg_col, h + Vector2(-13.0, -15.0), h + Vector2(5.0, 0.0), COL_WHITE)
	_push(_fg_pts, _fg_col, h + Vector2(5.0, 0.0), h + Vector2(-13.0, 15.0), COL_WHITE)
	_push(_fg_pts, _fg_col, h + Vector2(-13.0, 15.0), h + Vector2(13.0, 15.0), COL_WHITE)

	# Couronne dorée Fibonacci autour de la tête pendant le télégraphe
	if state == "telegraph" and _tele_u > 0.0:
		_arc(_thin_pts, _thin_col, h, lerpf(64.0, 38.0, _tele_u), 0.0, TAU, 16, COL_GOLD)

	_draw_phase_pulse(98.0)
	_draw_stun_crown(76.0)
	_flush_batch(2.25)
