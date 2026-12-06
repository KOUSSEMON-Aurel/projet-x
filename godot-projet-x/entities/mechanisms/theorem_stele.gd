class_name TheoremStele
extends Area2D

## Stèle du Théorème d'Équilibre (Alg06_ChambreDuTheoreme).
## Récompense permanente secrète : porte max_impulse_charges de 2 à 3 (3e losange champagne HUD)
## et enregistre `secret_theorem_charges` dans le Carnet de Terrain.

signal theorem_claimed(secret_id: String, notebook_entry_id: String)

@export var secret_id: String = "theorem_equilibrium_alg06"
@export var notebook_entry_id: String = "secret_theorem_charges"

var juice: ArenaJuice = null
var is_claimed: bool = false

@onready var stele_sprite: Sprite2D = $SteleSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _init() -> void:
	add_to_group("secrets")
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("secrets")
	add_to_group("mechanisms")
	body_entered.connect(_on_body_entered)
	_refresh_visuals()


func set_already_claimed(claimed: bool) -> void:
	is_claimed = claimed
	_refresh_visuals()


func _process(_delta: float) -> void:
	if stele_sprite and not is_claimed:
		stele_sprite.position.y = -68.0 + sin(Time.get_ticks_msec() * 0.0024) * 5.0


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_claim(body as HeroController)


func take_hero_hit(_damage: int, _hit_dir: Vector2, hero_node: Node) -> void:
	if hero_node is HeroController:
		_claim(hero_node as HeroController)


func _claim(hero_node: HeroController) -> void:
	if is_claimed:
		return
	is_claimed = true
	_refresh_visuals()
	if is_instance_valid(hero_node):
		hero_node.property_system.set_max_impulse_charges(3)
		hero_node.property_system.refill_impulse_charges()
		hero_node.grant_resonance(100.0)
	theorem_claimed.emit(secret_id, notebook_entry_id)
	if juice:
		juice.trigger_hitstop(0.08, stele_sprite)
		juice.add_camera_shake(0.40, Vector2.UP)
		juice.trigger_shockwave(global_position + Vector2(0.0, -64.0), 0.56, 0.052, 0.48, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -64.0), "gold", Vector2.UP, 32)
		if juice.audio:
			juice.audio.play_secret_shard()


func _refresh_visuals() -> void:
	if stele_sprite:
		stele_sprite.modulate = Color(0.86, 0.80, 0.64, 0.52) if is_claimed else Color(1.08, 1.02, 0.86, 1.0)
	if glow_sprite:
		glow_sprite.modulate = Color(0.92, 0.80, 0.50, 0.16) if is_claimed else Color(0.96, 0.84, 0.54, 0.54)
