class_name HeroController
extends CharacterBody2D

## Héros « L'Inconnu » (V1.2c · 100 % Piste B 2D + Touche A particules/rubans Godot + dual 2B/2C prêt).
## Zéro _draw(), zéro pantin Skeleton2D raide, zéro cape/épée, zéro contour blanc artificiel 1.5 px.
## Game feel V1.2 verrouillé :
##   - Input buffering temps réel wall-clock (120 ms) dans _unhandled_input() -> zéro touche mangée pendant hitstop !
##   - Courbes surfables : floor_snap_length = 18.0 au sol, 100 % vitesse en montée, +185 px/s en descente conservé en saut !
##   - Micro-lunge mêlée (+160 px/s) + squash dédié sur VisualSquash (jamais sur le nœud de flip).
##   - Anti-spam : max 1 Construction '=' active simultanément ; Impulsion 3C à 2 charges en combat actif (infinie hors combat).
##   - VFX strictement séparés (Slash intégré multi-frames, ParryGuard annulé sur attaque, Epure2C derrière à z=-1 / alpha 0.55).

signal hp_changed(current: int, maximum: int)
signal hero_died()
signal property_absorbed(prop: PropertySystem.PropertyType)
signal equality_constructed()
signal resonance_healed()
signal hero_form_changed(form: HeroForm)

enum HeroForm {
	INK_2B_PURE,
	RESOLVED_2C,
}

const IMPULSE_WAVE_SCENE: PackedScene = preload("res://entities/vfx/ImpulseWave.tscn")
const CONSTRUCT_EQ_SCENE: PackedScene = preload("res://entities/vfx/ConstructionEquality.tscn")

const INPUT_BUFFER_USEC: int = 120000 # 120 ms wall-clock !
const BUFFERED_ACTIONS: Array[String] = ["jump", "dash", "attack", "parry", "impulse", "construct"]

@export var move_speed: float = 368.0
@export var ground_accel: float = 3400.0
@export var ground_decel: float = 3800.0
@export var air_accel: float = 2400.0
@export var air_decel: float = 1400.0
@export var gravity_up: float = 1380.0
@export var gravity_down: float = 1760.0
@export var apex_threshold: float = 95.0
@export var apex_gravity_mult: float = 0.56
@export var jump_velocity: float = -625.0
@export var pogo_velocity: float = -565.0
@export var wall_slide_speed: float = 140.0
@export var wall_jump_velocity: Vector2 = Vector2(430.0, -595.0)
@export var dash_speed: float = 750.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.34
@export var max_hp: int = 5
## Spritesheet 2B pure (forme de base Jalon 1 : encre noire fluide, losange blanc creux, mains nues)
@export var frames_2b_pure: SpriteFrames = null
## Slot dédié à la transformation 2C « État Résolu » (ref_hero_2c_resolved.jpg, débloquée post-Algèbre / Jalon 2)
@export var frames_2c_resolved: SpriteFrames = null

var hp: int = 5
const HEAL_CHANNEL_DURATION: float = 0.75
var _heal_channel_timer: float = 0.0
var facing: int = 1
var current_form: HeroForm = HeroForm.INK_2B_PURE
var property_system: PropertySystem = PropertySystem.new()
var juice: ArenaJuice

# Timers de game feel
var _coyote_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: float = 1.0
var _ghost_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_timer: float = 0.0
var _was_on_floor: bool = false
var _jump_snap_suppress: int = 0
var _curve_boost_air_timer: float = 0.0
var _last_curve_boost_vx: float = 0.0

# Tampon d'inputs wall-clock (insensible à Engine.time_scale = 0.03 pendant les hitstops !)
var _input_buf_usec: Dictionary = {}

# Combat 4 verbes
var _attack_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _combo_index: int = 0
var _combo_reset_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.RIGHT
var _hit_this_swing: Array[int] = []
var _pogo_bounced_this_swing: bool = false
var _current_attack_anim: String = "attack_1"

var _parry_timer: float = 0.0
var _parry_cd_timer: float = 0.0
var _parry_succeeded: bool = false
var _impulse_cd_timer: float = 0.0
var _epure_timer: float = 0.0
var _tether_timer: float = 0.0
var _tether_duration: float = 0.36
var _tether_from_world: Vector2 = Vector2.ZERO
var first_absorption_slow: bool = true

@onready var rig_root: Node2D = $RigRoot
@onready var visual_squash: Node2D = $RigRoot/VisualSquash
@onready var anim_sprite: AnimatedSprite2D = $RigRoot/VisualSquash/HeroSprite
@onready var core_glow: Sprite2D = $RigRoot/VisualSquash/CoreGlow
@onready var core_symbol_label: Label = $RigRoot/VisualSquash/CoreSymbol
@onready var slash_up_sprite: Sprite2D = $RigRoot/SlashUpSmear
@onready var attack_area: Area2D = $RigRoot/AttackArea
@onready var epure_sprite: Sprite2D = $Epure2C
@onready var parry_sprite: Sprite2D = $ParryGuard3A
@onready var tether_line: Line2D = $AbsorptionTether
@onready var heal_halo: Sprite2D = get_node_or_null("RigRoot/VisualSquash/HealHalo") as Sprite2D
@onready var ink_particles: GPUParticles2D = get_node_or_null("InkWispsParticles") as GPUParticles2D
@onready var ink_ribbon_upper: Line2D = get_node_or_null("InkRibbonUpper") as Line2D
@onready var ink_ribbon_lower: Line2D = get_node_or_null("InkRibbonLower") as Line2D

