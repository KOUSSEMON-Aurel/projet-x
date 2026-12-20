class_name BossIntegralScythe
extends BossBase

## Boss 2 (Nord — Analyse) : L'Intégrale (480 PV).
## Grande faux/courbe verticale '∫' élancée balayant le long de curve_north_arena.
## Phase 1 (100→50 %) : télégraphe 0.46 s puis lames tangentes glissant selon la dérivée locale.
## Phase 2 (50→0 %)   : hachure l'aire sous la courbe entre bornes [a, b] (1.05 s) avant détonation.
## Contres Maths : lancer [−] sur la courbe (ou le Boss) retourne f(x) -> -f(x) et renvoie l'aire (95 dmg + stun 2.1 s) ;
## Contre Skill : surf rapide Frenet sur curve_north_arena amplifie la frappe (×1.25).

const PTS_INT := [
	Vector2(54.0, -130.0), Vector2(30.0, -144.0), Vector2(10.0, -120.0), Vector2(5.0, -48.0),
	Vector2(0.0, 0.0), Vector2(-5.0, 48.0), Vector2(-10.0, 120.0), Vector2(-30.0, 144.0), Vector2(-54.0, 130.0),
]

var _curve_idx: int = -1
var _hatch_t: float = 0.0
var _hatching: bool = false
var _attack_idx: int = 0
var _ribbon_rot: float = 0.0
var _scythe_tilt: float = 0.0
var _tele_u: float = 0.0
var _aim_dir := Vector2.DOWN
var _tangent_pos := Vector2.ZERO
var _tangent_dir := Vector2.RIGHT


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "integral_scythe"
	boss_name = "L'INTÉGRALE"
	boss_subtitle = "Faucheuse de l'Aire"
	max_hp = 480
	radius = 86.0
	target_zoom = 0.58


func reset_entity() -> void:
	_hatching = false
	_hatch_t = 0.0
	_attack_idx = 0
	_scythe_tilt = 0.0
	_tele_u = 0.0
	_clear_curve_hatch()
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_hatching = false
	_hatch_t = 0.0
	_tele_u = 0.0
	_clear_curve_hatch()


func _clear_curve_hatch() -> void:
	if geometry_ref and _curve_idx >= 0 and _curve_idx < geometry_ref.curves.size():
		geometry_ref.curves[_curve_idx]["hatch_progress"] = 0.0
		geometry_ref.curves_dirty[1] = true
		geometry_ref.mark_plane_dirty(0)


func _on_phase_entered(_new_phase: int) -> void:
	_hatching = false
	_hatch_t = 0.0
	_tele_u = 0.0
	_clear_curve_hatch()


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var eff_dmg: int = raw_dmg
	var bonus_surf: bool = false
	if not is_math and is_instance_valid(hero_ref) and _curve_idx >= 0:
		if hero_ref.on_curve_idx == _curve_idx and absf(hero_ref.velocity.x) > 460.0:
			eff_dmg = int(round(float(raw_dmg) * 1.25))
			bonus_surf = true
	var dealt := super.take_damage(eff_dmg, from_dir, is_math or bonus_surf, bypass_armor, propagate_link)
	if bonus_surf and hub:
		hub.call("spawn_fx_ring", global_position, 18.0, 128.0, COL_ANA, 0.34)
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
	var bonus: int = 95 if _hatching else 60
	_hatching = false
	_hatch_t = 0.0
	_tele_u = 0.0
	if geometry_ref and _curve_idx >= 0:
		geometry_ref.curves[_curve_idx]["hatch_progress"] = 0.0
		geometry_ref.curves[_curve_idx]["hatch_dir"] = 1.0
		geometry_ref.curves_dirty[1] = true
		geometry_ref.mark_plane_dirty(0)
	apply_stun(2.1)
	take_damage(bonus, Vector2.UP, true, true)
	if hub:
		hub.call("play_sfx", "invert", -2.0)
		hub.call("spawn_fx_ring", global_position, 24.0, 340.0, COL_GOLD, 0.58)
		hub.call("spawn_fx_ring", global_position, 18.0, 210.0, COL_WHITE, 0.42)


