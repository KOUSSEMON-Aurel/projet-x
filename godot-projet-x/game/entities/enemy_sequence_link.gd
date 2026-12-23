class_name EnemySequenceLink
extends EnemyBase

## 4. Number-Caterpillar / Maillon-Suite (1—2—3) — 105 PV = 3 médaillons numérotés reliés.
## Chenille mathématique vive à pattes animées, antennes et regard malicieux.
## Contres : [÷2] tranche la chaîne avec une barre de fraction lumineuse (`÷2 | SCINDÉ!`, 45 dmg + stun 1.65 s) ;
## [−] inverse la phase de son onde (`−(−x) = +x`, 42 dmg + stun 1.25 s).

var _split_broken: bool = false
var _slice_flash_t: float = 0.0
var _burst_left: int = 0
var _burst_cd: float = 0.0
var _phase_sign: float = 1.0
var _tele_u: float = 0.0
var _aim_dir := Vector2.LEFT
var _nodes := PackedVector2Array()


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "sequence_link"
	max_hp = 105
	radius = 50.0
	engage_grace = 0.55
	_nodes.resize(3)


func reset_entity() -> void:
	_split_broken = false
	_slice_flash_t = 0.0
	_burst_left = 0
	_burst_cd = 0.0
	_phase_sign = 1.0
	_tele_u = 0.0
	_aim_dir = Vector2.LEFT
	if _nodes.size() != 3:
		_nodes.resize(3)
	super.reset_entity()
	armor_mult = 0.72
	cooldown = 1.55


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "div2":
		_split_broken = true
		_slice_flash_t = 1.25
		_burst_left = 0
		_tele_u = 0.0
		armor_mult = 1.25
		apply_stun(1.65)
		take_damage(45, dir, true, true)
		_emit_callout("÷2 | SCINDÉ!", COL_TRI, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 100.0, COL_TRI, 0.38)
		return true
	if kind == "minus":
		_phase_sign = -_phase_sign
		_burst_left = 0
		_tele_u = 0.0
		apply_stun(1.25)
		take_damage(42, dir, true, true)
		_emit_callout("−(−x) = +x", COL_GOLD, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -3.0)
			hub.call("spawn_fx_ring", global_position, 14.0, 88.0, COL_GOLD, 0.34)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	if _slice_flash_t > 0.0:
		_slice_flash_t = maxf(0.0, _slice_flash_t - dt)


