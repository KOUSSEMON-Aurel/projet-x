class_name EnemyPrismMirror
extends EnemyBase

## 3. Aegis-Delta / Prisme-Miroir (Δ) — 90 PV = torse triangulaire obsidienne à 3 arêtes + bouclier miroir | |.
## Son regard brûlant guette derrière une barre-bouclier réfléchissante qui réduit les coups frontaux à 15 %.
## Contres : Vecteur v / Pogo dans le dos, plan k, ×i pivote le bouclier de 90° (`Δ × i ↻ 90°`, 34 dmg + stun 1.7 s),
## [−] brise et retourne son bouclier (`−1 | BRISÉ!`, 42 dmg + stun 1.35 s).

var shield_dir := Vector2.LEFT
var _shield_disabled_t: float = 0.0
var _shield_hit_flash: float = 0.0
var _rot_flash_t: float = 0.0
var _tele_u: float = 0.0
var _verts := PackedVector2Array()


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "prism_mirror"
	max_hp = 90
	radius = 38.0
	engage_grace = 0.52
	_verts.resize(3)


func reset_entity() -> void:
	shield_dir = Vector2.LEFT
	_shield_disabled_t = 0.0
	_shield_hit_flash = 0.0
	_rot_flash_t = 0.0
	_tele_u = 0.0
	if _verts.size() != 3:
		_verts.resize(3)
	super.reset_entity()
	cooldown = 1.40


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	# Si frappé de face sur l'arête-bouclier active, réduction à 15 % + éclair de réflexion
	if not bypass_armor and _shield_disabled_t <= 0.0 and stun_timer <= 0.0 and from_dir.length_squared() > 0.01:
		var incoming := (-from_dir).normalized()
		if incoming.dot(shield_dir) > 0.35:
			_shield_hit_flash = 0.28
			_emit_callout("|Δ| RÉFLÉCHI", COL_TRI, false, Vector2(0.0, -46.0))
			if hub:
				hub.call("spawn_fx_sparks", global_position + shield_dir * 34.0, 10, COL_WHITE, 230.0)
				hub.call("play_world_sfx", "parry", global_position, -6.2)
			return super.take_damage(maxi(4, int(round(float(raw_dmg) * 0.15))), from_dir, is_math, true, propagate_link)
	return super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	shield_dir = Vector2(-shield_dir.y, shield_dir.x).normalized()
	_shield_disabled_t = 2.8
	_rot_flash_t = 0.55
	_tele_u = 0.0
	apply_stun(1.70)
	take_damage(34, Vector2.ZERO, true, true)
	_emit_callout("Δ × i ↻ 90°", COL_CPLX, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 14.0, 90.0, COL_CPLX, 0.36)
	return true


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		shield_dir = -shield_dir
		_shield_disabled_t = 2.1
		_tele_u = 0.0
		apply_stun(1.35)
		take_damage(42, dir, true, true)
		_emit_callout("−1 | BRISÉ!", COL_GOLD, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 88.0, COL_GOLD, 0.34)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	if _shield_disabled_t > 0.0:
		_shield_disabled_t = maxf(0.0, _shield_disabled_t - dt)
	if _shield_hit_flash > 0.0:
		_shield_hit_flash = maxf(0.0, _shield_hit_flash - dt)
	if _rot_flash_t > 0.0:
		_rot_flash_t = maxf(0.0, _rot_flash_t - dt)


