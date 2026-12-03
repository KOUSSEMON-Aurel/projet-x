# Projet X — Revue de Code GDScript Consolidée (Godot 4.7 · Patch 1.5b)

> Export Markdown consolidé pour lecture directe dans Google Drive (10 scripts clés · 0 erreur / 0 fuite mémoire).

## `entities/hero/hero_controller.gd` — HeroController — Physique, 4 verbes, propriété persistante + cooldown 0.35s Impulsion, pogo, dash, cape

```gdscript
class_name HeroController
extends CharacterBody2D

## Héros « L'Inconnu » (Voie A : Skeleton2D + AnimationPlayer + Line2D cape fluide + GPUParticles2D + 4 verbes).
## Zéro _draw() : 100 % pièces Blender HD + animations clés exagérées + épures 2C évolutives.

signal hp_changed(current: int, maximum: int)
signal hero_died()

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
var _tether_from_world: Vector2 = Vector2.ZERO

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
	for i in range(CAPE_SEGMENTS):
		# Au repos, retombe naturellement le long du dos vers les talons (jamais un triangle raide en diagonale)
		_cape_world_pts[i] = global_position + Vector2(-facing * (4.0 + i * 0.9), -43.0 + i * 3.8)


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
		tether_line.modulate.a = clampf(_tether_timer / 0.34, 0.0, 1.0)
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
		_tether_timer = 0.36
	if source_node.has_method("on_parried"):
		source_node.call("on_parried", self)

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
	var anchor: Vector2 = global_position + Vector2(-float(facing) * 5.0, -43.0)
	_cape_world_pts[0] = anchor
	var t: float = Time.get_ticks_msec() * 0.0036
	var speed_x: float = absf(velocity.x)
	# Au repos, gravité verticale douce + léger souffle ; en course/dash, vrai ruban calligraphique nerveux !
	var drag_x: float = -velocity.x * 0.26 - float(facing) * (6.0 + minf(speed_x, 380.0) * 0.14)
	var grav_y: float = 290.0 if speed_x < 40.0 else 135.0
	for i in range(1, CAPE_SEGMENTS):
		var prev: Vector2 = _cape_world_pts[i - 1]
		var cur: Vector2 = _cape_world_pts[i]
		var ratio: float = float(i) / float(CAPE_SEGMENTS - 1)
		var sway: float = sin(t - float(i) * 0.55) * (6.5 + speed_x * 0.03) * ratio
		var target_force := Vector2(drag_x + sway, grav_y - velocity.y * 0.06)
		cur += target_force * delta
		# Maintien de la contrainte souple (2 passes de relaxation sur la chaîne)
		var diff: Vector2 = cur - prev
		var dist: float = diff.length()
		if dist > CAPE_SEG_LEN:
			cur = prev + diff * (CAPE_SEG_LEN / dist)
		# Ne jamais traverser le sol sous les pieds du héros
		cur.y = minf(cur.y, global_position.y - 2.0)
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
```

---

## `entities/boss/boss_sovereign_equation.gd` — BossSovereignEquation — Titan articulé, inertie pivot =, 4 attaques, Phase 2 / Effondrement sécurisés

