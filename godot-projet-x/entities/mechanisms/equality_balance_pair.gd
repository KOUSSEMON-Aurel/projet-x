class_name EqualityBalancePair
extends Node2D

## Mécanisme sculptural Voie A d'Algèbre (5A & 5C) :
##   - Mode normal (inverted_mode = false, Alg01_Seuil 5A) : deux plateformes liées par '=' (a = b => a+Δ = b+Δ).
##     Sauter ou frapper A élève immédiatement A et B de concert avec lien lumineux et kick caméra.
##   - Mode inversé (inverted_mode = true, Alg03_ChambreSignes 5C) : balance en opposition (a = −b).
##     Envoyer une Impulsion 3C [ − ] sur le fulcre '=' bascule la loi en a = b et aligne un pont continu !
## Zéro _draw() : 100 % sprites Blender HD + Line2D lumineux + AnimatableBody2D.

signal balance_activated(solved_inverted_puzzle: bool)

@export var inverted_mode: bool = false
@export var lift_height: float = 108.0
@export var platform_a_base: Vector2 = Vector2(-235.0, 0.0)
@export var platform_b_base: Vector2 = Vector2(235.0, 0.0)
@export var fulcrum_base: Vector2 = Vector2(0.0, 10.0)

var juice: ArenaJuice = null
var _phase: float = 0.0
var _target_phase: float = 0.0
var _hero_on_a: bool = false
var _hero_on_b: bool = false
var _hit_hold_timer: float = 0.0
var _reported_normal: bool = false
var _solved_inverted: bool = false
var _pulse_timer: float = 0.0

@onready var plat_a: AnimatableBody2D = $PlatformA
@onready var plat_b: AnimatableBody2D = $PlatformB
@onready var sensor_a: Area2D = $PlatformA/SensorA
@onready var sensor_b: Area2D = $PlatformB/SensorB
@onready var fulcrum_area: Area2D = $FulcrumArea
@onready var fulcrum_sprite: Sprite2D = $FulcrumArea/FulcrumSprite
@onready var fulcrum_glow: Sprite2D = $FulcrumArea/SoftGlow
@onready var invert_badge: Sprite2D = $FulcrumArea/InvertSignSprite
@onready var link_a: Line2D = $LinkLineA
@onready var link_b: Line2D = $LinkLineB


func _init() -> void:
	# Groupé dès l'instanciation (même hors arbre) pour que l'Impulsion retrouve toujours le mécanisme propriétaire.
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	plat_a.position = platform_a_base
	plat_b.position = platform_b_base
	fulcrum_area.position = fulcrum_base
	if sensor_a:
		sensor_a.body_entered.connect(func(b: Node) -> void:
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_a):
				_hero_on_a = true
				_on_step_feedback("plat_a")
		)
		sensor_a.body_exited.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_a = false
		)
	if sensor_b:
		sensor_b.body_entered.connect(func(b: Node) -> void:
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_b):
				_hero_on_b = true
				_on_step_feedback("plat_b")
		)
		sensor_b.body_exited.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_b = false
		)
	_refresh_mode_visuals()
	_apply_positions(true)


func _hero_is_landing_on(hero_body: HeroController, plat: AnimatableBody2D) -> bool:
	# N'active pas la montée tant que le héros traverse encore la dalle par le bas en sautant !
	return hero_body.velocity.y >= -45.0 and hero_body.global_position.y <= plat.global_position.y + 4.0


func _on_step_feedback(part_id: String = "plat_a") -> void:
	_pulse_timer = 0.45
	if not inverted_mode:
		if part_id == "plat_a":
			_hit_hold_timer = maxf(_hit_hold_timer, 1.15)
		if not _reported_normal:
			_reported_normal = true
			balance_activated.emit(false)
	if juice:
		juice.add_camera_shake(0.12, Vector2.UP)
		if juice.audio:
			juice.audio.play_mechanism_shift()


