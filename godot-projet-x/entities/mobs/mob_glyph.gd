class_name MobGlyph
extends CharacterBody2D

## Mob glyphe nu (+ ou −) sans aucune boîte ni cadre.
## Réagit physiquement à l'Impulsion 3C (inversion brutale de vitesse -> projection contre mur / autre mob)
## et déclenche l'Annulation (= 0) au contact d'un signe opposé.

signal died(mob: MobGlyph)

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")

@export var sign_value: int = 1 # +1 pour MobPlus (+), -1 pour MobMinus (−)
@export var max_hp: int = 44
@export var move_speed: float = 175.0
@export var charge_speed: float = 540.0

enum State { IDLE, CHASE, TELEGRAPH, CHARGE, STUNNED, LAUNCHED }

var hp: int = 44
var state: State = State.CHASE
var juice: ArenaJuice
var hero: HeroController

var _state_timer: float = 0.0
var _charge_dir: float = -1.0
var _contact_cd: float = 0.0
var _launched_by: Node = null
var _annihilated: bool = false

@onready var glyph_sprite: Sprite2D = $GlyphSprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var telegraph_line: Line2D = $TelegraphLine


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("pogo_targets")
	hp = max_hp
	telegraph_line.visible = false
	_update_visual_tint()


func _physics_process(delta: float) -> void:
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	# Gravité
	if not is_on_floor():
		velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)

	match state:
		State.IDLE, State.CHASE:
			_process_chase(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.CHARGE:
			_process_charge(delta)
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE
				_update_visual_tint()
		State.LAUNCHED:
			_process_launched(delta)

	move_and_slide()
	_check_collisions_and_hero_contact()


func _process_chase(delta: float) -> void:
	if not is_instance_valid(hero):
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return
	var dx: float = hero.global_position.x - global_position.x
	var dist: float = absf(dx)
	var dir_x: float = 1.0 if dx >= 0.0 else -1.0
	velocity.x = move_toward(velocity.x, dir_x * move_speed, 1100.0 * delta)
	glyph_sprite.rotation = lerpf(glyph_sprite.rotation, dir_x * 0.14, delta * 8.0)

	if dist < 340.0 and _state_timer <= 0.0 and is_on_floor():
		_begin_telegraph(dir_x)


func _begin_telegraph(dir_x: float) -> void:
	state = State.TELEGRAPH
	_charge_dir = dir_x
	_state_timer = 0.42
	velocity.x = -dir_x * 110.0 # Recul d'anticipation physique
	if anim_player and anim_player.has_animation("telegraph"):
		anim_player.play("telegraph")
	telegraph_line.visible = true
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2.ZERO)
	telegraph_line.add_point(Vector2(dir_x * 320.0, 0.0))
	if not is_in_group("parryable"):
		add_to_group("parryable")


func _process_telegraph(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 820.0 * delta)
	# Lueur or pâle sur la charge imminente (lisible en < 0.5s comme parade 3A)
	glyph_sprite.modulate = Color(1.30, 1.18, 0.80, 1.0)
	if _state_timer <= 0.0:
		state = State.CHARGE
		_state_timer = 0.44
		telegraph_line.visible = false
		velocity = Vector2(_charge_dir * charge_speed, -135.0)
		if anim_player and anim_player.has_animation("charge"):
			anim_player.play("charge")


func _process_charge(delta: float) -> void:
	velocity.x = lerpf(velocity.x, _charge_dir * charge_speed, delta * 6.0)
	glyph_sprite.rotation = _charge_dir * 0.24
	if _state_timer <= 0.0 or is_on_wall():
		if is_in_group("parryable"):
			remove_from_group("parryable")
		state = State.CHASE
		_state_timer = 1.05 # Cooldown avant prochaine charge
		_update_visual_tint()


func _process_launched(delta: float) -> void:
	glyph_sprite.rotation += signf(velocity.x) * delta * 14.0
	if _state_timer <= 0.0 or absf(velocity.x) < 120.0:
		state = State.STUNNED
		_state_timer = 0.65
		_update_visual_tint()