# Points monde des 2 rubans calligraphiques d'encre vivante (Touche A · réactifs à la vélocité)
var _ribbon_upper_pts: Array[Vector2] = []
var _ribbon_lower_pts: Array[Vector2] = []
var _ink_vfx_time: float = 0.0
var _ink_motion_blend: float = 0.0


func _ready() -> void:
	add_to_group("hero")
	hp = max_hp
	floor_snap_length = 18.0
	floor_constant_speed = true
	if slash_up_sprite:
		slash_up_sprite.visible = false
	if epure_sprite:
		epure_sprite.visible = false
	if parry_sprite:
		parry_sprite.visible = false
	if tether_line:
		tether_line.visible = false
	if heal_halo:
		heal_halo.visible = false
	if attack_area:
		attack_area.monitoring = false
	if anim_sprite:
		if frames_2b_pure == null:
			frames_2b_pure = anim_sprite.sprite_frames
		anim_sprite.sprite_frames = frames_2b_pure
	current_form = HeroForm.INK_2B_PURE
	property_system.property_changed.connect(_on_property_changed)
	_on_property_changed(property_system.held_property)
	_play_anim("idle", true)
	reset_ink_ribbons()


func set_hero_form(target_form: HeroForm) -> bool:
	## Bascule proprement entre la forme 2B pure et la forme 2C « État Résolu » sans perdre l'animation ni le pivot (128, 224).
	var target_frames: SpriteFrames = frames_2b_pure if target_form == HeroForm.INK_2B_PURE else frames_2c_resolved
	if target_frames == null or anim_sprite == null:
		return false
	var cur_anim: StringName = anim_sprite.animation
	var cur_frame: int = anim_sprite.frame
	var cur_prog: float = anim_sprite.frame_progress
	anim_sprite.sprite_frames = target_frames
	current_form = target_form
	if target_frames.has_animation(cur_anim):
		anim_sprite.play(cur_anim)
		anim_sprite.set_frame_and_progress(mini(cur_frame, maxi(0, target_frames.get_frame_count(cur_anim) - 1)), cur_prog)
	else:
		anim_sprite.play(&"idle")
	hero_form_changed.emit(current_form)
	return true


func _exit_tree() -> void:
	if property_system and property_system.property_changed.is_connected(_on_property_changed):
		property_system.property_changed.disconnect(_on_property_changed)
	property_system = null


func _unhandled_input(event: InputEvent) -> void:
	for action in BUFFERED_ACTIONS:
		if event.is_action_pressed(action, false):
			buffer_input_action(action)


func buffer_input_action(action: String) -> void:
	_input_buf_usec[action] = Time.get_ticks_usec()


func _poll_direct_just_pressed() -> void:
	# Compatibilité totale avec Input.action_press() simulé par les bots/tests
	for action in BUFFERED_ACTIONS:
		if Input.is_action_just_pressed(action):
			buffer_input_action(action)


func _has_buffered(action: String) -> bool:
	if not _input_buf_usec.has(action):
		return false
	var age_usec: int = Time.get_ticks_usec() - int(_input_buf_usec[action])
	if age_usec > INPUT_BUFFER_USEC:
		_input_buf_usec.erase(action)
		return false
	return true


func _consume_buffered(action: String) -> bool:
	if _has_buffered(action):
		_input_buf_usec.erase(action)
		return true
	return false


func reset_hero(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = max_hp
	_invuln_timer = 0.0
	_hurt_timer = 0.0
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	_input_buf_usec.clear()
	property_system.reset()
	hp_changed.emit(hp, max_hp)
	_play_anim("idle", true)
	reset_ink_ribbons()


func place_in_room(spawn_pos: Vector2, face_dir: int = 0) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	_hurt_timer = 0.0
	_epure_timer = 0.0
	_tether_timer = 0.0
	_curve_boost_air_timer = 0.0
	_input_buf_usec.clear()
	if slash_up_sprite:
		slash_up_sprite.visible = false
	if attack_area:
		attack_area.monitoring = false
	if parry_sprite:
		parry_sprite.visible = false
	if epure_sprite:
		epure_sprite.visible = false
	if tether_line:
		tether_line.visible = false
	if heal_halo:
		heal_halo.visible = false
	if face_dir != 0:
		facing = 1 if face_dir > 0 else -1
		if rig_root:
			rig_root.scale.x = float(facing)
	if visual_squash:
		visual_squash.scale = Vector2.ONE
	_play_anim("idle", true)
	reset_ink_ribbons()


func heal_full() -> void:
	hp = max_hp
	property_system.refill_impulse_charges()
	hp_changed.emit(hp, max_hp)


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + maxi(0, amount))
	hp_changed.emit(hp, max_hp)