func on_mechanism_hit(part_id: String, _damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_pulse_timer = 0.65
	if not inverted_mode:
		if part_id == "plat_b":
			_hit_hold_timer = 0.0
		else:
			_hit_hold_timer = 1.35
			_phase = maxf(_phase, 0.30)
		if not _reported_normal:
			_reported_normal = true
			balance_activated.emit(false)
	else:
		_hit_hold_timer = 1.25
	if juice:
		juice.add_camera_shake(0.20, Vector2.UP)
		juice.spawn_particles(get_parent(), fulcrum_area.global_position, "gold", Vector2.UP, 10)
		if juice.audio:
			juice.audio.play_mechanism_shift()


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE and inverted_mode:
		solve_inverted_bridge()
	elif prop == PropertySystem.PropertyType.EQUAL:
		_hit_hold_timer = 3.2
		_pulse_timer = 0.75
		if not inverted_mode and not _reported_normal:
			_reported_normal = true
			balance_activated.emit(false)
		if juice:
			juice.trigger_shockwave(fulcrum_area.global_position, 0.34, 0.036, 0.28, DomainRegistry.COLOR_GOLD)
			if juice.audio:
				juice.audio.play_construct_equals()


func solve_inverted_bridge() -> void:
	if not inverted_mode:
		return
	inverted_mode = false
	_solved_inverted = true
	_hit_hold_timer = 9999.0
	_pulse_timer = 1.0
	_refresh_mode_visuals()
	balance_activated.emit(true)
	if juice:
		juice.trigger_hitstop(0.065, fulcrum_sprite)
		juice.add_camera_shake(0.45, Vector2.UP)
		juice.trigger_shockwave(fulcrum_area.global_position, 0.46, 0.048, 0.36, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), fulcrum_area.global_position, "gold", Vector2.UP, 24)
		juice.spawn_particles(get_parent(), plat_a.global_position, "chalk", Vector2.UP, 12)
		juice.spawn_particles(get_parent(), plat_b.global_position, "chalk", Vector2.UP, 12)
		if juice.audio:
			juice.audio.play_parry_absorb()


func is_bridge_aligned() -> bool:
	return not inverted_mode


func _refresh_mode_visuals() -> void:
	if invert_badge:
		invert_badge.visible = inverted_mode
	if fulcrum_glow:
		fulcrum_glow.modulate = Color(0.92, 0.76, 0.45, 0.44) if inverted_mode else Color(0.92, 0.95, 1.0, 0.36)


func _physics_process(delta: float) -> void:
	# Re-vérifie continuellement si le héros vient de se poser sur A ou B après avoir traversé la dalle en saut
	if sensor_a and not _hero_on_a:
		for b in sensor_a.get_overlapping_bodies():
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_a):
				_hero_on_a = true
				_on_step_feedback("plat_a")
				break
	if sensor_b and not _hero_on_b:
		for b in sensor_b.get_overlapping_bodies():
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_b):
				_hero_on_b = true
				_on_step_feedback("plat_b")
				break

	if not inverted_mode and _hero_on_a:
		_hit_hold_timer = maxf(_hit_hold_timer, 1.15)
	elif _hit_hold_timer > 0.0 and not _solved_inverted:
		_hit_hold_timer = maxf(0.0, _hit_hold_timer - delta)
	_pulse_timer = maxf(0.0, _pulse_timer - delta)

	if _solved_inverted:
		_target_phase = 1.0
	elif not inverted_mode:
		# Contrepoids réel v2 : charger A enfonce A et élève B ; si on saute directement sur B sans poids sur A, B s'enfonce !
		if _hero_on_a or _hit_hold_timer > 0.0:
			_target_phase = 1.0
		elif _hero_on_b:
			_target_phase = -1.0
		else:
			_target_phase = 0.0
	else:
		# Mode inversé (a = −b) : monter sur un plateau l'enfonce pendant que son jumeau s'éloigne en sens opposé !
		if _hero_on_a:
			_target_phase = -1.0
		elif _hero_on_b:
			_target_phase = 1.0
		else:
			_target_phase = 0.0

	var phase_speed: float = 2.6 if not inverted_mode else 1.85
	_phase = move_toward(_phase, _target_phase, delta * phase_speed)
	_apply_positions(false, delta)
	_update_link_lines()


