class_name EnemyVectorLancer
extends EnemyBase

## 2. Vecteur-Lancier (75 PV = 3 chevrons articulés).
## S'aligne sur le héros, trace un vecteur pointillé animé 0.50 s puis charge à 800 px/s.
## Contres : ×i (90°) dévie sa charge à angle droit + trace orthogonale (34 dmg + stun 1.8 s),
## Parade sèche (35 dmg + stun 1.7 s), [−] inverse son vecteur de charge (42 dmg + stun), Pogo.

const CHARGE_SPEED := 800.0
var _aim_dir := Vector2.LEFT
var _tele_u: float = 0.0
var _charge_hit_done: bool = false
var _ortho_flash_t: float = 0.0
var _ortho_prev_dir := Vector2.LEFT


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "vector_lancer"
	max_hp = 75
	radius = 36.0
	engage_grace = 0.52


func reset_entity() -> void:
	_aim_dir = Vector2.LEFT
	_tele_u = 0.0
	_charge_hit_done = false
	_ortho_flash_t = 0.0
	_ortho_prev_dir = Vector2.LEFT
	super.reset_entity()
	cooldown = 1.15


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	_ortho_prev_dir = _aim_dir
	_ortho_flash_t = 0.40
	_aim_dir = Vector2(-_aim_dir.y, _aim_dir.x).normalized()
	velocity = _aim_dir * 320.0
	_tele_u = 0.0
	apply_stun(1.85)
	take_damage(34, _aim_dir, true, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 12.0, 86.0, COL_CPLX, 0.34)
	return true


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_aim_dir = -_aim_dir
		velocity = -velocity * 0.55
		_tele_u = 0.0
		apply_stun(1.50)
		take_damage(42, dir, true, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 88.0, COL_GOLD, 0.34)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_while_stunned(dt: float) -> void:
	if _ortho_flash_t > 0.0:
		_ortho_flash_t = maxf(0.0, _ortho_flash_t - dt)