func set_camera_limits(room_size: Vector2, margin_left: int = 0, margin_right: int = 0) -> void:
	var cam: Camera2D = get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	cam.limit_left = margin_left
	cam.limit_top = 0
	cam.limit_right = int(room_size.x) - margin_right
	cam.limit_bottom = int(room_size.y)
	cam.reset_smoothing()


func _physics_process(delta: float) -> void:
	_poll_direct_just_pressed()
	_tick_timers(delta)
	_process_risky_heal_channel(delta)
	_handle_combat_inputs()
	_handle_movement(delta)

	# Snap généreux sur les courbes surfables (18 px) sauf la frame exacte de saut !
	if _jump_snap_suppress > 0:
		floor_snap_length = 0.0
		_jump_snap_suppress -= 1
	else:
		floor_snap_length = 18.0

	move_and_slide()
	_handle_landing_and_wall_feedback()
	_check_attack_hits()
	_update_visual_animation(delta)
	update_ink_vfx_touche_a(delta)
	if juice:
		juice.update_hero_tracking(global_position, float(facing), delta)


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_parry_cd_timer = maxf(0.0, _parry_cd_timer - delta)
	_impulse_cd_timer = maxf(0.0, _impulse_cd_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	_curve_boost_air_timer = maxf(0.0, _curve_boost_air_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_index = 0

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_area.monitoring = false
			if slash_up_sprite:
				slash_up_sprite.visible = false

	if _parry_timer > 0.0:
		_parry_timer -= delta
		parry_sprite.visible = true
		parry_sprite.rotation += delta * 4.5
		var p_ratio: float = clampf(_parry_timer / 0.24, 0.0, 1.0)
		parry_sprite.modulate.a = p_ratio * 0.88
		if _parry_timer <= 0.0:
			parry_sprite.visible = false

	if _epure_timer > 0.0:
		_epure_timer -= delta
		epure_sprite.visible = true
		epure_sprite.rotation += delta * 1.6
		# V1.2c : Épure 2C discrète en arrière-plan (z=-1, opacité max 0.42) uniquement si propriété chargée
		var e_ratio: float = clampf(_epure_timer / 0.28, 0.0, 1.0)
		epure_sprite.scale = Vector2.ONE * lerpf(0.68, 0.46, e_ratio)
		epure_sprite.modulate.a = e_ratio * 0.42
		if _epure_timer <= 0.0:
			epure_sprite.visible = false

	if _tether_timer > 0.0:
		_tether_timer -= delta
		tether_line.visible = true
		tether_line.clear_points()
		tether_line.add_point(to_local(_tether_from_world))
		tether_line.add_point(Vector2(0.0, -54.0))
		tether_line.modulate.a = clampf(_tether_timer / maxf(0.1, _tether_duration), 0.0, 1.0)
		if _tether_timer <= 0.0:
			tether_line.visible = false


func _handle_movement(delta: float) -> void:
	var input_x: float = Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.1 and _dash_timer <= 0.0 and _hurt_timer <= 0.0:
		facing = 1 if input_x > 0.0 else -1
		rig_root.scale.x = float(facing)

	if is_on_floor():
		_coyote_timer = 0.11
	if is_on_wall_only():
		var wn: Vector2 = get_wall_normal()
		if absf(wn.x) > 0.5 and not _is_touching_no_wall_jump():
			_wall_coyote_timer = 0.13
			_last_wall_normal_x = signf(wn.x)

	# Dash (i-frames + ghost afterimages, consommé depuis tampon wall-clock !)
	if _has_buffered("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0:
		_consume_buffered("dash")
		_dash_dir = float(facing) if absf(input_x) < 0.1 else signf(input_x)
		facing = 1 if _dash_dir > 0.0 else -1
		rig_root.scale.x = float(facing)
		_dash_timer = dash_duration
		_dash_cd_timer = dash_cooldown
		_invuln_timer = maxf(_invuln_timer, dash_duration + 0.05)
		_ghost_timer = 0.0
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_trigger_epure_2c_if_charged()
		if juice:
			juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -28.0), "ink", Vector2(-_dash_dir, -0.2), 10)
			if juice.audio:
				juice.audio.play_dash()

	if _dash_timer > 0.0:
		_heal_channel_timer = 0.0
		_dash_timer -= delta
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_spawn_dash_ghost()
		return

	# Saut normal ou Wall-Jump (consommé depuis tampon wall-clock 120 ms !)
	if _has_buffered("jump"):
		_heal_channel_timer = 0.0
		if _coyote_timer > 0.0:
			_consume_buffered("jump")
			_jump_snap_suppress = 2
			velocity.y = jump_velocity
			# Conserve l'élan horizontal de descente de courbe si le joueur saute en sortie de pente !
			if absf(_last_curve_boost_vx) > move_speed:
				velocity.x = _last_curve_boost_vx
				_curve_boost_air_timer = 0.45
			_coyote_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 8)
				juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -14.0), "ink", Vector2(-facing, -0.5), 6)
		elif _wall_coyote_timer > 0.0:
			_consume_buffered("jump")
			_jump_snap_suppress = 2
			velocity = Vector2(_last_wall_normal_x * wall_jump_velocity.x, wall_jump_velocity.y)
			facing = 1 if _last_wall_normal_x > 0.0 else -1
			rig_root.scale.x = float(facing)
			_wall_coyote_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(-_last_wall_normal_x * 14.0, -22.0), "chalk", Vector2(_last_wall_normal_x, -0.6), 9)

	# Saut variable au relâchement de la touche
	if Input.is_action_just_released("jump") and velocity.y < -180.0:
		velocity.y *= 0.52

	# Accélération horizontale & Courbes surfables V1.2 (ZÉRO freinage en montée, boost +185 px/s en descente !)
	if _hurt_timer <= 0.0 and _heal_channel_timer <= 0.0:
		var target_vx: float = input_x * move_speed
		var on_curve: bool = _is_standing_on_surfable_curve()
		if on_curve and absf(input_x) > 0.05:
			var fn: Vector2 = get_floor_normal()
			var slope_dir_x: float = signf(fn.x) # direction de la descente (normale pointe vers le haut-descente)
			var is_downhill: bool = (absf(fn.x) > 0.05) and (signf(input_x) == slope_dir_x)
			var is_uphill: bool = (absf(fn.x) > 0.05) and (signf(input_x) == -slope_dir_x)
			if is_downhill:
				target_vx = input_x * (move_speed + 185.0)
				_last_curve_boost_vx = target_vx
				if randf() < 0.40 and juice:
					juice.spawn_particles(get_parent(), global_position, "chalk", Vector2(-slope_dir_x, -0.4), 2)
			elif is_uphill:
				# Compense la projection de pente (en Godot 2D, fn.y < 0 !) pour garantir >= 100 % de move_speed en montée !
				var cos_slope: float = maxf(0.72, -fn.y)
				target_vx = input_x * (move_speed / cos_slope)
				_last_curve_boost_vx = 0.0
			else:
				_last_curve_boost_vx = 0.0
		elif is_on_floor():
			_last_curve_boost_vx = 0.0

		# En l'air après un saut en descente de courbe, préserve l'élan horizontal tant que le joueur va dans le même sens
		if not is_on_floor() and _curve_boost_air_timer > 0.0 and signf(input_x) == signf(_last_curve_boost_vx) and absf(velocity.x) > move_speed:
			target_vx = velocity.x

		var rate: float
		if is_on_floor():
			rate = ground_accel if absf(input_x) > 0.05 else ground_decel
		else:
			rate = air_accel if absf(input_x) > 0.05 else air_decel
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Gravité avec apex hang-time + wall-slide contrôlé
	if not is_on_floor():
		var g: float = gravity_up if velocity.y < 0.0 else gravity_down
		if absf(velocity.y) < apex_threshold:
			g *= apex_gravity_mult
		velocity.y = minf(velocity.y + g * delta, 980.0)
		if is_on_wall_only() and velocity.y > wall_slide_speed and absf(input_x) > 0.1 and not _is_touching_no_wall_jump():
			velocity.y = wall_slide_speed


