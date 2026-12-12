class_name Slice02CircleReaper
extends CharacterBody2D

## Anomalie géométrique « Cercle-Faucheur » (Labo_Slice02 — batching draw_multiline_colors 0 allocation).
## - Même famille optique que L'Entité Astrolabe : anneaux brisés sombres & ambre-rouge + noyau instable.
## - Zéro barre de vie UI flottante : les 4 arcs extérieurs se fracturent directement sur son corps.
## - Télégraphie 0.45 s arrêtée proprement sur le sol + dards optiques renvoyables en parade ou court-circuités par '−'.

signal reaper_damaged(new_hp: int, max_hp: int, world_pos: Vector2, is_crit: bool)
signal reaper_reversed(world_pos: Vector2)
signal reaper_defeated(world_pos: Vector2)
signal reaper_telegraph_started(world_pos: Vector2)
signal reaper_fired(world_pos: Vector2)

enum ReaperState {
	PATROL,
	TELEGRAPH,
	RECOVER,
	STUNNED,
	DEFEATED,
}

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_AMBER_HALO: Texture2D = preload("res://labo/assets/amber_halo.png")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")

const COL_AMBER := Color(1.00, 0.37, 0.19, 0.98)
const COL_AMBER_HOT := Color(1.00, 0.68, 0.38, 1.0)
const COL_CRIMSON_ECHO := Color(0.46, 0.18, 0.22, 0.78)
const COL_DEAD_SCAR := Color(0.24, 0.28, 0.36, 0.22)
const COL_WHITE := Color(0.96, 0.98, 1.00, 0.98)
const COL_GOLD := Color(0.95, 0.82, 0.61, 0.98)
const COL_VOID_CORE := Color(0.020, 0.024, 0.042, 0.94)

const MAX_HP := 100
const OUTER_RADIUS := 44.0
const INNER_RADIUS := 27.0
const ORBIT_RADIUS := 56.0
const LANCE_SPEED := 700.0
const TELEGRAPH_DURATION := 0.45

var hp: int = MAX_HP
var state: int = ReaperState.PATROL
var spawn_anchor: Vector2 = Vector2(520.0, -118.0)
var hero_ref: Slice02Hero = null
var audio_ref: Slice02Audio = null

var _ang_vel: float = 2.6
var _outer_rot: float = 0.0
var _inner_rot: float = 0.0
var _orbit_angle: float = 0.0
var _target_angle: float = 0.0
var _tangent_dir: Vector2 = Vector2.LEFT
var _state_timer: float = 0.0
var _fire_cd: float = 1.15
var _local_hitstop: float = 0.0
var _flash_timer: float = 0.0
var _reversal_tint_timer: float = 0.0
var _patrol_phase: float = 0.0
var _telegraph_progress: float = 0.0
var _last_lit_arcs: int = 4

var _core_halo: Sprite2D
var _orb_halo: Sprite2D
var _core_dot: Sprite2D
var _orb_dot: Sprite2D
var _shard_particles: CPUParticles2D
var _lances_layer: Node2D
var _lances: Array[Dictionary] = []

# Buffers pré-alloués (0 allocation heap par frame, 1 seul objet CanvasCull)
var _reaper_redraw_dirty: bool = false
var _vbatch_body = VEC_BATCH_SCRIPT.new()
var _vbatch_lances = VEC_BATCH_SCRIPT.new()
var _pts_thin := PackedVector2Array()
var _col_thin := PackedColorArray()
var _pts_mid := PackedVector2Array()
var _col_mid := PackedColorArray()
var _pts_thick := PackedVector2Array()
var _col_thick := PackedColorArray()

var _l_pts_thin := PackedVector2Array()
var _l_col_thin := PackedColorArray()
var _l_pts_thick := PackedVector2Array()
var _l_col_thick := PackedColorArray()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	z_index = 5
	_build_nodes()
	reset_reaper(spawn_anchor)


