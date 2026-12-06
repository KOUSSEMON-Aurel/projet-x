class_name BinomialDuelist
extends CharacterBody2D

## Combattant individuel du Mini-Boss « Le Binôme » (+x ou −b).
## Coordonné par MinibossBinomial : chorégraphie alternée, collision '= 0' sur Impulsion '−'
## et réception des dégâts partagés (Construction '=' ou balance d'équipe).

signal duelist_hit(duelist: BinomialDuelist, damage: int)
signal duelist_launched_collision(duelist_a: BinomialDuelist, duelist_b: BinomialDuelist)
signal duelist_defeated(duelist: BinomialDuelist)

const MINUS_ORB_SCENE_PATH: String = "res://entities/vfx/MinusOrbProjectile.tscn"

@export var term_id: String = "x" # "x" (+x) ou "b" (−b)
@export var sign_value: int = 1
@export var max_hp: int = 120
@export var move_speed: float = 165.0
@export var engage_grace_time: float = 0.80

enum State { IDLE, CHASE, TELEGRAPH, ACTION, STUNNED, LAUNCHED, DEFEATED }

var hp: int = 120
var state: State = State.CHASE
var juice: ArenaJuice = null
var hero: HeroController = null
var partner: BinomialDuelist = null
var enraged_timer: float = 0.0

var _state_timer: float = 0.6
var _action_dir_x: float = -1.0
var _contact_cd: float = 0.0
var _engage_timer: float = 0.80
var _collision_emitted: bool = false

@onready var body_pivot: Node2D = $BodyPivot
@onready var body_sprite: Sprite2D = $BodyPivot/BodySprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var telegraph_line: Line2D = $TelegraphLine


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("pogo_targets")
	add_to_group("binomial_duelists")
	hp = max_hp
	_engage_timer = engage_grace_time
	if telegraph_line:
		telegraph_line.visible = false


func reset_engage_grace(duration: float = -1.0) -> void:
	_engage_timer = engage_grace_time if duration < 0.0 else duration


func is_alive() -> bool:
	return state != State.DEFEATED and hp > 0


func set_enraged(duration: float) -> void:
	enraged_timer = maxf(enraged_timer, duration)
	if glow_sprite:
		glow_sprite.modulate = Color(1.05, 0.85, 0.50, 0.56)


func receive_energy_transfer(delta_hp: int) -> void:
	if not is_alive():
		return
	hp = clampi(hp + delta_hp, 1, max_hp)
	if juice and is_inside_tree():
		juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.14)


func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		return
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_state_timer = maxf(0.0, _state_timer - delta)
	if _engage_timer > 0.0:
		_engage_timer = maxf(0.0, _engage_timer - delta)
		if not is_on_floor():
			velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)
		velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
		body_pivot.rotation = lerpf(body_pivot.rotation, sin(Time.get_ticks_msec() * 0.004) * 0.04, delta * 6.0)
		move_and_slide()
		return
	if enraged_timer > 0.0:
		enraged_timer = maxf(0.0, enraged_timer - delta)
		if enraged_timer <= 0.0 and glow_sprite:
			glow_sprite.modulate = Color(0.88, 0.93, 1.0, 0.30) if sign_value > 0 else Color(0.88, 0.76, 0.49, 0.32)

	if not is_on_floor():
		velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)

	var spd_mult: float = 1.45 if enraged_timer > 0.0 else 1.0
	match state:
		State.IDLE, State.CHASE:
			_process_chase(delta, spd_mult)
		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			body_pivot.rotation = lerpf(body_pivot.rotation, -_action_dir_x * 0.25, delta * 10.0)
			if _state_timer <= 0.0:
				_execute_action(spd_mult)
		State.ACTION:
			if sign_value > 0:
				velocity.x = lerpf(velocity.x, _action_dir_x * 540.0 * spd_mult, delta * 7.0)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 820.0 * delta)
			if _state_timer <= 0.0 or is_on_wall():
				if is_in_group("parryable"):
					remove_from_group("parryable")
				state = State.CHASE
				_state_timer = 1.05 if enraged_timer <= 0.0 else 0.65
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
			body_pivot.rotation = lerpf(body_pivot.rotation, 0.0, delta * 8.0)
			if _state_timer <= 0.0:
				state = State.CHASE
		State.LAUNCHED:
			body_pivot.rotation += signf(velocity.x) * delta * 12.0
			_check_partner_collision()
			if _state_timer <= 0.0 or absf(velocity.x) < 110.0:
				state = State.STUNNED
				_state_timer = 0.70

	move_and_slide()
	_check_hero_contact()


func _process_chase(delta: float, spd_mult: float) -> void:
	body_pivot.rotation = lerpf(body_pivot.rotation, 0.0, delta * 8.0)
	if not is_instance_valid(hero):
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return
	var dx: float = hero.global_position.x - global_position.x
	var dist: float = absf(dx)
	var dir_x: float = 1.0 if dx >= 0.0 else -1.0
	if sign_value > 0:
		velocity.x = move_toward(velocity.x, dir_x * move_speed * spd_mult, 1000.0 * delta)
		if dist < 320.0 and _state_timer <= 0.0 and is_on_floor():
			_begin_telegraph(dir_x)
	else:
		var desired_vx: float = 0.0
		if dist < 240.0:
			desired_vx = -dir_x * move_speed * 0.9 * spd_mult
		elif dist > 440.0:
			desired_vx = dir_x * move_speed * 0.95 * spd_mult
		velocity.x = move_toward(velocity.x, desired_vx, 950.0 * delta)
		if dist >= 160.0 and dist <= 560.0 and _state_timer <= 0.0:
			_begin_telegraph(dir_x)