func _step_ai(dt: float, same_k: bool) -> void:
	if _slice_flash_t > 0.0:
		_slice_flash_t = maxf(0.0, _slice_flash_t - dt)
	global_position = spawn_pos + Vector2(sin(time_acc * 1.1 * _phase_sign) * 55.0, cos(time_acc * 2.0) * 18.0)
	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_burst_left = 0
		_tele_u = 0.0
		_clear_telegraph()
		_was_in_range = false
		return

	var to_h: Vector2 = hero_ref.get_center_global_position() - global_position
	var dist: float = to_h.length()
	if not _check_approach_grace(dist, 700.0):
		state = "patrol"
		_burst_left = 0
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
				_begin_telegraph(0.46, true, -5.0)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			if _tele_u < 0.50 and dist > 1.0:
				_aim_dir = _aim_dir.lerp(to_h / dist, 1.0 - exp(-10.0 * dt)).normalized()
			windup_off = Vector2(0.0, -9.0 * sin(_tele_u * PI))
			squash_val = -0.10 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				var links: int = clampi(int(ceil(float(hp) / 35.0)), 1, 3)
				_burst_left = 1 if _split_broken else links
				_burst_cd = 0.02
				squash_vel += 2.6
				state = "burst"
		"burst":
			_burst_cd -= dt
			if _burst_cd <= 0.0:
				_burst_left -= 1
				_burst_cd = 0.24
				if dist > 1.0:
					_aim_dir = _aim_dir.lerp(to_h / dist, 0.35).normalized()
				if hub:
					hub.call("spawn_projectile", global_position + _aim_dir * 26.0, _aim_dir * 550.0, k_plane, false, 22.0)
					hub.call("play_world_sfx", "fire", global_position, -5.0)
				if _burst_left <= 0:
					state = "patrol"
					cooldown = 2.05


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 35.0)), 0, 3)
	var wave_spd: float = 6.5 if state == "telegraph" else 3.4
	var look := _get_look_dir_local()

	for i in range(3):
		var ox: float = (float(i) - 1.0) * (50.0 if _split_broken else 37.0)
		var oy: float = sin(time_acc * wave_spd * _phase_sign + float(i) * 1.15) * 12.0
		_nodes[i] = Vector2(ox, oy)

	# 1. Chaîne lumineuse reliant les médaillons (ou tranchée par ÷2 !)
	if not _split_broken:
		for i in range(2):
			var lc: Color = COL_AMBER_HOT if (state == "telegraph" and i + 1 < lit) else (COL_GOLD if (i + 1 < lit) else COL_SCAR)
			_push_glow_fg(_nodes[i], _nodes[i + 1], lc, 0.24)
	else:
		for i in range(2):
			_push_dashed(_thin_pts, _thin_col, _nodes[i], _nodes[i + 1], 5.0, 7.0, COL_SCAR)
		# Barre de fraction lumineuse tranchant la chenille en deux !
		if _slice_flash_t > 0.0:
			var sa: float = clampf(_slice_flash_t / 1.25, 0.0, 1.0)
			var mid_s := (_nodes[0] + _nodes[1]) * 0.5
			_push_glow_fg(mid_s + Vector2(-4.0, -34.0), mid_s + Vector2(4.0, 34.0), Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, sa), 0.38)
			_push(_thin_pts, _thin_col, mid_s + Vector2(-18.0, 0.0), mid_s + Vector2(18.0, 0.0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, sa))

	# 2. 3 médaillons obsidienne pleins + petites pattes gigotantes + antennes sur la tête
	for i in range(3):
		var p: Vector2 = _nodes[i]
		var r: float = 17.5 - float(i) * 1.2
		if state == "telegraph" and i < lit:
			r += 2.6 * sin(_tele_u * PI)
		var is_lit: bool = i < lit
		var c: Color = col if is_lit else COL_SCAR

		if is_lit:
			draw_circle(p, r + 3.0, Color(c.r, c.g, c.b, 0.16))
			draw_circle(p, r, COL_OBSIDIAN_WARM if i == 0 else COL_OBSIDIAN)
			_arc_glow_fg(p, r, 0.0, TAU, 14, c, 0.28)
			# Petites pattes de chenille animées sous chaque médaillon vivant
			var leg_w: float = sin(time_acc * 9.5 + float(i) * 1.6) * 5.0
			_push(_fg_pts, _fg_col, p + Vector2(-5.0, r - 2.0), p + Vector2(-8.0 + leg_w, r + 9.0), COL_GOLD)
			_push(_fg_pts, _fg_col, p + Vector2(5.0, r - 2.0), p + Vector2(8.0 - leg_w, r + 9.0), COL_GOLD)
		else:
			_arc(_thin_pts, _thin_col, p, r * 0.85, 0.0, TAU, 10, COL_SCAR)

	# Antennes vives sur le médaillon de tête (0)
	if lit >= 1:
		var h: Vector2 = _nodes[0]
		var ant_sway: float = sin(time_acc * 6.0) * 4.0
		var a_l := h + Vector2(-11.0 + ant_sway, -28.0)
		var a_r := h + Vector2(5.0 + ant_sway, -29.0)
		_push_glow_fg(h + Vector2(-6.0, -15.0), a_l, COL_GOLD, 0.22)
		_push_glow_fg(h + Vector2(3.0, -15.0), a_r, COL_GOLD, 0.22)
		draw_circle(a_l, 2.8, COL_GOLD)
		draw_circle(a_r, 2.8, COL_GOLD)

	if state == "telegraph" and _tele_u > 0.0:
		var tc_line := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.40 + _tele_u * 0.60)
		_push_dashed(_thin_pts, _thin_col, _aim_dir * 30.0, _aim_dir * 320.0, 14.0, 10.0, tc_line, time_acc * 140.0)

	_draw_stun_crown(58.0)
	_flush_batch_v3(2.6, 5.6)

	# 3. Yeux expressifs sur la tête + chiffres 1, 2, 3 calligraphiques dans chaque médaillon
	if lit >= 1:
		_draw_avm_eyes(_nodes[0] + Vector2(0.0, -6.5), 5.5, 3.4, COL_AMBER_HOT, look, 0.15 + _tele_u * 0.75)
	for i in range(3):
		if i < lit:
			var y_off: float = 5.5 if i == 0 else 1.0
			var fsz: int = 13 if i == 0 else 16
			_draw_glyph_centered(_nodes[i] + Vector2(0.0, y_off), str(i + 1), fsz, COL_GOLD if stun_timer > 0.0 else COL_WHITE)

	_end_draw_xform(use_xform)
