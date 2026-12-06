class_name ShortcutPivot
extends Area2D

## Pivot-Raccourci persistant '=' (Alg07_ViaducDesTermes -> Alg03_PuitsDesBalances).
## Frapper ou envoyer une Impulsion '=' / '−' sur le pivot ouvre définitivement la barrière associée
## et sauvegarde l'identifiant dans SaveManager.opened_shortcuts.

signal shortcut_activated(shortcut_id: String)

@export var shortcut_id: String = "shortcut_alg07_alg03"

var juice: ArenaJuice = null
var is_opened: bool = false

@onready var pivot_sprite: Sprite2D = $PivotSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _init() -> void:
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	_refresh_visuals()


func set_already_opened(opened: bool) -> void:
	is_opened = opened
	_refresh_visuals()


func _process(delta: float) -> void:
	if pivot_sprite:
		var target_rot: float = 0.0 if is_opened else sin(Time.get_ticks_msec() * 0.0022) * 0.14
		pivot_sprite.rotation = lerpf(pivot_sprite.rotation, target_rot, delta * 5.0)


func take_hero_hit(_damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_activate()


func on_mechanism_hit(_part_id: String, _damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_activate()


func apply_impulse_property(_prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	_activate()


func _activate() -> void:
	if is_opened:
		return
	is_opened = true
	_refresh_visuals()
	shortcut_activated.emit(shortcut_id)
	if juice:
		juice.trigger_hitstop(0.065, pivot_sprite)
		juice.add_camera_shake(0.42, Vector2.RIGHT)
		juice.trigger_shockwave(global_position, 0.48, 0.048, 0.38, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.UP, 24)
		if juice.audio:
			juice.audio.play_construct_equals()


func _refresh_visuals() -> void:
	if pivot_sprite:
		pivot_sprite.modulate = Color(1.08, 1.00, 0.80, 1.0) if is_opened else Color(0.76, 0.80, 0.88, 0.92)
	if glow_sprite:
		glow_sprite.modulate = Color(0.95, 0.82, 0.50, 0.56) if is_opened else Color(0.76, 0.82, 0.92, 0.24)
