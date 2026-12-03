class_name HeroController
extends CharacterBody2D

## Héros « L'Inconnu » (Voie A : Skeleton2D + AnimationPlayer + Line2D cape fluide + GPUParticles2D + 4 verbes).
## Zéro _draw() : 100 % pièces Blender HD + animations clés exagérées + épures 2C évolutives.

signal hp_changed(current: int, maximum: int)
signal hero_died()
signal property_absorbed(prop: PropertySystem.PropertyType)
signal equality_constructed()

const IMPULSE_WAVE_SCENE: PackedScene = preload("res://entities/vfx/ImpulseWave.tscn")
const CONSTRUCT_EQ_SCENE: PackedScene = preload("res://entities/vfx/ConstructionEquality.tscn")
const TEX_SLASH_1: Texture2D = preload("res://assets/sprites/hero/hero_slash_smear_1.png")
const TEX_SLASH_2: Texture2D = preload("res://assets/sprites/hero/hero_slash_smear_2.png")
const TEX_SLASH_3: Texture2D = preload("res://assets/sprites/hero/hero_slash_smear_3.png")
const TEX_POGO: Texture2D = preload("res://assets/sprites/hero/hero_pogo_smear.png")

# Constantes de game feel calibrées pour l'arène 1280x720 / 1600x760 (Section 3.1)
@export var move_speed: float = 368.0
@export var ground_accel: float = 3400.0
@export var ground_decel: float = 3800.0
@export var air_accel: float = 2400.0
@export var air_decel: float = 1600.0
@export var gravity_up: float = 1380.0
@export var gravity_down: float = 1760.0
@export var apex_threshold: float = 95.0
@export var apex_gravity_mult: float = 0.56
@export var jump_velocity: float = -625.0 # ~140 px de hauteur nette
@export var pogo_velocity: float = -565.0 # ~85 % de la hauteur de saut
@export var wall_slide_speed: float = 140.0
@export var wall_jump_velocity: Vector2 = Vector2(430.0, -595.0)
@export var dash_speed: float = 750.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.34
@export var max_hp: int = 6

var hp: int = 6
var facing: int = 1
var property_system: PropertySystem = PropertySystem.new()
var juice: ArenaJuice

# Timers de game feel
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: float = 1.0
var _ghost_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_timer: float = 0.0
var _was_on_floor: bool = false

# Combat 4 verbes
var _attack_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _combo_index: int = 0
var _combo_reset_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.RIGHT
var _hit_this_swing: Array[int] = []
var _pogo_bounced_this_swing: bool = false

var _parry_timer: float = 0.0
var _parry_cd_timer: float = 0.0
var _parry_succeeded: bool = false
var _impulse_cd_timer: float = 0.0
var _epure_timer: float = 0.0
var _tether_timer: float = 0.0
var _tether_duration: float = 0.36
var _tether_from_world: Vector2 = Vector2.ZERO
var first_absorption_slow: bool = true

# Cape fluide physique (Line2D 12 points : retombe souplement au repos, s'étire en ruban en course/dash)
var _cape_world_pts: PackedVector2Array = PackedVector2Array()
const CAPE_SEGMENTS: int = 12
const CAPE_SEG_LEN: float = 4.2

@onready var rig_root: Node2D = $RigRoot
@onready var skeleton: Skeleton2D = $RigRoot/Skeleton2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var head_sprite: Sprite2D = $RigRoot/Skeleton2D/Hip/Torso/Head/HeadSprite
@onready var core_glow: Sprite2D = $RigRoot/Skeleton2D/Hip/Torso/Head/CoreGlow
@onready var core_symbol_label: Label = $RigRoot/Skeleton2D/Hip/Torso/Head/CoreSymbol
@onready var slash_sprite: Sprite2D = $RigRoot/SlashSmear
@onready var attack_area: Area2D = $RigRoot/AttackArea
@onready var attack_shape: CollisionShape2D = $RigRoot/AttackArea/CollisionShape2D
@onready var epure_sprite: Sprite2D = $Epure2C
@onready var parry_sprite: Sprite2D = $ParryGuard3A
@onready var cape_line: Line2D = $CapeLine
@onready var tether_line: Line2D = $AbsorptionTether