```gdscript
class_name BossSovereignEquation
extends Node2D

## BOSS TITAN MINIMALISTE ARTICULÉ (Sprint 1.5) : « L'ÉQUATION SOUVERAINE »
## Ni panneaux octogonaux, ni texte WordArt figé : 4 entités sculpturales vivantes reliées par une physique d'équilibre !
##   1. Cœur mécanique '=' : deux lames-barres biseautées + anneau astrolabe rotatif + aiguille de pivot à inertie
##   2. Corps-gardien gauche (+x) et Corps-gardien droit (−a) : armatures d'encre et de lames sculptées
##      prolongeant les glyphes serif ; se cabrent, s'écartent sous tension et plongent violemment !
##   3. Couronne-dague satellite (2) : lance géométrique gravitant au-dessus du pivot, plonge en piqué !

signal boss_hp_changed(hp: int, max_hp: int, phase: int)
signal equilibrium_changed(tilt: float)
signal boss_defeated()

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")
const TEX_PLUS: Texture2D = preload("res://assets/sprites/glyphs/glyph_plus.png")
const TEX_MINUS: Texture2D = preload("res://assets/sprites/glyphs/glyph_minus_gold.png")
const TEX_BLADE: Texture2D = preload("res://assets/sprites/boss/boss_eq_blade.png")

@export var max_hp: int = 260
@export var arena_center: Vector2 = Vector2(800.0, 326.0)
@export var floor_y: float = 610.0

enum BossState {
	ENTRY,
	HOVER,
	SLAM_RISE,
	SLAM_FALL,
	SWEEP_PREP,
	SWEEP_ACTIVE,
	COMP_PREP,
	COMP_CHARGE,
	TRANSPOSE,
	COLLAPSED,
	DEFEATED,
}

var hp: int = 260
var phase: int = 1
var tilt: float = 0.0
var _tilt_visual: float = 0.0
var _tilt_velocity: float = 0.0
var state: BossState = BossState.ENTRY
var juice: ArenaJuice
var hero: HeroController

var left_sign: int = 1
var right_sign: int = -1

var _timer: float = 0.0
var _attack_cycle: int = 0
var _active_term: Area2D = null
var _active_term_side: int = -1
var _slam_target_x: float = 800.0
var _charge_dir: float = -1.0
var _sat_active: bool = false
var _sat_vel: Vector2 = Vector2.ZERO
var _sat_dive_timer: float = 1.6
var _hit_cd: float = 0.0
var _sweep_waves: Array[Dictionary] = []
var _entry_tween: Tween = null
var _transpose_tween: Tween = null
var _pending_phase2_transposition: bool = false

@onready var eq_center: Node2D = $EqualsCore
@onready var astrolabe: Sprite2D = $EqualsCore/AstrolabeRing
@onready var pivot_needle: Sprite2D = $EqualsCore/PivotNeedle
@onready var eq_bar_top: Area2D = $EqualsCore/EqBarTop
@onready var eq_bar_bot: Area2D = $EqualsCore/EqBarBottom
@onready var trail_top: Line2D = $BladeTrailTop
@onready var trail_bot: Line2D = $BladeTrailBottom
@onready var tension_line_l: Line2D = $TensionLineLeft
@onready var tension_line_r: Line2D = $TensionLineRight
@onready var term_left: Area2D = $TermLeft
@onready var term_right: Area2D = $TermRight
@onready var sat_two: Area2D = $Satellite2
@onready var telegraph_line: Line2D = $TelegraphLine
@onready var telegraph_line_2: Line2D = $TelegraphLine2
@onready var anim_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	hp = max_hp
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	trail_top.visible = false
	trail_bot.visible = false
	_wire_part(term_left, -1)
	_wire_part(term_right, 1)
	_wire_part(sat_two, 0)
	_wire_part(eq_bar_top, 0)
	_wire_part(eq_bar_bot, 0)
	_refresh_term_sign_sprites()


func _exit_tree() -> void:
	_kill_active_tweens()
	for d in _sweep_waves:
		if is_instance_valid(d["node"]):
			(d["node"] as Node).queue_free()
	_sweep_waves.clear()


func _kill_active_tweens() -> void:
	if _entry_tween and _entry_tween.is_valid():
		_entry_tween.kill()
	_entry_tween = null
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
	_transpose_tween = null


func _wire_part(area: Area2D, side: int) -> void:
	area.add_to_group("enemies")
	area.add_to_group("pogo_targets")
	area.set_meta("boss_side", side)
	area.set_script(preload("res://entities/boss/boss_part_proxy.gd"))
	area.call("bind_boss", self, side)


func start_encounter(target_hero: HeroController, arena_juice: ArenaJuice) -> void:
	hero = target_hero
	juice = arena_juice
	hp = max_hp
	phase = 1
	tilt = 0.0
	_tilt_visual = 0.0
	_tilt_velocity = 0.0
	left_sign = 1
	right_sign = -1
	_sat_active = false
	_refresh_term_sign_sprites()
	boss_hp_changed.emit(hp, max_hp, phase)
	equilibrium_changed.emit(tilt)
	_begin_entry_choreography()


func _begin_entry_choreography() -> void:
	state = BossState.ENTRY
	_timer = 1.25
	eq_center.position = arena_center + Vector2(0.0, -340.0)
	eq_bar_top.position = Vector2(0.0, -24.0)
	eq_bar_bot.position = Vector2(0.0, 24.0)
	term_left.position = Vector2(110.0, 220.0)
	term_right.position = Vector2(1490.0, 220.0)
	sat_two.position = Vector2(800.0, -140.0)
	sat_two.visible = true

	_kill_active_tweens()
	_entry_tween = create_tween()
	_entry_tween.set_parallel(true)
	_entry_tween.tween_property(eq_center, "position", arena_center, 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_entry_tween.tween_property(term_left, "position", arena_center + Vector2(-268.0, 0.0), 0.82).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_entry_tween.tween_property(term_right, "position", arena_center + Vector2(268.0, 0.0), 0.82).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_entry_tween.tween_property(sat_two, "position", arena_center + Vector2(0.0, -162.0), 0.92).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_entry_tween.chain().tween_callback(func() -> void:
		if juice:
			juice.add_camera_shake(0.62, Vector2.DOWN)
			juice.trigger_shockwave(arena_center, 0.48, 0.048, 0.40, DomainRegistry.COLOR_GOLD)
			juice.spawn_particles(get_parent(), arena_center, "chalk", Vector2.UP, 20)
			juice.spawn_particles(get_parent(), arena_center, "gold", Vector2.UP, 14)
			if juice.audio:
				juice.audio.play_boss_entry()
		state = BossState.HOVER
		_timer = 0.75
	)


func _physics_process(delta: float) -> void:
	if state == BossState.DEFEATED:
		return
	_hit_cd = maxf(0.0, _hit_cd - delta)
	_update_ground_shockwaves(delta)
	_update_mechanical_astrolabe(delta)

	if state == BossState.ENTRY:
		_update_tension_arcs(0.25)
		return

	_timer -= delta
	if state != BossState.COLLAPSED:
		tilt = CombatMath.decay_equilibrium(tilt, 0.14, delta)
		equilibrium_changed.emit(tilt)
		# Inertie ressort réaliste du pivot central '=' (poids mécanique !)
		var spring_f: float = (tilt - _tilt_visual) * 38.0 - _tilt_velocity * 6.5
		_tilt_velocity += spring_f * delta
		_tilt_visual += _tilt_velocity * delta
		pivot_needle.rotation = _tilt_visual * 0.62
		eq_center.rotation = _tilt_visual * 0.28

	match state:
		BossState.HOVER:
			_process_hover(delta)
		BossState.SLAM_RISE:
			_process_slam_rise(delta)
		BossState.SLAM_FALL:
			_process_slam_fall(delta)
		BossState.SWEEP_PREP:
			_process_sweep_prep(delta)
		BossState.SWEEP_ACTIVE:
			_process_sweep_active(delta)
		BossState.COMP_PREP:
			_process_comp_prep(delta)
		BossState.COMP_CHARGE:
			_process_comp_charge(delta)
		BossState.TRANSPOSE:
			pass
		BossState.COLLAPSED:
			_process_collapsed(delta)

	if phase >= 2 and state != BossState.COLLAPSED and state != BossState.TRANSPOSE:
		_process_satellite_harass(delta)
	elif state != BossState.COLLAPSED:
		var orbit_t: float = Time.get_ticks_msec() * 0.0024
		sat_two.position = sat_two.position.lerp(
			eq_center.position + Vector2(cos(orbit_t) * 34.0, -162.0 + sin(orbit_t * 2.0) * 10.0),
			delta * 5.0
		)
		sat_two.rotation = lerpf(sat_two.rotation, sin(orbit_t) * 0.08, delta * 6.0)

	_check_hero_contact()


func _update_mechanical_astrolabe(delta: float) -> void:
	var spin: float = 0.42
	if state == BossState.SWEEP_PREP or state == BossState.SWEEP_ACTIVE:
		spin = 2.6
	elif state == BossState.TRANSPOSE:
		spin = -3.4
	elif state == BossState.COLLAPSED:
		spin = 0.08
	astrolabe.rotation += delta * spin


func _update_tension_arcs(alpha: float) -> void:
	tension_line_l.visible = alpha > 0.02
	tension_line_r.visible = alpha > 0.02
	if alpha <= 0.02:
		return
	var c: Vector2 = eq_center.position
	tension_line_l.clear_points()
	tension_line_l.add_point(c + Vector2(-78.0, 0.0))
	tension_line_l.add_point((c + term_left.position) * 0.5 + Vector2(0.0, -14.0))
	tension_line_l.add_point(term_left.position + Vector2(46.0, 0.0))
	tension_line_l.default_color = Color(0.90, 0.93, 0.98, alpha)

	tension_line_r.clear_points()
	tension_line_r.add_point(c + Vector2(78.0, 0.0))
	tension_line_r.add_point((c + term_right.position) * 0.5 + Vector2(0.0, 14.0))
	tension_line_r.add_point(term_right.position + Vector2(-46.0, 0.0))
	tension_line_r.default_color = Color(0.86, 0.74, 0.49, alpha)


func _process_hover(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.0028
	var bob: float = sin(t) * 14.0
	var tilt_y: float = _tilt_visual * 68.0
	eq_center.position = eq_center.position.lerp(arena_center + Vector2(0.0, bob * 0.55), delta * 4.5)
	eq_bar_top.position = eq_bar_top.position.lerp(Vector2(0.0, -24.0), delta * 8.0)
	eq_bar_bot.position = eq_bar_bot.position.lerp(Vector2(0.0, 24.0), delta * 8.0)
	eq_bar_top.modulate.a = lerpf(eq_bar_top.modulate.a, 1.0, delta * 10.0)
	eq_bar_bot.modulate.a = lerpf(eq_bar_bot.modulate.a, 1.0, delta * 10.0)
	trail_top.visible = false
	trail_bot.visible = false

	term_left.position = term_left.position.lerp(arena_center + Vector2(-268.0, bob - tilt_y), delta * 5.0)
	term_right.position = term_right.position.lerp(arena_center + Vector2(268.0, -bob + tilt_y), delta * 5.0)
	term_left.rotation = lerpf(term_left.rotation, -0.06 + sin(t) * 0.05, delta * 6.0)
	term_right.rotation = lerpf(term_right.rotation, 0.06 - sin(t) * 0.05, delta * 6.0)
	term_left.scale = term_left.scale.lerp(Vector2.ONE, delta * 8.0)
	term_right.scale = term_right.scale.lerp(Vector2.ONE, delta * 8.0)
	_update_tension_arcs(0.24)

	if _timer <= 0.0:
		_choose_next_attack()


func _choose_next_attack() -> void:
	if absf(tilt) >= 0.55:
		_start_compensation_charge(1 if tilt < 0.0 else -1)
		return
	var idx: int = _attack_cycle % (4 if phase >= 2 else 3)
	_attack_cycle += 1
	match idx:
		0:
			_start_term_slam()
		1:
			_start_equals_sweep()
		2:
			_start_compensation_charge(1 if randf() > 0.5 else -1)
		_:
			_start_phase2_transposition()


# --- ATTAQUE 1 : ÉCRASEMENT DU BRAS-GARDIEN (SLAM + DOUBLE ONDE RASANTE) ---

func _start_term_slam() -> void:
	state = BossState.SLAM_RISE
	_timer = 0.54
	_active_term_side = -1 if (_attack_cycle % 2 == 0) else 1
	_active_term = term_left if _active_term_side < 0 else term_right
	_slam_target_x = clampf(hero.global_position.x if is_instance_valid(hero) else 800.0, 220.0, 1380.0)
	telegraph_line.visible = true


func _process_slam_rise(delta: float) -> void:
	if is_instance_valid(hero) and _timer > 0.22:
		_slam_target_x = lerpf(_slam_target_x, clampf(hero.global_position.x, 210.0, 1390.0), delta * 5.2)
	var rise_pos := Vector2(_slam_target_x, 144.0)
	_active_term.position = _active_term.position.lerp(rise_pos, delta * 9.0)
	# Le bras-gardien se cabre et pointe ses lames vers le sol !
	_active_term.rotation = lerpf(_active_term.rotation, float(_active_term_side) * -0.35, delta * 10.0)
	_active_term.scale = _active_term.scale.lerp(Vector2(0.86, 1.22), delta * 10.0)
	# L'autre bras recule en contrepoids physique !
	var other: Area2D = term_right if _active_term == term_left else term_left
	other.position = other.position.lerp(arena_center + Vector2(-float(_active_term_side) * 320.0, 48.0), delta * 5.0)
	_update_tension_arcs(0.14)

	var pulse: float = clampf(1.0 - _timer / 0.54, 0.0, 1.0)
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2(_slam_target_x, 185.0))
	telegraph_line.add_point(Vector2(_slam_target_x, floor_y + 22.0))
	telegraph_line.width = lerpf(10.0, 2.2, pulse)
	telegraph_line.default_color = Color(0.86, 0.74, 0.49, 0.18 + 0.58 * pulse)

	if _timer <= 0.0:
		state = BossState.SLAM_FALL
		_timer = 0.65
		telegraph_line.visible = false


func _process_slam_fall(delta: float) -> void:
	if _active_term.position.y < floor_y - 34.0:
		_active_term.position.y = minf(floor_y - 34.0, _active_term.position.y + 1620.0 * delta)
		_active_term.scale = Vector2(0.82, 1.32)
		if _active_term.position.y >= floor_y - 34.5:
			_active_term.scale = Vector2(1.38, 0.68)
			_spawn_ground_shockwave(_active_term.position.x, -1.0)
			_spawn_ground_shockwave(_active_term.position.x, 1.0)
			if juice:
				juice.add_camera_shake(0.70, Vector2.DOWN)
				juice.trigger_shockwave(_active_term.position + Vector2(0.0, 28.0), 0.38, 0.042, 0.32, DomainRegistry.COLOR_CHALK)
				juice.spawn_particles(get_parent(), _active_term.position + Vector2(0.0, 28.0), "chalk", Vector2.UP, 22)
				if juice.audio:
					juice.audio.play_boss_slam()
	else:
		_active_term.scale = _active_term.scale.lerp(Vector2.ONE, delta * 9.0)
		_active_term.rotation = lerpf(_active_term.rotation, 0.0, delta * 8.0)
		if _timer <= 0.0:
			state = BossState.HOVER
			_timer = 0.72


func _spawn_ground_shockwave(origin_x: float, dir_x: float) -> void:
	var wave_node := Area2D.new()
	wave_node.position = Vector2(origin_x + dir_x * 46.0, floor_y + 2.0)
	wave_node.add_to_group("pogo_targets")
	var spr := Sprite2D.new()
	spr.texture = TEX_BLADE
	spr.scale = Vector2(0.24, 0.34)
	spr.modulate = Color(0.95, 0.86, 0.64, 1.0)
	wave_node.add_child(spr)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(96.0, 26.0)
	cs.shape = rect
	wave_node.add_child(cs)
	add_child(wave_node)
	_sweep_waves.append({"node": wave_node, "vx": dir_x * 580.0, "life": 1.65})


func _update_ground_shockwaves(delta: float) -> void:
	for i in range(_sweep_waves.size() - 1, -1, -1):
		var d: Dictionary = _sweep_waves[i]
		var n: Area2D = d["node"]
		d["life"] = float(d["life"]) - delta
		if not is_instance_valid(n) or float(d["life"]) <= 0.0 or n.position.x < 95.0 or n.position.x > 1505.0:
			if is_instance_valid(n):
				n.queue_free()
			_sweep_waves.remove_at(i)
			continue
		n.position.x += float(d["vx"]) * delta
		if is_instance_valid(hero) and _hit_cd <= 0.0:
			if absf(hero.global_position.x - n.global_position.x) < 56.0 and absf((hero.global_position.y - 22.0) - n.global_position.y) < 34.0:
				_hit_cd = 0.7
				hero.receive_enemy_hit(1, Vector2(signf(float(d["vx"])) * 320.0, -240.0), n)


# --- ATTAQUE 2 : FAUCHAGE CINÉTIQUE DU '=' (TENSION DES BRAS + LAMES EFFILÉES + TRAÎNÉES LUMINEUSES) ---

func _start_equals_sweep() -> void:
	state = BossState.SWEEP_PREP
	_timer = 0.56
	telegraph_line.visible = true
	telegraph_line_2.visible = true
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2(90.0, floor_y - 16.0))
	telegraph_line.add_point(Vector2(1510.0, floor_y - 16.0))
	telegraph_line_2.clear_points()
	telegraph_line_2.add_point(Vector2(90.0, floor_y - 142.0))
	telegraph_line_2.add_point(Vector2(1510.0, floor_y - 142.0))
	if juice and juice.audio:
		juice.audio.play_boss_sweep()


func _process_sweep_prep(delta: float) -> void:
	var charge_u: float = clampf(1.0 - _timer / 0.56, 0.0, 1.0)
	eq_center.rotation = lerpf(eq_center.rotation, 0.0, delta * 12.0)
	# P0.2: Les deux bras-gardiens +x et −a reculent et s'inclinent sous la tension de l'arrachement !
	term_left.position = term_left.position.lerp(arena_center + Vector2(-380.0, -42.0), delta * 7.5)
	term_right.position = term_right.position.lerp(arena_center + Vector2(380.0, -42.0), delta * 7.5)
	term_left.rotation = lerpf(term_left.rotation, -0.32, delta * 8.0)
	term_right.rotation = lerpf(term_right.rotation, 0.32, delta * 8.0)
	sat_two.position = sat_two.position.lerp(arena_center + Vector2(0.0, -205.0), delta * 6.0)
	_update_tension_arcs(0.62)

	# Faisceaux de télégraphie qui se concentrent puis claquent (zéro fil jaune inerte !)
	var beam_w: float = lerpf(11.0, 2.0, charge_u)
	var beam_col := Color(0.86, 0.74, 0.49, 0.16 + 0.62 * charge_u)
	telegraph_line.width = beam_w
	telegraph_line.default_color = beam_col
	telegraph_line_2.width = beam_w
	telegraph_line_2.default_color = beam_col

	# Les deux lames effilées se placent en position d'armement avec fondu d'entrée propre
	eq_bar_bot.global_position = eq_bar_bot.global_position.lerp(Vector2(220.0, floor_y - 16.0), delta * 11.0)
	eq_bar_top.global_position = eq_bar_top.global_position.lerp(Vector2(1380.0, floor_y - 142.0), delta * 11.0)
	eq_bar_bot.scale = eq_bar_bot.scale.lerp(Vector2(1.32, 0.95), delta * 10.0)
	eq_bar_top.scale = eq_bar_top.scale.lerp(Vector2(1.32, 0.95), delta * 10.0)

	if _timer <= 0.0:
		state = BossState.SWEEP_ACTIVE
		_timer = 1.05
		telegraph_line.visible = false
		telegraph_line_2.visible = false
		trail_top.visible = true
		trail_bot.visible = true
		if juice:
			juice.add_camera_shake(0.36, Vector2.RIGHT)


func _process_sweep_active(delta: float) -> void:
	eq_bar_bot.global_position.x += 1180.0 * delta
	eq_bar_top.global_position.x -= 1180.0 * delta

	# Fondu de sortie propre aux limites de l'arène (jamais de rectangle coupé brutalement au bord !)
	var bot_fade: float = clampf(minf((eq_bar_bot.global_position.x - 100.0) / 140.0, (1500.0 - eq_bar_bot.global_position.x) / 140.0), 0.0, 1.0)
	var top_fade: float = clampf(minf((eq_bar_top.global_position.x - 100.0) / 140.0, (1500.0 - eq_bar_top.global_position.x) / 140.0), 0.0, 1.0)
	eq_bar_bot.modulate.a = bot_fade
	eq_bar_top.modulate.a = top_fade

	# Traînées d'énergie cinétique derrière les deux lames du '='
	trail_bot.clear_points()
	trail_bot.add_point(eq_bar_bot.global_position + Vector2(-42.0, 0.0))
	trail_bot.add_point(eq_bar_bot.global_position + Vector2(-290.0, 0.0))
	trail_bot.modulate.a = bot_fade * 0.85

	trail_top.clear_points()
	trail_top.add_point(eq_bar_top.global_position + Vector2(42.0, 0.0))
	trail_top.add_point(eq_bar_top.global_position + Vector2(290.0, 0.0))
	trail_top.modulate.a = top_fade * 0.85

	# Tension vibratoire des bras pendant le fauchage
	term_left.rotation = lerpf(term_left.rotation, -0.22, delta * 4.0)
	term_right.rotation = lerpf(term_right.rotation, 0.22, delta * 4.0)
	_update_tension_arcs(0.42)

	if _timer <= 0.0:
		eq_bar_bot.scale = Vector2.ONE
		eq_bar_top.scale = Vector2.ONE
		eq_bar_bot.modulate.a = 1.0
		eq_bar_top.modulate.a = 1.0
		trail_top.visible = false
		trail_bot.visible = false
		state = BossState.HOVER
		_timer = 0.78


# --- ATTAQUE 3 : CHARGE DE COMPENSATION (ÉQUILIBRE — PARABLE EN OR CHAMPAGNE !) ---

func _start_compensation_charge(side: int) -> void:
	state = BossState.COMP_PREP
	_timer = 0.48
	_active_term_side = side
	_active_term = term_left if side < 0 else term_right
	var hero_x: float = hero.global_position.x if is_instance_valid(hero) else 800.0
	_charge_dir = 1.0 if hero_x >= _active_term.global_position.x else -1.0
	if not _active_term.is_in_group("parryable"):
		_active_term.add_to_group("parryable")
	telegraph_line.visible = true


func _process_comp_prep(delta: float) -> void:
	var target_y: float = clampf(hero.global_position.y - 34.0 if is_instance_valid(hero) else floor_y - 46.0, 270.0, floor_y - 42.0)
	var windup_x: float = 220.0 if _charge_dir > 0.0 else 1380.0
	_active_term.position = _active_term.position.lerp(Vector2(windup_x, target_y), delta * 8.0)
	_active_term.rotation = lerpf(_active_term.rotation, -_charge_dir * 0.36, delta * 10.0)
	_active_term.scale = _active_term.scale.lerp(Vector2(1.18, 0.86), delta * 10.0)
	_active_term.modulate = Color(1.06, 0.98, 0.80, 1.0) # Or champagne parryable (jamais fluo)
	_update_tension_arcs(0.18)

	telegraph_line.clear_points()
	telegraph_line.add_point(_active_term.position)
	telegraph_line.add_point(Vector2(1420.0 if _charge_dir > 0.0 else 180.0, _active_term.position.y))
	telegraph_line.width = 3.0
	telegraph_line.default_color = Color(0.86, 0.74, 0.49, 0.52)
	if _timer <= 0.0:
		state = BossState.COMP_CHARGE
		_timer = 0.86
		telegraph_line.visible = false
		if juice and juice.audio:
			juice.audio.play_boss_sweep()


func _process_comp_charge(delta: float) -> void:
	_active_term.position.x += _charge_dir * 920.0 * delta
	_active_term.rotation = _charge_dir * 0.24
	if _active_term.position.x < 140.0 or _active_term.position.x > 1460.0 or _timer <= 0.0:
		if _active_term.is_in_group("parryable"):
			_active_term.remove_from_group("parryable")
		_active_term.modulate = Color.WHITE
		_active_term.scale = Vector2.ONE
		_active_term.rotation = 0.0
		tilt *= 0.35
		state = BossState.HOVER
		_timer = 0.78


# --- PHASE 2 : TRANSPOSITION AÉRIENNE & PIQUÉ DE LA COURONNE-DAGUE '2' ---

func _start_phase2_transposition() -> void:
	state = BossState.TRANSPOSE
	_timer = 1.15
	if not term_left.is_in_group("parryable"):
		term_left.add_to_group("parryable")
	if not term_right.is_in_group("parryable"):
		term_right.add_to_group("parryable")
	if juice and juice.audio:
		juice.audio.play_boss_transpose()

	var p_left: Vector2 = arena_center + Vector2(-268.0, 0.0)
	var p_right: Vector2 = arena_center + Vector2(268.0, 0.0)
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
	_transpose_tween = create_tween()
	_transpose_tween.set_parallel(true)
	_transpose_tween.tween_method(func(u: float) -> void:
		var arc_h: float = sin(u * PI) * 235.0
		term_left.position = p_left.lerp(p_right, u) + Vector2(0.0, -arc_h)
		term_right.position = p_right.lerp(p_left, u) + Vector2(0.0, arc_h * 0.65)
		term_left.rotation = u * TAU * 0.5
		term_right.rotation = -u * TAU * 0.5
		_update_tension_arcs(0.55)
	, 0.0, 1.0, 0.86).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_transpose_tween.chain().tween_callback(func() -> void:
		left_sign = -left_sign
		right_sign = -right_sign
		_refresh_term_sign_sprites()
		term_left.position = p_left
		term_right.position = p_right
		term_left.rotation = 0.0
		term_right.rotation = 0.0
		if term_left.is_in_group("parryable"):
			term_left.remove_from_group("parryable")
		if term_right.is_in_group("parryable"):
			term_right.remove_from_group("parryable")
		if juice:
			juice.trigger_shockwave(arena_center, 0.45, 0.045, 0.34, DomainRegistry.COLOR_GOLD)
			juice.add_camera_shake(0.45, Vector2.UP)
			juice.spawn_particles(get_parent(), term_left.global_position, "gold", Vector2.UP, 12)
			juice.spawn_particles(get_parent(), term_right.global_position, "gold", Vector2.UP, 12)
		if state == BossState.TRANSPOSE:
			state = BossState.HOVER
			_timer = 0.68
	)


func _process_satellite_harass(delta: float) -> void:
	_sat_dive_timer -= delta
	if not _sat_active:
		var t: float = Time.get_ticks_msec() * 0.0042
		sat_two.position = sat_two.position.lerp(arena_center + Vector2(cos(t) * 260.0, -185.0 + sin(t * 2.0) * 32.0), delta * 4.0)
		if is_instance_valid(hero):
			# Pointe la lance-couronne droit vers le héros avant de piquer !
			var aim: Vector2 = (hero.global_position + Vector2(0.0, -28.0) - sat_two.global_position).normalized()
			sat_two.rotation = lerp_angle(sat_two.rotation, aim.angle() - PI * 0.5, delta * 8.0)
		if _sat_dive_timer <= 0.0 and is_instance_valid(hero):
			_sat_active = true
			_sat_dive_timer = 1.15
			var to_h: Vector2 = (hero.global_position + Vector2(0.0, -28.0) - sat_two.global_position).normalized()
			_sat_vel = to_h * 620.0
			sat_two.rotation = to_h.angle() - PI * 0.5
			if not sat_two.is_in_group("parryable"):
				sat_two.add_to_group("parryable")
	else:
		sat_two.position += _sat_vel * delta
		if _sat_dive_timer <= 0.0 or sat_two.position.y > floor_y - 22.0 or sat_two.position.x < 110.0 or sat_two.position.x > 1490.0:
			_sat_active = false
			_sat_dive_timer = 2.6
			sat_two.rotation = 0.0
			if sat_two.is_in_group("parryable"):
				sat_two.remove_from_group("parryable")


# --- EFFONDREMENT VULNÉRABLE AU SOL (2.5s) ---

func _trigger_collapse() -> void:
	if state == BossState.COLLAPSED or state == BossState.DEFEATED:
		return
	# Coupe immédiatement tout tween de transposition en cours (zéro lutte entre tween et effondrement !)
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
		_transpose_tween = null
	state = BossState.COLLAPSED
	_timer = 2.5
	tilt = 0.0
	equilibrium_changed.emit(tilt)
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	trail_top.visible = false
	trail_bot.visible = false
	for p in [term_left, term_right, sat_two]:
		if p.is_in_group("parryable"):
			p.remove_from_group("parryable")
		p.modulate = Color.WHITE
	if juice:
		juice.trigger_hitstop(0.11, eq_center)
		juice.add_camera_shake(0.75, Vector2.DOWN)
		juice.trigger_shockwave(eq_center.global_position, 0.52, 0.060, 0.42, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 22)
		if juice.audio:
			juice.audio.play_boss_collapse()


func _process_collapsed(delta: float) -> void:
	eq_center.position = eq_center.position.lerp(Vector2(arena_center.x, floor_y - 44.0), delta * 7.5)
	eq_center.rotation = lerpf(eq_center.rotation, 0.24, delta * 6.0)
	eq_bar_top.position = eq_bar_top.position.lerp(Vector2(0.0, -24.0), delta * 8.0)
	eq_bar_bot.position = eq_bar_bot.position.lerp(Vector2(0.0, 24.0), delta * 8.0)
	eq_bar_top.modulate.a = 1.0
	eq_bar_bot.modulate.a = 1.0
	term_left.position = term_left.position.lerp(Vector2(arena_center.x - 210.0, floor_y - 40.0), delta * 7.5)
	term_right.position = term_right.position.lerp(Vector2(arena_center.x + 210.0, floor_y - 40.0), delta * 7.5)
	term_left.rotation = lerpf(term_left.rotation, -0.35, delta * 7.0)
	term_right.rotation = lerpf(term_right.rotation, 0.35, delta * 7.0)
	sat_two.position = sat_two.position.lerp(Vector2(arena_center.x, floor_y - 115.0), delta * 7.0)
	_update_tension_arcs(0.0)
	if _timer <= 0.0:
		if _pending_phase2_transposition:
			_pending_phase2_transposition = false
			_start_phase2_transposition()
		else:
			state = BossState.HOVER
			_timer = 0.65


func handle_part_hit(part: Area2D, side: int, damage: int, hit_dir: Vector2) -> void:
	if state == BossState.DEFEATED or state == BossState.ENTRY:
		return
	var mult: float = 1.45 if state == BossState.COLLAPSED else 1.0
	var final_dmg: int = int(roundf(float(damage) * mult))
	hp = maxi(0, hp - final_dmg)
	boss_hp_changed.emit(hp, max_hp, phase)

	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), part.global_position, "chalk", hit_dir, 10)

	if side != 0 and state != BossState.COLLAPSED:
		tilt = CombatMath.apply_equilibrium_hit(tilt, side, 0.24)
		_tilt_velocity += float(side) * 2.2
		equilibrium_changed.emit(tilt)
		if CombatMath.is_equilibrium_broken(tilt):
			_trigger_collapse()

	if phase == 1 and hp <= max_hp / 2 and hp > 0:
		phase = 2
		boss_hp_changed.emit(hp, max_hp, phase)
		# Si le coup vient aussi de déclencher un effondrement, on laisse d'abord la fenêtre de 2.5s se jouer !
		if state == BossState.COLLAPSED:
			_pending_phase2_transposition = true
		else:
			_start_phase2_transposition()

	if hp <= 0:
		_trigger_defeat()


func handle_part_parried(part: Area2D, _side: int) -> void:
	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_GOLD, 0.12)
	_trigger_collapse()


func handle_part_impulse(part: Area2D, side: int, prop: PropertySystem.PropertyType, hero_node: Node) -> void:
	if state == BossState.DEFEATED:
		return
	if prop == PropertySystem.PropertyType.NEGATE:
		var part_sign: int = left_sign if side < 0 else (right_sign if side > 0 else 1)
		if part_sign > 0 or part == sat_two:
			var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
			get_parent().add_child(burst)
			burst.trigger(part.global_position, juice, hero_node)
			handle_part_hit(part, side, 34, Vector2.UP)
			if state == BossState.COMP_CHARGE:
				_trigger_collapse()
		else:
			handle_part_hit(part, side, 20, Vector2.UP)
			_trigger_collapse()
	elif prop == PropertySystem.PropertyType.EQUAL:
		handle_part_hit(part, side, 24, Vector2.UP)
		_trigger_collapse()


func _check_hero_contact() -> void:
	if not is_instance_valid(hero) or _hit_cd > 0.0 or state == BossState.COLLAPSED or state == BossState.ENTRY:
		return
	var hero_center: Vector2 = hero.global_position + Vector2(0.0, -28.0)
	var danger_parts: Array[Area2D] = []
	if state == BossState.SLAM_FALL and is_instance_valid(_active_term):
		danger_parts.append(_active_term)
	elif state == BossState.SWEEP_ACTIVE:
		danger_parts.append(eq_bar_top)
		danger_parts.append(eq_bar_bot)
	elif state == BossState.COMP_CHARGE and is_instance_valid(_active_term):
		danger_parts.append(_active_term)
	if _sat_active:
		danger_parts.append(sat_two)

	for p in danger_parts:
		var rad: float = 95.0 if (p == eq_bar_top or p == eq_bar_bot) else 66.0
		var dy_lim: float = 32.0 if (p == eq_bar_top or p == eq_bar_bot) else 68.0
		if absf(hero_center.x - p.global_position.x) < rad and absf(hero_center.y - p.global_position.y) < dy_lim:
			_hit_cd = 0.72
			var kb_x: float = 1.0 if hero_center.x >= p.global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_x * 360.0, -260.0), p)
			return


func _refresh_term_sign_sprites() -> void:
	var ls: Sprite2D = term_left.get_node_or_null("SignSprite") as Sprite2D
	var rs: Sprite2D = term_right.get_node_or_null("SignSprite") as Sprite2D
	if ls:
		ls.texture = TEX_PLUS if left_sign > 0 else TEX_MINUS
	if rs:
		rs.texture = TEX_PLUS if right_sign > 0 else TEX_MINUS


func _trigger_defeat() -> void:
	_kill_active_tweens()
	state = BossState.DEFEATED
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	trail_top.visible = false
	trail_bot.visible = false
	_update_tension_arcs(0.0)
	for d in _sweep_waves:
		if is_instance_valid(d["node"]):
			(d["node"] as Node).queue_free()
	_sweep_waves.clear()

	if juice:
		juice.trigger_shockwave(eq_center.global_position, 0.72, 0.075, 0.55, DomainRegistry.COLOR_GOLD)
		juice.add_camera_shake(0.85, Vector2.UP)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 32)
		juice.spawn_particles(get_parent(), term_left.global_position, "chalk", Vector2.UP, 18)
		juice.spawn_particles(get_parent(), term_right.global_position, "chalk", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_victory_climax()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		boss_defeated.emit()
		queue_free()
	)
```