func _is_touching_no_wall_jump() -> bool:
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group("no_wall_jump"):
			return true
	return false


func _is_standing_on_surfable_curve() -> bool:
	if not is_on_floor():
		return false
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group("surfable_curve"):
			return true
	return absf(get_floor_normal().x) > 0.05


func _handle_landing_and_wall_feedback() -> void:
	if is_on_floor() and not _was_on_floor:
		if juice:
			juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 7)
			juice.pulse_impact_grid(global_position, 0.35)
		# Squash appliqué uniquement sur VisualSquash (JAMAIS sur RigRoot qui contrôle le flip facing !)
		if visual_squash:
			var tw := visual_squash.create_tween()
			tw.tween_property(visual_squash, "scale", Vector2(1.14, 0.86), 0.05)
			tw.tween_property(visual_squash, "scale", Vector2.ONE, 0.10)
	_was_on_floor = is_on_floor()


# --- 4 VERBES DE COMBAT (0 ms de latence + tampon anti-hitstop) ---

func _handle_combat_inputs() -> void:
	if _hurt_timer > 0.0:
		return

	if _has_buffered("attack") and _attack_cd_timer <= 0.0:
		_consume_buffered("attack")
		_start_attack()

	if _has_buffered("parry") and _parry_cd_timer <= 0.0 and _parry_timer <= 0.0:
		_consume_buffered("parry")
		_start_parry()

	if _has_buffered("impulse"):
		_consume_buffered("impulse")
		_fire_impulse()

	if _has_buffered("construct"):
		_consume_buffered("construct")
		_trigger_construction()


func _is_in_active_combat() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			return true
	return false


