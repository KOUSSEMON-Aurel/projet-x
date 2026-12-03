class_name SuperpositionPlatform
extends StaticBody2D

## Nœud de Superposition (6B) :
## Tracé en pointillés gris dormants sans collision tant que required_domain n'est pas éveillé ;
## solidifié en plateforme lumineuse active dès que l'Onde d'Axiome éveille le domaine (ALGEBRA).

@export var required_domain: String = "ALGEBRA"

var is_awakened: bool = false

@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var dormant_sprite: Sprite2D = $DormantSprite
@onready var active_sprite: Sprite2D = $ActiveSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("superposition_nodes")
	apply_awakened_state(is_awakened)


func apply_awakened_state(awakened: bool) -> void:
	is_awakened = awakened
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.disabled = not awakened
	var dorm: Sprite2D = get_node_or_null("DormantSprite") as Sprite2D
	var act: Sprite2D = get_node_or_null("ActiveSprite") as Sprite2D
	var gl: Sprite2D = get_node_or_null("SoftGlow") as Sprite2D
	if dorm:
		dorm.visible = not awakened
	if act:
		act.visible = awakened
	if gl:
		gl.visible = awakened


func is_solid_active() -> bool:
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	return is_awakened and col != null and not col.disabled


func _process(_delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.0022
	if is_awakened and glow_sprite:
		glow_sprite.modulate.a = 0.28 + 0.12 * sin(t)
	elif not is_awakened and dormant_sprite:
		dormant_sprite.modulate.a = 0.42 + 0.14 * sin(t * 0.9)