---

## `entities/mobs/mob_glyph.gd` — MobGlyph — Le Bélier-Somme (+) mêlée & Le Faucheur-Inverseur (−) distance + orbe parable

```gdscript
class_name MobGlyph
extends CharacterBody2D

## Entités articulées Voie A Sprint 1.5 (zéro croix plate, zéro pavé jaune fluo) :
##   - MobPlus  (+) : « Le Bélier-Somme » — croix-épée articulée avec 2 ailes-lames rétractiles
##   - MobMinus (−) : « Le Faucheur-Inverseur » — lame rapace obsidienne/champagne + anneau orbital
## Réagit physiquement à l'Impulsion 3C (inversion brutale de vitesse -> Wall-Slam / collision)
## et déclenche l'Annulation (= 0) au contact d'un signe opposé.

signal died(mob: MobGlyph)

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")
const MINUS_ORB_SCENE_PATH: String = "res://entities/vfx/MinusOrbProjectile.tscn"

@export var sign_value: int = 1 # +1 Le Bélier-Somme (mêlée), -1 Le Faucheur-Inverseur (distance)
@export var max_hp: int = 44
@export var move_speed: float = 175.0
@export var charge_speed: float = 545.0

enum State { IDLE, CHASE, TELEGRAPH, CHARGE, SHOOT_RECOVER, STUNNED, LAUNCHED }

var hp: int = 44
var state: State = State.CHASE
var juice: ArenaJuice
var hero: HeroController

var _state_timer: float = 0.0
var _charge_dir: float = -1.0
var _contact_cd: float = 0.0
var _launched_by: Node = null
var _annihilated: bool = false

@onready var body_pivot: Node2D = $BodyPivot
@onready var glyph_sprite: Sprite2D = $BodyPivot/GlyphSprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var telegraph_line: Line2D = $TelegraphLine

# Sous-pièces articulées (optionnelles selon le type de mob)
var _wing_left: Sprite2D = null
var _wing_right: Sprite2D = null
var _orbital_ring: Sprite2D = null


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("pogo_targets")
	hp = max_hp
	telegraph_line.visible = false
	_wing_left = body_pivot.get_node_or_null("WingLeft") as Sprite2D
	_wing_right = body_pivot.get_node_or_null("WingRight") as Sprite2D
	_orbital_ring = body_pivot.get_node_or_null("OrbitalRing") as Sprite2D
	_update_visual_tint()


func _physics_process(delta: float) -> void:
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	if not is_on_floor():
		velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)

	match state:
		State.IDLE, State.CHASE:
			_process_chase(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.CHARGE:
			_process_charge(delta)
		State.SHOOT_RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			body_pivot.rotation = lerpf(body_pivot.rotation, 0.0, delta * 8.0)
			if _state_timer <= 0.0:
				state = State.CHASE
				_state_timer = 1.45
				_update_visual_tint()
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE
				_update_visual_tint()
		State.LAUNCHED:
			_process_launched(delta)

	_animate_articulated_parts(delta)
	move_and_slide()
	_check_collisions_and_hero_contact()


func _animate_articulated_parts(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.005
	if sign_value > 0:
		# Le Bélier-Somme (+) : ailes-lames latérales qui respirent, se replient en télégraphie et claquent en charge
		if _wing_left and _wing_right:
			var target_ang: float = 0.0
			match state:
				State.CHASE, State.IDLE:
					target_ang = sin(t) * 0.12
				State.TELEGRAPH:
					# Se replie en arrière comme un arc/faucon avant de foncer
					target_ang = -0.58 * _charge_dir
				State.CHARGE:
					target_ang = 0.36 * _charge_dir
				State.STUNNED:
					target_ang = 0.48
				_:
					target_ang = 0.0
			_wing_left.rotation = lerpf(_wing_left.rotation, -target_ang, delta * 12.0)
			_wing_right.rotation = lerpf(_wing_right.rotation, target_ang, delta * 12.0)
	else:
		# Le Faucheur-Inverseur (−) : anneau orbital rotatif + inclinaison rapace de la lame
		if _orbital_ring:
			var spin_speed: float = 1.9
			if state == State.TELEGRAPH:
				spin_speed = 9.5
			elif state == State.CHARGE:
				spin_speed = 14.0
			elif state == State.STUNNED:
				spin_speed = 0.4
			_orbital_ring.rotation += delta * spin_speed
		var bob_y: float = sin(t * 1.1) * 4.5 if (state == State.CHASE or state == State.IDLE) else 0.0
		body_pivot.position.y = lerpf(body_pivot.position.y, -8.0 + bob_y, delta * 8.0)


func _process_chase(delta: float) -> void:
	if not is_instance_valid(hero):
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return
	var dx: float = hero.global_position.x - global_position.x
	var dist: float = absf(dx)
	var dir_x: float = 1.0 if dx >= 0.0 else -1.0

	if sign_value > 0:
		# Le Bélier-Somme (+) : charge agressive au corps-à-corps !
		velocity.x = move_toward(velocity.x, dir_x * move_speed, 1100.0 * delta)
		body_pivot.rotation = lerpf(body_pivot.rotation, dir_x * 0.14, delta * 8.0)
		if dist < 350.0 and _state_timer <= 0.0 and is_on_floor():
			_begin_telegraph(dir_x)
	else:
		# Le Faucheur-Inverseur (−) : skirmisher à distance — garde son écart et lance un orbe '−' parable !
		var desired_vx: float = 0.0
		if dist < 250.0:
			desired_vx = -dir_x * (move_speed * 0.95) # Recule souplement si le héros colle trop
		elif dist > 480.0:
			desired_vx = dir_x * (move_speed * 0.90) # Se rapproche à portée tactique
		velocity.x = move_toward(velocity.x, desired_vx, 1000.0 * delta)
		body_pivot.rotation = lerpf(body_pivot.rotation, dir_x * 0.16, delta * 8.0)
		if dist >= 190.0 and dist <= 580.0 and _state_timer <= 0.0 and is_on_floor():
			_begin_telegraph(dir_x)


func _begin_telegraph(dir_x: float) -> void:
	state = State.TELEGRAPH
	_charge_dir = dir_x
	_state_timer = 0.44 if sign_value > 0 else 0.50
	velocity.x = -dir_x * (115.0 if sign_value > 0 else 75.0)
	if anim_player and anim_player.has_animation("telegraph"):
		anim_player.play("telegraph")
	telegraph_line.visible = true
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2.ZERO)
	if sign_value > 0:
		telegraph_line.add_point(Vector2(dir_x * 320.0, 0.0))
	else:
		var aim_vec: Vector2 = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized() if is_instance_valid(hero) else Vector2(dir_x, 0.0)
		telegraph_line.add_point(aim_vec * 360.0)
	# Règle couleur universelle : Blanc craie = Positif (+), Or champagne = Négatif / Parable (−)
	telegraph_line.default_color = Color(0.92, 0.95, 1.0, 0.68) if sign_value > 0 else Color(0.88, 0.76, 0.50, 0.72)
	if not is_in_group("parryable"):
		add_to_group("parryable")


func _process_telegraph(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 820.0 * delta)
	body_pivot.rotation = lerpf(body_pivot.rotation, -_charge_dir * 0.34, delta * 12.0)
	if sign_value > 0:
		body_pivot.modulate = Color(1.18, 1.22, 1.28, 1.0)
	else:
		body_pivot.modulate = Color(1.06, 0.99, 0.84, 1.0)
		if is_instance_valid(hero):
			var aim_vec: Vector2 = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized()
			telegraph_line.clear_points()
			telegraph_line.add_point(Vector2.ZERO)
			telegraph_line.add_point(aim_vec * 360.0)
	if _state_timer <= 0.0:
		telegraph_line.visible = false
		if sign_value > 0:
			state = State.CHARGE
			_state_timer = 0.44
			velocity = Vector2(_charge_dir * charge_speed, -130.0)
			if anim_player and anim_player.has_animation("charge"):
				anim_player.play("charge")
		else:
			_fire_minus_orb()
			if is_in_group("parryable"):
				remove_from_group("parryable")
			state = State.SHOOT_RECOVER
			_state_timer = 0.36


func _fire_minus_orb() -> void:
	var scene_res: PackedScene = load(MINUS_ORB_SCENE_PATH) as PackedScene
	if scene_res == null or get_parent() == null:
		return
	var orb: MinusOrbProjectile = scene_res.instantiate() as MinusOrbProjectile
	get_parent().add_child(orb)
	var aim_dir: Vector2 = Vector2(_charge_dir, 0.0)
	if is_instance_valid(hero):
		aim_dir = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized()
	orb.global_position = global_position + aim_dir * 34.0
	orb.launch(aim_dir, juice, self, hero, 350.0)
	velocity.x = -_charge_dir * 120.0
	if juice:
		juice.spawn_particles(get_parent(), orb.global_position, "gold", aim_dir, 8)
		if juice.audio:
			juice.audio.play_slash(1)


func _process_charge(delta: float) -> void:
	velocity.x = lerpf(velocity.x, _charge_dir * charge_speed, delta * 6.0)
	body_pivot.rotation = _charge_dir * 0.26
	if _state_timer <= 0.0 or is_on_wall():
		if is_in_group("parryable"):
			remove_from_group("parryable")
		state = State.CHASE
		_state_timer = 1.05
		_update_visual_tint()


func _process_launched(delta: float) -> void:
	body_pivot.rotation += signf(velocity.x) * delta * 14.0
	if _state_timer <= 0.0 or absf(velocity.x) < 120.0:
		state = State.STUNNED
		_state_timer = 0.65
		_update_visual_tint()


func _check_collisions_and_hero_contact() -> void:
	# 1. Wall-Slam après inversion de vitesse 3C
	if state == State.LAUNCHED and is_on_wall():
		var impact_speed: float = absf(get_last_motion().x / maxf(0.001, get_physics_process_delta_time()))
		var wall_n: Vector2 = get_wall_normal()
		if impact_speed >= CombatMath.WALL_SLAM_SPEED_THRESHOLD * 0.55 or absf(velocity.x) < 40.0:
			velocity = Vector2(wall_n.x * 340.0, -240.0)
			state = State.STUNNED
			_state_timer = 0.95
			if juice:
				juice.trigger_hitstop(0.075, body_pivot)
				juice.add_camera_shake(0.55, -wall_n)
				juice.spawn_particles(get_parent(), global_position, "chalk", wall_n, 18)
				juice.pulse_impact_grid(global_position, 0.9)
				if juice.audio:
					juice.audio.play_wall_slam()
			_apply_damage(CombatMath.WALL_SLAM_DAMAGE, wall_n * 240.0)
			return

	# 2. Collision mob-contre-mob en projection inversée -> Annulation (= 0) si signes opposés !
	if state == State.LAUNCHED:
		for other in get_tree().get_nodes_in_group("enemies"):
			if other == self or not is_instance_valid(other) or not (other is MobGlyph):
				continue
			var om: MobGlyph = other as MobGlyph
			if om.global_position.distance_to(global_position) <= 68.0:
				if CombatMath.is_annihilation_pair(sign_value, om.sign_value):
					_trigger_annihilation((global_position + om.global_position) * 0.5, om)
					return
				else:
					om.take_hero_hit(20, velocity.normalized(), _launched_by)
					velocity.x = -velocity.x * 0.45
					state = State.STUNNED
					_state_timer = 0.7
					return

	# 3. Contact avec le héros (parable 3A)
	if is_instance_valid(hero) and _contact_cd <= 0.0 and state != State.STUNNED and state != State.LAUNCHED:
		if hero.global_position.distance_to(global_position) <= 50.0:
			_contact_cd = 0.65
			var kb_dir: float = 1.0 if hero.global_position.x >= global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_dir * 320.0, -240.0), self)


func get_absorbable_property() -> PropertySystem.PropertyType:
	return PropertySystem.PropertyType.NEGATE if sign_value < 0 else PropertySystem.PropertyType.EQUAL


func on_parried(hero_node: Node) -> void:
	if is_in_group("parryable"):
		remove_from_group("parryable")
	telegraph_line.visible = false
	state = State.STUNNED
	_state_timer = 1.25
	var push: float = 1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0
	velocity = Vector2(push * 380.0, -190.0)
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.10)


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	if state == State.TELEGRAPH:
		telegraph_line.visible = false
	var kb := Vector2(hit_dir.x * 320.0, -180.0 if hit_dir.y == 0.0 else -90.0)
	_apply_damage(damage, kb)
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), global_position, "chalk", hit_dir, 10)


func take_shared_equality_damage(damage: int) -> void:
	_apply_damage(damage, Vector2(0.0, -120.0))
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.08)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE:
		if sign_value > 0 and (hp <= int(float(max_hp) * 0.65) or state == State.STUNNED):
			_trigger_annihilation(global_position, null, hero_node)
			return
		telegraph_line.visible = false
		if is_in_group("parryable"):
			remove_from_group("parryable")
		var away_x: float = dir.x if absf(dir.x) > 0.1 else (1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0)
		velocity = CombatMath.compute_velocity_inversion(velocity, away_x, 860.0)
		state = State.LAUNCHED
		_state_timer = 0.85
		_launched_by = hero_node
		body_pivot.modulate = Color(1.06, 0.98, 0.80, 1.0)
		if juice:
			juice.trigger_hitstop(0.08, body_pivot)
			juice.add_camera_shake(0.45, velocity)
			juice.trigger_shockwave(global_position, 0.30, 0.036, 0.25, DomainRegistry.COLOR_GOLD)
			juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.10)
			juice.spawn_particles(get_parent(), global_position, "gold", velocity, 14)
	elif prop == PropertySystem.PropertyType.EQUAL:
		state = State.STUNNED
		_state_timer = 1.3
		_apply_damage(16, Vector2(dir.x * 260.0, -180.0))
		if juice:
			juice.trigger_shockwave(global_position, 0.34, 0.04, 0.28, DomainRegistry.COLOR_CHALK)


func apply_annihilation_blast(damage: int, knockback: Vector2) -> void:
	if _annihilated:
		return
	_apply_damage(damage, knockback)


func _trigger_annihilation(center_pos: Vector2, partner: MobGlyph = null, hero_node: Node = null) -> void:
	if _annihilated:
		return
	_annihilated = true
	if is_instance_valid(partner):
		partner._annihilated = true
	var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
	get_parent().add_child(burst)
	burst.trigger(center_pos, juice, hero_node if hero_node else hero)
	if is_instance_valid(partner):
		partner._die()
	_die()


func _apply_damage(amount: int, kb: Vector2) -> void:
	hp -= amount
	velocity = kb
	if anim_player and anim_player.has_animation("hurt"):
		anim_player.stop()
		anim_player.play("hurt")
	if hp <= 0:
		_die()


func _die() -> void:
	if juice:
		juice.spawn_particles(get_parent(), global_position, "chalk", Vector2.UP, 16)
		juice.spawn_particles(get_parent(), global_position, "ink", Vector2.UP, 10)
	died.emit(self)
	queue_free()


func _update_visual_tint() -> void:
	if sign_value < 0:
		body_pivot.modulate = Color(1.02, 0.96, 0.86, 1.0)
		glow_sprite.modulate = Color(0.86, 0.74, 0.49, 0.28)
	else:
		# Mob '+' strictement BLANC CRAIE lumineux (zéro teinte dorée)
		body_pivot.modulate = Color(1.12, 1.15, 1.22, 1.0)
		glow_sprite.modulate = Color(0.88, 0.93, 1.0, 0.28)
```