func _start_attack() -> void:
	# V1.2 Séparation VFX : attaquer efface immédiatement ParryGuard3A (zéro gribouillis superposé !)
	if _parry_timer > 0.0:
		_parry_timer = 0.0
		if parry_sprite:
			parry_sprite.visible = false

	var aim_y: float = Input.get_axis("move_up", "move_down")
	var is_pogo: bool = not is_on_floor() and aim_y > 0.35
	var is_up: bool = aim_y < -0.35

	_hit_this_swing.clear()
	_heal_channel_timer = 0.0
	_pogo_bounced_this_swing = false
	_attack_timer = 0.22
	_attack_cd_timer = 0.23
	_combo_reset_timer = 0.56
	if slash_up_sprite:
		slash_up_sprite.visible = false

	if is_pogo:
		_attack_dir = Vector2.DOWN
		attack_area.position = Vector2(0.0, 22.0)
		_current_attack_anim = "pogo_down"
		_play_anim("pogo_down", true)
	elif is_up:
		_attack_dir = Vector2.UP
		attack_area.position = Vector2(6.0, -80.0)
		_current_attack_anim = "attack_2"
		_play_anim("attack_2", true)
		# V1.2c : revers ascendant natif du strip attack_2 porte l'impact (zéro SlashUpSmear doublon)
	else:
		_attack_dir = Vector2(float(facing), 0.0)
		attack_area.position = Vector2(54.0, -32.0)
		# Micro-lunge vers l'avant (+160 px/s) donnant du vrai poids à chaque coup d'épée !
		if _dash_timer <= 0.0:
			velocity.x = float(facing) * maxf(absf(velocity.x), move_speed * 0.65) + float(facing) * 160.0
		match _combo_index:
			0:
				_current_attack_anim = "attack_1"
				_play_anim("attack_1", true)
			1:
				_current_attack_anim = "attack_2"
				_play_anim("attack_2", true)
			_:
				_current_attack_anim = "attack_3"
				_attack_timer = 0.28
				_play_anim("attack_3", true)
		_combo_index = (_combo_index + 1) % 3

	attack_area.monitoring = true
	_trigger_epure_2c_if_charged()
	if juice and juice.audio:
		juice.audio.play_slash(_combo_index)


func _check_attack_hits() -> void:
	if not attack_area.monitoring:
		return
	var is_heavy: bool = _current_attack_anim == "attack_3" and _attack_dir.y == 0.0
	var dmg: int = 18 if is_heavy else 12
	var targets: Array[Node] = []
	for b in attack_area.get_overlapping_bodies():
		targets.append(b)
	for a in attack_area.get_overlapping_areas():
		targets.append(a)

	for t in targets:
		if not is_instance_valid(t) or t == self:
			continue
		# Déduplication stricte : un seul coup mêlée ne peut JAMAIS frapper plusieurs Area2D du même Boss !
		var tid: int = t.get_instance_id()
		if t is BossPartProxy and is_instance_valid((t as BossPartProxy).boss):
			tid = (t as BossPartProxy).boss.get_instance_id()
		if tid in _hit_this_swing:
			continue

		var can_pogo: bool = t.is_in_group("pogo_targets") or t.is_in_group("enemies") or t.has_method("take_hero_hit")
		if _attack_dir == Vector2.DOWN and can_pogo and not _pogo_bounced_this_swing:
			_pogo_bounced_this_swing = true
			_jump_snap_suppress = 2
			velocity.y = pogo_velocity
			_dash_cd_timer = 0.0
			if t.has_method("on_pogo_hit"):
				t.call("on_pogo_hit")
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(0.0, 14.0), "chalk", Vector2.DOWN, 10)
				if juice.audio:
					juice.audio.play_pogo()

		if t.has_method("take_hero_hit"):
			_hit_this_swing.append(tid)
			t.call("take_hero_hit", dmg, _attack_dir, self)
			property_system.add_resonance(14.0 if not is_heavy else 20.0)
			property_system.on_melee_hit_recharges_impulse()
			if _attack_dir.y == 0.0:
				velocity.x -= _attack_dir.x * 110.0
			if juice:
				juice.trigger_hitstop(0.055 if is_heavy else 0.036)
				juice.add_camera_shake(0.32 if is_heavy else 0.18, _attack_dir)
				juice.pulse_impact_grid(global_position + _attack_dir * 42.0, 0.72)
				if juice.audio:
					juice.audio.play_hit(is_heavy)
			for c in get_tree().get_nodes_in_group("constructs"):
				if is_instance_valid(c) and c.has_method("propagate_shared_damage") and t is Node2D:
					c.call("propagate_shared_damage", t, dmg)