func _apply_positions(snap: bool, delta: float = 0.016) -> void:
	var target_a: Vector2
	var target_b: Vector2
	if _solved_inverted:
		# Pont résolu post-Impulsion sur Alg03 : deux plateaux hissés ensemble au niveau du pont
		var dy: float = -lift_height * clampf(_phase, 0.0, 1.0)
		target_a = platform_a_base + Vector2(0.0, dy)
		target_b = platform_b_base + Vector2(0.0, dy)
	elif not inverted_mode:
		# Vrai contrepoids ΔA + ΔB = 0 : +phase => A descend (+lift), B monte (-lift)
		var shift: float = lift_height * clampf(_phase, -1.0, 1.0)
		target_a = platform_a_base + Vector2(0.0, shift)
		target_b = platform_b_base + Vector2(0.0, -shift)
	else:
		# a = −b : décalage asymétrique permanent empêchant le pont droit (A trop bas, B trop haut, ou inversé)
		var base_split: float = lift_height * 0.58
		target_a = platform_a_base + Vector2(0.0, base_split * (0.75 - _phase * 0.45))
		target_b = platform_b_base + Vector2(0.0, -base_split * (0.75 - _phase * 0.45))

	if snap:
		var was_sync_a: bool = plat_a.sync_to_physics
		var was_sync_b: bool = plat_b.sync_to_physics
		plat_a.sync_to_physics = false
		plat_b.sync_to_physics = false
		plat_a.position = target_a
		plat_b.position = target_b
		plat_a.force_update_transform()
		plat_b.force_update_transform()
		plat_a.reset_physics_interpolation()
		plat_b.reset_physics_interpolation()
		plat_a.sync_to_physics = was_sync_a
		plat_b.sync_to_physics = was_sync_b
	else:
		# Vitesse constante fluide (280 px/s) : zéro traversée one_way_collision lors de la montée !
		var step: float = 280.0 * delta
		plat_a.position = plat_a.position.move_toward(target_a, step)
		plat_b.position = plat_b.position.move_toward(target_b, step)


func _update_link_lines() -> void:
	var f_pt: Vector2 = fulcrum_area.position + Vector2(0.0, -34.0)
	var pa_pt: Vector2 = plat_a.position + Vector2(0.0, 6.0)
	var pb_pt: Vector2 = plat_b.position + Vector2(0.0, 6.0)

	var glow_boost: float = 0.34 + clampf(_pulse_timer, 0.0, 1.0) * 0.55
	if _solved_inverted:
		glow_boost = maxf(glow_boost, 0.72)

	if link_a:
		link_a.clear_points()
		link_a.add_point(pa_pt)
		link_a.add_point((pa_pt + f_pt) * 0.5 + Vector2(0.0, 16.0))
		link_a.add_point(f_pt)
		link_a.default_color = Color(0.92, 0.95, 1.0, glow_boost) if not inverted_mode else Color(0.90, 0.78, 0.50, 0.46)
		link_a.width = 2.4 + clampf(_pulse_timer, 0.0, 1.0) * 2.2

	if link_b:
		link_b.clear_points()
		link_b.add_point(f_pt)
		link_b.add_point((pb_pt + f_pt) * 0.5 + Vector2(0.0, -16.0 if inverted_mode else 16.0))
		link_b.add_point(pb_pt)
		link_b.default_color = Color(0.90, 0.78, 0.50, glow_boost)
		link_b.width = 2.4 + clampf(_pulse_timer, 0.0, 1.0) * 2.2

	if invert_badge and invert_badge.visible:
		var t: float = Time.get_ticks_msec() * 0.004
		invert_badge.position.y = -88.0 + sin(t) * 5.0