---

## `entities/vfx/minus_orb_projectile.gd` — MinusOrbProjectile — Projectile − parable 3A, renvoyable par Construction = et Annulation = 0

```gdscript
class_name MinusOrbProjectile
extends Area2D

## Projectile '−' lent et parable lancé par Le Faucheur-Inverseur (−).
## Interactions systémiques (5C) :
##   - Parable (3A) : absorbe [ − ] dans le noyau du héros et renvoie l'orbe vers les ennemis !
##   - Renvoyable par la Construction '=' (3B) : rebondit vers les ennemis en mode allié !
##   - Pogo-bounçable par le haut !
##   - S'il est renvoyé et touche un mob '+' -> déclenche immédiatement l'Annulation (= 0) !

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")

var velocity: Vector2 = Vector2(-340.0, 0.0)
var reflected: bool = false
var lifetime: float = 4.2
var juice: ArenaJuice
var source_mob: Node = null
var hero_ref: Node = null
var _dead: bool = false

@onready var orb_sprite: Sprite2D = $OrbSprite
@onready var ring_sprite: Sprite2D = $RingSprite


func launch(dir: Vector2, arena_juice: ArenaJuice, shooter: Node, target_hero: Node, speed: float = 345.0) -> void:
	velocity = (dir.normalized() if dir.length_squared() > 0.01 else Vector2.LEFT) * speed
	juice = arena_juice
	source_mob = shooter
	hero_ref = target_hero
	reflected = false


func _ready() -> void:
	add_to_group("parryable")
	add_to_group("pogo_targets")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	global_position += velocity * delta
	if ring_sprite:
		ring_sprite.rotation += delta * (12.0 if reflected else 5.0)
	if orb_sprite:
		orb_sprite.rotation = velocity.angle()
	lifetime -= delta
	if lifetime <= 0.0 or global_position.x < 50.0 or global_position.x > 1550.0 or global_position.y < 10.0 or global_position.y > 700.0:
		_destroy()


func get_absorbable_property() -> PropertySystem.PropertyType:
	return PropertySystem.PropertyType.NEGATE


func on_parried(hero_node: Node) -> void:
	hero_ref = hero_node
	_reflect_toward_enemies()


func reflect_from_equality(_eq_pos: Vector2) -> void:
	if reflected:
		return
	_reflect_toward_enemies()


func _reflect_toward_enemies() -> void:
	reflected = true
	lifetime = 2.4
	if is_in_group("parryable"):
		remove_from_group("parryable")
	# Vise l'ennemi le plus proche (ou inverse purement le vecteur vitesse)
	var target_dir: Vector2 = -velocity.normalized()
	var best_dist: float = 1e9
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			var d: float = (e as Node2D).global_position.distance_to(global_position)
			if d < best_dist:
				best_dist = d
				target_dir = ((e as Node2D).global_position - global_position).normalized()
	velocity = target_dir * 720.0
	if orb_sprite:
		orb_sprite.modulate = Color(1.22, 1.24, 1.30, 1.0)
	if ring_sprite:
		ring_sprite.modulate = Color(1.15, 1.04, 0.78, 1.0)


func on_pogo_hit() -> void:
	# Rebond pogo sur le projectile : le dévie vers le bas ou le détruit en éclats or champagne
	if juice:
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.DOWN, 10)
	_destroy()


func _on_body_entered(body: Node) -> void:
	if _dead:
		return
	if not reflected:
		if body is HeroController:
			var parried: bool = (body as HeroController).receive_enemy_hit(1, Vector2(signf(velocity.x) * 280.0, -200.0), self)
			if not parried:
				_destroy()
		elif body is TileMapLayer or (body is StaticBody2D and not body.is_in_group("constructs")):
			if juice:
				juice.spawn_particles(get_parent(), global_position, "gold", -velocity, 8)
			_destroy()
	else:
		# Projectile '−' renvoyé contre les ennemis !
		if body is MobGlyph:
			var mob := body as MobGlyph
			if mob.sign_value > 0:
				# Orbe '−' renvoyé sur Mob '+' -> Annulation (= 0) immédiate !
				var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
				get_parent().add_child(burst)
				burst.trigger(mob.global_position, juice, hero_ref)
				mob.call("_die")
			else:
				mob.take_hero_hit(26, velocity.normalized(), hero_ref)
			_destroy()
		elif body is TileMapLayer or (body is StaticBody2D and not body.is_in_group("constructs")):
			if juice:
				juice.spawn_particles(get_parent(), global_position, "gold", -velocity, 10)
			_destroy()


func _on_area_entered(area: Area2D) -> void:
	if _dead or not reflected:
		return
	if area.has_method("apply_impulse_property"):
		area.call("apply_impulse_property", PropertySystem.PropertyType.NEGATE, velocity.normalized(), hero_ref)
		_destroy()


func _destroy() -> void:
	if _dead:
		return
	_dead = true
	queue_free()
```

