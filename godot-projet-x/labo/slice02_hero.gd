class_name Slice02Hero
extends CharacterBody2D

## Contrôleur de L'Entité Astrolabe (Vide Mathématique Animation vs. Math).
## - Double-Saut Vectoriel '^' dans le vide libre (remplace le Wall-Jump et élimine tout mur artificiel).
## - Freinage & demi-tour nerveux (skid) avec étincelles dorées sur l'axe et relance vive.
## - Pilote directement la physique procédurale IK 2-os + ressorts de AstrolabeHeroRig.

signal hero_stepped(world_pos: Vector2)
signal hero_skidded(world_pos: Vector2, slide_dir: float)
signal hero_jumped(world_pos: Vector2, is_double_jump: bool, launch_vel: Vector2)
signal hero_landed(world_pos: Vector2, impact_speed: float)
signal hero_dashed(world_pos: Vector2)
signal hero_parried(world_pos: Vector2)
signal hero_hit_enemy(world_pos: Vector2, dmg: int)
signal hero_hp_changed(hp: int, max_hp: int)
signal hero_holding_piece_changed(holding: bool)
signal hero_tactical_slowmo_changed(active: bool, aim_ratio: float)

const RIG_SCENE: PackedScene = preload("res://labo/hero/AstrolabeHeroRig.tscn")

const MOVE_SPEED := 430.0
const GROUND_ACCEL := 3200.0
const GROUND_DECEL := 3800.0
const SKID_DECEL := 5400.0
const AIR_ACCEL := 2600.0
const AIR_DECEL := 1650.0
const JUMP_VELOCITY := -840.0
const DOUBLE_JUMP_VELOCITY := -790.0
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
const ATTACK_COOLDOWN := 0.26
const PARRY_WINDOW := 0.16
const MAX_AIM_HOLD := 1.50
const MAX_HP := 4

var hp: int = MAX_HP
var facing: int = 1
var is_aiming_hold: bool = false
var aim_direction: Vector2 = Vector2.RIGHT
var debug_time_scale: float = 1.0 # Ralenti local F4 (0.25×), zéro Engine.time_scale global

var audio_ref: Slice02Audio = null
var reaper_ref: Slice02CircleReaper = null
var piece_ref: Slice02WhitePiece = null
var stage_ref: Node2D = null # Pour échantillonner la corde du sol sous chaque pied

var scripted_active: bool = false
var scripted_dir: float = 0.0
var scripted_jump_held: bool = false
var scripted_jump_queued: bool = false
var scripted_dash_queued: bool = false
var scripted_attack_queued: bool = false
var scripted_grab_held: bool = false
var scripted_aim_vec: Vector2 = Vector2.RIGHT

var _coyote_timer: float = 0.0
var _jump_buf_timer: float = 0.0
var _air_jumps_left: int = 1
var _was_on_floor: bool = true
var _last_vy: float = 0.0
var _prev_vx: float = 0.0
var _prev_pos_x: float = 0.0
var _is_skidding: bool = false
var _skid_sfx_cd: float = 0.0

var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _parry_window_timer: float = 0.0
var _parry_pose_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _local_hitstop_timer: float = 0.0
var _hit_done_this_swing: bool = false

var _aim_hold_timer: float = 0.0
var _was_scripted_grab: bool = false
var _last_mouse_used_msec: int = -99999

var _rig: AstrolabeHeroRig
var _cpu_particles: CPUParticles2D
var _skid_particles: CPUParticles2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	z_index = 6
	floor_snap_length = 14.0
	floor_constant_speed = true
	_ensure_collision()
	_build_visuals()
	reset_hero(Vector2(-260.0, 0.0))


