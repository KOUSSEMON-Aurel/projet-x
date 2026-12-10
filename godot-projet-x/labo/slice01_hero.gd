class_name Slice01Hero
extends CharacterBody2D

## Héros Blueprint Blanc (Labo_Slice01) — Vraies spritesheets 2D HD fidèles à ref_hero_blueprint.jpg.
## Feeling Celeste × Hollow Knight :
##   - Course nerveuse, arrêt sec, saut variable, Coyote Time (0.11 s), Jump Buffer (0.12 s), Corner Correction (<= 8 px), Wall-Slide / Wall-Jump
##   - Esquive sèche i-frames (Shift / B / RB) avec cooldown mesuré (0.50 s)
##   - Frappe sèche + Parade / Renvoi parfait au bon timing (Clic G / X / J) avec hitstop local (0.055 s, zéro Engine.time_scale!)
##   - Saisir / Agir + Ralenti tactique au maintien <= 1.5 s (Clic D / E / LT) en pose Blueprint '[ ]'

signal hero_stepped(world_pos: Vector2)
signal hero_jumped(world_pos: Vector2)
signal hero_landed(world_pos: Vector2, impact_speed: float)
signal hero_dashed(world_pos: Vector2)
signal hero_parried(world_pos: Vector2)
signal hero_hit_enemy(world_pos: Vector2, dmg: int)
signal hero_hp_changed(hp: int, max_hp: int)
signal hero_holding_piece_changed(holding: bool)
signal hero_tactical_slowmo_changed(active: bool, aim_ratio: float)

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

const ATTACK_DURATION := 0.17
const ATTACK_COOLDOWN := 0.28
const PARRY_WINDOW := 0.16
const MAX_AIM_HOLD := 1.50
const HERO_SCALE := 0.66
const MAX_HP := 4

const HALO_TEX: Texture2D = preload("res://labo/assets/soft_halo.png")

var hp: int = MAX_HP
var facing: int = 1
var is_aiming_hold: bool = false
var aim_direction: Vector2 = Vector2.RIGHT

var audio_ref: Slice01Audio = null
var reaper_ref: Slice01CircleReaper = null
var piece_ref: Slice01WhitePiece = null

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
var _sprite: AnimatedSprite2D
var _head_halo: Sprite2D
var _aim_line: Line2D
var _aim_gauge_ring: Line2D
var _cpu_particles: CPUParticles2D
var _dash_ghost_trail: Line2D
var _dash_ghost_alpha: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 14.0
	floor_constant_speed = true
	_ensure_collision()
	_build_visuals()
	reset_hero(Vector2(-320.0, -2.0))


