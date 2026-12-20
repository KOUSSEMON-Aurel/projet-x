class_name EnemyPrismMirror
extends EnemyBase

## 3. Prisme-Miroir (90 PV = triangle filaire à 3 faces + 1 arête-bouclier blanche brillante).
## Tourne son bouclier vers le héros ; réduit les coups frontaux à 15 % (étincelle spéculaire).
## Contres : Vecteur v / Pogo dans le dos, plan k, ×i pivote son bouclier de 90° (34 dmg + stun 1.7 s),
## [−] retourne son bouclier à 180° (42 dmg + stun 1.35 s).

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
			_shield_hit_flash = 0.22
			if hub:
				hub.call("spawn_fx_sparks", global_position + shield_dir * 34.0, 8, COL_WHITE, 210.0)
				hub.call("play_world_sfx", "parry", global_position, -6.5)
			return super.take_damage(maxi(4, int(round(float(raw_dmg) * 0.15))), from_dir, is_math, true, propagate_link)
	return super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	shield_dir = Vector2(-shield_dir.y, shield_dir.x).normalized()
	_shield_disabled_t = 2.8
	_rot_flash_t = 0.42
	_tele_u = 0.0
	apply_stun(1.70)
	take_damage(34, Vector2.ZERO, true, true)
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
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 30.0)), 0, 3)
	var a0: float = shield_dir.angle()
	_verts[0] = Vector2.from_angle(a0 + PI) * 32.0
	_verts[1] = Vector2.from_angle(a0 + 0.95) * 32.0
	_verts[2] = Vector2.from_angle(a0 - 0.95) * 32.0

	for i in range(3):
		var va: Vector2 = _verts[i]
		var vb: Vector2 = _verts[(i + 1) % 3]
		var c: Color = col if i < lit else COL_SCAR
		_push(_fg_pts if i < lit else _thin_pts, _fg_col if i < lit else _thin_col, va, vb, c)

	# Lignes de réfraction interne du prisme
	var ref_col := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.45 if _shield_disabled_t <= 0.0 else 0.16)
	_push(_thin_pts, _thin_col, _verts[0] * 0.55, _verts[1] * 0.55, ref_col)
	_push(_thin_pts, _thin_col, _verts[0] * 0.55, _verts[2] * 0.55, ref_col)

	# Arête-bouclier blanche spéculaire (ou brisée en pointillés quand désactivée)
	var p := Vector2(-shield_dir.y, shield_dir.x)
	var s_a := shield_dir * 35.0 - p * 27.0
	var s_b := shield_dir * 35.0 + p * 27.0
	if _shield_disabled_t <= 0.0:
		var sc := COL_WHITE if _shield_hit_flash <= 0.0 else COL_GOLD
		_push(_fg_pts, _fg_col, s_a, s_b, sc)
		_push(_thin_pts, _thin_col, shield_dir * 39.0 - p * 21.0, shield_dir * 39.0 + p * 21.0, Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.72))
		if _shield_hit_flash > 0.0:
			_push(_fg_pts, _fg_col, shield_dir * 42.0 - p * 32.0, shield_dir * 42.0 + p * 32.0, COL_WHITE)
	else:
		_push_dashed(_thin_pts, _thin_col, s_a, s_b, 8.0, 8.0, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.42))

	if _rot_flash_t > 0.0:
		var ra: float = clampf(_rot_flash_t / 0.42, 0.0, 1.0)
		_arc(_thin_pts, _thin_col, Vector2.ZERO, 44.0, a0 - PI * 0.5, a0, 10, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, ra * 0.85))

	# Prisme focal de télégraphe (2 rayons qui convergent vers la ligne de tir)
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.35 + _tele_u * 0.65)
		var spread: float = lerpf(24.0, 2.0, _tele_u)
		_push(_thin_pts, _thin_col, shield_dir * 36.0 + p * spread, shield_dir * 460.0, tc)
		_push(_thin_pts, _thin_col, shield_dir * 36.0 - p * spread, shield_dir * 460.0, tc)

	_draw_stun_crown(48.0)
	_flush_batch(2.3)
