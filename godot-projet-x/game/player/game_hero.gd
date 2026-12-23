class_name GameHero
extends CharacterBody2D

## Contrôleur complet de L'Entité Astrolabe pour « Projet X : L'Atlas de l'Astrolabe ».
## - Réutilise directement AstrolabeHeroRig.tscn (commit 364ca84) dans un pivot sans scale négatif.
## - Socle mouvement Celeste × Hollow Knight identique à Slice02Hero.
## - Ajouts : courbes y=f(x) (Frenet), anneaux polaires (r, θ), combo 3 coups + Pogo + Parade,
##   Soin par Résonance (H), 5 pouvoirs de Repère Local (j -> -j, Vecteur v, Plan k, ×i, w),
##   opérateurs manipulables unifiés, drop-through (S + Espace), et Rappel Asymptotique (0.42 s).
## - ZÉRO Engine.time_scale global : piloté de façon déterministe via step_hero(real_dt, world_scale).

signal hero_hp_changed(hp: int, max_hp: int)
signal hero_resonance_changed(resonance: float)
signal hero_k_changed(k_plane: int)
signal hero_w_changed(w_value: float)
signal hero_holding_changed(holding: bool, symbol: String)
signal hero_slowmo_requested(active: bool, scale_val: float)
signal hero_complex_rot_triggered(center: Vector2, radius: float)
signal hero_melee_swing(origin: Vector2, dir: Vector2, radius: float, dmg: int, is_pogo: bool, is_parry_start: bool)
signal hero_operator_launched(piece: MathOperatorPiece)
signal hero_sfx(key: String, db: float, pmin: float, pmax: float, pulse: float)
signal hero_jumped(pos: Vector2, is_double: bool, vel: Vector2)
signal hero_landed(pos: Vector2, impact: float, k: int)
signal hero_parried(pos: Vector2)
signal hero_healed(pos: Vector2)
signal hero_died()
signal hero_asymptote_started()
signal hero_first_moved()
signal hero_surface_wave(pos: Vector2, col: Color, k: int)
signal hero_action_wind(pos: Vector2, dir: Vector2, strength: float)
signal hero_aim_target_locked(target_info: Dictionary)

const RIG_SCENE: PackedScene = preload("res://labo/hero/AstrolabeHeroRig.tscn")

# Constantes validées (Slice02Hero)
const MOVE_SPEED := 430.0
const GROUND_ACCEL := 3200.0
const GROUND_DECEL := 3800.0
const SKID_DECEL := 5400.0
const AIR_ACCEL := 2600.0
const AIR_DECEL := 1650.0
const JUMP_VELOCITY := -840.0
const DOUBLE_JUMP_VELOCITY := -790.0
const POGO_VELOCITY := -720.0
const GRAVITY_UP := 1960.0
const GRAVITY_DOWN := 2580.0
const APEX_GRAVITY_MULT := 0.64
const APEX_VEL_THRESH := 105.0
const MAX_FALL_SPEED := 1120.0
const COYOTE_TIME := 0.11
const JUMP_BUFFER_TIME := 0.12
const CORNER_CORRECTION_PX := 8

const DODGE_SPEED := 740.0
const DODGE_DURATION := 0.14
const DODGE_IFRAMES := 0.18
const DODGE_COOLDOWN := 0.50

const ATTACK_DURATION := 0.17
const ATTACK_COOLDOWN := 0.25
const PARRY_WINDOW := 0.16
const MAX_AIM_HOLD := 1.50
const HOLD_AIM_THRESHOLD := 0.18
const AIM_SLOWMO_SCALE := 0.22
const OPERATOR_PICKUP_RADIUS := 210.0
const AIM_ASSIST_CONE_RAD := 0.34906585 # ±20°
const AIM_ASSIST_MAX_DIST := 760.0
const COMPLEX_ROT_RADIUS_BASE := 220.0
const COMPLEX_ROT_RADIUS_AWAKENED := 255.0
const MAX_VEC_HOLD := 1.20
const VEC_COOLDOWN := 0.85
const VEC_DASH_DUR := 0.06
const ROT_I_COOLDOWN := 1.10
const J_FLIP_DURATION := 3.0
const RECALL_DURATION := 0.42

var geometry: AtlasGeometry = null
var math_field: MathField = null
var game_state: GameState = null
var local_frame: LocalFrameController = null

var hp: int = 4
var max_hp: int = 4
var resonance: float = 0.0
var facing: int = 1
var k_plane: int = 0
var w_value: float = 0.0
var gravity_sign: float = 1.0 # +1 normal, -1 inversé (j -> -j)
var input_enabled: bool = true
var title_listen_move: bool = false

var is_aiming_hold: bool = false
var is_carry_toggle: bool = false
var aim_direction := Vector2.RIGHT
var held_piece: MathOperatorPiece = null
var is_vector_aiming: bool = false
var vector_target := Vector2.ZERO
var is_recalling: bool = false

var last_safe_pos := Vector2.ZERO
var last_safe_k: int = 0
var on_curve_idx: int = -1
var on_polar_idx: int = -1
var polar_angle: float = -PI * 0.5
var _polar_reattach_cd: float = 0.0
var _polar_orbit_speed: float = 0.0
var _curve_surf_boost: float = 0.0
var _on_inv_ceiling: bool = false
var ending_ascend_active: bool = false
var ending_ascend_target := Vector2(0.0, -240.0)

# Entrées scriptées (pour audits CLI, benchmarks & captures — zéro bot de fun)
var scripted_active: bool = false
var scripted_dir: float = 0.0
var scripted_dir_y: float = 0.0
var scripted_jump_held: bool = false
var scripted_jump_queued: bool = false
var scripted_dash_queued: bool = false
var scripted_attack_queued: bool = false
var scripted_aim_vec := Vector2.RIGHT

var _coyote_timer: float = 0.0
var _jump_buf_timer: float = 0.0
var _k_hover_timer: float = 0.0
var _drop_through_timer: float = 0.0
var _air_jumps_left: int = 1
var _was_grounded: bool = true
var _last_vy: float = 0.0
var _prev_vx: float = 0.0
var _prev_pos := Vector2.ZERO
var _is_skidding: bool = false
var _skid_sfx_cd: float = 0.0

var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_cd: float = 0.0
var _parry_window: float = 0.0
var _combo_step: int = 0
var _combo_reset: float = 0.0
var _hitstop_timer: float = 0.0

var _aim_hold_timer: float = 0.0
var _grab_btn_held: bool = false
var _grab_btn_elapsed: float = 0.0
var _aim_slowmo_active: bool = false
var _smart_vec_active: bool = false
var _smart_vec_elapsed: float = 0.0
var _aim_candidates: Array[Dictionary] = []
var _aim_locked_id: String = ""
var _aim_target_info: Dictionary = {}
var _smart_w_target_active: bool = false
var _smart_w_target_val: float = 0.0
var _vec_hold_timer: float = 0.0
var _vec_cd: float = 0.0
var _vec_dash_timer: float = 0.0
var _vec_dash_start := Vector2.ZERO
var _vec_dash_end := Vector2.ZERO
var _j_flip_timer: float = 0.0
var _rot_i_cd: float = 0.0

var _recall_timer: float = 0.0
var _recall_p0 := Vector2.ZERO
var _recall_ctrl := Vector2.ZERO
var _recall_p1 := Vector2.ZERO
var _recall_target_k: int = 0
var _pivot_rot: float = 0.0
var _surface_normal := Vector2.UP
var _surface_tangent := Vector2.RIGHT
var _last_mouse_msec: int = -99999
var _has_moved_once: bool = false
var _pogo_chain_count: int = 0
var _heal_channel_timer: float = 0.0
var _portal_cd: float = 0.0
var _current_surface_kind: String = "axis"
var _air_vec_charges: int = 1
var _last_surface_col: Color = Color(0.949, 0.965, 0.988, 0.92)

var _rig_pivot: Node2D = null
var _rig: AstrolabeHeroRig = null
var _nearby_piece: MathOperatorPiece = null


