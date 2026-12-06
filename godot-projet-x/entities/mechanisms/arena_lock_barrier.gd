class_name ArenaLockBarrier
extends StaticBody2D

## Barrière dorée verrouillant un accès (Boss, Mini-Boss, ou Raccourci unidirectionnel Alg07 ↔ Alg03),
## puis se brisant en éclats champagne lors du déverrouillage.

@export var shortcut_id: String = ""
@export var miniboss_id: String = ""
@export var boss_id: String = ""

var juice: ArenaJuice = null
var is_locked: bool = true

@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var barrier_sprite: Sprite2D = $BarrierSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")
	set_locked(is_locked, false)


func set_locked(locked: bool, play_vfx: bool = false) -> void:
	is_locked = locked
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", not locked)
	visible = locked
	if not locked and play_vfx and juice:
		juice.trigger_shockwave(global_position, 0.42, 0.04, 0.35, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.RIGHT, 22)
