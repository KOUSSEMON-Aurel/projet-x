class_name Slice02Hero
extends CharacterBody2D

## Contrôleur de L'Entité Astrolabe (Labo_Slice02).
## Pilote le vrai rig Skeleton2D + Bone2D (res://labo/hero/AstrolabeHeroRig.tscn)
## avec le game feel validé Celeste × Hollow Knight et hitstop/ralenti strictement locaux.

signal hero_stepped(world_pos: Vector2)
signal hero_jumped(world_pos: Vector2)
signal hero_landed(world_pos: Vector2, impact_speed: float)
signal hero_dashed(world_pos: Vector2)
signal hero_parried(world_pos: Vector2)
signal hero_hit_enemy(world_pos: Vector2, dmg: int)
signal hero_hp_changed(hp: int, max_hp: int)
signal hero_holding_piece_changed(holding: bool)
signal hero_tactical_slowmo_changed(active: bool, aim_ratio: float)

const RIG_SCENE: PackedScene = preload("res://labo/hero/AstrolabeHeroRig.tscn")

const MOVE_SPEED := 420.0
const GROUND_ACCEL := 3400.0
const GROUND_DECEL := 4100.0
const AIR_ACCEL := 2400.0
const AIR_DECEL := 1550.0
const JUMP_VELOCITY := -655.0
const GRAVITY_UP := 1520.0
const GRAVITY_DOWN := 2000.0
const APEX_GRAVITY_MULT := 0.68
const APEX_VEL_THRESH := 95.0
const MAX_FALL_SPEED := 1040.0
const COYOTE_TIME := 0.11
const JUMP_BUFFER_TIME := 0.12
const CORNER_CORRECTION_PX := 8
const WALL_SLIDE_SPEED := 145.0
const WALL_JUMP_VEL := Vector2(435.0, -615.0)
const WALL_COYOTE_TIME := 0.11

const DODGE_SPEED := 730.0
const DODGE_DURATION := 0.14
const DODGE_IFRAMES := 0.18
const DODGE_COOLDOWN := 0.50

const ATTACK_DURATION := 0.18
const ATTACK_COOLDOWN := 0.27
const PARRY_WINDOW := 0.16
const MAX_AIM_HOLD := 1.50
const MAX_HP := 4

var hp: int = MAX_HP
var facing: int = 1
var is_aiming_hold: bool = false
var aim_direction: Vector2 = Vector2.RIGHT

var audio_ref: Slice02Audio = null
var reaper_ref: Slice02CircleReaper = null
var piece_ref: Slice02WhitePiece = null

# Pilotage déterministe réservé aux modes CLI (--slice02-bench / --slice02-captures / --slice02-video)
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
var _wall_coyote_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _was_on_floor: bool = true
var _last_vy: float = 0.0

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
var _step_timer: float = 0.0

var _facing_root: Node2D
var _visual_squash: Node2D
var _rig: AstrolabeHeroRig
var _cpu_particles: CPUParticles2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 14.0
	floor_constant_speed = true
	_ensure_collision()
	_build_visuals()
	reset_hero(Vector2(-320.0, 0.0))


