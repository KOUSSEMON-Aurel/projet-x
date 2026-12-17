class_name BossIntegralScythe
extends BossBase

## Boss 2 (Nord — Analyse) : L'Intégrale (460 PV).
## Grande faux/courbe verticale '∫' entourée de rubans tangents au-dessus de curve_north_arena.
## Phase 1 (100→50 %) : lames tangentes glissant le long de la sinusoïde praticable.
## Phase 2 (50→0 %)   : hachure l'aire sous la courbe (0.90 s) avant détonation.
## Contre Maths : lancer [−] sur la courbe (ou le Boss) retourne f(x) -> -f(x) et renvoie l'aire contre le Boss (95 dmg + stun) !

var _curve_idx: int = -1
var _hatch_t: float = 0.0
var _hatching: bool = false
var _attack_idx: int = 0
var _ribbon_rot: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "integral_scythe"
	boss_name = "L'INTÉGRALE"
	boss_subtitle = "Faucheuse de l'Aire"
	max_hp = 460
	radius = 86.0
	target_zoom = 0.58


func reset_entity() -> void:
	_hatching = false
	_hatch_t = 0.0
	_attack_idx = 0
	if geometry_ref and _curve_idx >= 0 and _curve_idx < geometry_ref.curves.size():
		geometry_ref.curves[_curve_idx]["hatch_progress"] = 0.0
		geometry_ref.curves_dirty[1] = true
	super.reset_entity()


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive and phase == 1 and get_hp_ratio() <= 0.50:
		_enter_phase(2)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		if geometry_ref:
			_ensure_curve()
			if _curve_idx >= 0:
				geometry_ref.invert_curve(_curve_idx)
		on_external_curve_inverted("curve_north_arena")
		return true
	return super.apply_operator(kind, dir, hit_pos)


func on_external_curve_inverted(curve_id: String) -> void:
	if not alive or not engaged or curve_id != "curve_north_arena":
		return
	var bonus: int = 95 if _hatching else 58
	_hatching = false
	_hatch_t = 0.0
	if geometry_ref and _curve_idx >= 0:
		geometry_ref.curves[_curve_idx]["hatch_progress"] = 0.0
		geometry_ref.curves[_curve_idx]["hatch_dir"] = 1.0
		geometry_ref.curves_dirty[1] = true
	apply_stun(2.0)
	take_damage(bonus, Vector2.UP, true, true)
	if hub:
		hub.call("play_sfx", "invert", -2.0)
		hub.call("spawn_fx_ring", global_position, 24.0, 340.0, COL_GOLD, 0.58)
		hub.call("spawn_fx_ring", global_position, 18.0, 210.0, COL_WHITE, 0.42)


func _ensure_curve() -> void:
	if _curve_idx < 0 and geometry_ref:
		_curve_idx = geometry_ref.find_curve_by_id("curve_north_arena")


func _step_ai(dt: float, _same_k: bool) -> void:
	_ribbon_rot += dt * (1.1 if phase == 1 else 1.8)
	global_position = arena_center + Vector2(cos(time_acc * 0.85) * 180.0, -85.0 + sin(time_acc * 1.35) * 26.0)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt):
		return
	_ensure_curve()

	if _hatching:
		_hatch_t += dt
		var u: float = clampf(_hatch_t / 0.90, 0.0, 1.0)
		if geometry_ref and _curve_idx >= 0:
			geometry_ref.curves[_curve_idx]["hatch_progress"] = u
			geometry_ref.curves_dirty[1] = true
			geometry_ref.mark_plane_dirty(0)
		if u >= 1.0:
			_hatching = false
			if geometry_ref and _curve_idx >= 0:
				var c: Dictionary = geometry_ref.curves[_curve_idx]
				c["hatch_progress"] = 0.0
				geometry_ref.curves_dirty[1] = true
				var hx: float = hero_ref.global_position.x
				if hx >= float(c["x0"]) and hx <= float(c["x1"]):
					var ys := geometry_ref._eval_curve_y_and_slope(c, hx)
					# Si le héros est sous la courbe hachurée -> impact
					if hero_ref.global_position.y > ys.x + 12.0 and hub:
						hub.call("damage_hero", 1, Vector2(0, -320.0), 0)
				if hub:
					hub.call("spawn_fx_ring", Vector2(arena_center.x, float(c["base_y"])), 40.0, 380.0, COL_AMBER, 0.45)
					hub.call("play_sfx", "fire", -2.2)
			cooldown = 1.25
		return

	cooldown -= dt
	if cooldown <= 0.0:
		_attack_idx += 1
		if phase == 2 and _attack_idx % 2 == 0:
			_hatching = true
			_hatch_t = 0.0
			if hub:
				hub.call("play_sfx", "telegraph", -3.0)
		else:
			if hub:
				var to_h := (hero_ref.get_center_global_position() - global_position).normalized()
				for i in range(-1, 2):
					hub.call("spawn_projectile", global_position + to_h * 44.0, to_h.rotated(float(i) * 0.22) * 610.0, 0, false, 36.0)
				# Lame tangente qui tranche le long de curve_north_arena
				if geometry_ref and _curve_idx >= 0:
					var c: Dictionary = geometry_ref.curves[_curve_idx]
					var sx: float = clampf(global_position.x, float(c["x0"]) + 40.0, float(c["x1"]) - 40.0)
					var ys := geometry_ref._eval_curve_y_and_slope(c, sx)
					var tdir := Vector2(1.0 if hero_ref.global_position.x >= sx else -1.0, ys.y * (1.0 if hero_ref.global_position.x >= sx else -1.0)).normalized()
					hub.call("spawn_projectile", Vector2(sx, ys.x - 16.0), tdir * 540.0, 0, false, 46.0)
				hub.call("play_sfx", "fire", -3.0)
			cooldown = 1.15 if phase == 2 else 1.50


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_ANA.lerp(COL_AMBER, 0.62))
	var gcol := COL_GOLD if flash_timer <= 0.0 else COL_WHITE
	# Grande faux '∫' majestueuse à double contour net
	var pts_int := [
		Vector2(52, -124), Vector2(30, -138), Vector2(10, -118), Vector2(5, -46),
		Vector2(0, 0), Vector2(-5, 46), Vector2(-10, 118), Vector2(-30, 138), Vector2(-52, 124),
	]
	for i in range(pts_int.size() - 1):
		var a: Vector2 = pts_int[i]
		var b: Vector2 = pts_int[i + 1]
		_push(_fg_pts, _fg_col, a, b, col)
		_push(_thin_pts, _thin_col, a + Vector2(6.5, 0.0), b + Vector2(6.5, 0.0), gcol)
		_push(_thin_pts, _thin_col, a - Vector2(6.5, 0.0), b - Vector2(6.5, 0.0), Color(COL_ANA.r, COL_ANA.g, COL_ANA.b, 0.68))
	# Rubans tangents en orbite + arêtes de faux
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 88.0, _ribbon_rot, _ribbon_rot + 2.3, 16, COL_ANA)
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 88.0, _ribbon_rot + PI, _ribbon_rot + PI + 2.3, 16, col)
	var t_dir := Vector2.from_angle(_ribbon_rot + 1.15)
	var t_p := Vector2(-t_dir.y, t_dir.x)
	_push(_thin_pts, _thin_col, t_dir * 88.0 - t_p * 74.0, t_dir * 88.0 + t_p * 74.0, gcol)
	_push(_thin_pts, _thin_col, -t_dir * 88.0 - t_p * 74.0, -t_dir * 88.0 + t_p * 74.0, gcol)
	_flush_batch(2.25)
