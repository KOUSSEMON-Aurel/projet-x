class_name EnemyVectorLancer
extends EnemyBase

## 2. Vecteur-Lancier (75 PV = 3 chevrons articulés).
## S'aligne sur le héros, trace un vecteur pointillé 0.48 s puis charge à 820 px/s.
## Contre : ×i (90°) dévie sa charge à angle droit et l'étourdit (30 dmg), pogo, [ = ].

const CHARGE_SPEED := 820.0
var _aim_dir := Vector2.LEFT
var _tele_u: float = 0.0
var _charge_hit_done: bool = false


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "vector_lancer"
	max_hp = 75
	radius = 36.0


func reset_entity() -> void:
	_aim_dir = Vector2.LEFT
	_tele_u = 0.0
	_charge_hit_done = false
	super.reset_entity()
	cooldown = 1.15


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive:
		return false
	_aim_dir = Vector2(-_aim_dir.y, _aim_dir.x).normalized()
	velocity = _aim_dir * 340.0
	apply_stun(1.8)
	take_damage(30, _aim_dir, true, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 12.0, 82.0, COL_CPLX, 0.34)
	return true


func _step_ai(dt: float, same_k: bool) -> void:
	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		return
	var to_h := hero_ref.get_center_global_position() - global_position
	var dist := to_h.length()
	match state:
		"patrol":
			var target := spawn_pos + Vector2(cos(time_acc * 1.0) * 60.0, sin(time_acc * 1.8) * 20.0)
			velocity = velocity.lerp((target - global_position) * 2.8, 1.0 - exp(-5.5 * dt))
			global_position += velocity * dt
			if to_h.length_squared() > 1.0:
				_aim_dir = _aim_dir.lerp(to_h.normalized(), 1.0 - exp(-6.0 * dt)).normalized()
			if dist < 660.0:
				cooldown -= dt
				if cooldown <= 0.0:
					state = "telegraph"
					state_timer = 0.48
					_aim_dir = to_h.normalized()
					if hub:
						hub.call("play_world_sfx", "telegraph", global_position, -4.8)
		"telegraph":
			state_timer -= dt
			_tele_u = 1.0 - clampf(state_timer / 0.48, 0.0, 1.0)
			if _tele_u < 0.45:
				_aim_dir = to_h.normalized()
			if state_timer <= 0.0:
				state = "charge"
				state_timer = 0.44
				_charge_hit_done = false
				velocity = _aim_dir * CHARGE_SPEED
				if hub:
					hub.call("play_world_sfx", "fire", global_position, -3.4)
		"charge":
			state_timer -= dt
			global_position += velocity * dt
			if not _charge_hit_done and dist <= 48.0 and hub:
				_charge_hit_done = true
				if hero_ref.try_parry_incoming(global_position, k_plane):
					apply_stun(1.6)
					take_damage(35, -_aim_dir, true, true)
					return
				hub.call("damage_hero", 1, _aim_dir * 380.0 + Vector2(0, -180.0), k_plane)
			if state_timer <= 0.0:
				state = "recover"
				state_timer = 0.72
				velocity *= 0.2
		"recover":
			state_timer -= dt
			velocity = velocity.lerp(spawn_pos - global_position, 1.0 - exp(-2.5 * dt)).limit_length(240.0)
			global_position += velocity * dt
			if state_timer <= 0.0:
				state = "patrol"
				cooldown = 1.15


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 25.0)), 0, 3)
	var d := _aim_dir.normalized()
	var p := Vector2(-d.y, d.x)

	# Hampe vectorielle
	_push(_fg_pts, _fg_col, -d * 34.0, d * 34.0, col)
	# 3 chevrons articulés (vie diégétique)
	for i in range(3):
		var tip := d * (34.0 - float(i) * 18.0)
		var c: Color = col if i < lit else COL_SCAR
		var pts: PackedVector2Array = _fg_pts if i < lit else _thin_pts
		var cols: PackedColorArray = _fg_col if i < lit else _thin_col
		_push(pts, cols, tip - d * 15.0 + p * (12.0 - float(i) * 1.5), tip, c)
		_push(pts, cols, tip - d * 15.0 - p * (12.0 - float(i) * 1.5), tip, c)

	if state == "telegraph":
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		var cur: float = 40.0
		while cur < 420.0:
			_push(_thin_pts, _thin_col, d * cur, d * minf(420.0, cur + 14.0), tc)
			cur += 24.0

	_flush_batch(2.3)