func _build_nodes() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := CircleShape2D.new()
		sh.radius = 44.0
		cs.shape = sh
		add_child(cs)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_core_halo = Sprite2D.new()
	_core_halo.texture = TEX_AMBER_HALO
	_core_halo.material = add_mat
	_core_halo.scale = Vector2(1.65, 1.65)
	_core_halo.modulate = Color(1.0, 0.44, 0.22, 0.28)
	_core_halo.z_index = -1
	add_child(_core_halo)

	_orb_halo = Sprite2D.new()
	_orb_halo.texture = TEX_GOLD_HALO
	_orb_halo.material = add_mat
	_orb_halo.scale = Vector2(0.36, 0.36)
	_orb_halo.modulate = Color(1.0, 0.62, 0.32, 0.72)
	add_child(_orb_halo)

	_core_dot = Sprite2D.new()
	_core_dot.texture = TEX_GOLD_DOT
	_core_dot.scale = Vector2(0.24, 0.24)
	_core_dot.modulate = Color(1.0, 0.72, 0.46, 1.0)
	add_child(_core_dot)

	_orb_dot = Sprite2D.new()
	_orb_dot.texture = TEX_GOLD_DOT
	_orb_dot.scale = Vector2(0.32, 0.32)
	_orb_dot.modulate = Color(1.0, 0.62, 0.34, 1.0)
	add_child(_orb_dot)

	_shard_particles = CPUParticles2D.new()
	_shard_particles.emitting = false
	_shard_particles.one_shot = true
	_shard_particles.explosiveness = 0.94
	_shard_particles.amount = 22
	_shard_particles.lifetime = 0.52
	_shard_particles.spread = 180.0
	_shard_particles.initial_velocity_min = 85.0
	_shard_particles.initial_velocity_max = 290.0
	_shard_particles.gravity = Vector2(0.0, 220.0)
	_shard_particles.scale_amount_min = 1.8
	_shard_particles.scale_amount_max = 4.4
	_shard_particles.color = Color(1.0, 0.62, 0.30, 0.94)
	add_child(_shard_particles)

	_lances_layer = Node2D.new()
	_lances_layer.top_level = true
	_lances_layer.z_index = 7
	_lances_layer.draw.connect(_draw_lances_world)
	add_child(_lances_layer)


func reset_reaper(anchor: Vector2) -> void:
	spawn_anchor = anchor
	global_position = anchor
	velocity = Vector2.ZERO
	hp = MAX_HP
	_last_lit_arcs = 4
	state = ReaperState.PATROL
	_ang_vel = 2.6
	_outer_rot = 0.0
	_inner_rot = 0.0
	_orbit_angle = 0.0
	_fire_cd = 1.05
	_local_hitstop = 0.0
	_flash_timer = 0.0
	_reversal_tint_timer = 0.0
	_telegraph_progress = 0.0
	visible = true
	_core_halo.visible = true
	_orb_halo.visible = true
	_core_dot.visible = true
	_orb_dot.visible = true
	_set_collision_enabled(true)
	clear_all_lances()
	reset_physics_interpolation()
	queue_redraw()


func _set_collision_enabled(enabled: bool) -> void:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs:
		cs.set_deferred("disabled", not enabled)


func clear_all_lances() -> void:
	_lances.clear()
	if is_instance_valid(_lances_layer):
		_lances_layer.queue_redraw()


func is_alive() -> bool:
	return state != ReaperState.DEFEATED and hp > 0


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop = maxf(_local_hitstop, sec)