func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape2D") != null:
		return
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	cs.position = Vector2(0.0, -39.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 15.0
	cap.height = 78.0
	cs.shape = cap
	add_child(cs)


func _build_visuals() -> void:
	_facing_root = Node2D.new()
	_facing_root.name = "FacingRoot"
	add_child(_facing_root)

	_visual_squash = Node2D.new()
	_visual_squash.name = "VisualSquash"
	_facing_root.add_child(_visual_squash)

	_head_halo = Sprite2D.new()
	_head_halo.name = "HeadHalo"
	_head_halo.texture = HALO_TEX
	_head_halo.position = Vector2(2.0, -104.0)
	_head_halo.scale = Vector2(0.95, 0.95)
	_head_halo.modulate = Color(0.90, 0.95, 1.0, 0.28)
	_head_halo.z_index = -1
	_visual_squash.add_child(_head_halo)

	_sprite = AnimatedSprite2D.new()
	_sprite.name = "BlueprintSprite"
	_sprite.sprite_frames = _build_blueprint_sprite_frames()
	_sprite.scale = Vector2(HERO_SCALE, HERO_SCALE)
	_sprite.offset = Vector2(0.0, -96.0) # Aligne (128, 224) des frames 256x256 exactement aux pieds (0, 0)
	_visual_squash.add_child(_sprite)

	_aim_line = Line2D.new()
	_aim_line.name = "TacticalAimLine"
	_aim_line.width = 2.0
	_aim_line.default_color = Color(0.902, 0.776, 0.478, 0.85)
	_aim_line.visible = false
	_aim_line.top_level = true
	_aim_line.z_index = 5
	add_child(_aim_line)

	_aim_gauge_ring = Line2D.new()
	_aim_gauge_ring.name = "TacticalGaugeRing"
	_aim_gauge_ring.width = 2.0
	_aim_gauge_ring.default_color = Color(0.902, 0.776, 0.478, 0.78)
	_aim_gauge_ring.visible = false
	add_child(_aim_gauge_ring)

	_dash_ghost_trail = Line2D.new()
	_dash_ghost_trail.name = "DashVectorLine"
	_dash_ghost_trail.width = 3.0
	_dash_ghost_trail.default_color = Color(0.84, 0.94, 1.0, 0.0)
	_dash_ghost_trail.top_level = true
	_dash_ghost_trail.z_index = -1
	add_child(_dash_ghost_trail)

	_cpu_particles = CPUParticles2D.new()
	_cpu_particles.name = "HeroCpuParticles"
	_cpu_particles.position = Vector2(0.0, -4.0)
	_cpu_particles.emitting = false
	_cpu_particles.one_shot = true
	_cpu_particles.explosiveness = 0.90
	_cpu_particles.amount = 14
	_cpu_particles.lifetime = 0.36
	_cpu_particles.direction = Vector2(0.0, -1.0)
	_cpu_particles.spread = 85.0
	_cpu_particles.initial_velocity_min = 45.0
	_cpu_particles.initial_velocity_max = 175.0
	_cpu_particles.gravity = Vector2(0.0, 260.0)
	_cpu_particles.scale_amount_min = 2.2
	_cpu_particles.scale_amount_max = 4.5
	_cpu_particles.color = Color(0.94, 0.97, 1.0, 0.90)
	add_child(_cpu_particles)


func _build_blueprint_sprite_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")

	var specs := [
		["idle", "res://labo/assets/hero_blueprint/hero_bp_idle_strip.png", 4, 6.0, true],
		["run", "res://labo/assets/hero_blueprint/hero_bp_run_strip.png", 6, 12.0, true],
		["jump_rise", "res://labo/assets/hero_blueprint/hero_bp_jump_rise_strip.png", 2, 8.0, false],
		["fall", "res://labo/assets/hero_blueprint/hero_bp_fall_strip.png", 2, 8.0, true],
		["wall_slide", "res://labo/assets/hero_blueprint/hero_bp_wall_slide_strip.png", 1, 6.0, true],
		["hurt", "res://labo/assets/hero_blueprint/hero_bp_hurt_strip.png", 1, 8.0, false],
		["dash", "res://labo/assets/hero_blueprint/hero_bp_dash.png", 1, 10.0, false],
		["parry", "res://labo/assets/hero_blueprint/hero_bp_parry.png", 1, 10.0, false],
		["aim_hold", "res://labo/assets/hero_blueprint/hero_bp_aim.png", 1, 8.0, true],
		["attack_1", "res://labo/assets/hero_blueprint/hero_bp_attack1_strip.png", 2, 14.0, false],
		["attack_2", "res://labo/assets/hero_blueprint/hero_bp_attack2_strip.png", 2, 14.0, false],
		["attack_3", "res://labo/assets/hero_blueprint/hero_bp_attack3_strip.png", 2, 13.0, false],
		["pogo_down", "res://labo/assets/hero_blueprint/hero_bp_pogo_strip.png", 2, 14.0, false],
	]

	for spec in specs:
		var anim := StringName(spec[0])
		var tex: Texture2D = load(str(spec[1])) as Texture2D
		var cnt: int = int(spec[2])
		var fps: float = float(spec[3])
		var does_loop: bool = bool(spec[4])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, fps)
		sf.set_animation_loop(anim, does_loop)
		if tex == null:
			continue
		for i in range(cnt):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(float(i * 256), 0.0, 256.0, 256.0)
			sf.add_frame(anim, atlas)

	return sf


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
	is_aiming_hold = false
	_aim_line.visible = false
	_aim_gauge_ring.visible = false
	_visual_squash.scale = Vector2.ONE
	_play_anim(&"idle", true)
	hero_hp_changed.emit(hp, MAX_HP)
	hero_holding_piece_changed.emit(false)
	hero_tactical_slowmo_changed.emit(false, 0.0)
	reset_physics_interpolation()


func is_holding_piece() -> bool:
	return is_instance_valid(piece_ref) and piece_ref.piece_state == Slice01WhitePiece.PieceState.HELD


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
			if piece_ref.global_position.distance_to(global_position + Vector2(0.0, -40.0)) <= 135.0:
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
	_aim_line.visible = false
	_aim_gauge_ring.visible = false
	hero_tactical_slowmo_changed.emit(false, 0.0)
	if is_holding_piece():
		var origin: Vector2 = global_position + Vector2(float(facing) * 24.0, -72.0)
		facing = 1 if aim_direction.x >= 0.0 else -1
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
	_visual_squash.scale = Vector2(1.18, 0.86)
	_dash_ghost_alpha = 0.90
	_dash_ghost_trail.points = PackedVector2Array([
		global_position + Vector2(-float(facing) * 18.0, -52.0),
		global_position + Vector2(float(facing) * 42.0, -52.0),
	])
	if _cpu_particles:
		_cpu_particles.restart()
		_cpu_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("dash", -5.5, 0.96, 1.06, 0.25, "white")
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

	# Légère poussée avant lors du coup sec
	if _dash_timer <= 0.0:
		velocity.x += float(facing) * 145.0
	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 0.65

	if not is_on_floor() and (Input.is_action_pressed("move_down") or (scripted_active and velocity.y > 0.0)):
		_play_anim(&"pogo_down", true)
	else:
		match _combo_step:
			1:
				_play_anim(&"attack_1", true)
			2:
				_play_anim(&"attack_2", true)
			_:
				_play_anim(&"attack_3", true)
	if audio_ref:
		audio_ref.play_sfx("slash_%d" % _combo_step, -6.0, 0.96, 1.05, 0.18, "white")


