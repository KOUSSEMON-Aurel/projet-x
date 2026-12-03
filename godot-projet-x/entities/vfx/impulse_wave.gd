class_name ImpulseWave
extends Area2D

## Onde d'Impulsion 3C : projette instantanément la propriété stockée (− ou =) dans la direction visée.

const TEX_MINUS_GOLD: Texture2D = preload("res://assets/sprites/glyphs/glyph_minus_gold.png")
const TEX_EQUALS: Texture2D = preload("res://assets/sprites/glyphs/glyph_equals.png")

var property_type: PropertySystem.PropertyType = PropertySystem.PropertyType.NEGATE
var direction: Vector2 = Vector2.RIGHT
var speed: float = 960.0
var lifetime: float = 0.55
var juice: ArenaJuice
var source_hero: Node = null
var _consumed: bool = false


func launch(prop: PropertySystem.PropertyType, dir: Vector2, arena_juice: ArenaJuice, hero_node: Node) -> void:
	property_type = prop
	direction = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	juice = arena_juice
	source_hero = hero_node

	var spr: Sprite2D = $GlyphSprite
	spr.texture = TEX_MINUS_GOLD if prop == PropertySystem.PropertyType.NEGATE else TEX_EQUALS
	# Calibré sous le seuil HDR 1.15 : or champagne velouté (zéro jaune citron fluo !)
	spr.modulate = Color(1.06, 0.94, 0.68, 1.0) if prop == PropertySystem.PropertyType.NEGATE else Color(1.06, 1.10, 1.16, 1.0)
	rotation = direction.angle()
	scale = Vector2(0.65, 0.65)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.08).set_ease(Tween.EASE_OUT)


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _consumed or body == source_hero:
		return
	if body.is_in_group("enemies") or body.has_method("apply_impulse_property"):
		_deliver(body)
		return
	# Un plateau de balance '=' (AnimatableBody2D) appartient au mécanisme : l'Impulsion agit sur le mécanisme (5C).
	var mech: Node = _find_mechanism_owner(body)
	if mech:
		_deliver(mech)
	elif body is TileMapLayer or body is StaticBody2D:
		if juice:
			juice.spawn_particles(get_parent(), global_position, "gold", -direction, 8)
		_consumed = true
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _consumed:
		return
	if area.has_method("apply_impulse_property"):
		_deliver(area)
	elif area.get_parent() and area.get_parent().has_method("apply_impulse_property"):
		_deliver(area.get_parent())


func _find_mechanism_owner(body: Node) -> Node:
	var cur: Node = body.get_parent() if body else null
	for _i in range(3):
		if cur == null:
			return null
		if cur.is_in_group("mechanisms") and cur.has_method("apply_impulse_property"):
			return cur
		cur = cur.get_parent()
	return null


func _deliver(target: Node) -> void:
	_consumed = true
	if target.has_method("apply_impulse_property"):
		target.call("apply_impulse_property", property_type, direction, source_hero)
	if juice:
		juice.spawn_particles(get_parent(), global_position, "gold", -direction, 12)
	queue_free()
