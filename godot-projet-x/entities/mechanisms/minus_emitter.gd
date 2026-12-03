class_name MinusEmitter
extends Node2D

## Émetteur géométrique calme de projectiles '−' parables (Alg03_ChambreSignes).
## Garantit zéro softlock sur l'énigme systémique 5C : le joueur peut toujours absorber [ − ] par Parade 3A.

const MINUS_ORB_SCENE: PackedScene = preload("res://entities/vfx/MinusOrbProjectile.tscn")

@export var fire_direction: Vector2 = Vector2.LEFT
@export var fire_interval: float = 2.6
@export var projectile_speed: float = 255.0

var juice: ArenaJuice = null
var hero: HeroController = null
var _timer: float = 1.0
var _active_orb: WeakRef = null

@onready var obelisk_sprite: Sprite2D = $ObeliskSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")


func _physics_process(delta: float) -> void:
	if _active_orb != null and is_instance_valid(_active_orb.get_ref()):
		return
	_timer -= delta
	if glow_sprite:
		var charge: float = clampf(1.0 - _timer / maxf(0.1, fire_interval), 0.0, 1.0)
		glow_sprite.modulate.a = 0.20 + 0.35 * charge
	if _timer <= 0.0:
		_timer = fire_interval
		_fire_orb()


func _fire_orb() -> void:
	if get_parent() == null:
		return
	var orb: MinusOrbProjectile = MINUS_ORB_SCENE.instantiate() as MinusOrbProjectile
	get_parent().add_child(orb)
	var dir_n: Vector2 = fire_direction.normalized() if fire_direction.length_squared() > 0.01 else Vector2.LEFT
	orb.global_position = global_position + Vector2(dir_n.x * 38.0, -46.0)
	orb.launch(dir_n, juice, self, hero, projectile_speed)
	orb.lifetime = 3.2
	_active_orb = weakref(orb)
	if juice:
		juice.spawn_particles(get_parent(), orb.global_position, "gold", dir_n, 6)
