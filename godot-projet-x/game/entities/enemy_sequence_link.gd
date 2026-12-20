class_name EnemySequenceLink
extends EnemyBase

## 4. Maillon-Suite (105 PV = chaîne articulée de 3 glyphes reliés 1 — 2 — 3, 35 PV chacun).
## Ondule en vague, télégraphie 0.46 s une impulsion lumineuse le long de la chaîne puis tire une salve rythmée.
## Contres : [÷2] scinde la chaîne, retire l'armure et détruit 1 maillon (45 dmg + stun 1.65 s) ;
## [−] inverse sa phase d'onde et coupe la salve (42 dmg + stun 1.25 s).

var _split_broken: bool = false
var _burst_left: int = 0
var _burst_cd: float = 0.0
var _phase_sign: float = 1.0
var _tele_u: float = 0.0
var _aim_dir := Vector2.LEFT
var _nodes := PackedVector2Array()


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "sequence_link"
	max_hp = 105
	radius = 48.0
	engage_grace = 0.55
	_nodes.resize(3)


func reset_entity() -> void:
	_split_broken = false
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
		_burst_left = 0
		_tele_u = 0.0
		armor_mult = 1.25
		apply_stun(1.65)
		take_damage(45, dir, true, true)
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
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -3.0)
			hub.call("spawn_fx_ring", global_position, 14.0, 88.0, COL_GOLD, 0.34)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_ai(dt: float, same_k: bool) -> void:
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
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 35.0)), 0, 3)
	var wave_spd: float = 6.5 if state == "telegraph" else 3.2
	for i in range(3):
		var ox: float = (float(i) - 1.0) * (46.0 if _split_broken else 34.0)
		var oy: float = sin(time_acc * wave_spd * _phase_sign + float(i) * 1.15) * 12.0
		_nodes[i] = Vector2(ox, oy)

	if not _split_broken:
		for i in range(2):
			var lc: Color = COL_AMBER_HOT if (state == "telegraph" and i + 1 < lit) else (COL_GOLD if (i + 1 < lit) else COL_SCAR)
			_push(_fg_pts if state == "telegraph" else _thin_pts, _fg_col if state == "telegraph" else _thin_col, _nodes[i], _nodes[i + 1], lc)
	else:
		for i in range(2):
			_push_dashed(_thin_pts, _thin_col, _nodes[i], _nodes[i + 1], 5.0, 7.0, COL_SCAR)

	for i in range(3):
		var p: Vector2 = _nodes[i]
		var r: float = 12.0 + float(i) * 2.5
		if state == "telegraph" and i < lit:
			r += 2.2 * sin(_tele_u * PI)
		var c: Color = col if i < lit else COL_SCAR
		var tp: PackedVector2Array = _fg_pts if i < lit else _thin_pts
		var tc: PackedColorArray = _fg_col if i < lit else _thin_col
		_push(tp, tc, p + Vector2(-r, -r), p + Vector2(r, -r), c)
		_push(tp, tc, p + Vector2(r, -r), p + Vector2(r, r), c)
		_push(tp, tc, p + Vector2(r, r), p + Vector2(-r, r), c)
		_push(tp, tc, p + Vector2(-r, r), p + Vector2(-r, -r), c)
		# Petits traits 1, 2, 3 à l'intérieur
		if i < lit:
			for b in range(i + 1):
				var bx: float = p.x + (float(b) - float(i) * 0.5) * 5.0
				_push(_thin_pts, _thin_col, Vector2(bx, p.y - 4.5), Vector2(bx, p.y + 4.5), COL_WHITE)

	if state == "telegraph" and _tele_u > 0.0:
		var tc_line := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35 + _tele_u * 0.65)
		_push_dashed(_thin_pts, _thin_col, _aim_dir * 30.0, _aim_dir * 320.0, 14.0, 10.0, tc_line, time_acc * 140.0)

	_draw_stun_crown(56.0)
	_flush_batch(2.15)