func _check_collisions_and_hero_contact() -> void:
	# 1. Collision murale violente après inversion 3C (Wall-Slam !)
	if state == State.LAUNCHED and is_on_wall():
		var impact_speed: float = absf(get_last_motion().x / maxf(0.001, get_physics_process_delta_time()))
		var wall_n: Vector2 = get_wall_normal()
		if impact_speed >= CombatMath.WALL_SLAM_SPEED_THRESHOLD * 0.55 or absf(velocity.x) < 40.0:
			velocity = Vector2(wall_n.x * 340.0, -240.0)
			state = State.STUNNED
			_state_timer = 0.95
			if juice:
				juice.trigger_hitstop(0.075, glyph_sprite)
				juice.add_camera_shake(0.55, -wall_n)
				juice.spawn_particles(get_parent(), global_position, "chalk", wall_n, 18)
				juice.pulse_impact_grid(global_position, 0.9)
				if juice.audio:
					juice.audio.play_wall_slam()
			_apply_damage(CombatMath.WALL_SLAM_DAMAGE, wall_n * 240.0)
			return

	# 2. Collision avec un autre mob pendant une projection inversée -> Annulation (= 0) si signes opposés !
	if state == State.LAUNCHED:
		for other in get_tree().get_nodes_in_group("enemies"):
			if other == self or not is_instance_valid(other) or not (other is MobGlyph):
				continue
			var om: MobGlyph = other as MobGlyph
			if om.global_position.distance_to(global_position) <= 66.0:
				if CombatMath.is_annihilation_pair(sign_value, om.sign_value):
					_trigger_annihilation((global_position + om.global_position) * 0.5, om)
					return
				else:
					om.take_hero_hit(20, velocity.normalized(), _launched_by)
					velocity.x = -velocity.x * 0.45
					state = State.STUNNED
					_state_timer = 0.7
					return

	# 3. Contact avec le héros (parable pendant charge/télégraphe !)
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
		juice.flash_node(glyph_sprite, DomainRegistry.COLOR_GOLD, 0.12)


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	if state == State.TELEGRAPH:
		telegraph_line.visible = false
	var kb := Vector2(hit_dir.x * 320.0, -180.0 if hit_dir.y == 0.0 else -90.0)
	_apply_damage(damage, kb)
	if juice:
		juice.flash_node(glyph_sprite, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), global_position, "chalk", hit_dir, 10)


func take_shared_equality_damage(damage: int) -> void:
	_apply_damage(damage, Vector2(0.0, -120.0))
	if juice:
		juice.flash_node(glyph_sprite, DomainRegistry.COLOR_GOLD, 0.08)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, hero_node: Node) -> void:
	## Réactions PHYSIQUES de l'Impulsion 3C !
	if prop == PropertySystem.PropertyType.NEGATE:
		# Si '+' fragilisé ou étourdi -> Annulation immédiate (= 0) !
		if sign_value > 0 and (hp <= int(float(max_hp) * 0.65) or state == State.STUNNED):
			_trigger_annihilation(global_position, null, hero_node)
			return
		# Sinon : INVERSION BRUTALE DU VECTEUR VITESSE -> projection contre mur ou autre mob !
		telegraph_line.visible = false
		if is_in_group("parryable"):
			remove_from_group("parryable")
		var away_x: float = dir.x if absf(dir.x) > 0.1 else (1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0)
		velocity = CombatMath.compute_velocity_inversion(velocity, away_x, 860.0)
		state = State.LAUNCHED
		_state_timer = 0.85
		_launched_by = hero_node
		glyph_sprite.modulate = Color(1.40, 1.24, 0.78, 1.0)
		if juice:
			juice.trigger_hitstop(0.08, glyph_sprite)
			juice.add_camera_shake(0.45, velocity)
			juice.trigger_shockwave(global_position, 0.30, 0.036, 0.25, DomainRegistry.COLOR_GOLD)
			juice.flash_node(glyph_sprite, DomainRegistry.COLOR_GOLD, 0.10)
			juice.spawn_particles(get_parent(), global_position, "gold", velocity, 14)
	elif prop == PropertySystem.PropertyType.EQUAL:
		# '=' propage un choc brutal et étourdit la cible + ennemis proches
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
		glyph_sprite.modulate = Color(1.16, 1.06, 0.78, 1.0)
		glow_sprite.modulate = Color(0.90, 0.78, 0.48, 0.34)
	else:
		glyph_sprite.modulate = Color(1.12, 1.15, 1.22, 1.0)
		glow_sprite.modulate = Color(0.86, 0.90, 0.98, 0.30)