func _begin_telegraph(dir_x: float) -> void:
	state = State.TELEGRAPH
	_action_dir_x = dir_x
	_state_timer = 0.42 if enraged_timer <= 0.0 else 0.30
	if telegraph_line:
		telegraph_line.visible = true
		telegraph_line.clear_points()
		telegraph_line.add_point(Vector2.ZERO)
		telegraph_line.add_point(Vector2(dir_x * 290.0, 0.0))
		telegraph_line.default_color = Color(0.92, 0.95, 1.0, 0.72) if sign_value > 0 else Color(0.90, 0.78, 0.50, 0.75)
	if not is_in_group("parryable"):
		add_to_group("parryable")


func _execute_action(spd_mult: float) -> void:
	state = State.ACTION
	if telegraph_line:
		telegraph_line.visible = false
	if sign_value > 0:
		_state_timer = 0.42
		velocity = Vector2(_action_dir_x * 540.0 * spd_mult, -110.0)
	else:
		_state_timer = 0.40
		if is_in_group("parryable"):
			remove_from_group("parryable")
		_fire_b_orb()


func _fire_b_orb() -> void:
	var scene_res: PackedScene = load(MINUS_ORB_SCENE_PATH) as PackedScene
	if scene_res == null or get_parent() == null:
		return
	var orb: MinusOrbProjectile = scene_res.instantiate() as MinusOrbProjectile
	get_parent().add_child(orb)
	var aim: Vector2 = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized() if is_instance_valid(hero) else Vector2(_action_dir_x, 0.0)
	orb.global_position = global_position + aim * 36.0
	orb.launch(aim, juice, self, hero, 390.0 if enraged_timer <= 0.0 else 470.0)


func _check_partner_collision() -> void:
	if _collision_emitted or not is_instance_valid(partner) or not partner.is_alive():
		return
	if global_position.distance_to(partner.global_position) <= 84.0:
		_collision_emitted = true
		state = State.STUNNED
		_state_timer = 1.0
		velocity = Vector2(-signf(velocity.x) * 180.0, -160.0)
		duelist_launched_collision.emit(self, partner)


func _check_hero_contact() -> void:
	if state == State.DEFEATED or state == State.STUNNED or state == State.LAUNCHED:
		return
	if is_instance_valid(hero) and _contact_cd <= 0.0:
		if hero.global_position.distance_to(global_position) <= 52.0:
			_contact_cd = 0.65
			var kb_dir: float = 1.0 if hero.global_position.x >= global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_dir * 320.0, -230.0), self)


func get_absorbable_property() -> PropertySystem.PropertyType:
	return PropertySystem.PropertyType.EQUAL if sign_value > 0 else PropertySystem.PropertyType.NEGATE


func on_parried(hero_node: Node) -> void:
	if is_in_group("parryable"):
		remove_from_group("parryable")
	if telegraph_line:
		telegraph_line.visible = false
	state = State.STUNNED
	_state_timer = 1.35
	var push: float = 1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0
	velocity = Vector2(push * 320.0, -160.0)


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	_apply_damage(damage, Vector2(hit_dir.x * 240.0, -140.0), true)


func take_shared_equality_damage(damage: int) -> void:
	_apply_damage(damage, Vector2(0.0, -80.0), false)


func apply_annihilation_blast(damage: int, knockback: Vector2) -> void:
	_apply_damage(damage, knockback, false)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, hero_node: Node) -> void:
	if state == State.DEFEATED:
		return
	if prop == PropertySystem.PropertyType.NEGATE:
		var away_x: float = dir.x if absf(dir.x) > 0.1 else (1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0)
		if is_instance_valid(partner) and partner.is_alive():
			var to_partner: float = signf(partner.global_position.x - global_position.x)
			if absf(dir.x) < 0.1:
				away_x = to_partner
		velocity = Vector2(away_x * 840.0, -140.0)
		state = State.LAUNCHED
		_state_timer = 0.85
		_collision_emitted = false
		_apply_damage(10, velocity, false)
	elif prop == PropertySystem.PropertyType.EQUAL:
		state = State.STUNNED
		_state_timer = 1.15
		_apply_damage(16, Vector2(dir.x * 220.0, -140.0), true)


func _apply_damage(amount: int, kb: Vector2, notify_balance: bool) -> void:
	if state == State.DEFEATED:
		return
	hp = maxi(0, hp - amount)
	velocity = kb
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_CHALK, 0.07)
	if hp <= 0:
		state = State.DEFEATED
		visible = false
		set_physics_process(false)
		collision_layer = 0
		if is_in_group("enemies"):
			remove_from_group("enemies")
		if is_in_group("pogo_targets"):
			remove_from_group("pogo_targets")
		if telegraph_line:
			telegraph_line.visible = false
		duelist_defeated.emit(self)
		return
	if notify_balance:
		duelist_hit.emit(self, amount)