func step_simulation(sim_delta: float) -> void:
	_update_lances(sim_delta)
	if state == ReaperState.DEFEATED:
		return

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - sim_delta)
	if _reversal_tint_timer > 0.0:
		_reversal_tint_timer = maxf(0.0, _reversal_tint_timer - sim_delta)

	if _local_hitstop > 0.0:
		_local_hitstop = maxf(0.0, _local_hitstop - sim_delta)
		queue_redraw()
		return

	_patrol_phase += sim_delta
	match state:
		ReaperState.PATROL:
			_orbit_angle += _ang_vel * sim_delta
			_outer_rot += _ang_vel * 0.45 * sim_delta
			_inner_rot -= _ang_vel * 0.72 * sim_delta
			_fire_cd -= sim_delta
			var patrol_target := spawn_anchor + Vector2(sin(_patrol_phase * 1.15) * 84.0, cos(_patrol_phase * 1.75) * 22.0)
			if is_instance_valid(hero_ref):
				var hero_dx: float = clampf(hero_ref.global_position.x - spawn_anchor.x, -170.0, 170.0)
				patrol_target.x = spawn_anchor.x + hero_dx * 0.24 + sin(_patrol_phase * 1.25) * 74.0
			velocity = (patrol_target - global_position) * 4.0
			move_and_slide()
			if _fire_cd <= 0.0 and is_instance_valid(hero_ref):
				_begin_telegraph()

		ReaperState.TELEGRAPH:
			_state_timer -= sim_delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * sim_delta))
			move_and_slide()
			var spin_sgn: float = 1.0 if _ang_vel >= 0.0 else -1.0
			_telegraph_progress = 1.0 - clampf(_state_timer / TELEGRAPH_DURATION, 0.0, 1.0)
			_outer_rot += _ang_vel * (0.9 + _telegraph_progress * 1.2) * sim_delta
			_inner_rot -= _ang_vel * 1.4 * sim_delta
			if _telegraph_progress < 0.36 and is_instance_valid(hero_ref):
				var aim := (hero_ref.global_position + Vector2(0.0, -44.0) - global_position).normalized()
				_target_angle = aim.angle() - spin_sgn * PI * 0.5
				_orbit_angle = lerp_angle(_orbit_angle, _target_angle, 1.0 - exp(-22.0 * sim_delta))
				_tangent_dir = Vector2(-sin(_orbit_angle) * spin_sgn, cos(_orbit_angle) * spin_sgn).normalized()
			else:
				_orbit_angle = lerp_angle(_orbit_angle, _target_angle, 1.0 - exp(-24.0 * sim_delta))
			if _state_timer <= 0.0:
				_fire_tangent_lance()

		ReaperState.RECOVER:
			_state_timer -= sim_delta
			_orbit_angle += _ang_vel * sim_delta
			_outer_rot += _ang_vel * 0.50 * sim_delta
			_inner_rot -= _ang_vel * 0.70 * sim_delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * sim_delta))
			move_and_slide()
			if _state_timer <= 0.0:
				state = ReaperState.PATROL
				_fire_cd = 1.25

		ReaperState.STUNNED:
			_state_timer -= sim_delta
			_orbit_angle += _ang_vel * 0.65 * sim_delta
			_outer_rot += _ang_vel * 0.80 * sim_delta
			_inner_rot -= _ang_vel * 0.90 * sim_delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * sim_delta))
			move_and_slide()
			if _state_timer <= 0.0:
				_ang_vel = 2.6
				state = ReaperState.PATROL
				_fire_cd = 0.85

	var orb_local := Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS
	_orb_halo.position = orb_local
	_orb_dot.position = orb_local
	_core_halo.modulate = Color(0.95, 0.92, 0.72, 0.42) if _reversal_tint_timer > 0.0 else Color(1.0, 0.44, 0.22, 0.28)
	_reaper_redraw_dirty = true


func flush_deferred_redraw(immediate: bool) -> void:
	if _reaper_redraw_dirty or immediate:
		_reaper_redraw_dirty = false
		queue_redraw()


func _begin_telegraph() -> void:
	state = ReaperState.TELEGRAPH
	_state_timer = TELEGRAPH_DURATION
	_telegraph_progress = 0.0
	var spin_sgn: float = 1.0 if _ang_vel >= 0.0 else -1.0
	var aim := (hero_ref.global_position + Vector2(0.0, -44.0) - global_position).normalized()
	_target_angle = aim.angle() - spin_sgn * PI * 0.5
	_tangent_dir = aim
	if audio_ref:
		audio_ref.play_sfx("telegraph", -5.5, 0.98, 1.05, 0.24, "amber")
	reaper_telegraph_started.emit(global_position + Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS)


func _fire_tangent_lance() -> void:
	state = ReaperState.RECOVER
	_state_timer = 0.52
	_telegraph_progress = 0.0
	var spawn_p: Vector2 = global_position + Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS
	_lances.append({
		"pos": spawn_p,
		"vel": _tangent_dir * LANCE_SPEED,
		"life": 2.4,
		"reflected": false,
	})
	if audio_ref:
		audio_ref.play_sfx("fire", -3.5, 0.95, 1.04, 0.30, "amber")
	reaper_fired.emit(spawn_p)