---

## `core/property_system.gd` — PropertySystem — Noyau losange persistant 3A, Résonance, Impulsion 3C, Construction 3B

```gdscript
class_name PropertySystem
extends RefCounted

## État pur du noyau losange du héros (Parade/Absorption 3A, Impulsion 3C, Construction 3B).

enum PropertyType {
	NONE,
	NEGATE, # − (Inversion de vecteur vitesse / Annulation = 0)
	EQUAL,  # = (Propagation / Stabilisation d'équilibre)
}

signal property_changed(new_prop: PropertyType)
signal resonance_changed(value: float, max_value: float)

const MAX_RESONANCE: float = 100.0
const CONSTRUCT_COST: float = 100.0

var held_property: PropertyType = PropertyType.NONE
var resonance: float = 0.0
var active_domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA


func absorb_property(prop: PropertyType, bonus_resonance: float = 22.0) -> void:
	if prop == PropertyType.NONE:
		return
	held_property = prop
	property_changed.emit(held_property)
	add_resonance(bonus_resonance)


func has_property() -> bool:
	return held_property != PropertyType.NONE


func consume_property() -> PropertyType:
	var prop: PropertyType = held_property
	if held_property != PropertyType.NONE:
		held_property = PropertyType.NONE
		property_changed.emit(held_property)
	return prop


func add_resonance(amount: float) -> void:
	var next_val: float = clampf(resonance + amount, 0.0, MAX_RESONANCE)
	if not is_equal_approx(next_val, resonance):
		resonance = next_val
		resonance_changed.emit(resonance, MAX_RESONANCE)


func can_construct() -> bool:
	return resonance >= CONSTRUCT_COST - 0.01


func spend_construct() -> bool:
	if not can_construct():
		return false
	resonance = 0.0
	resonance_changed.emit(resonance, MAX_RESONANCE)
	return true


func reset() -> void:
	held_property = PropertyType.NONE
	resonance = 0.0
	property_changed.emit(held_property)
	resonance_changed.emit(resonance, MAX_RESONANCE)


static func property_symbol(prop: PropertyType) -> String:
	match prop:
		PropertyType.NEGATE:
			return "−"
		PropertyType.EQUAL:
			return "="
		_:
			return ""
```