func _ready() -> void:
	add_to_group("hero")
	hp = max_hp
	_init_cape()
	slash_sprite.visible = false
	epure_sprite.visible = false
	parry_sprite.visible = false
	tether_line.visible = false
	attack_area.monitoring = false
	property_system.property_changed.connect(_on_property_changed)
	_on_property_changed(property_system.held_property)


func _exit_tree() -> void:
	if property_system and property_system.property_changed.is_connected(_on_property_changed):
		property_system.property_changed.disconnect(_on_property_changed)
	property_system = null


func _init_cape() -> void:
	_cape_world_pts.resize(CAPE_SEGMENTS)
	var s: float = absf(global_scale.y)
	for i in range(CAPE_SEGMENTS):
		# Au repos, drape souplement derrière l'épaule et la jambe arrière (jamais entre les jambes)
		_cape_world_pts[i] = global_position + Vector2(-float(facing) * (8.0 + i * 1.45) * s, (-44.0 + i * 3.1) * s)


func reset_hero(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = max_hp
	_invuln_timer = 0.0
	_hurt_timer = 0.0
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	property_system.reset()
	_init_cape()
	hp_changed.emit(hp, max_hp)


func place_in_room(spawn_pos: Vector2, face_dir: int = 0) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	_hurt_timer = 0.0
	_epure_timer = 0.0
	_tether_timer = 0.0
	if slash_sprite:
		slash_sprite.visible = false
	if attack_area:
		attack_area.monitoring = false
	if parry_sprite:
		parry_sprite.visible = false
	if epure_sprite:
		epure_sprite.visible = false
	if tether_line:
		tether_line.visible = false
	if face_dir != 0:
		facing = 1 if face_dir > 0 else -1
		if rig_root:
			rig_root.scale.x = float(facing)
	_init_cape()


func heal_full() -> void:
	hp = max_hp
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
	_tick_timers(delta)
	_handle_combat_inputs()
	_handle_movement(delta)
	move_and_slide()
	_handle_landing_and_wall_feedback()
	_check_attack_hits()
	_update_cape_physics(delta)
	_update_visual_animation(delta)
	if juice:
		juice.update_hero_tracking(global_position, float(facing), delta)


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_parry_cd_timer = maxf(0.0, _parry_cd_timer - delta)
	_impulse_cd_timer = maxf(0.0, _impulse_cd_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_index = 0

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_area.monitoring = false
			slash_sprite.visible = false

	if _parry_timer > 0.0:
		_parry_timer -= delta
		parry_sprite.visible = true
		parry_sprite.rotation += delta * 5.2
		var p_ratio: float = clampf(_parry_timer / 0.24, 0.0, 1.0)
		parry_sprite.modulate.a = p_ratio
		if _parry_timer <= 0.0:
			parry_sprite.visible = false

	if _epure_timer > 0.0:
		_epure_timer -= delta
		epure_sprite.visible = true
		epure_sprite.rotation += delta * 2.4
		var e_ratio: float = clampf(_epure_timer / 0.30, 0.0, 1.0)
		epure_sprite.scale = Vector2.ONE * lerpf(0.56, 0.34, e_ratio)
		epure_sprite.modulate.a = e_ratio * 0.92
		if _epure_timer <= 0.0:
			epure_sprite.visible = false

	if _tether_timer > 0.0:
		_tether_timer -= delta
		tether_line.visible = true
		tether_line.clear_points()
		tether_line.add_point(to_local(_tether_from_world))
		tether_line.add_point(Vector2(0.0, -40.0))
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
		if absf(wn.x) > 0.5:
			_wall_coyote_timer = 0.13
			_last_wall_normal_x = signf(wn.x)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = 0.12

	# Dash (i-frames + ghost afterimages)
	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0:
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
			juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -24.0), "ink", Vector2(-_dash_dir, -0.2), 10)
			if juice.audio:
				juice.audio.play_dash()

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_spawn_dash_ghost()
		return

	# Saut normal ou Wall-Jump
	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 8)
		elif _wall_coyote_timer > 0.0:
			velocity = Vector2(_last_wall_normal_x * wall_jump_velocity.x, wall_jump_velocity.y)
			facing = 1 if _last_wall_normal_x > 0.0 else -1
			rig_root.scale.x = float(facing)
			_wall_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(-_last_wall_normal_x * 14.0, -20.0), "chalk", Vector2(_last_wall_normal_x, -0.6), 9)

	# Saut variable au relâchement de la touche
	if Input.is_action_just_released("jump") and velocity.y < -180.0:
		velocity.y *= 0.52

	# Accélération horizontale sèche
	if _hurt_timer <= 0.0:
		var target_vx: float = input_x * move_speed
		# Accélération fluide sur la courbe mathématique surfable (Path2D / parabole)
		var on_curve: bool = _is_standing_on_surfable_curve()
		if on_curve:
			var fn: Vector2 = get_floor_normal()
			var slope_dir_x: float = signf(fn.x)
			if absf(fn.x) > 0.12:
				target_vx += slope_dir_x * 215.0
				if randf() < 0.45 and juice:
					juice.spawn_particles(get_parent(), global_position, "chalk", Vector2(-slope_dir_x, -0.4), 2)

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
		if is_on_wall_only() and velocity.y > wall_slide_speed and absf(input_x) > 0.1:
			velocity.y = wall_slide_speed


