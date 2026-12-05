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
	if lifetime <= 0.0 or global_position.x < -120.0 or global_position.x > 2600.0 or global_position.y < -120.0 or global_position.y > 1200.0:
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


func apply_impulse_property(_prop: PropertySystem.PropertyType, _dir: Vector2, hero_node: Node) -> void:
	if reflected:
		return
	hero_ref = hero_node
	_reflect_toward_enemies()
	if juice:
		juice.trigger_hitstop(0.055)
		juice.trigger_shockwave(global_position, 0.26, 0.032, 0.22, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position, "gold", velocity, 12)
		if juice.audio:
			juice.audio.play_parry_absorb()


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
				mob.apply_impulse_property(PropertySystem.PropertyType.NEGATE, velocity.normalized(), hero_ref)
			else:
				mob.apply_impulse_property(PropertySystem.PropertyType.NEGATE, velocity.normalized(), hero_ref)
				if is_instance_valid(mob) and not mob.is_queued_for_deletion():
					mob.take_hero_hit(14, velocity.normalized(), hero_ref)
			_destroy()
		elif body.has_method("apply_impulse_property"):
			body.call("apply_impulse_property", PropertySystem.PropertyType.NEGATE, velocity.normalized(), hero_ref)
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
