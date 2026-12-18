class_name EnemyPrismMirror
extends EnemyBase

## 3. Prisme-Miroir (90 PV = triangle filaire à 3 faces + 1 arête-bouclier blanche brillante).
## Tourne son bouclier vers le héros ; tirs réfléchis.
## Contre : Vecteur v dans le dos, plan k, ou ×i pivote son bouclier de 90° (30 dmg + stun).

var shield_dir := Vector2.LEFT
var _shield_disabled_t: float = 0.0
var _tele_u: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "prism_mirror"
	max_hp = 90
	radius = 38.0


func reset_entity() -> void:
	shield_dir = Vector2.LEFT
	_shield_disabled_t = 0.0
	_tele_u = 0.0
	super.reset_entity()
	cooldown = 1.4


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	# Si frappé de face sur l'arête-bouclier, réduit à 15 %
	if not bypass_armor and _shield_disabled_t <= 0.0 and stun_timer <= 0.0 and from_dir.length_squared() > 0.01:
		var incoming := (-from_dir).normalized()
		if incoming.dot(shield_dir) > 0.35:
			if hub:
				hub.call("spawn_fx_sparks", global_position + shield_dir * 32.0, 6, COL_WHITE, 180.0)
			return super.take_damage(maxi(3, int(round(float(raw_dmg) * 0.15))), from_dir, is_math, true, propagate_link)
	return super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	shield_dir = Vector2(-shield_dir.y, shield_dir.x).normalized()
	_shield_disabled_t = 2.6
	apply_stun(1.6)
	take_damage(30, Vector2.ZERO, true, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 14.0, 86.0, COL_CPLX, 0.34)
	return true


func _step_ai(dt: float, same_k: bool) -> void:
	if _shield_disabled_t > 0.0:
		_shield_disabled_t = maxf(0.0, _shield_disabled_t - dt)
	if not is_instance_valid(hero_ref) or not same_k:
		return
	var to_h := hero_ref.get_center_global_position() - global_position
	var dist := to_h.length()
	if _shield_disabled_t <= 0.0 and to_h.length_squared() > 1.0:
		var target_a := to_h.angle()
		shield_dir = Vector2.from_angle(lerp_angle(shield_dir.angle(), target_a, 1.0 - exp(-2.4 * dt)))
	global_position = global_position.lerp(spawn_pos + Vector2(0, sin(time_acc * 1.5) * 16.0), 1.0 - exp(-4.0 * dt))

	match state:
		"patrol":
			_tele_u = 0.0
			if dist < 700.0:
				cooldown -= dt
				if cooldown <= 0.0:
					state = "telegraph"
					state_timer = 0.48
					if hub:
						hub.call("play_world_sfx", "telegraph", global_position, -4.8)
		"telegraph":
			state_timer -= dt
			_tele_u = 1.0 - clampf(state_timer / 0.48, 0.0, 1.0)
			if state_timer <= 0.0:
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
	var a0 := shield_dir.angle()
	var verts: Array[Vector2] = [
		Vector2.from_angle(a0 + PI) * 32.0,
		Vector2.from_angle(a0 + 0.95) * 32.0,
		Vector2.from_angle(a0 - 0.95) * 32.0,
	]
	for i in range(3):
		var a: Vector2 = verts[i]
		var b: Vector2 = verts[(i + 1) % 3]
		var c: Color = col if i < lit else COL_SCAR
		_push(_fg_pts if i < lit else _thin_pts, _fg_col if i < lit else _thin_col, a, b, c)

	# Arête-bouclier blanche brillante devant la face frontale
	var p := Vector2(-shield_dir.y, shield_dir.x)
	var sc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.98 if _shield_disabled_t <= 0.0 else 0.25)
	_push(_fg_pts, _fg_col, shield_dir * 34.0 - p * 26.0, shield_dir * 34.0 + p * 26.0, sc)

	if state == "telegraph":
		var tc := Color(COL_TRI.r, COL_TRI.g, COL_TRI.b, 0.35 + _tele_u * 0.65)
		_push(_thin_pts, _thin_col, shield_dir * 36.0, shield_dir * 460.0, tc)

	_flush_batch(2.3)
