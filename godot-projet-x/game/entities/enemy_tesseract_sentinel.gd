class_name EnemyTesseractSentinel
extends EnemyBase

## 5. Hyper-Warden / Sentinelle-Tesseract (ℝ⁴) — 110 PV = gardien 4D couronné à 4 arêtes cristallines.
## Phase sur w ∈ [-0.6, +0.6] avec jauge diégétique w intégrée directement au-dessus de sa couronne !
## Contres : aligner le curseur 4D w (|w - current_w| <= 0.30) -> verrouillage (`w LOCK!`, ×1.6 dmg + stagger 0.6 s) ;
## [−] ou [÷2] fige sa dérive w (`Δw = 0`, 44 dmg + stun 1.35 s).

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
		_emit_callout("Δw = 0", COL_CPLX, true)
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
		_emit_callout("w LOCK!", COL_GOLD, true)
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
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_CPLX.lerp(COL_AMBER, 0.35))
	var lit: int = clampi(int(ceil(float(hp) / 27.5)), 0, 4)
	var look := _get_look_dir_local()

	# 1. Silhouette capuchon-gardien 4D obsidienne + manteau géométrique + couronne flottante
	var cloak_fill := COL_OBSIDIAN.lerp(COL_CPLX, 0.14 if w_locked else 0.06)
	_draw_filled_diamond(Vector2(0.0, 2.0), 26.0, 36.0, cloak_fill)
	_draw_filled_tri(Vector2(0.0, -39.0), Vector2(22.0, -10.0), Vector2(-22.0, -10.0), COL_OBSIDIAN)
	# Couronne flottante 4D au-dessus du capuchon
	var crown_y: float = -44.0 + sin(time_acc * 3.0) * 2.5
	var cr_c := COL_GOLD if w_locked else COL_CPLX
	_push_glow_fg(Vector2(-15.0, crown_y + 4.0), Vector2(-9.0, crown_y - 6.0), cr_c, 0.28)
	_push_glow_fg(Vector2(-9.0, crown_y - 6.0), Vector2(0.0, crown_y + 1.0), cr_c, 0.28)
	_push_glow_fg(Vector2(0.0, crown_y + 1.0), Vector2(9.0, crown_y - 6.0), cr_c, 0.28)
	_push_glow_fg(Vector2(9.0, crown_y - 6.0), Vector2(15.0, crown_y + 4.0), cr_c, 0.28)

	# 2. Double cage hypercube rotative (4 arêtes externes = vie diégétique 4/4 -> 0/4)
	var r_out: float = 38.0
	var r_in: float = (20.0 + sin(time_acc * 2.4) * 3.0) * (lerpf(1.0, 0.72, _tele_u) if state == "telegraph" else 1.0)
	for i in range(4):
		var ao: float = _rot + float(i) * PI * 0.5
		var ai: float = -_rot * 1.2 + float(i) * PI * 0.5 + 0.35
		_out_v[i] = Vector2(cos(ao), sin(ao)) * r_out
		_in_v[i] = Vector2(cos(ai), sin(ai)) * r_in
	for i in range(4):
		var c: Color = (COL_GOLD if w_locked else col) if i < lit else COL_SCAR
		if i < lit:
			_push_glow_fg(_out_v[i], _out_v[(i + 1) % 4], c, 0.28)
		else:
			_push(_thin_pts, _thin_col, _out_v[i], _out_v[(i + 1) % 4], c)
		_push(_thin_pts, _thin_col, _in_v[i], _in_v[(i + 1) % 4], c)
		_push(_thin_pts, _thin_col, _out_v[i], _in_v[i], COL_GOLD if w_locked else c)

	if w_locked:
		_arc_glow_fg(Vector2.ZERO, 49.0, 0.0, TAU, 20, COL_GOLD, 0.32)
		for i in range(4):
			var a: float = float(i) * PI * 0.5
			var cd := Vector2(cos(a), sin(a))
			_push_glow_fg(cd * 44.0, cd * 56.0, COL_WHITE, 0.26)

	# 3. Lignes de télégraphe en croix colorées selon le plan cible k=0 (ambre) ou k=-1 (lavande)
	if state == "telegraph" and _tele_u > 0.0:
		var base_tc: Color = COL_AMBER_HOT if _target_k == 0 else COL_CPLX
		var tc := Color(base_tc.r, base_tc.g, base_tc.b, 0.40 + _tele_u * 0.60)
		var len_c: float = lerpf(70.0, 260.0, _tele_u)
		for i in range(4):
			var a: float = float(i) * PI * 0.5
			var cd := Vector2(cos(a), sin(a))
			_push_dashed(_thin_pts, _thin_col, cd * 38.0, cd * len_c, 14.0, 10.0, tc, time_acc * 140.0)
		_push_diamond_glow(Vector2.ZERO, 12.0 + _tele_u * 6.0, 12.0 + _tele_u * 6.0, tc, 0.30)

	_draw_stun_crown(58.0)
	_flush_batch_v3(2.7, 5.8)

	# 4. Grand œil gardien 4D expressif + glyphe ℝ⁴ + jauge diégétique w live au-dessus !
	_draw_avm_eyes(Vector2(0.0, -7.0), 0.0, 7.0, COL_GOLD if w_locked else COL_CPLX, look, 0.20 + _tele_u * 0.80, true)
	_draw_glyph_centered(Vector2(0.0, 17.0), "ℝ⁴", 15, COL_GOLD if w_locked else COL_WHITE)
	_draw_w_alignment_bar(Vector2(0.0, -64.0), 34.0, _last_hero_w)

	_end_draw_xform(use_xform)