---

## `core/combat_math.gd` — CombatMath — Annulation = 0, inversion vectorielle, équilibre du boss

```gdscript
class_name CombatMath
extends RefCounted

## Règles mathématiques pures du combat : inversion physique de vitesse, Annulation (= 0) et équilibre du Boss.

const EQUILIBRIUM_BREAK_THRESHOLD: float = 1.0
const ANNIHILATION_RADIUS: float = 210.0
const ANNIHILATION_DAMAGE: int = 38
const ANNIHILATION_RESONANCE_BONUS: float = 42.0
const WALL_SLAM_SPEED_THRESHOLD: float = 420.0
const WALL_SLAM_DAMAGE: int = 24


static func is_annihilation_pair(sign_a: int, sign_b: int) -> bool:
	## Deux signes opposés (+1 et -1) déclenchent l'Annulation (= 0).
	return sign_a != 0 and sign_b != 0 and (sign_a + sign_b == 0)


static func compute_velocity_inversion(current_vel: Vector2, away_from_hero_x: float, min_launch_speed: float = 780.0) -> Vector2:
	## Appliquer '−' sur un mob qui fonce inverse brutalement son vecteur vitesse
	## et le projette s'écraser contre le mur ou dans un autre mob.
	var inverted := Vector2(-current_vel.x * 1.65, -absf(current_vel.y) * 0.45 - 150.0)
	if absf(inverted.x) < min_launch_speed:
		var dir_x: float = signf(inverted.x)
		if is_zero_approx(dir_x):
			dir_x = 1.0 if away_from_hero_x >= 0.0 else -1.0
		inverted.x = dir_x * min_launch_speed
	inverted.x = clampf(inverted.x, -1180.0, 1180.0)
	inverted.y = clampf(inverted.y, -420.0, -90.0)
	return inverted


static func apply_equilibrium_hit(current_tilt: float, hit_side: int, impulse: float) -> float:
	## hit_side = -1 (gauche / +x) fait pencher à gauche (-), +1 (droite / −a) penche à droite (+).
	return clampf(current_tilt + float(hit_side) * impulse, -1.25, 1.25)


static func is_equilibrium_broken(tilt: float) -> bool:
	return absf(tilt) >= EQUILIBRIUM_BREAK_THRESHOLD


static func decay_equilibrium(tilt: float, rate: float, delta: float) -> float:
	return move_toward(tilt, 0.0, rate * delta)
```

---

## `core/domain_registry.gd` — DomainRegistry — Registre 4 domaines fondateurs + palette 1C + gammes 7C

```gdscript
class_name DomainRegistry
extends RefCounted

## Registre extensible des domaines mathématiques (Palette 1C + Gammes musicales 7C).

enum DomainId {
	ORIGIN,
	ALGEBRA,
	GEOMETRY,
	SEQUENCES,
	ANALYSIS,
}

const COLOR_OBSIDIAN: Color = Color(0.02745, 0.03529, 0.05882, 1.0) # #07090F
const COLOR_CHALK: Color = Color(0.94902, 0.96078, 0.98039, 1.0)    # #F2F5FA
const COLOR_GOLD: Color = Color(0.90196, 0.77647, 0.47843, 1.0)     # #E6C67A

const DOMAINS: Dictionary = {
	DomainId.ORIGIN: {
		"name": "L'Origine",
		"accent": Color(0.90196, 0.92549, 0.96078, 1.0), # #E6ECF5
		"scale_midi": [60, 62, 67, 69, 72, 74, 79],
		"drone_midi": [48, 55],
	},
	DomainId.ALGEBRA: {
		"name": "Algèbre",
		"accent": Color(0.90196, 0.77647, 0.47843, 1.0), # #E6C67A (Or pâle)
		"scale_midi": [62, 64, 66, 69, 71, 74, 76, 78, 81], # D major pentatonic / Lydian hint
		"drone_midi": [50, 57], # D3 + A3 soft fifth
	},
	DomainId.GEOMETRY: {
		"name": "Géométrie",
		"accent": Color(0.43137, 0.77647, 0.90196, 1.0), # #6EC6E6
		"scale_midi": [64, 66, 67, 71, 74, 76, 78],
		"drone_midi": [52, 59],
	},
	DomainId.SEQUENCES: {
		"name": "Suites",
		"accent": Color(0.87843, 0.51765, 0.42353, 1.0), # #E0846C
		"scale_midi": [65, 67, 69, 72, 74, 77, 81],
		"drone_midi": [53, 60],
	},
	DomainId.ANALYSIS: {
		"name": "Analyse",
		"accent": Color(0.43137, 0.83922, 0.65882, 1.0), # #6ED6A8
		"scale_midi": [60, 64, 67, 71, 74, 76, 79],
		"drone_midi": [48, 55],
	},
}


static func get_accent(domain: DomainId) -> Color:
	return DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["accent"]


static func midi_to_hz(midi_note: float) -> float:
	return 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)


static func get_scale_hz(domain: DomainId) -> PackedFloat32Array:
	var midi_list: Array = DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["scale_midi"]
	var out := PackedFloat32Array()
	for m in midi_list:
		out.append(midi_to_hz(float(m)))
	return out


static func get_drone_hz(domain: DomainId) -> PackedFloat32Array:
	var midi_list: Array = DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["drone_midi"]
	var out := PackedFloat32Array()
	for m in midi_list:
		out.append(midi_to_hz(float(m)))
	return out
```

---

## `core/arena_juice.gd` — ArenaJuice — Hitstop temps réel wall-clock (real_delta), flash lambda-safe, camera shake, shockwave