func _update_lances(sim_delta: float) -> void:
	if _lances.is_empty():
		return
	for i in range(_lances.size() - 1, -1, -1):
		if i >= _lances.size():
			continue
		var d: Dictionary = _lances[i]
		d["life"] = float(d["life"]) - sim_delta
		var vel: Vector2 = d["vel"]
		var pos: Vector2 = (d["pos"] as Vector2) + vel * sim_delta
		d["pos"] = pos

		var removed := false
		if bool(d["reflected"]):
			if is_alive() and pos.distance_to(global_position) <= 58.0:
				_take_damage(50, true, vel.normalized(), pos)
				if state == ReaperState.DEFEATED:
					break
				state = ReaperState.STUNNED
				_state_timer = 0.90
				if i < _lances.size():
					_lances.remove_at(i)
				removed = true
		else:
			if is_instance_valid(hero_ref):
				var hero_center: Vector2 = hero_ref.global_position + Vector2(0.0, -44.0)
				if hero_ref.try_parry_incoming(pos):
					d["reflected"] = true
					var ret_dir: Vector2 = (global_position - pos).normalized() if is_alive() else -vel.normalized()
					d["vel"] = ret_dir * (LANCE_SPEED * 1.55)
					d["life"] = 1.6
					continue
				if pos.distance_to(hero_center) <= 30.0:
					if hero_ref.receive_enemy_hit(1, Vector2(signf(vel.x) * 300.0, -200.0), pos):
						if i < _lances.size():
							_lances.remove_at(i)
						removed = true

		if not removed and (float(d["life"]) <= 0.0 or pos.y >= -4.0):
			if i < _lances.size():
				_lances.remove_at(i)

	if is_instance_valid(_lances_layer):
		_lances_layer.queue_redraw()


func take_melee_hit(dmg: int, hit_dir: Vector2, hit_pos: Vector2) -> void:
	if not is_alive():
		return
	velocity += Vector2(hit_dir.x * 240.0, hit_dir.y * 110.0)
	trigger_local_hitstop(0.055)
	_take_damage(dmg, false, hit_dir, hit_pos)


func apply_minus_reversal(dir: Vector2, hit_pos: Vector2) -> void:
	if not is_alive():
		return
	_ang_vel = -8.2
	_reversal_tint_timer = 1.35
	state = ReaperState.STUNNED
	_state_timer = 1.35
	velocity = Vector2(dir.x * 230.0, -75.0)
	trigger_local_hitstop(0.065)

	for d in _lances:
		if not bool(d["reflected"]):
			var pos: Vector2 = d["pos"]
			d["reflected"] = true
			d["vel"] = (global_position - pos).normalized() * (LANCE_SPEED * 1.65)
			d["life"] = 1.4

	if audio_ref:
		audio_ref.play_sfx("invert", -1.8, 0.98, 1.03, 0.85, "gold")
	reaper_reversed.emit(global_position)
	_take_damage(65, true, dir, hit_pos)


func _take_damage(amount: int, is_crit: bool, _hit_dir: Vector2, hit_pos: Vector2) -> void:
	hp = maxi(0, hp - amount)
	_flash_timer = 0.14
	var lit_arcs: int = int(ceil(clampf(float(hp) / float(MAX_HP), 0.0, 1.0) * 4.0))
	if lit_arcs < _last_lit_arcs:
		_last_lit_arcs = lit_arcs
		_shard_particles.color = COL_GOLD if (is_crit or _reversal_tint_timer > 0.0) else COL_AMBER_HOT
		_shard_particles.restart()
		_shard_particles.emitting = true

	reaper_damaged.emit(hp, MAX_HP, hit_pos, is_crit)
	if hp <= 0:
		_defeat()
	elif audio_ref and not is_crit:
		audio_ref.play_sfx("strike", -3.0, 0.88, 0.96, 0.38, "white")
	queue_redraw()


