class_name EnemyVectorLancer
extends EnemyBase

## 2. Arrow-Knight / Vecteur-Lancier (v⃗) — 75 PV = 3 chevrons d'armure articulés.
## Chevalier-flèche profilé au heaume triangulaire : s'accroupit 0.50 s puis charge à 800 px/s.
## Contres : ×i (90°) dévie sa charge à angle droit avec symbole géométrique `90°` (34 dmg + stun 1.85 s),
## Parade sèche (35 dmg + stun 1.7 s), [−] inverse son vecteur (`−v⃗!`, 42 dmg + stun), Pogo.

const CHARGE_SPEED := 800.0
var _aim_dir := Vector2.LEFT
var _tele_u: float = 0.0
var _charge_hit_done: bool = false
var _ortho_flash_t: float = 0.0
var _ortho_prev_dir := Vector2.LEFT


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "vector_lancer"
	max_hp = 75
	radius = 38.0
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
	_ortho_flash_t = 0.85
	_aim_dir = Vector2(-_aim_dir.y, _aim_dir.x).normalized()
	velocity = _aim_dir * 340.0
	_tele_u = 0.0
	apply_stun(1.85)
	take_damage(34, _aim_dir, true, true)
	_emit_callout("×i ↻ 90°", COL_CPLX, true)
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
		_emit_callout("−v⃗!", COL_GOLD, true)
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
					_emit_callout("PARADE! −v⃗", COL_GOLD, true)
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
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 25.0)), 0, 3)
	var d := _aim_dir.normalized()
	var p := Vector2(-d.y, d.x)

	# 1. Corps-lance obsidienne articulé + heaume-flèche profilé
	var tip_front := d * 42.0
	var wing_l := d * 4.0 + p * 21.0
	var wing_r := d * 4.0 - p * 21.0
	var tail_l := -d * 34.0 + p * 11.0
	var tail_r := -d * 34.0 - p * 11.0
	var tail_c := -d * 24.0
	_draw_filled_quad(d * 10.0 + p * 11.0, d * 10.0 - p * 11.0, tail_r, tail_l, COL_OBSIDIAN)
	_draw_filled_tri(tip_front, wing_l, wing_r, COL_OBSIDIAN_WARM)
	# Empennage de chevalier
	_draw_filled_tri(-d * 18.0, -d * 38.0 + p * 14.0, tail_c, COL_OBSIDIAN)
	_draw_filled_tri(-d * 18.0, -d * 38.0 - p * 14.0, tail_c, COL_OBSIDIAN)

	# Contour lumineux principal du heaume-flèche + hampe centrale
	_push_glow_fg(-d * 34.0, tip_front, col, 0.30)
	_push_glow_fg(wing_l, tip_front, COL_AMBER_HOT if state == "charge" else col, 0.32)
	_push_glow_fg(wing_r, tip_front, COL_AMBER_HOT if state == "charge" else col, 0.32)
	_push(_fg_pts, _fg_col, wing_l, wing_r, COL_GOLD if stun_timer > 0.0 else col)

	# 2. 3 chevrons d'épaulière diégétiques (3/3 -> 0/3 = 75 PV)
	for i in range(3):
		var c_tip := d * (24.0 - float(i) * 16.0)
		var w_span: float = 19.0 - float(i) * 2.2
		var c_ok: bool = i < lit
		var c: Color = (COL_GOLD if (i == 0 and state == "charge") else col) if c_ok else COL_SCAR
		if c_ok:
			_push_glow_fg(c_tip - d * 14.0 + p * w_span, c_tip, c, 0.24)
			_push_glow_fg(c_tip - d * 14.0 - p * w_span, c_tip, c, 0.24)
		else:
			_push(_thin_pts, _thin_col, c_tip - d * 14.0 + p * w_span, c_tip, c)
			_push(_thin_pts, _thin_col, c_tip - d * 14.0 - p * w_span, c_tip, c)

	# 3. Lignes de vitesse aérodynamiques pendant la charge
	if state == "charge":
		var trail_c := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.85)
		_push_glow_fg(-d * 14.0 + p * 15.0, -d * 98.0 + p * 22.0, trail_c, 0.26)
		_push_glow_fg(-d * 14.0 - p * 15.0, -d * 98.0 - p * 22.0, trail_c, 0.26)
		_push(_thin_pts, _thin_col, -d * 24.0, -d * 116.0, COL_WHITE)

	# 4. Vecteur pointillé animé de télégraphe (0.50 s)
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.42 + _tele_u * 0.58)
		_push_dashed(_thin_pts, _thin_col, d * 44.0, d * 420.0, 16.0, 10.0, tc, time_acc * 180.0)
		var tip_p := d * 420.0
		_push_glow_fg(tip_p - d * 16.0 + p * 9.0, tip_p, tc, 0.22)
		_push_glow_fg(tip_p - d * 16.0 - p * 9.0, tip_p, tc, 0.22)

	# 5. Symbole géométrique d'angle droit `90°` éclatant lors d'un contre ×i !
	if _ortho_flash_t > 0.0:
		var a: float = clampf(_ortho_flash_t / 0.85, 0.0, 1.0)
		var cc := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, a)
		var prev_d := _ortho_prev_dir.normalized()
		_push(_thin_pts, _thin_col, Vector2.ZERO, prev_d * 68.0, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, a * 0.65))
		_push_glow_fg(Vector2.ZERO, d * 82.0, cc, 0.32)
		# Petit carré d'angle droit parfait entre prev_d et d !
		var sq_s: float = 20.0
		var corner := prev_d * sq_s + d * sq_s
		_push_glow_fg(prev_d * sq_s, corner, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a), 0.30)
		_push_glow_fg(d * sq_s, corner, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a), 0.30)

	_draw_stun_crown(48.0)
	_flush_batch_v3(2.8, 6.0)

	# 6. Yeux expressifs dans le heaume triangulaire + glyphe v⃗ + label 90°
	var eye_c := d * 15.0
	_draw_avm_eyes(eye_c, 5.5, 4.0, COL_WHITE if state == "charge" else COL_AMBER_HOT, d, 0.35 + _tele_u * 0.65, true)
	_draw_glyph_centered(-d * 10.0 + Vector2(0.0, -20.0), "v⃗", 16, COL_GOLD if stun_timer > 0.0 else COL_WHITE)
	if _ortho_flash_t > 0.0:
		var oa: float = clampf(_ortho_flash_t / 0.85, 0.0, 1.0)
		var mid90 := (_ortho_prev_dir.normalized() + d).normalized() * 44.0
		_draw_glyph_centered(mid90, "90°", 16, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, oa))

	_end_draw_xform(use_xform)