func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape2D") != null:
		return
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	cs.position = Vector2(0.0, -44.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 15.0
	cap.height = 88.0
	cs.shape = cap
	add_child(cs)


func _build_visuals() -> void:
	_facing_root = Node2D.new()
	_facing_root.name = "FacingRoot"
	add_child(_facing_root)

	_visual_squash = Node2D.new()
	_visual_squash.name = "VisualSquash"
	_facing_root.add_child(_visual_squash)

	_rig = RIG_SCENE.instantiate() as AstrolabeHeroRig
	_rig.name = "AstrolabeHeroRig"
	_visual_squash.add_child(_rig)

	_cpu_particles = CPUParticles2D.new()
	_cpu_particles.name = "OpticalSparkParticles"
	_cpu_particles.position = Vector2(0.0, -4.0)
	_cpu_particles.emitting = false
	_cpu_particles.one_shot = true
	_cpu_particles.explosiveness = 0.92
	_cpu_particles.amount = 14
	_cpu_particles.lifetime = 0.34
	_cpu_particles.direction = Vector2(0.0, -1.0)
	_cpu_particles.spread = 88.0
	_cpu_particles.initial_velocity_min = 45.0
	_cpu_particles.initial_velocity_max = 175.0
	_cpu_particles.gravity = Vector2(0.0, 260.0)
	_cpu_particles.scale_amount_min = 1.8
	_cpu_particles.scale_amount_max = 3.6
	_cpu_particles.color = Color(0.95, 0.84, 0.62, 0.90)
	add_child(_cpu_particles)


func reset_hero(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	hp = MAX_HP
	facing = 1
	_coyote_timer = 0.0
	_jump_buf_timer = 0.0
	_wall_coyote_timer = 0.0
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
	_visual_squash.scale = Vector2.ONE
	_facing_root.scale.x = 1.0
	if _rig:
		_rig.set_aim_context(false, Vector2.RIGHT, 0.0)
		_rig.play_state(&"Idle", true)
	hero_hp_changed.emit(hp, MAX_HP)
	hero_holding_piece_changed.emit(false)
	hero_tactical_slowmo_changed.emit(false, 0.0)
	reset_physics_interpolation()


func is_holding_piece() -> bool:
	return is_instance_valid(piece_ref) and piece_ref.piece_state == Slice02WhitePiece.PieceState.HELD


func get_front_tip_global_position() -> Vector2:
	return _rig.get_front_tip_global_position() if is_instance_valid(_rig) else global_position + Vector2(float(facing) * 28.0, -76.0)


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop_timer = maxf(_local_hitstop_timer, sec)


func _unhandled_input(event: InputEvent) -> void:
	if scripted_active:
		return
	if event is InputEventMouseMotion:
		_last_mouse_used_msec = Time.get_ticks_msec()
	if event.is_action_pressed("jump"):
		_jump_buf_timer = JUMP_BUFFER_TIME
	elif event.is_action_released("jump") and velocity.y < -120.0:
		velocity.y *= 0.48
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
			if piece_ref.global_position.distance_to(global_position + Vector2(0.0, -48.0)) <= 145.0:
				piece_ref.grab(self)
				hero_holding_piece_changed.emit(true)
				is_aiming_hold = true
				_aim_hold_timer = 0.0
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
		_facing_root.scale.x = float(facing)
		var origin: Vector2 = get_front_tip_global_position() + aim_direction * 28.0
		piece_ref.launch(origin, aim_direction)
		hero_holding_piece_changed.emit(false)


func _try_dodge() -> void:
	if _dash_cd_timer > 0.0 or _hurt_timer > 0.0:
		return
	if is_aiming_hold:
		_release_aim_and_throw()
	_dash_timer = DODGE_DURATION
	_dash_cd_timer = DODGE_COOLDOWN
	_invuln_timer = maxf(_invuln_timer, DODGE_IFRAMES)
	var d: float = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	if absf(d) > 0.15:
		facing = 1 if d > 0.0 else -1
	velocity = Vector2(float(facing) * DODGE_SPEED, 0.0)
	_visual_squash.scale = Vector2(1.14, 0.88)
	if _rig:
		_rig.trigger_dodge_fx()
		_rig.play_state(&"Dodge", true)
	if _cpu_particles:
		_cpu_particles.restart()
		_cpu_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("dodge", -4.0, 0.96, 1.06, 0.28, "white")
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
	_visual_squash.scale = Vector2(1.10, 0.94)
	if _rig:
		_rig.trigger_strike_fx(false, _combo_step)
		_rig.play_state(&"Strike_Parry", true)
	if audio_ref:
		audio_ref.play_sfx("strike", -3.5, 0.94 + float(_combo_step) * 0.04, 1.02 + float(_combo_step) * 0.04, 0.28, "white")


func try_parry_incoming(proj_pos: Vector2) -> bool:
	if _parry_window_timer <= 0.0:
		return false
	var hero_center: Vector2 = global_position + Vector2(0.0, -56.0)
	if proj_pos.distance_to(hero_center) > 105.0:
		return false
	# Parade parfaite : cooldown remis à zéro + hitstop local 0.055 s + quinte juste cristalline
	_parry_window_timer = 0.0
	_parry_pose_timer = 0.22
	_attack_cd_timer = 0.0
	_invuln_timer = maxf(_invuln_timer, 0.24)
	trigger_local_hitstop(0.055)
	if _rig:
		_rig.trigger_strike_fx(true, 3)
		_rig.play_state(&"Strike_Parry", true)
	if _cpu_particles:
		_cpu_particles.restart()
		_cpu_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("parry", -1.5, 0.99, 1.02, 0.85, "gold")
	hero_parried.emit(proj_pos)
	return true


func receive_enemy_hit(dmg: int, knockback: Vector2, _hit_pos: Vector2) -> bool:
	if _invuln_timer > 0.0:
		return false
	if is_aiming_hold:
		_release_aim_and_throw()
	hp = maxi(1, hp - dmg) # Dans le labo on évite le game over brutal pour tester librement
	_invuln_timer = 0.72
	_hurt_timer = 0.18
	velocity = knockback
	trigger_local_hitstop(0.055)
	_visual_squash.scale = Vector2(0.86, 1.15)
	if audio_ref:
		audio_ref.play_sfx("hurt", -3.0, 0.94, 1.02, 0.65, "amber")
	hero_hp_changed.emit(hp, MAX_HP)
	return true


func _physics_process(delta: float) -> void:
	# Hitstop strictement local : fige l'entité sans jamais modifier Engine.time_scale
	if _local_hitstop_timer > 0.0:
		_local_hitstop_timer = maxf(0.0, _local_hitstop_timer - delta)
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

	_tick_timers(delta)
	_update_aim_hold(delta)
	_step_movement_and_celeste_feel(delta)
	_check_melee_hit_reaper()
	_update_piece_prompt()
	_update_rig_and_anim(delta)


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
	_jump_buf_timer = maxf(0.0, _jump_buf_timer - delta)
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


func _update_aim_hold(delta: float) -> void:
	if not is_aiming_hold:
		return
	_aim_hold_timer += delta
	var ratio: float = clampf(_aim_hold_timer / MAX_AIM_HOLD, 0.0, 1.0)
	hero_tactical_slowmo_changed.emit(true, ratio)

	var aim_anchor: Vector2 = global_position + Vector2(0.0, -82.0)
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
	var local_dir := Vector2(aim_direction.x * float(facing), aim_direction.y).normalized()
	if _rig:
		_rig.set_aim_context(true, local_dir, ratio)

	if _aim_hold_timer >= MAX_AIM_HOLD:
		_release_aim_and_throw()


func _step_movement_and_celeste_feel(delta: float) -> void:
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		var impact: float = maxf(140.0, _last_vy)
		var sq: float = clampf(impact / 960.0, 0.08, 0.22)
		_visual_squash.scale = Vector2(1.0 + sq * 0.75, 1.0 - sq)
		if _rig:
			_rig.trigger_landing_wave(0.0, clampf(impact / 720.0, 0.35, 1.0))
		if _cpu_particles:
			_cpu_particles.restart()
			_cpu_particles.emitting = true
		if audio_ref:
			audio_ref.play_sfx("land", -4.5, 0.95, 1.05, clampf(impact / 900.0, 0.28, 0.65), "gold")
		hero_landed.emit(global_position, impact)
	_was_on_floor = on_floor_now

	if on_floor_now:
		_coyote_timer = COYOTE_TIME
	if is_on_wall_only():
		_wall_coyote_timer = WALL_COYOTE_TIME
		_last_wall_normal_x = get_wall_normal().x

	var dir_x: float = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	if _dash_timer <= 0.0 and _hurt_timer <= 0.0:
		if absf(dir_x) > 0.10 and not is_aiming_hold:
			facing = 1 if dir_x > 0.0 else -1
		var target_vx: float = dir_x * MOVE_SPEED * (0.35 if is_aiming_hold else 1.0)
		var rate: float = (GROUND_ACCEL if absf(dir_x) > 0.08 else GROUND_DECEL) if on_floor_now else (AIR_ACCEL if absf(dir_x) > 0.08 else AIR_DECEL)
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Saut & Wall-Jump (Coyote + Buffer)
	if _jump_buf_timer > 0.0:
		if _coyote_timer > 0.0:
			_jump_buf_timer = 0.0
			_coyote_timer = 0.0
			floor_snap_length = 0.0
			velocity.y = JUMP_VELOCITY
			_visual_squash.scale = Vector2(0.86, 1.18)
			if _rig:
				_rig.trigger_landing_wave(0.0, 0.55)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
			if audio_ref:
				audio_ref.play_sfx("jump", -4.0, 0.96, 1.05, 0.30, "white")
			hero_jumped.emit(global_position)
		elif _wall_coyote_timer > 0.0 and not on_floor_now:
			_jump_buf_timer = 0.0
			_wall_coyote_timer = 0.0
			facing = 1 if _last_wall_normal_x > 0.0 else -1
			velocity = Vector2(_last_wall_normal_x * WALL_JUMP_VEL.x, WALL_JUMP_VEL.y)
			_visual_squash.scale = Vector2(0.86, 1.18)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
			if audio_ref:
				audio_ref.play_sfx("jump", -3.5, 1.04, 1.12, 0.34, "gold")
			hero_jumped.emit(global_position)
	elif on_floor_now:
		floor_snap_length = 14.0

	# Gravité + Wall-Slide + Apex hang
	if _dash_timer <= 0.0 and not on_floor_now:
		var hold_jump: bool = scripted_jump_held if scripted_active else Input.is_action_pressed("jump")
		var g: float = GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
		if absf(velocity.y) < APEX_VEL_THRESH and hold_jump:
			g *= APEX_GRAVITY_MULT
		velocity.y = minf(velocity.y + g * delta, MAX_FALL_SPEED)
		if is_on_wall_only() and velocity.y > 0.0:
			var wn_x: float = get_wall_normal().x
			if dir_x * wn_x < -0.1:
				velocity.y = minf(velocity.y, WALL_SLIDE_SPEED)

	# Corner Correction (<= 8 px)
	if velocity.y < 0.0 and test_move(global_transform, Vector2(0.0, velocity.y * delta)):
		for px in range(2, CORNER_CORRECTION_PX + 1, 2):
			if not test_move(global_transform.translated(Vector2(float(px), 0.0)), Vector2(0.0, velocity.y * delta)):
				global_position.x += float(px)
				break
			elif not test_move(global_transform.translated(Vector2(-float(px), 0.0)), Vector2(0.0, velocity.y * delta)):
				global_position.x -= float(px)
				break

	_last_vy = velocity.y
	move_and_slide()

	if is_on_floor() and absf(velocity.x) > 120.0:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.25
			if _rig:
				_rig.trigger_landing_wave(float(facing) * 6.0, 0.18)
			if audio_ref:
				audio_ref.play_sfx("foot", -10.5, 0.94, 1.08, 0.12, "white")
			hero_stepped.emit(global_position)
	else:
		_step_timer = 0.08


func _check_melee_hit_reaper() -> void:
	if _attack_timer <= 0.0 or _hit_done_this_swing or not is_instance_valid(reaper_ref) or not reaper_ref.is_alive():
		return
	var strike_origin: Vector2 = get_front_tip_global_position() + Vector2(float(facing) * 14.0, 0.0)
	if strike_origin.distance_to(reaper_ref.global_position) <= 112.0:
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
		and piece_ref.global_position.distance_to(global_position + Vector2(0.0, -48.0)) <= 145.0
	)
	piece_ref.set_grab_prompt_visible(can_grab)


func _update_rig_and_anim(delta: float) -> void:
	_facing_root.scale.x = float(facing)
	_visual_squash.scale = _visual_squash.scale.lerp(Vector2.ONE, 1.0 - exp(-15.0 * delta))

	var tint := Color.WHITE
	if _dash_timer > 0.0:
		tint = Color(0.92, 0.96, 1.12, 0.90)
	elif _invuln_timer > 0.0 and int(Time.get_ticks_msec() / 60) % 2 == 0:
		tint = Color(1.0, 0.78, 0.72, 0.76)

	var target_anim: StringName = &"Idle"
	if is_aiming_hold:
		target_anim = &"Aim_Hold"
	elif _dash_timer > 0.0:
		target_anim = &"Dodge"
	elif _parry_pose_timer > 0.0 or _attack_timer > 0.0:
		target_anim = &"Strike_Parry"
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			target_anim = &"Wall_Slide"
		elif velocity.y < -APEX_VEL_THRESH:
			target_anim = &"Jump_Rise"
		elif absf(velocity.y) <= APEX_VEL_THRESH:
			target_anim = &"Jump_Apex"
		else:
			target_anim = &"Fall"
	elif absf(velocity.x) > 42.0:
		target_anim = &"Run"

	if _rig:
		_rig.play_state(target_anim)
		var local_vel := Vector2(velocity.x * float(facing), velocity.y)
		_rig.set_motion_context(local_vel, not is_on_floor(), tint)
		_rig.step_visuals(delta)