func try_parry_incoming(proj_pos: Vector2) -> bool:
	if _parry_window_timer <= 0.0:
		return false
	var hero_center := global_position + Vector2(float(facing) * 20.0, -50.0)
	if proj_pos.distance_to(hero_center) > 125.0:
		return false
	# PARADE PARFAITE ! Cooldown d'attaque remis à 0 + hitstop local + onde dorée !
	_attack_cd_timer = 0.0
	_parry_window_timer = 0.0
	_parry_pose_timer = 0.24
	_invuln_timer = maxf(_invuln_timer, 0.28)
	_play_anim(&"parry", true)
	trigger_local_hitstop(0.055)
	_visual_squash.scale = Vector2(1.12, 0.90)
	if _cpu_particles:
		_cpu_particles.restart()
		_cpu_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("parry_clang", -2.5, 0.98, 1.03, 0.82, "gold")
	hero_parried.emit(hero_center)
	return true


func receive_enemy_hit(dmg: int, knockback: Vector2, hit_pos: Vector2) -> bool:
	if try_parry_incoming(hit_pos):
		return false
	if _invuln_timer > 0.0 or hp <= 0:
		return false
	hp = maxi(0, hp - dmg)
	_invuln_timer = 0.85
	_hurt_timer = 0.22
	velocity = knockback
	trigger_local_hitstop(0.055)
	_play_anim(&"hurt", true)
	if audio_ref:
		audio_ref.play_sfx("hit_heavy", -4.0, 0.90, 1.00, 0.60, "amber")
	hero_hp_changed.emit(hp, MAX_HP)
	return true


func _physics_process(delta: float) -> void:
	# Hitstop strictly local : fige l'acteur sans toucher Engine.time_scale !
	if _local_hitstop_timer > 0.0:
		_local_hitstop_timer = maxf(0.0, _local_hitstop_timer - delta)
		return

	# Commandes scriptées pour le contrôle technique & la vidéo de contrôle (zéro bot de fun)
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
	_update_animation_and_vfx(delta)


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

	var hero_eye: Vector2 = global_position + Vector2(0.0, -72.0)
	if scripted_active:
		aim_direction = scripted_aim_vec.normalized()
	elif (Time.get_ticks_msec() - _last_mouse_used_msec) < 2500:
		var m_world: Vector2 = get_global_mouse_position()
		var v: Vector2 = m_world - hero_eye
		aim_direction = v.normalized() if v.length_squared() > 25.0 else Vector2(float(facing), -0.15).normalized()
	else:
		var stick := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
		if stick.length_squared() > 0.08:
			aim_direction = stick.normalized()
		elif is_instance_valid(reaper_ref) and reaper_ref.is_alive():
			aim_direction = (reaper_ref.global_position - hero_eye).normalized()
		else:
			aim_direction = Vector2(float(facing), -0.1).normalized()

	facing = 1 if aim_direction.x >= 0.0 else -1
	_aim_line.visible = true
	_aim_line.points = PackedVector2Array([hero_eye, hero_eye + aim_direction * 420.0])

	_aim_gauge_ring.visible = true
	var gpts := PackedVector2Array()
	var steps: int = 24
	var filled_angle: float = (1.0 - ratio) * TAU
	for k in range(steps + 1):
		var a: float = -PI * 0.5 + (float(k) / float(steps)) * filled_angle
		gpts.append(Vector2(0.0, -72.0) + Vector2(cos(a) * 34.0, sin(a) * 34.0))
	_aim_gauge_ring.points = gpts

	if _aim_hold_timer >= MAX_AIM_HOLD:
		_release_aim_and_throw()


