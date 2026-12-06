class_name MobGlyph
extends CharacterBody2D

## Entités articulées Voie A Sprint 1.5 (zéro croix plate, zéro pavé jaune fluo) :
##   - MobPlus  (+) : « Le Bélier-Somme » — croix-épée articulée avec 2 ailes-lames rétractiles
##   - MobMinus (−) : « Le Faucheur-Inverseur » — lame rapace obsidienne/champagne + anneau orbital
## Réagit physiquement à l'Impulsion 3C (inversion brutale de vitesse -> Wall-Slam / collision)
## et déclenche l'Annulation (= 0) au contact d'un signe opposé.

signal died(mob: MobGlyph)
signal law_observed(entry_id: String)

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

@export var has_frontal_armor: bool = true
var is_polarity_flipped: bool = false
var facing_dir: float = -1.0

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
var _armor_plate: Sprite2D = null
var _orbital_ring: Sprite2D = null


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("pogo_targets")
	hp = max_hp
	if sign_value < 0:
		has_frontal_armor = false
	telegraph_line.visible = false
	_wing_left = body_pivot.get_node_or_null("WingLeft") as Sprite2D
	_wing_right = body_pivot.get_node_or_null("WingRight") as Sprite2D
	_armor_plate = body_pivot.get_node_or_null("ArmorPlate") as Sprite2D
	_orbital_ring = body_pivot.get_node_or_null("OrbitalRing") as Sprite2D
	_refresh_armor_visual()
	_update_visual_tint()


func _physics_process(delta: float) -> void:
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	if sign_value > 0:
		if not is_on_floor():
			velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)
	else:
		# Le Faucheur-Inverseur (−) lévite fluidement au-dessus du sol (unité à distance agile)
		if state == State.LAUNCHED or state == State.STUNNED:
			velocity.y = minf(velocity.y + 980.0 * delta, 720.0)
		else:
			var hover_target_y: float = (hero.global_position.y - 96.0) if is_instance_valid(hero) else 510.0
			hover_target_y = clampf(hover_target_y, 290.0, 545.0)
			velocity.y = lerpf(velocity.y, clampf((hover_target_y - global_position.y) * 4.2, -220.0, 220.0), delta * 6.0)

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
				if is_polarity_flipped:
					is_polarity_flipped = false
					sign_value = -1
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
	facing_dir = dir_x
	_refresh_armor_visual()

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
		if dist >= 190.0 and dist <= 580.0 and _state_timer <= 0.0:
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
	# Seul le Faucheur-Inverseur (−) suit le héros en diagonale ; le Bélier-Somme (+) garde son trait horizontal fixe.
	if sign_value < 0 and is_instance_valid(hero):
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


func take_hero_hit(damage: int, hit_dir: Vector2, hero_node: Node) -> void:
	if state == State.TELEGRAPH:
		telegraph_line.visible = false
	# Armure frontale V1.3a sur MobPlus : 40 % dégâts en attaque frontale + zéro recul + ricochet sonore
	var hit_from_front: bool = false
	if sign_value > 0 and has_frontal_armor and state != State.STUNNED and absf(hit_dir.y) < 0.5:
		if hero_node is Node2D:
			var hero_side: float = 1.0 if (hero_node as Node2D).global_position.x >= global_position.x else -1.0
			hit_from_front = (hero_side == facing_dir)
		else:
			hit_from_front = (hit_dir.x * facing_dir < 0.0)
	if hit_from_front:
		var armor_dmg: int = maxi(1, int(round(float(damage) * 0.40)))
		_apply_damage(armor_dmg, Vector2.ZERO)
		if juice:
			juice.flash_node(_armor_plate if _armor_plate else body_pivot, DomainRegistry.COLOR_GOLD, 0.08)
			juice.spawn_particles(get_parent(), global_position + Vector2(facing_dir * 26.0, -6.0), "gold", Vector2(facing_dir, -0.4), 10)
			if juice.audio:
				juice.audio.play_armor_ricochet()
		return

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
		telegraph_line.visible = false
		if is_in_group("parryable"):
			remove_from_group("parryable")
		# 1. MobPlus avec armure frontale -> Annulation = 0 brise l'armure, retire 65 % PV et étourdit 1,1 s !
		if sign_value > 0 and has_frontal_armor:
			has_frontal_armor = false
			_refresh_armor_visual()
			var cancel_dmg: int = int(ceil(float(max_hp) * 0.65))
			state = State.STUNNED
			_state_timer = 1.1
			_launched_by = hero_node
			var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
			get_parent().add_child(burst)
			burst.trigger(global_position, juice, hero_node, self)
			law_observed.emit("armor_cancel_zero")
			_apply_damage(cancel_dmg, Vector2(dir.x * 280.0, -180.0))
			return
		# 2. MobPlus déjà brisé/affaibli ou retourné '+' -> Annulation = 0 fatale !
		if sign_value > 0 and (hp <= int(float(max_hp) * 0.65) or state == State.STUNNED or is_polarity_flipped):
			_trigger_annihilation(global_position, null, hero_node)
			return
		# 3. MobMinus (−) frappé par Impulsion − -> Inversion de polarité −(−x) = +x, chute au sol étourdi 1,6 s !
		if sign_value < 0:
			is_polarity_flipped = true
			sign_value = 1
			state = State.STUNNED
			_state_timer = 1.6
			velocity = Vector2(dir.x * 210.0, 260.0)
			_update_visual_tint()
			law_observed.emit("polarity_double_neg")
			if juice:
				juice.trigger_hitstop(0.075, body_pivot)
				juice.add_camera_shake(0.42, Vector2.DOWN)
				juice.trigger_shockwave(global_position, 0.34, 0.04, 0.30, DomainRegistry.COLOR_CHALK)
				juice.flash_node(body_pivot, DomainRegistry.COLOR_CHALK, 0.14)
				juice.spawn_particles(get_parent(), global_position, "chalk", Vector2.DOWN, 18)
				if juice.audio:
					juice.audio.play_polarity_flip()
			return
		# 4. Projection physique 3C classique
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


func _refresh_armor_visual() -> void:
	if _armor_plate == null:
		return
	_armor_plate.visible = (sign_value > 0 and has_frontal_armor)
	if _armor_plate.visible:
		_armor_plate.position = Vector2(facing_dir * 22.0, -2.0)
		_armor_plate.scale = Vector2(facing_dir * 0.28, 0.28)


func _update_visual_tint() -> void:
	_refresh_armor_visual()
	if sign_value < 0:
		body_pivot.modulate = Color(1.02, 0.96, 0.86, 1.0)
		glow_sprite.modulate = Color(0.86, 0.74, 0.49, 0.28)
	else:
		# Mob '+' strictement BLANC CRAIE lumineux (zéro teinte dorée)
		body_pivot.modulate = Color(1.16, 1.19, 1.26, 1.0)
		glow_sprite.modulate = Color(0.88, 0.93, 1.0, 0.34 if is_polarity_flipped else 0.28)