func _is_standing_on_surfable_curve() -> bool:
	if not is_on_floor():
		return false
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group("surfable_curve"):
			return true
	return false


func _handle_landing_and_wall_feedback() -> void:
	if is_on_floor() and not _was_on_floor:
		if juice:
			juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 7)
			juice.pulse_impact_grid(global_position, 0.35)
		# Squash discret à l'atterrissage
		var tw := create_tween()
		tw.tween_property(rig_root, "scale", Vector2(float(facing) * 1.14, 0.86), 0.05)
		tw.tween_property(rig_root, "scale", Vector2(float(facing), 1.0), 0.10)
	_was_on_floor = is_on_floor()


# --- 4 VERBES DE COMBAT (0 ms de latence) ---

func _handle_combat_inputs() -> void:
	if _hurt_timer > 0.0:
		return

	# Verbe 1 : Attaque Rapide (Combo 3 temps + 4 directions + Pogo)
	if Input.is_action_just_pressed("attack") and _attack_cd_timer <= 0.0:
		_start_attack()

	# Verbe 2 : Parade / Absorption (3A)
	if Input.is_action_just_pressed("parry") and _parry_cd_timer <= 0.0 and _parry_timer <= 0.0:
		_start_parry()

	# Verbe 3 : Impulsion (3C)
	if Input.is_action_just_pressed("impulse"):
		_fire_impulse()

	# Verbe 4 : Construction '=' (3B, à 100 % Résonance)
	if Input.is_action_just_pressed("construct"):
		_trigger_construction()


