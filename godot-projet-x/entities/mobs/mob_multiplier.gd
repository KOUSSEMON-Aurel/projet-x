class_name MobMultiplier
extends CharacterBody2D

## Le Multiplicateur (2x) & ses clones (x) — Profondeur Tactique V1.3a :
##   - Monolithe lourd '2x' (is_clone = false) : attaques puissantes télégraphiées.
##   - À <= 60 % PV, se divise en 2 clones 'x' (split_2x.ogg) qui attaquent en duo asymétrique.
##   - Construction '=' reliant 2 clones proches transmet les dégâts à ×1,5 !

signal died(mob: Node)
signal split_occurred(clone_a: MobMultiplier, clone_b: MobMultiplier)
signal law_observed(entry_id: String)

const CLONE_SCENE_PATH: String = "res://entities/mobs/Mob1xClone.tscn"
const TEX_2X: Texture2D = preload("res://assets/sprites/mobs/mob_2x_body.png")
const TEX_1X: Texture2D = preload("res://assets/sprites/mobs/mob_1x_clone.png")

@export var is_clone: bool = false
@export var max_hp: int = 135
@export var move_speed: float = 135.0
@export var clone_move_speed: float = 220.0
@export var lunge_speed: float = 520.0

enum State { IDLE, CHASE, TELEGRAPH, LUNGE, STUNNED }

var hp: int = 135
var state: State = State.CHASE
var juice: ArenaJuice = null
var hero: HeroController = null
var clone_index: int = 0

var _state_timer: float = 0.0
var _attack_dir_x: float = -1.0
var _contact_cd: float = 0.0
var _has_split: bool = false
var _dead: bool = false

@onready var body_pivot: Node2D = $BodyPivot
@onready var body_sprite: Sprite2D = $BodyPivot/BodySprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var telegraph_line: Line2D = $TelegraphLine


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("pogo_targets")
	_apply_variant_setup()


func configure_as_clone(idx: int, target_hero: HeroController, arena_juice: ArenaJuice) -> void:
	is_clone = true
	clone_index = idx
	max_hp = 52
	hp = max_hp
	hero = target_hero
	juice = arena_juice
	_state_timer = 0.35 + float(idx) * 0.45
	if is_inside_tree():
		_apply_variant_setup()


func _apply_variant_setup() -> void:
	if is_clone:
		max_hp = 52
		hp = max_hp
		if body_sprite:
			body_sprite.texture = TEX_1X
			body_sprite.scale = Vector2(0.24, 0.24)
		if glow_sprite:
			glow_sprite.scale = Vector2(0.46, 0.46)
			glow_sprite.modulate = Color(0.90, 0.94, 1.0, 0.28)
		scale = Vector2(0.88, 0.88)
	else:
		hp = max_hp
		if body_sprite:
			body_sprite.texture = TEX_2X
			body_sprite.scale = Vector2(0.32, 0.32)
		if glow_sprite:
			glow_sprite.scale = Vector2(0.72, 0.72)
			glow_sprite.modulate = Color(0.88, 0.76, 0.50, 0.32)
		scale = Vector2.ONE
	if telegraph_line:
		telegraph_line.visible = false


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	if not is_on_floor():
		velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)

	match state:
		State.IDLE, State.CHASE:
			_process_chase(delta)
		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			body_pivot.rotation = lerpf(body_pivot.rotation, -_attack_dir_x * 0.28, delta * 10.0)
			if _state_timer <= 0.0:
				_begin_lunge()
		State.LUNGE:
			velocity.x = lerpf(velocity.x, _attack_dir_x * lunge_speed, delta * 8.0)
			body_pivot.rotation = _attack_dir_x * 0.24
			if _state_timer <= 0.0 or is_on_wall():
				if is_in_group("parryable"):
					remove_from_group("parryable")
				state = State.CHASE
				_state_timer = 0.85 if is_clone else 1.25
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
			body_pivot.rotation = lerpf(body_pivot.rotation, 0.0, delta * 8.0)
			if _state_timer <= 0.0:
				state = State.CHASE

	move_and_slide()
	_check_hero_contact()


func _process_chase(delta: float) -> void:
	body_pivot.rotation = lerpf(body_pivot.rotation, 0.0, delta * 8.0)
	if not is_instance_valid(hero):
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return
	var dx: float = hero.global_position.x - global_position.x
	var dist: float = absf(dx)
	var dir_x: float = 1.0 if dx >= 0.0 else -1.0
	var spd: float = clone_move_speed if is_clone else move_speed
	# Clones encerclent légèrement le héros de manière asynchrone
	var flank_offset: float = 0.0 if not is_clone else (56.0 if clone_index == 0 else -56.0)
	var desired_dir: float = 1.0 if (hero.global_position.x + flank_offset) >= global_position.x else -1.0
	velocity.x = move_toward(velocity.x, desired_dir * spd, 1050.0 * delta)

	var atk_range: float = 260.0 if is_clone else 290.0
	if dist < atk_range and _state_timer <= 0.0 and is_on_floor():
		_begin_telegraph(dir_x)