func _step_movement_and_celeste_feel(delta: float) -> void:
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		var impact: float = maxf(140.0, _last_vy)
		var sq: float = clampf(impact / 960.0, 0.10, 0.24)
		_visual_squash.scale = Vector2(1.0 + sq * 0.8, 1.0 - sq)
		if _cpu_particles:
			_cpu_particles.restart()
			_cpu_particles.emitting = true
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
		var target_vx: float = dir_x * MOVE_SPEED * (0.45 if is_aiming_hold else 1.0)
		var rate: float = (GROUND_ACCEL if absf(dir_x) > 0.08 else GROUND_DECEL) if on_floor_now else (AIR_ACCEL if absf(dir_x) > 0.08 else AIR_DECEL)
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Saut & Wall-Jump (Coyote + Buffer)
	if _jump_buf_timer > 0.0:
		if _coyote_timer > 0.0:
			_jump_buf_timer = 0.0
			_coyote_timer = 0.0
			floor_snap_length = 0.0
			velocity.y = JUMP_VELOCITY
			_visual_squash.scale = Vector2(0.84, 1.22)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
			hero_jumped.emit(global_position)
		elif _wall_coyote_timer > 0.0 and absf(_last_wall_normal_x) > 0.5:
			_jump_buf_timer = 0.0
			_wall_coyote_timer = 0.0
			facing = 1 if _last_wall_normal_x > 0.0 else -1
			velocity = Vector2(_last_wall_normal_x * WALL_JUMP_VEL.x, WALL_JUMP_VEL.y)
			_visual_squash.scale = Vector2(0.84, 1.20)
			if _cpu_particles:
				_cpu_particles.restart()
				_cpu_particles.emitting = true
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

	# Corner Correction (<= 8 px) quand le sommet du héros frôle le coin d'une dalle en saut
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
			hero_stepped.emit(global_position)
	else:
		_step_timer = 0.08


func _check_melee_hit_reaper() -> void:
	if _attack_timer <= 0.0 or _hit_done_this_swing or not is_instance_valid(reaper_ref) or not reaper_ref.is_alive():
		return
	var strike_origin: Vector2 = global_position + Vector2(float(facing) * 44.0, -60.0)
	if strike_origin.distance_to(reaper_ref.global_position) <= 108.0:
		_hit_done_this_swing = true
		var dmg: int = 22 if _combo_step == 3 else 18
		trigger_local_hitstop(0.055)
		reaper_ref.take_melee_hit(dmg, Vector2(float(facing), -0.25).normalized(), strike_origin)
		if not is_on_floor() and _sprite.animation == &"pogo_down":
			velocity.y = -520.0
			if audio_ref:
				audio_ref.play_sfx("pogo", -4.0, 0.96, 1.04, 0.35, "white")
		hero_hit_enemy.emit(reaper_ref.global_position, dmg)


func _update_piece_prompt() -> void:
	if not is_instance_valid(piece_ref):
		return
	var can_grab: bool = piece_ref.is_pickupable() and piece_ref.global_position.distance_to(global_position + Vector2(0.0, -40.0)) <= 135.0
	piece_ref.set_grab_prompt_visible(can_grab)


func _update_animation_and_vfx(delta: float) -> void:
	_facing_root.scale.x = float(facing)
	_visual_squash.scale = _visual_squash.scale.lerp(Vector2.ONE, 1.0 - exp(-15.0 * delta))

	if _dash_ghost_alpha > 0.01:
		_dash_ghost_alpha = maxf(0.0, _dash_ghost_alpha - delta * 6.5)
		_dash_ghost_trail.default_color = Color(0.84, 0.94, 1.0, _dash_ghost_alpha)
	else:
		_dash_ghost_trail.default_color = Color(0.84, 0.94, 1.0, 0.0)

	# Lueur cyan d'esquive / visée Blueprint / invulnérabilité lisible
	if _dash_timer > 0.0:
		_sprite.modulate = Color(0.82, 0.96, 1.15, 0.88)
	elif _invuln_timer > 0.0 and int(Time.get_ticks_msec() / 60) % 2 == 0:
		_sprite.modulate = Color(1.0, 0.85, 0.85, 0.75)
	elif is_aiming_hold:
		_sprite.modulate = Color(1.16, 1.20, 1.28, 1.0)
	else:
		_sprite.modulate = Color.WHITE

	if _hurt_timer > 0.0:
		_play_anim(&"hurt")
	elif _parry_pose_timer > 0.0:
		_play_anim(&"parry")
	elif is_aiming_hold:
		_play_anim(&"aim_hold")
	elif _dash_timer > 0.0:
		_play_anim(&"dash")
	elif _attack_timer > 0.0:
		pass # Animation d'attaque lancée dans _try_attack_or_parry()
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			_play_anim(&"wall_slide")
		elif velocity.y < -25.0:
			_play_anim(&"jump_rise")
		else:
			_play_anim(&"fall")
	elif absf(velocity.x) > 42.0:
		_play_anim(&"run")
	else:
		_play_anim(&"idle")


func _play_anim(anim: StringName, force_restart: bool = false) -> void:
	if not is_instance_valid(_sprite) or not _sprite.sprite_frames.has_animation(anim):
		return
	if force_restart or _sprite.animation != anim:
		_sprite.play(anim)
