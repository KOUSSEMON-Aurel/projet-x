class_name EnemyTesseractSentinel
extends EnemyBase

## 5. Sentinelle-Tesseract (110 PV = double carré filaire imbriqué en rotation 4D, 4 arêtes or-ambre).
## Phase sur w ∈ [-0.6, +0.6] ; semi-intangible hors de sa tranche w ; télégraphie 0.52 s puis tire
## des croix sur k=0 et k=-1.
## Contres : aligner le curseur 4D w (|w - current_w| <= 0.30) -> verrouillage (×1.6 dmg + stagger 0.6 s) ;
## [−] ou [÷2] fige sa dérive w (44 dmg + stun 1.35 s).

var _base_w: float = 0.0
var _rot: float = 0.0
var _was_locked: bool = false
var _lock_stagger_cd: float = 0.0
var _w_freeze_t: float = 0.0
var _target_k: int = 0
var _tele_u: float = 0.0
var _out_v := PackedVector2Array()
var _in_v := PackedVector2Array()


func _apply_config(cfg: Dictionary) -> void:
	enemy_type = "tesseract_sentinel"
	max_hp = 110
	radius = 46.0
	uses_w_slice = true
	engage_grace = 0.58
	_base_w = float(cfg.get("w_center", 0.3))
	_out_v.resize(4)
	_in_v.resize(4)


func reset_entity() -> void:
	_rot = 0.0
	_was_locked = false
	_lock_stagger_cd = 0.0
	_w_freeze_t = 0.0
	_target_k = 0
	_tele_u = 0.0
	current_w = _base_w
	if _out_v.size() != 4:
		_out_v.resize(4)
		_in_v.resize(4)
	super.reset_entity()
	cooldown = 1.65


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus" or kind == "div2":
		_w_freeze_t = 2.8
		_tele_u = 0.0
		apply_stun(1.35)
		take_damage(44, dir, true, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 92.0, COL_CPLX, 0.36)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	_rot += dt * 0.35
	if _lock_stagger_cd > 0.0:
		_lock_stagger_cd = maxf(0.0, _lock_stagger_cd - dt)
	if _w_freeze_t > 0.0:
		_w_freeze_t = maxf(0.0, _w_freeze_t - dt)


func _step_ai(dt: float, _same_k: bool) -> void:
	if _lock_stagger_cd > 0.0:
		_lock_stagger_cd = maxf(0.0, _lock_stagger_cd - dt)
	if _w_freeze_t > 0.0:
		_w_freeze_t = maxf(0.0, _w_freeze_t - dt)

	_rot += dt * (0.85 if w_locked else (1.95 if state == "telegraph" else 1.50))
	if not w_locked and _w_freeze_t <= 0.0:
		current_w = clampf(_base_w + sin(time_acc * 0.55) * 0.45, -0.8, 0.8)
	if w_locked and not _was_locked:
		_was_locked = true
		if hub:
			hub.call("spawn_fx_ring", global_position, 16.0, 84.0, COL_GOLD, 0.34)
			hub.call("play_world_sfx", "stochastic_lock", global_position, -4.0)
		if _lock_stagger_cd <= 0.0 and time_acc > 0.35:
			_lock_stagger_cd = 3.6
			_tele_u = 0.0
			apply_stun(0.60)
			return
	elif not w_locked:
		_was_locked = false

	global_position = spawn_pos + Vector2(sin(time_acc * 0.8) * 32.0, cos(time_acc * 1.1) * 18.0)
	if not is_instance_valid(hero_ref):
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		return
	var dist: float = hero_ref.get_center_global_position().distance_to(global_position)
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
				_target_k = 0 if (int(time_acc) % 2 == 0) else -1
				state = "telegraph"
				_begin_telegraph(0.52, true, -4.8)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			squash_val = -0.15 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				squash_vel += 3.2
				if hub:
					for i in range(4):
						var ang: float = float(i) * PI * 0.5
						var d := Vector2(cos(ang), sin(ang))
						hub.call("spawn_projectile", global_position + d * 34.0, d * 490.0, _target_k, false, 24.0)
					hub.call("play_world_sfx", "fire", global_position, -4.2)
				state = "patrol"
				cooldown = 2.05


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_CPLX.lerp(COL_AMBER, 0.48))
	var lit: int = clampi(int(ceil(float(hp) / 27.5)), 0, 4)
	var r_out: float = 34.0
	var r_in: float = (17.0 + sin(time_acc * 2.4) * 3.5) * (lerpf(1.0, 0.62, _tele_u) if state == "telegraph" else 1.0)
	for i in range(4):
		var ao: float = _rot + float(i) * PI * 0.5
		var ai: float = -_rot * 1.2 + float(i) * PI * 0.5 + 0.35
		_out_v[i] = Vector2(cos(ao), sin(ao)) * r_out
		_in_v[i] = Vector2(cos(ai), sin(ai)) * r_in
	for i in range(4):
		var c: Color = col if i < lit else COL_SCAR
		var tp: PackedVector2Array = _fg_pts if i < lit else _thin_pts
		var tc: PackedColorArray = _fg_col if i < lit else _thin_col
		_push(tp, tc, _out_v[i], _out_v[(i + 1) % 4], c)
		_push(_thin_pts, _thin_col, _in_v[i], _in_v[(i + 1) % 4], c)
		_push(_thin_pts, _thin_col, _out_v[i], _in_v[i], COL_GOLD if w_locked else c)

	if w_locked:
		_arc(_fg_pts, _fg_col, Vector2.ZERO, 48.0, 0.0, TAU, 20, COL_GOLD)
		for i in range(4):
			var a: float = float(i) * PI * 0.5
			var cd := Vector2(cos(a), sin(a))
			_push(_fg_pts, _fg_col, cd * 44.0, cd * 54.0, COL_WHITE)

	# Lignes de télégraphe en croix colorées selon le plan cible k=0 (ambre) ou k=-1 (lavande)
	if state == "telegraph" and _tele_u > 0.0:
		var base_tc: Color = COL_AMBER_HOT if _target_k == 0 else COL_CPLX
		var tc := Color(base_tc.r, base_tc.g, base_tc.b, 0.35 + _tele_u * 0.65)
		var len_c: float = lerpf(70.0, 260.0, _tele_u)
		for i in range(4):
			var a: float = float(i) * PI * 0.5
			var cd := Vector2(cos(a), sin(a))
			_push_dashed(_thin_pts, _thin_col, cd * 36.0, cd * len_c, 14.0, 10.0, tc, time_acc * 140.0)
		_push_diamond(_fg_pts, _fg_col, Vector2.ZERO, 10.0 + _tele_u * 6.0, 10.0 + _tele_u * 6.0, tc)

	_draw_stun_crown(56.0)
	_flush_batch(2.2)