func _start_attack() -> void:
	var aim_y: float = Input.get_axis("move_up", "move_down")
	var is_pogo: bool = not is_on_floor() and aim_y > 0.35
	var is_up: bool = aim_y < -0.35

	_hit_this_swing.clear()
	_pogo_bounced_this_swing = false
	_attack_timer = 0.16
	_attack_cd_timer = 0.19
	_combo_reset_timer = 0.52

	if is_pogo:
		_attack_dir = Vector2.DOWN
		attack_area.position = Vector2(0.0, 26.0)
		slash_sprite.texture = TEX_POGO
		slash_sprite.position = Vector2(0.0, 16.0)
		slash_sprite.rotation = 0.0
		slash_sprite.scale = Vector2(0.32, 0.32)
		_play_anim("pogo_down", true)
	elif is_up:
		_attack_dir = Vector2.UP
		attack_area.position = Vector2(6.0, -76.0)
		slash_sprite.texture = TEX_SLASH_2
		slash_sprite.position = Vector2(4.0, -68.0)
		slash_sprite.rotation = -PI * 0.5
		slash_sprite.scale = Vector2(0.33, 0.33)
		_play_anim("attack_2", true)
	else:
		_attack_dir = Vector2(float(facing), 0.0)
		attack_area.position = Vector2(46.0, -28.0)
		match _combo_index:
			0:
				slash_sprite.texture = TEX_SLASH_1
				slash_sprite.position = Vector2(36.0, -30.0)
				slash_sprite.rotation = 0.0
				slash_sprite.scale = Vector2(0.32, 0.32)
				_play_anim("attack_1", true)
			1:
				slash_sprite.texture = TEX_SLASH_2
				slash_sprite.position = Vector2(38.0, -30.0)
				slash_sprite.rotation = 0.0
				slash_sprite.scale = Vector2(0.34, 0.34)
				_play_anim("attack_2", true)
			_:
				slash_sprite.texture = TEX_SLASH_3
				slash_sprite.position = Vector2(44.0, -30.0)
				slash_sprite.rotation = 0.0
				slash_sprite.scale = Vector2(0.30, 0.30)
				_play_anim("attack_3", true)
		_combo_index = (_combo_index + 1) % 3

	slash_sprite.visible = true
	# P2: Le slash reste TOUJOURS blanc craie pur (zéro jaune fluo) ; l'or champagne s'exprime dans l'épure 2C !
	slash_sprite.modulate = Color(1.08, 1.10, 1.14, 1.0)
	attack_area.monitoring = true
	_trigger_epure_2c_if_charged()
	if juice and juice.audio:
		juice.audio.play_slash(_combo_index)


