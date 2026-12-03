class_name BelvedereShard
extends Area2D

## Éclat de Résonance du Belvédère secret (OriginCore, accessible uniquement une fois ALGEBRA éveillé).

signal secret_collected(secret_id: String)

@export var secret_id: String = "origin_belvedere"

var juice: ArenaJuice = null
var _collected: bool = false

@onready var shard_sprite: Sprite2D = $ShardSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("secrets")
	body_entered.connect(_on_body_entered)


func set_already_collected(collected: bool) -> void:
	_collected = collected
	if shard_sprite:
		shard_sprite.modulate = Color(0.86, 0.78, 0.56, 0.38) if _collected else Color(1.06, 1.00, 0.86, 1.0)
	if glow_sprite:
		glow_sprite.modulate.a = 0.14 if _collected else 0.44


func _process(_delta: float) -> void:
	if shard_sprite:
		var t: float = Time.get_ticks_msec() * 0.0026
		shard_sprite.position.y = sin(t) * 6.0


func _on_body_entered(body: Node) -> void:
	if _collected or not (body is HeroController):
		return
	set_already_collected(true)
	(body as HeroController).grant_resonance(100.0)
	secret_collected.emit(secret_id)
	if juice:
		juice.trigger_shockwave(global_position, 0.48, 0.045, 0.45, DomainRegistry.COLOR_GOLD)
		juice.add_camera_shake(0.32, Vector2.UP)
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.UP, 26)
		if juice.audio:
			juice.audio.play_secret_shard()
