class_name EnemyCircleReaper
extends EnemyBase

## 1. Cercle-Faucheur (100 PV = 4 arcs concentriques ambre-rouge autour d'un losange instable).
## Orbite, trace une ligne tangente 0.45 s puis tire une lance rapide.
## Contre : Parade sèche, [−] inverse sa polarité et étourdit, plan k = -1 esquive.

var _ang_vel: float = 2.5
var _rot: float = 0.0
var _tangent := Vector2.LEFT
var _tele_u: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "circle_reaper"
	max_hp = 100
	radius = 44.0


func reset_entity() -> void:
	_ang_vel = 2.5
	_rot = 0.0
	_tele_u = 0.0
	super.reset_entity()
	cooldown = 1.25


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "minus":
		_ang_vel = -_ang_vel
		apply_stun(1.45)
		take_damage(45, dir, true, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 92.0, COL_GOLD, 0.36)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_ai(dt: float, same_k: bool) -> void:
	_rot += _ang_vel * dt * (0.45 if state == "patrol" else 1.25)
	if not is_instance_valid(hero_ref) or not same_k:
		state = "patrol"
		_tele_u = 0.0
		return
	var to_h := hero_ref.get_center_global_position() - global_position
	var dist := to_h.length()
	match state:
		"patrol":
			_tele_u = 0.0
			var target := spawn_pos + Vector2(sin(time_acc * 1.15) * 72.0, cos(time_acc * 1.65) * 18.0)
			velocity = velocity.lerp((target - global_position) * 3.2, 1.0 - exp(-6.0 * dt))
			global_position += velocity * dt
			if dist < 680.0:
				cooldown -= dt
				if cooldown <= 0.0:
					state = "telegraph"
					state_timer = 0.45
					_tangent = to_h.normalized()
					if hub:
						hub.call("play_world_sfx", "telegraph", global_position, -5.0)
		"telegraph":
			state_timer -= dt
			_tele_u = 1.0 - clampf(state_timer / 0.45, 0.0, 1.0)
			if _tele_u < 0.35:
				_tangent = to_h.normalized()
			if state_timer <= 0.0:
				if hub:
					hub.call("spawn_projectile", global_position + _tangent * 40.0, _tangent * 680.0, k_plane, false, 28.0)
					hub.call("play_world_sfx", "fire", global_position, -3.8)
				state = "recover"
				state_timer = 0.65
		"recover":
			state_timer -= dt
			_tele_u = 0.0
			if state_timer <= 0.0:
				state = "patrol"
				cooldown = 1.35


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 25.0)), 0, 4)

	# 4 arcs extérieurs (vie diégétique)
	for i in range(4):
		var a0: float = _rot + float(i) * PI * 0.5 + 0.14
		var a1: float = _rot + float(i + 1) * PI * 0.5 - 0.14
		if i < lit:
			_arc(_fg_pts, _fg_col, Vector2.ZERO, 42.0, a0, a1, 10, col)
			_arc(_thin_pts, _thin_col, Vector2(-2, 2), 42.0, a0, a1, 8, COL_CRIMSON)
		else:
			_arc(_thin_pts, _thin_col, Vector2.ZERO, 42.0, a0, a1, 6, COL_SCAR)

	# Anneau interne + losange noyau instable
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 24.0, -_rot * 1.4, -_rot * 1.4 + 2.4, 8, COL_AMBER_HOT if flash_timer <= 0.0 else COL_WHITE)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 24.0, -_rot * 1.4 + PI, -_rot * 1.4 + PI + 2.4, 8, col)
	var r: float = 11.0
	_push(_fg_pts, _fg_col, Vector2(0, -r), Vector2(r * 0.78, 0), col)
	_push(_fg_pts, _fg_col, Vector2(r * 0.78, 0), Vector2(0, r), col)
	_push(_fg_pts, _fg_col, Vector2(0, r), Vector2(-r * 0.78, 0), col)
	_push(_fg_pts, _fg_col, Vector2(-r * 0.78, 0), Vector2(0, -r), col)

	# Ligne tangente télégraphiée (0.45 s)
	if state == "telegraph" and _tele_u > 0.0:
		var tc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.35 + _tele_u * 0.65)
		_push(_thin_pts, _thin_col, _tangent * 36.0, _tangent * (520.0 * (0.4 + 0.6 * _tele_u)), tc)

	_flush_batch(2.3)