func _check_attack_hits() -> void:
	if not attack_area.monitoring:
		return
	var is_heavy: bool = _combo_index == 0 and _attack_dir.y == 0.0 # vient de boucler après attack_3
	var dmg: int = 18 if is_heavy else 12
	var targets: Array[Node] = []
	for b in attack_area.get_overlapping_bodies():
		targets.append(b)
	for a in attack_area.get_overlapping_areas():
		targets.append(a)

	for t in targets:
		if not is_instance_valid(t) or t == self:
			continue
		var tid: int = t.get_instance_id()
		if tid in _hit_this_swing:
			continue

		# Pogo bounce sur ennemis, barres du boss, projectiles ou Construction '='
		var can_pogo: bool = t.is_in_group("pogo_targets") or t.is_in_group("enemies") or t.has_method("take_hero_hit")
		if _attack_dir == Vector2.DOWN and can_pogo and not _pogo_bounced_this_swing:
			_pogo_bounced_this_swing = true
			velocity.y = pogo_velocity
			_dash_cd_timer = 0.0 # Reset fluide du dash après pogo !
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
			if _attack_dir.y == 0.0:
				velocity.x -= _attack_dir.x * 115.0 # Micro-recul martial tactile
			if juice:
				juice.trigger_hitstop(0.055 if is_heavy else 0.036)
				juice.add_camera_shake(0.32 if is_heavy else 0.18, _attack_dir)
				juice.pulse_impact_grid(global_position + _attack_dir * 42.0, 0.72)
				if juice.audio:
					juice.audio.play_hit(is_heavy)
			# Propagation '=' si une Construction '=' relie cette cible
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
	# Vérifie immédiatement si une attaque/mob/projectile parryable est à portée
	for node in get_tree().get_nodes_in_group("parryable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		if (node as Node2D).global_position.distance_to(global_position + Vector2(0.0, -28.0)) <= 130.0:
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
	property_system.absorb_property(prop, 26.0)

	if source_node is Node2D:
		_tether_from_world = (source_node as Node2D).global_position
		# Jalon 1 (Section 3.3) : +0.2s sur le tout premier lien lumineux vers le noyau ◇ pour rendre le stockage évident sans texte
		_tether_duration = 0.56 if first_absorption_slow else 0.36
		_tether_timer = _tether_duration
		first_absorption_slow = false
	if source_node.has_method("on_parried"):
		source_node.call("on_parried", self)

	property_absorbed.emit(prop)
	_trigger_epure_2c_if_charged()
	if juice:
		juice.trigger_hitstop(0.085, head_sprite)
		juice.add_camera_shake(0.48, Vector2(float(facing), -0.2))
		juice.trigger_shockwave(global_position + Vector2(0.0, -28.0), 0.38, 0.048, 0.30, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -28.0), "gold", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_parry_absorb()


func _fire_impulse() -> void:
	if not property_system.has_property() or _impulse_cd_timer > 0.0:
		return
	# Patch 1.5b : la propriété reste stockée dans le noyau jusqu'à absorption d'une autre (GDD V2 + 5C) !
	var prop: PropertySystem.PropertyType = property_system.held_property
	_impulse_cd_timer = 0.35
	var wave: ImpulseWave = IMPULSE_WAVE_SCENE.instantiate() as ImpulseWave
	get_parent().add_child(wave)
	var aim := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if aim.length_squared() < 0.05:
		aim = Vector2(float(facing), 0.0)
	wave.global_position = global_position + Vector2(float(facing) * 28.0, -30.0)
	wave.launch(prop, aim, juice, self)

	# Déclenche toujours l'épure 2C sur l'Impulsion
	_epure_timer = 0.30
	epure_sprite.visible = true
	if juice:
		juice.trigger_hitstop(0.055)
		juice.add_camera_shake(0.28, -aim)
		juice.spawn_particles(get_parent(), wave.global_position, "gold", aim, 14)
		if juice.audio:
			juice.audio.play_impulse_invert()


func _trigger_construction() -> void:
	if not property_system.spend_construct():
		return
	var eq: ConstructionEquality = CONSTRUCT_EQ_SCENE.instantiate() as ConstructionEquality
	eq.juice = juice
	get_parent().add_child(eq)
	eq.global_position = global_position + Vector2(float(facing) * 92.0, -18.0)
	_epure_timer = 0.30
	epure_sprite.visible = true
	equality_constructed.emit()
	if juice:
		juice.add_camera_shake(0.35, Vector2.DOWN)
		juice.trigger_shockwave(eq.global_position, 0.34, 0.04, 0.28, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), eq.global_position, "gold", Vector2.UP, 16)
		if juice.audio:
			juice.audio.play_construct_equals()


func grant_resonance(amount: float) -> void:
	property_system.add_resonance(amount)


func receive_enemy_hit(damage: int, knockback: Vector2, source_node: Node = null) -> bool:
	## Retourne true si l'attaque a été parée (3A), false si le héros encaisse.
	if is_parry_active() and is_instance_valid(source_node):
		_complete_parry_absorb(source_node)
		return true
	if _invuln_timer > 0.0:
		return false

	hp = maxi(0, hp - damage)
	_invuln_timer = 0.85
	_hurt_timer = 0.22
	velocity = knockback
	_play_anim("hurt", true)
	hp_changed.emit(hp, max_hp)

	if juice:
		juice.flash_node(rig_root, DomainRegistry.COLOR_CHALK, 0.075)
		juice.trigger_hitstop(0.055, rig_root)
		juice.add_camera_shake(0.55, knockback)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -28.0), "ink", knockback, 14)
		if juice.audio:
			juice.audio.play_hit(true)

	if hp <= 0:
		hero_died.emit()
	return false


func _trigger_epure_2c_if_charged() -> void:
	if property_system.has_property():
		_epure_timer = 0.30
		epure_sprite.visible = true


