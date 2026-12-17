class_name BossHarmonicCompass
extends BossBase

## Boss 3 (Est — Trigonométrie & Géométrie) : Le Compas Harmonique (480 PV).
## Deux longs bras en compas pivotant autour de l'anneau polaire central (r = 285 px).
## Phase 1 (100→50 %) : cordes et diamètres tranchants télégraphiés 0.45 s.
## Phase 2 (50→0 %)   : dédouble un axe-miroir + attaque simultanée avec reflet + ondes expansives.
## Contre Maths : ×i (90°) pivote l'axe-miroir et renvoie le reflet sur le vrai Compas (90 dmg + stun) !

const RING_R := 260.0
var _arm_a: float = 0.0
var _arm_b: float = 1.4
var _mirror_angle: float = 0.0
var _slash_angle: float = 0.0
var _tele_u: float = 0.0
var _slash_flash_t: float = 0.0
var _reflect_flash_t: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "harmonic_compass"
	boss_name = "LE COMPAS HARMONIQUE"
	boss_subtitle = "Architecte du Cercle"
	max_hp = 480
	radius = 84.0
	target_zoom = 0.58


func reset_entity() -> void:
	_arm_a = 0.0
	_arm_b = 1.4
	_mirror_angle = 0.0
	_tele_u = 0.0
	_slash_flash_t = 0.0
	_reflect_flash_t = 0.0
	super.reset_entity()


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive and phase == 1 and get_hp_ratio() <= 0.50:
		_enter_phase(2)
	return dealt


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged:
		return false
	_mirror_angle += PI * 0.5
	apply_stun(2.0)
	take_damage(90, Vector2.ZERO, true, true)
	state = "patrol"
	_tele_u = 0.0
	_reflect_flash_t = 0.45
	if hub:
		hub.call("spawn_fx_ring", global_position, 22.0, 260.0, COL_GOLD, 0.48)
		hub.call("spawn_fx_ring", global_position, 18.0, 190.0, COL_CPLX, 0.36)
	return true


func _step_ai(dt: float, _same_k: bool) -> void:
	global_position = arena_center
	_arm_a += dt * (1.2 if phase == 1 else 2.0)
	_arm_b -= dt * (0.95 if phase == 1 else 1.7)
	if _slash_flash_t > 0.0:
		_slash_flash_t = maxf(0.0, _slash_flash_t - dt)
	if _reflect_flash_t > 0.0:
		_reflect_flash_t = maxf(0.0, _reflect_flash_t - dt)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt):
		return

	match state:
		"patrol":
			_tele_u = 0.0
			cooldown -= dt
			if cooldown <= 0.0:
				state = "telegraph"
				state_timer = 0.45
				_slash_angle = (hero_ref.get_center_global_position() - arena_center).angle()
				if phase == 2:
					_mirror_angle = _slash_angle + PI * 0.25
				if hub:
					hub.call("play_sfx", "telegraph", -3.2)
		"telegraph":
			state_timer -= dt
			_tele_u = 1.0 - clampf(state_timer / 0.45, 0.0, 1.0)
			if state_timer <= 0.0:
				_fire_diameter_slash(_slash_angle)
				if phase == 2:
					_fire_diameter_slash(2.0 * _mirror_angle - _slash_angle)
					if hub:
						hub.call("spawn_fx_ring", arena_center, 32.0, RING_R + 40.0, COL_TRI, 0.45)
				_slash_flash_t = 0.16
				state = "patrol"
				cooldown = 1.0 if phase == 2 else 1.35


func _fire_diameter_slash(ang: float) -> void:
	if hub == null:
		return
	var d := Vector2.from_angle(ang)
	hub.call("spawn_projectile", arena_center - d * RING_R, d * 880.0, 0, false, 44.0)
	hub.call("spawn_projectile", arena_center + d * RING_R, -d * 880.0, 0, false, 44.0)
	hub.call("play_sfx", "fire", -2.8)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_TRI.lerp(COL_AMBER, 0.58))
	var gcol := COL_GOLD if flash_timer <= 0.0 else COL_WHITE

	# Noyau compas central + 2 longs bras imposants (~260 px)
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 34.0, 0.0, TAU, 18, gcol)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 48.0, _arm_a, _arm_b, 14, Color(gcol.r, gcol.g, gcol.b, 0.48))
	for a in [_arm_a, _arm_b]:
		var d := Vector2.from_angle(float(a))
		var p := Vector2(-d.y, d.x)
		_push(_fg_pts, _fg_col, p * 12.0, d * 262.0, col)
		_push(_fg_pts, _fg_col, -p * 12.0, d * 262.0, col)
		_push(_thin_pts, _thin_col, Vector2.ZERO, d * 262.0, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.42))
		_push(_thin_pts, _thin_col, Vector2.ZERO, -d * 92.0, gcol)

	if phase == 2 and engaged:
		var md := Vector2.from_angle(_mirror_angle)
		var mp := Vector2(-md.y, md.x) * 4.5
		_push(_fg_pts, _fg_col, -md * (RING_R + 40.0), md * (RING_R + 40.0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.88))
		_push(_thin_pts, _thin_col, -md * (RING_R + 40.0) + mp, md * (RING_R + 40.0) + mp, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.55))
		_push(_thin_pts, _thin_col, -md * (RING_R + 40.0) - mp, md * (RING_R + 40.0) - mp, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.55))

	if _reflect_flash_t > 0.0:
		var rf: float = clampf(_reflect_flash_t / 0.45, 0.0, 1.0)
		var rd := Vector2.from_angle(_mirror_angle + PI * 0.5)
		var rc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, rf)
		_push(_fg_pts, _fg_col, rd * (RING_R + 20.0), Vector2.ZERO, rc)
		_push(_fg_pts, _fg_col, -rd * (RING_R + 20.0), Vector2.ZERO, rc)
		_arc(_fg_pts, _fg_col, Vector2.ZERO, lerpf(16.0, 82.0, 1.0 - rf), 0.0, TAU, 16, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, rf))

	if state == "telegraph" or _slash_flash_t > 0.0:
		var sd := Vector2.from_angle(_slash_angle)
		var tc := COL_WHITE if _slash_flash_t > 0.0 else Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		_push(_thin_pts, _thin_col, -sd * (RING_R + 20.0), sd * (RING_R + 20.0), tc)
		if phase == 2:
			var rd := Vector2.from_angle(2.0 * _mirror_angle - _slash_angle)
			_push(_thin_pts, _thin_col, -rd * (RING_R + 20.0), rd * (RING_R + 20.0), tc)

	_flush_batch(2.25)
