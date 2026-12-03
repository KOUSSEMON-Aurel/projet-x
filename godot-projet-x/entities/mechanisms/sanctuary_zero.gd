class_name SanctuaryZero
extends Area2D

## Sanctuaire d'Équilibre '0' (Alg04_Antichambre) :
## S'y tenir 0.35s ou appuyer sur E / Interaction restaure tous les PV, déclenche un accord doux + onde dorée
## et sauvegarde le point de réapparition local en JSON.

signal sanctuary_activated(checkpoint_pos: Vector2)

var juice: ArenaJuice = null
var _hero_inside: HeroController = null
var _dwell_timer: float = 0.0
var _cooldown: float = 0.0

@onready var altar_sprite: Sprite2D = $AltarSprite
@onready var aura_sprite: Sprite2D = $AuraRing
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_hero_inside = body as HeroController
		_dwell_timer = 0.0


func _on_body_exited(body: Node) -> void:
	if body == _hero_inside:
		_hero_inside = null
		_dwell_timer = 0.0


func _process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.0018
	if aura_sprite:
		aura_sprite.rotation += delta * 0.45
		aura_sprite.modulate.a = 0.28 + 0.14 * sin(t * 2.0)
	if glow_sprite:
		glow_sprite.modulate.a = 0.32 + 0.12 * sin(t * 1.6)

	_cooldown = maxf(0.0, _cooldown - delta)
	if not is_instance_valid(_hero_inside) or _cooldown > 0.0:
		return

	_dwell_timer += delta
	if _dwell_timer >= 0.40 or Input.is_action_just_pressed("interact"):
		_trigger_sanctuary()


func _trigger_sanctuary() -> void:
	_cooldown = 2.8
	_dwell_timer = 0.0
	if is_instance_valid(_hero_inside):
		_hero_inside.heal_full()
	sanctuary_activated.emit(global_position + Vector2(0.0, 28.0))
	if juice:
		juice.trigger_shockwave(global_position + Vector2(0.0, -18.0), 0.36, 0.030, 0.42, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -16.0), "gold", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_sanctuary_heal()