func _on_property_changed(new_prop: PropertySystem.PropertyType) -> void:
	if new_prop == PropertySystem.PropertyType.NONE:
		head_sprite.modulate = Color(1.06, 1.08, 1.12, 1.0)
		core_glow.modulate = Color(0.86, 0.92, 1.0, 0.32)
		core_symbol_label.text = ""
	else:
		# P1: Or pâle champagne équilibré (#E6C67A) — jamais jaune citron fluo
		head_sprite.modulate = Color(1.04, 0.94, 0.72, 1.0)
		core_glow.modulate = Color(0.90, 0.78, 0.50, 0.45)
		core_symbol_label.text = PropertySystem.property_symbol(new_prop)


func _spawn_dash_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = head_sprite.texture
	ghost.global_position = head_sprite.global_position
	ghost.scale = Vector2(0.16, 0.16)
	ghost.modulate = Color(0.95, 0.97, 1.0, 0.48) if not property_system.has_property() else Color(0.95, 0.84, 0.56, 0.55)
	ghost.z_index = 4
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_property(ghost, "scale", Vector2(0.11, 0.11), 0.18)
	tw.chain().tween_callback(ghost.queue_free)


func _update_cape_physics(delta: float) -> void:
	var s: float = absf(global_scale.y)
	var anchor: Vector2 = global_position + Vector2(-float(facing) * 8.0 * s, -44.0 * s)
	_cape_world_pts[0] = anchor
	var t: float = Time.get_ticks_msec() * 0.0036
	var speed_x: float = absf(velocity.x)
	# Au repos, la cape drape derrière l'épaule arrière (jamais entre les jambes) ; en course/dash, vrai ruban nerveux
	var drag_x: float = (-velocity.x * 0.26 - float(facing) * (28.0 + minf(speed_x, 380.0) * 0.14)) * s
	var grav_y: float = (260.0 if speed_x < 40.0 else 135.0) * s
	var seg_len: float = CAPE_SEG_LEN * s
	for i in range(1, CAPE_SEGMENTS):
		var prev: Vector2 = _cape_world_pts[i - 1]
		var cur: Vector2 = _cape_world_pts[i]
		var ratio: float = float(i) / float(CAPE_SEGMENTS - 1)
		var sway: float = sin(t - float(i) * 0.55) * (6.0 + speed_x * 0.03) * ratio * s
		var target_force := Vector2(drag_x + sway, grav_y - velocity.y * 0.06 * s)
		cur += target_force * delta
		var diff: Vector2 = cur - prev
		var dist: float = diff.length()
		if dist > seg_len:
			cur = prev + diff * (seg_len / dist)
		cur.y = minf(cur.y, global_position.y - 12.0 * s)
		_cape_world_pts[i] = cur

	cape_line.clear_points()
	for i in range(CAPE_SEGMENTS):
		cape_line.add_point(to_local(_cape_world_pts[i]))


func _update_visual_animation(_delta: float) -> void:
	# Clignotement subtil pendant les i-frames après dégât
	if _invuln_timer > 0.0 and _dash_timer <= 0.0:
		rig_root.modulate.a = 0.55 if (int(Time.get_ticks_msec() / 55) % 2 == 0) else 1.0
	else:
		rig_root.modulate.a = 1.0

	if _hurt_timer > 0.0 or _attack_timer > 0.0 or _parry_timer > 0.0:
		return
	if _dash_timer > 0.0:
		_play_anim("dash")
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			_play_anim("wall_slide")
		elif velocity.y < 0.0:
			_play_anim("jump_rise")
		else:
			_play_anim("fall")
	elif absf(velocity.x) > 35.0:
		_play_anim("run")
	else:
		_play_anim("idle")


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if not anim_player.has_animation(anim_name):
		return
	if force_restart:
		anim_player.stop()
		anim_player.play(anim_name)
	elif anim_player.current_animation != anim_name:
		anim_player.play(anim_name)