func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape2D") != null:
		return
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	cs.position = Vector2(0.0, -34.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 12.0
	cap.height = 68.0
	cs.shape = cap
	add_child(cs)


func _build_visuals() -> void:
	_rig = RIG_SCENE.instantiate() as AstrolabeHeroRig
	_rig.name = "AstrolabeHeroRig"
	_rig.foot_planted.connect(_on_rig_foot_planted)
	add_child(_rig)

	_cpu_particles = CPUParticles2D.new()
	_cpu_particles.name = "OpticalSparkParticles"
	_cpu_particles.position = Vector2(0.0, -4.0)
	_cpu_particles.emitting = false
	_cpu_particles.one_shot = true
	_cpu_particles.explosiveness = 0.92
	_cpu_particles.amount = 12
	_cpu_particles.lifetime = 0.30
	_cpu_particles.direction = Vector2(0.0, -1.0)
	_cpu_particles.spread = 88.0
	_cpu_particles.initial_velocity_min = 45.0
	_cpu_particles.initial_velocity_max = 160.0
	_cpu_particles.gravity = Vector2(0.0, 260.0)
	_cpu_particles.scale_amount_min = 1.6
	_cpu_particles.scale_amount_max = 3.2
	_cpu_particles.color = Color(0.95, 0.84, 0.62, 0.90)
	add_child(_cpu_particles)

	_skid_particles = CPUParticles2D.new()
	_skid_particles.name = "SkidAxisSparks"
	_skid_particles.position = Vector2(18.0, -1.0)
	_skid_particles.emitting = false
	_skid_particles.one_shot = true
	_skid_particles.explosiveness = 0.85
	_skid_particles.amount = 10
	_skid_particles.lifetime = 0.24
	_skid_particles.direction = Vector2(-1.0, -0.65)
	_skid_particles.spread = 32.0
	_skid_particles.initial_velocity_min = 65.0
	_skid_particles.initial_velocity_max = 185.0
	_skid_particles.gravity = Vector2(0.0, 320.0)
	_skid_particles.scale_amount_min = 1.5
	_skid_particles.scale_amount_max = 2.8
	_skid_particles.color = Color(0.98, 0.86, 0.60, 0.95)
	add_child(_skid_particles)


func reset_hero(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_prev_vx = 0.0
	_prev_pos_x = pos.x
	hp = MAX_HP
	facing = 1
	_coyote_timer = 0.0
	_jump_buf_timer = 0.0
	_air_jumps_left = 1
	_is_skidding = false
	_skid_sfx_cd = 0.0
	_dash_timer = 0.0
	_dash_cd_timer = 0.0
	_invuln_timer = 0.0
	_hurt_timer = 0.0
	_attack_timer = 0.0
	_attack_cd_timer = 0.0
	_parry_window_timer = 0.0
	_parry_pose_timer = 0.0
	_local_hitstop_timer = 0.0
	_aim_hold_timer = 0.0
	_was_scripted_grab = false
	is_aiming_hold = false
	if _rig:
		_rig.facing_sign = 1.0
		_rig.reset_procedural_state()
		_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
		_rig.step_procedural_physics(0.016, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
	hero_hp_changed.emit(hp, MAX_HP)
	hero_holding_piece_changed.emit(false)
	hero_tactical_slowmo_changed.emit(false, 0.0)
	reset_physics_interpolation()


func is_holding_piece() -> bool:
	return is_instance_valid(piece_ref) and piece_ref.piece_state == Slice02WhitePiece.PieceState.HELD_AIMING


func get_front_tip_global_position() -> Vector2:
	return _rig.get_front_tip_global_position() if is_instance_valid(_rig) else global_position + Vector2(float(facing) * 24.0, -58.0)


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop_timer = maxf(_local_hitstop_timer, sec)


func _unhandled_input(event: InputEvent) -> void:
	if scripted_active:
		return
	if event is InputEventMouseMotion:
		_last_mouse_used_msec = Time.get_ticks_msec()
	if event.is_action_pressed("jump"):
		_jump_buf_timer = JUMP_BUFFER_TIME
	elif event.is_action_released("jump") and velocity.y < -140.0:
		velocity.y *= 0.46
	elif event.is_action_pressed("dash"):
		_try_dodge()
	elif event.is_action_pressed("attack"):
		_try_attack_or_parry()
	elif event.is_action_pressed("labo_grab"):
		_on_grab_pressed()
	elif event.is_action_released("labo_grab"):
		_on_grab_released()


func _on_grab_pressed() -> void:
	if not is_holding_piece():
		if is_instance_valid(piece_ref) and piece_ref.is_pickupable():
			if piece_ref.global_position.distance_to(global_position + Vector2(0.0, -38.0)) <= 145.0:
				is_aiming_hold = true
				_aim_hold_timer = 0.0
				_update_aim_direction_now()
				if _rig:
					_rig.facing_sign = float(facing)
					_rig.set_aim_context(true, Vector2(aim_direction.x * float(facing), aim_direction.y).normalized(), 0.0)
				piece_ref.grab(self)
				hero_holding_piece_changed.emit(true)
	else:
		is_aiming_hold = true
		_aim_hold_timer = 0.0


func _on_grab_released() -> void:
	if is_aiming_hold:
		_release_aim_and_throw()


func _release_aim_and_throw() -> void:
	is_aiming_hold = false
	_aim_hold_timer = 0.0
	if _rig:
		_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
	hero_tactical_slowmo_changed.emit(false, 0.0)
	if is_holding_piece():
		facing = 1 if aim_direction.x >= 0.0 else -1
		if _rig:
			_rig.facing_sign = float(facing)
		var origin: Vector2 = get_front_tip_global_position() + aim_direction * 22.0
		piece_ref.launch(origin, aim_direction)
		if _rig:
			var local_throw_dir := Vector2(aim_direction.x * float(facing), aim_direction.y).normalized()
			_rig.trigger_throw_recoil(local_throw_dir)
		hero_holding_piece_changed.emit(false)


func _try_dodge() -> void:
	if _dash_cd_timer > 0.0 or _hurt_timer > 0.0:
		return
	if is_aiming_hold:
		_release_aim_and_throw()
	_dash_timer = DODGE_DURATION
	_dash_cd_timer = DODGE_COOLDOWN
	_invuln_timer = maxf(_invuln_timer, DODGE_IFRAMES)
	_is_skidding = false
	var d: float = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	if absf(d) > 0.15:
		facing = 1 if d > 0.0 else -1
	velocity = Vector2(float(facing) * DODGE_SPEED, 0.0)
	if _rig:
		_rig.facing_sign = float(facing)
		_rig.trigger_dodge_fx()
	if _cpu_particles:
		_cpu_particles.restart()
		_cpu_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("dodge", -3.5, 0.96, 1.06, 0.25, "white")
	hero_dashed.emit(global_position)


func _try_attack_or_parry() -> void:
	if _attack_cd_timer > 0.0 or _hurt_timer > 0.0:
		return
	if is_aiming_hold:
		_release_aim_and_throw()
	_attack_timer = ATTACK_DURATION
	_attack_cd_timer = ATTACK_COOLDOWN
	_parry_window_timer = PARRY_WINDOW
	_hit_done_this_swing = false
	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 0.65
	if _rig:
		_rig.trigger_strike_fx(false, _combo_step)
	if audio_ref:
		audio_ref.play_sfx("strike", -3.0, 0.95 + float(_combo_step) * 0.04, 1.03 + float(_combo_step) * 0.04, 0.25, "white")


func try_parry_incoming(proj_pos: Vector2) -> bool:
	if _parry_window_timer <= 0.0:
		return false
	var hero_center: Vector2 = global_position + Vector2(0.0, -44.0)
	if proj_pos.distance_to(hero_center) > 105.0:
		return false
	_parry_window_timer = 0.0
	_parry_pose_timer = 0.22
	_attack_cd_timer = 0.0
	_invuln_timer = maxf(_invuln_timer, 0.24)
	trigger_local_hitstop(0.055)
	if _rig:
		_rig.trigger_strike_fx(true, 3)
	if _cpu_particles:
		_cpu_particles.restart()
		_cpu_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("parry", -1.8, 0.99, 1.02, 0.85, "gold")
	hero_parried.emit(proj_pos)
	return true


func receive_enemy_hit(dmg: int, knockback: Vector2, _hit_pos: Vector2) -> bool:
	if _invuln_timer > 0.0:
		return false
	if is_aiming_hold:
		_release_aim_and_throw()
	hp = maxi(1, hp - dmg)
	_invuln_timer = 0.72
	_hurt_timer = 0.18
	velocity = knockback
	trigger_local_hitstop(0.055)
	if audio_ref:
		audio_ref.play_sfx("hurt", -2.8, 0.94, 1.02, 0.55, "amber")
	hero_hp_changed.emit(hp, MAX_HP)
	return true


func _physics_process(delta: float) -> void:
	var ts: float = clampf(debug_time_scale, 0.05, 1.0)
	var dt: float = delta * ts
	if _cpu_particles:
		_cpu_particles.speed_scale = ts
	if _skid_particles:
		_skid_particles.speed_scale = ts

	if _local_hitstop_timer > 0.0:
		_local_hitstop_timer = maxf(0.0, _local_hitstop_timer - dt)
		return

	if scripted_active:
		if scripted_jump_queued:
			_jump_buf_timer = JUMP_BUFFER_TIME
			scripted_jump_queued = false
		if scripted_dash_queued:
			scripted_dash_queued = false
			_try_dodge()
		if scripted_attack_queued:
			scripted_attack_queued = false
			_try_attack_or_parry()
		if scripted_grab_held and not _was_scripted_grab:
			_on_grab_pressed()
		elif not scripted_grab_held and _was_scripted_grab:
			_on_grab_released()
		_was_scripted_grab = scripted_grab_held

	_prev_vx = velocity.x
	_prev_pos_x = global_position.x

	_tick_timers(dt)
	_update_aim_hold(dt)
	_step_locomotion_and_double_jump(dt)
	_check_melee_hit_reaper()
	_update_piece_prompt()
	_step_rig_procedural(dt)


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buf_timer = maxf(0.0, _jump_buf_timer - delta)
	_skid_sfx_cd = maxf(0.0, _skid_sfx_cd - delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_parry_window_timer = maxf(0.0, _parry_window_timer - delta)
	_parry_pose_timer = maxf(0.0, _parry_pose_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_step = 0


func _update_aim_direction_now() -> void:
	var aim_anchor: Vector2 = global_position + Vector2(0.0, -58.0)
	if scripted_active:
		aim_direction = scripted_aim_vec.normalized()
	elif (Time.get_ticks_msec() - _last_mouse_used_msec) < 2500:
		var m_world: Vector2 = get_global_mouse_position()
		var v: Vector2 = m_world - aim_anchor
		aim_direction = v.normalized() if v.length_squared() > 25.0 else Vector2(float(facing), -0.15).normalized()
	else:
		var stick := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
		if stick.length_squared() > 0.08:
			aim_direction = stick.normalized()
		elif is_instance_valid(reaper_ref) and reaper_ref.is_alive():
			aim_direction = (reaper_ref.global_position - aim_anchor).normalized()
		else:
			aim_direction = Vector2(float(facing), -0.1).normalized()
	facing = 1 if aim_direction.x >= 0.0 else -1


func _update_aim_hold(delta: float) -> void:
	if not is_aiming_hold:
		return
	_aim_hold_timer += delta
	var ratio: float = clampf(_aim_hold_timer / MAX_AIM_HOLD, 0.0, 1.0)
	hero_tactical_slowmo_changed.emit(true, ratio)
	_update_aim_direction_now()
	var local_dir := Vector2(aim_direction.x * float(facing), aim_direction.y).normalized()
	if _rig:
		_rig.facing_sign = float(facing)
		_rig.set_aim_context(true, local_dir, ratio)
	if _aim_hold_timer >= MAX_AIM_HOLD:
		_release_aim_and_throw()


func _step_locomotion_and_double_jump(delta: float) -> void:
	var on_floor_now: bool = is_on_floor()
	if on_floor_now:
		_air_jumps_left = 1
		_coyote_timer = COYOTE_TIME
		if not _was_on_floor:
			var impact: float = maxf(160.0, _last_vy)
			if _rig:
				_rig.trigger_landing_compression(impact)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
			if audio_ref:
				audio_ref.play_sfx("land", -3.0, 0.94, 1.05, clampf(impact / 880.0, 0.28, 0.68), "gold")
			hero_landed.emit(global_position, impact)
	_was_on_floor = on_floor_now

	var dir_x: float = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	var was_skidding: bool = _is_skidding
	_is_skidding = false

	if _dash_timer <= 0.0 and _hurt_timer <= 0.0:
		if on_floor_now and not is_aiming_hold and absf(dir_x) > 0.15 and absf(velocity.x) > 135.0 and (dir_x * velocity.x < -0.1):
			# Freinage / dérapage actif sur l'axe avant demi-tour !
			_is_skidding = true
			facing = 1 if velocity.x > 0.0 else -1
			velocity.x = move_toward(velocity.x, 0.0, SKID_DECEL * delta)
			if not was_skidding and _skid_sfx_cd <= 0.0:
				_skid_sfx_cd = 0.22
				_skid_particles.position = Vector2(float(facing) * 20.0, -1.0)
				_skid_particles.direction = Vector2(float(facing), -0.55).normalized()
				_skid_particles.restart()
				_skid_particles.emitting = true
				if audio_ref:
					audio_ref.play_sfx("skid", -3.5, 0.95, 1.06, 0.20, "gold")
				hero_skidded.emit(global_position + Vector2(float(facing) * 20.0, 0.0), float(facing))
			# Relance explosive dès que le dérapage franchit le point mort !
			if absf(velocity.x) <= 52.0:
				_is_skidding = false
				facing = 1 if dir_x > 0.0 else -1
				velocity.x = float(facing) * 185.0
		else:
			if absf(dir_x) > 0.10 and not is_aiming_hold:
				facing = 1 if dir_x > 0.0 else -1
			var target_vx: float = dir_x * MOVE_SPEED * (0.30 if is_aiming_hold else 1.0)
			var rate: float = (GROUND_ACCEL if absf(dir_x) > 0.08 else GROUND_DECEL) if on_floor_now else (AIR_ACCEL if absf(dir_x) > 0.08 else AIR_DECEL)
			velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Saut au sol (Coyote + Buffer) OU Double-Saut Vectoriel '^' dans le vide
	if _jump_buf_timer > 0.0:
		if _coyote_timer > 0.0:
			_jump_buf_timer = 0.0
			_coyote_timer = 0.0
			_is_skidding = false
			floor_snap_length = 0.0
			velocity.y = JUMP_VELOCITY
			if _rig:
				_rig.trigger_jump_impulse(false)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
			if audio_ref:
				audio_ref.play_sfx("jump", -3.8, 0.96, 1.05, 0.28, "white")
			hero_jumped.emit(global_position, false, velocity)
		elif _air_jumps_left > 0 and not on_floor_now:
			_jump_buf_timer = 0.0
			_air_jumps_left -= 1
			if absf(dir_x) > 0.12:
				facing = 1 if dir_x > 0.0 else -1
				velocity.x = dir_x * MOVE_SPEED * 1.04
			velocity.y = DOUBLE_JUMP_VELOCITY
			if _rig:
				_rig.facing_sign = float(facing)
				_rig.trigger_jump_impulse(true)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
			if audio_ref:
				audio_ref.play_sfx("double_jump", -2.8, 0.97, 1.04, 0.36, "gold")
			hero_jumped.emit(global_position, true, velocity)
	elif on_floor_now:
		floor_snap_length = 14.0

	if _dash_timer <= 0.0 and not on_floor_now:
		var hold_jump: bool = scripted_jump_held if scripted_active else Input.is_action_pressed("jump")
		var g: float = GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
		if absf(velocity.y) < APEX_VEL_THRESH and hold_jump:
			g *= APEX_GRAVITY_MULT
		velocity.y = minf(velocity.y + g * delta, MAX_FALL_SPEED)

	# Corner Correction (<= 8 px) sous les segments flottants
	if velocity.y < 0.0 and test_move(global_transform, Vector2(0.0, velocity.y * delta)):
		for px in range(2, CORNER_CORRECTION_PX + 1, 2):
			if not test_move(global_transform.translated(Vector2(float(px), 0.0)), Vector2(0.0, velocity.y * delta)):
				global_position.x += float(px)
				break
			elif not test_move(global_transform.translated(Vector2(-float(px), 0.0)), Vector2(0.0, velocity.y * delta)):
				global_position.x -= float(px)
				break

	_last_vy = velocity.y
	var ts: float = clampf(debug_time_scale, 0.05, 1.0)
	velocity *= ts
	move_and_slide()
	velocity /= ts


func _on_rig_foot_planted(foot_world_pos: Vector2, speed_ratio: float) -> void:
	# Audio très doux et feutré synchronisé strictement sur le contact réel de l'appui doré (zéro métronome)
	if audio_ref:
		var vol_db: float = lerpf(-18.5, -13.0, speed_ratio)
		audio_ref.play_sfx("foot", vol_db, 0.88, 1.12, 0.04 + speed_ratio * 0.04, "white")
	hero_stepped.emit(foot_world_pos)


func _check_melee_hit_reaper() -> void:
	if _attack_timer <= 0.0 or _hit_done_this_swing or not is_instance_valid(reaper_ref) or not reaper_ref.is_alive():
		return
	var strike_origin: Vector2 = get_front_tip_global_position() + Vector2(float(facing) * 14.0, 0.0)
	if strike_origin.distance_to(reaper_ref.global_position) <= 108.0:
		_hit_done_this_swing = true
		var dmg: int = 25 if _combo_step == 3 else 20
		trigger_local_hitstop(0.055)
		reaper_ref.take_melee_hit(dmg, Vector2(float(facing), -0.22).normalized(), strike_origin)
		hero_hit_enemy.emit(reaper_ref.global_position, dmg)


func _update_piece_prompt() -> void:
	if not is_instance_valid(piece_ref):
		return
	var can_grab: bool = (
		not is_holding_piece()
		and piece_ref.is_pickupable()
		and piece_ref.global_position.distance_to(global_position + Vector2(0.0, -38.0)) <= 145.0
	)
	piece_ref.set_grab_prompt_visible(can_grab)


func _step_rig_procedural(delta: float) -> void:
	if not _rig:
		return
	var tint := Color.WHITE
	if _dash_timer > 0.0:
		tint = Color(0.92, 0.96, 1.12, 0.92)
	elif _invuln_timer > 0.0 and int(Time.get_ticks_msec() / 60) % 2 == 0:
		tint = Color(1.0, 0.80, 0.74, 0.80)

	var ground_dx: float = global_position.x - _prev_pos_x
	var world_ax: float = (velocity.x - _prev_vx) / maxf(delta, 0.001)

	var dy_f: float = 0.0
	var dy_b: float = 0.0
	if is_on_floor() and is_instance_valid(stage_ref) and stage_ref.has_method("sample_surface_deflection"):
		dy_f = float(stage_ref.call("sample_surface_deflection", global_position.x + float(facing) * 9.0, global_position.y))
		dy_b = float(stage_ref.call("sample_surface_deflection", global_position.x - float(facing) * 9.0, global_position.y))

	_rig.step_procedural_physics(
		delta,
		facing,
		velocity,
		world_ax,
		ground_dx,
		not is_on_floor(),
		_is_skidding,
		dy_f,
		dy_b,
		tint
	)