func _begin_telegraph(dir_x: float) -> void:
	state = State.TELEGRAPH
	_attack_dir_x = dir_x
	_state_timer = 0.38 if is_clone else 0.56
	if telegraph_line:
		telegraph_line.visible = true
		telegraph_line.clear_points()
		telegraph_line.add_point(Vector2.ZERO)
		telegraph_line.add_point(Vector2(dir_x * 260.0, 0.0))
		telegraph_line.default_color = Color(0.92, 0.95, 1.0, 0.72) if is_clone else Color(0.90, 0.78, 0.50, 0.78)
	if not is_in_group("parryable"):
		add_to_group("parryable")


func _begin_lunge() -> void:
	state = State.LUNGE
	if telegraph_line:
		telegraph_line.visible = false
	_state_timer = 0.34 if is_clone else 0.40
	velocity = Vector2(_attack_dir_x * lunge_speed, -120.0)


func _check_hero_contact() -> void:
	if is_instance_valid(hero) and _contact_cd <= 0.0 and state != State.STUNNED:
		var hit_rad: float = 42.0 if is_clone else 56.0
		if hero.global_position.distance_to(global_position) <= hit_rad:
			_contact_cd = 0.65
			var kb_dir: float = 1.0 if hero.global_position.x >= global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_dir * 310.0, -230.0), self)


func get_absorbable_property() -> PropertySystem.PropertyType:
	return PropertySystem.PropertyType.EQUAL


func on_parried(hero_node: Node) -> void:
	if is_in_group("parryable"):
		remove_from_group("parryable")
	if telegraph_line:
		telegraph_line.visible = false
	state = State.STUNNED
	_state_timer = 1.3
	var push: float = 1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0
	velocity = Vector2(push * 340.0, -180.0)


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	_apply_damage(damage, Vector2(hit_dir.x * 260.0, -160.0))
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), global_position, "chalk", hit_dir, 10)


func take_shared_equality_damage(damage: int) -> void:
	law_observed.emit("multiplier_link_2x")
	_apply_damage(damage, Vector2(0.0, -90.0))
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.09)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, _hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE:
		state = State.STUNNED
		_state_timer = 0.95
		_apply_damage(18, Vector2(dir.x * 380.0, -210.0))
	elif prop == PropertySystem.PropertyType.EQUAL:
		state = State.STUNNED
		_state_timer = 1.2
		_apply_damage(16, Vector2(dir.x * 240.0, -160.0))


func apply_annihilation_blast(damage: int, knockback: Vector2) -> void:
	_apply_damage(damage, knockback)


func _apply_damage(amount: int, kb: Vector2) -> void:
	if _dead:
		return
	hp -= amount
	velocity = kb
	if hp <= 0:
		_die()
		return
	if not is_clone and not _has_split and hp <= int(float(max_hp) * 0.60):
		_split_into_two_clones()


func _split_into_two_clones() -> void:
	if _has_split or _dead:
		return
	_has_split = true
	_dead = true
	var parent_node: Node = get_parent()
	if parent_node == null:
		queue_free()
		return

	var scene_res: PackedScene = load(CLONE_SCENE_PATH) as PackedScene
	var clones: Array[MobMultiplier] = []
	for i in range(2):
		var c: MobMultiplier = scene_res.instantiate() as MobMultiplier
		c.is_clone = true
		c.clone_index = i
		parent_node.add_child(c)
		var dir_x: float = -1.0 if i == 0 else 1.0
		c.global_position = global_position + Vector2(dir_x * 42.0, -16.0)
		c.configure_as_clone(i, hero, juice)
		c.velocity = Vector2(dir_x * 260.0, -280.0)
		clones.append(c)

	if juice:
		juice.trigger_hitstop(0.085, body_pivot)
		juice.add_camera_shake(0.55, Vector2.UP)
		juice.trigger_shockwave(global_position, 0.42, 0.048, 0.34, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(parent_node, global_position, "gold", Vector2.UP, 22)
		juice.spawn_particles(parent_node, global_position, "chalk", Vector2.UP, 14)
		if juice.audio:
			juice.audio.play_split_2x()

	if clones.size() == 2:
		law_observed.emit("multiplier_link_2x")
		split_occurred.emit(clones[0], clones[1])
	died.emit(self)
	queue_free()


func _die() -> void:
	if _dead:
		return
	_dead = true
	if juice and get_parent():
		juice.spawn_particles(get_parent(), global_position, "chalk", Vector2.UP, 16)
	died.emit(self)
	queue_free()