```gdscript
class_name ArenaJuice
extends Node

## Gestionnaire central du game feel (Patch 1.5b) :
## - Hitstop calibré en TEMPS RÉEL (wall-clock usec, indépendant de Engine.time_scale !)
## - Micro-vibration sur cible + trauma camera shake directionnel + lookahead borné à l'arène
## - Shader shockwave plein écran, flash blanc 2 frames lambda-safe (lié au nœud cible) et GPUParticles2D.

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const TEX_CHALK_SHARD: Texture2D = preload("res://assets/sprites/vfx/particle_chalk_shard.png")
const TEX_INK_DROP: Texture2D = preload("res://assets/sprites/vfx/particle_ink_drop.png")
const TEX_SPARK_GOLD: Texture2D = preload("res://assets/sprites/vfx/particle_spark_gold.png")

var camera: Camera2D
var shockwave_rect: ColorRect
var bg_rect: ColorRect
var audio: MathAudioEngine

var _trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _hitstop_timer: float = 0.0
var _last_wall_usec: int = 0
var _shake_target: Node2D = null
var _shake_target_base_pos: Vector2 = Vector2.ZERO
var _shockwave_tween: Tween = null
var _impact_strength: float = 0.0
var _focus_target: float = 0.0
var _focus_current: float = 0.0
var _lookahead_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_wall_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	clear_hitstop()
	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	_shockwave_tween = null


func setup(cam: Camera2D, shock_rect: ColorRect, bg: ColorRect, audio_engine: MathAudioEngine) -> void:
	camera = cam
	shockwave_rect = shock_rect
	bg_rect = bg
	audio = audio_engine


func clear_hitstop() -> void:
	_hitstop_timer = 0.0
	Engine.time_scale = 1.0
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_shake_target = null


func _process(delta: float) -> void:
	# Temps réel wall-clock (insensible à Engine.time_scale = 0.03 -> 36 ms = exactement 36 ms !)
	var now_usec: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now_usec - _last_wall_usec) * 0.000001, 0.0, 0.1)
	_last_wall_usec = now_usec

	if get_tree().paused:
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= real_delta
		if is_instance_valid(_shake_target):
			_shake_target.position = _shake_target_base_pos + Vector2(
				randf_range(-3.0, 3.0),
				randf_range(-2.4, 2.4)
			)
		if _hitstop_timer <= 0.0:
			clear_hitstop()

	# Trauma directional camera shake (calibré sur real_delta pour rester nerveux)
	if is_instance_valid(camera):
		if _trauma > 0.001:
			_trauma = maxf(0.0, _trauma - real_delta * 2.6)
			var sq: float = _trauma * _trauma
			var jitter := Vector2(
				randf_range(-1.0, 1.0) * 14.0 * sq,
				randf_range(-1.0, 1.0) * 14.0 * sq
			)
			var kick: Vector2 = _shake_dir * (11.0 * sq)
			var raw_off: Vector2 = _lookahead_offset + jitter + kick
			if camera.global_position.x < 740.0:
				raw_off.x = maxf(0.0, raw_off.x)
			elif camera.global_position.x > 860.0:
				raw_off.x = minf(0.0, raw_off.x)
			camera.offset = raw_off
		else:
			camera.offset = camera.offset.lerp(_lookahead_offset, minf(1.0, delta * 10.0))

	_focus_current = lerpf(_focus_current, _focus_target, minf(1.0, real_delta * 2.2))
	_impact_strength = maxf(0.0, _impact_strength - real_delta * 1.9)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("focus_amount", _focus_current)
		mat.set_shader_parameter("impact_strength", _impact_strength)
		mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)


func update_hero_tracking(hero_world_pos: Vector2, look_dir_x: float, delta: float) -> void:
	var raw_look_x: float = look_dir_x * 42.0
	if hero_world_pos.x < 740.0:
		raw_look_x = maxf(0.0, raw_look_x)
	elif hero_world_pos.x > 860.0:
		raw_look_x = minf(0.0, raw_look_x)
	var target_look := Vector2(raw_look_x, -14.0)
	_lookahead_offset = _lookahead_offset.lerp(target_look, minf(1.0, delta * 4.5))
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("hero_uv", Vector2(
			clampf(hero_world_pos.x / 1600.0, 0.0, 1.0),
			clampf(hero_world_pos.y / 760.0, 0.0, 1.0)
		))


func set_combat_focus(active: bool) -> void:
	_focus_target = 1.0 if active else 0.0


func trigger_hitstop(duration_sec: float, target_visual: Node2D = null) -> void:
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_hitstop_timer = maxf(_hitstop_timer, duration_sec)
	Engine.time_scale = 0.03
	if is_instance_valid(target_visual):
		_shake_target = target_visual
		_shake_target_base_pos = target_visual.position


func add_camera_shake(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if direction.length_squared() > 0.01:
		_shake_dir = direction.normalized()
	else:
		_shake_dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()


func pulse_impact_grid(world_pos: Vector2, strength: float = 1.0) -> void:
	_impact_strength = clampf(maxf(_impact_strength, strength), 0.0, 1.0)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("impact_uv", Vector2(
			clampf(world_pos.x / 1600.0, 0.0, 1.0),
			clampf(world_pos.y / 760.0, 0.0, 1.0)
		))


func trigger_shockwave(world_pos: Vector2, max_radius: float = 0.42, force: float = 0.055,
		duration: float = 0.36, tint: Color = DomainRegistry.COLOR_CHALK) -> void:
	pulse_impact_grid(world_pos, 1.0)
	if not is_instance_valid(shockwave_rect) or not (shockwave_rect.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = shockwave_rect.material as ShaderMaterial
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var screen_pos: Vector2 = vp.get_canvas_transform() * world_pos
	var vp_size: Vector2 = vp.get_visible_rect().size
	var uv_center := Vector2(
		clampf(screen_pos.x / maxf(1.0, vp_size.x), 0.05, 0.95),
		clampf(screen_pos.y / maxf(1.0, vp_size.y), 0.05, 0.95)
	)
	mat.set_shader_parameter("center", uv_center)
	mat.set_shader_parameter("ring_tint", tint)
	mat.set_shader_parameter("radius", 0.01)
	mat.set_shader_parameter("force", force)
	shockwave_rect.visible = true

	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	# Bind tween directly to shockwave_rect + use WeakRef (zero freed-lambda errors!)
	var weak_rect: WeakRef = weakref(shockwave_rect)
	_shockwave_tween = shockwave_rect.create_tween()
	_shockwave_tween.set_parallel(true)
	_shockwave_tween.tween_method(func(r: float) -> void:
		mat.set_shader_parameter("radius", r)
	, 0.01, max_radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_shockwave_tween.tween_method(func(f: float) -> void:
		mat.set_shader_parameter("force", f)
	, force, 0.0, duration).set_ease(Tween.EASE_IN)
	_shockwave_tween.chain().tween_callback(func() -> void:
		var sr: Variant = weak_rect.get_ref()
		if sr is CanvasItem:
			(sr as CanvasItem).visible = false
	)


static func ensure_flash_material(canvas_item: CanvasItem) -> ShaderMaterial:
	if canvas_item.material is ShaderMaterial:
		var existing: ShaderMaterial = canvas_item.material as ShaderMaterial
		if existing.shader == HIT_FLASH_SHADER:
			return existing
	var mat := ShaderMaterial.new()
	mat.shader = HIT_FLASH_SHADER
	mat.set_shader_parameter("flash_amount", 0.0)
	canvas_item.material = mat
	return mat


func flash_node(canvas_item: CanvasItem, color: Color = DomainRegistry.COLOR_CHALK, duration: float = 0.065) -> void:
	if not is_instance_valid(canvas_item) or not canvas_item.is_inside_tree():
		return
	var mat: ShaderMaterial = ensure_flash_material(canvas_item)
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash_amount", 1.0)
	# Tween lié directement au canvas_item (s'autodétruit si la cible meurt -> ZÉRO Lambda capture freed!)
	var tw := canvas_item.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(mat, "shader_parameter/flash_amount", 0.0, 0.01)


func spawn_particles(parent: Node, world_pos: Vector2, kind: String, direction: Vector2 = Vector2.UP, count: int = 12) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := GPUParticles2D.new()
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.z_index = 25

	var mat := ParticleProcessMaterial.new()
	var dir_n: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.UP
	mat.direction = Vector3(dir_n.x, dir_n.y, 0.0)

	match kind:
		"chalk":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.38
			mat.spread = 48.0
			mat.initial_velocity_min = 160.0
			mat.initial_velocity_max = 420.0
			mat.gravity = Vector3(0.0, 680.0, 0.0)
			mat.scale_min = 0.14
			mat.scale_max = 0.28
			mat.color = Color(1.12, 1.15, 1.20, 1.0)
		"gold":
			p.texture = TEX_SPARK_GOLD
			p.lifetime = 0.48
			mat.spread = 180.0
			mat.initial_velocity_min = 90.0
			mat.initial_velocity_max = 320.0
			mat.gravity = Vector3(0.0, 120.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.34
			mat.color = Color(1.06, 0.95, 0.68, 1.0)
		"dust":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.28
			mat.spread = 75.0
			mat.initial_velocity_min = 50.0
			mat.initial_velocity_max = 150.0
			mat.gravity = Vector3(0.0, 260.0, 0.0)
			mat.scale_min = 0.09
			mat.scale_max = 0.17
			mat.color = Color(0.85, 0.89, 0.96, 0.65)
		_:
			p.texture = TEX_INK_DROP
			p.lifetime = 0.44
			mat.spread = 60.0
			mat.initial_velocity_min = 120.0
			mat.initial_velocity_max = 310.0
			mat.gravity = Vector3(0.0, 760.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.30
			mat.color = Color(0.95, 0.97, 1.0, 0.95)

	p.process_material = mat
	parent.add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(p.lifetime + 0.25)
	tw.tween_callback(p.queue_free)
```

---

## `arenas/arena_combat_lab.gd` — ArenaCombatLab — Arène unique, Menu Pause (Échap), nettoyage hitstop & projectiles

```gdscript
class_name ArenaCombatLab
extends Node2D

## Sprint 1 : « L'Arène Pure » (1600x760 avec caméra fluide 1280x720).
## Zéro écran titre, zéro Carnet, zéro sauvegarde : du gameplay pur et immédiat.
## [F1] Vague de 2 mobs physiques (+ / −) · [F2] Lancer le Boss L'Équation Souveraine · [R] Réinitialiser.

const MOB_PLUS_SCENE: PackedScene = preload("res://entities/mobs/MobPlus.tscn")
const MOB_MINUS_SCENE: PackedScene = preload("res://entities/mobs/MobMinus.tscn")
const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@onready var hero: HeroController = $Entities/Hero
@onready var camera: Camera2D = $Entities/Hero/Camera2D
@onready var entities_layer: Node2D = $Entities
@onready var juice: ArenaJuice = $ArenaJuice
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var bg_rect: ColorRect = $BackgroundLayer/BgVoidRect
@onready var shockwave_rect: ColorRect = $PostFXLayer/ShockwaveRect

# HUD minimaliste diégétique
@onready var hp_label: Label = $HudLayer/TopLeft/HpPips
@onready var prop_badge: Label = $HudLayer/TopLeft/PropBadge
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var status_banner: Label = $HudLayer/StatusBanner
@onready var pause_menu: Control = $HudLayer/PauseMenu

var _active_boss: BossSovereignEquation = null
var _hero_spawn: Vector2 = Vector2(360.0, 610.0)
var _banner_timer: float = 0.0
var _is_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Entities.process_mode = Node.PROCESS_MODE_PAUSABLE
	juice.setup(camera, shockwave_rect, bg_rect, audio)
	hero.juice = juice
	hero.hp_changed.connect(_on_hero_hp_changed)
	hero.hero_died.connect(_on_hero_died)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)

	boss_hud.visible = false
	shockwave_rect.visible = false
	pause_menu.visible = false
	_wire_pause_menu_buttons()
	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(0.0, PropertySystem.MAX_RESONANCE)

	# Démarre avec 2 mobs prêts à droite de l'arène pour tester mouvement + courbe + combat immédiatement !
	call_deferred("spawn_mob_wave")


func _wire_pause_menu_buttons() -> void:
	var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
	var btn_mobs: Button = pause_menu.get_node_or_null("Card/Buttons/BtnMobs") as Button
	var btn_boss: Button = pause_menu.get_node_or_null("Card/Buttons/BtnBoss") as Button
	var btn_reset: Button = pause_menu.get_node_or_null("Card/Buttons/BtnReset") as Button
	var btn_quit: Button = pause_menu.get_node_or_null("Card/Buttons/BtnQuit") as Button
	if btn_resume:
		btn_resume.pressed.connect(func() -> void: set_paused(false))
	if btn_mobs:
		btn_mobs.pressed.connect(func() -> void:
			set_paused(false)
			spawn_mob_wave()
		)
	if btn_boss:
		btn_boss.pressed.connect(func() -> void:
			set_paused(false)
			spawn_boss()
		)
	if btn_reset:
		btn_reset.pressed.connect(func() -> void:
			set_paused(false)
			reset_arena()
		)
	if btn_quit:
		btn_quit.pressed.connect(func() -> void:
			get_tree().paused = false
			get_tree().quit(0)
		)


func set_paused(paused: bool) -> void:
	if juice:
		juice.clear_hitstop()
	_is_paused = paused
	get_tree().paused = paused
	pause_menu.visible = paused
	if paused:
		var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
		if btn_resume:
			btn_resume.grab_focus()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause_menu"):
		set_paused(not _is_paused)
		return
	if _is_paused:
		return
	if Input.is_action_just_pressed("debug_spawn_mobs"):
		spawn_mob_wave()
	elif Input.is_action_just_pressed("debug_spawn_boss"):
		spawn_boss()
	elif Input.is_action_just_pressed("debug_reset"):
		reset_arena()
	elif Input.is_action_just_pressed("toggle_help"):
		var hint: Control = $HudLayer/ControlsHint
		hint.visible = not hint.visible

	if _banner_timer > 0.0:
		_banner_timer -= delta
		status_banner.modulate.a = clampf(_banner_timer * 1.4, 0.0, 1.0)
	else:
		status_banner.visible = false


func _clear_enemies() -> void:
	if is_instance_valid(_active_boss):
		_active_boss.queue_free()
		_active_boss = null
	boss_hud.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	for c in get_tree().get_nodes_in_group("constructs"):
		if is_instance_valid(c):
			c.queue_free()
	for p in get_tree().get_nodes_in_group("parryable"):
		if is_instance_valid(p) and p is MinusOrbProjectile:
			p.queue_free()


func spawn_mob_wave() -> void:
	_clear_enemies()
	juice.set_combat_focus(true)
	var m_plus: MobGlyph = MOB_PLUS_SCENE.instantiate() as MobGlyph
	var m_minus: MobGlyph = MOB_MINUS_SCENE.instantiate() as MobGlyph
	m_plus.juice = juice
	m_plus.hero = hero
	m_minus.juice = juice
	m_minus.hero = hero
	m_plus.global_position = Vector2(960.0, 560.0)
	m_minus.global_position = Vector2(1240.0, 560.0)
	m_plus.died.connect(_on_mob_died)
	m_minus.died.connect(_on_mob_died)
	entities_layer.add_child(m_plus)
	entities_layer.add_child(m_minus)
	_show_banner("VAGUE  +  /  −")


func spawn_boss() -> void:
	_clear_enemies()
	juice.set_combat_focus(true)
	var boss: BossSovereignEquation = BOSS_SCENE.instantiate() as BossSovereignEquation
	entities_layer.add_child(boss)
	_active_boss = boss
	boss.boss_hp_changed.connect(_on_boss_hp_changed)
	boss.equilibrium_changed.connect(_on_boss_eq_changed)
	boss.boss_defeated.connect(_on_boss_defeated)
	boss_hud.visible = true
	boss.start_encounter(hero, juice)
	_show_banner("PHASE I  ·  ÉQUILIBRE")


func reset_arena() -> void:
	if juice:
		juice.clear_hitstop()
	_clear_enemies()
	hero.reset_hero(_hero_spawn)
	juice.set_combat_focus(false)
	spawn_mob_wave()


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_check_combat_focus_clear")


func _check_combat_focus_clear() -> void:
	var remaining: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			remaining += 1
	if remaining == 0 and not is_instance_valid(_active_boss):
		juice.set_combat_focus(false)


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD


func _on_resonance_changed(val: float, max_val: float) -> void:
	var ratio: float = clampf(val / maxf(1.0, max_val), 0.0, 1.0)
	res_fill.size.x = 186.0 * ratio
	res_fill.color = DomainRegistry.COLOR_GOLD if ratio >= 0.99 else DomainRegistry.COLOR_CHALK


func _on_boss_hp_changed(cur: int, maximum: int, _phase: int) -> void:
	var ratio: float = clampf(float(cur) / maxf(1.0, float(maximum)), 0.0, 1.0)
	boss_hp_fill.size.x = 340.0 * ratio


func _on_boss_eq_changed(tilt_val: float) -> void:
	boss_needle.position.x = 170.0 + clampf(tilt_val, -1.0, 1.0) * 155.0 - 4.0


func _on_boss_defeated() -> void:
	_active_boss = null
	boss_hud.visible = false
	juice.set_combat_focus(false)
	_show_banner("ÉQUATION RÉSOLUE  =  0")


func _on_hero_died() -> void:
	_show_banner("RÉINITIALISATION...")
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(reset_arena)


func _show_banner(text: String) -> void:
	status_banner.text = text
	status_banner.visible = true
	status_banner.modulate.a = 1.0
	_banner_timer = 1.8
```

