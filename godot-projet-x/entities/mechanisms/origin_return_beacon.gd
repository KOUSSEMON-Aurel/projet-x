class_name OriginReturnBeacon
extends Area2D

## Balise lumineuse de retour vers OriginCore (Alg10_AreneSouveraine).
## S'éveille automatiquement après la victoire contre L'Équation Souveraine (Onde d'Axiome).

signal return_to_origin_requested()

var juice: ArenaJuice = null
var is_active: bool = false
var _cooldown: float = 0.0

@onready var beacon_sprite: Sprite2D = $BeaconSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")
	body_entered.connect(_on_body_entered)
	set_beacon_active(is_active, false)


func set_beacon_active(active: bool, play_vfx: bool = false) -> void:
	is_active = active
	visible = active
	if active:
		_cooldown = 0.85 if play_vfx else 0.25
	if beacon_sprite:
		beacon_sprite.modulate = Color(1.08, 1.04, 0.92, 1.0)
	if glow_sprite:
		glow_sprite.modulate = Color(0.92, 0.96, 1.0, 0.52)
	if active and play_vfx and juice:
		juice.trigger_shockwave(global_position + Vector2(0.0, -48.0), 0.46, 0.044, 0.38, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -48.0), "chalk", Vector2.UP, 22)


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if beacon_sprite:
		beacon_sprite.position.y = -58.0 + sin(Time.get_ticks_msec() * 0.0028) * 5.0


func _on_body_entered(body: Node) -> void:
	if not is_active or _cooldown > 0.0:
		return
	if body is HeroController:
		_cooldown = 1.0
		return_to_origin_requested.emit()