func _start_parry() -> void:
	_parry_timer = 0.24
	_parry_cd_timer = 0.36
	_parry_succeeded = false
	parry_sprite.visible = true
	parry_sprite.scale = Vector2(0.36, 0.36)
	_play_anim("parry", true)
	for node in get_tree().get_nodes_in_group("parryable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		if (node as Node2D).global_position.distance_to(global_position + Vector2(0.0, -32.0)) <= 135.0:
			_complete_parry_absorb(node)
			break


func is_parry_active() -> bool:
	return _parry_timer > 0.0


func _complete_parry_absorb(source_node: Node) -> void:
	if _parry_succeeded:
		return
	_parry_succeeded = true
	_invuln_timer = maxf(_invuln_timer, 0.45)

	var prop := PropertySystem.PropertyType.NEGATE
	if source_node.has_method("get_absorbable_property"):
		prop = source_node.call("get_absorbable_property")
	property_system.absorb_property(prop, 35.0)

	if source_node is Node2D:
		_tether_from_world = (source_node as Node2D).global_position
		_tether_duration = 0.56 if first_absorption_slow else 0.36
		_tether_timer = _tether_duration
		first_absorption_slow = false
	if source_node.has_method("on_parried"):
		source_node.call("on_parried", self)

	property_absorbed.emit(prop)
	_trigger_epure_2c_if_charged()
	if juice:
		juice.trigger_hitstop(0.085, visual_squash)
		juice.add_camera_shake(0.48, Vector2(float(facing), -0.2))
		juice.trigger_shockwave(global_position + Vector2(0.0, -32.0), 0.38, 0.048, 0.30, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -32.0), "gold", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_parry_absorb()


func _fire_impulse() -> bool:
	if _impulse_cd_timer > 0.0:
		return false
	var in_combat: bool = _is_in_active_combat()
	if not property_system.spend_impulse_charge(in_combat):
		return false
	var prop: PropertySystem.PropertyType = property_system.held_property
	_impulse_cd_timer = 0.35
	var wave: ImpulseWave = IMPULSE_WAVE_SCENE.instantiate() as ImpulseWave
	get_parent().add_child(wave)
	var aim := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if aim.length_squared() < 0.05:
		aim = Vector2(float(facing), 0.0)
	wave.global_position = global_position + Vector2(float(facing) * 30.0, -34.0)
	wave.launch(prop, aim, juice, self)

	_epure_timer = 0.28
	epure_sprite.visible = true
	if juice:
		juice.trigger_hitstop(0.050)
		juice.add_camera_shake(0.26, -aim)
		juice.spawn_particles(get_parent(), wave.global_position, "gold", aim, 12)
		if juice.audio:
			juice.audio.play_impulse_invert()
	return true


func _trigger_construction() -> bool:
	if not property_system.spend_construct():
		return false
	# V1.2 Anti-Empilement : dissout toute Construction '=' précédente -> STRICTEMENT 1 active à la fois !
	for old_c in get_tree().get_nodes_in_group("constructs"):
		if is_instance_valid(old_c):
			old_c.remove_from_group("constructs")
			old_c.queue_free()

	var eq: ConstructionEquality = CONSTRUCT_EQ_SCENE.instantiate() as ConstructionEquality
	eq.juice = juice
	get_parent().add_child(eq)
	eq.global_position = global_position + Vector2(float(facing) * 92.0, -18.0)
	_epure_timer = 0.28
	epure_sprite.visible = true
	equality_constructed.emit()
	if juice:
		juice.add_camera_shake(0.32, Vector2.DOWN)
		juice.trigger_shockwave(eq.global_position, 0.34, 0.04, 0.28, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), eq.global_position, "gold", Vector2.UP, 14)
		if juice.audio:
			juice.audio.play_construct_equals()
	return true


func grant_resonance(amount: float) -> void:
	property_system.add_resonance(amount)


func receive_enemy_hit(damage: int, knockback: Vector2, source_node: Node = null) -> bool:
	if is_parry_active() and is_instance_valid(source_node):
		_complete_parry_absorb(source_node)
		return true
	if _invuln_timer > 0.0:
		return false

	hp = maxi(0, hp - damage)
	_heal_channel_timer = 0.0
	if heal_halo:
		heal_halo.visible = false
	_invuln_timer = 0.85
	_hurt_timer = 0.22
	velocity = knockback
	_play_anim("hurt", true)
	hp_changed.emit(hp, max_hp)

	if juice:
		juice.flash_node(anim_sprite, DomainRegistry.COLOR_CHALK, 0.075)
		juice.trigger_hitstop(0.055, visual_squash)
		juice.add_camera_shake(0.55, knockback)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -32.0), "ink", knockback, 14)
		if juice.audio:
			juice.audio.play_hit(true)

	if hp <= 0:
		hero_died.emit()
	return false


func _process_risky_heal_channel(delta: float) -> void:
	var wants_heal: bool = Input.is_action_pressed("heal_focus") or (Input.is_action_pressed("parry") and _parry_timer <= 0.0 and _parry_cd_timer <= 0.0)
	if is_on_floor() and _hurt_timer <= 0.0 and _attack_timer <= 0.0 and _dash_timer <= 0.0 and hp < max_hp and property_system.can_heal() and wants_heal:
		_heal_channel_timer += delta
		velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
		if heal_halo:
			var p: float = clampf(_heal_channel_timer / HEAL_CHANNEL_DURATION, 0.0, 1.0)
			heal_halo.visible = true
			heal_halo.scale = Vector2.ONE * lerpf(0.30, 0.88, p)
			heal_halo.modulate = Color(0.95, 0.90, 0.72, lerpf(0.25, 0.72, p))
		if _heal_channel_timer >= HEAL_CHANNEL_DURATION:
			_heal_channel_timer = 0.0
			if heal_halo:
				heal_halo.visible = false
			if property_system.spend_heal():
				heal(PropertySystem.HEAL_AMOUNT)
				resonance_healed.emit()
				if juice:
					juice.trigger_shockwave(global_position + Vector2(0.0, -44.0), 0.34, 0.042, 0.30, DomainRegistry.COLOR_GOLD)
					juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -40.0), "gold", Vector2.UP, 16)
					if juice.audio:
						juice.audio.play_heal_resonance()
	else:
		_heal_channel_timer = 0.0
		if heal_halo:
			heal_halo.visible = false