func _step_ai(dt: float, same_k: bool) -> void:
	if _shield_disabled_t > 0.0:
		_shield_disabled_t = maxf(0.0, _shield_disabled_t - dt)
	if _shield_hit_flash > 0.0:
		_shield_hit_flash = maxf(0.0, _shield_hit_flash - dt)
	if _rot_flash_t > 0.0:
		_rot_flash_t = maxf(0.0, _rot_flash_t - dt)

	global_position = global_position.lerp(spawn_pos + Vector2(0.0, sin(time_acc * 1.5) * 16.0), 1.0 - exp(-4.0 * dt))
	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		_was_in_range = false
		return

	var to_h: Vector2 = hero_ref.get_center_global_position() - global_position
	var dist: float = to_h.length()
	if _shield_disabled_t <= 0.0 and dist > 1.0 and (state != "telegraph" or _tele_u < 0.45):
		var target_a: float = to_h.angle()
		shield_dir = Vector2.from_angle(lerp_angle(shield_dir.angle(), target_a, 1.0 - exp(-2.5 * dt)))

	match state:
		"patrol":
			_tele_u = 0.0
			if _check_approach_grace(dist, 700.0):
				cooldown -= dt
				if cooldown <= 0.0:
					state = "telegraph"
					_begin_telegraph(0.50, true, -4.8)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			windup_off = -shield_dir * (14.0 * sin(_tele_u * PI))
			squash_val = -0.12 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				recoil_vel -= shield_dir * 165.0
				squash_vel += 2.8
				if hub:
					var d := shield_dir.normalized()
					hub.call("spawn_projectile", global_position + d * 36.0, d * 640.0, k_plane, false, 30.0)
					hub.call("play_world_sfx", "fire", global_position, -3.8)
				state = "patrol"
				cooldown = 1.65


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 30.0)), 0, 3)
	var a0: float = shield_dir.angle()
	var p := Vector2(-shield_dir.y, shield_dir.x)
	_verts[0] = Vector2.from_angle(a0 + PI) * 35.0
	_verts[1] = Vector2.from_angle(a0 + 0.96) * 35.0
	_verts[2] = Vector2.from_angle(a0 - 0.96) * 35.0

	# 1. Torse triangulaire obsidienne Aegis-Delta + prisme interne lumineux
	_draw_filled_tri(_verts[0], _verts[1], _verts[2], COL_OBSIDIAN)
	var inner_fill := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.16 if _shield_disabled_t <= 0.0 else 0.06)
	_draw_filled_tri(_verts[0] * 0.56, _verts[1] * 0.56, _verts[2] * 0.56, inner_fill)

	# 3 faces d'intégrité diégétique (3/3 -> 0/3 = 90 PV)
	for i in range(3):
		var va: Vector2 = _verts[i]
		var vb: Vector2 = _verts[(i + 1) % 3]
		if i < lit:
			_push_glow_fg(va, vb, col, 0.30)
		else:
			_push(_thin_pts, _thin_col, va, vb, COL_SCAR)

	# Réfractions internes du cristal Δ
	var ref_col := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.55 if _shield_disabled_t <= 0.0 else 0.18)
	_push(_thin_pts, _thin_col, _verts[0] * 0.62, _verts[1] * 0.62, ref_col)
	_push(_thin_pts, _thin_col, _verts[0] * 0.62, _verts[2] * 0.62, ref_col)

	# 2. Bouclier-miroir réfléchissant épais (| |) devant la fente oculaire — se fissure quand brisé !
	var s_a := shield_dir * 38.0 - p * 29.0
	var s_b := shield_dir * 38.0 + p * 29.0
	if _shield_disabled_t <= 0.0:
		# Corps de bouclier verre-argent + reflet spéculaire cyan
		_draw_filled_quad(
			shield_dir * 34.0 - p * 28.0, shield_dir * 42.0 - p * 26.0,
			shield_dir * 42.0 + p * 26.0, shield_dir * 34.0 + p * 28.0,
			Color(0.75, 0.92, 1.0, 0.24 if _shield_hit_flash <= 0.0 else 0.55)
		)
		var sc := COL_WHITE if _shield_hit_flash <= 0.0 else COL_GOLD
		_push_glow_fg(s_a, s_b, sc, 0.36)
		_push(_thin_pts, _thin_col, shield_dir * 43.0 - p * 22.0, shield_dir * 43.0 + p * 22.0, COL_TRI)
		if _shield_hit_flash > 0.0:
			_push_glow_fg(shield_dir * 46.0 - p * 34.0, shield_dir * 46.0 + p * 34.0, COL_WHITE, 0.42)
	else:
		# Bouclier fissuré en deux éclats écartés !
		var crack_sep: float = clampf(_shield_disabled_t / 2.1, 0.0, 1.0) * 14.0
		var mid := shield_dir * 38.0
		var top_a := mid + p * (4.0 + crack_sep * 0.6)
		var top_b := s_b + p * crack_sep + shield_dir * 4.0
		var bot_a := mid - p * (4.0 + crack_sep * 0.6)
		var bot_b := s_a - p * crack_sep + shield_dir * 4.0
		_push_dashed(_thin_pts, _thin_col, top_a, top_b, 8.0, 6.0, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.68))
		_push_dashed(_thin_pts, _thin_col, bot_a, bot_b, 8.0, 6.0, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.68))

	if _rot_flash_t > 0.0:
		var ra: float = clampf(_rot_flash_t / 0.55, 0.0, 1.0)
		_arc_glow_fg(Vector2.ZERO, 48.0, a0 - PI * 0.5, a0, 10, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, ra), 0.28)

	# 3. Prisme focal de télégraphe
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.40 + _tele_u * 0.60)
		var spread: float = lerpf(24.0, 2.0, _tele_u)
		_push_glow_fg(shield_dir * 40.0 + p * spread, shield_dir * 460.0, tc, 0.22)
		_push_glow_fg(shield_dir * 40.0 - p * spread, shield_dir * 460.0, tc, 0.22)

	_draw_stun_crown(50.0)
	_flush_batch_v3(2.8, 6.0)

	# 4. Fente oculaire sombre + œil brûlant guettant derrière le bouclier + glyphe Δ
	var eye_pos := shield_dir * 7.0
	_draw_avm_eyes(eye_pos, 0.0, 5.2, COL_TRI if _shield_disabled_t <= 0.0 else COL_GOLD, shield_dir, 0.35 + _tele_u * 0.65, true)
	_draw_glyph_centered(-shield_dir * 13.0, "Δ", 16, COL_GOLD if stun_timer > 0.0 else COL_WHITE)

	_end_draw_xform(use_xform)
