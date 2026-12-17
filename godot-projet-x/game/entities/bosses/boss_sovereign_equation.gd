class_name AtlasBossSovereignEquation
extends BossBase

## Boss 1 (Ouest — Algèbre) : L'Équation Souveraine (420 PV).
## Deux membres symétriques (+ gauche, − droite) articulés autour d'un monumental '=' horizontal doré.
## Phase 1 (100→55 %) : Équilibre (frapper un côté penche la balance '=' et déclenche une compensation).
## Phase 2 (55→0 %)   : Transposition (les termes sautent par-dessus '=' en inversant leur signe + ondes sur l'axe-corde).
## Contre Maths : [−] déséquilibre massivement '=' (75 dmg + stun 2.2 s) ; [=] transfère les dégâts (×1.5).

var _tilt: float = 0.0
var _target_tilt: float = 0.0
var _swapped: bool = false
var _transpose_t: float = 0.0
var _attack_idx: int = 0
var _tele_side: int = 1
var _tele_u: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "sovereign_equation"
	boss_name = "L'ÉQUATION SOUVERAINE"
	boss_subtitle = "Gardien de l'Équilibre"
	max_hp = 420
	radius = 120.0
	target_zoom = 0.62


func reset_entity() -> void:
	_tilt = 0.0
	_target_tilt = 0.0
	_swapped = false
	_transpose_t = 0.0
	_attack_idx = 0
	_tele_u = 0.0
	super.reset_entity()


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	if from_dir.x != 0.0:
		_target_tilt = clampf(_target_tilt + signf(from_dir.x) * 0.24, -0.45, 0.45)
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive and phase == 1 and get_hp_ratio() <= 0.55:
		_enter_phase(2)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_target_tilt = 0.48 if _target_tilt <= 0.0 else -0.48
		apply_stun(2.2)
		take_damage(75, dir, true, true)
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 175.0, COL_GOLD, 0.45)
		return true
	if kind == "equal":
		take_damage(55, dir, true, true)
		_target_tilt = 0.0
		if hub:
			hub.call("spawn_fx_ring", global_position, 22.0, 160.0, COL_GOLD, 0.42)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_ai(dt: float, _same_k: bool) -> void:
	_tilt = lerpf(_tilt, _target_tilt, 1.0 - exp(-5.0 * dt))
	_target_tilt = move_toward(_target_tilt, 0.0, 0.08 * dt)
	if _transpose_t > 0.0:
		_transpose_t = maxf(0.0, _transpose_t - dt)
	global_position = arena_center + Vector2(sin(time_acc * 0.7) * 28.0, cos(time_acc * 1.1) * 14.0)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt):
		return

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				_attack_idx += 1
				if phase == 2 and _attack_idx % 2 == 0:
					state = "transpose"
					state_timer = 0.65
					_transpose_t = 0.65
					_swapped = not _swapped
					if hub:
						hub.call("play_sfx", "telegraph", -3.2)
				else:
					state = "telegraph"
					state_timer = 0.48
					_tele_side = -1 if _tilt > 0.0 else 1
					if hub:
						hub.call("play_sfx", "telegraph", -3.5)
		"telegraph":
			state_timer -= dt
			_tele_u = 1.0 - clampf(state_timer / 0.48, 0.0, 1.0)
			if state_timer <= 0.0:
				if hub:
					var origin := global_position + Vector2(float(_tele_side) * 155.0, sin(_tilt) * float(_tele_side) * 90.0)
					var to_h := (hero_ref.get_center_global_position() - origin).normalized()
					# Salve asymétrique quand la balance penche
					var spreads: Array = [-0.14, 0.0, 0.14]
					if absf(_tilt) > 0.14:
						spreads = [-0.24, -0.09, 0.0, 0.13] if _tilt > 0.0 else [-0.13, 0.0, 0.09, 0.24]
					for sp in spreads:
						var d := to_h.rotated(float(sp))
						hub.call("spawn_projectile", origin, d * (660.0 if phase == 2 else 550.0), 0, false, 30.0)
					# Onde propagée sur l'axe-corde (à sauter)
					var shock_dir: float = signf(hero_ref.global_position.x - arena_center.x)
					if shock_dir == 0.0:
						shock_dir = 1.0
					hub.call("spawn_projectile", Vector2(arena_center.x + float(_tele_side) * 150.0, -56.0), Vector2(shock_dir * 510.0, 0.0), 0, false, 42.0)
					if geometry_ref:
						geometry_ref.pluck_at(Vector2(arena_center.x + float(_tele_side) * 180.0, -40.0), 0, 360.0, 110.0)
					hub.call("play_sfx", "fire", -2.8)
				state = "patrol"
				cooldown = 1.05 if phase == 2 else 1.45
		"transpose":
			state_timer -= dt
			if state_timer <= 0.0:
				if hub:
					for sx in [-1.0, 1.0]:
						hub.call("spawn_projectile", Vector2(arena_center.x, -68.0), Vector2(float(sx) * 620.0, 0.0), 0, false, 38.0)
					if geometry_ref:
						geometry_ref.pluck_at(Vector2(arena_center.x, -40.0), 0, 420.0, 140.0)
					hub.call("play_sfx", "fire", -2.4)
				state = "patrol"
				cooldown = 1.25