func _trigger_epure_2c_if_charged() -> void:
	if property_system.has_property():
		_epure_timer = 0.28
		epure_sprite.visible = true


func _on_property_changed(new_prop: PropertySystem.PropertyType) -> void:
	if new_prop == PropertySystem.PropertyType.NONE:
		if core_glow:
			core_glow.modulate = Color(0.86, 0.92, 1.0, 0.26)
		if core_symbol_label:
			core_symbol_label.text = ""
	else:
		if core_glow:
			core_glow.modulate = Color(0.90, 0.78, 0.50, 0.44)
		if core_symbol_label:
			core_symbol_label.text = PropertySystem.property_symbol(new_prop)


func _spawn_dash_ghost() -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	var tex: Texture2D = anim_sprite.sprite_frames.get_frame_texture(anim_sprite.animation, anim_sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.global_position = anim_sprite.global_position
	ghost.scale = Vector2(float(facing) * anim_sprite.scale.x, anim_sprite.scale.y)
	ghost.modulate = Color(0.92, 0.95, 1.0, 0.42) if not property_system.has_property() else Color(0.92, 0.80, 0.52, 0.48)
	ghost.z_index = 4
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(ghost.queue_free)


func _update_visual_animation(_delta: float) -> void:
	if _invuln_timer > 0.0 and _dash_timer <= 0.0:
		rig_root.modulate.a = 0.55 if (int(Time.get_ticks_msec() / 55) % 2 == 0) else 1.0
	else:
		rig_root.modulate.a = 1.0

	if _hurt_timer > 0.0 or _attack_timer > 0.0 or _parry_timer > 0.0:
		if rig_root:
			rig_root.scale.x = float(facing)
		return
	if _dash_timer > 0.0:
		if rig_root:
			rig_root.scale.x = float(facing)
		_play_anim("dash")
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			# Main gauche tendue dans la spritesheet : si mur à droite (wn.x < 0), flip -1 pour poser la main contre le mur !
			var wn_x: float = get_wall_normal().x
			if rig_root and absf(wn_x) > 0.5:
				rig_root.scale.x = signf(wn_x)
			_play_anim("wall_slide")
		elif velocity.y < 0.0:
			if rig_root:
				rig_root.scale.x = float(facing)
			_play_anim("jump_rise")
		else:
			if rig_root:
				rig_root.scale.x = float(facing)
			_play_anim("fall")
	elif absf(velocity.x) > 35.0:
		if rig_root:
			rig_root.scale.x = float(facing)
		_play_anim("run")
	else:
		if rig_root:
			rig_root.scale.x = float(facing)
		_play_anim("idle")


func reset_ink_ribbons() -> void:
	_ink_motion_blend = 0.0
	var sc: float = absf(global_scale.x) if absf(global_scale.x) > 0.01 else 1.0
	var a_up: Vector2 = global_position + Vector2(-float(facing) * 6.0 * sc, -60.0 * sc)
	var a_lo: Vector2 = global_position + Vector2(-float(facing) * 8.0 * sc, -42.0 * sc)
	_ribbon_upper_pts.clear()
	_ribbon_lower_pts.clear()
	for i in range(8):
		_ribbon_upper_pts.append(a_up + Vector2(-float(facing) * float(i) * 2.0 * sc, -float(i) * 0.35 * sc))
	for i in range(7):
		_ribbon_lower_pts.append(a_lo + Vector2(-float(facing) * float(i) * 1.7 * sc, -float(i) * 0.15 * sc))
	if ink_ribbon_upper:
		ink_ribbon_upper.points = PackedVector2Array(_ribbon_upper_pts)
	if ink_ribbon_lower:
		ink_ribbon_lower.points = PackedVector2Array(_ribbon_lower_pts)


func update_ink_vfx_touche_a(delta: float) -> void:
	## Touche A (V1.2c) : Rubans -45 % en S rétractés en < 0.12 s à l'arrêt + priorité InkWispsParticles !
	_ink_vfx_time += delta
	var sc: float = absf(global_scale.x) if absf(global_scale.x) > 0.01 else 1.0
	var speed: float = velocity.length()

	if _ribbon_upper_pts.size() != 8 or _ribbon_lower_pts.size() != 7:
		reset_ink_ribbons()

	var anchor_up: Vector2 = global_position + Vector2(-float(facing) * 6.0 * sc, -60.0 * sc)
	var anchor_lo: Vector2 = global_position + Vector2(-float(facing) * 8.0 * sc, -42.0 * sc)
	if _ribbon_upper_pts[0].distance_to(anchor_up) > 160.0 * sc:
		reset_ink_ribbons()

	# Rétraction rapide (< 0.12 s) dès que le héros ralentit sous 40 px/s au sol ou s'immobilise
	var is_idle_stop: bool = (absf(velocity.x) < 40.0 and (is_on_floor() or speed < 40.0))
	var follow_k: float
	if is_idle_stop:
		_ink_motion_blend = move_toward(_ink_motion_blend, 0.0, delta * 12.5)
		follow_k = clampf(delta * 32.0, 0.28, 0.92)
	else:
		var target_blend: float = clampf(speed / maxf(1.0, move_speed), 0.0, 1.25)
		_ink_motion_blend = move_toward(_ink_motion_blend, target_blend, delta * 9.0)
		follow_k = clampf(delta * lerpf(15.0, 25.0, minf(1.0, _ink_motion_blend)), 0.12, 0.88)

	var trail_dir: Vector2
	if speed > 45.0:
		trail_dir = (-velocity.normalized())
	else:
		trail_dir = Vector2(-float(facing) * 0.88, -0.47).normalized()

	# Longueur max réduite de 45 % vs V1.2b (~37 px / ~27 px) avec souple ondulation en S déphasée
	var seg_len_up: float = lerpf(2.2, 5.3, clampf(_ink_motion_blend, 0.0, 1.2)) * sc
	var seg_len_lo: float = lerpf(1.8, 4.5, clampf(_ink_motion_blend, 0.0, 1.2)) * sc

	_ribbon_upper_pts[0] = anchor_up
	for i in range(1, _ribbon_upper_pts.size()):
		var fi: float = float(i)
		var phase_up: float = _ink_vfx_time * (5.2 + _ink_motion_blend * 5.8) - fi * 1.15
		var wave_y_up: float = sin(phase_up) * (2.6 + fi * 0.72) * sc - 0.55 * fi * sc
		var wave_x_up: float = cos(phase_up * 0.7) * 0.9 * sc
		var ideal_up: Vector2 = _ribbon_upper_pts[i - 1] + trail_dir * seg_len_up + Vector2(wave_x_up, wave_y_up)
		_ribbon_upper_pts[i] = _ribbon_upper_pts[i].lerp(ideal_up, follow_k)

	_ribbon_lower_pts[0] = anchor_lo
	for i in range(1, _ribbon_lower_pts.size()):
		var fi: float = float(i)
		var phase_lo: float = _ink_vfx_time * (4.4 + _ink_motion_blend * 5.0) - fi * 1.28 + 2.35
		var wave_y_lo: float = sin(phase_lo) * (2.3 + fi * 0.65) * sc + 0.35 * fi * sc
		var wave_x_lo: float = cos(phase_lo * 0.65) * 0.75 * sc
		var ideal_lo: Vector2 = _ribbon_lower_pts[i - 1] + trail_dir * seg_len_lo + Vector2(wave_x_lo, wave_y_lo)
		_ribbon_lower_pts[i] = _ribbon_lower_pts[i].lerp(ideal_lo, follow_k)

	if ink_ribbon_upper:
		ink_ribbon_upper.width = lerpf(3.4, 4.6, minf(1.0, _ink_motion_blend)) * sc
		ink_ribbon_upper.modulate.a = lerpf(0.68, 0.90, minf(1.0, _ink_motion_blend))
		ink_ribbon_upper.points = PackedVector2Array(_ribbon_upper_pts)
	if ink_ribbon_lower:
		ink_ribbon_lower.width = lerpf(2.5, 3.4, minf(1.0, _ink_motion_blend)) * sc
		ink_ribbon_lower.modulate.a = lerpf(0.62, 0.85, minf(1.0, _ink_motion_blend))
		ink_ribbon_lower.points = PackedVector2Array(_ribbon_lower_pts)

	if ink_particles:
		ink_particles.amount_ratio = clampf(lerpf(0.28, 1.0, minf(1.0, _ink_motion_blend)), 0.28, 1.0)
		var pmat: ParticleProcessMaterial = ink_particles.process_material as ParticleProcessMaterial
		if pmat:
			var pdir: Vector2 = (trail_dir + Vector2(0.0, -0.18)).normalized()
			pmat.direction = Vector3(pdir.x, pdir.y, 0.0)
			pmat.initial_velocity_min = lerpf(10.0, 46.0, minf(1.0, _ink_motion_blend))
			pmat.initial_velocity_max = lerpf(26.0, 138.0, minf(1.0, _ink_motion_blend))


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if not anim_sprite.sprite_frames.has_animation(anim_name):
		return
	if force_restart:
		anim_sprite.stop()
		anim_sprite.play(anim_name)
	elif anim_sprite.animation != anim_name or not anim_sprite.is_playing():
		anim_sprite.play(anim_name)