func _defeat() -> void:
	state = ReaperState.DEFEATED
	_set_collision_enabled(false)
	clear_all_lances()
	_core_halo.visible = false
	_orb_halo.visible = false
	_core_dot.visible = false
	_orb_dot.visible = false
	_shard_particles.color = COL_GOLD
	_shard_particles.amount = 30
	_shard_particles.restart()
	_shard_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("shatter", -1.8, 0.97, 1.03, 0.95, "gold")
	reaper_defeated.emit(global_position)
	queue_redraw()


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _append_arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, radius: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var prev := center + Vector2(cos(a0), sin(a0)) * radius
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := center + Vector2(cos(a), sin(a)) * radius
		_push(pts, cols, prev, cur, c)
		prev = cur


func _draw() -> void:
	if state == ReaperState.DEFEATED:
		return

	_pts_thin.clear()
	_col_thin.clear()
	_pts_mid.clear()
	_col_mid.clear()
	_pts_thick.clear()
	_col_thick.clear()

	var lit_arcs: int = int(ceil(clampf(float(hp) / float(MAX_HP), 0.0, 1.0) * 4.0))
	var is_rev: bool = _reversal_tint_timer > 0.0
	var is_flash: bool = _flash_timer > 0.0

	var col_primary: Color = COL_WHITE if is_flash else (COL_GOLD if is_rev else COL_AMBER)
	var col_hot: Color = COL_WHITE if (is_flash or is_rev) else COL_AMBER_HOT
	var col_echo: Color = Color(0.45, 0.55, 0.72, 0.68) if is_rev else COL_CRIMSON_ECHO

	draw_circle(Vector2.ZERO, 20.0, COL_VOID_CORE)

	var echo_off := Vector2(-2.6, 1.5)
	for seg in range(4):
		var a_start: float = _outer_rot + float(seg) * (TAU * 0.25) + 0.14
		var a_end: float = _outer_rot + float(seg + 1) * (TAU * 0.25) - 0.14
		if seg < lit_arcs:
			_append_arc(_pts_thin, _col_thin, echo_off, OUTER_RADIUS, a_start + 0.06, a_end - 0.04, 6, col_echo)
			var split_a: float = lerpf(a_start, a_end, 0.68)
			_append_arc(_pts_thick, _col_thick, Vector2.ZERO, OUTER_RADIUS, a_start, split_a, 5, col_primary)
			_append_arc(_pts_mid, _col_mid, Vector2.ZERO, OUTER_RADIUS, split_a + 0.09, a_end, 4, col_hot)
			for t_u in [0.18, 0.52, 0.86]:
				var ang: float = lerpf(a_start, a_end, t_u)
				var d := Vector2(cos(ang), sin(ang))
				var ext: float = 7.5 if t_u == 0.52 else 4.5
				_push(_pts_thin, _col_thin, d * (OUTER_RADIUS - 3.0), d * (OUTER_RADIUS + ext), col_hot)
		else:
			_append_arc(_pts_thin, _col_thin, Vector2.ZERO, OUTER_RADIUS, a_start + 0.16, a_end - 0.16, 4, COL_DEAD_SCAR)

	for k in range(3):
		var b0: float = _inner_rot + float(k) * (TAU / 3.0) + 0.18
		var b1: float = b0 + 1.22
		_append_arc(_pts_thin, _col_thin, echo_off * 0.7, INNER_RADIUS, b0, b1, 5, col_echo)
		_append_arc(_pts_mid, _col_mid, Vector2.ZERO, INNER_RADIUS, b0, b1 - 0.12, 5, col_hot)

	var core_rot: float = sin(_patrol_phase * 3.1) * 0.28 + _inner_rot * 0.45
	var cr: float = 12.5 + (2.0 if state == ReaperState.TELEGRAPH else 0.0)
	var v0 := Vector2(0.0, -cr).rotated(core_rot)
	var v1 := Vector2(cr * 0.74, 0.0).rotated(core_rot)
	var v2 := Vector2(0.0, cr).rotated(core_rot)
	var v3 := Vector2(-cr * 0.74, 0.0).rotated(core_rot)
	_push(_pts_mid, _col_mid, v0.lerp(v1, 0.14), v0.lerp(v1, 0.86), col_primary)
	_push(_pts_mid, _col_mid, v1.lerp(v2, 0.14), v1.lerp(v2, 0.86), col_primary)
	_push(_pts_mid, _col_mid, v2.lerp(v3, 0.14), v2.lerp(v3, 0.86), col_primary)
	_push(_pts_mid, _col_mid, v3.lerp(v0, 0.14), v3.lerp(v0, 0.86), col_primary)

	var orb_pos := Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS
	_append_arc(_pts_thin, _col_thin, orb_pos, 8.0, _orbit_angle - 0.8, _orbit_angle + 0.8, 6, col_hot)

	if state == ReaperState.TELEGRAPH:
		var ray_len: float = 760.0
		var orb_world: Vector2 = global_position + orb_pos
		var hit_floor := false
		if _tangent_dir.y > 0.01 and orb_world.y < 0.0:
			var t_floor: float = (0.0 - orb_world.y) / _tangent_dir.y
			if t_floor > 0.0 and t_floor < ray_len:
				ray_len = t_floor
				hit_floor = true
		var alpha_t: float = 0.36 + _telegraph_progress * 0.60
		var ray_col := Color(1.0, 0.44 + _telegraph_progress * 0.42, 0.22 + _telegraph_progress * 0.32, alpha_t)
		var ray_end: Vector2 = orb_pos + _tangent_dir * ray_len
		_push(_pts_mid, _col_mid, orb_pos, ray_end, ray_col)
		var perp := _tangent_dir.orthogonal()
		var dist_tick: float = 76.0 - _telegraph_progress * 22.0
		while dist_tick < ray_len - 16.0:
			var dp: Vector2 = orb_pos + _tangent_dir * dist_tick
			_push(_pts_thin, _col_thin, dp - perp * 4.0, dp + perp * 4.0, Color(ray_col.r, ray_col.g, ray_col.b, alpha_t * 0.72))
			dist_tick += 80.0
		if hit_floor:
			_append_arc(_pts_thin, _col_thin, ray_end, 7.0, PI, TAU, 8, Color(ray_col.r, ray_col.g, ray_col.b, alpha_t * 0.80))

	if _pts_thin.size() >= 2:
		draw_multiline_colors(_pts_thin, _col_thin, 1.0, false)
	_vbatch_body.begin()
	_vbatch_body.add_lines(_pts_mid, _col_mid, 1.90)
	_vbatch_body.add_lines(_pts_thick, _col_thick, 2.75)
	_vbatch_body.end_and_draw(self)