func _get_term_pos(is_left_orig: bool) -> Vector2:
	var s: float = (-1.0 if is_left_orig else 1.0) * (-1.0 if _swapped else 1.0)
	var arc_y: float = 0.0
	if _transpose_t > 0.0:
		var u: float = 1.0 - (_transpose_t / 0.65)
		s = lerpf(-s, s, u)
		arc_y = -sin(u * PI) * (105.0 if is_left_orig else -85.0)
	return Vector2(s * 155.0, sin(_tilt) * s * 95.0 + arc_y)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var gcol := COL_GOLD if flash_timer <= 0.0 else COL_WHITE

	# Barre monumentale '=' dorée inclinable
	var dir := Vector2(cos(_tilt), sin(_tilt))
	var nrm := Vector2(-dir.y, dir.x)
	_push(_fg_pts, _fg_col, -dir * 96.0 - nrm * 11.0, dir * 96.0 - nrm * 11.0, gcol)
	_push(_fg_pts, _fg_col, -dir * 96.0 + nrm * 11.0, dir * 96.0 + nrm * 11.0, gcol)
	_push(_thin_pts, _thin_col, -dir * 155.0, dir * 155.0, Color(gcol.r, gcol.g, gcol.b, 0.36))

	# Arcs de transposition visibles en Phase 2 quand '+' et '−' sautent par-dessus '='
	if _transpose_t > 0.0 or phase == 2:
		var ta: float = 0.72 if _transpose_t > 0.0 else 0.18
		for arc_d in [[105.0, -PI + 0.15, -0.15, Color(gcol.r, gcol.g, gcol.b, ta)], [85.0, 0.15, PI - 0.15, Color(col.r, col.g, col.b, ta)]]:
			var ry: float = float(arc_d[0])
			var a0: float = float(arc_d[1])
			var a1: float = float(arc_d[2])
			var ac: Color = arc_d[3]
			var prev := Vector2(cos(a0) * 155.0, sin(a0) * ry)
			for i in range(1, 17):
				var aa: float = lerpf(a0, a1, float(i) / 16.0)
				var cur := Vector2(cos(aa) * 155.0, sin(aa) * ry)
				_push(_thin_pts, _thin_col, prev, cur, ac)
				prev = cur

	# Membres '+' et '−' (glyphes toujours droits à l'endroit !)
	var p_plus := _get_term_pos(true)
	var p_minus := _get_term_pos(false)
	for pair in [[p_plus, not _swapped], [p_minus, _swapped]]:
		var p: Vector2 = pair[0]
		var is_p: bool = bool(pair[1])
		_push(_fg_pts, _fg_col, p + Vector2(0, -34), p + Vector2(28, 0), col)
		_push(_fg_pts, _fg_col, p + Vector2(28, 0), p + Vector2(0, 34), col)
		_push(_fg_pts, _fg_col, p + Vector2(0, 34), p + Vector2(-28, 0), col)
		_push(_fg_pts, _fg_col, p + Vector2(-28, 0), p + Vector2(0, -34), col)
		_push(_fg_pts, _fg_col, p + Vector2(-12, 0), p + Vector2(12, 0), COL_WHITE)
		if is_p:
			_push(_fg_pts, _fg_col, p + Vector2(0, -12), p + Vector2(0, 12), COL_WHITE)

	if state == "telegraph" and _tele_u > 0.0:
		var o := Vector2(float(_tele_side) * 155.0, sin(_tilt) * float(_tele_side) * 90.0)
		_arc(_thin_pts, _thin_col, o, lerpf(62.0, 24.0, _tele_u), 0.0, TAU, 16, COL_AMBER_HOT)

	# 6 segments d'intégrité autour du centre '='
	var lit: int = clampi(int(ceil(get_hp_ratio() * 6.0)), 0, 6)
	for i in range(6):
		var a0: float = float(i) * (TAU / 6.0) + 0.1
		var a1: float = float(i + 1) * (TAU / 6.0) - 0.1
		_arc(_thin_pts, _thin_col, Vector2.ZERO, 62.0, a0, a1, 6, gcol if i < lit else COL_SCAR)

	_flush_batch(2.25)