---

## `audio/math_audio_engine.gd` — MathAudioEngine — Synthèse PCM harmonique 7C + cooldown 60ms play_hit + nettoyage sortie

```gdscript
class_name MathAudioEngine
extends Node

## Synthétiseur audio harmonique doux quantifié sur la gamme du domaine actif (7C).
## Zéro bip brut : enveloppes veloutées (sinus + harmoniques douces) + nappe ambiante + silence 0.45s sur victoire.

const SAMPLE_RATE: int = 22050
const POLY_VOICES: int = 10
const HIT_COOLDOWN_MSEC: int = 60

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _drone_player: AudioStreamPlayer
var _drone_base_db: float = -24.0
var _domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA
var _cache: Dictionary = {}
var _last_hit_msec: int = 0


func _ready() -> void:
	for i in range(POLY_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_voices.append(p)

	_drone_player = AudioStreamPlayer.new()
	_drone_player.bus = "Master"
	_drone_player.volume_db = _drone_base_db
	add_child(_drone_player)
	_start_ambient_drone()


func _exit_tree() -> void:
	for v in _voices:
		if is_instance_valid(v):
			v.stop()
			v.stream = null
	if is_instance_valid(_drone_player):
		_drone_player.stop()
		_drone_player.stream = null
	_cache.clear()


func _start_ambient_drone() -> void:
	var freqs: PackedFloat32Array = DomainRegistry.get_drone_hz(_domain)
	var stream := _synth_drone_loop(freqs, 4.0)
	_drone_player.stream = stream
	_drone_player.play()


func _play_stream(stream: AudioStreamWAV, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if _voices.is_empty():
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _get_cached(key: String, builder: Callable) -> AudioStreamWAV:
	if not _cache.has(key):
		_cache[key] = builder.call()
	return _cache[key]


func play_slash(combo_step: int) -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var note_hz: float = scale_hz[clampi(combo_step, 0, scale_hz.size() - 1)]
	var s := _get_cached("slash_%d" % combo_step, func() -> AudioStreamWAV:
		return _synth_whoosh_pluck(note_hz, 0.14 + combo_step * 0.03)
	)
	_play_stream(s, -8.5, randf_range(0.97, 1.03))


func play_hit(heavy: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_hit_msec < HIT_COOLDOWN_MSEC:
		return
	_last_hit_msec = now
	var s := _get_cached("hit_%s" % str(heavy), func() -> AudioStreamWAV:
		return _synth_impact(145.0 if heavy else 210.0, 0.16 if heavy else 0.10, heavy)
	)
	_play_stream(s, -5.0 if heavy else -8.0, randf_range(0.95, 1.05))


func play_pogo() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("pogo", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[4], scale_hz[6]], 0.22, 0.008)
	)
	_play_stream(s, -7.5, randf_range(0.99, 1.03))


func play_dash() -> void:
	var s := _get_cached("dash", func() -> AudioStreamWAV:
		return _synth_whoosh_pluck(310.0, 0.12)
	)
	_play_stream(s, -11.0, randf_range(0.94, 1.06))


func play_parry_absorb() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("parry_absorb", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[3], scale_hz[5], scale_hz[7]], 0.55, 0.005)
	)
	_play_stream(s, -4.5, 1.0)


func play_impulse_invert() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("impulse_invert", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[5], scale_hz[1], 0.24)
	)
	_play_stream(s, -5.5, 1.0)


func play_wall_slam() -> void:
	var s := _get_cached("wall_slam", func() -> AudioStreamWAV:
		return _synth_impact(92.0, 0.28, true)
	)
	_play_stream(s, -3.5, randf_range(0.96, 1.02))


func play_annihilation_zero() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("annihilation_zero", func() -> AudioStreamWAV:
		return _synth_annihilation([scale_hz[0] * 0.5, scale_hz[0], scale_hz[3], scale_hz[5]], 0.72)
	)
	_play_stream(s, -3.0, 1.0)


func play_construct_equals() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("construct_equals", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[5]], 0.42, 0.012)
	)
	_play_stream(s, -6.0, 1.0)


func play_boss_entry() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_entry", func() -> AudioStreamWAV:
		return _synth_annihilation([scale_hz[0] * 0.5, scale_hz[3] * 0.5, scale_hz[0]], 0.85)
	)
	_play_stream(s, -3.5, 1.0)


func play_boss_slam() -> void:
	var s := _get_cached("boss_slam", func() -> AudioStreamWAV:
		return _synth_impact(78.0, 0.34, true)
	)
	_play_stream(s, -2.5, 1.0)


func play_boss_sweep() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_sweep", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[1], scale_hz[5], 0.35)
	)
	_play_stream(s, -6.5, 1.0)


func play_boss_transpose() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_transpose", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[2], scale_hz[4], scale_hz[6]], 0.36, 0.01)
	)
	_play_stream(s, -5.5, 1.0)


func play_boss_collapse() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_collapse", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[4], scale_hz[0] * 0.5, 0.48)
	)
	_play_stream(s, -4.0, 1.0)


func play_victory_climax() -> void:
	## Coupe la nappe ambiante pour 0.45s de silence absolu avant l'accord résolutif.
	if _drone_player:
		var tw := create_tween()
		tw.tween_property(_drone_player, "volume_db", -70.0, 0.06)
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
			var s := _get_cached("victory_chord", func() -> AudioStreamWAV:
				return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[3], scale_hz[5], scale_hz[7]], 1.4, 0.04)
			)
			_play_stream(s, -3.5, 1.0)
		)
		tw.tween_interval(1.2)
		tw.tween_property(_drone_player, "volume_db", _drone_base_db, 1.6)


# --- Soft PCM builders (16-bit mono WAV, smooth envelopes, zero harsh clipping) ---

func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_drone_loop(freqs: PackedFloat32Array, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var slow_breath: float = 0.85 + 0.15 * sin(TAU * t / duration)
		var val: float = 0.0
		for f_raw in freqs:
			# Snap frequency to exact integer cycles over duration for seamless zero-click loop
			var f: float = roundf(f_raw * duration) / duration
			val += sin(TAU * f * t) * 0.34
			val += sin(TAU * f * 2.0 * t) * 0.08
		out[i] = val * slow_breath * 0.55
	return _pack_pcm16(out, true)


func _synth_chord(freqs: Array, duration: float, attack: float = 0.01) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_cnt: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / maxf(0.001, attack)) * exp(-t * (4.2 / duration))
		var val: float = 0.0
		for f in freqs:
			var ff: float = float(f)
			val += sin(TAU * ff * t) * 0.72 + sin(TAU * ff * 2.0 * t) * 0.18 * exp(-t * 8.0)
		out[i] = val * inv_cnt * env * 0.85
	return _pack_pcm16(out, false)


func _synth_whoosh_pluck(note_hz: float, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * minf(1.0, t / duration)) * exp(-t * 10.0)
		# Soft low-passed brush ink air + gentle muted pluck
		var noise: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.16)
		var tone: float = sin(TAU * note_hz * t) * 0.35 * exp(-t * 18.0)
		out[i] = (lp * 0.52 + tone) * env * 0.85
	return _pack_pcm16(out, false)


func _synth_impact(base_hz: float, duration: float, heavy: bool) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var pitch_drop: float = base_hz * (0.45 + 1.15 * exp(-t * 28.0))
		phase += TAU * pitch_drop / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.003) * exp(-t * (5.5 / duration))
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25 if heavy else 0.38)
		var thud: float = sin(phase) * 0.78 + lp * (0.34 if heavy else 0.26) * exp(-t * 34.0)
		out[i] = clampf(thud * env * 0.92, -0.98, 0.98)
	return _pack_pcm16(out, false)


func _synth_sweep(start_hz: float, end_hz: float, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration, 0.0, 1.0)
		var f: float = lerpf(start_hz, end_hz, u * u)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.012) * exp(-u * 3.4)
		out[i] = (sin(phase) * 0.68 + sin(phase * 2.0) * 0.16) * env * 0.8
	return _pack_pcm16(out, false)


func _synth_annihilation(freqs: Array, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase_sub: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration, 0.0, 1.0)
		var sub_f: float = lerpf(115.0, 48.0, minf(1.0, t * 4.0))
		phase_sub += TAU * sub_f / float(SAMPLE_RATE)
		var sub_env: float = exp(-t * 5.2)
		var chord_env: float = minf(1.0, t / 0.015) * exp(-u * 3.6)
		var chord_val: float = 0.0
		for f in freqs:
			chord_val += sin(TAU * float(f) * t)
		chord_val /= maxf(1.0, float(freqs.size()))
		out[i] = clampf((sin(phase_sub) * 0.55 * sub_env + chord_val * 0.55 * chord_env) * 0.92, -0.98, 0.98)
	return _pack_pcm16(out, false)
```

---