func _draw_lances_world() -> void:
	if _lances.is_empty():
		return
	_l_pts_thin.clear()
	_l_col_thin.clear()
	_l_pts_thick.clear()
	_l_col_thick.clear()

	for d in _lances:
		var pos: Vector2 = d["pos"]
		var vel: Vector2 = d["vel"]
		var dir: Vector2 = vel.normalized()
		var perp: Vector2 = dir.orthogonal()
		var is_ref: bool = bool(d["reflected"])

		var col_main: Color = COL_GOLD if is_ref else COL_AMBER_HOT
		var col_echo: Color = Color(0.55, 0.72, 0.92, 0.55) if is_ref else COL_CRIMSON_ECHO
		var tail: Vector2 = pos - dir * (40.0 if is_ref else 32.0)
		var head: Vector2 = pos + dir * 14.0

		_push(_l_pts_thin, _l_col_thin, tail + Vector2(-2.0, 2.0), head + Vector2(-2.0, 2.0), col_echo)
		_push(_l_pts_thin, _l_col_thin, pos - dir * 4.0 + perp * 5.0, head, col_main)
		_push(_l_pts_thin, _l_col_thin, pos - dir * 4.0 - perp * 5.0, head, col_main)
		_push(_l_pts_thick, _l_col_thick, tail, head, col_main)
		_push(_l_pts_thin, _l_col_thin, pos - dir * 10.0, head, COL_WHITE)

	_vbatch_lances.begin()
	_vbatch_lances.add_lines(_l_pts_thick, _l_col_thick, 2.50)
	_vbatch_lances.add_lines(_l_pts_thin, _l_col_thin, 1.35)
	_vbatch_lances.end_and_draw(_lances_layer)