func _ready() -> void:
	set_physics_process(false)
	collision_layer = 8
	collision_mask = AtlasGeometry.k_to_layer(0)
	z_index = 6
	floor_snap_length = 14.0
	floor_constant_speed = true

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	cs.position = Vector2(0.0, -34.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 12.0
	cap.height = 68.0
	cs.shape = cap
	add_child(cs)

	_rig_pivot = Node2D.new()
	_rig_pivot.name = "RigPivot"
	_rig_pivot.position = Vector2(0.0, -44.0)
	add_child(_rig_pivot)

	_rig = RIG_SCENE.instantiate() as AstrolabeHeroRig
	_rig.name = "AstrolabeHeroRig"
	_rig.position = Vector2(0.0, 44.0)
	_rig.compass_enabled = true
	_rig.foot_planted.connect(_on_rig_foot_planted)
	_rig_pivot.add_child(_rig)

	local_frame = LocalFrameController.new()
	local_frame.name = "LocalFrameController"
	add_child(local_frame)


func reset_to(pos: Vector2, pk: int = 0) -> void:
	global_position = pos
	_prev_pos = pos
	velocity = Vector2.ZERO
	_prev_vx = 0.0
	last_safe_pos = pos
	last_safe_k = pk
	k_plane = clampi(pk, -1, 1)
	collision_mask = AtlasGeometry.k_to_layer(k_plane)
	gravity_sign = 1.0
	_j_flip_timer = 0.0
	on_curve_idx = -1
	on_polar_idx = -1
	_polar_reattach_cd = 0.0
	_polar_orbit_speed = 0.0
	_curve_surf_boost = 0.0
	_on_inv_ceiling = false
	ending_ascend_active = false
	is_recalling = false
	is_aiming_hold = false
	is_carry_toggle = false
	_grab_btn_held = false
	_grab_btn_elapsed = 0.0
	_aim_slowmo_active = false
	_smart_vec_active = false
	_smart_vec_elapsed = 0.0
	_aim_locked_id = ""
	_aim_target_info = {}
	_smart_w_target_active = false
	is_vector_aiming = false
	held_piece = null
	if is_instance_valid(_nearby_piece):
		_nearby_piece.set_magnetic_pull(false)
	if local_frame:
		local_frame.vector_aim_active = false
		local_frame.frenet_active = false
		local_frame.set_pickup_tether(false)
		local_frame.set_aim_trajectory(false)
		local_frame.queue_redraw()
	_vec_dash_timer = 0.0
	_vec_cd = 0.0
	_rot_i_cd = 0.0
	_pogo_chain_count = 0
	_heal_channel_timer = 0.0
	_portal_cd = 0.0
	_current_surface_kind = "axis"
	_air_vec_charges = 2 if (game_state and game_state.double_vector_unlocked) else 1
	_dash_timer = 0.0
	_dash_cd = 0.0
	_invuln_timer = 0.0
	_hurt_timer = 0.0
	_attack_timer = 0.0
	_attack_cd = 0.0
	_parry_window = 0.0
	_hitstop_timer = 0.0
	_coyote_timer = COYOTE_TIME
	_jump_buf_timer = 0.0
	_air_jumps_left = 1
	_k_hover_timer = 0.0
	_drop_through_timer = 0.0
	_pivot_rot = 0.0
	_surface_normal = Vector2.UP
	_surface_tangent = Vector2.RIGHT
	facing = 1
	if game_state:
		max_hp = game_state.max_hp
		hp = clampi(game_state.hp, 1, max_hp)
		resonance = game_state.resonance
	if _rig_pivot:
		_rig_pivot.rotation = 0.0
	if _rig:
		_rig.facing_sign = 1.0
		_rig.reset_procedural_state()
		_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
		_rig.step_procedural_physics(0.016, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
	hero_hp_changed.emit(hp, max_hp)
	hero_resonance_changed.emit(resonance)
	hero_k_changed.emit(k_plane)
	hero_holding_changed.emit(false, "")
	hero_slowmo_requested.emit(false, 1.0)
	reset_physics_interpolation()


func set_compass_target(world_pos: Vector2, active: bool, col: Color) -> void:
	if _rig == null:
		return
	_rig.compass_enabled = active
	if active:
		_rig.compass_angle_world = (world_pos - _rig.get_head_global_position()).angle()
		_rig.compass_color = col


func get_front_tip_global_position() -> Vector2:
	return _rig.get_front_tip_global_position() if is_instance_valid(_rig) else global_position + Vector2(float(facing) * 24.0, -58.0)


func get_center_global_position() -> Vector2:
	if on_polar_idx >= 0 or on_curve_idx >= 0:
		return global_position + _surface_normal * 44.0
	return global_position + Vector2(0.0, -44.0)


func is_grounded() -> bool:
	var std_ground: bool = is_on_floor() if gravity_sign > 0.0 else (is_on_ceiling() or _on_inv_ceiling)
	return std_ground or on_curve_idx >= 0 or on_polar_idx >= 0


func trigger_hitstop(sec: float) -> void:
	_hitstop_timer = maxf(_hitstop_timer, sec)


func set_nearby_piece(p: MathOperatorPiece) -> void:
	if is_instance_valid(_nearby_piece) and _nearby_piece != p:
		_nearby_piece.set_grab_prompt_visible(false)
		_nearby_piece.set_magnetic_pull(false)
	_nearby_piece = p
	if is_instance_valid(_nearby_piece) and held_piece == null:
		_nearby_piece.set_grab_prompt_visible(true)
	elif local_frame:
		local_frame.set_pickup_tether(false)


func set_aim_assist_targets(targets: Array[Dictionary]) -> void:
	_aim_candidates = targets


func set_smart_w_target(active: bool, target_w: float = 0.0) -> void:
	_smart_w_target_active = active
	_smart_w_target_val = clampf(target_w, -1.0, 1.0)


func get_aim_target_info() -> Dictionary:
	return _aim_target_info


func add_resonance(amount: float) -> void:
	var mult: float = game_state.resonance_rate_mult if game_state else 1.0
	resonance = clampf(resonance + amount * mult, 0.0, 100.0)
	if game_state:
		game_state.resonance = resonance
	hero_resonance_changed.emit(resonance)


func get_combo_step() -> int:
	return _combo_step


func _interrupt_heal_channel() -> void:
	if _heal_channel_timer > 0.0:
		_heal_channel_timer = 0.0
		if _rig:
			_rig.stop_heal_channel()


func _get_visual_facing() -> int:
	return -facing if (cos(_pivot_rot) < 0.0 and on_polar_idx < 0 and on_curve_idx < 0) else facing


func _world_dir_to_rig_local(wdir: Vector2) -> Vector2:
	var nd: Vector2 = wdir.normalized() if wdir.length_squared() > 0.001 else Vector2.RIGHT
	var rdir: Vector2 = nd.rotated(-_pivot_rot)
	var vf: float = float(_get_visual_facing())
	return Vector2(rdir.x * vf, rdir.y).normalized()


func on_pogo_success() -> void:
	velocity.y = POGO_VELOCITY * gravity_sign
	_air_jumps_left = 1
	_attack_cd = minf(_attack_cd, 0.14)
	_pogo_chain_count = mini(_pogo_chain_count + 1, 12)
	if game_state and game_state.double_vector_unlocked:
		_vec_cd = 0.0
		_air_vec_charges = 2
	_coyote_timer = 0.0
	if _rig:
		_rig.trigger_pogo_rebound()
	if local_frame:
		local_frame.trigger_pogo_rebound(global_position)
	var note_idx: int = mini(_pogo_chain_count - 1, 4)
	hero_sfx.emit("note_%d" % note_idx, -3.5, 0.98, 1.02, 0.35)
	hero_sfx.emit("pogo", -4.2, 0.96, 1.06, 0.30)
	hero_action_wind.emit(global_position, Vector2(0.0, 1.0), 1.05)


func trigger_altar_awake(dur: float = 0.35) -> void:
	_interrupt_heal_channel()
	if _rig:
		_rig.trigger_altar_awake(dur)
	hero_surface_wave.emit(global_position, MathField.COL_GOLD, k_plane)
	hero_action_wind.emit(get_center_global_position(), Vector2.UP, 1.35)


func set_look_target(active: bool, world_pos: Vector2) -> void:
	if _rig:
		_rig.set_look_target(active, world_pos)


func set_harmony_aura(active: bool, col: Color = MathField.COL_GOLD) -> void:
	if _rig:
		_rig.set_harmony_aura(active, col)


func on_kill_bonus() -> void:
	_vec_cd = 0.0
	_air_vec_charges = 2 if (game_state and game_state.double_vector_unlocked) else 1
	add_resonance(20.0)


func _unhandled_input(event: InputEvent) -> void:
	if scripted_active:
		return
	if event is InputEventMouseMotion:
		_last_mouse_msec = Time.get_ticks_msec()
	if title_listen_move:
		if event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("jump"):
			hero_first_moved.emit()
		return
	if not input_enabled or is_recalling:
		return

	if event.is_action_pressed("pause_menu"):
		if is_aiming_hold:
			cancel_aim_gently()
			get_viewport().set_input_as_handled()
			return
		elif is_vector_aiming:
			cancel_vector_aim()
			get_viewport().set_input_as_handled()
			return
	elif event.is_action_pressed("jump"):
		if gravity_sign > 0.0 and Input.is_action_pressed("move_down") and is_on_floor() and geometry and geometry.is_on_drop_through_surface(global_position, k_plane):
			_drop_through_timer = 0.22
			collision_mask = 0
			global_position.y += 6.0
			velocity.y = maxf(velocity.y, 180.0)
			_coyote_timer = 0.0
		else:
			_jump_buf_timer = JUMP_BUFFER_TIME
	elif event.is_action_released("jump") and velocity.y * gravity_sign < -140.0 and on_polar_idx < 0:
		velocity.y *= 0.46
	elif event.is_action_pressed("dash"):
		if is_aiming_hold:
			cancel_aim_gently()
		elif is_vector_aiming:
			cancel_vector_aim()
		else:
			try_dodge()
	elif event.is_action_pressed("game_attack"):
		if is_aiming_hold and is_instance_valid(held_piece):
			# Clic gauche en tenant un opérateur : lance toujours proprement (zéro hijack j_flip)
			release_and_throw_piece()
		elif is_vector_aiming:
			execute_vector_projection()
		else:
			try_attack_or_parry()
	elif event.is_action_pressed("labo_grab"):
		if is_aiming_hold and is_instance_valid(held_piece):
			release_and_throw_piece()
		elif try_grab_piece(_nearby_piece):
			_grab_btn_held = true
			_grab_btn_elapsed = 0.0
	elif event.is_action_released("labo_grab"):
		if is_aiming_hold and _grab_btn_held:
			_grab_btn_held = false
			if _grab_btn_elapsed > HOLD_AIM_THRESHOLD or _aim_slowmo_active:
				release_and_throw_piece()
			else:
				# Tap rapide (< 0.18 s) : transport libre + visée continue jusqu'au clic gauche ou second tap E/RMB
				is_carry_toggle = true
				_aim_hold_timer = 0.0
				if is_instance_valid(held_piece):
					held_piece.set_carry_mode(true)
	elif event.is_action_released("smart_axiom"):
		if is_vector_aiming and _smart_vec_active and _smart_vec_elapsed > HOLD_AIM_THRESHOLD:
			execute_vector_projection()
	elif event.is_action_pressed("power_j_flip"):
		trigger_j_flip()
	elif event.is_action_pressed("power_vector"):
		begin_vector_aim()
	elif event.is_action_released("power_vector"):
		if is_vector_aiming:
			execute_vector_projection()
	elif event.is_action_pressed("power_k_shift"):
		trigger_k_shift(1)
	elif event.is_action_pressed("power_k_shift_prev"):
		trigger_k_shift(-1)
	elif event.is_action_pressed("power_complex_rot"):
		trigger_complex_rotation()
	elif event.is_action_pressed("power_w_up"):
		adjust_w_value(0.25)
	elif event.is_action_pressed("power_w_down"):
		adjust_w_value(-0.25)
	elif event.is_action_pressed("game_heal"):
		try_heal_resonance()


# ------------------------------------------------------------------------------
# POUVOIRS DE REPÈRE LOCAL & ACTIONS (API PUBLIQUE POUR JEU ET AUDITS CLI)
# ------------------------------------------------------------------------------
func trigger_j_flip(force: bool = false) -> bool:
	if is_recalling:
		return false
	if not force and gravity_sign > 0.0 and game_state != null and not game_state.is_power_unlocked("j_flip"):
		return false
	_interrupt_heal_channel()
	gravity_sign = -gravity_sign
	_on_inv_ceiling = false
	on_curve_idx = -1
	on_polar_idx = -1
	var awakened: bool = game_state != null and game_state.is_power_awakened("j_flip")
	var high_field: bool = math_field != null and (math_field.out_alg >= 0.65 or math_field.out_cplx >= 0.55)
	_j_flip_timer = (4.2 if (awakened or high_field) else J_FLIP_DURATION) if gravity_sign < 0.0 else 0.0
	velocity.y = clampf(velocity.y * 0.35 + gravity_sign * 190.0, -480.0, 480.0)
	_air_jumps_left = 1
	if _rig:
		_rig.clear_motion_trail()
	if local_frame:
		local_frame.trigger_j_flip(get_center_global_position(), gravity_sign)
	hero_action_wind.emit(get_center_global_position(), Vector2(0.0, gravity_sign), 0.95)
	hero_sfx.emit("gravity_flip", -3.0, 0.96, 1.04, 0.45)
	return true


func get_vector_range() -> float:
	var base: float = 260.0
	if math_field != null and (math_field.out_alg >= 0.55 or math_field.out_tri >= 0.55):
		base = 320.0
	if game_state:
		if game_state.is_power_awakened("vector"):
			base += 40.0
		base += game_state.vector_range_bonus
	return base


func begin_vector_aim() -> bool:
	if game_state != null and not game_state.is_power_unlocked("vector"):
		return false
	if _vec_cd > 0.0 or _hurt_timer > 0.0 or is_recalling or _vec_dash_timer > 0.0:
		return false
	_interrupt_heal_channel()
	if is_aiming_hold:
		cancel_aim_gently()
	is_vector_aiming = true
	_smart_vec_active = false
	_smart_vec_elapsed = 0.0
	_vec_hold_timer = 0.0
	_update_vector_target()
	hero_slowmo_requested.emit(true, 0.22)
	hero_sfx.emit("vector_aim", -6.0, 0.96, 1.05, 0.15)
	return true


func cancel_vector_aim() -> void:
	if not is_vector_aiming:
		return
	is_vector_aiming = false
	_smart_vec_active = false
	_smart_vec_elapsed = 0.0
	_vec_hold_timer = 0.0
	if local_frame:
		local_frame.vector_aim_active = false
	hero_slowmo_requested.emit(false, 1.0)


func _update_vector_target() -> void:
	var dir := _compute_aim_direction()
	var rng: float = get_vector_range()
	var raw_t: Vector2 = global_position + dir * rng
	if not scripted_active and (Time.get_ticks_msec() - _last_mouse_msec) < 2500:
		var m_world: Vector2 = get_global_mouse_position()
		var delta_m: Vector2 = m_world - global_position
		if delta_m.length() < rng and delta_m.length() > 36.0:
			raw_t = m_world
	if geometry:
		raw_t = geometry.snap_vector_arrival(raw_t, k_plane, 18.0)
	vector_target = raw_t
	if local_frame:
		local_frame.vector_aim_active = true
		local_frame.vector_origin = global_position
		local_frame.vector_target = vector_target
		local_frame.vector_ratio = clampf(_vec_hold_timer / MAX_VEC_HOLD, 0.0, 1.0)
		if _rig:
			local_frame.set_ghost_pose(_rig._p, float(facing), _pivot_rot)


func execute_vector_projection() -> bool:
	if not is_vector_aiming:
		return false
	is_vector_aiming = false
	_smart_vec_active = false
	_smart_vec_elapsed = 0.0
	_vec_hold_timer = 0.0
	hero_slowmo_requested.emit(false, 1.0)
	if local_frame:
		local_frame.vector_aim_active = false
		local_frame.trigger_vector_streak(global_position, vector_target)
	_vec_dash_start = global_position
	_vec_dash_end = vector_target
	_vec_dash_timer = VEC_DASH_DUR
	var has_dbl: bool = game_state != null and game_state.double_vector_unlocked
	if not is_grounded() and has_dbl and _air_vec_charges > 1:
		_air_vec_charges -= 1
		_vec_cd = 0.14
	else:
		_vec_cd = VEC_COOLDOWN * (0.78 if (game_state and game_state.is_power_awakened("vector")) else 1.0)
	_invuln_timer = maxf(_invuln_timer, 0.22)
	on_curve_idx = -1
	on_polar_idx = -1
	_on_inv_ceiling = false
	_polar_reattach_cd = 0.14
	facing = 1 if (vector_target.x - global_position.x) >= 0.0 else -1
	velocity = (vector_target - global_position).normalized() * 240.0
	if _rig:
		_rig.trigger_dodge_fx()
	hero_action_wind.emit(global_position, (vector_target - global_position).normalized(), 1.3)
	hero_sfx.emit("vector_tp", -2.8, 0.96, 1.05, 0.55)
	return true


func trigger_k_shift(step_dir: int = 1) -> int:
	if is_recalling:
		return k_plane
	if game_state != null and not game_state.is_power_unlocked("k_shift"):
		return k_plane
	var has_p1: bool = geometry != null and geometry.has_plane_k_near(global_position, 1, 420.0)
	var next_k: int = k_plane
	if has_p1 or k_plane == 1:
		var order := [-1, 0, 1]
		var idx: int = order.find(k_plane)
		next_k = int(order[(idx + (1 if step_dir >= 0 else 2)) % 3])
	else:
		next_k = -1 if k_plane == 0 else 0
	return set_k_plane(next_k)


func set_k_plane(new_k: int) -> int:
	var clamped: int = clampi(new_k, -1, 1)
	if clamped == k_plane:
		return k_plane
	_interrupt_heal_channel()
	var diff: int = clamped - k_plane
	k_plane = clamped
	if _drop_through_timer <= 0.0:
		collision_mask = AtlasGeometry.k_to_layer(k_plane)
	on_curve_idx = -1
	on_polar_idx = -1
	_on_inv_ceiling = false
	_k_hover_timer = 0.15
	_coyote_timer = maxf(_coyote_timer, 0.12)
	if velocity.y * gravity_sign > 0.0:
		velocity.y *= 0.2
	if local_frame:
		local_frame.trigger_k_shift(global_position, 1 if diff > 0 else -1)
	if _rig:
		_rig.trigger_k_shift_fx(1 if diff > 0 else -1)
	hero_action_wind.emit(get_center_global_position(), Vector2(0.0, -1.0 if diff > 0 else 1.0), 0.9)
	hero_k_changed.emit(k_plane)
	hero_sfx.emit("k_shift", -3.2, 0.94, 1.06, 0.35)
	return k_plane


func trigger_complex_rotation() -> bool:
	if game_state != null and not game_state.is_power_unlocked("complex_rot"):
		return false
	if _rot_i_cd > 0.0 or is_recalling:
		return false
	_interrupt_heal_channel()
	var awakened: bool = game_state != null and game_state.is_power_awakened("complex_rot")
	var rad: float = COMPLEX_ROT_RADIUS_AWAKENED if awakened else COMPLEX_ROT_RADIUS_BASE
	_rot_i_cd = ROT_I_COOLDOWN * (0.80 if awakened else 1.0)
	# En l'air : pivote la vitesse actuelle de 90° anti-horaire (une chute devient un dash horizontal !)
	if (not is_grounded() or absf(velocity.y) > 80.0) and velocity.length() > 80.0:
		var old_v := velocity
		var rotated := Vector2(old_v.y, -old_v.x)
		# Oriente vers le sens du regard si la chute était quasi verticale
		if absf(old_v.x) < 120.0 and old_v.y > 120.0:
			rotated = Vector2(float(facing) * maxf(540.0, old_v.length() * 0.95), -110.0)
		velocity = rotated.limit_length(820.0)
		_air_jumps_left = maxi(_air_jumps_left, 1)
	var center := get_center_global_position()
	if geometry:
		geometry.rotate_pivotable_segments_near(center, rad)
		geometry.stabilize_matrix_zones_near(center, rad)
	if local_frame:
		local_frame.trigger_complex_rot(center, rad)
	if _rig:
		_rig.trigger_rot_i_fx()
	hero_action_wind.emit(center, Vector2(0.0, -1.0), 1.15)
	hero_complex_rot_triggered.emit(center, rad)
	hero_sfx.emit("complex_rot", -2.8, 0.96, 1.04, 0.55)
	return true


func adjust_w_value(delta_w: float, force: bool = false) -> float:
	if not force and game_state != null and not game_state.is_power_unlocked("w_slice"):
		return w_value
	w_value = clampf(snappedf(w_value + delta_w, 0.05), -1.0, 1.0)
	if geometry:
		geometry.set_w_value(w_value)
	if local_frame:
		local_frame.show_w_gauge(w_value, global_position + Vector2(0, 26))
	hero_w_changed.emit(w_value)
	hero_sfx.emit("w_slice", -6.0, 0.92 + (w_value + 1.0) * 0.08, 0.96 + (w_value + 1.0) * 0.08, 0.12)
	return w_value


func trigger_smart_axiom(context_hint: String = "") -> bool:
	if is_recalling:
		return false
	if is_vector_aiming:
		return execute_vector_projection()
	var hint: String = context_hint.strip_edges().to_lower()
	match hint:
		"j_flip", "gravity", "ceiling":
			return trigger_j_flip()
		"rot_i", "complex_rot", "mirror", "prism":
			return trigger_complex_rotation()
		"vector_v", "vector":
			if begin_vector_aim():
				_smart_vec_active = true
				_smart_vec_elapsed = 0.0
				return true
			return false
		"k_shift", "plane_k", "echo":
			var prev_k: int = k_plane
			return trigger_k_shift(1) != prev_k
		"w_align", "w_slice", "4d":
			return _trigger_smart_w_align()
		"grab", "operator":
			if is_aiming_hold and is_instance_valid(held_piece):
				return release_and_throw_piece()
			return try_grab_piece(_nearby_piece)

	# Auto-détection contextuelle si aucun hint explicite n'a été passé
	if gravity_sign < 0.0:
		return trigger_j_flip()
	var center := get_center_global_position()
	var can_rot: bool = (game_state == null or game_state.is_power_unlocked("complex_rot"))
	if can_rot and _rot_i_cd <= 0.0 and geometry != null:
		var awakened: bool = game_state != null and game_state.is_power_awakened("complex_rot")
		var rad: float = COMPLEX_ROT_RADIUS_AWAKENED if awakened else COMPLEX_ROT_RADIUS_BASE
		for s in geometry.segments:
			if bool(s.get("pivotable_i", false)) and (s["center"] as Vector2).distance_to(center) <= rad + 24.0:
				return trigger_complex_rotation()
		for mz in geometry.matrix_zones:
			if bool(mz.get("stabilizable", false)) and not bool(mz.get("stabilized", false)) and (mz["center"] as Vector2).distance_to(center) <= rad + 80.0:
				return trigger_complex_rotation()
	var can_w: bool = (game_state == null or game_state.is_power_unlocked("w_slice"))
	if can_w and (_smart_w_target_active or _has_nearby_hyper_slice(520.0)):
		if _trigger_smart_w_align():
			return true
	var can_k: bool = (game_state == null or game_state.is_power_unlocked("k_shift"))
	if can_k and geometry != null:
		var alt_k: int = -1 if k_plane == 0 else 0
		if geometry.has_plane_k_near(global_position, alt_k, 280.0):
			var prev_k2: int = k_plane
			if trigger_k_shift(1) != prev_k2:
				return true
	var can_j: bool = (game_state == null or game_state.is_power_unlocked("j_flip"))
	if can_j and _has_ceiling_overhead(360.0):
		if trigger_j_flip():
			return true
	if (game_state == null or game_state.is_power_unlocked("vector")) and begin_vector_aim():
		_smart_vec_active = true
		_smart_vec_elapsed = 0.0
		return true
	if can_rot and trigger_complex_rotation():
		return true
	if can_j and trigger_j_flip():
		return true
	if can_k:
		var prev_k3: int = k_plane
		if trigger_k_shift(1) != prev_k3:
			return true
	if can_w:
		return _trigger_smart_w_align()
	return false


func _has_nearby_hyper_slice(max_dist: float) -> bool:
	if geometry == null:
		return false
	var hc := get_center_global_position()
	for hs in geometry.hyper_slices:
		var p := Vector2(float(hs["cx"]), float(hs["cy"]))
		if p.distance_to(hc) <= max_dist:
			return true
	return false


func _has_ceiling_overhead(max_height: float) -> bool:
	if geometry == null:
		return false
	for s in geometry.segments:
		if int(s["k"]) != k_plane:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		var dy: float = global_position.y - c.y
		if dy > 96.0 and dy <= max_height and absf(global_position.x - c.x) <= hw + 48.0:
			return true
	return false


func _trigger_smart_w_align() -> bool:
	if game_state != null and not game_state.is_power_unlocked("w_slice"):
		return false
	var target_w: float = w_value
	var found_target: bool = false
	if _smart_w_target_active:
		target_w = snappedf(_smart_w_target_val, 0.25)
		found_target = true
	elif geometry != null:
		var hc := get_center_global_position()
		var best_d: float = 640.0
		for hs in geometry.hyper_slices:
			var p := Vector2(float(hs["cx"]), float(hs["cy"]))
			var d: float = p.distance_to(hc)
			if d < best_d:
				var wc: float = snappedf(float(hs["w_center"]), 0.25)
				if not bool(hs["active"]) or absf(wc - w_value) >= 0.12:
					best_d = d
					target_w = wc
					found_target = true
	if found_target and absf(target_w - w_value) >= 0.04:
		adjust_w_value(target_w - w_value)
		return true
	# Sinon avance d'un cran +0.25 avec bouclage propre [-1.0 .. +1.0]
	var next_w: float = w_value + 0.25
	if next_w > 1.01:
		next_w = -1.0
	adjust_w_value(next_w - w_value)
	return true


func try_grab_piece(p: MathOperatorPiece) -> bool:
	if is_aiming_hold or is_vector_aiming or is_recalling:
		return false
	if is_instance_valid(p) and p.is_pickupable() and p.global_position.distance_to(get_center_global_position()) <= OPERATOR_PICKUP_RADIUS:
		_interrupt_heal_channel()
		held_piece = p
		is_aiming_hold = true
		is_carry_toggle = false
		_grab_btn_held = false
		_grab_btn_elapsed = 0.0
		_aim_slowmo_active = false
		_aim_hold_timer = 0.0
		_aim_locked_id = ""
		aim_direction = _compute_aim_direction_with_assist()
		facing = 1 if aim_direction.x >= 0.0 else -1
		p.grab(self, aim_direction)
		if local_frame:
			local_frame.set_pickup_tether(false)
			_sync_local_frame_aim_visuals()
		if _rig and absf(velocity.x) < 40.0 and is_grounded():
			_rig.set_aim_context(true, _world_dir_to_rig_local(aim_direction), 0.0)
		hero_holding_changed.emit(true, p.get_symbol())
		hero_sfx.emit("grab", -4.0, 0.98, 1.04, 0.25)
		return true
	return false


func release_and_throw_piece() -> bool:
	if not is_aiming_hold:
		return false
	is_aiming_hold = false
	is_carry_toggle = false
	_grab_btn_held = false
	_grab_btn_elapsed = 0.0
	_aim_hold_timer = 0.0
	if _aim_slowmo_active:
		_aim_slowmo_active = false
		hero_slowmo_requested.emit(false, 1.0)
	if _rig:
		_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
	if local_frame:
		local_frame.set_aim_trajectory(false)
	if is_instance_valid(held_piece):
		var p := held_piece
		aim_direction = _compute_aim_direction_with_assist()
		held_piece = null
		_aim_locked_id = ""
		_aim_target_info = {}
		facing = 1 if aim_direction.x >= 0.0 else -1
		p.launch(get_front_tip_global_position() + aim_direction * 22.0, aim_direction, k_plane)
		if _rig:
			_rig.trigger_throw_recoil(_world_dir_to_rig_local(aim_direction))
		hero_action_wind.emit(get_front_tip_global_position(), aim_direction, 0.90)
		hero_holding_changed.emit(false, "")
		hero_operator_launched.emit(p)
		hero_sfx.emit("throw", -3.0, 0.96, 1.04, 0.35)
		return true
	_aim_locked_id = ""
	_aim_target_info = {}
	return false


func cancel_aim_gently() -> void:
	is_aiming_hold = false
	is_carry_toggle = false
	_grab_btn_held = false
	_grab_btn_elapsed = 0.0
	_aim_hold_timer = 0.0
	_aim_locked_id = ""
	_aim_target_info = {}
	if _aim_slowmo_active:
		_aim_slowmo_active = false
		hero_slowmo_requested.emit(false, 1.0)
	if _rig:
		_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
	if local_frame:
		local_frame.set_aim_trajectory(false)
	if is_instance_valid(held_piece):
		held_piece.bounce_or_drop(global_position + Vector2(float(facing) * 18.0, -34.0), 0.0)
		held_piece = null
		hero_holding_changed.emit(false, "")


func _cancel_aim_and_drop() -> void:
	cancel_aim_gently()


func try_dodge() -> bool:
	if _dash_cd > 0.0 or _hurt_timer > 0.0 or is_recalling:
		return false
	_interrupt_heal_channel()
	if is_aiming_hold:
		cancel_aim_gently()
	if is_vector_aiming:
		execute_vector_projection()
		return true
	_dash_timer = DODGE_DURATION
	_dash_cd = DODGE_COOLDOWN
	_invuln_timer = maxf(_invuln_timer, DODGE_IFRAMES)
	_is_skidding = false
	on_polar_idx = -1
	_polar_reattach_cd = 0.16
	var d: float = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	if absf(d) > 0.15:
		facing = 1 if d > 0.0 else -1
	velocity = _surface_tangent * (float(facing) * DODGE_SPEED)
	if _rig:
		_rig.trigger_dodge_fx()
	hero_action_wind.emit(get_center_global_position(), _surface_tangent * float(facing), 1.25)
	hero_sfx.emit("dodge", -3.5, 0.96, 1.05, 0.25)
	return true


func try_attack_or_parry() -> bool:
	if _attack_cd > 0.0 or _hurt_timer > 0.0 or is_recalling:
		return false
	_interrupt_heal_channel()
	_attack_timer = ATTACK_DURATION
	_attack_cd = ATTACK_COOLDOWN
	_parry_window = PARRY_WINDOW
	_combo_step = (_combo_step % 3) + 1
	_combo_reset = 0.65
	var dy: float = scripted_dir_y if scripted_active else Input.get_axis("move_up", "move_down")
	var is_pogo: bool = (dy > 0.45) and not is_grounded()
	var is_up: bool = (dy < -0.55)
	var atk_dir: Vector2 = Vector2(0, 1) if is_pogo else (Vector2(0, -1) if is_up else Vector2(float(facing), 0))
	var origin: Vector2 = get_center_global_position() + atk_dir * 42.0
	var dmg: int = 30 if _combo_step == 3 else (24 if _combo_step == 2 else 22)
	if _rig:
		if is_pogo:
			_rig.trigger_pogo_fx()
		else:
			_rig.trigger_strike_fx(false, _combo_step)
	if local_frame and (is_pogo or is_up):
		local_frame.trigger_vertical_attack(origin, 1.0 if is_pogo else -1.0)
	if _combo_step == 3 and not is_pogo and is_grounded():
		var wave_p := Vector2(global_position.x + float(facing) * 26.0, global_position.y if gravity_sign > 0.0 else global_position.y - 88.0)
		if geometry and on_curve_idx < 0 and on_polar_idx < 0:
			geometry.pluck_at(wave_p, k_plane, 135.0 * gravity_sign, 54.0)
		hero_surface_wave.emit(wave_p, MathField.COL_GOLD, k_plane)
	hero_action_wind.emit(origin, atk_dir, 0.85 if _combo_step < 3 else 1.30)
	hero_sfx.emit("strike_%d" % _combo_step, -3.0, 0.97, 1.03, 0.22 + (0.08 if _combo_step == 3 else 0.0))
	hero_melee_swing.emit(origin, atk_dir, 108.0 if _combo_step == 3 else 96.0, dmg, is_pogo, true)
	return true


func try_parry_incoming(proj_pos: Vector2, proj_k: int) -> bool:
	if _parry_window <= 0.0 or proj_k != k_plane:
		return false
	if proj_pos.distance_to(get_center_global_position()) > 112.0:
		return false
	_parry_window = 0.0
	_attack_cd = 0.0
	_vec_cd = 0.0
	_invuln_timer = maxf(_invuln_timer, 0.28)
	trigger_hitstop(0.065)
	add_resonance(28.0)
	if game_state:
		game_state.parry_count += 1
	if _rig:
		_rig.trigger_strike_fx(true, 3)
	hero_parried.emit(proj_pos)
	hero_sfx.emit("parry", -1.8, 0.99, 1.02, 0.85)
	return true


func try_heal_resonance(instant: bool = false) -> bool:
	if resonance < 100.0 or hp >= max_hp or is_recalling:
		return false
	if instant:
		_complete_heal_resonance()
		return true
	if _heal_channel_timer > 0.0:
		return false
	_heal_channel_timer = 0.45
	if _rig:
		_rig.trigger_heal_channel(0.45)
	hero_sfx.emit("heal_channel", -3.5, 0.98, 1.02, 0.35)
	return true


func _complete_heal_resonance() -> void:
	_heal_channel_timer = 0.0
	if resonance < 100.0 or hp >= max_hp:
		return
	resonance = 0.0
	hp = mini(max_hp, hp + 1)
	if game_state:
		game_state.hp = hp
		game_state.resonance = 0.0
	if _rig:
		_rig.trigger_heal_complete_fx()
	hero_hp_changed.emit(hp, max_hp)
	hero_resonance_changed.emit(resonance)
	hero_healed.emit(get_center_global_position())
	hero_surface_wave.emit(global_position, MathField.COL_GOLD, k_plane)
	hero_action_wind.emit(get_center_global_position(), Vector2.UP, 1.0)
	hero_sfx.emit("heal_resonance", -3.0, 0.98, 1.02, 0.55)


func receive_damage(dmg: int, knockback: Vector2, source_k: int) -> bool:
	if _invuln_timer > 0.0 or is_recalling or source_k != k_plane or _vec_dash_timer > 0.0:
		return false
	_interrupt_heal_channel()
	if is_aiming_hold:
		cancel_aim_gently()
	if is_vector_aiming:
		cancel_vector_aim()
	hp = maxi(0, hp - dmg)
	if game_state:
		game_state.hp = maxi(1, hp)
	_invuln_timer = 0.78
	_hurt_timer = 0.18
	velocity = knockback
	on_curve_idx = -1
	on_polar_idx = -1
	trigger_hitstop(0.055)
	hero_sfx.emit("hurt", -2.5, 0.94, 1.02, 0.60)
	hero_hp_changed.emit(hp, max_hp)
	if hp <= 0:
		hero_died.emit()
	return true


func start_ending_ascension(target_pos: Vector2) -> void:
	ending_ascend_active = true
	ending_ascend_target = target_pos
	is_aiming_hold = false
	is_carry_toggle = false
	_grab_btn_held = false
	_aim_slowmo_active = false
	is_vector_aiming = false
	held_piece = null
	on_curve_idx = -1
	on_polar_idx = -1
	gravity_sign = 1.0
	velocity = Vector2.ZERO
	input_enabled = false
	if local_frame:
		local_frame.vector_aim_active = false
		local_frame.frenet_active = false
		local_frame.set_pickup_tether(false)
		local_frame.set_aim_trajectory(false)
		local_frame.queue_redraw()


func start_asymptotic_recall(target_pos: Vector2, target_k: int) -> void:
	if is_recalling:
		return
	_interrupt_heal_channel()
	is_recalling = true
	_recall_timer = 0.0
	_recall_p0 = global_position
	_recall_p1 = target_pos
	_recall_target_k = target_k
	var mid := (_recall_p0 + _recall_p1) * 0.5
	_recall_ctrl = mid + Vector2(0.0, -minf(260.0, absf(_recall_p0.y - _recall_p1.y) * 0.45 + 110.0))
	velocity = Vector2.ZERO
	gravity_sign = 1.0
	_j_flip_timer = 0.0
	on_curve_idx = -1
	on_polar_idx = -1
	_invuln_timer = maxf(_invuln_timer, RECALL_DURATION + 0.35)
	hero_asymptote_started.emit()
	hero_sfx.emit("asymptote_return", -3.2, 0.96, 1.04, 0.45)


func get_recall_visual() -> Dictionary:
	return {
		"active": is_recalling,
		"p0": _recall_p0, "ctrl": _recall_ctrl, "p1": _recall_p1,
		"u": clampf(_recall_timer / RECALL_DURATION, 0.0, 1.0),
	}


# ------------------------------------------------------------------------------
# SIMULATION PRINCIPALE (APPELÉE PAR MainGame._physics_process)
# ------------------------------------------------------------------------------
func step_hero(real_dt: float, sim_dt: float, debug_scale: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - real_dt)
		return

	if scripted_active:
		if scripted_jump_queued:
			scripted_jump_queued = false
			_jump_buf_timer = JUMP_BUFFER_TIME
		if scripted_dash_queued:
			scripted_dash_queued = false
			try_dodge()
		if scripted_attack_queued:
			scripted_attack_queued = false
			try_attack_or_parry()

	# Ascension douce vers le cœur de l'Origine pendant la séquence de fin
	if ending_ascend_active:
		var prev_e := global_position
		global_position = global_position.lerp(ending_ascend_target, 1.0 - exp(-2.2 * real_dt))
		velocity = (global_position - prev_e) / maxf(real_dt, 0.001)
		_surface_normal = Vector2.UP
		_surface_tangent = Vector2.RIGHT
		_step_rig(real_dt, Vector2.ZERO, false)
		return

	# Rappel asymptotique (0.42 s, zéro écran noir)
	if is_recalling:
		_recall_timer += real_dt
		var u: float = clampf(_recall_timer / RECALL_DURATION, 0.0, 1.0)
		var eu: float = 1.0 - pow(1.0 - u, 3.0)
		var tang: Vector2 = 2.0 * (1.0 - eu) * (_recall_ctrl - _recall_p0) + 2.0 * eu * (_recall_p1 - _recall_ctrl)
		global_position = (1.0 - eu) * (1.0 - eu) * _recall_p0 + 2.0 * (1.0 - eu) * eu * _recall_ctrl + eu * eu * _recall_p1
		if _rig:
			_rig.set_recall_tangent(true, tang)
		if u >= 1.0:
			is_recalling = false
			global_position = _recall_p1
			velocity = Vector2.ZERO
			k_plane = _recall_target_k
			collision_mask = AtlasGeometry.k_to_layer(k_plane)
			hero_k_changed.emit(k_plane)
			if _rig:
				_rig.set_recall_tangent(false, Vector2.RIGHT)
				_rig.clear_motion_trail()
		_step_rig(real_dt, Vector2.ZERO, false)
		return

	# Projection éclair Vecteur v (0.06 s)
	if _vec_dash_timer > 0.0:
		_vec_dash_timer = maxf(0.0, _vec_dash_timer - real_dt)
		var u: float = 1.0 - (_vec_dash_timer / VEC_DASH_DUR)
		global_position = _vec_dash_start.lerp(_vec_dash_end, u)
		if _vec_dash_timer <= 0.0 and geometry:
			geometry.pluck_at(global_position, k_plane, 160.0, 50.0)
			if _rig:
				_rig.clear_motion_trail()
		_step_rig(real_dt, Vector2.ZERO, false)
		return

	var dt: float = real_dt * debug_scale if (_aim_slowmo_active or is_vector_aiming) else sim_dt
	dt = clampf(dt, 0.0, 0.033)
	_tick_timers(real_dt * debug_scale)

	if _heal_channel_timer > 0.0:
		_heal_channel_timer = maxf(0.0, _heal_channel_timer - real_dt * debug_scale)
		if _heal_channel_timer <= 0.0:
			_complete_heal_resonance()

	# Maintien visée opérateur [ ] (tap rapide = transport libre, maintien > 0.18 s = ralenti 0.22×) ou Vecteur v
	if is_aiming_hold:
		if not is_instance_valid(held_piece):
			cancel_aim_gently()
		else:
			if _grab_btn_held:
				_grab_btn_elapsed += real_dt * debug_scale
				if _grab_btn_elapsed >= HOLD_AIM_THRESHOLD and not _aim_slowmo_active:
					_aim_slowmo_active = true
					is_carry_toggle = false
					held_piece.set_carry_mode(false)
					hero_slowmo_requested.emit(true, AIM_SLOWMO_SCALE)
			aim_direction = _compute_aim_direction_with_assist()
			if _aim_slowmo_active:
				_aim_hold_timer += real_dt * debug_scale
				facing = 1 if aim_direction.x >= 0.0 else -1
			elif absf(velocity.x) < 40.0:
				facing = 1 if aim_direction.x >= 0.0 else -1
			held_piece.sync_locked(aim_direction)
			_sync_local_frame_aim_visuals()
			if _rig:
				var use_aim_pose: bool = _aim_slowmo_active or (absf(velocity.x) < 40.0 and is_grounded())
				if use_aim_pose:
					_rig.set_aim_context(true, _world_dir_to_rig_local(aim_direction), (_aim_hold_timer / MAX_AIM_HOLD) if _aim_slowmo_active else 0.0)
				else:
					_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
			if _aim_slowmo_active and _aim_hold_timer >= MAX_AIM_HOLD:
				release_and_throw_piece()
	elif is_vector_aiming:
		_vec_hold_timer += real_dt * debug_scale
		if _smart_vec_active:
			_smart_vec_elapsed += real_dt * debug_scale
		_update_vector_target()
		if _vec_hold_timer >= MAX_VEC_HOLD:
			execute_vector_projection()
	else:
		_aim_target_info = {}
		_aim_locked_id = ""
		if local_frame:
			local_frame.set_aim_trajectory(false)
			if is_instance_valid(_nearby_piece) and _nearby_piece.is_pickupable() and _nearby_piece.global_position.distance_to(get_center_global_position()) <= OPERATOR_PICKUP_RADIUS:
				var tip_p := get_front_tip_global_position()
				local_frame.set_pickup_tether(true, tip_p, _nearby_piece.global_position, _nearby_piece.get_accent())
				_nearby_piece.set_magnetic_pull(true, tip_p)
			else:
				local_frame.set_pickup_tether(false)
				if is_instance_valid(_nearby_piece):
					_nearby_piece.set_magnetic_pull(false)

	# Sécurité inversion j -> -j dans le vide ouvert (ralentie quand ancré sous un plafond)
	if gravity_sign < 0.0:
		var j_decay: float = (0.40 if is_grounded() else 1.0) * dt
		_j_flip_timer -= j_decay
		if _j_flip_timer <= 0.0 or global_position.y < last_safe_pos.y - 520.0:
			trigger_j_flip(true)

	_prev_pos = global_position
	_prev_vx = velocity.x

	var dir_x: float = 0.0
	if input_enabled or scripted_active:
		dir_x = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	if _heal_channel_timer > 0.0 and (absf(dir_x) > 0.35 or _jump_buf_timer > 0.0):
		_interrupt_heal_channel()
	if not _has_moved_once and absf(dir_x) > 0.2:
		_has_moved_once = true
		hero_first_moved.emit()

	if on_polar_idx >= 0:
		_step_polar_movement(dt, dir_x)
	elif on_curve_idx >= 0:
		_step_curve_movement(dt, dir_x)
	else:
		_step_standard_movement(dt, dir_x, debug_scale)

	# Enregistrement du dernier point sûr + détection type de surface (sol ET plafond j -> -j)
	if is_grounded():
		if gravity_sign > 0.0:
			last_safe_pos = global_position
			last_safe_k = k_plane
			_air_vec_charges = 2 if (game_state and game_state.double_vector_unlocked) else 1
		if on_polar_idx >= 0:
			_current_surface_kind = "polar"
			_last_surface_col = MathField.COL_TRI
		elif on_curve_idx >= 0:
			_current_surface_kind = "curve"
			_last_surface_col = MathField.COL_ANA
		else:
			var surf_probe := global_position if gravity_sign > 0.0 else (global_position + Vector2(0.0, -88.0))
			if geometry and geometry.has_method("is_on_4d_or_stochastic_surface") and bool(geometry.call("is_on_4d_or_stochastic_surface", surf_probe, k_plane)):
				_current_surface_kind = "4d"
				_last_surface_col = MathField.COL_DIM
			else:
				_current_surface_kind = "axis"
				_last_surface_col = Color(0.949, 0.965, 0.988, 0.92)

	# Traversée éventuelle d'un Portail de Topologie (Möbius / Asymptote NE)
	if geometry and _portal_cd <= 0.0 and geometry.has_method("query_topology_portal"):
		var src_center := get_center_global_position()
		var tp: Dictionary = geometry.call("query_topology_portal", src_center, k_plane)
		if not tp.is_empty():
			_interrupt_heal_channel()
			_portal_cd = 0.35
			var dst: Vector2 = tp["exit_pos"]
			var dst_k: int = int(tp["exit_k"])
			var exit_dir: Vector2 = tp["exit_dir"]
			var exit_vel: Vector2 = exit_dir * maxf(velocity.length(), 420.0)
			if bool(tp.get("flip_x", false)):
				facing = -facing
			global_position = dst
			_prev_pos = dst
			velocity = exit_vel
			_prev_vx = velocity.x
			on_curve_idx = -1
			on_polar_idx = -1
			_on_inv_ceiling = false
			_air_jumps_left = 1
			_coyote_timer = maxf(_coyote_timer, 0.08)
			if dst_k != k_plane:
				k_plane = dst_k
				collision_mask = AtlasGeometry.k_to_layer(k_plane)
				hero_k_changed.emit(k_plane)
			if is_instance_valid(held_piece):
				held_piece.k_plane = k_plane
				held_piece.sync_locked(aim_direction)
				held_piece.reset_physics_interpolation()
			if _rig:
				_rig.clear_motion_trail()
			if local_frame:
				local_frame.trigger_portal_flash(src_center, dst + Vector2(0.0, -44.0))
			hero_surface_wave.emit(dst, Color(0.490, 0.910, 0.847, 0.95), k_plane)
			hero_action_wind.emit(dst, exit_dir, 1.35)
			hero_sfx.emit("portal_whoosh", -2.5, 0.94, 1.06, 0.55)
			reset_physics_interpolation()

	# Vérification Rappel Asymptotique (hors bornes ou chute > 540 px sous toute surface)
	if not is_grounded() and math_field != null and geometry != null:
		var oob: bool = global_position.x < math_field.world_min.x or global_position.x > math_field.world_max.x or global_position.y > math_field.world_max.y or global_position.y < math_field.world_min.y - 240.0
		var deep_fall: bool = gravity_sign > 0.0 and velocity.y > 120.0 and global_position.y > last_safe_pos.y + 540.0 and not geometry.has_any_surface_below(global_position, 540.0)
		if oob or deep_fall:
			start_asymptotic_recall(last_safe_pos, last_safe_k)

	# Mise à jour Frenet sur LocalFrameController
	if local_frame:
		if on_curve_idx >= 0:
			local_frame.frenet_active = true
			local_frame.frenet_pos = global_position
			local_frame.frenet_t = _surface_tangent
			local_frame.frenet_n = _surface_normal
			local_frame.frenet_col = MathField.COL_ANA
		elif on_polar_idx >= 0:
			local_frame.frenet_active = true
			local_frame.frenet_pos = global_position
			local_frame.frenet_t = _surface_tangent
			local_frame.frenet_n = _surface_normal
			local_frame.frenet_col = MathField.COL_TRI
		else:
			local_frame.frenet_active = false
		local_frame.step_visuals(real_dt * debug_scale, global_position)

	var disp := global_position - _prev_pos
	_step_rig(dt, disp, not is_grounded())


func _tick_timers(dt: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - dt)
	_jump_buf_timer = maxf(0.0, _jump_buf_timer - dt)
	_k_hover_timer = maxf(0.0, _k_hover_timer - dt)
	_polar_reattach_cd = maxf(0.0, _polar_reattach_cd - dt)
	_portal_cd = maxf(0.0, _portal_cd - dt)
	_skid_sfx_cd = maxf(0.0, _skid_sfx_cd - dt)
	_dash_timer = maxf(0.0, _dash_timer - dt)
	_dash_cd = maxf(0.0, _dash_cd - dt)
	_invuln_timer = maxf(0.0, _invuln_timer - dt)
	_hurt_timer = maxf(0.0, _hurt_timer - dt)
	_attack_timer = maxf(0.0, _attack_timer - dt)
	_attack_cd = maxf(0.0, _attack_cd - dt)
	_parry_window = maxf(0.0, _parry_window - dt)
	_vec_cd = maxf(0.0, _vec_cd - dt)
	_rot_i_cd = maxf(0.0, _rot_i_cd - dt)
	_combo_reset = maxf(0.0, _combo_reset - dt)
	if _combo_reset <= 0.0:
		_combo_step = 0
	if _drop_through_timer > 0.0:
		_drop_through_timer = maxf(0.0, _drop_through_timer - dt)
		if _drop_through_timer <= 0.0:
			collision_mask = AtlasGeometry.k_to_layer(k_plane)


func _step_standard_movement(dt: float, dir_x: float, move_scale: float) -> void:
	if gravity_sign > 0.0:
		_on_inv_ceiling = false
	var on_fl: bool = is_on_floor() if gravity_sign > 0.0 else (is_on_ceiling() or _on_inv_ceiling)
	if on_fl:
		_surface_normal = Vector2(0.0, -gravity_sign)
		_surface_tangent = Vector2.RIGHT
		_air_jumps_left = 1
		_coyote_timer = COYOTE_TIME
		if not _was_grounded:
			var imp: float = maxf(160.0, absf(_last_vy))
			if _rig:
				_rig.trigger_landing_compression(imp)
			if geometry:
				var contact_y: float = global_position.y if gravity_sign > 0.0 else (global_position.y - 88.0)
				geometry.pluck_at(Vector2(global_position.x, contact_y), k_plane, clampf(imp * 0.34, 80.0, 260.0) * gravity_sign, 48.0)
			hero_landed.emit(Vector2(global_position.x, global_position.y if gravity_sign > 0.0 else global_position.y - 88.0), imp, k_plane)
			hero_surface_wave.emit(Vector2(global_position.x, global_position.y if gravity_sign > 0.0 else global_position.y - 88.0), _last_surface_col, k_plane)
			_pogo_chain_count = 0
			hero_sfx.emit("land", -4.2, 0.94, 1.05, clampf(imp / 880.0, 0.25, 0.65))
	else:
		_surface_normal = Vector2(0.0, -gravity_sign)
		_surface_tangent = Vector2.RIGHT
	_was_grounded = on_fl

	var mat_scale: float = 1.0
	var mat_shear: float = 0.0
	if geometry:
		geometry.sample_matrix_at(global_position)
		mat_scale = geometry.q_matrix_scale_x
		mat_shear = geometry.q_matrix_shear_x

	_is_skidding = false
	if _dash_timer <= 0.0 and _hurt_timer <= 0.0:
		var slow_mult: float = 0.25 if (_aim_slowmo_active or is_vector_aiming) else 1.0
		if on_fl and not _aim_slowmo_active and absf(dir_x) > 0.15 and absf(velocity.x) > 135.0 and (dir_x * velocity.x < -0.1):
			_is_skidding = true
			facing = 1 if velocity.x > 0.0 else -1
			velocity.x = move_toward(velocity.x, 0.0, SKID_DECEL * dt)
			if _skid_sfx_cd <= 0.0:
				_skid_sfx_cd = 0.24
				hero_sfx.emit("skid", -4.0, 0.95, 1.06, 0.18)
			if absf(velocity.x) <= 52.0:
				_is_skidding = false
				facing = 1 if dir_x > 0.0 else -1
				velocity.x = float(facing) * 185.0
		else:
			if absf(dir_x) > 0.10 and not _aim_slowmo_active and _heal_channel_timer <= 0.0:
				facing = 1 if dir_x > 0.0 else -1
			var target_vx: float = 0.0 if _heal_channel_timer > 0.0 else (dir_x * MOVE_SPEED * mat_scale * slow_mult)
			var rate: float = (GROUND_ACCEL if absf(dir_x) > 0.08 else GROUND_DECEL) if on_fl else (AIR_ACCEL if absf(dir_x) > 0.08 else AIR_DECEL)
			velocity.x = move_toward(velocity.x, target_vx, rate * dt)

	# Saut / Double-saut vectoriel '^'
	if _jump_buf_timer > 0.0:
		if _coyote_timer > 0.0:
			_interrupt_heal_channel()
			_jump_buf_timer = 0.0
			_coyote_timer = 0.0
			_on_inv_ceiling = false
			floor_snap_length = 0.0
			velocity.y = JUMP_VELOCITY * gravity_sign
			velocity.x += mat_shear * 240.0
			if _rig:
				_rig.trigger_jump_impulse(false)
			if geometry:
				var j_y: float = global_position.y if gravity_sign > 0.0 else (global_position.y - 88.0)
				geometry.pluck_at(Vector2(global_position.x, j_y), k_plane, -140.0 * gravity_sign, 42.0)
			hero_action_wind.emit(global_position, Vector2(0.0, gravity_sign), 0.72)
			hero_jumped.emit(global_position, false, velocity)
			hero_sfx.emit("jump", -3.8, 0.96, 1.05, 0.25)
		elif _air_jumps_left > 0 and not on_fl:
			_interrupt_heal_channel()
			_jump_buf_timer = 0.0
			_air_jumps_left -= 1
			if absf(dir_x) > 0.12:
				facing = 1 if dir_x > 0.0 else -1
				velocity.x = dir_x * MOVE_SPEED * 1.04
			velocity.y = DOUBLE_JUMP_VELOCITY * gravity_sign
			if _rig:
				_rig.trigger_jump_impulse(true)
			hero_action_wind.emit(global_position, Vector2(0.0, gravity_sign), 1.05)
			hero_jumped.emit(global_position, true, velocity)
			hero_sfx.emit("double_jump", -2.8, 0.97, 1.04, 0.36)
	elif on_fl:
		floor_snap_length = 14.0

	if _dash_timer <= 0.0 and not on_fl and _k_hover_timer <= 0.0:
		var hold_j: bool = scripted_jump_held if scripted_active else Input.is_action_pressed("jump")
		var g: float = GRAVITY_UP if (velocity.y * gravity_sign < 0.0) else GRAVITY_DOWN
		if absf(velocity.y) < APEX_VEL_THRESH and hold_j:
			g *= APEX_GRAVITY_MULT
		velocity.y = clampf(velocity.y + g * gravity_sign * dt, -MAX_FALL_SPEED, MAX_FALL_SPEED)

	# Corner correction (<= 8 px)
	if velocity.y * gravity_sign < 0.0 and collision_mask != 0 and test_move(global_transform, Vector2(0.0, velocity.y * dt)):
		for px in range(2, CORNER_CORRECTION_PX + 1, 2):
			if not test_move(global_transform.translated(Vector2(float(px), 0.0)), Vector2(0.0, velocity.y * dt)):
				global_position.x += float(px)
				break
			elif not test_move(global_transform.translated(Vector2(-float(px), 0.0)), Vector2(0.0, velocity.y * dt)):
				global_position.x -= float(px)
				break

	_last_vy = velocity.y
	var prev_y: float = global_position.y
	var ms: float = clampf(move_scale, 0.05, 1.0)
	velocity *= ms
	move_and_slide()
	velocity /= ms

	# Appui plafond analytique propre quand gravity_sign < 0.0 (segments one-way traversables en montant normal, solides sous les pieds en j -> -j)
	if geometry and gravity_sign < 0.0:
		if velocity.y <= 40.0 and geometry.query_inverted_ceiling(global_position, prev_y, k_plane, 88.0, 24.0):
			_on_inv_ceiling = true
			global_position = geometry.q_pos
			velocity.y = 0.0
			_air_jumps_left = 1
			_coyote_timer = COYOTE_TIME
		else:
			_on_inv_ceiling = false

	# Attachement analytique sur CurveRail (Analyse)
	if geometry and gravity_sign > 0.0 and _drop_through_timer <= 0.0 and velocity.y >= -40.0:
		if geometry.query_curve_ground(global_position, prev_y, k_plane, 22.0):
			var imp_c: float = maxf(200.0, absf(_last_vy))
			on_curve_idx = geometry.q_index
			global_position = geometry.q_pos
			_surface_normal = geometry.q_normal
			_surface_tangent = geometry.q_tangent
			velocity.y = 0.0
			_air_jumps_left = 1
			_coyote_timer = COYOTE_TIME
			_pogo_chain_count = 0
			_current_surface_kind = "curve"
			_last_surface_col = MathField.COL_ANA
			if _rig:
				_rig.trigger_landing_compression(imp_c)
			hero_landed.emit(global_position, imp_c, k_plane)
			hero_surface_wave.emit(global_position, MathField.COL_ANA, k_plane)
			hero_sfx.emit("land", -4.4, 0.98, 1.08, clampf(imp_c / 880.0, 0.22, 0.55))
			return

	# Attachement analytique magnétique & souple sur PolarRing (Trigo / Polaire)
	if geometry and gravity_sign > 0.0 and _polar_reattach_cd <= 0.0 and _dash_timer <= 0.0:
		if geometry.query_polar_ring_attach(global_position, k_plane, 34.0):
			if velocity.dot(geometry.q_normal) < 340.0:
				on_polar_idx = geometry.q_index
				polar_angle = geometry.q_angle
				global_position = geometry.q_pos
				_surface_normal = geometry.q_normal
				_surface_tangent = geometry.q_tangent
				_polar_orbit_speed = clampf(velocity.dot(_surface_tangent), -MOVE_SPEED * 1.25, MOVE_SPEED * 1.25)
				_air_jumps_left = 1
				_coyote_timer = COYOTE_TIME
				_pogo_chain_count = 0
				_current_surface_kind = "polar"
				_last_surface_col = MathField.COL_TRI
				if _rig:
					_rig.trigger_landing_compression(220.0)
				hero_landed.emit(global_position, 220.0, k_plane)
				hero_surface_wave.emit(global_position, MathField.COL_TRI, k_plane)
				hero_sfx.emit("land", -4.6, 1.02, 1.12, 0.28)


func _step_curve_movement(dt: float, dir_x: float) -> void:
	if geometry == null or on_curve_idx < 0 or on_curve_idx >= geometry.curves.size():
		on_curve_idx = -1
		_curve_surf_boost = 0.0
		return
	var c: Dictionary = geometry.curves[on_curve_idx]
	if int(c["k"]) != k_plane:
		on_curve_idx = -1
		_curve_surf_boost = 0.0
		return
	_was_grounded = true
	_air_jumps_left = 1
	_coyote_timer = COYOTE_TIME
	if absf(dir_x) > 0.1 and _dash_timer <= 0.0:
		facing = 1 if dir_x > 0.0 else -1
	# Élan de pente réel (+28 % max en descente d'onde -> sensation de surf/glisse mathématique)
	var ys_cur := geometry._eval_curve_y_and_slope(c, global_position.x)
	var slope_down: float = dir_x * ys_cur.y
	if slope_down > 0.04:
		_curve_surf_boost = minf(0.28, _curve_surf_boost + clampf(slope_down, 0.0, 0.85) * 1.55 * dt)
	elif slope_down < -0.04:
		_curve_surf_boost = maxf(0.0, _curve_surf_boost - 0.42 * dt)
	else:
		_curve_surf_boost = maxf(0.0, _curve_surf_boost - 0.35 * dt)
	if _dash_timer > 0.0:
		velocity.x = float(facing) * DODGE_SPEED * clampf(absf(_surface_tangent.x), 0.72, 1.0)
	else:
		var slow_m: float = 0.25 if (_aim_slowmo_active or is_vector_aiming) else 1.0
		var target_vx: float = 0.0 if _heal_channel_timer > 0.0 else (dir_x * MOVE_SPEED * (1.0 + _curve_surf_boost) * slow_m)
		velocity.x = move_toward(velocity.x, target_vx, GROUND_ACCEL * dt)
	var nx: float = global_position.x + velocity.x * dt
	if nx < float(c["x0"]) or nx > float(c["x1"]):
		on_curve_idx = -1
		velocity = _surface_tangent * velocity.x + Vector2(0.0, -140.0)
		_curve_surf_boost = 0.0
		return
	var ys := geometry._eval_curve_y_and_slope(c, nx)
	_surface_tangent = Vector2(1.0, ys.y).normalized()
	_surface_normal = Vector2(ys.y, -1.0).normalized()
	global_position = Vector2(nx, ys.x)
	velocity.y = velocity.x * ys.y
	c["glow"] = maxf(float(c["glow"]), 0.72)
	if _jump_buf_timer > 0.0:
		_interrupt_heal_channel()
		_jump_buf_timer = 0.0
		on_curve_idx = -1
		velocity = _surface_tangent * velocity.x + _surface_normal * 830.0
		_curve_surf_boost = 0.0
		if _rig:
			_rig.trigger_jump_impulse(false)
		hero_surface_wave.emit(global_position, MathField.COL_ANA, k_plane)
		hero_action_wind.emit(global_position, -_surface_normal, 0.85)
		hero_jumped.emit(global_position, false, velocity)
		hero_sfx.emit("jump", -4.2, 0.96, 1.05, 0.25)


func _step_polar_movement(dt: float, dir_x: float) -> void:
	if geometry == null or on_polar_idx < 0 or on_polar_idx >= geometry.polar_rings.size():
		on_polar_idx = -1
		return
	var pr: Dictionary = geometry.polar_rings[on_polar_idx]
	if int(pr["k"]) != k_plane:
		on_polar_idx = -1
		return
	_was_grounded = true
	_air_jumps_left = 1
	_coyote_timer = COYOTE_TIME
	var center: Vector2 = pr["center"]
	var r: float = float(pr["radius"])
	var slow_m: float = 0.25 if (_aim_slowmo_active or is_vector_aiming) else 1.0
	var target_spd: float = 0.0 if _heal_channel_timer > 0.0 else (dir_x * MOVE_SPEED * 1.12 * slow_m)
	var acc_rate: float = GROUND_ACCEL if absf(dir_x) > 0.08 else (GROUND_DECEL * 0.72)
	_polar_orbit_speed = move_toward(_polar_orbit_speed, target_spd, acc_rate * dt)
	if absf(dir_x) > 0.1:
		facing = 1 if dir_x > 0.0 else -1
	var ang_vel: float = _polar_orbit_speed / maxf(r, 40.0)
	polar_angle = wrapf(polar_angle + ang_vel * dt, 0.0, TAU)
	_surface_normal = Vector2(cos(polar_angle), sin(polar_angle))
	_surface_tangent = Vector2(-_surface_normal.y, _surface_normal.x)
	global_position = center + _surface_normal * r
	velocity = _surface_tangent * _polar_orbit_speed
	pr["glow"] = maxf(float(pr["glow"]), 0.85)

	# Sortie propre de gap sans aucun blocage vertical
	if geometry.is_polar_angle_in_gap(on_polar_idx, polar_angle):
		on_polar_idx = -1
		_polar_reattach_cd = 0.28
		global_position += _surface_normal * 12.0
		velocity = _surface_tangent * _polar_orbit_speed + _surface_normal * 185.0
		return

	# Saut orbital propulsé proprement selon tangente + normale sortante
	if _jump_buf_timer > 0.0:
		_interrupt_heal_channel()
		_jump_buf_timer = 0.0
		on_polar_idx = -1
		_polar_reattach_cd = 0.28
		global_position += _surface_normal * 10.0
		velocity = _surface_tangent * (_polar_orbit_speed * 0.92) + _surface_normal * 790.0
		if _rig:
			_rig.trigger_jump_impulse(false)
		hero_surface_wave.emit(global_position, MathField.COL_TRI, k_plane)
		hero_action_wind.emit(global_position, _surface_normal, 0.95)
		hero_jumped.emit(global_position, false, velocity)
		hero_sfx.emit("jump", -4.2, 0.96, 1.05, 0.25)


func _compute_aim_direction() -> Vector2:
	var anchor := get_center_global_position()
	if scripted_active:
		return scripted_aim_vec.normalized() if scripted_aim_vec.length_squared() > 0.001 else Vector2.RIGHT
	if (Time.get_ticks_msec() - _last_mouse_msec) < 2500:
		var v := get_global_mouse_position() - anchor
		if v.length_squared() > 25.0:
			return v.normalized()
	var stick := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if stick.length_squared() > 0.08:
		return stick.normalized()
	return Vector2(float(facing), -0.15).normalized()


func _compute_aim_direction_with_assist() -> Vector2:
	var raw_dir := _compute_aim_direction()
	var origin := get_front_tip_global_position()
	var op_kind: String = held_piece.kind if is_instance_valid(held_piece) else ""
	var op_sym: String = held_piece.get_symbol() if is_instance_valid(held_piece) else ""
	var op_acc: Color = held_piece.get_accent() if is_instance_valid(held_piece) else MathField.COL_GOLD

	var best_score: float = 1e9
	var best_pos := Vector2.ZERO
	var best_kind: String = ""
	var best_id: String = ""
	var best_label: String = ""
	var best_preview: String = ""
	var best_accent: Color = op_acc
	var best_ang: float = 0.0
	var found: bool = false

	if not scripted_active and not op_kind.is_empty():
		# 1. Cibles fournies par MainGame (ennemis, boss, tutoriel +1, miroirs/puzzles)
		for cand in _aim_candidates:
			var tpos: Vector2 = cand.get("pos", Vector2.ZERO)
			var to_t: Vector2 = tpos - origin
			var dist: float = to_t.length()
			if dist < 28.0 or dist > AIM_ASSIST_MAX_DIST:
				continue
			var tdir: Vector2 = to_t / dist
			var ang: float = absf(raw_dir.angle_to(tdir))
			if ang > AIM_ASSIST_CONE_RAD:
				continue
			var ck: String = str(cand.get("kind", "enemy"))
			var prio: float = 0.84 if (ck == "boss" or ck == "enemy" or ck == "tutorial") else 1.0
			var sc: float = (ang * 2.2 + (dist / AIM_ASSIST_MAX_DIST) * 0.45) * prio
			if sc < best_score:
				best_score = sc
				best_pos = tpos
				best_kind = ck
				best_id = str(cand.get("id", ck))
				best_label = str(cand.get("label", ""))
				best_preview = str(cand.get("preview", ""))
				best_accent = cand.get("accent", op_acc) as Color
				best_ang = raw_dir.angle_to(tdir)
				found = true

		# 2. Cibles géométriques automatiques (courbes, balances/segments extensibles, marches Fibonacci, zones matricielles)
		if geometry != null:
			if op_kind == "minus" or op_kind == "mul2":
				for c in geometry.curves:
					if int(c["k"]) != k_plane:
						continue
					var cx: float = clampf(origin.x + raw_dir.x * 220.0, float(c["x0"]), float(c["x1"]))
					var ys := geometry._eval_curve_y_and_slope(c, cx)
					var tpos := Vector2(cx, ys.x)
					var to_t := tpos - origin
					var dist := to_t.length()
					if dist < 36.0 or dist > 560.0:
						continue
					var tdir := to_t / dist
					var ang := absf(raw_dir.angle_to(tdir))
					if ang <= AIM_ASSIST_CONE_RAD:
						var sc := ang * 2.3 + (dist / AIM_ASSIST_MAX_DIST) * 0.50
						if sc < best_score:
							best_score = sc
							best_pos = tpos
							best_kind = "curve"
							best_id = "curve:" + str(c["id"])
							best_label = "f(x)"
							best_preview = "−f(x) ↕" if op_kind == "minus" else "2·f(x) ↕"
							best_accent = MathField.COL_ANA
							best_ang = raw_dir.angle_to(tdir)
							found = true
			if op_kind == "mul2" or op_kind == "plus" or op_kind == "minus" or op_kind == "equal":
				for s in geometry.segments:
					if int(s["k"]) != k_plane:
						continue
					var tag_s: String = str(s.get("tag", ""))
					var has_eq: bool = not str(s.get("linked_eq_group", "")).is_empty()
					var relevant: bool = (op_kind == "mul2" and tag_s.contains("expand")) or ((op_kind == "minus" or op_kind == "equal") and has_eq)
					if not relevant:
						continue
					var tpos: Vector2 = s["center"]
					var to_t := tpos - origin
					var dist := to_t.length()
					if dist < 36.0 or dist > 620.0:
						continue
					var tdir := to_t / dist
					var ang := absf(raw_dir.angle_to(tdir))
					if ang <= AIM_ASSIST_CONE_RAD:
						var sc := ang * 2.3 + (dist / AIM_ASSIST_MAX_DIST) * 0.48
						if sc < best_score:
							best_score = sc
							best_pos = tpos
							best_kind = "segment"
							best_id = "seg:" + str(s["id"])
							best_label = str(s["id"])
							best_preview = "×2 ↔" if op_kind == "mul2" else ("− = ↕" if op_kind == "minus" else "= ↕")
							best_accent = MathField.COL_GOLD
							best_ang = raw_dir.angle_to(tdir)
							found = true
			if op_kind == "plus" or op_kind == "mul2":
				for fs in geometry.fractal_steps:
					if int(fs["k"]) != k_plane:
						continue
					var tpos := Vector2(float(fs["cx"]), float(fs["cy"]))
					var to_t := tpos - origin
					var dist := to_t.length()
					if dist < 36.0 or dist > 560.0:
						continue
					var tdir := to_t / dist
					var ang := absf(raw_dir.angle_to(tdir))
					if ang <= AIM_ASSIST_CONE_RAD:
						var sc := ang * 2.3 + (dist / AIM_ASSIST_MAX_DIST) * 0.50
						if sc < best_score:
							best_score = sc
							best_pos = tpos
							best_kind = "fractal"
							best_id = "fib:" + str(fs["id"])
							best_label = "F(%d)" % int(fs.get("fib_val", 1))
							best_preview = "+ F(n) ♪" if op_kind == "plus" else "×2 F(n) ♪"
							best_accent = MathField.COL_SEQ
							best_ang = raw_dir.angle_to(tdir)
							found = true
			if op_kind == "div2":
				for mz in geometry.matrix_zones:
					if bool(mz.get("stabilized", false)):
						continue
					var tpos: Vector2 = mz["center"]
					var to_t := tpos - origin
					var dist := to_t.length()
					if dist < 36.0 or dist > 620.0:
						continue
					var tdir := to_t / dist
					var ang := absf(raw_dir.angle_to(tdir))
					if ang <= AIM_ASSIST_CONE_RAD:
						var sc := ang * 2.3 + (dist / AIM_ASSIST_MAX_DIST) * 0.48
						if sc < best_score:
							best_score = sc
							best_pos = tpos
							best_kind = "matrix"
							best_id = "mat:" + str(mz["id"])
							best_label = "M"
							best_preview = "M ÷ 2 = I"
							best_accent = MathField.COL_TRI
							best_ang = raw_dir.angle_to(tdir)
							found = true

	var final_dir: Vector2 = raw_dir
	if found:
		var pull: float = clampf(1.0 - (absf(best_ang) / AIM_ASSIST_CONE_RAD) * 0.35, 0.58, 1.0)
		final_dir = raw_dir.rotated(best_ang * pull).normalized()
		if best_preview.is_empty():
			best_preview = _build_default_preview(op_kind, op_sym, best_label, best_kind)

	_aim_target_info = {
		"active": is_aiming_hold,
		"holding": is_aiming_hold,
		"locked": found,
		"operator_kind": op_kind,
		"operator_symbol": op_sym,
		"aim_dir": final_dir,
		"origin": origin,
		"target_pos": best_pos,
		"target_kind": best_kind,
		"target_id": best_id,
		"target_label": best_label,
		"preview_text": best_preview,
		"accent": best_accent,
		"carry_mode": is_carry_toggle,
	}
	if found and best_id != _aim_locked_id:
		_aim_locked_id = best_id
		hero_aim_target_locked.emit(_aim_target_info)
	elif not found:
		_aim_locked_id = ""
	return final_dir


func _build_default_preview(op_kind: String, op_sym: String, target_label: String, target_kind: String) -> String:
	if target_kind == "tutorial":
		return "1 − 1 = 0!"
	match op_kind:
		"minus":
			return ("−(%s) = 0!" % target_label) if not target_label.is_empty() else "a − a = 0!"
		"plus":
			return ("+ %s" % target_label) if not target_label.is_empty() else "+ 1"
		"mul2":
			return ("2 × %s" % target_label) if not target_label.is_empty() else "×2"
		"div2":
			return ("%s ÷ 2" % target_label) if not target_label.is_empty() else "÷2"
		"equal":
			return ("%s = 0" % target_label) if not target_label.is_empty() else "a = b"
		_:
			return op_sym


func _sync_local_frame_aim_visuals() -> void:
	if local_frame == null or not is_instance_valid(held_piece):
		return
	var locked: bool = bool(_aim_target_info.get("locked", false))
	var lpos: Vector2 = _aim_target_info.get("target_pos", Vector2.ZERO) as Vector2
	var acc: Color = _aim_target_info.get("accent", held_piece.get_accent()) as Color
	var sm_ratio: float = (_aim_hold_timer / MAX_AIM_HOLD) if _aim_slowmo_active else 0.0
	local_frame.set_aim_trajectory(true, get_front_tip_global_position(), aim_direction, acc, locked, lpos, sm_ratio)


func _step_rig(dt: float, disp: Vector2, airborne: bool) -> void:
	if _rig == null or _rig_pivot == null:
		return
	# Orientation fluide sans jamais utiliser scale.y = -1 (zéro inversion de winding, tête 100 % stable !)
	var target_rot: float = 0.0
	if on_polar_idx >= 0 or on_curve_idx >= 0:
		target_rot = _surface_normal.angle() + PI * 0.5
	elif gravity_sign < 0.0:
		target_rot = PI
	var rot_rate: float = 26.0 if (gravity_sign < 0.0 or absf(angle_difference(_pivot_rot, target_rot)) > 0.45) else 18.0
	_pivot_rot = lerp_angle(_pivot_rot, target_rot, 1.0 - exp(-rot_rate * maxf(dt, 0.001)))
	_rig_pivot.rotation = _pivot_rot
	var vis_facing: int = _get_visual_facing()

	var tint := Color.WHITE
	if _dash_timer > 0.0 or _vec_dash_timer > 0.0:
		tint = Color(0.92, 0.96, 1.12, 0.92)
	elif _invuln_timer > 0.0 and int(Time.get_ticks_msec() / 60) % 2 == 0:
		tint = Color(1.0, 0.80, 0.74, 0.82)

	var local_dx: float = disp.dot(_surface_tangent)
	var local_vx: float = velocity.dot(_surface_tangent)
	var local_vy: float = -velocity.dot(_surface_normal)
	var world_ax: float = (velocity.x - _prev_vx) / maxf(dt, 0.001)
	if vis_facing != facing:
		local_dx = -local_dx
		local_vx = -local_vx
		world_ax = -world_ax

	var dy_f: float = 0.0
	var dy_b: float = 0.0
	if not airborne and on_curve_idx < 0 and on_polar_idx < 0 and geometry:
		var surf_y: float = global_position.y if gravity_sign > 0.0 else (global_position.y - 88.0)
		dy_f = geometry.sample_surface_deflection(global_position.x + float(facing) * 9.0, surf_y, k_plane) * gravity_sign
		dy_b = geometry.sample_surface_deflection(global_position.x - float(facing) * 9.0, surf_y, k_plane) * gravity_sign

	_rig.step_procedural_physics(
		maxf(dt, 0.001),
		vis_facing,
		Vector2(local_vx, local_vy),
		world_ax,
		local_dx,
		airborne,
		_is_skidding,
		dy_f,
		dy_b,
		tint
	)


func _on_rig_foot_planted(foot_world_pos: Vector2, speed_ratio: float) -> void:
	hero_sfx.emit("foot_" + _current_surface_kind, lerpf(-24.0, -18.5, speed_ratio), 0.90, 1.10, 0.04 + speed_ratio * 0.04)
	if speed_ratio > 0.65:
		hero_action_wind.emit(foot_world_pos, _surface_tangent * float(facing), 0.32 * speed_ratio)


func get_rig_node() -> AstrolabeHeroRig:
	return _rig