func _ensure_curve() -> void:
	if _curve_idx < 0 and geometry_ref:
		_curve_idx = geometry_ref.find_curve_by_id("curve_north_arena")


func _step_ai(dt: float, _same_k: bool) -> void:
	_ensure_curve()
	_ribbon_rot += dt * (1.15 if phase == 1 else 1.85)

	# Balaie harmonieusement au-dessus du vrai profil de curve_north_arena en épousant sa dérivée
	var sweep_x: float = arena_center.x + cos(time_acc * (0.82 if phase == 1 else 1.05)) * 210.0
	var sweep_y: float = arena_center.y - 82.0 + sin(time_acc * 1.35) * 24.0
	var target_tilt: float = 0.0
	if geometry_ref and _curve_idx >= 0:
		var c: Dictionary = geometry_ref.curves[_curve_idx]
		var cx: float = clampf(sweep_x, float(c["x0"]) + 50.0, float(c["x1"]) - 50.0)
		var ys: Vector2 = geometry_ref._eval_curve_y_and_slope(c, cx)
		sweep_y = ys.x - 165.0 + sin(time_acc * 1.6) * 18.0
		target_tilt = clampf(atan(ys.y) * 0.38, -0.28, 0.28)
	_scythe_tilt = lerpf(_scythe_tilt, target_tilt + (-0.24 * _tele_u if state == "telegraph" else 0.0), 1.0 - exp(-7.0 * dt))
	global_position = Vector2(sweep_x, sweep_y)

	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt) or _tick_phase_grace(dt):
		return

	if _hatching:
		_hatch_t += dt
		var u: float = clampf(_hatch_t / 1.05, 0.0, 1.0)
		if geometry_ref and _curve_idx >= 0:
			geometry_ref.curves[_curve_idx]["hatch_progress"] = u
			geometry_ref.curves_dirty[1] = true
			geometry_ref.mark_plane_dirty(0)
		if u >= 1.0:
			_hatching = false
			if geometry_ref and _curve_idx >= 0:
				var c2: Dictionary = geometry_ref.curves[_curve_idx]
				c2["hatch_progress"] = 0.0
				geometry_ref.curves_dirty[1] = true
				geometry_ref.mark_plane_dirty(0)
				var hx: float = hero_ref.global_position.x
				if hx >= float(c2["x0"]) and hx <= float(c2["x1"]):
					var ys2: Vector2 = geometry_ref._eval_curve_y_and_slope(c2, hx)
					# Si le héros reste sous la courbe hachurée -> détonation de l'aire
					if hero_ref.global_position.y > ys2.x + 12.0 and hub:
						hub.call("damage_hero", 1, Vector2(0.0, -320.0), 0)
				if hub:
					hub.call("spawn_fx_ring", Vector2(arena_center.x, float(c2["base_y"])), 40.0, 390.0, COL_AMBER, 0.46)
					hub.call("play_sfx", "fire", -2.2)
			cooldown = 1.30
		return

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				_attack_idx += 1
				if phase == 2 and _attack_idx % 2 == 0:
					_hatching = true
					_hatch_t = 0.0
					if hub:
						hub.call("play_sfx", "telegraph", -2.8)
				else:
					_aim_dir = (hero_ref.get_center_global_position() - global_position).normalized()
					if geometry_ref and _curve_idx >= 0:
						var c3: Dictionary = geometry_ref.curves[_curve_idx]
						var sx: float = clampf(global_position.x, float(c3["x0"]) + 45.0, float(c3["x1"]) - 45.0)
						var ys3: Vector2 = geometry_ref._eval_curve_y_and_slope(c3, sx)
						var s_dir: float = 1.0 if hero_ref.global_position.x >= sx else -1.0
						_tangent_pos = Vector2(sx, ys3.x - 16.0)
						_tangent_dir = Vector2(s_dir, ys3.y * s_dir).normalized()
					state = "telegraph"
					_begin_telegraph(0.46, false, -3.4)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			windup_off = -_aim_dir * (10.0 * sin(_tele_u * PI))
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				squash_vel += 1.6
				if hub:
					var spd: float = 610.0 if phase == 2 else 550.0
					for i in range(-1, 2):
						hub.call("spawn_projectile", global_position + _aim_dir * 44.0, _aim_dir.rotated(float(i) * 0.22) * spd, 0, false, 36.0)
					if geometry_ref and _curve_idx >= 0:
						hub.call("spawn_projectile", _tangent_pos, _tangent_dir * 540.0, 0, false, 48.0)
					hub.call("play_sfx", "fire", -3.0)
				state = "patrol"
				cooldown = 1.18 if phase == 2 else 1.50


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	# Prévisualisation lumineuse de la tangente dérivée le long de curve_north_arena
	if state == "telegraph" and _tele_u > 0.0 and _curve_idx >= 0:
		var tc := Color(COL_ANA.r, COL_ANA.g, COL_ANA.b, 0.35 + _tele_u * 0.65)
		_push(pts, cols, _tangent_pos - _tangent_dir * 28.0, _tangent_pos + _tangent_dir * (240.0 * _tele_u), tc)
		_push(pts, cols, _tangent_pos + Vector2(0.0, -14.0), _tangent_pos + Vector2(0.0, 14.0), COL_GOLD)
	# Bornes d'intégration [a, b] lumineuses pendant le hachurage d'aire Phase 2
	if _hatching and geometry_ref and _curve_idx >= 0:
		var c: Dictionary = geometry_ref.curves[_curve_idx]
		var u: float = clampf(_hatch_t / 1.05, 0.0, 1.0)
		var x0: float = float(c["x0"])
		var x1: float = float(c["x1"])
		var by: float = float(c["base_y"])
		var bc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.42 + u * 0.56)
		for bi in range(2):
			var bx: float = x0 if bi == 0 else x1
			var in_s: float = 28.0 if bi == 0 else -28.0
			_push(pts, cols, Vector2(bx, by - 120.0), Vector2(bx, by + 130.0), bc)
			_push(pts, cols, Vector2(bx, by - 120.0), Vector2(bx + in_s, by - 120.0), COL_GOLD)
			_push(pts, cols, Vector2(bx, by + 130.0), Vector2(bx + in_s, by + 130.0), COL_GOLD)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_ANA.lerp(COL_AMBER, 0.62))
	var gcol := COL_GOLD if flash_frames_left <= 0 else COL_WHITE

	# Grande faux '∫' élancée orientée selon la dérivée locale
	var ct := cos(_scythe_tilt)
	var st := sin(_scythe_tilt)
	for i in range(PTS_INT.size() - 1):
		var pa: Vector2 = PTS_INT[i]
		var pb: Vector2 = PTS_INT[i + 1]
		var a := Vector2(pa.x * ct - pa.y * st, pa.x * st + pa.y * ct)
		var b := Vector2(pb.x * ct - pb.y * st, pb.x * st + pb.y * ct)
		_push(_fg_pts, _fg_col, a, b, col)
		_push(_thin_pts, _thin_col, a + Vector2(6.5, 0.0), b + Vector2(6.5, 0.0), gcol)
		_push(_thin_pts, _thin_col, a - Vector2(6.5, 0.0), b - Vector2(6.5, 0.0), Color(COL_ANA.r, COL_ANA.g, COL_ANA.b, 0.68))

	# Rubans tangents en orbite + arêtes de faux
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 90.0, _ribbon_rot, _ribbon_rot + 2.3, 16, COL_ANA)
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 90.0, _ribbon_rot + PI, _ribbon_rot + PI + 2.3, 16, col)
	var t_dir := Vector2.from_angle(_ribbon_rot + 1.15)
	var t_p := Vector2(-t_dir.y, t_dir.x)
	_push(_thin_pts, _thin_col, t_dir * 90.0 - t_p * 74.0, t_dir * 90.0 + t_p * 74.0, gcol)
	_push(_thin_pts, _thin_col, -t_dir * 90.0 - t_p * 74.0, -t_dir * 90.0 + t_p * 74.0, gcol)

	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		_push(_thin_pts, _thin_col, _aim_dir * 42.0, _aim_dir * (260.0 * _tele_u), tc)

	# 6 segments d'intégrité diégétiques (zéro barre UI)
	_draw_integrity_ring(72.0, 6, gcol)
	_draw_phase_pulse(96.0)
	_draw_stun_crown(104.0)
	_flush_batch(2.25)