func _step_ai(dt: float, same_k: bool) -> void:
	if _ortho_flash_t > 0.0:
		_ortho_flash_t = maxf(0.0, _ortho_flash_t - dt)
	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_tele_u = 0.0
		_clear_telegraph()
		_was_in_range = false
		return

	var to_h: Vector2 = hero_ref.get_center_global_position() - global_position
	var dist: float = to_h.length()
	match state:
		"patrol":
			_tele_u = 0.0
			var target := spawn_pos + Vector2(cos(time_acc * 1.0) * 60.0, sin(time_acc * 1.8) * 20.0)
			velocity = velocity.lerp((target - global_position) * 2.8, 1.0 - exp(-5.5 * dt))
			global_position += velocity * dt
			if dist > 1.0:
				_aim_dir = _aim_dir.lerp(to_h / dist, 1.0 - exp(-6.0 * dt)).normalized()
			if _check_approach_grace(dist, 660.0):
				cooldown -= dt
				if cooldown <= 0.0:
					state = "telegraph"
					_aim_dir = (to_h / dist) if dist > 1.0 else Vector2.LEFT
					_begin_telegraph(0.50, true, -4.8)
		"telegraph":
			telegraph_t = maxf(0.0, telegraph_t - dt)
			state_timer = telegraph_t
			_tele_u = get_telegraph_u()
			# Verrouille la direction à 42 % pour garantir une fenêtre d'esquive/parade/pogo juste
			if _tele_u < 0.42 and dist > 1.0:
				_aim_dir = _aim_dir.lerp(to_h / dist, 1.0 - exp(-12.0 * dt)).normalized()
			windup_off = -_aim_dir * (18.0 * sin(_tele_u * PI))
			squash_val = 0.16 * sin(_tele_u * PI)
			if telegraph_t <= 0.0:
				windup_off = Vector2.ZERO
				squash_vel -= 3.8
				state = "charge"
				state_timer = 0.42
				_charge_hit_done = false
				velocity = _aim_dir * CHARGE_SPEED
				if hub:
					hub.call("play_world_sfx", "fire", global_position, -3.4)
		"charge":
			state_timer -= dt
			global_position += velocity * dt
			if not _charge_hit_done and dist <= 46.0 and hub:
				_charge_hit_done = true
				if hero_ref.try_parry_incoming(global_position, k_plane):
					velocity = -_aim_dir * 260.0
					apply_stun(1.70)
					take_damage(35, -_aim_dir, true, true)
					hub.call("spawn_fx_ring", global_position, 14.0, 96.0, COL_GOLD, 0.34)
					return
				hub.call("damage_hero", 1, _aim_dir * 380.0 + Vector2(0.0, -180.0), k_plane)
			if state_timer <= 0.0 or global_position.distance_squared_to(spawn_pos) > 480.0 * 480.0:
				state = "recover"
				state_timer = 0.76
				velocity *= 0.22
		"recover":
			state_timer -= dt
			velocity = velocity.lerp((spawn_pos - global_position) * 2.2, 1.0 - exp(-3.2 * dt)).limit_length(250.0)
			global_position += velocity * dt
			if state_timer <= 0.0:
				state = "patrol"
				cooldown = 1.20


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 25.0)), 0, 3)
	var d := _aim_dir.normalized()
	var p := Vector2(-d.y, d.x)

	# Hampe vectorielle + empennage fin
	_push(_fg_pts, _fg_col, -d * 34.0, d * 36.0, col)
	_push(_thin_pts, _thin_col, -d * 34.0 + p * 6.0, -d * 24.0, COL_GOLD if stun_timer > 0.0 else COL_AMBER_HOT)
	_push(_thin_pts, _thin_col, -d * 34.0 - p * 6.0, -d * 24.0, COL_GOLD if stun_timer > 0.0 else COL_AMBER_HOT)

	# 3 chevrons articulés (vie diégétique)
	for i in range(3):
		var tip := d * (36.0 - float(i) * 18.0)
		var wing: float = 13.0 - float(i) * 1.5
		var c: Color = col if i < lit else COL_SCAR
		var pts: PackedVector2Array = _fg_pts if i < lit else _thin_pts
		var cols: PackedColorArray = _fg_col if i < lit else _thin_col
		_push(pts, cols, tip - d * 15.0 + p * wing, tip, c)
		_push(pts, cols, tip - d * 15.0 - p * wing, tip, c)

	# Sillages aérodynamiques pendant la charge
	if state == "charge":
		var trail_c := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.72)
		_push(_thin_pts, _thin_col, -d * 22.0 + p * 12.0, -d * 86.0 + p * 18.0, trail_c)
		_push(_thin_pts, _thin_col, -d * 22.0 - p * 12.0, -d * 86.0 - p * 18.0, trail_c)

	# Vecteur pointillé animé télégraphié (0.50 s)
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.36 + _tele_u * 0.64)
		_push_dashed(_thin_pts, _thin_col, d * 40.0, d * 420.0, 16.0, 10.0, tc, time_acc * 180.0)
		# Pointe de flèche de portée
		var tip_p := d * 420.0
		_push(_thin_pts, _thin_col, tip_p - d * 14.0 + p * 8.0, tip_p, tc)
		_push(_thin_pts, _thin_col, tip_p - d * 14.0 - p * 8.0, tip_p, tc)

	# Trace orthogonale ×i (90°)
	if _ortho_flash_t > 0.0:
		var a: float = clampf(_ortho_flash_t / 0.40, 0.0, 1.0)
		var cc := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, a * 0.90)
		_push(_thin_pts, _thin_col, Vector2.ZERO, _ortho_prev_dir * 68.0, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, a * 0.55))
		_push(_fg_pts, _fg_col, Vector2.ZERO, d * 78.0, cc)
		_arc(_thin_pts, _thin_col, Vector2.ZERO, 28.0, _ortho_prev_dir.angle(), d.angle(), 8, cc)

	_draw_stun_crown(46.0)
	_flush_batch(2.3)
